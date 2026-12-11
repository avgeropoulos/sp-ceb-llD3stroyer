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
import androidx.compose.ui.test.assertHasClickAction
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.NurseTabBar
import com.burnoutguard.app.ui.Routes
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.LearnTabScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.shiftsLately
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import java.io.File
import java.util.Locale
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Shiftbloom's main screens at the largest system font size (200%) on a small phone, as
 * someone using TalkBack or very large text would meet them: every line of text whole, every
 * key button reachable and tappable, every control labelled and at least 48dp, selectable
 * answers with a role, a heading on each screen, and the charts, rings and plant described
 * in words. (Compose's enableAccessibilityChecks needs the Accessibility Test Framework,
 * which this project doesn't use, so the checks are written out here.)
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class NurseAccessibilityTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private val data = NurseStoreSampleData

    /** What is on screen: setContent may run once per test, so later calls swap the content. */
    private val shown = mutableStateOf<(@Composable () -> Unit)?>(null)
    private var started = false

    private fun show(content: @Composable () -> Unit) {
        shown.value = content
        if (!started) {
            started = true
            compose.setContent {
                val density = LocalDensity.current
                CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = 2f)) {
                    BurnoutGuardTheme(darkTheme = false) {
                        val current = shown.value
                        androidx.compose.runtime.key(current) { current?.invoke() }
                    }
                }
            }
        }
        settle()
    }

    private fun settle() {
        repeat(3) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
    }

    // -----------------------------------------------------------------------------------------
    // The checks
    // -----------------------------------------------------------------------------------------

    /**
     * Runs every check on what is on screen now. [name] names the failure messages and the
     * picture that goes to app/build/nurse-a11y-200pct.
     */
    private fun check(name: String, heading: Boolean = true) {
        settle()
        textIsWhole(name)
        controlsAreLabelledAndBigEnough(name)
        choicesHaveARole(name)
        if (heading) assertTrue(
            "$name has no heading",
            compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Heading), useUnmergedTree = true)
                .fetchSemanticsNodes().isNotEmpty(),
        )
        val view = compose.activity.window.decorView
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        val out = File("build/nurse-a11y-200pct").apply { mkdirs() }
        File(out, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    /** Each line fits its box, all lines fit its height, and nothing ends in "...". */
    private fun textIsWhole(name: String) {
        val texts = compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text), useUnmergedTree = true)
            .fetchSemanticsNodes()
        assertTrue("$name shows text", texts.isNotEmpty())
        for (node in texts) {
            val text = node.config[SemanticsProperties.Text].joinToString()
            val layout = node.layout() ?: continue
            for (line in 0 until layout.lineCount) {
                val lineWidth = layout.getLineRight(line) - layout.getLineLeft(line)
                assertTrue("\"$text\" line $line is cut off in $name", lineWidth <= layout.size.width + 1)
            }
            assertTrue("\"$text\" is cut off at the bottom in $name", layout.multiParagraph.height <= layout.size.height + 1)
            assertFalse("\"$text\" is ellipsized in $name", (0 until layout.lineCount).any { layout.isLineEllipsized(it) })
        }
    }

    /** Everything tappable says what it is and is at least 48 x 48dp. */
    private fun controlsAreLabelledAndBigEnough(name: String) {
        val density = compose.activity.resources.displayMetrics.density
        val controls = compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsActions.OnClick)).fetchSemanticsNodes()
        assertTrue("$name has something to tap", controls.isNotEmpty())
        for (node in controls) {
            val label = node.label()
            assertTrue("A control in $name has no label: ${node.config}", label.isNotBlank())
            // Unclipped size: a control scrolled off screen still has its full size.
            val w = node.size.width / density
            val h = node.size.height / density
            assertTrue("\"$label\" in $name is ${w.toInt()} x ${h.toInt()}dp, under 48dp", w >= 47.5f && h >= 47.5f)
        }
    }

    /** Selectable and on/off answers say what kind of control they are. */
    private fun choicesHaveARole(name: String) {
        val choices = compose.onAllNodes(
            SemanticsMatcher.keyIsDefined(SemanticsProperties.Selected) or SemanticsMatcher.keyIsDefined(SemanticsProperties.ToggleableState),
        ).fetchSemanticsNodes()
        for (node in choices) {
            assertTrue("\"${node.label()}\" in $name has no role", node.config.getOrNull(SemanticsProperties.Role) != null)
        }
    }

    private fun SemanticsNode.label(): String =
        (config.getOrNull(SemanticsProperties.ContentDescription).orEmpty() + config.getOrNull(SemanticsProperties.Text).orEmpty())
            .joinToString(" ")

    private fun SemanticsNode.layout(): TextLayoutResult? {
        val results = mutableListOf<TextLayoutResult>()
        config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        return results.singleOrNull()
    }

    /** [text] can be scrolled to, is on screen and can be tapped. */
    private fun reachable(text: String, index: Int = 0) {
        val node = compose.onAllNodesWithText(text)[index]
        // Buttons pinned under the page (the snapshot's) or above it (the check-in's Back) don't scroll.
        try {
            node.performScrollTo()
        } catch (_: AssertionError) {
        }
        node.assertIsDisplayed()
        node.assertHasClickAction()
    }

    /** A chart, ring or plant drawn on a canvas is described in words. */
    private fun described(contentDescription: String) {
        val nodes = compose.onAllNodesWithContentDescription(contentDescription, substring = true, useUnmergedTree = true)
            .fetchSemanticsNodes()
        assertTrue("Nothing describes \"$contentDescription\"", nodes.isNotEmpty())
    }

    // -----------------------------------------------------------------------------------------
    // The screens
    // -----------------------------------------------------------------------------------------

    @Composable
    private fun Today(checkedIn: Boolean) = TodayScreen(
        today = data.today,
        checkIn = if (checkedIn) data.checkIns.last() else null,
        nudge = data.nudge,
        streak = data.report.checkInStreak,
        outlook = data.outlook,
        errorMessage = null,
        onDismissError = {},
        onStartCheckIn = {},
        onStartBreathing = {},
        onScheduleLunch = { true },
        onScheduleBreak = { null },
        hour = 10,
        burnoutMap = BurnoutMapSamples.record,
        progress = NurseProgressSamples.leafy,
    )

    @Test
    fun today() {
        show { Today(checkedIn = false) }
        check("today-top")
        reachable("Start today's check-in")
        // The progress strip's plant and today's goal ring are read out in words.
        described("Your plant:")
        described("care points today")
        compose.onNodeWithContentDescription("Settings").assertHasClickAction()
        show { Today(checkedIn = true) }
        reachable("Breathe for a minute")
        check("today-tiles")
    }

    @Test
    fun snapshot() {
        show { SnapshotScreen(NurseHookSamples.firstResult, today = data.today, onStartPlan = {}, onNotNow = {}) }
        check("snapshot")
        // Pinned under the page, so both stay in reach at any text size.
        reachable("Start my 12-week plan")
        reachable("Not now")
        described("Your score is")
        described("If nothing changes")
        scrollToEnd()
        check("snapshot-end")
    }

    @Test
    fun paywall() {
        show {
            PaywallScreen(
                plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                onDebugBypass = {}, onDismissError = {},
                nurseMap = NurseHookSamples.firstResult, today = data.today, onAfterHardShift = {},
            )
        }
        check("paywall-top")
        described("With your plan")
        reachable("Yearly")
        reachable("Monthly")
        // Before Google Play's prices load, the rows say so (SB-08) and the button waits.
        check("paywall-buttons")
        reachable("Restore purchases")
        reachable("Terms")
        reachable("Privacy")
        check("paywall-links")
    }

    @Test
    fun myPlan() {
        show {
            MyPlanScreen(
                BurnoutMapSamples.record, today = data.today, onOpenSettings = {}, onStart = {}, onOpenStep = {},
                goodThings = com.burnoutguard.core.GoodThingsRecord(),
            )
        }
        check("my-plan")
        // The two meters are one sentence for TalkBack.
        described("How you feel:")
        reachable("See the full map")
        check("my-plan-links")
    }

    @Test
    fun sleep() {
        show {
            SleepTabScreen(
                saved = NurseHookSamples.nightShift, latestShift = null, hasAccess = true, onChange = { emptyMap() },
                onOpenSource = {}, onSeePlans = {}, onOpenSettings = {},
                lately = shiftsLately(data.checkIns, data.today), now = NurseHookSamples.now,
                roster = NurseHookSamples.roster,
            )
        }
        check("sleep")
        compose.onNodeWithText("Shift").performScrollTo()
        check("sleep-planner")
    }

    @Test
    fun insights() {
        show {
            InsightsTabScreen(
                page = InsightsPage.TRENDS, onPage = {}, onOpenSettings = {},
                checkIns = data.checkIns, today = data.today, report = data.report, weekReview = data.weekReview,
                onOpenWeekReview = {}, outlook = data.outlook, savedField = "Nursing",
                onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
                goodThings = NurseHookSamples.monthGoodThings, sessions = data.breathingDays,
                mapResults = BurnoutMapSamples.record.results, roster = NurseHookSamples.roster,
            )
        }
        check("insights")
        reachable("Outlook")
        check("insights-switch")
        // The strain chart is read as its points, in words.
        described("over the last")
        show {
            InsightsTabScreen(
                page = InsightsPage.OUTLOOK, onPage = {}, onOpenSettings = {},
                checkIns = data.checkIns, today = data.today, report = data.report, weekReview = data.weekReview,
                onOpenWeekReview = {}, outlook = data.outlook, savedField = "Nursing",
                onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
            )
        }
        // SB-02b: each day reads its range, with no "likely" about this user.
        described(", between ")
        // (Research findings quoted on the page, such as "likely to leave", are about studies, not her.)
        assertTrue(
            compose.onAllNodesWithContentDescription("likely between", substring = true, useUnmergedTree = true).fetchSemanticsNodes().isEmpty(),
        )
        assertTrue(compose.onAllNodesWithText("Likely heavier", substring = true, useUnmergedTree = true).fetchSemanticsNodes().isEmpty())
        check("insights-outlook")
    }

    @Test
    fun learn() {
        show {
            LearnTabScreen(
                onOpenSettings = {}, onOpenGoodNews = {}, onOpenHardTruths = {}, onOpenResearch = {},
                onOpenArticle = {}, onOpenSource = {}, onOpenWhatHelps = {}, onOpenShiftSleep = {},
                tools = NurseToolsSamples.credentials, today = data.today,
            )
        }
        check("learn")
        scrollToEnd()
        check("learn-end")
    }

    @Test
    fun checkIn() {
        show { CheckInFlowScreen(existing = null, canCancel = true, onCancel = {}, onSave = {}) }
        check("check-in-1")
        reachable("Well")
        compose.onNodeWithText("Well").performClick()
        reachable("Next")
        compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("Good").performScrollTo().performClick()
        compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("Great").performScrollTo().performClick()
        compose.onNodeWithText("Next").performClick()
        check("check-in-4")
        compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("Night shift").performScrollTo().performClick()
        check("check-in-5")
        reachable("Yes", 1)
        reachable("Next")
    }

    @Test
    fun theTabBar() {
        show { NurseTabBar(Routes.TODAY) {} }
        check("tab-bar", heading = false)
        // Each label is whole: not cut off by its tab (the tab clips what doesn't fit, so the
        // label's own layout can't tell).
        listOf("Today", "My plan", "Sleep", "Insights", "Learn").forEach { label ->
            val node = compose.onNodeWithText(label).assertIsDisplayed().fetchSemanticsNode()
            assertTrue("\"$label\" is cut off in the tab bar", node.boundsInRoot.width >= node.size.width - 1)
        }
    }

    /** Scrolls the page (the first thing that scrolls) to its end. */
    private fun scrollToEnd() {
        compose.onAllNodes(hasScrollAction())[0].performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, 100_000f) }
        settle()
    }
}
