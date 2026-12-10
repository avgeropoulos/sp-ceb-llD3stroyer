package com.burnoutguard.app.reminders

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.BurnoutGuardApplication
import java.util.concurrent.TimeUnit

/**
 * Shiftbloom only: once a day, reschedules the reminders worked out from what is saved (My
 * shifts' per-shift reminders, the shift sleep planner's, the licence and certification ones, the
 * streak and the Three good things reminders). "Remind me before each shift" only covers the
 * next 14 days, so without this they would stop when the app isn't opened for two weeks. A
 * reminder that is going off right now is neither cancelled nor replaced.
 */
class ReminderResyncWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        if (!AppEdition.isNurse) return Result.success()
        val app = applicationContext as? BurnoutGuardApplication ?: return Result.success()
        try {
            app.container.syncNurseReminders(ExistingWorkPolicy.REPLACE, keepRunning = true)
        } catch (e: kotlinx.coroutines.CancellationException) {
            throw e
        } catch (_: Exception) {
            // Tried again tomorrow (or when the app opens).
        }
        return Result.success()
    }

    companion object {
        const val WORK_NAME = "nurse-reminder-resync"

        /** Queues the daily resync once (it keeps the one already queued). Nothing in Burnout Guard. */
        fun schedule(context: Context) {
            if (!AppEdition.isNurse) return
            val request = PeriodicWorkRequestBuilder<ReminderResyncWorker>(24, TimeUnit.HOURS).build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(WORK_NAME, ExistingPeriodicWorkPolicy.KEEP, request)
        }
    }
}
