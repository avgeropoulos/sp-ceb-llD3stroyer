package com.burnoutguard.app.nurse

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.BurnoutMapHowScreen
import com.burnoutguard.app.ui.screens.BurnoutMapQuestionsScreen
import com.burnoutguard.app.ui.screens.BurnoutMapScreen
import com.burnoutguard.app.ui.screens.GuidedSessionScreen
import com.burnoutguard.app.ui.screens.PlanRecoveryScreen
import com.burnoutguard.app.ui.screens.TalkToSomeoneScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.WhatHelpsScreen
import com.burnoutguard.core.HelpId
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.WhatHelps
import com.burnoutguard.core.WhatHelpsItem
import androidx.compose.ui.test.onAllNodesWithText
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.GuidedSessions
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.WorkChange
import com.burnoutguard.core.NurseMapText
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
 * The burnout map's screens at 200% text on a small phone (360 x 640 dp), like
 * UnwindLargeTextTest: every line of text is laid out whole (nothing cut off or
 * ellipsized). Pictures go to app/build/burnout-map-200pct, and dark-theme pictures at
 * normal size to app/build/burnout-map-dark, to look at; they are not kept.
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class BurnoutMapLargeTextTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun show(fontScale: Float = 2f, dark: Boolean = false, content: @Composable () -> Unit) {
        compose.setContent {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = fontScale)) {
                BurnoutGuardTheme(darkTheme = dark) { content() }
            }
        }
    }

    private fun check(name: String, dir: String = "burnout-map-200pct", scrolls: Boolean = true) {
        repeat(3) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        val root = compose.onRoot().fetchSemanticsNode().boundsInRoot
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
            if (!scrolls) assertTrue("\"$text\" is outside the screen in $name: ${node.boundsInRoot}", root.contains(node.boundsInRoot))
        }
        val view = compose.activity.window.decorView
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        val out = File("build/$dir").apply { mkdirs() }
        File(out, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    /** The text layout, or null for nodes (such as text fields) that don't offer one. */
    private fun SemanticsNode.layout(): TextLayoutResult? {
        val results = mutableListOf<TextLayoutResult>()
        config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        return results.singleOrNull()
    }

    private fun Rect.contains(other: Rect) =
        other.left >= left - 1 && other.top >= top - 1 && other.right <= right + 1 && other.bottom <= bottom + 1

    private val heavy = BurnoutMapSamples.record.let { r ->
        val last = r.latest!!
        r.adding(BurnoutMapSamples.profile, NurseMapResult(last.date, 82.0, last.likelihood, last.percentile, MapLevel.HEAVY, null))
    }

    @Test
    fun map() {
        show { BurnoutMapScreen(BurnoutMapSamples.record, {}, {}, {}, {}) }
        check("map-top")
        compose.onNodeWithText("Up and to the right is harder", substring = true).performScrollTo()
        check("map-key")
        compose.onAllNodesWithText("See the numbers")[0].performScrollTo().performClick()
        compose.onNodeWithText("The large dot is you today", substring = true).performScrollTo()
        check("map-numbers")
        compose.onNodeWithText("What helps you most").performScrollTo()
        check("map-what-helps-button")
        compose.onNodeWithText("Why you're here").performScrollTo()
        check("map-why")
        compose.onNodeWithText("Compared with nurses nationally").performScrollTo()
        check("map-compare")
    }

    @Test
    fun whereYouCouldBe() {
        val record = BurnoutMapSamples.record.copy(plan = NurseMapPlan(4, listOf(WorkChange.BREAKS, WorkChange.SHIFT)))
        show { BurnoutMapScreen(record, {}, {}, {}, {}) }
        compose.onNodeWithText("Where you could be").performScrollTo()
        check("projections-title")
        compose.onNodeWithText("If nothing changes").performScrollTo()
        check("projections-chart")
        compose.onNodeWithText("With a typical program").performScrollTo()
        check("projections-rows")
        compose.onNodeWithText("Shape your plan").performScrollTo()
        check("projections-days")
        compose.onNodeWithText("Cap my week at 40 hours").performScrollTo()
        check("projections-changes")
        compose.onNodeWithText("Small dot: you today", substring = true).performScrollTo()
        check("projections-end-map")
        compose.onNodeWithText("Estimates from studies of nurses", substring = true).performScrollTo()
        check("projections-disclaimer")
        compose.onAllNodesWithText("See the numbers")[1].performScrollTo().performClick()
        compose.onNodeWithText("Shaded bands", substring = true).performScrollTo()
        check("projections-numbers")
    }

    @Test
    fun mapAtLevelFour() {
        show { BurnoutMapScreen(heavy, {}, {}, {}, {}) }
        compose.onNodeWithText("Call 988").performScrollTo()
        check("map-level-4")
    }

    @Test
    fun questions() {
        show { BurnoutMapQuestionsScreen(BurnoutMapSamples.profile, {}, { _, _, _ -> }) }
        check("questions-work")
        compose.onNodeWithText("Rarely or never").performScrollTo()
        check("questions-work-end")
        compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText(NurseMapText.frequencyAnswers[4]).performScrollTo().performClick()
        compose.onNodeWithText("Next").performClick()
        check("questions-item-2")
    }

    @Test
    fun guidedSession() {
        var now = 0.0
        compose.mainClock.autoAdvance = false
        show { GuidedSessionScreen(GuidedSessions.bodyScan, {}, {}, clock = { now }, reduceMotion = true) }
        check("guided-start")
        compose.onNodeWithText("Start").performClick()
        now = 30.0
        check("guided-running")
    }

    @Test
    fun howThisWorks() {
        show { BurnoutMapHowScreen(onBack = {}) }
        check("how-top")
        compose.onNodeWithText("Every extra patient adds up").performScrollTo()
        check("how-staffing")
        compose.onNodeWithText("What raises burnout, out of 100 nurses").performScrollTo()
        check("how-raises")
        compose.onNodeWithText("Rarely able to take breaks", useUnmergedTree = true).performScrollTo()
        check("how-raises-rows")
        repeat(compose.onAllNodesWithText("See the numbers").fetchSemanticsNodes().size) { i ->
            compose.onAllNodesWithText("See the numbers")[i].performScrollTo().performClick()
        }
        compose.onNodeWithText("Odds against 4 patients", useUnmergedTree = true).performScrollTo()
        check("how-staffing-numbers")
        compose.onNodeWithText("The meta-analysis in full").performScrollTo()
        check("how-forest")
        compose.onNodeWithText("Projections").performScrollTo()
        check("how-projections")
        compose.onNodeWithText("Assumptions").performScrollTo()
        check("how-projections-assumptions")
        compose.onNodeWithText("Honest limits").performScrollTo()
        check("how-limits")
    }

    @Test
    fun planRecovery() {
        show { PlanRecoveryScreen(onBack = {}) }
        check("plan-recovery")
    }

    @Test
    fun talkToSomeone() {
        show { TalkToSomeoneScreen(onBack = {}) }
        check("talk")
    }

    @Test
    fun todayCard() {
        show {
            TodayScreen(
                today = NurseStoreSampleData.today, checkIn = NurseStoreSampleData.checkIns.last(),
                nudge = NurseStoreSampleData.nudge, streak = 5, outlook = NurseStoreSampleData.outlook,
                errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {},
                onScheduleLunch = { true }, burnoutMap = BurnoutMapSamples.record,
            )
        }
        compose.onNodeWithText("See your map").performScrollTo()
        check("today-map")
        compose.onNodeWithText("See what helps").performScrollTo()
        check("today-what-helps")
    }

    /** Dark theme at normal text size, for a look at the colours. */
    @Test
    fun darkMap() {
        show(fontScale = 1f, dark = true) { BurnoutMapScreen(heavy, {}, {}, {}, {}) }
        check("map", dir = "burnout-map-dark")
        compose.onNodeWithText("If nothing changes").performScrollTo()
        check("map-projections", dir = "burnout-map-dark")
        compose.onNodeWithText("Small dot: you today", substring = true).performScrollTo()
        check("map-projections-end", dir = "burnout-map-dark")
        compose.onNodeWithText(PlanStep.TALK_TO_SOMEONE.title).performScrollTo()
        check("map-plan", dir = "burnout-map-dark")
    }

    @Test
    fun darkCharts() {
        show(fontScale = 1f, dark = true) { BurnoutMapHowScreen(onBack = {}) }
        compose.onNodeWithText("Every extra patient adds up").performScrollTo()
        check("charts", dir = "burnout-map-dark")
        compose.onNodeWithText("What raises burnout, out of 100 nurses").performScrollTo()
        check("raises", dir = "burnout-map-dark")
        repeat(compose.onAllNodesWithText("See the numbers").fetchSemanticsNodes().size) { i ->
            compose.onAllNodesWithText("See the numbers")[i].performScrollTo().performClick()
        }
        compose.onNodeWithText("The meta-analysis in full").performScrollTo()
        check("forest", dir = "burnout-map-dark")
    }

    @Test
    fun whatHelps() {
        show { WhatHelpsScreen(BurnoutMapSamples.record.copy(plan = NurseMapPlan(3, listOf(WorkChange.BREAKS))), onBack = {}) }
        check("helps-top")
        WhatHelps.rank(BurnoutMapSamples.profile).forEachIndexed { i, item ->
            compose.onNodeWithText(helpsName(item)).performScrollTo()
            check("helps-row-$i")
        }
        compose.onNodeWithText("Start a guided session").performScrollTo().performClick()
        compose.onNodeWithText(GuidedSessions.bodyScan.title).performScrollTo()
        check("helps-sessions")
        compose.onNodeWithText("Also showed promise").performScrollTo()
        check("helps-also")
        compose.onNodeWithText("A say in your schedule").performScrollTo()
        check("helps-also-schedule")
        compose.onNodeWithText("Points are estimates", substring = true).performScrollTo()
        check("helps-footer")
    }

    @Test
    fun whatHelpsWithoutAMap() {
        show { WhatHelpsScreen(NurseMapRecord(), onBack = {}) }
        check("helps-no-map")
        compose.onNodeWithText("Start a guided session").performScrollTo()
        check("helps-no-map-program")
    }

    @Test
    fun darkWhatHelps() {
        show(fontScale = 1f, dark = true) { WhatHelpsScreen(BurnoutMapSamples.record.copy(plan = NurseMapPlan(3, listOf(WorkChange.SHIFT))), onBack = {}) }
        check("helps", dir = "burnout-map-dark")
        compose.onNodeWithText("Cap your week at 40 hours").performScrollTo()
        check("helps-rows", dir = "burnout-map-dark")
    }

    private fun helpsName(item: WhatHelpsItem): String = when (item.id) {
        HelpId.PROGRAM -> "A relaxation or mindfulness routine"
        HelpId.BREAKS -> "Take your breaks on most shifts"
        HelpId.SHIFT -> "Shifts of 8 hours or less"
        HelpId.HOURS -> "Cap your week at 40 hours"
        HelpId.STAFFING -> "${item.fewerPatients} fewer patients per nurse on your unit"
    }
}
