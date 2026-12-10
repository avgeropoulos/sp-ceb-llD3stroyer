package com.burnoutguard.app.reminders

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.WorkerParameters
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.credentialReminderText
import com.burnoutguard.app.eveningReminderTime
import com.burnoutguard.app.streakReminderText
import com.burnoutguard.core.DayKey
import java.time.Duration
import java.time.Instant
import java.time.ZonedDateTime

/** Shows one reminder, then schedules the next one for repeating reminders. */
class ReminderWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        val kind = inputData.getString(KEY_KIND)?.let { name -> ReminderKind.entries.firstOrNull { it.name == name } }
            ?: return Result.success()
        val target = Instant.ofEpochMilli(inputData.getLong(KEY_TARGET, System.currentTimeMillis()))
        val late = Duration.between(target, Instant.now())
        val container = (applicationContext as BurnoutGuardApplication).container
        val settings = container.settingsRepository.current()
        val scheduler = container.reminderScheduler

        when (kind) {
            ReminderKind.MORNING -> {
                if (!settings.reminderEnabled) return Result.success()
                // A phone that was off at reminder time shouldn't say "good morning" in the evening.
                if (late <= MAX_LATE) Notifications.post(applicationContext, kind)
                // Runs after this job finishes, so it doesn't cancel itself.
                scheduler.scheduleMorningReminder(
                    settings.reminderHour,
                    settings.reminderMinute,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                )
            }
            ReminderKind.WEEKLY_RECAP -> {
                if (!settings.weeklyRecapEnabled) return Result.success()
                if (late <= MAX_LATE) Notifications.post(applicationContext, kind)
                scheduler.scheduleWeeklyRecap(ExistingWorkPolicy.APPEND_OR_REPLACE)
            }
            ReminderKind.LUNCH, ReminderKind.BREAK -> if (late <= MAX_LATE) Notifications.post(applicationContext, kind)
            // The shift sleep planner's reminders are about one moment; long after it they would mislead.
            ReminderKind.SHIFT_CAFFEINE, ReminderKind.SHIFT_WIND_DOWN ->
                if (late <= MAX_LATE_PLANNER) Notifications.post(applicationContext, kind)
            ReminderKind.GOOD_THINGS -> {
                val record = container.goodThingsRepository.current()
                if (!record.reminderEnabled) return Result.success()
                if (late <= MAX_LATE) Notifications.post(applicationContext, kind)
                // The next evening, moved or skipped around the roster's shifts and sleep.
                val (roster, commute) = container.rosterAndCommute()
                scheduler.scheduleGoodThingsReminder(
                    record.reminderHour, record.reminderMinute, ExistingWorkPolicy.APPEND_OR_REPLACE,
                    target = eveningReminderTime(roster, commute, record.reminderHour, record.reminderMinute, ZonedDateTime.now()),
                )
            }
            ReminderKind.STREAK -> {
                val record = container.nurseProgressRepository.current()
                if (!record.reminderEnabled) return Result.success()
                // Worked out now: nothing is sent on a day the user has already been active.
                val text = streakReminderText(record, DayKey.today())
                if (text != null && late <= MAX_LATE) Notifications.post(applicationContext, kind, text = text)
                val (roster, commute) = container.rosterAndCommute()
                scheduler.scheduleStreakReminder(
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    target = container.streakReminderTime(roster, commute, ZonedDateTime.now()),
                )
            }
            ReminderKind.ROSTER_CAFFEINE, ReminderKind.ROSTER_WIND_DOWN -> {
                if (!container.shiftRosterRepository.current().remindBeforeEachShift) return Result.success()
                if (late <= MAX_LATE_PLANNER) Notifications.post(applicationContext, kind, inputData.getInt(KEY_SLOT, 0))
            }
            ReminderKind.CREDENTIAL -> {
                // The words are worked out now, from what is saved: the credential may have been renewed, deleted or switched off.
                val text = credentialReminderText(
                    container.nurseToolsRepository.current(),
                    inputData.getString(KEY_CREDENTIAL).orEmpty(),
                    DayKey.today(),
                ) ?: return Result.success()
                if (late <= MAX_LATE) Notifications.post(applicationContext, kind, inputData.getInt(KEY_SLOT, 0), text)
            }
            ReminderKind.TRIAL_ENDING -> {
                // Only while the trial can still be cancelled.
                if (late <= Duration.ofDays(2)) Notifications.post(applicationContext, kind)
            }
        }
        return Result.success()
    }

    companion object {
        const val KEY_KIND = "kind"
        const val KEY_TARGET = "target"
        /** The per-shift reminders' slot (the shift's day + 1, 0 = yesterday). */
        const val KEY_SLOT = "slot"
        /** The licence and certification reminders' credential id and days before expiry. */
        const val KEY_CREDENTIAL = "credential"
        const val KEY_DAYS = "days"
        private val MAX_LATE: Duration = Duration.ofHours(3)
        private val MAX_LATE_PLANNER: Duration = Duration.ofMinutes(30)
    }
}
