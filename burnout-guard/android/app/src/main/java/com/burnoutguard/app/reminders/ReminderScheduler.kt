package com.burnoutguard.app.reminders

import android.content.Context
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ReminderClass
import com.burnoutguard.core.TrialOffer
import java.time.Instant
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

enum class ReminderKind(val workName: String, val notificationId: Int) {
    MORNING("morning-check-in", 1),
    LUNCH("lunch-break", 2),
    WEEKLY_RECAP("weekly-recap", 3),
    TRIAL_ENDING("trial-ending", 4),
    /** Shiftbloom: "Remind me in 4 hours" on a break nudge. */
    BREAK("break-reminder", 5),
    /** Shiftbloom's shift sleep planner: "Last call for caffeine". */
    SHIFT_CAFFEINE("shift-sleep-caffeine", 6),
    /** Shiftbloom's shift sleep planner: "Time to wind down". */
    SHIFT_WIND_DOWN("shift-sleep-wind-down", 7),
    /** Shiftbloom's "Three good things": each evening at the chosen time. */
    GOOD_THINGS("three-good-things", 8),
    /** Shiftbloom's "Streak reminder" (docs/NURSE-PROGRESS.md §6): 19:00, sent only when the streak is above 0 and today has no points. */
    STREAK("streak-reminder", 9),
    /**
     * Shiftbloom's "Remind me before each shift": one per scheduled shift, in fixed
     * ranges ([ROSTER_SLOTS] each) so they never clash with the planner's two single reminders.
     * The work name and notification id add the shift's slot (its day + 1: 0 = yesterday).
     */
    ROSTER_CAFFEINE("my-shifts-caffeine", 100),
    ROSTER_WIND_DOWN("my-shifts-wind-down", 120),
    /**
     * Shiftbloom's licence and certification reminders (docs/NURSE-TOOLS.md part 2):
     * 90, 30 and 7 days before each expiry, in their own fixed range of [CREDENTIAL_SLOTS] ids
     * (200 to 259). The slot is the credential's place by expiry times 3 plus the reminder's.
     */
    CREDENTIAL("credential-expiry", 200);

    /** The unique work name of slot [slot] of a per-slot kind (the plain name for the others). */
    fun workName(slot: Int): String = if (slotCount > 1) "$workName-$slot" else workName

    val isRoster: Boolean get() = this == ROSTER_CAFFEINE || this == ROSTER_WIND_DOWN

    /**
     * How the reminder behaves on the roster and during Time off in Shiftbloom
     * (docs/SHIFTBLOOM-TRUST.md 0.4). Burnout Guard never reads it.
     */
    val reminderClass: ReminderClass
        get() = when (this) {
            MORNING, WEEKLY_RECAP, GOOD_THINGS, STREAK -> ReminderClass.NON_URGENT
            CREDENTIAL, TRIAL_ENDING -> ReminderClass.ESSENTIAL
            LUNCH, BREAK, SHIFT_CAFFEINE, SHIFT_WIND_DOWN, ROSTER_CAFFEINE, ROSTER_WIND_DOWN -> ReminderClass.USER_TIMED
        }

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

/** The two "Remind me before each shift" kinds. */
private val ROSTER_KINDS = listOf(ReminderKind.ROSTER_CAFFEINE, ReminderKind.ROSTER_WIND_DOWN)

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

    /** [target]: Shiftbloom's moved time around the roster (docs/SHIFTBLOOM-TRUST.md SB-06b), else the next [hour]:[minute]. */
    fun scheduleMorningReminder(hour: Int, minute: Int, policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE, target: ZonedDateTime? = null) {
        val now = now()
        enqueue(ReminderKind.MORNING, now, target ?: ReminderTimes.nextDaily(now, hour, minute), policy)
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
     * Shiftbloom's break nudge with a roster (docs/SHIFTBLOOM-FIRST-WEEK.md B.5): one reminder at
     * [target] (4 hours into the next shift). A second tap replaces the first. Returns [target],
     * or null (and schedules nothing) if notifications aren't allowed or it has passed.
     */
    fun scheduleBreakReminderAt(target: ZonedDateTime): ZonedDateTime? {
        if (!canPostNotifications()) return null
        val now = now()
        if (!target.isAfter(now)) return null
        enqueue(ReminderKind.BREAK, now, target, ExistingWorkPolicy.REPLACE)
        return target
    }

    /**
     * Shiftbloom: one reminder [ReminderTimes.BREAK_DELAY] from now, on the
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
     * Shiftbloom's shift sleep planner: one reminder at [target]. It replaces any
     * earlier one of the same [kind] ([ReminderKind.SHIFT_CAFFEINE] or
     * [ReminderKind.SHIFT_WIND_DOWN]). Nothing is scheduled when [target] has passed or
     * notifications aren't allowed (any earlier one of the kind is cancelled then too).
     * With [keepRunning] (the daily resync), one that is going off right now is left alone.
     */
    fun scheduleShiftReminder(kind: ReminderKind, target: ZonedDateTime, keepRunning: Boolean = false): PlannerReminderResult {
        require(kind == ReminderKind.SHIFT_CAFFEINE || kind == ReminderKind.SHIFT_WIND_DOWN) { "not a planner reminder" }
        if (keepRunning && isRunning(kind.workName)) return PlannerReminderResult.SET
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
     * Shiftbloom's "Remind me before each shift": replaces every reminder set earlier
     * by the switch with [reminders] (those whose time has passed are left out). Returns false,
     * and schedules nothing, when notifications aren't allowed. With [keepRunning] (the daily
     * resync), a reminder that is going off right now is neither cancelled nor replaced.
     */
    fun scheduleRosterReminders(reminders: List<RosterReminder>, keepRunning: Boolean = false): Boolean {
        val running = if (keepRunning) runningSlots(ROSTER_KINDS) else emptySet()
        cancelRosterReminders(except = running)
        if (!canPostNotifications()) return false
        val now = now()
        reminders.filter { it.kind.isRoster && it.slot in 0 until ReminderKind.ROSTER_SLOTS && it.target.isAfter(now) }
            .filter { it.kind.workName(it.slot) !in running }
            .forEach { enqueue(it.kind, now, it.target, ExistingWorkPolicy.REPLACE, it.slot) }
        return true
    }

    /** Cancels every reminder set by "Remind me before each shift" (but the work names in [except]). */
    fun cancelRosterReminders(except: Set<String> = emptySet()) {
        for (kind in ROSTER_KINDS) {
            for (slot in 0 until ReminderKind.ROSTER_SLOTS) {
                val name = kind.workName(slot)
                if (name !in except) workManager.cancelUniqueWork(name)
            }
        }
    }

    /**
     * Shiftbloom's licence and certification reminders: replaces every one set before
     * with [reminders] (those whose time has passed are left out). Returns false, and schedules
     * nothing, when notifications aren't allowed. With [keepRunning] (the daily resync), one that
     * is going off right now is neither cancelled nor replaced.
     */
    fun scheduleCredentialReminders(reminders: List<CredentialReminder>, keepRunning: Boolean = false): Boolean {
        val running = if (keepRunning) runningSlots(listOf(ReminderKind.CREDENTIAL)) else emptySet()
        cancelCredentialReminders(except = running)
        if (!canPostNotifications()) return false
        val now = now()
        reminders.filter { it.slot in 0 until ReminderKind.CREDENTIAL_SLOTS && it.target.isAfter(now) }
            .filter { ReminderKind.CREDENTIAL.workName(it.slot) !in running }
            .forEach {
            enqueue(
                ReminderKind.CREDENTIAL, now, it.target, ExistingWorkPolicy.REPLACE, it.slot,
                extra = { data -> data.putString(ReminderWorker.KEY_CREDENTIAL, it.credentialId).putInt(ReminderWorker.KEY_DAYS, it.days) },
            )
        }
        return true
    }

    /** Cancels every licence and certification reminder (but the work names in [except]). */
    fun cancelCredentialReminders(except: Set<String> = emptySet()) {
        for (slot in 0 until ReminderKind.CREDENTIAL_SLOTS) {
            val name = ReminderKind.CREDENTIAL.workName(slot)
            if (name !in except) workManager.cancelUniqueWork(name)
        }
    }

    /**
     * Shiftbloom's "Three good things": the next [hour]:[minute], then each evening. [target]
     * moves it around the roster's shifts and sleep (docs/SHIFTBLOOM-FIRST-WEEK.md B.6); with
     * [keepRunning] (the daily resync) one going off right now is left to reschedule itself.
     */
    fun scheduleGoodThingsReminder(
        hour: Int,
        minute: Int,
        policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE,
        target: ZonedDateTime? = null,
        keepRunning: Boolean = false,
    ) {
        if (keepRunning && isRunning(ReminderKind.GOOD_THINGS.workName)) return
        val now = now()
        enqueue(ReminderKind.GOOD_THINGS, now, target ?: ReminderTimes.nextDaily(now, hour, minute), policy)
    }

    fun cancelGoodThingsReminder() = workManager.cancelUniqueWork(ReminderKind.GOOD_THINGS.workName)

    /**
     * Shiftbloom's "Streak reminder": the next 19:00, then each evening. Whether it is
     * sent is decided when it goes off (a streak above 0 and no points yet today).
     */
    fun scheduleStreakReminder(
        policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE,
        target: ZonedDateTime? = null,
        keepRunning: Boolean = false,
    ) {
        if (keepRunning && isRunning(ReminderKind.STREAK.workName)) return
        val now = now()
        enqueue(
            ReminderKind.STREAK, now,
            target ?: ReminderTimes.nextDaily(now, com.burnoutguard.core.NurseProgress.REMINDER_HOUR, com.burnoutguard.core.NurseProgress.REMINDER_MINUTE),
            policy,
        )
    }

    fun cancelStreakReminder() = workManager.cancelUniqueWork(ReminderKind.STREAK.workName)

    /** [target]: Shiftbloom's moved time on the recap's own Sunday, else the next Sunday at 18:00. */
    fun scheduleWeeklyRecap(policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE, target: ZonedDateTime? = null) {
        val now = now()
        enqueue(ReminderKind.WEEKLY_RECAP, now, target ?: ReminderTimes.nextWeekly(now), policy)
    }

    fun cancelWeeklyRecap() = workManager.cancelUniqueWork(ReminderKind.WEEKLY_RECAP.workName)

    /**
     * "Your free trial ends in 2 days", five days after [trialStart]. Shiftbloom
     * (docs/SHIFTBLOOM-TRUST.md SB-08): on [TrialOffer.reminderDay] of the offer's free period
     * ([freeTrialPeriod], ISO-8601), at the purchase's time of day; 5 days when it can't be read.
     */
    fun scheduleTrialReminder(trialStart: Instant, freeTrialPeriod: String? = null) {
        val now = now()
        val startAt = trialStart.atZone(now.zone)
        val start = DayKey(startAt.toLocalDate())
        val end = if (AppEdition.isNurse) TrialOffer.endDay(start, freeTrialPeriod) else null
        val target = if (end != null) {
            startAt.plusDays(TrialOffer.reminderDay(start, end).daysSince(start).toLong())
        } else {
            trialStart.plus(java.time.Duration.ofDays(ReminderTimes.TRIAL_REMINDER_DAYS)).atZone(now.zone)
        }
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

    /** True while the unique work [name] is running (its notification is going out right now). */
    private fun isRunning(name: String): Boolean = try {
        workManager.getWorkInfosForUniqueWork(name).get().any { it.state == WorkInfo.State.RUNNING }
    } catch (e: InterruptedException) {
        Thread.currentThread().interrupt()
        false
    } catch (_: java.util.concurrent.ExecutionException) {
        false
    }

    /** The work names of [kinds]' slots that are running right now. */
    private fun runningSlots(kinds: List<ReminderKind>): Set<String> =
        kinds.flatMap { kind -> (0 until kind.slotCount).map { kind.workName(it) } }.filterTo(mutableSetOf(), ::isRunning)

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
