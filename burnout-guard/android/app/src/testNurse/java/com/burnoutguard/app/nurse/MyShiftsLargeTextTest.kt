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
import com.burnoutguard.app.ui.screens.GoodThingsCard
import com.burnoutguard.app.ui.screens.GoodThingsEntryContent
import com.burnoutguard.app.ui.screens.MyShiftsCard
import com.burnoutguard.app.ui.screens.ShiftDayContent
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.GoodThingsRecord
import com.burnoutguard.core.MatchGame
import java.io.File
import java.time.ZoneId
import java.time.ZonedDateTime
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

/** My shifts and Three good things at 200% text: nothing cut off (docs/NURSE-SHIFTS.md). */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w360dp-h640dp-xhdpi")
class MyShiftsLargeTextTest {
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
        val dir = File("build/shifts-200pct").apply { mkdirs() }
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun SemanticsNode.layout(): TextLayoutResult {
        val results = mutableListOf<TextLayoutResult>()
        config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        return results.single()
    }

    private fun Rect.contains(other: Rect) =
        other.left >= left - 1 && other.top >= top - 1 && other.right <= right + 1 && other.bottom <= bottom + 1

    private val now = ZonedDateTime.of(2026, 11, 29, 10, 0, 0, 0, ZoneId.of("America/New_York"))

    @Test
    fun myShiftsAt200Percent() {
        show {
            MyShiftsCard(NurseHookSamples.roster, 30, now, onSaveShift = { _, _ -> }, onSetReminders = { false }, onLoadShift = {}, onOpenSource = {})
        }
        check("my-shifts", scrolls = true)
    }

    @Test
    fun theDaySheetAt200Percent() {
        show { ShiftDayContent(NurseStoreSampleData.today.adding(2), NurseHookSamples.roster.on(NurseStoreSampleData.today.adding(2))) {} }
        check("day-sheet", scrolls = true)
    }

    @Test
    fun threeGoodThingsAt200Percent() {
        show {
            GoodThingsCard(
                GoodThingsRecord().saving(NurseStoreSampleData.today, listOf(GoodThing("A colleague helped me"))),
                NurseStoreSampleData.today, onWrite = {}, onOpenSource = {}, onSetReminder = { false }, onSetReminderTime = { _, _ -> },
            )
        }
        check("good-things-card", scrolls = true)
    }

    @Test
    fun theEntryAt200Percent() {
        show { GoodThingsEntryContent(NurseHookSamples.goodThings) {} }
        check("good-things-entry", scrolls = true)
    }

    // Your calendar, and milestones (docs/NURSE-CALENDAR.md)

    @Test
    fun theImportPreviewAt200Percent() {
        val events = NurseCalendarSamples.reader.events(setOf(1L), NurseStoreSampleData.today.date, 14, now.zone)
        val result = com.burnoutguard.core.NurseCalendar.importEvents(events, emptySet(), NurseStoreSampleData.today)
        show { com.burnoutguard.app.ui.screens.ImportPreview(result, now) {} }
        compose.onNodeWithText("Skipped 2").performScrollTo().performClick()
        check("import-preview", scrolls = true)
        // The kind picker and the switch rows are at least 48dp tall.
        val kind = compose.onAllNodesWithContentDescription("Kind, Night. Change")[0].fetchSemanticsNode().size
        assertTrue(kind.height >= 48 * compose.density.density - 1)
    }

    @Test
    fun milestonesAt200Percent() {
        show {
            com.burnoutguard.app.ui.screens.MilestonesCard(NurseCalendarSamples.milestones, NurseCalendarSamples.seen)
            com.burnoutguard.app.ui.screens.NewMilestoneRow(com.burnoutguard.core.Milestone.MAP_DOWN_5, onOpen = {}, onShown = {})
        }
        check("milestones", scrolls = true)
    }
}
