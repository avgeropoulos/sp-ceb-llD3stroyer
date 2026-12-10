package com.burnoutguard.app.nurse

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.NURSE_TAB_ROUTES
import com.burnoutguard.app.ui.NurseTabBar
import com.burnoutguard.app.ui.Routes
import com.burnoutguard.app.ui.screens.FindingsScreen
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.LearnTabScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.WhereYouAreCard
import com.burnoutguard.app.ui.screens.greeting
import com.burnoutguard.app.ui.screens.shiftsLately
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.app.R
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseFindings
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.ShiftType
import java.io.File
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Shiftbloom's tabs, headers, Today, My plan and the "Where you are" card (docs/NURSE-NAV.md). */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class NurseNavTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private val today = NurseStoreSampleData.today

    /** What is on screen: setContent may run once per test, so later calls swap the content. */
    private val shown = mutableStateOf<(@Composable () -> Unit)?>(null)
    private var started = false

    private fun show(fontScale: Float = 1f, content: @Composable () -> Unit) {
        shown.value = content
        if (!started) {
            started = true
            compose.setContent {
                val density = LocalDensity.current
                CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = fontScale)) {
                    BurnoutGuardTheme(darkTheme = false) {
                        // A fresh screen each time, as a new destination would be.
                        val current = shown.value
                        androidx.compose.runtime.key(current) { current?.invoke() }
                    }
                }
            }
        }
        compose.waitForIdle()
    }

    @Composable
    private fun Today(record: NurseMapRecord = NurseMapRecord(), onOpenSettings: () -> Unit = {}, onStep: (PlanStep) -> Unit = {}, onQuestions: () -> Unit = {}, onPlan: () -> Unit = {}) =
        TodayScreen(
            // No nudge today, so the one next step after the check-in is Your next step (docs/SHIFTBLOOM-FIRST-WEEK.md D.12).
            today = today, checkIn = NurseStoreSampleData.checkIns.last(), nudge = null, streak = 3,
            outlook = Outlook.NeedMoreData(3, 14, 11), errorMessage = null, onDismissError = {}, onStartCheckIn = {},
            onStartBreathing = {}, onScheduleLunch = { false }, hour = 10, burnoutMap = record,
            onOpenStep = onStep, onRetakeBurnoutMap = onQuestions, onOpenMyPlan = onPlan, onOpenSettings = onOpenSettings,
        )

    // -----------------------------------------------------------------------------------------
    // Tabs and the gear
    // -----------------------------------------------------------------------------------------

    @Test
    fun theTabBarHasFiveNurseTabsAndNoSettings() {
        assertEquals(listOf(Routes.TODAY, Routes.PLAN, Routes.SLEEP, Routes.INSIGHTS_TAB, Routes.LEARN), NURSE_TAB_ROUTES)
        assertFalse(Routes.SETTINGS in NURSE_TAB_ROUTES)
        val selected = mutableListOf<String>()
        show { NurseTabBar(Routes.TODAY) { selected += it } }
        listOf("Today", "My plan", "Sleep", "Insights", "Learn").forEach { compose.onNodeWithText(it).assertIsDisplayed() }
        compose.onNodeWithText("Settings").assertDoesNotExist()
        compose.onNodeWithText("My plan").performClick()
        compose.onNodeWithText("Learn").performClick()
        assertEquals(listOf(Routes.PLAN, Routes.LEARN), selected)
    }

    @Test
    fun theGearInEveryHeaderOpensSettings() {
        var opened = 0
        val gear = { compose.onNodeWithContentDescription("Settings").performClick() }
        show { Today(onOpenSettings = { opened++ }) }
        gear()
        show { MyPlanScreen(NurseMapRecord(), today, onOpenSettings = { opened++ }, onStart = {}, onOpenStep = {}) }
        gear()
        show {
            SleepTabScreen(
                saved = null, latestShift = null, hasAccess = true, onChange = { emptyMap() }, onOpenSource = {},
                onSeePlans = {}, onOpenSettings = { opened++ }, lately = null, now = NurseHookSamples.now,
            )
        }
        gear()
        show {
            InsightsTabScreen(
                InsightsPage.TRENDS, {}, onOpenSettings = { opened++ }, checkIns = emptyList(), today = today,
                report = NurseStoreSampleData.report, weekReview = null, onOpenWeekReview = {}, outlook = Outlook.NeedMoreData(0, 14, 14),
                savedField = "Nursing", onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
            )
        }
        gear()
        show {
            LearnTabScreen(
                onOpenSettings = { opened++ }, onOpenGoodNews = {}, onOpenHardTruths = {}, onOpenResearch = {},
                onOpenArticle = {}, onOpenSource = {}, onOpenWhatHelps = {}, onOpenShiftSleep = {},
            )
        }
        gear()
        assertEquals(5, opened)
    }

    @Test
    fun headersGreetByTheTimeOfDay() {
        assertEquals(R.string.header_good_morning, greeting(5))
        assertEquals(R.string.header_good_morning, greeting(11))
        assertEquals(R.string.header_good_afternoon, greeting(12))
        assertEquals(R.string.header_good_afternoon, greeting(16))
        assertEquals(R.string.header_good_evening, greeting(17))
        assertEquals(R.string.header_good_evening, greeting(4))
        show { Today() }
        compose.onNodeWithText("Good morning").assertIsDisplayed()
        compose.onNodeWithText("Sunday, November 29").assertIsDisplayed()
    }

    // -----------------------------------------------------------------------------------------
    // Today
    // -----------------------------------------------------------------------------------------

    @Test
    fun todayNoLongerShowsTheMapWhatHelpsPlannerOrUnwindCards() {
        show { Today(BurnoutMapSamples.record) }
        compose.onNodeWithText("Your next step").performScrollTo().assertIsDisplayed()
        listOf(
            "Where am I on the burnout map?", "See your map", "What helps you most", "See what helps",
            "Plan sleep around your next shift", "Unwind for a minute",
        ).forEach { compose.onNodeWithText(it).assertDoesNotExist() }
        // The four quick tiles, and the finding of the day.
        listOf("Unwind", "Breathe for a minute", "Sleep plan", "My map").forEach { compose.onNodeWithText(it).performScrollTo().assertIsDisplayed() }
        compose.onNodeWithText("See all findings").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun yourNextStepStartsTheFirstStepOfThePlan() {
        val record = BurnoutMapSamples.record
        val first = NurseMap.plan(record.latest!!.level).first()
        val opened = mutableListOf<PlanStep>()
        var plan = 0
        show { Today(record, onStep = { opened += it }, onPlan = { plan++ }) }
        compose.onNodeWithText(first.title).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText(first.line).assertExists()
        compose.onNodeWithText("Start").performScrollTo().performClick()
        compose.onNodeWithText("See my plan").performScrollTo().performClick()
        assertEquals(listOf(first), opened)
        assertEquals(1, plan)
    }

    @Test
    fun yourNextStepBeforeTheFirstMapOpensTheQuestions() {
        var questions = 0
        show { Today(onQuestions = { questions++ }) }
        compose.onNodeWithText("Find out where you stand").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("About a minute, then a plan made for you.").assertExists()
        compose.onNodeWithText("See my plan").assertDoesNotExist()
        compose.onNodeWithText("Start").performScrollTo().performClick()
        // The My map tile, before a map, opens the questions too.
        compose.onNodeWithText("My map").performScrollTo().performClick()
        assertEquals(2, questions)
    }

    // -----------------------------------------------------------------------------------------
    // Where you are
    // -----------------------------------------------------------------------------------------

    private fun result(score: Double, percentile: Double, level: MapLevel) =
        NurseMapResult(today, score, 0.3, percentile, level, null)

    private fun summaryOf(result: NurseMapResult): String {
        show { WhereYouAreCard(result) }
        return compose.onNodeWithContentDescription("How you feel:", substring = true)
            .fetchSemanticsNode().config[SemanticsProperties.ContentDescription].single()
    }

    @Test
    fun whereYouAreGivesTheTakeawayForEachCase() {
        assertEquals(
            "How you feel: 20 of 100, Steady. Your work load: Lighter than 70 of 100 US nurses. " +
                "Lighter load, and you're coping well. Keep your small habits.",
            summaryOf(result(20.0, 30.0, MapLevel.STEADY)),
        )
        assertEquals(
            "How you feel: 40 of 100, Watch. Your work load: Heavier than 60 of 100 US nurses. " +
                "Heavy load, but you're coping for now. Protect your recovery.",
            summaryOf(result(40.0, 60.0, MapLevel.WATCH)),
        )
        assertEquals(
            "How you feel: 61 of 100, Strained. Your work load: Lighter than 51 of 100 US nurses. " +
                "You're feeling it, even with a lighter load. Recovery comes first.",
            summaryOf(result(60.7, 49.4, MapLevel.STRAINED)),
        )
        assertEquals(
            "How you feel: 82 of 100, Heavy. Your work load: Heavier than 50 of 100 US nurses. " +
                "Heavy load, and you're feeling it. Your plan starts with the biggest wins.",
            summaryOf(result(82.0, 49.5, MapLevel.HEAVY)),
        )
    }

    @Test
    fun meterTwoSaysHeavierFrom50AndLighterBelow() {
        assertTrue(summaryOf(result(30.0, 50.0, MapLevel.STEADY)).contains("Heavier than 50 of 100 US nurses."))
        assertTrue(summaryOf(result(30.0, 96.2, MapLevel.WATCH)).contains("Heavier than 96 of 100 US nurses."))
        assertTrue(summaryOf(result(30.0, 49.4, MapLevel.STEADY)).contains("Lighter than 51 of 100 US nurses."))
        assertTrue(summaryOf(result(30.0, 0.0, MapLevel.STEADY)).contains("Lighter than 100 of 100 US nurses."))
        // A level stepped up by the work load still names the score's own segment.
        assertTrue(summaryOf(result(30.0, 80.0, MapLevel.WATCH)).startsWith("How you feel: 30 of 100, Steady."))
    }

    @Test
    fun whereYouAreAddsNursesLikeYouFromTheProfile() {
        show { WhereYouAreCard(result(20.0, 30.0, MapLevel.STEADY), profile = BurnoutMapSamples.profile) }
        val line = "Among US women nurses aged 30 to 39, 59% felt burned out a few times a week or more in 2021 (men the same age: 56%)."
        val summary = compose.onNodeWithContentDescription("How you feel:", substring = true)
            .fetchSemanticsNode().config[SemanticsProperties.ContentDescription].single()
        assertTrue(summary, summary.endsWith("Keep your small habits. $line A national survey figure, not a prediction about you."))
        compose.onNodeWithText(line, useUnmergedTree = true).assertExists()
        compose.onNodeWithText("A national survey figure, not a prediction about you.", useUnmergedTree = true).assertExists()
    }

    @Test
    fun hardTruthsShowTheGenderAgeCardWithItsFourBars() {
        show { FindingsScreen(good = false, onBack = {}) }
        compose.onNodeWithText("For women, burnout eases less with age").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("+9 points").performScrollTo().assertIsDisplayed()
        listOf("Under 30 women", "Under 30 men", "60 or older women", "60 or older men").forEach { label ->
            compose.onNodeWithText(label).performScrollTo().assertIsDisplayed()
        }
        compose.onNodeWithText("Share who felt burned out often, by age and sex").performScrollTo().assertIsDisplayed()
        compose.onAllNodesWithText("38%").assertCountEquals(1)
        compose.onAllNodesWithText("29%").assertCountEquals(1)
    }

    @Test
    fun myPlanStartsWithWhereYouAreThenThePlan() {
        val record = BurnoutMapSamples.record
        show { MyPlanScreen(record, today, onOpenSettings = {}, onStart = {}, onOpenStep = {}) }
        compose.onNodeWithContentDescription("How you feel:", substring = true).assertIsDisplayed()
        compose.onNodeWithText("Your plan").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("What helps most for you").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("If nothing changes: about", substring = true).performScrollTo().assertIsDisplayed()
        listOf("See the full map", "Retake the questions", "How this works").forEach {
            compose.onNodeWithText(it).performScrollTo().assertIsDisplayed()
        }
        // The last map was 3 days ago: no retake due yet.
        compose.onNodeWithText("Due").assertDoesNotExist()
    }

    @Test
    fun myPlanBeforeTheFirstMapStartsTheQuestions() {
        var started = 0
        show { MyPlanScreen(NurseMapRecord(), today, onOpenSettings = {}, onStart = { started++ }, onOpenStep = {}) }
        compose.onNodeWithText("Find out where you stand").assertIsDisplayed()
        compose.onNodeWithText("About a minute: a few questions about your work and how you've been feeling. You'll get a plan made for you.").assertExists()
        compose.onNodeWithText("Start").performScrollTo().performClick()
        assertEquals(1, started)
    }

    @Test
    fun myPlanShowsTheDueChipAfter14Days() {
        val record = BurnoutMapSamples.record
        show { MyPlanScreen(record, record.latest!!.date.adding(14), onOpenSettings = {}, onStart = {}, onOpenStep = {}) }
        compose.onNodeWithText("Retake the questions").performScrollTo()
        compose.onNodeWithText("Due", useUnmergedTree = true).assertExists()
    }

    // -----------------------------------------------------------------------------------------
    // Sleep and Learn
    // -----------------------------------------------------------------------------------------

    @Test
    fun learnTilesCountTheFindings() {
        val findings = NurseFindings.bundled
        var good = 0
        var hard = 0
        var research = 0
        show {
            LearnTabScreen(
                onOpenSettings = {}, onOpenGoodNews = { good++ }, onOpenHardTruths = { hard++ }, onOpenResearch = { research++ },
                onOpenArticle = {}, onOpenSource = {}, onOpenWhatHelps = {}, onOpenShiftSleep = {},
            )
        }
        compose.onNodeWithText("${findings.good.size} findings").assertIsDisplayed()
        compose.onNodeWithText("${findings.hard.size} findings").assertIsDisplayed()
        compose.onNodeWithText("Good news").performClick()
        compose.onNodeWithText("Hard truths").performClick()
        compose.onNodeWithText("Research charts").performClick()
        assertEquals(listOf(1, 1, 1), listOf(good, hard, research))
        // The library follows, unchanged.
        compose.onNodeWithText("By the numbers").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun sleepShowsShiftsLatelyOnlyWithShiftAnswers() {
        val lately = shiftsLately(NurseStoreSampleData.checkIns, today)!!
        assertEquals(4, lately.shiftsWorked)
        val noShifts = listOf(CheckIn(today, 3, 3, 3, emptySet(), true))
        assertEquals(null, shiftsLately(noShifts, today))
        assertEquals(null, shiftsLately(listOf(CheckIn(today.adding(-8), 3, 3, 3, emptySet(), true, shift = ShiftType.DAY)), today))
        show {
            SleepTabScreen(
                saved = NurseHookSamples.nightShift, latestShift = null, hasAccess = true, onChange = { emptyMap() },
                onOpenSource = {}, onSeePlans = {}, onOpenSettings = {}, lately = lately, now = NurseHookSamples.now,
            )
        }
        compose.onNodeWithText("Your shifts lately").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Shifts worked: ${lately.shiftsWorked}").assertExists()
        compose.onNodeWithText("Night shifts: ${lately.nightShifts}").assertExists()
        compose.onNodeWithText("12 hours or more: ${lately.longShifts}").assertExists()
        compose.onNodeWithText("Meal breaks: ${lately.lunchBreakDays} of ${lately.lunchAnswered} shifts").assertExists()
    }

    @Test
    fun sleepWithoutAccessOffersThePlans() {
        var plans = 0
        show {
            SleepTabScreen(
                saved = null, latestShift = null, hasAccess = false, onChange = { emptyMap() }, onOpenSource = {},
                onSeePlans = { plans++ }, onOpenSettings = {}, lately = null, now = NurseHookSamples.now,
            )
        }
        compose.onNodeWithText("Plan sleep around every shift").assertIsDisplayed()
        compose.onNodeWithText("When to stop caffeine, wind down and sleep, from published sleep research.").assertExists()
        compose.onNodeWithText("Shift").assertDoesNotExist()
        compose.onNodeWithText("See plans").performScrollTo().performClick()
        assertEquals(1, plans)
    }

    // -----------------------------------------------------------------------------------------
    // 200% text
    // -----------------------------------------------------------------------------------------

    private fun SemanticsNode.layout(): TextLayoutResult? {
        val results = mutableListOf<TextLayoutResult>()
        config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        return results.singleOrNull()
    }

    /** Every line of text laid out whole; a picture to look at goes to app/build/nurse-nav-200pct. */
    private fun checkText(name: String) {
        repeat(3) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        val texts = compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text), useUnmergedTree = true).fetchSemanticsNodes()
        assertTrue(texts.isNotEmpty())
        for (node in texts) {
            val text = node.config[SemanticsProperties.Text].joinToString()
            val layout = node.layout() ?: continue
            for (line in 0 until layout.lineCount) {
                assertTrue("\"$text\" line $line is cut off in $name", layout.getLineRight(line) - layout.getLineLeft(line) <= layout.size.width + 1)
            }
            assertTrue("\"$text\" is cut off at the bottom in $name", layout.multiParagraph.height <= layout.size.height + 1)
            assertFalse("\"$text\" is ellipsized in $name", (0 until layout.lineCount).any { layout.isLineEllipsized(it) })
        }
        val view = compose.activity.window.decorView
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        val out = File("build/nurse-nav-200pct").apply { mkdirs() }
        File(out, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    fun largeText() {
        show(fontScale = 2f) { Today(BurnoutMapSamples.record) }
        checkText("today-top")
        compose.onNodeWithText("Your next step").performScrollTo()
        checkText("today-next-step")
        compose.onNodeWithText("Breathe for a minute").performScrollTo()
        checkText("today-tiles")
        show(fontScale = 2f) { MyPlanScreen(BurnoutMapSamples.record, today, onOpenSettings = {}, onStart = {}, onOpenStep = {}) }
        checkText("plan-top")
        compose.onNodeWithText("What helps most for you").performScrollTo()
        checkText("plan-helps")
        compose.onNodeWithText("See the full map").performScrollTo()
        checkText("plan-links")
        show(fontScale = 2f) {
            LearnTabScreen(
                onOpenSettings = {}, onOpenGoodNews = {}, onOpenHardTruths = {}, onOpenResearch = {},
                onOpenArticle = {}, onOpenSource = {}, onOpenWhatHelps = {}, onOpenShiftSleep = {},
            )
        }
        checkText("learn")
        // The gear keeps its label at any size.
        compose.onAllNodesWithContentDescription("Settings").assertCountEquals(1)
    }
}
