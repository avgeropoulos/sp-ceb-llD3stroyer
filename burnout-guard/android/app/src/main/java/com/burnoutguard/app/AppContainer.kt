package com.burnoutguard.app

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.preferencesDataStore
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.content.ContentUpdater
import com.burnoutguard.app.data.BurnoutGuardDatabase
import com.burnoutguard.app.data.CheckInRepository
import com.burnoutguard.app.data.SettingsRepository
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.app.updates.AppUpdateController
import com.burnoutguard.app.updates.TestBuildUpdater
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob

private val Context.settingsDataStore: DataStore<Preferences> by preferencesDataStore(name = "settings")

/** Manual dependency injection: one of each long-lived object for the whole app. */
class AppContainer(context: Context) {
    private val appContext: Context = context.applicationContext

    /** Work that should outlive a single screen (billing callbacks). */
    val applicationScope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    val database: BurnoutGuardDatabase by lazy { BurnoutGuardDatabase.create(appContext) }
    val checkInRepository: CheckInRepository by lazy { CheckInRepository(database) }
    val settingsRepository: SettingsRepository by lazy { SettingsRepository(appContext.settingsDataStore) }
    val reminderScheduler: ReminderScheduler by lazy { ReminderScheduler(appContext) }

    val subscriptionManager: SubscriptionManager by lazy {
        SubscriptionManager(appContext, applicationScope, reminderScheduler, isDebugBuild = BuildConfig.DEBUG)
    }

    /** Public research and article updates, saved in the app's private files. */
    val contentUpdater: ContentUpdater by lazy { ContentUpdater(File(appContext.filesDir, "content")) }

    /** Google Play in-app updates, with the content file's version info as a fallback. */
    val appUpdates: AppUpdateController by lazy {
        AppUpdateController(
            appContext, BuildConfig.VERSION_NAME, appContext.getString(R.string.update_available),
            testBuilds = TestBuildUpdater(appContext, BuildConfig.TEST_UPDATES_URL, BuildConfig.VERSION_CODE),
        )
    }

    fun string(id: Int): String = appContext.getString(id)
}
