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
import com.burnoutguard.app.data.NurseCalendarRepository
import com.burnoutguard.app.data.NurseMapRepository
import com.burnoutguard.app.data.NurseProgressRepository
import com.burnoutguard.app.data.ReviewRepository
import com.burnoutguard.app.growth.StoreReview
import com.burnoutguard.app.growth.editionStoreReview
import com.burnoutguard.app.data.SettingsRepository
import com.burnoutguard.app.data.GoodThingsRepository
import com.burnoutguard.app.data.NurseToolsRepository
import com.burnoutguard.app.data.ShiftRosterRepository
import com.burnoutguard.app.data.ShiftSleepRepository
import com.burnoutguard.core.NurseProgress
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepSettings
import java.time.ZonedDateTime
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.app.updates.AppUpdateController
import com.burnoutguard.app.updates.TestBuildUpdater
import com.burnoutguard.app.widget.BurnoutGuardWidget
import com.burnoutguard.app.widget.NextShiftWidget
import com.burnoutguard.app.widget.NextShiftWidgetAccess
import com.burnoutguard.app.widget.WidgetRefreshWorker
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.launch

private val Context.settingsDataStore: DataStore<Preferences> by preferencesDataStore(name = "settings")
private val Context.nurseMapDataStore: DataStore<Preferences> by preferencesDataStore(name = "nurse_map")
private val Context.shiftSleepDataStore: DataStore<Preferences> by preferencesDataStore(name = "shift_sleep")
private val Context.shiftRosterDataStore: DataStore<Preferences> by preferencesDataStore(name = "shift_roster")
private val Context.goodThingsDataStore: DataStore<Preferences> by preferencesDataStore(name = "good_things")
private val Context.nurseToolsDataStore: DataStore<Preferences> by preferencesDataStore(name = "nurse_tools")
private val Context.nurseCalendarDataStore: DataStore<Preferences> by preferencesDataStore(name = "nurse_calendar")
private val Context.nurseProgressDataStore: DataStore<Preferences> by preferencesDataStore(name = "nurse_progress")
private val Context.reviewDataStore: DataStore<Preferences> by preferencesDataStore(name = "review")

/** Manual dependency injection: one of each long-lived object for the whole app. */
class AppContainer(context: Context) {
    private val appContext: Context = context.applicationContext

    /** Work that should outlive a single screen (billing callbacks). */
    val applicationScope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    val database: BurnoutGuardDatabase by lazy { BurnoutGuardDatabase.create(appContext) }
    val checkInRepository: CheckInRepository by lazy { CheckInRepository(database) }
    val settingsRepository: SettingsRepository by lazy { SettingsRepository(appContext.settingsDataStore, AppEdition.defaultProfessionalField) }
    /** Shiftbloom's burnout map (profile and results). Never written in Burnout Guard. */
    val nurseMapRepository: NurseMapRepository by lazy { NurseMapRepository(appContext.nurseMapDataStore) }
    /** Shiftbloom's shift sleep planner (last inputs and reminder switches). Never written in Burnout Guard. */
    val shiftSleepRepository: ShiftSleepRepository by lazy { ShiftSleepRepository(appContext.shiftSleepDataStore) }
    /** Shiftbloom's "My shifts" (the roster and its reminder switch). Never written in Burnout Guard. */
    val shiftRosterRepository: ShiftRosterRepository by lazy { ShiftRosterRepository(appContext.shiftRosterDataStore) }
    /** Shiftbloom's "Three good things" (private entries and the evening reminder). Never written in Burnout Guard. */
    val goodThingsRepository: GoodThingsRepository by lazy { GoodThingsRepository(appContext.goodThingsDataStore) }
    /** Shiftbloom's nurse tools (pay settings, credentials, CE and hard-shift entries). Never written in Burnout Guard. */
    val nurseToolsRepository: NurseToolsRepository by lazy { NurseToolsRepository(appContext.nurseToolsDataStore) }
    /** Shiftbloom's calendar import choice and the milestones already announced. Never written in Burnout Guard. */
    val nurseCalendarRepository: NurseCalendarRepository by lazy { NurseCalendarRepository(appContext.nurseCalendarDataStore) }
    /** Shiftbloom's care points, streaks and plant (docs/NURSE-PROGRESS.md). Never written in Burnout Guard. */
    val nurseProgressRepository: NurseProgressRepository by lazy { NurseProgressRepository(appContext.nurseProgressDataStore) }
    val reminderScheduler: ReminderScheduler by lazy { ReminderScheduler(appContext) }

    /** Shiftbloom's first open and store review asks (docs/SHIFTBLOOM-GROWTH.md). Never written in Burnout Guard. */
    val reviewRepository: ReviewRepository by lazy { ReviewRepository(appContext.reviewDataStore) }

    private var storeReviewOverride: StoreReview? = null
    private val editionReview: StoreReview by lazy { editionStoreReview(appContext, BuildConfig.DEBUG) }

    /**
     * The store review prompt: Google Play's in Shiftbloom store builds, a recording fake in
     * debug builds, none in Burnout Guard. Tests set their own fake.
     */
    var storeReview: StoreReview
        get() = storeReviewOverride ?: editionReview
        set(value) {
            storeReviewOverride = value
        }

    /**
     * Shiftbloom: brings the evening "Three good things" reminder, the shift sleep planner's
     * reminders, the "Remind me before each shift" reminders, the streak reminder and the licence
     * and certification reminders in line with what is saved (after a time or time-zone change, an
     * app update, or once a day from [ReminderResyncWorker], so the 14 days of per-shift reminders
     * move on even when the app isn't opened). With [keepRunning] (the daily resync) a reminder
     * that is going off right now is neither cancelled nor replaced. Nothing in Burnout Guard.
     */
    suspend fun syncNurseReminders(
        policy: ExistingWorkPolicy = ExistingWorkPolicy.KEEP,
        keepRunning: Boolean = false,
        now: ZonedDateTime = ZonedDateTime.now(),
    ) {
        if (!AppEdition.isNurse) return
        val scheduler = reminderScheduler
        val planner = shiftSleepRepository.current()
        val commute = planner?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE
        val roster = shiftRosterRepository.current()
        syncRosterTimedReminders(policy, keepRunning, now)
        if (roster.remindBeforeEachShift) {
            scheduler.scheduleRosterReminders(rosterReminders(roster, commute, now), keepRunning)
        } else {
            scheduler.cancelRosterReminders()
        }
        scheduler.scheduleCredentialReminders(credentialReminders(nurseToolsRepository.current(), now), keepRunning)
    }

    /**
     * Shiftbloom: the reminders whose time depends on the roster (docs/SHIFTBLOOM-FIRST-WEEK.md
     * B.6): the evening Three good things and streak reminders, moved or skipped around shifts and
     * their sleep, and the planner's two reminders, skipped for a shift that "Remind me before
     * each shift" already covers. Called again whenever the roster changes.
     */
    suspend fun syncRosterTimedReminders(
        policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE,
        keepRunning: Boolean = false,
        now: ZonedDateTime = ZonedDateTime.now(),
    ) {
        if (!AppEdition.isNurse) return
        val scheduler = reminderScheduler
        val planner = shiftSleepRepository.current()
        val commute = planner?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE
        val roster = shiftRosterRepository.current()
        val goodThings = goodThingsRepository.current()
        if (goodThings.reminderEnabled) {
            scheduler.scheduleGoodThingsReminder(
                goodThings.reminderHour, goodThings.reminderMinute, policy,
                target = eveningReminderTime(roster, commute, goodThings.reminderHour, goodThings.reminderMinute, now),
                keepRunning = keepRunning,
            )
        } else {
            scheduler.cancelGoodThingsReminder()
        }
        if (nurseProgressRepository.current().reminderEnabled) {
            scheduler.scheduleStreakReminder(policy, target = streakReminderTime(roster, commute, now), keepRunning = keepRunning)
        } else {
            scheduler.cancelStreakReminder()
        }
        // The shift sleep planner's two reminders: its times are local clock times, so after a
        // time-zone change they move with the clock like the others (a passed one is left off).
        if (planner != null) {
            val covered = roster.coversPlannerShift(planner, now)
            for (reminder in PlannerReminder.entries) {
                val minute = planner.plan?.minute(reminder.item)
                when {
                    !reminder.isOn(planner) || minute == null -> Unit
                    covered -> scheduler.cancelShiftReminder(reminder.kind)
                    else -> scheduler.scheduleShiftReminder(reminder.kind, planner.timeOf(minute, now.zone), keepRunning)
                }
            }
        }
    }

    /** The saved roster and the planner's commute (the per-shift sleep plans use it). */
    suspend fun rosterAndCommute(): Pair<ShiftRoster, Int> =
        shiftRosterRepository.current() to (shiftSleepRepository.current()?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE)

    /** The streak reminder's next time: 19:00, moved or skipped around the roster (B.6). */
    fun streakReminderTime(roster: ShiftRoster, commute: Int, now: ZonedDateTime): ZonedDateTime =
        eveningReminderTime(roster, commute, NurseProgress.REMINDER_HOUR, NurseProgress.REMINDER_MINUTE, now)

    val subscriptionManager: SubscriptionManager by lazy {
        SubscriptionManager(
            appContext, applicationScope, reminderScheduler, isDebugBuild = BuildConfig.DEBUG,
            accessStore = if (AppEdition.isNurse) settingsRepository else null,
        )
            .also(::keepNextShiftWidgetAccess)
    }

    /**
     * Shiftbloom: the Next shift widget shows shifts only with access. It can't ask
     * Google Play itself, so once the app knows (not while it is still loading) the answer is
     * saved for it, and the widget redraws when it changes. It reads the same access state as
     * the app (docs/SHIFTBLOOM-TRUST.md 0.2), so the 72-hour offline grace counts here too.
     */
    private fun keepNextShiftWidgetAccess(subscriptions: SubscriptionManager) {
        if (!AppEdition.isNurse) return
        applicationScope.launch {
            combine(subscriptions.accessState, subscriptions.isLoading) { access, loading -> if (loading) null else access?.hasAccess }
                .filterNotNull()
                .distinctUntilChanged()
                .collect { access ->
                    if (NextShiftWidgetAccess.set(appContext, access)) refreshNextShiftWidget()
                }
        }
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

    /**
     * Shiftbloom's Delete: the last shared copies of My shifts (.ics) and the progress card,
     * which stay in the app's cache after sharing. Nothing in Burnout Guard.
     */
    fun deleteSharedFiles() {
        if (!AppEdition.isNurse) return
        for (dir in listOf(com.burnoutguard.app.calendar.ShiftCalendarShare.DIR, com.burnoutguard.app.growth.ProgressShare.DIR)) {
            File(appContext.cacheDir, dir).deleteRecursively()
        }
    }

    /** Redraws the home-screen widget (after a check-in is saved or everything is deleted). */
    fun refreshWidget() {
        applicationScope.launch {
            try {
                BurnoutGuardWidget.refresh(appContext)
            } catch (_: Exception) {
                // No widget host, or WorkManager isn't available (some test setups).
            }
        }
        refreshNextShiftWidget()
    }

    /**
     * Shiftbloom's Next shift widget: redraws it and moves its next timed redraw (after
     * a roster or commute change, a time change or Delete). Nothing in Burnout Guard.
     */
    fun refreshNextShiftWidget() {
        if (!AppEdition.isNurse) return
        applicationScope.launch {
            try {
                NextShiftWidget.refresh(appContext)
                if (NextShiftWidget.hasAny(appContext)) WidgetRefreshWorker.rescheduleNextShift(appContext, ExistingWorkPolicy.REPLACE)
            } catch (_: Exception) {
                // No widget host, or WorkManager isn't available (some test setups).
            }
        }
    }

    /** Makes sure the after-midnight redraw (and the Next shift widget's redraw) is queued while a widget is placed. */
    fun ensureWidgetMidnightRefresh(policy: ExistingWorkPolicy = ExistingWorkPolicy.KEEP) {
        applicationScope.launch {
            try {
                if (BurnoutGuardWidget.hasAny(appContext)) WidgetRefreshWorker.scheduleAfterMidnight(appContext, policy)
                // Shiftbloom's Next shift widget: its next redraw (at the next shift, or within 6 hours).
                if (NextShiftWidget.hasAny(appContext)) WidgetRefreshWorker.rescheduleNextShift(appContext, policy)
            } catch (_: Exception) {
                // WorkManager isn't available (only in some test setups).
            }
        }
    }
}
