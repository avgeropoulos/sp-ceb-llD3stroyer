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
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.BreathingGardenScreen
import com.burnoutguard.app.ui.screens.BubblePopScreen
import com.burnoutguard.app.ui.screens.CalmMatchScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.MatchGame
import java.io.File
import java.util.Locale
import kotlin.random.Random
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * The Unwind card and games at 200% text on a small phone (360 x 640 dp): every line of
 * text is laid out whole (nothing cut off or ellipsized) and, unless it scrolls, sits
 * inside the screen. Pictures go to app/build/unwind-200pct to look at; they are not
 * store screenshots and are not kept.
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class UnwindLargeTextTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun show(content: @Composable () -> Unit) {
        compose.setContent {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = 2f)) {
                BurnoutGuardTheme(darkTheme = false) { content() }
            }
        }
    }

    /** Checks every text on screen, then saves a picture of it. */
    private fun check(name: String, scrolls: Boolean = false) {
        repeat(3) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        val root = compose.onRoot().fetchSemanticsNode().boundsInRoot
        val texts = compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text), useUnmergedTree = true)
            .fetchSemanticsNodes()
        assertTrue("$name shows text", texts.isNotEmpty())
        for (node in texts) {
            val text = node.config[SemanticsProperties.Text].joinToString()
            val layout = node.layout()
            // Each line fits the text's own box, and all lines fit its height. (hasVisualOverflow
            // can't be used here: the layout read through semantics is laid out at the full
            // available width, so it reports a width overflow for any wrap-content text.)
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
        val dir = File("build/unwind-200pct").apply { mkdirs() }
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun SemanticsNode.layout(): TextLayoutResult {
        val results = mutableListOf<TextLayoutResult>()
        config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        return results.single()
    }

    private fun Rect.contains(other: Rect) =
        other.left >= left - 1 && other.top >= top - 1 && other.right <= right + 1 && other.bottom <= bottom + 1

    @Test
    fun todayCard() {
        show {
            TodayScreen(
                today = NurseStoreSampleData.today, checkIn = NurseStoreSampleData.checkIns.last(),
                nudge = NurseStoreSampleData.nudge, streak = 5, outlook = NurseStoreSampleData.outlook,
                errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {},
                onScheduleLunch = { true },
            )
        }
        compose.onNodeWithText("Breathing garden").performScrollTo()
        check("today-unwind", scrolls = true)
    }

    @Test
    fun bubblePop() {
        var now = 0.0
        compose.mainClock.autoAdvance = false
        show { BubblePopScreen(onClose = {}, clock = { now }, reduceMotion = true, random = Random(5)) }
        for (step in 1..6) {
            now = step * 0.75
            compose.mainClock.advanceTimeByFrame()
        }
        check("bubble-pop")
        compose.onAllNodesWithContentDescription("Bubble")[0].performClick()
        now = 61.0
        repeat(2) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        check("bubble-pop-end")
    }

    @Test
    fun calmMatch() {
        val seed = 7L
        val deck = MatchGame(seed).symbols
        compose.mainClock.autoAdvance = false
        show { CalmMatchScreen(onClose = {}, newSeed = { seed }, reduceMotion = true) }
        repeat(2) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        for (pair in 0 until MatchGame.PAIR_COUNT) {
            deck.indices.filter { deck[it] == pair }.forEach {
                compose.onNodeWithContentDescription("Card ${it + 1}, face down").performClick()
                repeat(2) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
            }
            if (pair == 1) check("calm-match")
        }
        check("calm-match-end")
    }

    @Test
    fun breathingGarden() {
        var now = 0.0
        compose.mainClock.autoAdvance = false
        show { BreathingGardenScreen(onComplete = {}, onClose = {}, clock = { now }, reduceMotion = true) }
        check("garden-start", scrolls = true)
        val circle = compose.onNodeWithContentDescription("Hold to breathe in, let go to breathe out")
        circle.performTouchInput { down(center) }
        now += 0.5
        circle.performTouchInput { up() }
        check("garden-hint", scrolls = true)
        repeat(6) {
            circle.performTouchInput { down(center) }
            now += 3.0
            if (it == 2) check("garden-holding", scrolls = true)
            circle.performTouchInput { up() }
            now += 1.0
            repeat(2) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        }
        check("garden-end")
    }
}
