package com.burnoutguard.app.nurse

import android.content.Context
import android.os.Looper
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isHeading
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTextReplacement
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.ui.screens.BurnoutMapQuestionsScreen
import com.burnoutguard.app.ui.screens.BurnoutMapScreen
import com.burnoutguard.app.ui.screens.GuidedSessionScreen
import com.burnoutguard.app.ui.screens.LibraryScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.TrendsScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.BreakAccess
import com.burnoutguard.core.CareSetting
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GuidedSessions
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseMapText
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NurseSex
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.WorkChange
import java.util.Locale
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** The burnout map in Nurse Burnout Guard (docs/NURSE-MAP.md): questions, map, plan, player and storage. */
@RunWith(AndroidJUnit4::class)
class BurnoutMapTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 11, 29)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    /** Questions, then the map, with nothing saved: as the app wires it, minus the storage. */
    private fun showFlow(initial: NurseProfile? = null, onDone: (NurseProfile, List<Int>, Int?) -> Unit = { _, _, _ -> }) {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                var record by remember { mutableStateOf<NurseMapRecord?>(null) }
                val shown = record
                if (shown == null) {
                    BurnoutMapQuestionsScreen(initial, onCancel = {}) { profile, answers, comparison ->
                        onDone(profile, answers, comparison)
                        val e = NurseMap.evaluate(profile, answers)
                        record = NurseMapRecord().adding(profile, NurseMapResult(today, e.cbiScore, e.likelihood, e.percentile, e.level, comparison))
                    }
                } else {
                    BurnoutMapScreen(shown, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {})
                }
            }
        }
    }

    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()

    private fun fillWorkPage() {
        tap("Female")
        val fields = compose.onAllNodes(hasSetTextAction())
        fields[0].performTextInput("29")
        fields[1].performTextInput("4")
        fields[2].performTextInput("48")
        tap("Hospital")
        // Patients per nurse appears once the setting is a hospital.
        compose.onAllNodes(hasSetTextAction())[3].performScrollTo().performTextInput("6")
        tap("Yes")
        tap("12 hours or more")
        tap("Rarely or never")
    }

    private fun answerFeelings(frequency: Int, energy: Int, degree: Int, comparison: String?) {
        for (i in 0 until 7) {
            compose.onNodeWithText(NurseMapText.cbiQuestions[i]).assertIsDisplayed()
            val label = when {
                i == 3 -> NurseMapText.frequencyAnswers[energy]
                i < 3 -> NurseMapText.frequencyAnswers[frequency]
                else -> NurseMapText.degreeAnswers[degree]
            }
            compose.onNodeWithText("Next").assertIsNotEnabled()
            tap(label)
            compose.onNodeWithText("Next").performClick()
        }
        compose.onNodeWithText(NurseMapText.comparisonQuestion).assertIsDisplayed()
        if (comparison != null) tap(comparison)
        compose.onNodeWithText("Show my map").performClick()
    }

    @Test
    fun answeringEverythingShowsTheLevelAndThePlan() {
        var saved: Triple<NurseProfile, List<Int>, Int?>? = null
        showFlow { p, a, c -> saved = Triple(p, a, c) }
        compose.onNodeWithText("About your work").assertIsDisplayed()
        compose.onNodeWithText("Next").assertIsNotEnabled()
        fillWorkPage()
        compose.onNodeWithText("Next").assertIsEnabled().performClick()
        // Question 2 has the shift helper line.
        compose.onNodeWithText("Next").assertIsNotEnabled()
        answerFeelings(frequency = 2, energy = 2, degree = 2, comparison = "A few times a week")

        val (profile, answers, comparison) = saved!!
        assertEquals(NurseProfile(NurseSex.FEMALE, 29, 4, 48, CareSetting.HOSPITAL, true, ShiftLength.TWELVE_PLUS, BreakAccess.RARELY_NEVER, 6), profile)
        assertEquals(List(7) { 2 }, answers)
        assertEquals(3, comparison)

        compose.onNodeWithText("Your burnout map").assertIsDisplayed()
        compose.onNode(hasText("Level 3: Strained") and isHeading()).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText(MapLevel.STRAINED.wording).performScrollTo().assertIsDisplayed()
        // The plan, strongest first.
        NurseMap.plan(MapLevel.STRAINED).forEach { compose.onNodeWithText(it.title).performScrollTo().assertIsDisplayed() }
        compose.onNodeWithText(PlanStep.TALK_TO_SOMEONE.title).assertDoesNotExist()
        compose.onNodeWithText(NurseMapText.crisis).assertDoesNotExist()
        compose.onNodeWithText("Why you're here").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Breaks: Rarely or never").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Compared with nurses nationally").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("You answered: A few times a week.", substring = true).performScrollTo().assertIsDisplayed()
        // The plot's summary for screen readers.
        val e = NurseMap.evaluate(profile, answers)
        compose.onNodeWithContentDescription(NurseMapText.summary(e.cbiScore, e.likelihood, e.percentile, e.level)).assertExists()
    }

    @Test
    fun levelFourShowsThe988LineAndTalkingWithSomeoneFirst() {
        showFlow()
        fillWorkPage()
        compose.onNodeWithText("Next").performClick()
        answerFeelings(frequency = 3, energy = 1, degree = 3, comparison = null)
        compose.onNode(hasText("Level 4: Heavy") and isHeading()).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText(NurseMapText.crisis).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Call 988").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText(PlanStep.TALK_TO_SOMEONE.title).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Answer the national survey's question next time", substring = true).performScrollTo().assertIsDisplayed()
    }

    @Test
    fun theWorkPageIsPrefilledAndNotSureIsAllowed() {
        val last = NurseProfile(NurseSex.MALE, 58, 30, 32, CareSetting.OUTPATIENT, false, null, null, null)
        showFlow(initial = last)
        // Everything is answered already, including "Not sure" twice.
        compose.onNodeWithText("Next").assertIsEnabled()
        compose.onNodeWithText("58").assertExists()
        assertEquals(2, compose.onAllNodesWithText("Not sure").fetchSemanticsNodes().size)
        // An age out of range blocks Next and says why.
        compose.onAllNodes(hasSetTextAction())[0].performTextReplacement("10")
        compose.onNodeWithText("Enter a whole number from 18 to 80.").assertExists()
        compose.onNodeWithText("Next").assertIsNotEnabled()
    }

    @Test
    fun todayHasTheMapCardBelowUnwindAndPromptsARetakeAfter14Days() {
        val profile = NurseProfile(NurseSex.FEMALE, 40, 10, 40, CareSetting.HOSPITAL, true)
        val record = NurseMapRecord().adding(profile, NurseMapResult(today.adding(-14), 40.0, 0.5, 40.0, MapLevel.WATCH))
        var retakes = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    burnoutMap = record, onRetakeBurnoutMap = { retakes++ },
                )
            }
        }
        compose.onNodeWithText("Where am I on the burnout map?").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Last map: Nov 15. Level 2: Watch.").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("It has been a couple of weeks", substring = true).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Retake").performScrollTo().performClick()
        assertEquals(1, retakes)
    }

    @Test
    fun trendsAndLibraryLinkToTheMap() {
        var opened = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TrendsScreen(emptyList(), today, TrendAnalyzer.report(emptyList(), today), onOpenBurnoutMap = { opened++ })
            }
        }
        compose.onNodeWithText("Burnout map").performScrollTo().performClick()
        assertEquals(1, opened)
    }

    @Test
    fun libraryShowsWhatTheResearchShows() {
        var opened = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { LibraryScreen(onOpenArticle = {}, onOpenSource = {}, onOpenResearch = { opened++ }) }
        }
        compose.onNodeWithText("What the research shows").performScrollTo().performClick()
        assertEquals(1, opened)
    }

    @Test
    fun guidedSessionRunsToTheEndAndRecordsTheBreathingDay() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container, clock = { today })
        var now = 100.0
        var completions = 0
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                GuidedSessionScreen(
                    GuidedSessions.muscleRelaxation,
                    onComplete = {
                        completions++
                        viewModel.recordBreathingSession()
                    },
                    onClose = {},
                    clock = { now },
                    reduceMotion = true,
                )
            }
        }
        frames()
        compose.onNodeWithText("Skip any area that hurts.").assertExists()
        compose.onNodeWithText("Start").performClick()
        frames()
        compose.onNodeWithText("Get comfortable, sitting or lying down.").assertExists()
        now += 21.0
        frames()
        compose.onNodeWithText("Tense your hands and forearms... hold.").assertExists()
        // Paused time doesn't count.
        compose.onNodeWithText("Pause").performClick()
        frames()
        now += 100.0
        frames()
        compose.onNodeWithText("Paused").assertExists()
        compose.onNodeWithText("Resume").performClick()
        frames()
        now += 1.0
        frames()
        compose.onNodeWithText("Tense your hands and forearms... hold.").assertExists()
        now += 480.0
        frames()
        compose.onNodeWithText("Nicely done").assertExists()
        assertEquals(1, completions)
        val days = runBlocking { withTimeout(10_000) { app.container.checkInRepository.observeBreathingDays().first { it.isNotEmpty() } } }
        assertEquals(listOf(today), days)
    }

    /** The summary screen readers hear for "Where you could be". */
    private fun projectionSummary(profile: NurseProfile, score: Double, plan: NurseMapPlan): String {
        val p = NurseMapProjections.project(profile, score, plan)
        return "If nothing changes, about ${NurseMap.rounded(p.startScore)}. With a typical program, about " +
            "${NurseMap.rounded(p.program.endScore)} by week 12. With your plan, about ${NurseMap.rounded(p.plan.endScore)} by week 12."
    }

    @Test
    fun whereYouCouldBeIsBelowTheLevelCardAndFollowsThePlan() {
        val record = BurnoutMapSamples.record
        val profile = BurnoutMapSamples.profile
        val score = record.latest!!.cbiScore
        val changes = mutableListOf<NurseMapPlan>()
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                BurnoutMapScreen(record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {}, onPlanChange = { changes += it })
            }
        }
        compose.onNodeWithText("Where you could be").performScrollTo().assertIsDisplayed()
        // Below the level card, above the plan steps.
        val title = compose.onNodeWithText("Where you could be").fetchSemanticsNode().positionInRoot.y
        val level = compose.onNodeWithText(record.latest!!.level.wording).fetchSemanticsNode().positionInRoot.y
        val firstStep = compose.onNodeWithText(NurseMap.plan(record.latest!!.level).first().title).fetchSemanticsNode().positionInRoot.y
        assertTrue("title $title level $level step $firstStep", title > level && title < firstStep)
        compose.onNodeWithText("If nothing changes").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("With a typical program").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText(
            "Estimates from studies of nurses, not a prediction for you.", substring = true,
        ).performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Burnout Guard itself has not been tested in a trial.", substring = true).assertExists()
        assertTrue(compose.onAllNodesWithText("now Level 3 → Level", substring = true).fetchSemanticsNodes().size == 3)
        // The defaults: 3 days a week and no work changes.
        compose.onNodeWithContentDescription(projectionSummary(profile, score, NurseMapPlan())).assertExists()
        compose.onNodeWithText("3 days").performScrollTo().assertIsDisplayed()

        // More practice lowers the plan's end score, live.
        val before = NurseMapProjections.project(profile, score, NurseMapPlan()).plan.endScore
        compose.onNodeWithContentDescription("More: Practice days a week").performScrollTo().performClick()
        compose.onNodeWithText("4 days").assertIsDisplayed()
        assertEquals(NurseMapPlan(4), changes.last())
        assertTrue(NurseMapProjections.project(profile, score, NurseMapPlan(4)).plan.endScore < before)
        compose.onNodeWithContentDescription(projectionSummary(profile, score, NurseMapPlan(4))).assertExists()

        // One checkbox per available change (this nurse has all three), in the spec's order.
        val labels = listOf("Take my breaks on most shifts", "Shifts of 8 hours or less", "Cap my week at 40 hours")
        val tops = labels.map { compose.onNodeWithText(it).performScrollTo().assertIsOff(); compose.onNodeWithText(it).fetchSemanticsNode().boundsInRoot.top }
        assertEquals(tops.sorted(), tops)
        tap("Take my breaks on most shifts")
        compose.onNodeWithText("Take my breaks on most shifts").assertIsOn()
        val withBreaks = NurseMapPlan(4, listOf(WorkChange.BREAKS))
        assertEquals(withBreaks, changes.last())
        assertTrue(NurseMapProjections.project(profile, score, withBreaks).plan.endScore < NurseMapProjections.project(profile, score, NurseMapPlan(4)).plan.endScore)
        compose.onNodeWithContentDescription(projectionSummary(profile, score, withBreaks)).assertExists()
        // Down to 0 days; the minus button stops there.
        repeat(4) { compose.onNodeWithContentDescription("Fewer: Practice days a week").performClick() }
        compose.onNodeWithText("0 days").assertIsDisplayed()
        compose.onNodeWithContentDescription("Fewer: Practice days a week").assertIsNotEnabled()
        assertEquals(NurseMapPlan(0, listOf(WorkChange.BREAKS)), changes.last())
        // The small map of end points.
        compose.onNodeWithText("Where each line ends on the map").performScrollTo().assertIsDisplayed()
        compose.onNodeWithContentDescription("The map at week 12.", substring = true).assertExists()
    }

    @Test
    fun noWorkChangesMeansNoCheckboxes() {
        val profile = NurseProfile(NurseSex.FEMALE, 45, 15, 40, CareSetting.HOSPITAL, true, ShiftLength.UP_TO_8, BreakAccess.ALWAYS_USUALLY)
        val e = NurseMap.evaluate(profile, List(7) { 2 })
        val record = NurseMapRecord().adding(profile, NurseMapResult(today, e.cbiScore, e.likelihood, e.percentile, e.level))
            .copy(plan = NurseMapPlan(5, listOf(WorkChange.HOURS)))
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { BurnoutMapScreen(record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {}) }
        }
        compose.onNodeWithText("Where you could be").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("5 days").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Changes at work").assertDoesNotExist()
        compose.onNodeWithText("Cap my week at 40 hours").assertDoesNotExist()
        // The saved but unavailable change is ignored.
        compose.onNodeWithContentDescription(projectionSummary(profile, e.cbiScore, NurseMapPlan(5))).assertExists()
    }

    /**
     * The map, then the "Your plan" choices made on it, are saved, exported and deleted.
     * One test, because the DataStore is a single instance for the whole test run.
     */
    @Test
    fun theMapAndThePlanAreSavedExportedAndDeleted() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container, clock = { today })
        val profile = BurnoutMapSamples.profile
        val evaluation = viewModel.saveNurseMap(profile, List(7) { 2 }, comparison = 4)
        assertEquals(MapLevel.STRAINED, evaluation.level)
        val repo = app.container.nurseMapRepository
        val saved = await { repo.current().takeIf { !it.isEmpty } }
        assertEquals(profile, saved.profile)
        assertEquals(today, saved.latest?.date)
        assertEquals(4, saved.latest?.comparison)
        // Nothing chosen yet: no plan saved, the defaults shown.
        assertEquals(null, saved.plan)

        // Choices made on the map are saved with it.
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                val record by viewModel.nurseMap.collectAsState()
                BurnoutMapScreen(record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {}, onPlanChange = viewModel::saveNurseMapPlan)
            }
        }
        compose.onNodeWithContentDescription("More: Practice days a week").performScrollTo().performClick()
        compose.waitForIdle()
        tap("Shifts of 8 hours or less")
        compose.waitForIdle()
        tap("Take my breaks on most shifts")
        val plan = await { repo.current().plan?.takeIf { it.workChanges.size == 2 } }
        assertEquals(NurseMapPlan(4, listOf(WorkChange.BREAKS, WorkChange.SHIFT)), plan)
        compose.onNodeWithText("4 days").performScrollTo().assertIsDisplayed()
        // Answering again keeps the plan.
        viewModel.saveNurseMap(profile.copy(hoursPerWeek = 40), List(7) { 2 }, comparison = 4)
        await { repo.current().takeIf { it.profile?.hoursPerWeek == 40 } }
        assertEquals(plan, runBlocking { repo.current() }.plan)

        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(nurseMap = repo.current()) })
        val map = export.getJSONObject("nurseMap")
        val results = map.getJSONArray("results")
        assertEquals(1, results.length())
        assertEquals(50.0, results.getJSONObject(0).getDouble("cbiScore"), 0.0)
        val exported = map.getJSONObject("plan")
        assertEquals(4, exported.getInt("daysPerWeek"))
        assertEquals(listOf("breaks", "shift"), exported.getJSONArray("workChanges").let { a -> (0 until a.length()).map { a.getString(it) } })

        viewModel.deleteAllData()
        val cleared = await { repo.current().takeIf { it.isEmpty } }
        assertTrue(cleared.isEmpty)
        assertEquals(null, cleared.plan)
        val after = runBlocking { app.container.checkInRepository.exportJson(nurseMap = repo.current()) }
        assertFalse(after.contains("nurseMap"))
        assertFalse(after.contains("workChanges"))
    }

    /** Runs the main thread's queued work until [read] gives a value. */
    private fun <T : Any> await(read: suspend () -> T?): T {
        repeat(400) {
            shadowOf(Looper.getMainLooper()).idle()
            runBlocking { read() }?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }

    private fun frames(count: Int = 3) = repeat(count) {
        compose.mainClock.advanceTimeByFrame()
        compose.waitForIdle()
    }
}
