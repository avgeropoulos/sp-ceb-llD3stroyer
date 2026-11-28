package com.burnoutguard.app.content

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.burnoutguard.app.BurnoutGuardApplication
import java.util.concurrent.TimeUnit

/**
 * Once a day, when the phone is online, checks for new research and articles.
 * It never retries: a failed check waits for the next day (or the next app start
 * after 24 hours).
 */
class ContentUpdateWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val app = applicationContext as? BurnoutGuardApplication ?: return Result.success()
        try {
            app.container.contentUpdater.checkIfDue()
        } catch (_: Exception) {
            // Silent: keep the current content.
        }
        return Result.success()
    }

    companion object {
        const val WORK_NAME = "content-update"

        fun schedule(context: Context) {
            val request = PeriodicWorkRequestBuilder<ContentUpdateWorker>(24, TimeUnit.HOURS)
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(WORK_NAME, ExistingPeriodicWorkPolicy.KEEP, request)
        }
    }
}
