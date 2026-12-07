package com.burnoutguard.app.reminders

import android.content.Context
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import com.burnoutguard.app.data.AppSettings
import java.time.Instant
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

enum class ReminderKind(val workName: String, val notificationId: Int) {
    MORNING("morning-check-in", 1),
    LUNCH("lunch-break", 2),
    WEEKLY_RECAP("weekly-recap", 3),
    TRIAL_ENDING("trial-ending", 4),
    /** Nurse Burnout Guard: "Remind me in 4 hours" on a break nudge. */
    BREAK("break-reminder", 5),
    /** Nurse Burnout Guard's shift sleep planner: "Last call for caffeine". */
    SHIFT_CAFFEINE("shift-sleep-caffeine", 6),
    /** Nurse Burnout Guard's shift sleep planner: "Time to wind down". */
    SHIFT_WIND_DOWN("shift-sleep-wind-down", 7),
    /** Nurse Burnout Guard's "Three good things": each evening at the chosen time. */
    GOOD_THINGS("three-good-things", 8),
    /** Nurse Burnout Guard's "Streak reminder" (docs/NURSE-PROGRESS.md §6): 19:00, sent only when the streak is above 0 and today has no points. */
    STREAK("streak-reminder", 9),
    /**
     * Nurse Burnout Guard's "Remind me before each shift": one per scheduled shift, in fixed
     * ranges ([ROSTER_SLOTS] each) so they never clash with the planner's two single reminders.
     * The work name and notification id add the shift's slot (its day + 1: 0 = yesterday).
     */
    ROSTER_CAFFEINE("my-shifts-caffeine", 100),
    ROSTER_WIND_DOWN("my-shifts-wind-down", 120),
    /**
     * Nurse Burnout Guard's licence and certification reminders (docs/NURSE-TOOLS.md part 2):
     * 90, 30 and 7 days before each expiry, in their own fixed range of [CREDENTIAL_SLOTS] ids
     * (200 to 259). The slot is the credential's place by expiry times 3 plus the reminder's.
     */
    CREDENTIAL("credential-expiry", 200);

    /** The unique work name of slot [slot] of a per-slot kind (the plain name for the others). */
    fun workName(slot: Int): String = if (slotCount > 1) "$workName-$slot" else workName

    val isRoster: Boolean get() = this == ROSTER_CAFFEINE || this == ROSTER_WIND_DOWN

    /** How many ids the kind owns: one for most, a fixed range for the per-shift and per-credential kinds. */
    val slotCount: Int
        get() = when {
            isRoster -> ROSTER_SLOTS
            this == CREDENTIAL -> CREDENTIAL_SLOTS
            else -> 1
        }

    companion object {
        /** Slots per per-shift kind: yesterday (slot 0, for this morning's wind-down) and the 14 days of the strip. */
        const val ROSTER_SLOTS = 15
        /** Up to 20 credentials with 3 reminders each. */
        const val CREDENTIAL_SLOTS = 60
    }
}

/** One licence or certification reminder: 9:00 on [target]'s day, [days] before the expiry of [credentialId]. */
data class CredentialReminder(val slot: Int, val credentialId: String, val days: Int, val target: ZonedDateTime)

/** One "Remind me before each shift" reminder: [slot] is the shift's day + 1 (0 = yesterday, 1 = today). */
data class RosterReminder(val kind: ReminderKind, val slot: Int, val target: ZonedDateTime)

/** What happened when a shift sleep planner reminder was asked for. */
enum class PlannerReminderResult { SET, PASSED, NOTIFICATIONS_OFF }

/**
 * Schedules the app's local reminders with WorkManager. Each repeating
 * reminder is a one-off job for its next local time that, when it runs,
 * schedules the following one. That keeps it at the same clock time across
 * daylight-saving changes. WorkManager keeps the jobs across reboots, and
 * [TimeChangeReceiver] recalculates them when the time or time zone changes.
 */
class ReminderScheduler(
    private val context: Context,
    /** Reads the zone each time, so a time-zone change is picked up. */
    private val clock: () -> ZonedDateTime = { ZonedDateTime.now() },
) {
    private val workManager: WorkManager get() = WorkManager.getInstance(context)

    private fun now(): ZonedDateTime = clock()

    fun canPostNotifications(): Boolean = Notifications.canPost(context)

    fun scheduleMorningReminder(hour: Int, minute: Int, policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE) {
        val now = now()
        enqueue(ReminderKind.MORNING, now, ReminderTimes.nextDaily(now, hour, minute), policy)
    }

    fun cancelMorningReminder() = workManager.cancelUniqueWork(ReminderKind.MORNING.workName)

    /**
     * One reminder at 12:30 today. Returns false if it's already 12:30 or
     * later, or notifications aren't allowed.
     */
    fun scheduleLunchReminder(): Boolean {
        val now = now()
        val lunch = ReminderTimes.lunchToday(now) ?: return false
        if (!canPostNotifications()) return false
        enqueue(ReminderKind.LUNCH, now, lunch, ExistingWorkPolicy.REPLACE)
        return true
    }

    /**
     * Nurse Burnout Guard: one reminder [ReminderTimes.BREAK_DELAY] from now, on the
     * same channel as the other reminders. A second tap replaces the first. Returns
     * when it will fire, or null (and schedules nothing) if notifications aren't allowed.
     */
    fun scheduleBreakReminder(): ZonedDateTime? {
        if (!canPostNotifications()) return null
        val now = now()
        val target = ReminderTimes.breakReminder(now)
        enqueue(ReminderKind.BREAK, now, target, ExistingWorkPolicy.REPLACE)
        return target
    }

    /**
     * Nurse Burnout Guard's shift sleep planner: one reminder at [target]. It replaces any
     * earlier one of the same [kind] ([ReminderKind.SHIFT_CAFFEINE] or
     * [ReminderKind.SHIFT_WIND_DOWN]). Nothing is scheduled when [target] has passed or
     * notifications aren't allowed (any earlier one of the kind is cancelled then too).
     */
    fun scheduleShiftReminder(kind: ReminderKind, target: ZonedDateTime): PlannerReminderResult {
        require(kind == ReminderKind.SHIFT_CAFFEINE || kind == ReminderKind.SHIFT_WIND_DOWN) { "not a planner reminder" }
        val now = now()
        if (!target.isAfter(now)) {
            cancelShiftReminder(kind)
            return PlannerReminderResult.PASSED
        }
        if (!canPostNotifications()) {
            cancelShiftReminder(kind)
            return PlannerReminderResult.NOTIFICATIONS_OFF
        }
        enqueue(kind, now, target, ExistingWorkPolicy.REPLACE)
        return PlannerReminderResult.SET
    }

    fun cancelShiftReminder(kind: ReminderKind) = workManager.cancelUniqueWork(kind.workName)

    /**
     * Nurse Burnout Guard's "Remind me before each shift": replaces every reminder set earlier
     * by the switch with [reminders] (those whose time has passed are left out). Returns false,
     * and schedules nothing, when notifications aren't allowed.
     */
    fun scheduleRosterReminders(reminders: List<RosterReminder>): Boolean {
        cancelRosterReminders()
        if (!canPostNotifications()) return false
        val now = now()
        reminders.filter { it.kind.isRoster && it.slot in 0 until ReminderKind.ROSTER_SLOTS && it.target.isAfter(now) }
            .forEach { enqueue(it.kind, now, it.target, ExistingWorkPolicy.REPLACE, it.slot) }
        return true
    }

    /** Cancels every reminder set by "Remind me before each shift". */
    fun cancelRosterReminders() {
        for (kind in listOf(ReminderKind.ROSTER_CAFFEINE, ReminderKind.ROSTER_WIND_DOWN)) {
            for (slot in 0 until ReminderKind.ROSTER_SLOTS) workManager.cancelUniqueWork(kind.workName(slot))
        }
    }

    /**
     * Nurse Burnout Guard's licence and certification reminders: replaces every one set before
     * with [reminders] (those whose time has passed are left out). Returns false, and schedules
     * nothing, when notifications aren't allowed.
     */
    fun scheduleCredentialReminders(reminders: List<CredentialReminder>): Boolean {
        cancelCredentialReminders()
        if (!canPostNotifications()) return false
        val now = now()
        reminders.filter { it.slot in 0 until ReminderKind.CREDENTIAL_SLOTS && it.target.isAfter(now) }.forEach {
            enqueue(
                ReminderKind.CREDENTIAL, now, it.target, ExistingWorkPolicy.REPLACE, it.slot,
                extra = { data -> data.putString(ReminderWorker.KEY_CREDENTIAL, it.credentialId).putInt(ReminderWorker.KEY_DAYS, it.days) },
            )
        }
        return true
    }

    /** Cancels every licence and certification reminder. */
    fun cancelCredentialReminders() {
        for (slot in 0 until ReminderKind.CREDENTIAL_SLOTS) workManager.cancelUniqueWork(ReminderKind.CREDENTIAL.workName(slot))
    }

    /** Nurse Burnout Guard's "Three good things": the next [hour]:[minute], then each evening. */
    fun scheduleGoodThingsReminder(hour: Int, minute: Int, policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE) {
        val now = now()
        enqueue(ReminderKind.GOOD_THINGS, now, ReminderTimes.nextDaily(now, hour, minute), policy)
    }

    fun cancelGoodThingsReminder() = workManager.cancelUniqueWork(ReminderKind.GOOD_THINGS.workName)

    /**
     * Nurse Burnout Guard's "Streak reminder": the next 19:00, then each evening. Whether it is
     * sent is decided when it goes off (a streak above 0 and no points yet today).
     */
    fun scheduleStreakReminder(policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE) {
        val now = now()
        enqueue(
            ReminderKind.STREAK, now,
            ReminderTimes.nextDaily(now, com.burnoutguard.core.NurseProgress.REMINDER_HOUR, com.burnoutguard.core.NurseProgress.REMINDER_MINUTE),
            policy,
        )
    }

    fun cancelStreakReminder() = workManager.cancelUniqueWork(ReminderKind.STREAK.workName)

    fun scheduleWeeklyRecap(policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE) {
        val now = now()
        enqueue(ReminderKind.WEEKLY_RECAP, now, ReminderTimes.nextWeekly(now), policy)
    }

    fun cancelWeeklyRecap() = workManager.cancelUniqueWork(ReminderKind.WEEKLY_RECAP.workName)

    /** "Your free trial ends in 2 days", five days after [trialStart]. */
    fun scheduleTrialReminder(trialStart: Instant) {
        val now = now()
        val target = trialStart.plus(java.time.Duration.ofDays(ReminderTimes.TRIAL_REMINDER_DAYS)).atZone(now.zone)
        if (!target.isAfter(now)) return
        enqueue(ReminderKind.TRIAL_ENDING, now, target, ExistingWorkPolicy.KEEP)
    }

    fun cancelTrialReminder() = workManager.cancelUniqueWork(ReminderKind.TRIAL_ENDING.workName)

    /** Brings the repeating reminders in line with [settings]. */
    fun sync(settings: AppSettings, policy: ExistingWorkPolicy = ExistingWorkPolicy.KEEP) {
        if (settings.reminderEnabled) {
            scheduleMorningReminder(settings.reminderHour, settings.reminderMinute, policy)
        } else {
            cancelMorningReminder()
        }
        if (settings.weeklyRecapEnabled) scheduleWeeklyRecap(policy) else cancelWeeklyRecap()
    }

    internal fun enqueue(
        kind: ReminderKind,
        now: ZonedDateTime,
        target: ZonedDateTime,
        policy: ExistingWorkPolicy,
        slot: Int = 0,
        extra: (Data.Builder) -> Data.Builder = { it },
    ) {
        val delay = ReminderTimes.delayUntil(now, target)
        val request = OneTimeWorkRequestBuilder<ReminderWorker>()
            .setInitialDelay(delay.toMillis(), TimeUnit.MILLISECONDS)
            .setInputData(
                extra(
                    Data.Builder()
                        .putString(ReminderWorker.KEY_KIND, kind.name)
                        .putLong(ReminderWorker.KEY_TARGET, target.toInstant().toEpochMilli())
                        .putInt(ReminderWorker.KEY_SLOT, slot),
                ).build()
            )
            .addTag(kind.workName)
            .build()
        workManager.enqueueUniqueWork(kind.workName(slot), policy, request)
    }
}
