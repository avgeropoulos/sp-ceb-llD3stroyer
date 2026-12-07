package com.burnoutguard.app.nurse

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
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
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.AddCeContent
import com.burnoutguard.app.ui.screens.CredentialDetailScreen
import com.burnoutguard.app.ui.screens.CredentialsCard
import com.burnoutguard.app.ui.screens.HardShiftNextDayCard
import com.burnoutguard.app.ui.screens.HardShiftScreen
import com.burnoutguard.app.ui.screens.HardShiftTodayRow
import com.burnoutguard.app.ui.screens.HoursPayCard
import com.burnoutguard.app.ui.screens.PickUpScreen
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import java.io.File
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Care points at 200% text: nothing cut off (docs/NURSE-PROGRESS.md). */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class NurseProgressLargeTextTest {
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
                BurnoutGuardTheme(darkTheme = false) {
                    Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) { content() }
                }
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
        val dir = File("build/progress-200pct").apply { mkdirs() }
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun SemanticsNode.layout(): TextLayoutResult {
        val results = mutableListOf<TextLayoutResult>()
        config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        return results.single()
    }

    private fun Rect.contains(other: Rect) =
        other.left >= left - 1 && other.top >= top - 1 && other.right <= right + 1 && other.bottom <= bottom + 1

    /** A whole screen that scrolls by itself, at 200% text. */
    private fun showScreen(content: @Composable () -> Unit) {
        compose.setContent {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = 2f)) {
                BurnoutGuardTheme(darkTheme = false) { content() }
            }
        }
    }

    private val today = NurseStoreSampleData.today

    @Test
    fun theStripAt200Percent() {
        show {
            com.burnoutguard.app.ui.screens.ProgressStrip(NurseProgressSamples.leafy.copy(streak = 14, shields = 2, atRisk = true, today = 0), onOpen = {})
            com.burnoutguard.app.ui.screens.ShieldUsedRow(today.adding(-1), onShown = {})
        }
        check("strip", scrolls = true)
        // The strip is one 48dp-or-more target.
        val strip = compose.onNodeWithText("Leafy").fetchSemanticsNode().boundsInRoot
        assertTrue(strip.height >= 48f)
    }

    @Test
    fun yourProgressAt200Percent() {
        showScreen { com.burnoutguard.app.ui.screens.YourProgressScreen(NurseProgressSamples.leafy, today, onBack = {}, onOpenMilestones = {}) }
        check("your-progress", scrolls = true)
    }

    @Test
    fun theGoalMomentAt200Percent() {
        showScreen {
            com.burnoutguard.app.ui.screens.GoalMoment(
                com.burnoutguard.app.CareMoment.GoalMet(20, 20, 7, shieldEarned = true), onDismiss = {}, reduceMotion = true, frame = 1f,
            )
        }
        check("goal-moment", scrolls = true)
    }

    @Test
    fun theLevelUpSheetAt200Percent() {
        showScreen {
            com.burnoutguard.app.ui.screens.LevelUpSheet(
                com.burnoutguard.app.CareMoment.LevelUp(7, 8, "Thriving"), onDismiss = {}, reduceMotion = true, grow = 1f,
            )
        }
        check("level-up", scrolls = true)
    }

    @Test
    fun theSettingsAt200Percent() {
        show { com.burnoutguard.app.ui.screens.CareGoalSettings(20, onGoal = {}, reminder = true, onReminder = {}) }
        check("settings", scrolls = true)
    }

    @Test
    fun theToastAt200Percent() {
        show { com.burnoutguard.app.ui.screens.CareToast(10, 4) }
        check("toast")
    }
}
