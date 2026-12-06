package com.burnoutguard.app

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.preferencesDataStore
import androidx.work.ExistingWorkPolicy
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.content.ContentUpdater
import com.burnoutguard.app.data.BurnoutGuardDatabase
import com.burnoutguard.app.data.CheckInRepository
import com.burnoutguard.app.data.NurseMapRepository
import com.burnoutguard.app.data.SettingsRepository
import com.burnoutguard.app.data.GoodThingsRepository
import com.burnoutguard.app.data.ShiftRosterRepository
import com.burnoutguard.app.data.ShiftSleepRepository
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.app.updates.AppUpdateController
import com.burnoutguard.app.updates.TestBuildUpdater
import com.burnoutguard.app.widget.BurnoutGuardWidget
import com.burnoutguard.app.widget.WidgetRefreshWorker
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

private val Context.settingsDataStore: DataStore<Preferences> by preferencesDataStore(name = "settings")
private val Context.nurseMapDataStore: DataStore<Preferences> by preferencesDataStore(name = "nurse_map")
private val Context.shiftSleepDataStore: DataStore<Preferences> by preferencesDataStore(name = "shift_sleep")
private val Context.shiftRosterDataStore: DataStore<Preferences> by preferencesDataStore(name = "shift_roster")
private val Context.goodThingsDataStore: DataStore<Preferences> by preferencesDataStore(name = "good_things")

/** Manual dependency injection: one of each long-lived object for the whole app. */
class AppContainer(context: Context) {
    private val appContext: Context = context.applicationContext

    /** Work that should outlive a single screen (billing callbacks). */
    val applicationScope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    val database: BurnoutGuardDatabase by lazy { BurnoutGuardDatabase.create(appContext) }
    val checkInRepository: CheckInRepository by lazy { CheckInRepository(database) }
    val settingsRepository: SettingsRepository by lazy { SettingsRepository(appContext.settingsDataStore, AppEdition.defaultProfessionalField) }
    /** Nurse Burnout Guard's burnout map (profile and results). Never written in Burnout Guard. */
    val nurseMapRepository: NurseMapRepository by lazy { NurseMapRepository(appContext.nurseMapDataStore) }
    /** Nurse Burnout Guard's shift sleep planner (last inputs and reminder switches). Never written in Burnout Guard. */
    val shiftSleepRepository: ShiftSleepRepository by lazy { ShiftSleepRepository(appContext.shiftSleepDataStore) }
    /** Nurse Burnout Guard's "My shifts" (the roster and its reminder switch). Never written in Burnout Guard. */
    val shiftRosterRepository: ShiftRosterRepository by lazy { ShiftRosterRepository(appContext.shiftRosterDataStore) }
    /** Nurse Burnout Guard's "Three good things" (private entries and the evening reminder). Never written in Burnout Guard. */
    val goodThingsRepository: GoodThingsRepository by lazy { GoodThingsRepository(appContext.goodThingsDataStore) }
    val reminderScheduler: ReminderScheduler by lazy { ReminderScheduler(appContext) }

    /**
     * Nurse Burnout Guard: brings the evening "Three good things" reminder and the "Remind me
     * before each shift" reminders in line with what is saved (after a time or time-zone
     * change, or an app update). Nothing in Burnout Guard.
     */
    suspend fun syncNurseReminders(policy: ExistingWorkPolicy = ExistingWorkPolicy.KEEP) {
        if (!AppEdition.isNurse) return
        val scheduler = reminderScheduler
        val goodThings = goodThingsRepository.current()
        if (goodThings.reminderEnabled) {
            scheduler.scheduleGoodThingsReminder(goodThings.reminderHour, goodThings.reminderMinute, policy)
        } else {
            scheduler.cancelGoodThingsReminder()
        }
        val roster = shiftRosterRepository.current()
        if (roster.remindBeforeEachShift) {
            val commute = shiftSleepRepository.current()?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE
            scheduler.scheduleRosterReminders(rosterReminders(roster, commute, java.time.ZonedDateTime.now()))
        } else {
            scheduler.cancelRosterReminders()
        }
    }

    val subscriptionManager: SubscriptionManager by lazy {
        SubscriptionManager(appContext, applicationScope, reminderScheduler, isDebugBuild = BuildConfig.DEBUG)
    }

    /** Public research and article updates, saved in the app's private files. */
    val contentUpdater: ContentUpdater by lazy { ContentUpdater(File(appContext.filesDir, "content")) }

    /** Test builds update themselves from GitHub (disabled in store builds: TEST_UPDATES_URL is empty). */
    val testBuildUpdater: TestBuildUpdater by lazy {
        TestBuildUpdater(appContext, BuildConfig.TEST_UPDATES_URL, BuildConfig.VERSION_CODE)
    }

    /** Google Play in-app updates, with the content file's version info as a fallback. */
    val appUpdates: AppUpdateController by lazy {
        AppUpdateController(
            appContext, BuildConfig.VERSION_NAME, appContext.getString(R.string.update_available),
            testBuilds = testBuildUpdater,
        )
    }

    fun string(id: Int): String = appContext.getString(id)

    /** Redraws the home-screen widget (after a check-in is saved or everything is deleted). */
    fun refreshWidget() {
        applicationScope.launch {
            try {
                BurnoutGuardWidget.refresh(appContext)
            } catch (_: Exception) {
                // No widget host, or WorkManager isn't available (some test setups).
            }
        }
    }

    /** Makes sure the after-midnight redraw is queued while a widget is placed. */
    fun ensureWidgetMidnightRefresh(policy: ExistingWorkPolicy = ExistingWorkPolicy.KEEP) {
        applicationScope.launch {
            try {
                if (BurnoutGuardWidget.hasAny(appContext)) WidgetRefreshWorker.scheduleAfterMidnight(appContext, policy)
            } catch (_: Exception) {
                // WorkManager isn't available (only in some test setups).
            }
        }
    }
}
