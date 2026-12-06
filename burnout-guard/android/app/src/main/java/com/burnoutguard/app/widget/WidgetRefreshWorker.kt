package com.burnoutguard.app.widget

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import com.burnoutguard.app.reminders.ReminderTimes
import java.time.Duration
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

/**
 * Redraws the widget just after local midnight, so "Checked in today" turns
 * back into "Good morning" on a new day. Like the reminders, it is a one-off
 * job for the next local time that schedules the following one when it runs,
 * and only while at least one widget is on the home screen.
 *
 * Nurse Burnout Guard's Next shift widget uses the same worker under its own name
 * ([NEXT_SHIFT_WORK_NAME]): it redraws when the next shift starts (so the one after it
 * moves up) and at least every 6 hours.
 */
class WidgetRefreshWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        if (inputData.getBoolean(KEY_NEXT_SHIFT, false)) return refreshNextShift()
        try {
            BurnoutGuardWidget.refresh(applicationContext)
            // Runs after this job finishes, so it doesn't cancel itself.
            if (BurnoutGuardWidget.hasAny(applicationContext)) {
                scheduleAfterMidnight(applicationContext, ExistingWorkPolicy.APPEND_OR_REPLACE)
            }
        } catch (_: Exception) {
            // Nothing to tell the user; the widget redraws on the next check-in or app start.
        }
        return Result.success()
    }

    private suspend fun refreshNextShift(): Result {
        try {
            NextShiftWidget.refresh(applicationContext)
            if (NextShiftWidget.hasAny(applicationContext)) {
                rescheduleNextShift(applicationContext, ExistingWorkPolicy.APPEND_OR_REPLACE)
            }
        } catch (_: Exception) {
            // The widget redraws on the next roster change or app start.
        }
        return Result.success()
    }

    companion object {
        const val WORK_NAME = "widget-midnight"
        const val NEXT_SHIFT_WORK_NAME = "widget-next-shift"
        private const val KEY_NEXT_SHIFT = "nextShift"

        /** The Next shift widget redraws at least this often. */
        val NEXT_SHIFT_MAX_GAP: Duration = Duration.ofHours(6)

        /**
         * When the Next shift widget redraws next: a minute after [nextShiftStart] (once it has
         * started, the shift after it is next), or 6 hours from [now], whichever is sooner.
         */
        fun nextShiftRun(nextShiftStart: ZonedDateTime?, now: ZonedDateTime): ZonedDateTime {
            val latest = now.plus(NEXT_SHIFT_MAX_GAP)
            val atStart = nextShiftStart?.plusMinutes(1)?.takeIf { it.isAfter(now) } ?: return latest
            return if (atStart.isBefore(latest)) atStart else latest
        }

        /** Queues a Next shift redraw after [delayMillis] (straight away by default). */
        fun scheduleNextShift(context: Context, policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE, delayMillis: Long = 0) {
            val request = OneTimeWorkRequestBuilder<WidgetRefreshWorker>()
                .setInitialDelay(delayMillis.coerceAtLeast(0), TimeUnit.MILLISECONDS)
                .setInputData(workDataOf(KEY_NEXT_SHIFT to true))
                .addTag(NEXT_SHIFT_WORK_NAME)
                .build()
            WorkManager.getInstance(context).enqueueUniqueWork(NEXT_SHIFT_WORK_NAME, policy, request)
        }

        /** Queues the next Next shift redraw from the saved roster (see [nextShiftRun]). */
        suspend fun rescheduleNextShift(context: Context, policy: ExistingWorkPolicy, now: ZonedDateTime = ZonedDateTime.now()) {
            val state = NextShiftWidget.loadState(context, now)
            val run = nextShiftRun((state as? NextShiftWidgetState.Next)?.start, now)
            scheduleNextShift(context, policy, ReminderTimes.delayUntil(now, run).toMillis())
        }

        fun cancelNextShift(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(NEXT_SHIFT_WORK_NAME)
        }

        /** One minute after midnight, local time. */
        fun nextRun(now: ZonedDateTime): ZonedDateTime = ReminderTimes.nextDaily(now, 0, 1)

        fun scheduleAfterMidnight(
            context: Context,
            policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE,
            now: ZonedDateTime = ZonedDateTime.now(),
        ) {
            val delay = ReminderTimes.delayUntil(now, nextRun(now))
            val request = OneTimeWorkRequestBuilder<WidgetRefreshWorker>()
                .setInitialDelay(delay.toMillis(), TimeUnit.MILLISECONDS)
                .addTag(WORK_NAME)
                .build()
            WorkManager.getInstance(context).enqueueUniqueWork(WORK_NAME, policy, request)
        }

        fun cancel(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(WORK_NAME)
        }
    }
}
