package com.burnoutguard.app.updates

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.reminders.Notifications
import java.util.concurrent.TimeUnit

/**
 * TEST builds only: every few hours, looks for a newer test build and, the first
 * time it sees one, posts a notification. Tapping it opens the app and starts the
 * download, so a new build is one tap away without visiting GitHub.
 * Store builds never schedule this (their TEST_UPDATES_URL is empty).
 */
class TestBuildCheckWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val app = applicationContext as? BurnoutGuardApplication ?: return Result.success()
        val updater = app.container.testBuildUpdater
        if (!updater.enabled) return Result.success()
        val info = try {
            updater.check()
        } catch (_: Exception) {
            null
        } ?: return Result.success()
        if (TestBuildNotices.shouldNotify(applicationContext, info.versionCode)) {
            if (Notifications.postTestBuild(applicationContext, info.versionCode)) {
                TestBuildNotices.markNotified(applicationContext, info.versionCode)
            }
        }
        return Result.success()
    }

    companion object {
        const val WORK_NAME = "test-build-check"

        fun schedule(context: Context) {
            val request = PeriodicWorkRequestBuilder<TestBuildCheckWorker>(3, TimeUnit.HOURS)
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(WORK_NAME, ExistingPeriodicWorkPolicy.KEEP, request)
        }
    }
}

/** Remembers which test build was last announced, so each build notifies once. */
object TestBuildNotices {
    private const val PREFS = "test-builds"
    private const val KEY = "notified-version-code"

    fun shouldNotify(context: Context, versionCode: Int): Boolean =
        versionCode > context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt(KEY, 0)

    fun markNotified(context: Context, versionCode: Int) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putInt(KEY, versionCode).apply()
    }
}
