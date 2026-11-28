package com.burnoutguard.app

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.preferencesDataStore
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.data.BurnoutGuardDatabase
import com.burnoutguard.app.data.CheckInRepository
import com.burnoutguard.app.data.SettingsRepository
import com.burnoutguard.app.reminders.ReminderScheduler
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

    fun string(id: Int): String = appContext.getString(id)
}
