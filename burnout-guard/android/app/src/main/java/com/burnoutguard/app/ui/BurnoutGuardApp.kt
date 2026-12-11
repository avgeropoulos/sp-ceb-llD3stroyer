package com.burnoutguard.app.ui

import androidx.activity.compose.BackHandler
import android.app.Activity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.AppLinks
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BuildConfig
import com.burnoutguard.app.DayChoice
import com.burnoutguard.app.R
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.content.ContentUpdater
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.ui.components.UpdateBannerCard
import com.burnoutguard.app.updates.isTestBuild
import com.burnoutguard.app.updates.withoutTestBuild
import com.burnoutguard.app.ui.screens.ArticleScreen
import com.burnoutguard.app.ui.screens.LifetimeOverSubscriptionDialog
import com.burnoutguard.app.ui.screens.BreathingGardenScreen
import com.burnoutguard.app.ui.screens.BreathingScreen
import com.burnoutguard.app.ui.screens.BubblePopScreen
import com.burnoutguard.app.ui.screens.CalmMatchScreen
import com.burnoutguard.app.ui.screens.CheckInAnswers
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.screens.FounderStoryScreen
import com.burnoutguard.app.ui.screens.HowItWorksScreen
import com.burnoutguard.app.ui.screens.InsightsPreviewScreen
import com.burnoutguard.app.ui.screens.LibraryScreen
import com.burnoutguard.app.ui.screens.OnboardingScreen
import com.burnoutguard.app.ui.screens.OutlookScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.SettingsScreen
import com.burnoutguard.app.ui.screens.TimeOffScreen
import com.burnoutguard.app.ui.screens.GoodThingsCard
import com.burnoutguard.app.ui.screens.MyShiftsCard
import com.burnoutguard.app.ui.screens.CredentialsCard
import com.burnoutguard.app.ui.screens.MapResultsReadOnlyScreen
import com.burnoutguard.app.ui.screens.previousResult
import com.burnoutguard.app.ui.screens.YourShiftbloomScreen
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.core.AccessState
import com.burnoutguard.app.ui.screens.SourcesScreen
import com.burnoutguard.app.ui.screens.AlertSourcesScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.TrendsScreen
import com.burnoutguard.app.ui.screens.UnwindGame
import com.burnoutguard.app.ui.screens.UpdatesUiState
import com.burnoutguard.app.ui.screens.WeekReviewScreen
import com.burnoutguard.app.ui.screens.WhatIfScreen
import com.burnoutguard.app.ui.screens.openUrl
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.updates.AppUpdateController
import com.burnoutguard.app.updates.UpdateBanner
import com.burnoutguard.app.ui.screens.BurnoutMapHowScreen
import com.burnoutguard.app.ui.screens.BurnoutMapQuestionsScreen
import com.burnoutguard.app.ui.screens.BurnoutMapScreen
import com.burnoutguard.app.ui.screens.GuidedSessionScreen
import com.burnoutguard.app.ui.screens.PlanRecoveryScreen
import com.burnoutguard.app.ui.screens.ResearchChartsScreen
import com.burnoutguard.app.ui.screens.TalkToSomeoneScreen
import com.burnoutguard.app.ui.screens.UnwindPickerScreen
import com.burnoutguard.app.ui.screens.WhatHelpsScreen
import com.burnoutguard.app.ui.screens.FindingsScreen
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.CalendarImportScreen
import com.burnoutguard.app.ui.screens.CareMomentsHost
import com.burnoutguard.app.growth.ProgressShare
import com.burnoutguard.core.ReviewMoment
import com.burnoutguard.app.ui.screens.YourProgressScreen
import com.burnoutguard.core.CareKind
import com.burnoutguard.app.calendar.ShiftCalendarShare
import com.burnoutguard.app.ui.screens.LearnTabScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.ProjectionDetailsScreen
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.GoodThingsSheet
import com.burnoutguard.app.ui.screens.AddCredentialScreen
import com.burnoutguard.app.ui.screens.CredentialDetailScreen
import com.burnoutguard.app.ui.screens.HardShiftScreen
import com.burnoutguard.app.ui.screens.PaySettingsScreen
import com.burnoutguard.app.ui.screens.PickUpScreen
import com.burnoutguard.app.ui.screens.shiftsLately
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.app.ui.screens.ShiftSleepScreen
import com.burnoutguard.app.ui.screens.SnapshotIntroScreen
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.core.GuidedSessions
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.WhatIfKind
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch

object Routes {
    const val TODAY = "today"
    const val TRENDS = "trends"
    const val OUTLOOK = "outlook"
    const val LIBRARY = "library"
    const val SETTINGS = "settings"
    const val CHECK_IN = "checkin"
    const val BREATHING = "breathing"
    const val ARTICLE = "article/{id}"
    const val SOURCES = "sources?entry={entry}"
    const val HOW_IT_WORKS = "how-it-works"
    const val WHAT_IF = "whatif/{kind}"
    const val INSIGHTS = "insights"
    const val STORY = "story"
    const val WEEK_REVIEW = "week-review"

    // Shiftbloom's burnout map (docs/NURSE-MAP.md).
    const val MAP = "map"
    const val MAP_QUESTIONS = "map/questions"
    /** "Take the Full check for the most accurate map": the Full check, without the choice. */
    const val MAP_QUESTIONS_FULL = "map/questions/full"
    const val MAP_HOW = "map/how"
    const val MAP_RESEARCH = "map/research"
    const val MAP_RECOVERY = "map/recovery"
    const val MAP_TALK = "map/talk"
    const val MAP_UNWIND = "map/unwind"
    const val MAP_SESSION = "map/session/{id}"
    const val MAP_HELPS = "map/helps"

    // Shiftbloom's shift sleep planner (docs/NURSE-HOOK.md part 3).
    const val SHIFT_SLEEP = "shift-sleep"

    /** Not a screen: the evening reminder's request to open the Three good things entry on My plan. */
    const val GOOD_THINGS = "good-things"

    // Shiftbloom's tabs (docs/NURSE-NAV.md): Today, then these four.
    const val PLAN = "plan"
    const val SLEEP = "sleep"
    const val INSIGHTS_TAB = "insights-tab"
    const val LEARN = "learn"
    const val MAP_PROJECTION = "map/projection"
    const val FINDINGS = "learn/findings/{good}"

    fun findings(good: Boolean) = "learn/findings/$good"

    // Shiftbloom's nurse tools (docs/NURSE-TOOLS.md).
    /** "After a hard shift": free for everyone, so it never ends the first session's free look. */
    const val HARD_SHIFT = "hard-shift"
    /** Its "Two minutes of slow breathing" (the paced breathing session), free like the screen. */
    const val HARD_SHIFT_BREATHING = "hard-shift/breathing"
    const val PAY_SETTINGS = "pay-settings"
    const val PICK_UP = "pick-up?date={date}"
    const val CREDENTIAL_ADD = "credentials/add"
    const val CREDENTIAL = "credentials/{id}"

    // Shiftbloom's calendar import (docs/NURSE-CALENDAR.md part 1).
    const val CALENDAR_IMPORT = "my-shifts/import"

    // Shiftbloom's care points (docs/NURSE-PROGRESS.md §5), from Today's strip and Insights.
    const val PROGRESS = "progress"

    fun pickUp(date: DayKey? = null) = if (date == null) "pick-up" else "pick-up?date=$date"
    fun credential(id: String) = "credentials/$id"

    fun mapSession(id: String) = "map/session/$id"

    fun article(id: String) = "article/$id"
    fun sources(entry: String? = null) = if (entry == null) "sources" else "sources?entry=$entry"

    /** SB-01: the sources of one My shifts alert (evidence ids, comma-separated). */
    const val ALERT_SOURCES = "alert-sources/{ids}"

    /** SB-10: Time off, from Settings. */
    const val TIME_OFF = "time-off"
    fun alertSources(ids: List<String>) = "alert-sources/${ids.joinToString(",")}"
    fun whatIf(kind: WhatIfKind) = "whatif/${kind.name}"
}

/**
 * True when opening [route] ends the first session's free look (and brings up the paywall).
 * Today, the check-in, breathing, Unwind, "After a hard shift" (free for everyone) and the
 * sources it links to don't.
 */
fun endsFreeLook(route: String?): Boolean =
    route != null && route != Routes.TODAY && route != Routes.CHECK_IN && route != Routes.BREATHING &&
        route != Routes.MAP_UNWIND && UnwindGame.entries.none { it.route == route } &&
        route != Routes.HARD_SHIFT && route != Routes.HARD_SHIFT_BREATHING && route != Routes.SOURCES

private data class Tab(val route: String, val label: Int, val icon: Int, val section: NurseSection? = null)

/** Shiftbloom's five tabs, each with its own colour. Settings opens from the gear in each header. */
private val NURSE_TABS = listOf(
    Tab(Routes.TODAY, R.string.tab_today, R.drawable.ic_sun, NurseSection.TODAY),
    Tab(Routes.PLAN, R.string.tab_my_plan, R.drawable.ic_heart, NurseSection.PLAN),
    Tab(Routes.SLEEP, R.string.tab_sleep, R.drawable.ic_moon, NurseSection.SLEEP),
    Tab(Routes.INSIGHTS_TAB, R.string.tab_insights, R.drawable.ic_trends, NurseSection.INSIGHTS),
    Tab(Routes.LEARN, R.string.tab_learn, R.drawable.ic_book, NurseSection.LEARN),
)

/** The largest font scale Shiftbloom's tab labels follow (they stay this size above it). */
const val MAX_TAB_LABEL_FONT_SCALE = 1.3f

/** The nurse tab routes, in order. */
val NURSE_TAB_ROUTES: List<String> = NURSE_TABS.map { it.route }

/**
 * Shiftbloom's tab bar: the selected tab's icon and label in its section's ink,
 * on a pill in its tint; the others in the secondary text colour.
 */
@Composable
fun NurseTabBar(selectedRoute: String?, onSelect: (String) -> Unit) {
    // The labels grow with the system font size up to 130%: past that, five labels no longer
    // fit on one line each and were cut off ("Insig"). TalkBack reads each label in full.
    val density = LocalDensity.current
    val labelDensity = Density(density.density, fontScale = minOf(density.fontScale, MAX_TAB_LABEL_FONT_SCALE))
    NavigationBar(containerColor = Burnout.colors.card) {
        NURSE_TABS.forEach { tab ->
            val colors = Burnout.section(tab.section!!)
            NavigationBarItem(
                selected = selectedRoute == tab.route,
                onClick = { onSelect(tab.route) },
                icon = { Icon(painterResource(tab.icon), contentDescription = null) },
                label = {
                    androidx.compose.runtime.CompositionLocalProvider(LocalDensity provides labelDensity) {
                        Text(stringResource(tab.label), maxLines = 1)
                    }
                },
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = colors.ink,
                    selectedTextColor = colors.ink,
                    indicatorColor = colors.tint,
                    unselectedIconColor = Burnout.colors.secondaryText,
                    unselectedTextColor = Burnout.colors.secondaryText,
                ),
            )
        }
    }
}

private val TABS = listOf(
    Tab(Routes.TODAY, R.string.tab_today, R.drawable.ic_today),
    Tab(Routes.TRENDS, R.string.tab_trends, R.drawable.ic_trends),
    Tab(Routes.OUTLOOK, R.string.tab_outlook, R.drawable.ic_outlook),
    Tab(Routes.LIBRARY, R.string.tab_library, R.drawable.ic_library),
    Tab(Routes.SETTINGS, R.string.tab_settings, R.drawable.ic_settings),
)

/**
 * Root routing (PRODUCT-v2 "Revenue and retention" 1): not onboarded goes to
 * onboarding; no access and no check-ins goes to the first check-in, then
 * Today for that session; no access otherwise goes to the paywall; access
 * goes to the tabs.
 */
@Composable
fun BurnoutGuardApp(
    viewModel: AppViewModel,
    subscriptions: SubscriptionManager,
    contentUpdater: ContentUpdater,
    appUpdates: AppUpdateController,
    openRequests: StateFlow<String?>,
    onOpenHandled: () -> Unit,
) {
    val settings by viewModel.settings.collectAsStateWithLifecycle()
    val checkIns by viewModel.loadedCheckIns.collectAsStateWithLifecycle()

    val saved = settings
    val loaded = checkIns
    // Test builds: a newer build's banner sits at the top of EVERY screen (onboarding,
    // first check-in and paywall included), so updating never needs a trip to GitHub.
    val updateBanner by appUpdates.banner.collectAsStateWithLifecycle()
    val onUpdate = rememberUpdateHandler(appUpdates)
    val showTestBanner = updateBanner.isTestBuild
    val topInsets = WindowInsets.safeDrawing.only(WindowInsetsSides.Top)
    Column(Modifier.fillMaxSize().background(Burnout.colors.background)) {
        if (showTestBanner) {
            UpdateBannerCard(
                updateBanner, onUpdate, appUpdates::completeUpdate,
                Modifier
                    .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
                    .padding(horizontal = 16.dp, vertical = 8.dp),
            )
        }
        Box(Modifier.weight(1f).then(if (showTestBanner) Modifier.consumeWindowInsets(topInsets) else Modifier)) {
            AppRoot(viewModel, subscriptions, contentUpdater, appUpdates, openRequests, onOpenHandled, saved, loaded)
        }
    }
}

@Composable
private fun AppRoot(
    viewModel: AppViewModel,
    subscriptions: SubscriptionManager,
    contentUpdater: ContentUpdater,
    appUpdates: AppUpdateController,
    openRequests: StateFlow<String?>,
    onOpenHandled: () -> Unit,
    saved: AppSettings?,
    loaded: List<CheckIn>?,
) {
    val subscribed by subscriptions.hasAccess.collectAsStateWithLifecycle()
    // Shiftbloom (docs/SHIFTBLOOM-TRUST.md 0.2): one access state, shared with the Next shift
    // widget. A nurse on a ward with no signal keeps her app for 72 hours after Google Play last
    // said yes, and it ends on time. Burnout Guard reads Google Play as before.
    val accessState by subscriptions.accessState.collectAsStateWithLifecycle()
    val access = if (AppEdition.isNurse) accessState else null
    val isLoading by subscriptions.isLoading.collectAsStateWithLifecycle()
    val grace by viewModel.firstCheckInGrace.collectAsStateWithLifecycle()
    val nurseMap by viewModel.loadedNurseMap.collectAsStateWithLifecycle()
    val today by viewModel.today.collectAsStateWithLifecycle()
    // Shiftbloom's free snapshot (docs/NURSE-HOOK.md part 1): which page, while it is on screen.
    var snapshotStep by rememberSaveable { mutableStateOf<String?>(null) }
    // Shiftbloom: "After a hard shift" opened from the paywall (free for everyone).
    var freeHardShift by rememberSaveable { mutableStateOf(false) }
    val openHardShift = if (AppEdition.isNurse) ({ freeHardShift = true }) else null
    val map = nurseMap
    val facts = RootFacts(
        nurse = AppEdition.isNurse,
        settingsLoaded = saved != null,
        checkInsLoaded = loaded != null,
        hasOnboarded = saved?.hasOnboarded == true,
        billingLoading = isLoading,
        subscribed = subscribed,
        firstCheckInGrace = grace,
        hasCheckIns = !loaded.isNullOrEmpty(),
        access = access,
        freeHardShift = freeHardShift,
        mapLoaded = map != null,
        mapHasResult = map?.latest != null,
        snapshotSkipped = saved?.snapshotSkipped == true,
        snapshotStep = snapshotStep,
    )
    val hasAccess = facts.hasAccess
    // docs/SHIFTBLOOM-FIRST-WEEK.md D.14: the personal paywall (with a map result) was shown, so a
    // subscription bought there keeps its plan (the standard plan, 3 days a week; SB-02) when no plan is saved yet.
    var personalPaywallShown by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(hasAccess, personalPaywallShown) {
        if (AppEdition.isNurse && hasAccess && personalPaywallShown) {
            viewModel.saveSnapshotPlanIfNone(com.burnoutguard.core.NurseMapPlan.STANDARD)
            personalPaywallShown = false
        }
    }
    val onPersonalPaywall = { personalPaywallShown = true }
    when (rootRoute(facts)) {
        RootRoute.LOADING -> Loading()
        RootRoute.ONBOARDING -> OnboardingScreen { wants, allowed, hour, minute ->
            viewModel.completeOnboarding(wants && allowed, hour, minute)
        }
        RootRoute.MAIN_TABS -> MainTabs(viewModel, subscriptions, contentUpdater, appUpdates, openRequests, onOpenHandled, firstSession = !hasAccess)
        RootRoute.FREE_HARD_SHIFT -> FreeHardShift(viewModel, onClose = { freeHardShift = false })
        RootRoute.SNAPSHOT -> NurseSnapshot(viewModel, subscriptions, map ?: NurseMapRecord(), today, snapshotStep, openHardShift, onPersonalPaywall) { snapshotStep = it }
        RootRoute.FIRST_CHECK_IN -> CheckInFlowScreen(existing = null, canCancel = false, onCancel = {}) { answers ->
            viewModel.save(answers, firstCheckIn = true)
        }
        // Shiftbloom (SB-04): never a bare paywall; the free home, with "See plans".
        RootRoute.YOUR_SHIFTBLOOM -> YourShiftbloom(
            viewModel, subscriptions, contentUpdater, appUpdates, access ?: AccessState.NEVER_SUBSCRIBED, map ?: NurseMapRecord(), today, onPersonalPaywall,
        )
        RootRoute.PAYWALL -> Paywall(subscriptions, onBack = null, nurseMap = map ?: NurseMapRecord(), today = today, onAfterHardShift = openHardShift)
    }
    LifetimeOverSubscriptionNotice(subscriptions)
}

/**
 * Shiftbloom's "Your Shiftbloom" (docs/SHIFTBLOOM-TRUST.md SB-04) with the free screens it opens:
 * today's check-in, After a hard shift, Three good things, My shifts and the license list and
 * detail (read-only), Trends with the map results (read-only), Settings with Time off, the story
 * and the sources, Export and Delete. Every source link opens its source. "See plans" opens the
 * paywall, which closes back here.
 */
@Composable
internal fun YourShiftbloom(
    viewModel: AppViewModel,
    subscriptions: SubscriptionManager,
    contentUpdater: ContentUpdater,
    appUpdates: AppUpdateController,
    access: AccessState,
    map: NurseMapRecord,
    today: DayKey,
    onPersonalPaywall: () -> Unit,
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var stack by rememberSaveable { mutableStateOf("") }
    val page = FreePages.top(stack)
    val open: (String) -> Unit = { stack = FreePages.open(stack, it) }
    val back = { stack = FreePages.back(stack) }
    val seePlans = { open(FreePages.PLANS) }
    val openSource: (String) -> Unit = { open(FreePages.sources(it)) }
    val openAlertSources: (List<String>) -> Unit = { open(FreePages.alertSources(it)) }
    if (page != null) BackHandler { back() }
    when {
        page == null -> YourShiftbloomScreen(
            state = access,
            onCheckIn = { open(FreePages.CHECK_IN) },
            onHardShift = { open(FreePages.HARD_SHIFT) },
            onGoodThings = { open(FreePages.GOOD_THINGS) },
            onShifts = { open(FreePages.SHIFTS) },
            onLicenses = { open(FreePages.LICENSES) },
            onHistory = { open(FreePages.HISTORY) },
            onSettings = { open(FreePages.SETTINGS) },
            onExport = { uri -> viewModel.exportData(context.contentResolver, uri) },
            onDelete = { deleteAndRecheck(viewModel, subscriptions, scope) },
            onSeePlans = seePlans,
            onRetry = {
                scope.launch {
                    subscriptions.refreshEntitlement()
                    subscriptions.loadProducts()
                }
            },
        )
        page == FreePages.CHECK_IN -> {
            val existing by viewModel.todaysCheckIn.collectAsStateWithLifecycle()
            val scheduled by viewModel.yesterdaysScheduledShift.collectAsStateWithLifecycle()
            val scheduledLength by viewModel.yesterdaysScheduledLength.collectAsStateWithLifecycle()
            CheckInFlowScreen(
                existing = existing, canCancel = true, onCancel = back, scheduledShift = scheduled, scheduledLength = scheduledLength,
                onHardShift = { answers ->
                    if (answers != null) viewModel.save(answers)
                    stack = FreePages.replace(stack, FreePages.HARD_SHIFT)
                },
            ) { answers ->
                viewModel.save(answers)
                back()
            }
        }
        page == FreePages.HARD_SHIFT -> FreeHardShift(viewModel, onClose = back)
        page == FreePages.GOOD_THINGS -> {
            val goodThings by viewModel.goodThings.collectAsStateWithLifecycle()
            var writing by rememberSaveable { mutableStateOf(false) }
            goodThings?.let { record ->
                AppScreen(title = stringResource(R.string.your_row_good_things_nurse), onBack = back) {
                    GoodThingsCard(
                        record, today, onWrite = { writing = true }, onOpenSource = openSource,
                        onSetReminder = viewModel::setGoodThingsReminder, onSetReminderTime = viewModel::setGoodThingsReminderTime,
                    )
                }
                if (writing) {
                    GoodThingsSheet(record.entry(today), onDismiss = { writing = false }) { items ->
                        viewModel.saveGoodThings(today, items)
                        writing = false
                    }
                }
            }
        }
        page == FreePages.SHIFTS -> {
            val roster by viewModel.shiftRoster.collectAsStateWithLifecycle()
            val planner by viewModel.shiftSleep.collectAsStateWithLifecycle()
            AppScreen(title = stringResource(R.string.your_row_shifts_nurse), onBack = back) {
                roster?.let {
                    MyShiftsCard(
                        it, planner?.settings?.commute ?: com.burnoutguard.core.ShiftSleepSettings.DEFAULT_COMMUTE, java.time.ZonedDateTime.now(),
                        onSaveShift = { _, _ -> }, onSetReminders = { false }, onLoadShift = {}, onOpenSource = openSource,
                        onOpenSources = openAlertSources, readOnly = true, onSeePlans = seePlans,
                    )
                }
            }
        }
        page == FreePages.LICENSES -> {
            val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
            AppScreen(title = stringResource(R.string.your_row_licenses_nurse), onBack = back) {
                tools?.let { CredentialsCard(it, today, onAdd = seePlans, onOpen = { id -> open(FreePages.license(id)) }, readOnly = true, onSeePlans = seePlans) }
            }
        }
        FreePages.licenseId(page) != null -> {
            val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
            val record = tools
            val credential = record?.credential(FreePages.licenseId(page).orEmpty())
            if (record != null && credential != null) {
                CredentialDetailScreen(
                    credential = credential, record = record, today = today,
                    onAddCe = {}, onRenew = {}, onDelete = {}, onSetReminders = { false }, onBack = back,
                    readOnly = true, onSeePlans = seePlans,
                )
            } else if (record != null) {
                // Deleted meanwhile (Delete all my data): back to the list.
                LaunchedEffect(Unit) { back() }
            }
        }
        page == FreePages.HISTORY -> {
            val checkIns by viewModel.checkIns.collectAsStateWithLifecycle()
            val report by viewModel.report.collectAsStateWithLifecycle()
            Column(Modifier.fillMaxSize().background(Burnout.colors.background)) {
                BackRowFree(back)
                TrendsScreen(
                    checkIns, today, report,
                    burnoutMapLatest = map.latest,
                    burnoutMapPrevious = map.previousResult,
                    // The map results stay readable (SB-04); the map's tools are part of a plan.
                    onOpenBurnoutMap = { open(FreePages.MAP_RESULTS) },
                )
            }
        }
        page == FreePages.MAP_RESULTS -> MapResultsReadOnlyScreen(map, onSeePlans = seePlans, onBack = back)
        page == FreePages.SETTINGS -> SettingsHost(
            viewModel, subscriptions, contentUpdater, appUpdates,
            onOpenInsights = {},
            onOpenStory = { open(FreePages.STORY) },
            onOpenSources = { open(FreePages.sources()) },
            onOpenTimeOff = { open(FreePages.TIME_OFF) },
            onBack = back,
        )
        page == FreePages.TIME_OFF -> TimeOffHost(viewModel, onBack = back)
        page == FreePages.STORY -> FounderStoryScreen(onBack = back)
        FreePages.alertSourceIds(page) != null ->
            AlertSourcesScreen(FreePages.alertSourceIds(page).orEmpty(), onOpenSource = openSource, onBack = back)
        FreePages.sourcesFocus(page) != null -> Box(Modifier.fillMaxSize().background(Burnout.colors.background)) {
            SourcesScreen(FreePages.sourcesFocus(page)?.ifEmpty { null }, onBack = back)
        }
        page == FreePages.PLANS -> {
            if (map.latest != null) LaunchedEffect(Unit) { onPersonalPaywall() }
            Paywall(
                subscriptions, onBack = back, nurseMap = map, today = today,
                onAfterHardShift = { stack = FreePages.replace(stack, FreePages.HARD_SHIFT) }, viewModel = viewModel,
            )
        }
        else -> LaunchedEffect(page) { back() }
    }
}

/**
 * Delete all my data. Shiftbloom's Delete also clears the stored access facts (0.2), so it asks
 * Google Play again straight away: a subscriber keeps her plan when Play answers. With no signal
 * nothing can confirm it, so she has the free home until it does (her paid data is gone anyway).
 */
private fun deleteAndRecheck(viewModel: AppViewModel, subscriptions: SubscriptionManager, scope: kotlinx.coroutines.CoroutineScope) {
    val delete = viewModel.deleteAllData()
    if (!AppEdition.isNurse) return
    scope.launch {
        delete.join()
        subscriptions.refreshEntitlement()
    }
}

@Composable
private fun BackRowFree(onBack: () -> Unit) {
    Box(Modifier.windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))) {
        com.burnoutguard.app.ui.components.LinkButton(stringResource(R.string.back), onBack, Modifier.padding(horizontal = 8.dp))
    }
}

/**
 * "After a hard shift" without a subscription (it is free for everyone): opened from the
 * paywall, with its breathing session and sources over it. "Plan tonight's sleep" needs a plan,
 * so it goes back to the paywall.
 */
@Composable
private fun FreeHardShift(viewModel: AppViewModel, onClose: () -> Unit) {
    // Over the steps, so the feelings and note chosen so far are kept: "breathing" or a source id.
    var over by rememberSaveable { mutableStateOf<String?>(null) }
    Box(Modifier.fillMaxSize()) {
        HardShiftScreen(
            onClose = onClose,
            onOpenBreathing = { over = FREE_BREATHING },
            onOpenSleep = onClose,
            onSave = viewModel::saveHardShift,
            onOpenSource = { over = it },
        )
        when (val shown = over) {
            null -> Unit
            FREE_BREATHING -> {
                BackHandler { over = null }
                GuidedSessionScreen(
                    session = GuidedSessions.pacedBreathing,
                    onComplete = viewModel::recordBreathingSession,
                    onClose = { over = null },
                )
            }
            else -> {
                BackHandler { over = null }
                Box(Modifier.fillMaxSize().background(Burnout.colors.background)) {
                    SourcesScreen(shown, onBack = { over = null })
                }
            }
        }
    }
}

private const val FREE_BREATHING = "breathing"

/** The snapshot's pages (null is the intro). */
private object SnapshotStep {
    const val QUESTIONS = "questions"
    const val RESULT = "result"
    const val PAYWALL = "paywall"
    /** Skipped, or "Not now": on to the first check-in. */
    const val DONE = SNAPSHOT_DONE
}

/**
 * Intro, then the map's question pages, then "Your burnout snapshot". "Start my 12-week
 * plan" goes to the personal paywall; "Not now" and "Skip for now" go on to the first
 * check-in. The answers are saved as an ordinary map result.
 */
@Composable
private fun NurseSnapshot(
    viewModel: AppViewModel,
    subscriptions: SubscriptionManager,
    saved: NurseMapRecord,
    today: DayKey,
    step: String?,
    onAfterHardShift: (() -> Unit)?,
    onPersonalPaywall: () -> Unit,
    onStep: (String?) -> Unit,
) {
    // The result as just answered, so the snapshot never waits for the save.
    var answered by rememberSaveable { mutableStateOf<String?>(null) }
    val record = saved.takeIf { it.latest != null } ?: NurseMapRecord.decode(answered)
    when (step) {
        null -> SnapshotIntroScreen(
            onStart = { onStep(SnapshotStep.QUESTIONS) },
            onSkip = {
                viewModel.skipSnapshot()
                onStep(SnapshotStep.DONE)
            },
        )
        // The free snapshot starts the Quick check directly, without the Quick or Full choice
        // (docs/NURSE-MAP.md §12, docs/SHIFTBLOOM-FIRST-WEEK.md A.3).
        SnapshotStep.QUESTIONS -> BurnoutMapQuestionsScreen(
            initial = saved.profile,
            onCancel = { onStep(null) },
            defaultCheck = MapCheck.QUICK,
            startWith = MapCheck.QUICK,
            onlyQuickAnswered = saved.onlyQuickAnswered,
            onDone = { profile, answers, comparison, check ->
                val e = viewModel.saveNurseMap(profile, answers, comparison, check)
                answered = NurseMapRecord().adding(
                    profile, NurseMapResult(today, e.cbiScore, e.likelihood, e.percentile, e.level, comparison, check),
                ).encode()
                onStep(SnapshotStep.RESULT)
            },
        )
        SnapshotStep.RESULT -> SnapshotScreen(
            record = record,
            today = today,
            onStartPlan = { onStep(SnapshotStep.PAYWALL) },
            onNotNow = { onStep(SnapshotStep.DONE) },
        )
        else -> {
            if (record.latest != null) LaunchedEffect(Unit) { onPersonalPaywall() }
            // SB-04: the plan's paywall can be closed; closing it is "Not now" (on to the first check-in).
            Paywall(
                subscriptions, onBack = { onStep(SnapshotStep.DONE) }, nurseMap = record, today = today,
                onAfterHardShift = onAfterHardShift, viewModel = viewModel,
            )
        }
    }
}

fun AppViewModel.save(answers: CheckInAnswers, firstCheckIn: Boolean = false) = saveCheckIn(
    sleep = answers.sleep,
    energy = answers.energy,
    mood = answers.mood,
    bodySignals = answers.bodySignals,
    hadDowntime = answers.hadDowntime,
    tookLunchBreak = answers.tookLunchBreak,
    firstCheckIn = firstCheckIn,
    shift = answers.shift,
    shiftLength = answers.shiftLength,
    stayedLate = answers.stayedLate,
)

@Composable
private fun Loading() {
    val description = stringResource(R.string.loading)
    Box(Modifier.fillMaxSize().background(Burnout.colors.background), contentAlignment = Alignment.Center) {
        CircularProgressIndicator(Modifier.semantics { contentDescription = description }, color = Burnout.colors.accent)
    }
}

@Composable
private fun Paywall(
    subscriptions: SubscriptionManager,
    onBack: (() -> Unit)?,
    nurseMap: NurseMapRecord = NurseMapRecord(),
    today: DayKey = DayKey.today(),
    onAfterHardShift: (() -> Unit)? = null,
    /** Shiftbloom: Export and Delete under Restore, with no plan needed (SB-04). */
    viewModel: AppViewModel? = null,
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val productsState by subscriptions.productsState.collectAsStateWithLifecycle()
    val plans by subscriptions.plans.collectAsStateWithLifecycle()
    val purchasing by subscriptions.isPurchasing.collectAsStateWithLifecycle()
    val error by subscriptions.errorMessage.collectAsStateWithLifecycle()
    val pending by subscriptions.purchasePending.collectAsStateWithLifecycle()
    PaywallScreen(
        plans = plans,
        isPurchasing = purchasing,
        errorMessage = error,
        showDebugBypass = BuildConfig.DEBUG,
        onPurchase = { id -> (context as? Activity)?.let { subscriptions.purchase(it, id) } },
        onReload = { scope.launch { subscriptions.loadProducts() } },
        // Shiftbloom's paywall shows a pending Lifetime in its own line, so Restore adds no alert.
        onRestore = { scope.launch { subscriptions.restore(pendingShownInline = AppEdition.isNurse) } },
        onOpenTerms = { openUrl(context, AppLinks.TERMS) },
        onOpenPrivacy = { openUrl(context, AppLinks.PRIVACY) },
        onDebugBypass = { subscriptions.setDebugBypass(true) },
        onDismissError = subscriptions::clearError,
        onBack = onBack,
        nurseMap = nurseMap,
        today = today,
        onAfterHardShift = onAfterHardShift,
        productsState = productsState,
        onExport = viewModel?.let { vm -> { uri: android.net.Uri -> vm.exportData(context.contentResolver, uri) } },
        onDelete = viewModel?.let { vm -> { vm.deleteAllData(); Unit } },
        purchasePending = pending,
    )
}

/**
 * Shiftbloom: shown once, right after Lifetime is bought while a subscription still renews.
 * It points to Google Play's subscription page and never cancels anything itself.
 */
@Composable
private fun LifetimeOverSubscriptionNotice(subscriptions: SubscriptionManager) {
    val show by subscriptions.lifetimeOverSubscription.collectAsStateWithLifecycle()
    if (!AppEdition.isNurse || !show) return
    val context = LocalContext.current
    LifetimeOverSubscriptionDialog(
        onManage = {
            subscriptions.lifetimeNoticeShown()
            openUrl(context, AppLinks.manageSubscription(context.packageName, SubscriptionManager.PRODUCT_ID))
        },
        onDismiss = subscriptions::lifetimeNoticeShown,
    )
}

@Composable
private fun MainTabs(
    viewModel: AppViewModel,
    subscriptions: SubscriptionManager,
    contentUpdater: ContentUpdater,
    appUpdates: AppUpdateController,
    openRequests: StateFlow<String?>,
    onOpenHandled: () -> Unit,
    firstSession: Boolean,
) {
    val nav = rememberNavController()
    val backStack by nav.currentBackStackEntryAsState()
    val route = backStack?.destination?.route
    val nurse = AppEdition.isNurse
    val tabs = if (nurse) NURSE_TABS else TABS
    val showBar = tabs.any { it.route == route }
    // Shiftbloom: Trends or Outlook under Insights, remembered while the app runs.
    var insightsPage by rememberSaveable { mutableStateOf(InsightsPage.TRENDS) }
    val openRequest by openRequests.collectAsStateWithLifecycle()
    val updateBanner by appUpdates.banner.collectAsStateWithLifecycle()
    val onUpdate = rememberUpdateHandler(appUpdates)
    val context = LocalContext.current

    LaunchedEffect(openRequest) {
        when (openRequest) {
            Routes.TRENDS -> {
                if (nurse) {
                    insightsPage = InsightsPage.TRENDS
                    nav.selectTab(Routes.INSIGHTS_TAB)
                } else {
                    nav.selectTab(Routes.TRENDS)
                }
                onOpenHandled()
            }
            // Shiftbloom's evening reminder: the Three good things entry, over My plan.
            Routes.GOOD_THINGS -> {
                if (nurse) {
                    nav.selectTab(Routes.PLAN)
                    viewModel.openGoodThings()
                }
                onOpenHandled()
            }
            // Shiftbloom's Next shift widget: the Sleep tab.
            Routes.SLEEP -> {
                if (nurse) nav.selectTab(Routes.SLEEP)
                onOpenHandled()
            }
            // Shiftbloom's licence and certification reminders: the Learn tab.
            Routes.LEARN -> {
                if (nurse) nav.selectTab(Routes.LEARN)
                onOpenHandled()
            }
            // The widget's "Check in" button: straight into the check-in flow, over Today.
            Routes.CHECK_IN -> {
                nav.selectTab(Routes.TODAY)
                nav.navigate(Routes.CHECK_IN) { launchSingleTop = true }
                onOpenHandled()
            }
        }
    }
    // Shiftbloom: actions earn care points only with a subscription.
    LaunchedEffect(firstSession) { viewModel.setProgressAccess(nurse && !firstSession) }
    // First session without a subscription: leaving Today ends the free look.
    LaunchedEffect(route, firstSession) {
        if (firstSession && endsFreeLook(route)) {
            viewModel.endFirstCheckInGrace()
        }
    }

    Box(Modifier.fillMaxSize()) {
    Scaffold(
        containerColor = Burnout.colors.background,
        contentWindowInsets = WindowInsets(0),
        bottomBar = {
            if (showBar && nurse) {
                NurseTabBar(route) { nav.selectTab(it) }
            } else if (showBar) {
                NavigationBar(containerColor = Burnout.colors.card) {
                    TABS.forEach { tab ->
                        NavigationBarItem(
                            selected = route == tab.route,
                            onClick = { nav.selectTab(tab.route) },
                            icon = { Icon(painterResource(tab.icon), contentDescription = null) },
                            label = {
                                // As in Shiftbloom's tab bar: labels stop growing at 130% so they stay whole.
                                val density = LocalDensity.current
                                val labelDensity = Density(density.density, fontScale = minOf(density.fontScale, MAX_TAB_LABEL_FONT_SCALE))
                                androidx.compose.runtime.CompositionLocalProvider(LocalDensity provides labelDensity) {
                                    Text(stringResource(tab.label), maxLines = 1)
                                }
                            },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = Burnout.colors.accent,
                                selectedTextColor = Burnout.colors.accent,
                                indicatorColor = Burnout.colors.accent.copy(alpha = 0.15f),
                                unselectedIconColor = Burnout.colors.secondaryText,
                                unselectedTextColor = Burnout.colors.secondaryText,
                            ),
                        )
                    }
                }
            }
        },
    ) { padding ->
        NavHost(
            navController = nav,
            startDestination = Routes.TODAY,
            modifier = Modifier.padding(padding).consumeWindowInsets(padding),
        ) {
            composable(Routes.TODAY) {
                val today by viewModel.today.collectAsStateWithLifecycle()
                val checkIn by viewModel.todaysCheckIn.collectAsStateWithLifecycle()
                val nudge by viewModel.todaysNudge.collectAsStateWithLifecycle()
                val report by viewModel.report.collectAsStateWithLifecycle()
                val outlook by viewModel.outlook.collectAsStateWithLifecycle()
                val error by viewModel.errorMessage.collectAsStateWithLifecycle()
                val checkIns by viewModel.checkIns.collectAsStateWithLifecycle()
                val burnoutMap by viewModel.nurseMap.collectAsStateWithLifecycle()
                val goodThings by viewModel.goodThings.collectAsStateWithLifecycle()
                val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
                val newMilestone by viewModel.newMilestone.collectAsStateWithLifecycle()
                val progress by viewModel.careProgress.collectAsStateWithLifecycle()
                val progressRecord by viewModel.progressRecord.collectAsStateWithLifecycle()
                val shieldUsed by viewModel.shieldUsed.collectAsStateWithLifecycle()
                val savedSettings by viewModel.settings.collectAsStateWithLifecycle()
                val roster by viewModel.shiftRoster.collectAsStateWithLifecycle()
                val plannerSaved by viewModel.shiftSleep.collectAsStateWithLifecycle()
                val commute = plannerSaved?.settings?.commute ?: com.burnoutguard.core.ShiftSleepSettings.DEFAULT_COMMUTE
                val now = java.time.ZonedDateTime.now()
                TodayScreen(
                    today = today,
                    checkIn = checkIn,
                    nudge = nudge,
                    streak = report.checkInStreak,
                    outlook = outlook,
                    errorMessage = error,
                    onDismissError = viewModel::clearError,
                    onStartCheckIn = { nav.navigate(Routes.CHECK_IN) },
                    onStartBreathing = { nav.navigate(Routes.BREATHING) },
                    onScheduleLunch = viewModel::scheduleLunchReminder,
                    // Shiftbloom: the break nudge aims 4 hours into the next shift in My shifts (B.5).
                    onScheduleBreak = if (nurse) ({ viewModel.scheduleShiftBreakReminder() }) else viewModel::scheduleBreakReminder,
                    updateBanner = updateBanner.withoutTestBuild(),
                    onUpdate = onUpdate,
                    onRestartForUpdate = appUpdates::completeUpdate,
                    // Oldest first, so the last one is the latest.
                    latestShift = checkIns.lastOrNull()?.shift,
                    burnoutMap = burnoutMap,
                    onOpenBurnoutMap = { nav.navigate(Routes.MAP) },
                    onRetakeBurnoutMap = { nav.navigate(Routes.MAP_QUESTIONS) },
                    onOpenResearch = { nav.navigate(Routes.MAP_RESEARCH) },
                    onOpenStep = { nav.openPlanStep(it) },
                    onOpenMyPlan = { nav.selectTab(Routes.PLAN) },
                    onOpenUnwind = { nav.navigate(Routes.MAP_UNWIND) },
                    onOpenSleep = { nav.selectTab(Routes.SLEEP) },
                    onOpenSettings = { nav.navigate(Routes.SETTINGS) },
                    goodThingsDone = if (nurse) goodThings?.isDone(today) else null,
                    onWriteGoodThings = {
                        nav.selectTab(Routes.PLAN)
                        viewModel.openGoodThings()
                    },
                    onOpenHardShift = if (nurse) ({ nav.navigate(Routes.HARD_SHIFT) }) else null,
                    showHardShiftCard = nurse && tools?.showsHardShiftCard(today) == true,
                    onHardShiftOk = viewModel::dismissHardShiftCard,
                    // Milestones are for subscribers.
                    newMilestone = if (nurse && !firstSession) newMilestone else null,
                    onOpenMilestone = {
                        viewModel.dismissNewMilestone()
                        // A happy moment: the store review policy decides (docs/SHIFTBLOOM-GROWTH.md).
                        viewModel.reviewMoment(ReviewMoment.MILESTONE, context as? Activity)
                        insightsPage = InsightsPage.TRENDS
                        nav.selectTab(Routes.INSIGHTS_TAB)
                    },
                    onMilestoneShown = { viewModel.milestoneShown() },
                    // Care points are for subscribers.
                    progress = if (nurse && !firstSession) progress else null,
                    onOpenProgress = { nav.navigate(Routes.PROGRESS) },
                    shieldUsedOn = if (nurse && !firstSession) shieldUsed else null,
                    onShieldRowShown = { viewModel.shieldUsedShown() },
                    offerReminder = nurse && savedSettings?.reminderCardPending == true,
                    onAnswerReminder = viewModel::answerReminderCard,
                    breakIntoShift = nurse && roster?.let { com.burnoutguard.app.rosterBreakReminder(it, commute, now) } != null,
                    shiftInProgress = nurse && roster?.let { com.burnoutguard.app.rosterShiftInProgress(it, commute, now) } == true,
                    onOpenOneMinuteBreathing = { nav.navigate(Routes.BREATHING) },
                    // SB-10: Simple mode and the Time off line.
                    simpleMode = nurse && progressRecord?.simpleMode == true,
                    timeOff = if (nurse) progressRecord?.timeOff?.let { com.burnoutguard.core.TimeOffRange.current(it, today) } else null,
                )
            }
            // Shiftbloom's Unwind games (docs/PRODUCT-nurse.md). Burnout Guard has no such screens.
            if (AppEdition.isNurse) {
                composable(UnwindGame.BUBBLES.route) { BubblePopScreen(onClose = { nav.popBackStack() }, onFinished = viewModel::recordUnwindGame) }
                composable(UnwindGame.MATCH.route) { CalmMatchScreen(onClose = { nav.popBackStack() }, onFinished = viewModel::recordUnwindGame) }
                composable(UnwindGame.GARDEN.route) {
                    BreathingGardenScreen(
                        // The same breathing-log call as the breathing exercise, so it counts for What if; an Unwind game for care points.
                        onComplete = { viewModel.recordBreathingSession(CareKind.UNWIND) },
                        onClose = { nav.popBackStack() },
                    )
                }
                composable(Routes.PROGRESS) {
                    val progress by viewModel.careProgress.collectAsStateWithLifecycle()
                    val today by viewModel.today.collectAsStateWithLifecycle()
                    progress?.let { loaded ->
                        YourProgressScreen(
                            progress = loaded,
                            today = today,
                            onBack = { nav.popBackStack() },
                            // Milestones sit on Insights, under Your month.
                            onOpenMilestones = {
                                insightsPage = InsightsPage.TRENDS
                                nav.selectTab(Routes.INSIGHTS_TAB)
                            },
                            onOpenSource = { nav.navigate(Routes.sources(it)) },
                            onShare = { ProgressShare.shareProgress(context, viewModel.shareCardData()) },
                            onInvite = { ProgressShare.invite(context) },
                        )
                    }
                }
                burnoutMapRoutes(nav, viewModel)
                nurseTabRoutes(nav, viewModel, hasAccess = !firstSession)
                nurseToolsRoutes(nav, viewModel)
                composable(Routes.INSIGHTS_TAB) {
                    val checkIns by viewModel.checkIns.collectAsStateWithLifecycle()
                    val today by viewModel.today.collectAsStateWithLifecycle()
                    val report by viewModel.report.collectAsStateWithLifecycle()
                    val weekReview by viewModel.weekReview.collectAsStateWithLifecycle()
                    val outlook by viewModel.outlook.collectAsStateWithLifecycle()
                    val settings by viewModel.settings.collectAsStateWithLifecycle()
                    val goodThings by viewModel.goodThings.collectAsStateWithLifecycle()
                    val breathingDays by viewModel.breathingDays.collectAsStateWithLifecycle()
                    val burnoutMap by viewModel.nurseMap.collectAsStateWithLifecycle()
                    val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
                    val roster by viewModel.shiftRoster.collectAsStateWithLifecycle()
                    val milestones by viewModel.milestones.collectAsStateWithLifecycle()
                    val seenMilestones by viewModel.seenMilestones.collectAsStateWithLifecycle()
                    val progress by viewModel.careProgress.collectAsStateWithLifecycle()
                    val insightsProgressRecord by viewModel.progressRecord.collectAsStateWithLifecycle()
                    InsightsTabScreen(
                        page = insightsPage,
                        onPage = { insightsPage = it },
                        onOpenSettings = { nav.navigate(Routes.SETTINGS) },
                        checkIns = checkIns,
                        today = today,
                        report = report,
                        weekReview = weekReview,
                        onOpenWeekReview = { nav.navigate(Routes.WEEK_REVIEW) },
                        outlook = outlook,
                        savedField = settings?.professionalField.orEmpty(),
                        onHowItWorks = { nav.navigate(Routes.HOW_IT_WORKS) },
                        onOpenWhatIf = { nav.navigate(Routes.whatIf(it)) },
                        onOpenSource = { nav.navigate(Routes.sources(it)) },
                        goodThings = goodThings?.entries.orEmpty(),
                        sessions = breathingDays,
                        mapResults = burnoutMap.results,
                        // Hours and pay is for subscribers.
                        pay = if (firstSession) null else tools?.pay,
                        roster = roster ?: com.burnoutguard.core.ShiftRoster(),
                        onOpenPaySettings = { nav.navigate(Routes.PAY_SETTINGS) },
                        onPickUp = { nav.navigate(Routes.pickUp()) },
                        hardShifts = tools?.hardShiftDays.orEmpty(),
                        // Milestones are for subscribers.
                        milestones = if (firstSession) null else milestones,
                        seenMilestones = seenMilestones,
                        // Care points are for subscribers; Simple mode (SB-10) hides the Your progress tile.
                        progress = if (firstSession || insightsProgressRecord?.simpleMode == true) null else progress,
                        onOpenProgress = { nav.navigate(Routes.PROGRESS) },
                    )
                }
                composable(Routes.SHIFT_SLEEP) {
                    val stored by viewModel.shiftSleep.collectAsStateWithLifecycle()
                    val checkIns by viewModel.checkIns.collectAsStateWithLifecycle()
                    stored?.let { shiftSleep ->
                        ShiftSleepScreen(
                            saved = shiftSleep.settings,
                            // Oldest first, so the last one is the latest.
                            latestShift = checkIns.lastOrNull()?.shift,
                            onChange = { viewModel.saveShiftSleep(it) },
                            onOpenSource = { nav.navigate(Routes.sources(it)) },
                            onBack = { nav.popBackStack() },
                        )
                    }
                }
            }
            composable(Routes.CHECK_IN) {
                val existing by viewModel.todaysCheckIn.collectAsStateWithLifecycle()
                val scheduled by viewModel.yesterdaysScheduledShift.collectAsStateWithLifecycle()
                val scheduledLength by viewModel.yesterdaysScheduledLength.collectAsStateWithLifecycle()
                CheckInFlowScreen(
                    existing = existing, canCancel = true, onCancel = { nav.popBackStack() }, scheduledShift = scheduled,
                    scheduledLength = scheduledLength,
                    // Shiftbloom: the lowest mood offers "After a hard shift", saving the check-in first when it is complete.
                    onHardShift = if (nurse) {
                        { answers ->
                            if (answers != null) {
                                viewModel.save(answers)
                                nav.navigate(Routes.HARD_SHIFT) { popUpTo(Routes.CHECK_IN) { inclusive = true } }
                            } else {
                                nav.navigate(Routes.HARD_SHIFT)
                            }
                        }
                    } else {
                        null
                    },
                ) { answers ->
                    viewModel.save(answers)
                    nav.popBackStack()
                }
            }
            composable(Routes.BREATHING) {
                BreathingScreen(
                    onFinishedAllBreaths = viewModel::recordBreathingSession,
                    onClose = { nav.popBackStack() },
                )
            }
            composable(Routes.TRENDS) {
                val checkIns by viewModel.checkIns.collectAsStateWithLifecycle()
                val today by viewModel.today.collectAsStateWithLifecycle()
                val report by viewModel.report.collectAsStateWithLifecycle()
                val weekReview by viewModel.weekReview.collectAsStateWithLifecycle()
                val burnoutMap by viewModel.nurseMap.collectAsStateWithLifecycle()
                TrendsScreen(
                    checkIns, today, report, weekReview,
                    onOpenWeekReview = { nav.navigate(Routes.WEEK_REVIEW) },
                    burnoutMapLatest = burnoutMap.latest,
                    burnoutMapPrevious = burnoutMap.previousResult,
                    onOpenBurnoutMap = { nav.navigate(if (burnoutMap.latest == null) Routes.MAP_QUESTIONS else Routes.MAP) },
                )
            }
            composable(Routes.WEEK_REVIEW) {
                val weekReview by viewModel.weekReview.collectAsStateWithLifecycle()
                WeekReviewScreen(weekReview, onBack = { nav.popBackStack() })
            }
            composable(Routes.OUTLOOK) {
                val outlook by viewModel.outlook.collectAsStateWithLifecycle()
                val settings by viewModel.settings.collectAsStateWithLifecycle()
                OutlookScreen(
                    outlook = outlook,
                    savedField = settings?.professionalField.orEmpty(),
                    onHowItWorks = { nav.navigate(Routes.HOW_IT_WORKS) },
                    onOpenWhatIf = { nav.navigate(Routes.whatIf(it)) },
                    onOpenSource = { nav.navigate(Routes.sources(it)) },
                )
            }
            composable(Routes.HOW_IT_WORKS) { HowItWorksScreen(onBack = { nav.popBackStack() }) }
            composable(Routes.WHAT_IF, arguments = listOf(navArgument("kind") { type = NavType.StringType })) { entry ->
                val kind = WhatIfKind.entries.firstOrNull { it.name == entry.arguments?.getString("kind") } ?: WhatIfKind.LUNCH
                val results by viewModel.whatIf.collectAsStateWithLifecycle()
                val choices by viewModel.whatIfChoices.collectAsStateWithLifecycle()
                WhatIfScreen(
                    kind = kind,
                    result = results[kind],
                    choice = choices[kind] ?: DayChoice(),
                    onCurrentChange = { viewModel.setWhatIfCurrent(kind, it) },
                    onTargetChange = { value, current -> viewModel.setWhatIfTarget(kind, value, current) },
                    onOpenSource = { nav.navigate(Routes.sources(it)) },
                    onBack = { nav.popBackStack() },
                )
            }
            composable(Routes.LIBRARY) {
                LibraryScreen(
                    onOpenArticle = { nav.navigate(Routes.article(it)) },
                    onOpenSource = { nav.navigate(Routes.sources(it)) },
                    onOpenResearch = if (AppEdition.isNurse) ({ nav.navigate(Routes.MAP_RESEARCH) }) else null,
                    onOpenWhatHelps = if (AppEdition.isNurse) ({ nav.navigate(Routes.MAP_HELPS) }) else null,
                    onOpenShiftSleep = if (AppEdition.isNurse) ({ nav.navigate(Routes.SHIFT_SLEEP) }) else null,
                )
            }
            composable(Routes.ARTICLE, arguments = listOf(navArgument("id") { type = NavType.StringType })) { entry ->
                ArticleScreen(entry.arguments?.getString("id").orEmpty(), onBack = { nav.popBackStack() })
            }
            composable(
                Routes.SOURCES,
                arguments = listOf(navArgument("entry") { type = NavType.StringType; nullable = true; defaultValue = null }),
            ) { entry ->
                SourcesScreen(entry.arguments?.getString("entry"), onBack = { nav.popBackStack() })
            }
            composable(Routes.SETTINGS) {
                SettingsHost(
                    viewModel, subscriptions, contentUpdater, appUpdates,
                    onOpenInsights = { nav.navigate(Routes.INSIGHTS) },
                    onOpenStory = { nav.navigate(Routes.STORY) },
                    onOpenSources = { nav.navigate(Routes.sources()) },
                    onOpenTimeOff = { nav.navigate(Routes.TIME_OFF) },
                    // Shiftbloom: a pushed screen from the gear, with a back button.
                    onBack = if (nurse) ({ nav.popBackStack() }) else null,
                )
            }
            if (nurse) {
                composable(Routes.TIME_OFF) { TimeOffHost(viewModel, onBack = { nav.popBackStack() }) }
            }
            // Shiftbloom has no insights setting, so its preview is not reachable (SB-03).
            if (!nurse) {
                composable(Routes.INSIGHTS) {
                    val settings by viewModel.settings.collectAsStateWithLifecycle()
                    val insight by viewModel.insightPreview.collectAsStateWithLifecycle()
                    settings?.let { saved ->
                        InsightsPreviewScreen(
                            settings = saved,
                            insight = insight,
                            onSetField = { viewModel.setProfessionalField(it) },
                            onBack = { nav.popBackStack() },
                        )
                    }
                }
            }
            composable(Routes.STORY) { FounderStoryScreen(onBack = { nav.popBackStack() }) }
        }
    }
    // Shiftbloom: "+10 care points", the goal moment and the level-up sheet, over every screen.
    if (nurse) {
        val moments by viewModel.careMoments.collectAsStateWithLifecycle()
        val careRecord by viewModel.progressRecord.collectAsStateWithLifecycle()
        CareMomentsHost(
            moments,
            onDone = viewModel::careMomentDone,
            onShare = { ProgressShare.shareProgress(context, viewModel.shareCardData()) },
            onReview = { viewModel.reviewMoment(it, context as? Activity) },
            // SB-10: nothing celebrates in Simple mode; the first level-up sheet offers it once.
            simpleMode = careRecord?.simpleMode == true,
            onSimpleOffer = if (careRecord?.simpleOfferShown == false) ({ hide -> viewModel.simpleOfferAnswered(hide) }) else null,
            onSimpleOfferShown = { viewModel.simpleOfferAnswered(hide = false) },
        )
    }
    }
}

/** Shiftbloom's burnout map screens (docs/NURSE-MAP.md §5). */
private fun androidx.navigation.NavGraphBuilder.burnoutMapRoutes(nav: NavHostController, viewModel: AppViewModel) {
    composable(Routes.MAP) {
        val record by viewModel.nurseMap.collectAsStateWithLifecycle()
        BurnoutMapScreen(
            record = record,
            onRetake = { nav.navigate(Routes.MAP_QUESTIONS) },
            onOpenStep = { nav.openPlanStep(it) },
            onHowItWorks = { nav.navigate(Routes.MAP_HOW) },
            onBack = { nav.popBackStack() },
            onScheduleBreak = viewModel::scheduleBreakReminder,
            onPlanChange = viewModel::saveNurseMapPlan,
            onWhatHelps = { nav.navigate(Routes.MAP_HELPS) },
            onTakeFullCheck = { nav.navigate(Routes.MAP_QUESTIONS_FULL) },
        )
    }
    composable(Routes.MAP_HELPS) {
        val record by viewModel.nurseMap.collectAsStateWithLifecycle()
        WhatHelpsScreen(
            record = record,
            onBack = { nav.popBackStack() },
            onPlanChange = viewModel::saveNurseMapPlan,
            onTakeMap = { nav.navigate(Routes.MAP_QUESTIONS) },
            onOpenSession = { nav.navigate(Routes.mapSession(it)) },
            onScheduleBreak = viewModel::scheduleBreakReminder,
            onOpenRecovery = { nav.navigate(Routes.MAP_RECOVERY) },
            onOpenTalk = { nav.navigate(Routes.MAP_TALK) },
        )
    }
    // The questions: the choice first (a retake selects the last check used, a first map the
    // Full check), or the Full check straight away from "Take the Full check".
    for ((route, startWith) in listOf(Routes.MAP_QUESTIONS to null, Routes.MAP_QUESTIONS_FULL to MapCheck.FULL)) {
        composable(route) {
            val record by viewModel.nurseMap.collectAsStateWithLifecycle()
            BurnoutMapQuestionsScreen(
                initial = record.profile,
                onCancel = { nav.popBackStack() },
                defaultCheck = record.latest?.check ?: MapCheck.FULL,
                startWith = startWith,
                onlyQuickAnswered = record.onlyQuickAnswered,
                onDone = { profile, answers, comparison, check ->
                    viewModel.saveNurseMap(profile, answers, comparison, check)
                    nav.navigate(Routes.MAP) {
                        // Back from the map goes to where the questions were opened from.
                        popUpTo(route) { inclusive = true }
                        launchSingleTop = true
                    }
                },
            )
        }
    }
    composable(Routes.MAP_HOW) { BurnoutMapHowScreen(onBack = { nav.popBackStack() }) }
    composable(Routes.MAP_RESEARCH) { ResearchChartsScreen(onBack = { nav.popBackStack() }) }
    composable(Routes.MAP_RECOVERY) { PlanRecoveryScreen(onBack = { nav.popBackStack() }) }
    composable(Routes.MAP_TALK) { TalkToSomeoneScreen(onBack = { nav.popBackStack() }) }
    composable(Routes.MAP_UNWIND) { UnwindPickerScreen(onOpen = { nav.navigate(it.route) }, onBack = { nav.popBackStack() }) }
    composable(Routes.MAP_SESSION, arguments = listOf(navArgument("id") { type = NavType.StringType })) { entry ->
        val session = GuidedSessions.byId(entry.arguments?.getString("id").orEmpty()) ?: GuidedSessions.pacedBreathing
        GuidedSessionScreen(
            session = session,
            // The same breathing-log call as the breathing exercise, so it counts for What if.
            onComplete = viewModel::recordBreathingSession,
            onClose = { nav.popBackStack() },
        )
    }
}

/** Opens a plan step, as the plan's rows do. */
private fun NavHostController.openPlanStep(step: PlanStep) {
    when (step) {
        PlanStep.UNWIND -> navigate(Routes.MAP_UNWIND)
        PlanStep.BREATHING_1 -> navigate(Routes.BREATHING)
        PlanStep.PLAN_RECOVERY -> navigate(Routes.MAP_RECOVERY)
        PlanStep.TALK_TO_SOMEONE -> navigate(Routes.MAP_TALK)
        // Handled where the step is shown (a reminder 4 hours from now).
        PlanStep.PROTECT_BREAKS -> Unit
        PlanStep.PACED_BREATHING, PlanStep.MUSCLE_RELAXATION, PlanStep.BODY_SCAN -> navigate(Routes.mapSession(step.id))
    }
}

/** Settings, with what it reads and does; shared by the tabs and Your Shiftbloom (SB-04). */
@Composable
private fun SettingsHost(
    viewModel: AppViewModel,
    subscriptions: SubscriptionManager,
    contentUpdater: ContentUpdater,
    appUpdates: AppUpdateController,
    onOpenInsights: () -> Unit,
    onOpenStory: () -> Unit,
    onOpenSources: () -> Unit,
    onOpenTimeOff: () -> Unit,
    onBack: (() -> Unit)?,
) {
    val nurse = AppEdition.isNurse
    val context = LocalContext.current
    val updateBanner by appUpdates.banner.collectAsStateWithLifecycle()
    val onUpdate = rememberUpdateHandler(appUpdates)
    val settings by viewModel.settings.collectAsStateWithLifecycle()
    val progressRecord by viewModel.progressRecord.collectAsStateWithLifecycle()
    val subscriptionError by subscriptions.errorMessage.collectAsStateWithLifecycle()
    val scope = rememberCoroutineScope()
    val contentVersion by contentUpdater.contentVersion.collectAsStateWithLifecycle()
    val contentChecked by contentUpdater.lastChecked.collectAsStateWithLifecycle()
    var checkingContent by remember { mutableStateOf(false) }
    var contentResult by rememberSaveable { mutableStateOf<ContentUpdater.Result?>(null) }
    var checkingApp by remember { mutableStateOf(false) }
    var appChecked by rememberSaveable { mutableStateOf(false) }
    settings?.let { saved ->
        SettingsScreen(
            settings = saved,
            onSetReminderEnabled = viewModel::setReminderEnabled,
            onSetReminderTime = viewModel::setReminderTime,
            onSetWeeklyRecap = viewModel::setWeeklyRecapEnabled,
            onSetShareInsights = { viewModel.setShareAnonymousInsights(it) },
            onOpenInsights = onOpenInsights,
            onExport = { uri -> viewModel.exportData(context.contentResolver, uri) },
            onDeleteAll = { deleteAndRecheck(viewModel, subscriptions, scope) },
            onRestore = { scope.launch { subscriptions.restore() } },
            subscriptionError = subscriptionError,
            onDismissSubscriptionError = subscriptions::clearError,
            onOpenStory = onOpenStory,
            onOpenSources = onOpenSources,
            updates = UpdatesUiState(
                contentVersion = contentVersion,
                contentChecked = contentChecked,
                checkingContent = checkingContent,
                contentResult = contentResult,
                appBanner = updateBanner,
                checkingApp = checkingApp,
                appChecked = appChecked,
            ),
            onCheckContent = {
                scope.launch {
                    checkingContent = true
                    contentResult = contentUpdater.checkNow()
                    checkingContent = false
                }
            },
            onCheckApp = {
                scope.launch {
                    checkingApp = true
                    appUpdates.check()
                    checkingApp = false
                    appChecked = true
                }
            },
            onUpdate = onUpdate,
            onRestartForUpdate = appUpdates::completeUpdate,
            onBack = onBack,
            // Shiftbloom's "Daily care goal" and "Streak reminder" (docs/NURSE-PROGRESS.md).
            careGoal = if (nurse) progressRecord?.goal else null,
            onSetCareGoal = { viewModel.setCareGoal(it) },
            streakReminder = progressRecord?.reminderEnabled == true,
            onSetStreakReminder = viewModel::setStreakReminder,
            // Shiftbloom's "Invite a nurse friend" (docs/SHIFTBLOOM-GROWTH.md).
            onInvite = if (nurse) ({ ProgressShare.invite(context) }) else null,
            // Shiftbloom's Simple mode and Time off (docs/SHIFTBLOOM-TRUST.md SB-10).
            simpleMode = if (nurse) progressRecord?.simpleMode == true else null,
            onSetSimpleMode = { viewModel.setSimpleMode(it) },
            onOpenTimeOff = if (nurse) onOpenTimeOff else null,
        )
    }
}

/** SB-10: Time off, from Settings. */
@Composable
private fun TimeOffHost(viewModel: AppViewModel, onBack: () -> Unit) {
    val record by viewModel.progressRecord.collectAsStateWithLifecycle()
    val today by viewModel.today.collectAsStateWithLifecycle()
    val ranges = record?.timeOff.orEmpty()
    // The current range, else the next one coming up.
    val current = com.burnoutguard.core.TimeOffRange.current(ranges, today) ?: ranges.filter { it.start > today }.minByOrNull { it.start }
    TimeOffScreen(
        current = current,
        today = today,
        onSave = { a, b -> viewModel.saveTimeOff(a, b) },
        onEndNow = { viewModel.endTimeOffNow() },
        onBack = onBack,
    )
}

/** Shiftbloom's My plan, Sleep and Learn tabs, and the screens only they open (docs/NURSE-NAV.md). */
private fun androidx.navigation.NavGraphBuilder.nurseTabRoutes(
    nav: NavHostController,
    viewModel: AppViewModel,
    hasAccess: Boolean,
) {
    val openSettings = { nav.navigate(Routes.SETTINGS) }
    composable(Routes.PLAN) {
        val record by viewModel.nurseMap.collectAsStateWithLifecycle()
        val today by viewModel.today.collectAsStateWithLifecycle()
        val goodThings by viewModel.goodThings.collectAsStateWithLifecycle()
        val sheetOpen by viewModel.goodThingsSheet.collectAsStateWithLifecycle()
        MyPlanScreen(
            record = record,
            today = today,
            onOpenSettings = openSettings,
            onStart = { nav.navigate(Routes.MAP_QUESTIONS) },
            onOpenStep = { nav.openPlanStep(it) },
            onScheduleBreak = viewModel::scheduleBreakReminder,
            onSeeAllHelps = { nav.navigate(Routes.MAP_HELPS) },
            onSeeDetails = { nav.navigate(Routes.MAP_PROJECTION) },
            onOpenMap = { nav.navigate(Routes.MAP) },
            onHowItWorks = { nav.navigate(Routes.MAP_HOW) },
            onTakeFullCheck = { nav.navigate(Routes.MAP_QUESTIONS_FULL) },
            goodThings = goodThings,
            onWriteGoodThings = viewModel::openGoodThings,
            onOpenSource = { nav.navigate(Routes.sources(it)) },
            onSetGoodThingsReminder = viewModel::setGoodThingsReminder,
            onSetGoodThingsReminderTime = viewModel::setGoodThingsReminderTime,
            onAfterHardShift = { nav.navigate(Routes.HARD_SHIFT) },
        )
        if (sheetOpen && goodThings != null) {
            GoodThingsSheet(
                existing = goodThings?.entry(today),
                onDismiss = viewModel::closeGoodThings,
                onSave = { items ->
                    viewModel.saveGoodThings(today, items)
                    viewModel.closeGoodThings()
                },
            )
        }
    }
    composable(Routes.MAP_PROJECTION) {
        val record by viewModel.nurseMap.collectAsStateWithLifecycle()
        ProjectionDetailsScreen(record, onBack = { nav.popBackStack() }, onPlanChange = viewModel::saveNurseMapPlan)
    }
    composable(Routes.SLEEP) {
        val context = LocalContext.current
        val stored by viewModel.shiftSleep.collectAsStateWithLifecycle()
        val checkIns by viewModel.checkIns.collectAsStateWithLifecycle()
        val today by viewModel.today.collectAsStateWithLifecycle()
        val roster by viewModel.shiftRoster.collectAsStateWithLifecycle()
        val widgetTip by viewModel.widgetTip.collectAsStateWithLifecycle()
        val shiftSleep = stored
        val loadedRoster = roster
        if (shiftSleep != null && loadedRoster != null) {
            SleepTabScreen(
                saved = shiftSleep.settings,
                // Oldest first, so the last one is the latest.
                latestShift = checkIns.lastOrNull()?.shift,
                hasAccess = hasAccess,
                onChange = { viewModel.saveShiftSleep(it) },
                onOpenSource = { nav.navigate(Routes.sources(it)) },
                // Ends the free first look, which brings up the paywall.
                onSeePlans = viewModel::endFirstCheckInGrace,
                onOpenSettings = openSettings,
                lately = shiftsLately(checkIns, today),
                roster = loadedRoster,
                onSaveShift = { date, shift -> viewModel.saveRosterShift(date, shift) },
                onSetShiftReminders = { viewModel.setRosterReminders(it) },
                onPickUp = { nav.navigate(Routes.pickUp(it)) },
                onImportCalendar = { nav.navigate(Routes.CALENDAR_IMPORT) },
                onPickUpAny = { nav.navigate(Routes.pickUp()) },
                onDismissWidgetTip = if (widgetTip) viewModel::dismissWidgetTip else null,
                onOpenSources = { nav.navigate(Routes.alertSources(it)) },
                onExportCalendar = {
                    ShiftCalendarShare.share(
                        context, loadedRoster, shiftSleep.settings?.commute ?: com.burnoutguard.core.ShiftSleepSettings.DEFAULT_COMMUTE,
                        java.time.ZonedDateTime.now(),
                    )
                },
            )
        }
    }
    composable(Routes.ALERT_SOURCES, arguments = listOf(navArgument("ids") { type = NavType.StringType })) { entry ->
        val ids = entry.arguments?.getString("ids").orEmpty().split(',').filter { it.isNotBlank() }
        AlertSourcesScreen(ids, onOpenSource = { nav.navigate(Routes.sources(it)) }, onBack = { nav.popBackStack() })
    }
    composable(Routes.CALENDAR_IMPORT) {
        val roster by viewModel.shiftRoster.collectAsStateWithLifecycle()
        val chosen by viewModel.chosenCalendars.collectAsStateWithLifecycle()
        roster?.let { loaded ->
            CalendarImportScreen(
                roster = loaded,
                chosenCalendars = chosen,
                onChooseCalendars = viewModel::setChosenCalendars,
                onAdd = { viewModel.addImportedShifts(it) },
                onBack = { nav.popBackStack() },
            )
        }
    }
    composable(Routes.LEARN) {
        val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
        val today by viewModel.today.collectAsStateWithLifecycle()
        LearnTabScreen(
            onOpenSettings = openSettings,
            onOpenGoodNews = { nav.navigate(Routes.findings(true)) },
            onOpenHardTruths = { nav.navigate(Routes.findings(false)) },
            onOpenResearch = { nav.navigate(Routes.MAP_RESEARCH) },
            onOpenArticle = { nav.navigate(Routes.article(it)) },
            onOpenSource = { nav.navigate(Routes.sources(it)) },
            onOpenWhatHelps = { nav.navigate(Routes.MAP_HELPS) },
            onOpenShiftSleep = { nav.selectTab(Routes.SLEEP) },
            // My licence and certifications is for subscribers.
            tools = if (hasAccess) tools else null,
            today = today,
            onAddCredential = { nav.navigate(Routes.CREDENTIAL_ADD) },
            onOpenCredential = { nav.navigate(Routes.credential(it)) },
        )
    }
    composable(Routes.FINDINGS, arguments = listOf(navArgument("good") { type = NavType.BoolType })) { entry ->
        FindingsScreen(good = entry.arguments?.getBoolean("good") ?: true, onBack = { nav.popBackStack() })
    }
}

/**
 * Shiftbloom's nurse tools (docs/NURSE-TOOLS.md): pay settings, "Should I pick up
 * this shift?", the licence and certification screens, and "After a hard shift" (free for
 * everyone: no access check).
 */
private fun androidx.navigation.NavGraphBuilder.nurseToolsRoutes(nav: NavHostController, viewModel: AppViewModel) {
    composable(Routes.HARD_SHIFT) {
        HardShiftScreen(
            onClose = { nav.popBackStack() },
            onOpenBreathing = { nav.navigate(Routes.HARD_SHIFT_BREATHING) },
            onOpenSleep = { nav.selectTab(Routes.SLEEP) },
            onSave = viewModel::saveHardShift,
            onOpenSource = { nav.navigate(Routes.sources(it)) },
        )
    }
    composable(Routes.HARD_SHIFT_BREATHING) {
        GuidedSessionScreen(
            session = GuidedSessions.pacedBreathing,
            onComplete = viewModel::recordBreathingSession,
            onClose = { nav.popBackStack() },
        )
    }
    composable(Routes.PAY_SETTINGS) {
        val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
        val today by viewModel.today.collectAsStateWithLifecycle()
        tools?.let { record ->
            PaySettingsScreen(record.paySettings, today, onSave = viewModel::savePaySettings, onBack = { nav.popBackStack() })
        }
    }
    composable(
        Routes.PICK_UP,
        arguments = listOf(navArgument("date") { type = NavType.StringType; nullable = true; defaultValue = null }),
    ) { entry ->
        val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
        val roster by viewModel.shiftRoster.collectAsStateWithLifecycle()
        val map by viewModel.nurseMap.collectAsStateWithLifecycle()
        val stored by viewModel.shiftSleep.collectAsStateWithLifecycle()
        val record = tools
        val loaded = roster
        if (record != null && loaded != null) {
            PickUpScreen(
                roster = loaded,
                settings = record.pay,
                map = map,
                commute = stored?.settings?.commute ?: com.burnoutguard.core.ShiftSleepSettings.DEFAULT_COMMUTE,
                now = remember { java.time.ZonedDateTime.now() },
                initialDate = entry.arguments?.getString("date")?.let(DayKey::parse),
                onAdd = { viewModel.saveRosterShift(it.date, it) },
                onBack = { nav.popBackStack() },
                onOpenSource = { nav.navigate(Routes.sources(it)) },
            )
        }
    }
    composable(Routes.CREDENTIAL_ADD) {
        val today by viewModel.today.collectAsStateWithLifecycle()
        AddCredentialScreen(today, onSave = { viewModel.saveCredential(it) }, onBack = { nav.popBackStack() })
    }
    composable(Routes.CREDENTIAL, arguments = listOf(navArgument("id") { type = NavType.StringType })) { entry ->
        val tools by viewModel.nurseTools.collectAsStateWithLifecycle()
        val today by viewModel.today.collectAsStateWithLifecycle()
        val id = entry.arguments?.getString("id").orEmpty()
        val record = tools
        val credential = record?.credential(id)
        if (record != null && credential != null) {
            CredentialDetailScreen(
                credential = credential,
                record = record,
                today = today,
                onAddCe = viewModel::addCeEntry,
                onRenew = { viewModel.renewCredential(id, it) },
                onDelete = { viewModel.deleteCredential(id) },
                onSetReminders = { viewModel.setCredentialReminders(id, it) },
                onBack = { nav.popBackStack() },
            )
        }
    }
}

/** What "Update" / "Try again" / "Restart" on an update banner does. */
@Composable
private fun rememberUpdateHandler(appUpdates: AppUpdateController): (UpdateBanner) -> Unit {
    val context = LocalContext.current
    val updateScope = rememberCoroutineScope()
    return remember(appUpdates, context, updateScope) {
        { banner ->
            when (banner) {
                UpdateBanner.PlayAvailable -> appUpdates.startFlexibleUpdate()
                is UpdateBanner.Store -> openUrl(context, banner.storeUrl)
                is UpdateBanner.TestBuild -> updateScope.launch { appUpdates.startTestBuildUpdate(banner.info) }
                is UpdateBanner.TestBuildNeedsPermission -> updateScope.launch { appUpdates.startTestBuildUpdate(banner.info) }
                is UpdateBanner.TestBuildFailed -> updateScope.launch { appUpdates.startTestBuildUpdate(banner.info) }
                else -> Unit
            }
        }
    }
}

private fun NavHostController.selectTab(route: String) {
    navigate(route) {
        popUpTo(graph.findStartDestination().id) { saveState = true }
        launchSingleTop = true
        restoreState = true
    }
}
