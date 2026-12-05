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
}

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

    internal fun enqueue(kind: ReminderKind, now: ZonedDateTime, target: ZonedDateTime, policy: ExistingWorkPolicy) {
        val delay = ReminderTimes.delayUntil(now, target)
        val request = OneTimeWorkRequestBuilder<ReminderWorker>()
            .setInitialDelay(delay.toMillis(), TimeUnit.MILLISECONDS)
            .setInputData(
                Data.Builder()
                    .putString(ReminderWorker.KEY_KIND, kind.name)
                    .putLong(ReminderWorker.KEY_TARGET, target.toInstant().toEpochMilli())
                    .build()
            )
            .addTag(kind.workName)
            .build()
        workManager.enqueueUniqueWork(kind.workName, policy, request)
    }
}
