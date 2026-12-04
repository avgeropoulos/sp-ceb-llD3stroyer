package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.BurnoutMapScreen
import com.burnoutguard.app.ui.screens.LibraryScreen
import com.burnoutguard.app.ui.screens.ResearchCharts
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.WhatHelpsScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.GuidedSessions
import com.burnoutguard.core.HelpId
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.WhatHelps
import com.burnoutguard.core.WhatHelpsItem
import com.burnoutguard.core.WorkChange
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** "What helps" (docs/NURSE-MAP.md §10) and the plain-language charts (§11) in Nurse Burnout Guard. */
@RunWith(AndroidJUnit4::class)
class WhatHelpsTest {
    @get:Rule
    val compose = createComposeRule()

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private val record = BurnoutMapSamples.record
    private val profile = BurnoutMapSamples.profile

    private fun name(item: WhatHelpsItem): String = when (item.id) {
        HelpId.PROGRAM -> "A relaxation or mindfulness routine"
        HelpId.BREAKS -> "Take your breaks on most shifts"
        HelpId.SHIFT -> "Shifts of 8 hours or less"
        HelpId.HOURS -> "Cap your week at 40 hours"
        HelpId.STAFFING -> "${item.fewerPatients} fewer patients per nurse on your unit"
    }

    /** Where [text] is, without scrolling, so tops taken one after another compare. */
    private fun top(text: String): Float = compose.onNodeWithText(text).fetchSemanticsNode().positionInRoot.y

    @Test
    fun theRankingIsShownInOrderWithPointsEvidenceAndActions() {
        val items = WhatHelps.rank(profile)
        // The sample nurse has every row: the program, three work changes and staffing.
        assertEquals(HelpId.entries.toSet(), items.map { it.id }.toSet())
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { WhatHelpsScreen(record, onBack = {}) } }
        compose.onNodeWithText("What helps you most").assertIsDisplayed()
        compose.onNodeWithText("Points lower on your burnout score (0 to 100)").assertIsDisplayed()
        compose.onNodeWithText("What this means for you:", substring = true).assertIsDisplayed()
        val tops = items.map { top(name(it)) }
        assertEquals("rows in the reference's order", tops.sorted(), tops)
        // Whole numbers, the program's range, and each evidence chip.
        items.forEach { item ->
            val n = NurseMap.rounded(item.points)
            compose.onNode(hasTexts(name(item), "about $n points lower")).performScrollTo().assertIsDisplayed()
        }
        val program = items.first { it.id == HelpId.PROGRAM }
        compose.onNodeWithText("likely ${NurseMap.rounded(program.low)} to ${NurseMap.rounded(program.high)}").assertExists()
        compose.onNode(hasTexts(name(program), "Trials, pooled")).assertExists()
        compose.onNode(hasTexts(name(items.first { it.id == HelpId.STAFFING }), "Surveys, pooled")).assertExists()
        compose.onNode(hasTexts(name(items.first { it.id == HelpId.BREAKS }), "Survey link")).assertExists()
        compose.onNodeWithText("In your plan: 3 days a week").performScrollTo().assertIsDisplayed()
        assertEquals(3, compose.onAllNodesWithText("Add to my plan").fetchSemanticsNodes().size)
        // Shifts, hours, and "A say in your schedule" below.
        assertEquals(3, compose.onAllNodesWithText("How to ask for it").fetchSemanticsNodes().size)
        compose.onNodeWithText("Remind me to take a break").assertExists()
        compose.onNodeWithText("Talk to someone about it").assertExists()
        compose.onNodeWithText("Nurses who could take their breaks had lower burnout than those who rarely could.").assertExists()
        // Also showed promise and the footer.
        compose.onNodeWithText("Also showed promise").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Try muscle relaxation").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Points are estimates on the up axis of your map", substring = true).performScrollTo().assertIsDisplayed()
    }

    private fun hasTexts(vararg texts: String) = SemanticsMatcher("has texts ${texts.toList()}") { node ->
        val all = node.config.getOrElse(SemanticsProperties.Text) { emptyList() }.map { it.text }
        texts.all { it in all }
    }

    @Test
    fun actionsGoToTheSessionsTheReminderAndThePlanPages() {
        val app = ApplicationProvider.getApplicationContext<Application>()
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val at = ZonedDateTime.of(2026, 11, 29, 15, 45, 0, 0, ZoneId.of("America/Chicago"))
        val opened = mutableListOf<String>()
        var reminders = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                WhatHelpsScreen(
                    record, onBack = {},
                    onOpenSession = { opened += "session:$it" },
                    onScheduleBreak = { reminders++; at },
                    onOpenRecovery = { opened += "recovery" },
                    onOpenTalk = { opened += "talk" },
                )
            }
        }
        compose.onNodeWithText("Start a guided session").performScrollTo().performClick()
        GuidedSessions.all.forEach { compose.onNodeWithText(it.title).performScrollTo().assertIsDisplayed() }
        compose.onNodeWithText(GuidedSessions.bodyScan.title).performClick()
        compose.onNodeWithText("Talk to someone about it").performScrollTo().performClick()
        compose.onAllNodesWithText("How to ask for it")[0].performScrollTo().performClick()
        compose.onNodeWithText("Try muscle relaxation").performScrollTo().performClick()
        compose.onNodeWithText("Talk to someone").performScrollTo().performClick()
        assertEquals(
            listOf("session:${GuidedSessions.bodyScan.id}", "talk", "recovery", "session:${GuidedSessions.muscleRelaxation.id}", "talk"),
            opened,
        )
        compose.onNodeWithText("Remind me to take a break").performScrollTo().performClick()
        compose.waitForIdle()
        // The existing 4-hour break reminder, and when it will go off.
        assertEquals(1, reminders)
        compose.onNodeWithText("Reminder set for 3:45", substring = true).assertExists()
    }

    /** The summary screen readers hear for "Where you could be". */
    private fun projectionSummary(plan: NurseMapPlan): String {
        val p = NurseMapProjections.project(profile, record.latest!!.cbiScore, plan)
        return "If nothing changes, about ${NurseMap.rounded(p.startScore)}. With a typical program, about " +
            "${NurseMap.rounded(p.program.endScore)} by week 12. With your plan, about ${NurseMap.rounded(p.plan.endScore)} by week 12."
    }

    @Test
    fun addToMyPlanChangesWhereYouCouldBe() {
        var shown by mutableStateOf(record)
        var onMap by mutableStateOf(false)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                if (onMap) {
                    BurnoutMapScreen(shown, {}, {}, {}, {}, onPlanChange = { shown = shown.copy(plan = it) })
                } else {
                    WhatHelpsScreen(shown, onBack = {}, onPlanChange = { shown = shown.copy(plan = it) })
                }
            }
        }
        // The toggles follow the ranking; find the breaks row's.
        val changes = WhatHelps.rank(profile).mapNotNull { it.workChange }
        val breaks = changes.indexOf(WorkChange.BREAKS)
        val toggle = { compose.onAllNodesWithText("Add to my plan", useUnmergedTree = false)[breaks] }
        toggle().performScrollTo().assertIsOff().performClick()
        compose.waitForIdle()
        assertEquals(NurseMapPlan(3, listOf(WorkChange.BREAKS)), shown.plan)
        assertEquals(1, compose.onAllNodesWithText("In your plan").fetchSemanticsNodes().size)
        compose.onNodeWithText("In your plan").assertIsOn()

        onMap = true
        compose.waitForIdle()
        compose.onNodeWithText("Where you could be").performScrollTo()
        compose.onNodeWithText("Take my breaks on most shifts").performScrollTo().assertIsOn()
        compose.onNodeWithContentDescription(projectionSummary(NurseMapPlan(3, listOf(WorkChange.BREAKS)))).assertExists()
        assertNotEquals(projectionSummary(NurseMapPlan()), projectionSummary(NurseMapPlan(3, listOf(WorkChange.BREAKS))))
        // And back: a change made on the map shows on What helps.
        compose.onNodeWithText("Cap my week at 40 hours").performScrollTo().performClick()
        onMap = false
        compose.waitForIdle()
        assertEquals(2, compose.onAllNodesWithText("In your plan").fetchSemanticsNodes().size)
        // Taking it off again.
        compose.onAllNodesWithText("In your plan")[0].performScrollTo().performClick()
        compose.waitForIdle()
        assertEquals(1, shown.plan!!.workChanges.size)
    }

    @Test
    fun withoutAMapOnlyTheProgramIsRankedAndTheMapIsOffered() {
        var takeMap = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { WhatHelpsScreen(NurseMapRecord(), onBack = {}, onTakeMap = { takeMap++ }) }
        }
        compose.onNodeWithText("Take the 2-minute map to see which work changes would help you most").assertIsDisplayed()
        compose.onNodeWithText("A relaxation or mindfulness routine").performScrollTo().assertIsDisplayed()
        listOf("Take your breaks on most shifts", "Shifts of 8 hours or less", "Cap your week at 40 hours", "Add to my plan", "In your plan", "In your plan: 3 days a week")
            .forEach { compose.onNodeWithText(it, substring = true).assertDoesNotExist() }
        compose.onNodeWithText("fewer patients", substring = true).assertDoesNotExist()
        compose.onNodeWithText("Take the map").performScrollTo().performClick()
        assertEquals(1, takeMap)
        compose.onNodeWithText("Also showed promise").performScrollTo().assertIsDisplayed()
    }

    /** A tiny stand-in for the app's navigation: [entry] until the "What helps" callback, then the screen. */
    private fun opensWhatHelps(entry: @androidx.compose.runtime.Composable (open: () -> Unit) -> Unit, tap: () -> Unit) {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                var open by remember { mutableStateOf(false) }
                // A fresh screen, as a new navigation destination would be.
                androidx.compose.runtime.key(open) { if (open) WhatHelpsScreen(record, onBack = {}) else entry { open = true } }
            }
        }
        compose.onNodeWithText("Points lower on your burnout score (0 to 100)").assertDoesNotExist()
        tap()
        compose.waitForIdle()
        compose.onNodeWithText("Points lower on your burnout score (0 to 100)").assertIsDisplayed()
    }

    @Test
    fun todayCardShowsTheTopTwoBelowTheMapCardAndOpensTheScreen() {
        val items = WhatHelps.rank(profile).take(2)
        opensWhatHelps({ open ->
            TodayScreen(
                today = NurseStoreSampleData.today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                burnoutMap = record, onOpenWhatHelps = open,
            )
        }) {
            val map = top("Where am I on the burnout map?")
            val card = top("What helps you most")
            val finding = top("See all findings")
            assertTrue("map $map card $card finding $finding", card > map && card < finding)
            items.forEach { item ->
                compose.onNode(hasTexts(name(item), "about ${NurseMap.rounded(item.points)} points lower")).performScrollTo().assertIsDisplayed()
            }
            // Only the top two.
            compose.onNodeWithText(name(WhatHelps.rank(profile)[2])).assertDoesNotExist()
            compose.onNodeWithText("See what helps").performScrollTo().performClick()
        }
    }

    @Test
    fun theMapButtonSitsUnderTheLevelCardAndOpensTheScreen() {
        opensWhatHelps({ open -> BurnoutMapScreen(record, {}, {}, {}, {}, onWhatHelps = open) }) {
            val level = top(record.latest!!.level.wording)
            val button = top("What helps you most")
            val tiles = top("How you feel")
            assertTrue("level $level button $button tiles $tiles", button > level && button < tiles)
            compose.onNodeWithText("What helps you most").performScrollTo().performClick()
        }
    }

    @Test
    fun theLibraryRowIsFirstInTheNurseSectionAndOpensTheScreen() {
        opensWhatHelps({ open -> LibraryScreen(onOpenArticle = {}, onOpenSource = {}, onOpenResearch = {}, onOpenWhatHelps = open) }) {
            val helps = top("What helps: ranked for you")
            val research = top("What the research shows")
            assertTrue("helps $helps research $research", helps < research)
            compose.onNodeWithText("What helps: ranked for you").performScrollTo().performClick()
        }
    }

    @Test
    fun todayCardBeforeTheMapShowsTheProgramOnly() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = NurseStoreSampleData.today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    burnoutMap = NurseMapRecord(),
                )
            }
        }
        compose.onNodeWithText("A relaxation or mindfulness routine").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Take the 2-minute map", substring = true).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Take your breaks on most shifts").assertDoesNotExist()
    }

    // -----------------------------------------------------------------------------------------
    // Plain-language charts
    // -----------------------------------------------------------------------------------------

    private fun showCharts() = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) { Column(Modifier.verticalScroll(rememberScrollState())) { ResearchCharts() } }
    }

    private fun visibleTexts(): List<String> =
        compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text), useUnmergedTree = true)
            .fetchSemanticsNodes().flatMap { n -> n.config[SemanticsProperties.Text].map { it.text } }

    @Test
    fun everyChartSaysWhatItMeansAndKeepsTheTechnicalWordsClosed() {
        showCharts()
        assertEquals(6, compose.onAllNodesWithText("What this means for you:", substring = true).fetchSemanticsNodes().size)
        assertEquals(6, compose.onAllNodesWithText("See the numbers").fetchSemanticsNodes().size)
        compose.onNodeWithText("What raises burnout, out of 100 nurses").performScrollTo().assertIsDisplayed()
        val banned = listOf("odds ratio", "Odds ratio", "k =", "I²", "CI ", "CI)", " log", "Pooled", "Odds against")
        val closed = visibleTexts()
        banned.forEach { word -> assertFalse("\"$word\" in the main view: ${closed.filter { word in it }}", closed.any { word in it }) }
        // The forest plot is still there, under "See the numbers".
        compose.onNodeWithText("The meta-analysis in full").assertDoesNotExist()
        val opens = compose.onAllNodesWithText("See the numbers").fetchSemanticsNodes().size
        repeat(opens) { i -> compose.onAllNodesWithText("See the numbers")[i].performScrollTo().performClick() }
        compose.onNodeWithText("The meta-analysis in full").performScrollTo().assertIsDisplayed()
        // Drawn parts of a chart are read as its summary, so they are in the unmerged tree only.
        assertTrue(compose.onAllNodesWithText("Pooled", useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty())
        compose.onNodeWithText("Odds against 4 patients", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("pooled odds ratio", substring = true).assertExists()
    }

    @Test
    fun theDumbbellRowsUsePerHundred() {
        showCharts()
        val base = NurseMap.rounded(WhatHelps.perHundred(1.0))
        assertEquals(51, base)
        val rarely = NurseMap.rounded(WhatHelps.perHundred(1.61))
        assertEquals(63, rarely)
        compose.onNodeWithText("Rarely able to take breaks", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("+${rarely - base} nurses", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("Rarely getting breaks: about $rarely out of 100 nurses instead of $base.", substring = true).assertExists()
        compose.onNodeWithContentDescription("Out of 100 nurses with high burnout, a typical nurse is $base.", substring = true).assertExists()
        // The staffing curve in nurses out of 100.
        compose.onNodeWithContentDescription("Line chart of nurses out of 100 with high burnout", substring = true).assertExists()
    }

    @Test
    fun seeTheNumbersOpensOnTheMap() {
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { BurnoutMapScreen(record, {}, {}, {}, {}) } }
        compose.onNodeWithText("Up and to the right is harder. Your plan below shows how to move down.").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("How burned out you feel", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("How hard your work pattern is, compared with US nurses", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("The large dot is you today", substring = true).assertDoesNotExist()
        compose.onAllNodesWithText("See the numbers")[0].performScrollTo().performClick()
        compose.onNodeWithText("The large dot is you today", substring = true).performScrollTo().assertIsDisplayed()
        // Where you could be has its own.
        compose.onNodeWithText("Week 12 with your plan", substring = true).assertDoesNotExist()
        compose.onAllNodesWithText("See the numbers")[1].performScrollTo().performClick()
        compose.onNodeWithText("Week 12 with your plan", substring = true).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("With your plan, your score could go from", substring = true).assertExists()
    }
}
