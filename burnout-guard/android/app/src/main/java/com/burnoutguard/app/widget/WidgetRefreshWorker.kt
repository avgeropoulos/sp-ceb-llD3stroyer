package com.burnoutguard.app.widget

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.burnoutguard.app.reminders.ReminderTimes
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

/**
 * Redraws the widget just after local midnight, so "Checked in today" turns
 * back into "Good morning" on a new day. Like the reminders, it is a one-off
 * job for the next local time that schedules the following one when it runs,
 * and only while at least one widget is on the home screen.
 */
class WidgetRefreshWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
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

    companion object {
        const val WORK_NAME = "widget-midnight"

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
