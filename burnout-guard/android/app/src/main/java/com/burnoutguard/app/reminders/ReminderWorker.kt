package com.burnoutguard.app.reminders

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.WorkerParameters
import com.burnoutguard.app.AppContainer
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.timeOfShiftMinute
import com.burnoutguard.core.QuietReminders
import com.burnoutguard.core.RosterState
import com.burnoutguard.core.TimeOffRange
import com.burnoutguard.core.reminderSchedule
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
        val target = Instant.ofEpochMilli(inputData.getLong(KEY_TARGET, clock().toInstant().toEpochMilli()))
        val late = Duration.between(target, clock().toInstant())
        val container = (applicationContext as BurnoutGuardApplication).container
        val settings = container.settingsRepository.current()
        val scheduler = container.reminderScheduler

        // Shiftbloom (docs/SHIFTBLOOM-TRUST.md SB-06b, SB-10): Time off keeps every reminder but the
        // essential ones quiet, and the non-urgent ones move out of a shift and its sleep window.
        var quiet = false
        if (AppEdition.isNurse) {
            val now = clock()
            val today = DayKey(now.toLocalDate())
            val cls = kind.reminderClass
            if (cls.quietOnTimeOff && TimeOffRange.covers(container.nurseProgressRepository.current().timeOff, today)) {
                quiet = true
            } else if (cls.movesOnRoster && moveOffRoster(kind, container, now)) {
                return Result.success()
            }
        }
        val post: (ReminderKind, Int, Pair<String, String>?) -> Unit = { k, slot, text ->
            if (!quiet) Notifications.post(applicationContext, k, slot, text)
        }

        when (kind) {
            ReminderKind.MORNING -> {
                if (!settings.reminderEnabled) return Result.success()
                // A phone that was off at reminder time shouldn't say "good morning" in the evening.
                if (late <= MAX_LATE) post(kind, 0, null)
                // Runs after this job finishes, so it doesn't cancel itself.
                scheduler.scheduleMorningReminder(
                    settings.reminderHour,
                    settings.reminderMinute,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                )
            }
            ReminderKind.WEEKLY_RECAP -> {
                if (!settings.weeklyRecapEnabled) return Result.success()
                if (late <= MAX_LATE) post(kind, 0, null)
                scheduler.scheduleWeeklyRecap(ExistingWorkPolicy.APPEND_OR_REPLACE)
            }
            ReminderKind.LUNCH, ReminderKind.BREAK -> if (late <= MAX_LATE) post(kind, 0, null)
            // The shift sleep planner's reminders are about one moment; long after it they would mislead.
            ReminderKind.SHIFT_CAFFEINE, ReminderKind.SHIFT_WIND_DOWN ->
                if (late <= MAX_LATE_PLANNER) post(kind, 0, null)
            ReminderKind.GOOD_THINGS -> {
                val record = container.goodThingsRepository.current()
                if (!record.reminderEnabled) return Result.success()
                if (late <= MAX_LATE) post(kind, 0, null)
                // The next evening, moved or skipped around the roster's shifts and sleep.
                val (roster, commute) = container.rosterAndCommute()
                scheduler.scheduleGoodThingsReminder(
                    record.reminderHour, record.reminderMinute, ExistingWorkPolicy.APPEND_OR_REPLACE,
                    target = eveningReminderTime(roster, commute, record.reminderHour, record.reminderMinute, clock()),
                )
            }
            ReminderKind.STREAK -> {
                val record = container.nurseProgressRepository.current()
                if (!record.reminderEnabled) return Result.success()
                // Worked out now: nothing is sent on a day the user has already been active.
                val text = streakReminderText(record, DayKey(clock().toLocalDate()))
                if (text != null && late <= MAX_LATE) post(kind, 0, text)
                val (roster, commute) = container.rosterAndCommute()
                scheduler.scheduleStreakReminder(
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    target = container.streakReminderTime(roster, commute, clock()),
                )
            }
            ReminderKind.ROSTER_CAFFEINE, ReminderKind.ROSTER_WIND_DOWN -> {
                if (!container.shiftRosterRepository.current().remindBeforeEachShift) return Result.success()
                if (late <= MAX_LATE_PLANNER) post(kind, inputData.getInt(KEY_SLOT, 0), null)
            }
            ReminderKind.CREDENTIAL -> {
                // The words are worked out now, from what is saved: the credential may have been renewed, deleted or switched off.
                val text = credentialReminderText(
                    container.nurseToolsRepository.current(),
                    inputData.getString(KEY_CREDENTIAL).orEmpty(),
                    DayKey(clock().toLocalDate()),
                ) ?: return Result.success()
                if (late <= MAX_LATE) post(kind, inputData.getInt(KEY_SLOT, 0), text)
            }
            ReminderKind.TRIAL_ENDING -> {
                // Only while the trial can still be cancelled.
                if (late <= Duration.ofDays(2)) post(kind, 0, null)
            }
        }
        return Result.success()
    }

    /**
     * A non-urgent reminder going off while the roster has the nurse at work or in a planned sleep
     * window: nothing is posted now, and the same kind is set again for its moved time (1 hour
     * after the stretch ends, before 23:00, else the next day it fits; the weekly recap only on
     * its own Sunday). Returns true when it moved.
     */
    private suspend fun moveOffRoster(kind: ReminderKind, container: AppContainer, now: ZonedDateTime): Boolean {
        val (roster, commute) = container.rosterAndCommute()
        val today = DayKey(now.toLocalDate())
        val result = roster.reminderSchedule(today, commute)
        if (RosterState.at(result, now.hour * 60 + now.minute) == RosterState.OFF) return false
        val scheduler = container.reminderScheduler
        val replace = ExistingWorkPolicy.APPEND_OR_REPLACE
        when (kind) {
            ReminderKind.MORNING -> {
                val s = container.settingsRepository.current()
                if (!s.reminderEnabled) return true
                scheduler.scheduleMorningReminder(s.reminderHour, s.reminderMinute, replace, eveningReminderTime(roster, commute, s.reminderHour, s.reminderMinute, now))
            }
            ReminderKind.WEEKLY_RECAP -> {
                if (!container.settingsRepository.current().weeklyRecapEnabled) return true
                val recap = ReminderTimes.RECAP_TIME.hour * 60 + ReminderTimes.RECAP_TIME.minute
                val moved = QuietReminders.fireMinute(recap, 0, result)?.takeIf { it > now.hour * 60 + now.minute }
                scheduler.scheduleWeeklyRecap(replace, moved?.let { timeOfShiftMinute(today, 0, it, now) })
            }
            ReminderKind.GOOD_THINGS -> {
                val r = container.goodThingsRepository.current()
                if (!r.reminderEnabled) return true
                scheduler.scheduleGoodThingsReminder(
                    r.reminderHour, r.reminderMinute, replace,
                    target = eveningReminderTime(roster, commute, r.reminderHour, r.reminderMinute, now),
                )
            }
            ReminderKind.STREAK -> {
                if (!container.nurseProgressRepository.current().reminderEnabled) return true
                scheduler.scheduleStreakReminder(replace, target = container.streakReminderTime(roster, commute, now))
            }
            else -> return false
        }
        return true
    }

    companion object {
        /** The worker's clock: the phone's, except in tests that need a fixed time of day. */
        @androidx.annotation.VisibleForTesting
        internal var clock: () -> ZonedDateTime = { ZonedDateTime.now() }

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
