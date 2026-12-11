package com.burnoutguard.app.nurse

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.DayChoice
import com.burnoutguard.app.STORE_SCREENSHOT_HOUR
import com.burnoutguard.app.StoreSamples
import com.burnoutguard.app.StoreScreenshotTest
import com.burnoutguard.app.WidgetPreviewScreenshotTest
import com.burnoutguard.app.ui.screens.BurnoutMapScreen
import com.burnoutguard.app.ui.screens.CalmMatchScreen
import com.burnoutguard.app.ui.screens.FindingsScreen
import com.burnoutguard.app.ui.screens.GoodThingsEntryContent
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.LearnTabScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.ProjectionDetailsScreen
import com.burnoutguard.app.ui.screens.ResearchChartsScreen
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.WeekReviewScreen
import com.burnoutguard.app.ui.screens.WhatHelpsScreen
import com.burnoutguard.app.ui.screens.WhatIfScreen
import com.burnoutguard.app.ui.screens.shiftsLately
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.BreakAccess
import com.burnoutguard.core.CareSetting
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.GoodThingsEntry
import com.burnoutguard.core.MatchGame
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.NudgeEngine
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NurseSex
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.OutlookEngine
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.TrendPattern
import com.burnoutguard.core.WeekReview
import com.burnoutguard.core.WhatIf
import com.burnoutguard.core.WhatIfEngine
import com.burnoutguard.core.WhatIfKind
import com.burnoutguard.core.WorkChange
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

/**
 * Shiftbloom's Google Play screenshots (docs/NURSE-NAV.md §7), drawn with the nurse
 * flavor's resources and sample data into android/store/screenshots/nurse (the build sets
 * storeScreenshotDir for the nurse tests): the five tabs, the full map in portrait and in
 * landscape, Today and My plan in the dark theme, then the screens they lead to.
 */
class NurseStoreScreenshotTest : StoreScreenshotTest() {
    override val data: StoreSamples get() = NurseStoreSampleData

    @Test
    override fun sampleDataGivesTheStatesThePicturesNeed() {
        val data = NurseStoreSampleData
        val review = data.weekReview
        assertEquals(WeekReview.Headline.LIGHTER, review.headline)
        assertEquals(WeekReview.Focus.LUNCH, review.focus)
        assertEquals(7, review.checkIns)
        assertEquals(4, review.shiftsWorked)
        assertTrue(review.nightShifts > 0 && review.longShifts > 0 && review.stayedLateShifts > 0)
        assertTrue(data.report.patterns.first() is TrendPattern.MissedBreaks)
        // Today's picture shows the nurse break reminder button.
        assertEquals(NudgeAction.BREAK_REMINDER, data.nudge.action)
        assertTrue(data.outlook is Outlook.Ready)
        assertTrue(data.lunch is WhatIf.Ready)
    }

    // -----------------------------------------------------------------------------------------
    // The five tabs
    // -----------------------------------------------------------------------------------------

    /** Today: the greeting, today's check-in and nudge, your next step and the quick tiles. */
    @Test
    override fun today() = shoot("1-today", tab = 0) { NurseToday() }

    /** My plan: where you are, then the plan. */
    @Test
    fun myPlan() = shoot("2-my-plan", tab = 1) { NursePlan() }

    /** Sleep: tonight's night shift, 19:00 to 07:00, 30 minutes from home (scrolled past My shifts, which has its own picture, 21). */
    @Test
    fun sleep() = shoot("3-sleep", tab = 2, prepare = { scrollPageTo("Shift", 60f) }) {
        SleepTabScreen(
            saved = NurseHookSamples.nightShift, latestShift = null, hasAccess = true, onChange = { emptyMap() },
            onOpenSource = {}, onSeePlans = {}, onOpenSettings = {},
            lately = shiftsLately(data.checkIns, data.today), now = NurseHookSamples.now,
        )
    }

    /** Insights, Trends: the week in review and the strain chart. */
    @Test
    override fun trends() = shoot("4-insights", tab = 3, prepare = { scrollPastMonth() }) { Insights(InsightsPage.TRENDS) }

    /** Learn: good news, hard truths, the research charts and the library. */
    @Test
    override fun library() = shoot("5-learn", tab = 4) {
        LearnTabScreen(
            onOpenSettings = {}, onOpenGoodNews = {}, onOpenHardTruths = {}, onOpenResearch = {},
            onOpenArticle = {}, onOpenSource = {}, onOpenWhatHelps = {}, onOpenShiftSleep = {},
        )
    }

    // -----------------------------------------------------------------------------------------
    // The map, portrait and landscape
    // -----------------------------------------------------------------------------------------

    /** The full map, scrolled to the square plot with its corner labels and the trail of six earlier results. */
    @Test
    fun burnoutMap() = shoot("6-burnout-map", prepare = { scrollToTop("Your score is", 175f, contentDescription = true) }) {
        BurnoutMapScreen(BurnoutMapSamples.record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {})
    }

    /** The full map on a phone on its side: never stretched, the dot on screen. */
    @Test
    @Config(qualifiers = "en-rUS-w900dp-h420dp-land-400dpi")
    fun burnoutMapLandscape() = shoot(
        "7-burnout-map-landscape",
        width = 2250,
        height = 1050,
        prepare = { scrollToTop("How you feel:", 130f, contentDescription = true) },
    ) {
        BurnoutMapScreen(BurnoutMapSamples.record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {})
    }

    // -----------------------------------------------------------------------------------------
    // Dark theme
    // -----------------------------------------------------------------------------------------

    /** Today in the dark theme, scrolled to today's one next step (the nudge) and the quick tiles. */
    @Test
    fun todayDark() = shoot("8-today-dark", tab = 0, dark = true, prepare = { scrollToTop("Today's nudge", 60f) }) { NurseToday() }

    @Test
    fun myPlanDark() = shoot("9-my-plan-dark", tab = 1, dark = true) { NursePlan() }

    // -----------------------------------------------------------------------------------------
    // Where the tabs lead
    // -----------------------------------------------------------------------------------------

    /** Insights, Outlook: the week ahead. */
    @Test
    override fun outlook() = shoot("10-insights-outlook", tab = 3, prepare = { scrollPastMonth() }) { Insights(InsightsPage.OUTLOOK) }

    @Test
    override fun whatIfLunch() = shoot("11-what-if-lunch") {
        WhatIfScreen(
            kind = WhatIfKind.LUNCH, result = data.lunch, choice = DayChoice(),
            onCurrentChange = {}, onTargetChange = { _, _ -> }, onOpenSource = {}, onBack = {},
        )
    }

    @Test
    override fun weekReview() = shoot("12-week-review") { WeekReviewScreen(data.weekReview, onBack = {}) }

    /** Calm match mid-game: two pairs found and one card turned over. */
    @Test
    fun calmMatch() {
        val deck = MatchGame(CALM_MATCH_SEED).symbols
        fun flip(index: Int) = compose.onNodeWithContentDescription("Card ${index + 1}, face down").performClick()
        shoot(
            "13-calm-match",
            prepare = {
                for (pair in listOf(1, 4)) deck.indices.filter { deck[it] == pair }.forEach(::flip)
                flip(deck.indexOfFirst { it == 2 })
            },
        ) {
            CalmMatchScreen(onClose = {}, newSeed = { CALM_MATCH_SEED }, reduceMotion = true)
        }
    }

    /** "What the research shows": the staffing curve and the start of the forest plot. */
    @Test
    fun researchCharts() = shoot("14-research-charts", prepare = { scrollToTop("Every extra patient adds up", 170f) }) {
        ResearchChartsScreen(onBack = {})
    }

    /** Learn's "Good news" tile: the first finding cards. */
    @Test
    fun goodNews() = shoot("15-good-news") { FindingsScreen(good = true, onBack = {}) }

    /** Learn's "Hard truths" tile, with the 2019 to 2021 comparison. */
    @Test
    fun hardTruths() = shoot("16-hard-truths") { FindingsScreen(good = false, onBack = {}) }

    /** My plan's "See details": the sample nurse planning 5 practice days, better breaks, shorter shifts and a 40-hour week. */
    @Test
    fun whereYouCouldBe() = shoot("17-where-you-could-be") {
        ProjectionDetailsScreen(BurnoutMapSamples.demo, onBack = {})
    }

    /** "What helps you most": the sample nurse's ranked list, with better breaks already in the plan. */
    @Test
    fun whatHelps() = shoot("18-what-helps") {
        val record = BurnoutMapSamples.record.copy(plan = NurseMapPlan(3, listOf(WorkChange.BREAKS)))
        WhatHelpsScreen(record, onBack = {})
    }

    /** The burnout snapshot, from the one demo record (SB-02a). */
    @Test
    fun snapshot() = shoot("19-snapshot") {
        SnapshotScreen(BurnoutMapSamples.demo, today = data.today, onStartPlan = {}, onNotNow = {})
    }

    /** The personal paywall: "Your 12-week plan is ready", from the sample nurse's map and plan. */
    @Test
    fun yourPlanPaywall() = shoot("20-your-plan-paywall") {
        PaywallScreen(
            plans = BurnoutMapSamples.plans, isPurchasing = false, errorMessage = null, showDebugBypass = false,
            onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
            onDebugBypass = {}, onDismissError = {},
            nurseMap = BurnoutMapSamples.demo, today = data.today,
        )
    }

    /** My shifts on the Sleep tab: three nights in a row with a short break after, and a quick return. */
    @Test
    fun myShifts() = shoot(
        "21-my-shifts", tab = 2,
        prepare = { scrollPageTo("My shifts", 60f) },
    ) {
        SleepTabScreen(
            saved = NurseHookSamples.nightShift, latestShift = null, hasAccess = true, onChange = { emptyMap() },
            onOpenSource = {}, onSeePlans = {}, onOpenSettings = {}, lately = null, now = NurseHookSamples.now,
            roster = NurseHookSamples.roster,
        )
    }

    /** The Three good things entry, two written and the prompts under the third. */
    @Test
    fun threeGoodThings() = shoot("22-three-good-things") {
        androidx.compose.foundation.layout.Column(
            androidx.compose.ui.Modifier
                .fillMaxSize()
                .background(com.burnoutguard.app.ui.theme.Burnout.section(com.burnoutguard.app.ui.theme.NurseSection.PLAN).tint)
                .windowInsetsPadding(androidx.compose.foundation.layout.WindowInsets.safeDrawing.only(androidx.compose.foundation.layout.WindowInsetsSides.Top))
                .padding(top = 24.dp)
                .background(com.burnoutguard.app.ui.theme.Burnout.colors.card, RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp)),
        ) {
            // The sheet's drag handle.
            androidx.compose.foundation.layout.Box(
                androidx.compose.ui.Modifier
                    .padding(vertical = 14.dp)
                    .size(width = 32.dp, height = 4.dp)
                    .background(com.burnoutguard.app.ui.theme.Burnout.colors.divider, RoundedCornerShape(2.dp))
                    .align(androidx.compose.ui.Alignment.CenterHorizontally),
            )
            GoodThingsEntryContent(NurseHookSamples.goodThings, onSave = {})
        }
    }

    /** Insights with "Your month" at the top: November so far, with shifts, good things, sessions and two map results. */
    @Test
    fun yourMonth() = shoot("23-your-month", tab = 3) { Insights(InsightsPage.TRENDS) }

    // -----------------------------------------------------------------------------------------
    // The nurse tools (docs/NURSE-TOOLS.md)
    // -----------------------------------------------------------------------------------------

    /** Hours and pay on Insights: the two weeks of the sample roster, a long first week, and the pay estimate. */
    @Test
    fun hoursAndPay() = shoot("24-hours-and-pay", tab = 3, prepare = { scrollPageTo("Hours and pay", 60f) }) {
        Insights(InsightsPage.TRENDS, pay = NurseToolsSamples.pay)
    }

    /** "Should I pick up this shift?": a fourth night after the roster's three in a row, on a day with no shift (SB-02a). */
    @Test
    fun shouldIPickUp() = shoot("25-should-i-pick-up") {
        com.burnoutguard.app.ui.screens.PickUpScreen(
            roster = NurseHookSamples.roster, settings = NurseToolsSamples.pay, map = BurnoutMapSamples.demo, commute = 30,
            now = NurseHookSamples.now, initialDate = PICK_UP_DAY, onAdd = {}, onBack = {}, onOpenSource = {},
            initialKind = ShiftSleepKind.NIGHT,
        )
    }

    /**
     * SB-02a: every picture comes from one demo data set. The score on the snapshot, paywall,
     * My plan and Where you could be pictures is the same whole number with its check and date,
     * the pick-up day is not a rostered day, and the paywall's plan range is Where you could be's.
     */
    @Test
    fun oneDemoDataSetAcrossThePictures() {
        val demo = BurnoutMapSamples.demo
        val latest = demo.latest!!
        assertEquals(com.burnoutguard.core.MapCheck.FULL, latest.check)
        assertEquals(com.burnoutguard.core.MapCheck.QUICK, demo.results[demo.results.size - 2].check)
        assertEquals(null, NurseHookSamples.roster.on(PICK_UP_DAY))
        val scoreLine = "Your score: ${NurseMap.rounded(latest.cbiScore)} (Full check, ${latest.date.date.month.getDisplayName(java.time.format.TextStyle.SHORT, java.util.Locale.US)} ${latest.date.day})."
        val plan = com.burnoutguard.core.NurseMapProjections.summary(
            com.burnoutguard.core.NurseMapProjections.project(demo.profile!!, latest.cbiScore, demo.plan!!),
        ).plan
        val range = "Your plan line by week 12: between ${plan.endLow} and ${plan.endHigh}."
        var screen by androidx.compose.runtime.mutableStateOf(0)
        compose.setContent {
            com.burnoutguard.app.ui.theme.BurnoutGuardTheme(darkTheme = false) {
                when (screen) {
                    0 -> SnapshotScreen(demo, today = data.today, onStartPlan = {}, onNotNow = {})
                    1 -> PaywallScreen(
                        plans = BurnoutMapSamples.plans, isPurchasing = false, errorMessage = null, showDebugBypass = false,
                        onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                        onDebugBypass = {}, onDismissError = {}, nurseMap = demo, today = data.today,
                    )
                    2 -> MyPlanScreen(demo, today = data.today, onOpenSettings = {}, onStart = {}, onOpenStep = {}, goodThings = com.burnoutguard.core.GoodThingsRecord())
                    else -> ProjectionDetailsScreen(demo, onBack = {})
                }
            }
        }
        for (i in 0..3) {
            screen = i
            compose.waitForIdle()
            val texts = compose.onAllNodes(androidx.compose.ui.test.hasText("Your score", substring = true) or androidx.compose.ui.test.hasContentDescription("Your score", substring = true))
                .fetchSemanticsNodes()
                .flatMap { n ->
                    n.config.getOrElseNullable(androidx.compose.ui.semantics.SemanticsProperties.Text) { null }.orEmpty().map { it.text } +
                        n.config.getOrElseNullable(androidx.compose.ui.semantics.SemanticsProperties.ContentDescription) { null }.orEmpty()
                }
            assertTrue("screen $i: $texts", texts.any { it.contains(scoreLine) })
            if (i == 1 || i == 3) compose.onNodeWithText(range).performScrollTo()
        }
    }

    /** My license and certifications at the top of Learn: an RN license with CE, BLS and ACLS. */
    @Test
    fun licenseAndCertifications() = shoot("26-license-and-certifications", tab = 4) {
        LearnTabScreen(
            onOpenSettings = {}, onOpenGoodNews = {}, onOpenHardTruths = {}, onOpenResearch = {},
            onOpenArticle = {}, onOpenSource = {}, onOpenWhatHelps = {}, onOpenShiftSleep = {},
            tools = NurseToolsSamples.credentials, today = NurseStoreSampleData.today,
        )
    }

    /** After a hard shift, step 1: take a moment. */
    @Test
    fun afterAHardShift() = shoot("27-after-a-hard-shift") {
        com.burnoutguard.app.ui.screens.HardShiftScreen(onClose = {}, onOpenBreathing = {}, onOpenSleep = {}, onSave = { _, _ -> }, onOpenSource = {})
    }

    // -----------------------------------------------------------------------------------------
    // Your calendar, and milestones (docs/NURSE-CALENDAR.md)
    // -----------------------------------------------------------------------------------------

    /** Import from your calendar: three nights, a day and an evening found, two events skipped. */
    @Test
    fun importFromYourCalendar() {
        val app = androidx.test.core.app.ApplicationProvider.getApplicationContext<android.app.Application>()
        org.robolectric.Shadows.shadowOf(app).grantPermissions(android.Manifest.permission.READ_CALENDAR)
        shoot("28-import-from-your-calendar") {
            com.burnoutguard.app.ui.screens.CalendarImportScreen(
                roster = ShiftRoster(), chosenCalendars = setOf(1L), onChooseCalendars = {}, onAdd = {}, onBack = {},
                now = NurseHookSamples.now, reader = NurseCalendarSamples.reader, io = kotlinx.coroutines.Dispatchers.Unconfined,
            )
        }
    }

    /** Milestones under Your month on Insights: six badges, the newest one's line and the next goal. */
    @Test
    fun milestones() = shoot("29-milestones", tab = 3, prepare = { scrollPageTo("Milestones", 420f) }) {
        val data = this.data
        InsightsTabScreen(
            page = InsightsPage.TRENDS, onPage = {}, onOpenSettings = {},
            checkIns = data.checkIns, today = data.today, report = data.report, weekReview = data.weekReview,
            onOpenWeekReview = {}, outlook = data.outlook, savedField = "Nursing",
            onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
            goodThings = NurseHookSamples.monthGoodThings, sessions = data.breathingDays, mapResults = BurnoutMapSamples.record.results,
            roster = NurseHookSamples.roster,
            milestones = NurseCalendarSamples.milestones, seenMilestones = NurseCalendarSamples.seen,
        )
    }

    // -----------------------------------------------------------------------------------------
    // Care points, streaks and your growing plant (docs/NURSE-PROGRESS.md)
    // -----------------------------------------------------------------------------------------

    /** Today with the progress strip: a Leafy plant, an 8-day streak, 1 shield and 10 of 20 care points. */
    @Test
    fun todayWithProgress() = shoot("30-today-progress", tab = 0) { NurseToday(progress = NurseProgressSamples.leafy) }

    /** The goal moment: today reaches 20 on the 7th day in a row, and a shield is earned. */
    @Test
    fun goalMoment() = shoot("31-goal-moment") {
        com.burnoutguard.app.ui.screens.GoalMoment(
            com.burnoutguard.app.CareMoment.GoalMet(today = 20, goal = 20, streak = 7, shieldEarned = true),
            onDismiss = {}, reduceMotion = false, frame = 0.42f,
        )
    }

    /** The level-up sheet over Today: the plant has grown to Blooming. */
    @Test
    fun levelUp() = shoot("32-level-up") {
        androidx.compose.foundation.layout.Box {
            NurseToday(progress = NurseProgressSamples.leafy.copy(total = 805, level = 6, levelName = "Blooming", levelFloor = 800, nextLevelAt = 1200))
            com.burnoutguard.app.ui.screens.LevelUpSheet(
                com.burnoutguard.app.CareMoment.LevelUp(from = 5, to = 6, name = "Blooming"), onDismiss = {}, reduceMotion = false, grow = 1f,
                bottomSpace = 56.dp,
            )
        }
    }

    /** Your progress: the plant, the level, the streak and shields, this week and what earns care points. */
    @Test
    fun yourProgress() = shoot("33-your-progress") {
        com.burnoutguard.app.ui.screens.YourProgressScreen(
            NurseProgressSamples.leafy, today = data.today, onBack = {}, onOpenMilestones = {}, onShare = {}, onInvite = {},
        )
    }

    /** The end of Your progress: what earns care points, Milestones and "Invite a nurse friend" (docs/SHIFTBLOOM-GROWTH.md). */
    @Test
    fun yourProgressShare() = shoot(
        "34-your-progress-share",
        // To the end of the screen, where "Invite a nurse friend" is.
        prepare = { compose.onNode(hasScrollAction()).performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, 10_000f) } },
    ) {
        com.burnoutguard.app.ui.screens.YourProgressScreen(
            NurseProgressSamples.leafy, today = data.today, onBack = {}, onOpenMilestones = {}, onShare = {}, onInvite = {},
        )
    }

    /** The map's questions start with a choice: the Quick check (selected for the snapshot) or the Full check (docs/NURSE-MAP.md §12). */
    @Test
    fun quickOrFullCheck() = shoot("35-quick-or-full-check") {
        com.burnoutguard.app.ui.screens.BurnoutMapQuestionsScreen(
            initial = null, onCancel = {}, defaultCheck = com.burnoutguard.core.MapCheck.QUICK,
        ) { _, _, _, _ -> }
    }

    /** The first thing a new nurse sees: the sprouting plant's last frame (docs/SHIFTBLOOM-POLISH.md §1). */
    @Test
    fun welcome() = shoot("36-welcome") {
        com.burnoutguard.app.ui.screens.WelcomeScreen(onStart = {}, reduceMotion = false, frame = 1f)
    }

    @androidx.compose.runtime.Composable
    private fun NurseToday(progress: com.burnoutguard.core.CareProgress? = null) {
        val data = this.data
        TodayScreen(
            today = data.today,
            checkIn = data.checkIns.last(),
            nudge = data.nudge,
            streak = data.report.checkInStreak,
            outlook = data.outlook,
            errorMessage = null,
            onDismissError = {},
            onStartCheckIn = {},
            onStartBreathing = {},
            onScheduleLunch = { true },
            onScheduleBreak = { null },
            // A fixed time of day, so the greeting is the same on every run.
            hour = STORE_SCREENSHOT_HOUR,
            burnoutMap = BurnoutMapSamples.record,
            progress = progress,
        )
    }

    @androidx.compose.runtime.Composable
    private fun NursePlan() {
        MyPlanScreen(
            BurnoutMapSamples.demo, today = data.today, onOpenSettings = {}, onStart = {}, onOpenStep = {},
            goodThings = com.burnoutguard.core.GoodThingsRecord(),
        )
    }

    @androidx.compose.runtime.Composable
    private fun Insights(page: InsightsPage, pay: com.burnoutguard.core.PaySettings? = null) {
        val data = this.data
        InsightsTabScreen(
            page = page, onPage = {}, onOpenSettings = {},
            checkIns = data.checkIns, today = data.today, report = data.report, weekReview = data.weekReview,
            onOpenWeekReview = {}, outlook = data.outlook, savedField = "Nursing",
            onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
            goodThings = NurseHookSamples.monthGoodThings, sessions = data.breathingDays, mapResults = BurnoutMapSamples.record.results,
            pay = pay, roster = NurseHookSamples.roster,
        )
    }

    /** Insights' own pictures (4 and 10) start at the Trends | Outlook switch; "Your month" has picture 23. */
    private fun scrollPastMonth() = scrollPageTo("Outlook", 46f)

    /** Scrolls the page (not the sideways shift strip) so [text] sits [margin] px below the top of the window. */
    private fun scrollPageTo(text: String, margin: Float) {
        val top = compose.onNodeWithText(text).fetchSemanticsNode().boundsInRoot.top
        compose.onAllNodes(hasScrollAction())[0].performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, top - margin) }
    }

    /** Scrolls the screen so [text] sits [margin] px below the top of the window. */
    private fun scrollToTop(text: String, margin: Float, fromBottom: Boolean = false, contentDescription: Boolean = false) {
        val node = { if (contentDescription) compose.onNodeWithContentDescription(text, substring = true) else compose.onNodeWithText(text) }
        node().performScrollTo()
        compose.waitForIdle()
        val bounds = node().fetchSemanticsNode().boundsInRoot
        val top = if (fromBottom) bounds.bottom else bounds.top
        compose.onNode(hasScrollAction()).performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, top - margin) }
    }

    private companion object {
        const val CALM_MATCH_SEED = 20261129L

        /** The pick-up picture's day: after the roster's three nights, with no shift of its own. */
        val PICK_UP_DAY: DayKey = NurseStoreSampleData.today.adding(5)
    }
}

/** A hospital nurse who has used the map every few weeks since the summer. */
object BurnoutMapSamples {
    val profile = NurseProfile(
        NurseSex.FEMALE, age = 31, yearsInNursing = 6, hoursPerWeek = 46, setting = CareSetting.HOSPITAL,
        directCare = true, shiftLength = ShiftLength.TWELVE_PLUS, breaks = BreakAccess.SOMETIMES, patientsPerNurse = 6,
    )

    /** (days before the store screenshots' day, the seven answers), oldest first. */
    private val history = listOf(
        112 to listOf(1, 1, 1, 2, 1, 1, 1),
        93 to listOf(2, 1, 1, 2, 2, 1, 1),
        72 to listOf(2, 2, 1, 2, 2, 2, 1),
        51 to listOf(2, 2, 2, 2, 3, 2, 2),
        37 to listOf(3, 3, 3, 2, 3, 3, 2),
        22 to listOf(3, 3, 2, 2, 3, 2, 3),
        3 to listOf(2, 2, 2, 2, 3, 2, 2),
    )

    val record: NurseMapRecord = history.foldIndexed(NurseMapRecord()) { i, record, (ago, answers) ->
        // Hours crept up over the summer, then came back down a little.
        val hours = listOf(36, 40, 48, 58, 64, 54, 46)[i]
        val p = profile.copy(hoursPerWeek = hours)
        val e = NurseMap.evaluate(p, answers)
        // The one before the latest was a Quick check, then a Full check (docs/SHIFTBLOOM-TRUST.md SB-02a).
        val check = if (i == history.size - 2) com.burnoutguard.core.MapCheck.QUICK else com.burnoutguard.core.MapCheck.FULL
        record.adding(profile, NurseMapResult(NurseStoreSampleData.today.adding(-ago), e.cbiScore, e.likelihood, e.percentile, e.level, comparison = 3, check = check))
    }

    /**
     * The one demo record the snapshot, paywall, My plan and Where you could be pictures share
     * (SB-02a): this history, with 5 practice days and the three work changes in the plan.
     */
    val demo: NurseMapRecord = record.copy(plan = NurseMapPlan(5, listOf(WorkChange.BREAKS, WorkChange.SHIFT, WorkChange.HOURS)))

    /** The store's prices as Google Play would give them, for the paywall picture. */
    val plans: List<com.burnoutguard.app.billing.Plan> = listOf(
        com.burnoutguard.app.billing.Plan("yearly", "$24.99", "$2.08", hasFreeTrial = true, priceAmountMicros = 24_990_000, priceCurrencyCode = "USD", freeTrialPeriod = "P14D"),
        com.burnoutguard.app.billing.Plan("monthly", "$3.99", null, hasFreeTrial = false, priceAmountMicros = 3_990_000, priceCurrencyCode = "USD"),
        com.burnoutguard.app.billing.Plan("lifetime", "$39.99", null, hasFreeTrial = false, priceAmountMicros = 39_990_000, priceCurrencyCode = "USD"),
    )
}

/** The snapshot, paywall and shift sleep planner pictures (docs/NURSE-HOOK.md). */
object NurseHookSamples {
    /**
     * The sample nurse's first (and only) result, from the Quick check the free snapshot starts
     * on: her five work answers and items 1, 2, 5 and 7 of her latest answers.
     */
    val firstResult: NurseMapRecord get() {
        val p = BurnoutMapSamples.profile
        val profile = NurseMap.quickProfile(p.sex, p.age, p.hoursPerWeek, p.setting, p.yearsInNursing)
        val answers = NurseMap.quickAnswers(listOf(2, 2, 3, 2))
        val e = NurseMap.evaluate(profile, answers)
        val result = NurseMapResult(
            NurseStoreSampleData.today, e.cbiScore, e.likelihood, e.percentile, e.level,
            check = com.burnoutguard.core.MapCheck.QUICK,
        )
        return NurseMapRecord().adding(profile, result)
    }

    /** Late morning on the store screenshots' day. */
    val now: ZonedDateTime = ZonedDateTime.of(2026, 11, 29, 10, 0, 0, 0, ZoneId.of("America/New_York"))

    /** Tonight's night shift, 19:00 to 07:00, 30 minutes from home. */
    val nightShift = ShiftSleepSettings(ShiftSleepKind.NIGHT, NurseStoreSampleData.today, 19 * 60, 7 * 60, 30)

    /**
     * The next two weeks from Sunday: a day shift today, three nights from Tuesday, a short
     * break, an evening then an early day (a quick return), and days the week after.
     */
    val roster: ShiftRoster = listOf(
        0 to ShiftSleepKind.DAY, 2 to ShiftSleepKind.NIGHT, 3 to ShiftSleepKind.NIGHT, 4 to ShiftSleepKind.NIGHT,
        6 to ShiftSleepKind.EVENING, 9 to ShiftSleepKind.DAY, 10 to ShiftSleepKind.DAY, 13 to ShiftSleepKind.NIGHT,
    ).fold(ShiftRoster()) { r, (day, kind) ->
        val date = NurseStoreSampleData.today.adding(day)
        r.setting(date, RosterShift.defaults(date, kind))
    }.let { r ->
        val sunday = NurseStoreSampleData.today.adding(7)
        r.setting(sunday, RosterShift(sunday, ShiftSleepKind.DAY, 7 * 60, 15 * 60))
    }

    /** Good things noted on a few evenings this month, for "Your month". */
    val monthGoodThings: List<GoodThingsEntry> = listOf(2, 5, 9, 13, 16, 20, 24, 27).map { ago ->
        val date = NurseStoreSampleData.today.adding(-ago)
        GoodThingsEntry(date, listOf(GoodThing("A colleague helped me"), GoodThing("I took a real break")))
    }

    /** Tonight's entry, two of three written. */
    val goodThings = GoodThingsEntry(
        NurseStoreSampleData.today,
        listOf(
            GoodThing("A colleague helped me", "We were two short and she took my hardest patient for an hour"),
            GoodThing("A patient or family thanked me", "His daughter said I made the night less scary"),
        ),
    )
}

/** The nurse tools pictures (docs/NURSE-TOOLS.md). */
object NurseToolsSamples {
    /** $42.50 an hour, with evening, night and weekend differentials. */
    val pay = com.burnoutguard.core.PaySettings(baseRateCents = 4250, eveningDiffCents = 200, nightDiffCents = 475, weekendDiffCents = 300)

    /** Three nights in a row from Monday. */
    val threeNights: ShiftRoster = (1..3).fold(ShiftRoster()) { r, d ->
        val date = NurseStoreSampleData.today.adding(d)
        r.setting(date, RosterShift.defaults(date, ShiftSleepKind.NIGHT))
    }

    /** An RN license with CE on track, BLS coming up and ACLS due soon. */
    val credentials = com.burnoutguard.core.NurseToolsRecord(
        credentials = listOf(
            com.burnoutguard.core.Credential("rn", "RN license", DayKey(2027, 6, 30), 30.0),
            com.burnoutguard.core.Credential("bls", "BLS", DayKey(2027, 1, 15)),
            com.burnoutguard.core.Credential("acls", "ACLS", DayKey(2026, 12, 20)),
        ),
        ceEntries = listOf(
            com.burnoutguard.core.CeEntry("a", "rn", DayKey(2025, 8, 1), "Sepsis update", "ANCC", 10.0),
            com.burnoutguard.core.CeEntry("b", "rn", DayKey(2026, 3, 15), "Pain management", "Hospital education", 7.5),
        ),
    )
}

/** The widget picker preview of Shiftbloom: android/store/widget-preview-nurse-light.png and -dark.png. */
class NurseWidgetPreviewScreenshotTest : WidgetPreviewScreenshotTest() {
    override val fileName: String = "widget-preview-nurse"
}

/**
 * Six weeks of mornings for a hospital nurse: mostly 12-hour day shifts with the odd
 * night, meal breaks often missed, days off at the weekend, a couple of missed
 * mornings, and a lighter week just gone. Each check-in answers about yesterday.
 */
object NurseStoreSampleData : StoreSamples {
    /** A Sunday, the day the week in review arrives. */
    override val today = DayKey(2026, 11, 29)

    private data class Day(
        val sleep: Int, val energy: Int, val mood: Int, val downtime: Boolean,
        val shift: ShiftType, val length: ShiftLength? = null, val meal: Boolean? = null, val late: Boolean? = null,
        val signals: Int = 0,
    )

    /** Monday to Sunday. */
    private val usualWeek = listOf(
        Day(3, 3, 3, downtime = true, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = false, signals = 1),
        Day(3, 3, 3, downtime = false, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = true, signals = 1),
        Day(3, 3, 4, downtime = true, ShiftType.DAY, ShiftLength.UP_TO_8, meal = true, late = false),
        Day(3, 3, 3, downtime = false, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false, late = true, signals = 1),
        Day(3, 4, 4, downtime = true, ShiftType.DAY, ShiftLength.ABOUT_10, meal = true, late = false),
        Day(4, 4, 4, downtime = true, ShiftType.OFF),
        Day(4, 4, 4, downtime = true, ShiftType.OFF),
    )

    /** The week just gone (Monday Nov 23 to today): lighter, with a day off mid-week, but meal breaks still missed. */
    private val lastSevenDays = listOf(
        Day(3, 3, 4, downtime = true, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = true),
        Day(3, 3, 3, downtime = false, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = false, signals = 1),
        Day(4, 3, 4, downtime = true, ShiftType.OFF),
        Day(3, 3, 3, downtime = true, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false, late = true),
        Day(4, 4, 4, downtime = true, ShiftType.DAY, ShiftLength.UP_TO_8, meal = true, late = false),
        Day(4, 4, 5, downtime = true, ShiftType.OFF),
        Day(4, 4, 4, downtime = true, ShiftType.OFF),
    )

    private val signalOrder = listOf(BodySignal.TENSION, BodySignal.TIRED_EYES, BodySignal.HEADACHE)

    override val checkIns: List<CheckIn> = (41 downTo 0).mapNotNull { ago ->
        if (ago == 30 || ago == 17) return@mapNotNull null // missed mornings
        val day = today.adding(-ago)
        val weekdayIndex = day.date.dayOfWeek.value - 1
        val base = if (ago <= 6) lastSevenDays[weekdayIndex] else usualWeek[weekdayIndex]
        // A little week-to-week variation, so the chart doesn't repeat exactly.
        val wobble = if (ago > 6 && (ago / 7) % 2 == 1 && weekdayIndex in 1..3) -1 else 0
        CheckIn(
            day = day,
            sleep = (base.sleep + wobble).coerceIn(1, 5),
            energy = base.energy,
            mood = (base.mood + if (ago % 9 == 4) -1 else 0).coerceIn(1, 5),
            bodySignals = signalOrder.take(base.signals).toSet(),
            hadDowntime = base.downtime,
            tookLunchBreak = base.meal,
            shift = base.shift,
            shiftLength = base.length,
            stayedLate = base.late,
        )
    }

    override val breathingDays: List<DayKey> = listOf(1, 3, 4, 8, 12, 15, 22).map { today.adding(-it) }

    override val report = TrendAnalyzer.report(checkIns, today)
    override val nudge = NudgeEngine.nudge(report)
    override val outlook = OutlookEngine.outlook(checkIns, today)
    override val lunch = WhatIfEngine.habit(WhatIfKind.LUNCH, checkIns, today, breathingDays)
    override val weekReview = WeekReview.make(checkIns, breathingDays, today)
}

/** The calendar import and milestones in the store pictures (28 and 29). */
object NurseCalendarSamples {
    private fun ev(title: String, start: String, end: String, allDay: Boolean = false) =
        com.burnoutguard.core.CalendarEvent(title, java.time.LocalDateTime.parse(start), java.time.LocalDateTime.parse(end), allDay)

    val reader = object : com.burnoutguard.app.calendar.CalendarReader {
        override fun calendars() = listOf(
            com.burnoutguard.app.calendar.PhoneCalendar(1, "Work roster"),
            com.burnoutguard.app.calendar.PhoneCalendar(2, "Personal"),
        )

        override fun events(calendarIds: Set<Long>, from: java.time.LocalDate, days: Int, zone: ZoneId) = listOf(
            ev("4 West nights", "2026-11-30T19:00", "2026-12-01T07:30"),
            ev("4 West nights", "2026-12-01T19:00", "2026-12-02T07:30"),
            ev("4 West nights", "2026-12-02T19:00", "2026-12-03T07:30"),
            ev("Staff huddle", "2026-12-04T08:00", "2026-12-04T08:30"),
            ev("Charge day", "2026-12-05T07:00", "2026-12-05T19:30"),
            ev("Annual leave", "2026-12-06T00:00", "2026-12-07T00:00", allDay = true),
            ev("Clinic cover", "2026-12-08T11:00", "2026-12-08T19:00"),
        )
    }

    /** Six weeks of check-ins, a map score 6 points down, good things, recovery days and planned shifts. */
    val milestones = com.burnoutguard.core.Milestones.milestones(
        com.burnoutguard.core.MilestoneStats(
            checkInDates = (0 until 26).map { NurseStoreSampleData.today.adding(-it) },
            mapScores = listOf(58.0, 52.0), goodThings = 16, sessionDays = 11, plannedShifts = 12,
        ),
    )

    /** Seen before: the first check-in and 7 check-ins. */
    val seen = listOf("firstCheckIn", "checkIns7")
}

/** The care points pictures (30 to 33). */
object NurseProgressSamples {
    /**
     * Leafy (320 points, 20 of 200 to Budding), an 8-day streak with the shield it earned on
     * day 7, and 10 of today's 20 care points: a state the engine can reach.
     */
    val leafy = com.burnoutguard.core.CareProgress(
        total = 320, today = 10, goal = 20, goalMet = false, streak = 8, bestStreak = 13, shields = 1,
        shieldedDays = emptyList(), atRisk = false, level = 4, levelName = "Leafy", levelFloor = 300, nextLevelAt = 500,
        week = listOf(25, 20, 30, 15, 20, 35, 10),
    )
}

/** The twelve stages of the plant, side by side: android/store/plant-stages.png. */
@RunWith(AndroidJUnit4::class)
@org.robolectric.annotation.GraphicsMode(org.robolectric.annotation.GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w1400dp-h200dp-xhdpi")
class PlantStagesPictureTest {
    @get:org.junit.Rule
    val compose = androidx.compose.ui.test.junit4.createAndroidComposeRule<androidx.activity.ComponentActivity>()

    @Test
    fun plantStages() {
        val dir = System.getProperty("widgetPreviewDir")?.let { java.io.File(it) }
        org.junit.Assume.assumeTrue(dir != null)
        compose.setContent {
            com.burnoutguard.app.ui.theme.BurnoutGuardTheme(darkTheme = false) {
                androidx.compose.foundation.layout.Box(
                    androidx.compose.ui.Modifier.fillMaxSize().background(com.burnoutguard.app.ui.theme.Burnout.colors.background),
                    contentAlignment = androidx.compose.ui.Alignment.Center,
                ) { com.burnoutguard.app.ui.screens.PlantStages() }
            }
        }
        compose.waitForIdle()
        val view = compose.activity.window.decorView
        val bitmap = android.graphics.Bitmap.createBitmap(view.width, view.height, android.graphics.Bitmap.Config.ARGB_8888)
        view.draw(android.graphics.Canvas(bitmap))
        dir!!.mkdirs()
        java.io.File(dir, "plant-stages.png").outputStream().use { bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
    }
}
