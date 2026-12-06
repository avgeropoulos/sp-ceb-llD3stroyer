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

/** The nurse tools at 200% text: nothing cut off (docs/NURSE-TOOLS.md). */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class NurseToolsLargeTextTest {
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
        val dir = File("build/tools-200pct").apply { mkdirs() }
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

    private val now = ZonedDateTime.of(2026, 11, 29, 10, 0, 0, 0, ZoneId.of("America/New_York"))
    private val today = NurseStoreSampleData.today

    @Test
    fun hoursAndPayAt200Percent() {
        show { HoursPayCard(NurseToolsSamples.pay, NurseHookSamples.roster, today, onOpenSettings = {}, onPickUp = {}) }
        check("hours-and-pay", scrolls = true)
    }

    @Test
    fun pickUpAt200Percent() {
        showScreen {
            PickUpScreen(
                NurseToolsSamples.threeNights, NurseToolsSamples.pay, BurnoutMapSamples.record, 30, now, today.adding(4),
                onAdd = {}, onBack = {}, onOpenSource = {}, initialKind = ShiftSleepKind.NIGHT,
            )
        }
        check("pick-up", scrolls = true)
    }

    @Test
    fun credentialsAt200Percent() {
        show { CredentialsCard(NurseToolsSamples.credentials, today, onAdd = {}, onOpen = {}) }
        check("credentials", scrolls = true)
    }

    @Test
    fun credentialDetailAt200Percent() {
        val tools = NurseToolsSamples.credentials
        showScreen {
            CredentialDetailScreen(
                tools.credential("rn")!!, tools, today, onAddCe = {}, onRenew = {}, onDelete = {}, onSetReminders = { true }, onBack = {},
            )
        }
        check("credential-detail", scrolls = true)
    }

    @Test
    fun addCeAt200Percent() {
        show { AddCeContent(today) { _, _, _, _ -> } }
        check("add-ce", scrolls = true)
    }

    @Test
    fun afterAHardShiftAt200Percent() {
        showScreen { HardShiftScreen(onClose = {}, onOpenBreathing = {}, onOpenSleep = {}, onSave = { _, _ -> }, onOpenSource = {}) }
        check("hard-shift-1", scrolls = true)
        for (step in 2..5) {
            compose.onNodeWithText("Next").performClick()
            check("hard-shift-$step", scrolls = true)
        }
    }

    @Test
    fun theTodayEntryPointsAt200Percent() {
        show {
            HardShiftNextDayCard(onOk = {}, onTakeMoment = {})
            HardShiftTodayRow(onOpen = {})
        }
        check("hard-shift-today")
    }
}
