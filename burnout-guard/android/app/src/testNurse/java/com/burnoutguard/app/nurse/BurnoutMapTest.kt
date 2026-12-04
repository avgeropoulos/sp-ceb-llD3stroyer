package com.burnoutguard.app.nurse

import android.content.Context
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.hasSetTextAction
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
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseMapText
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NurseSex
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.TrendAnalyzer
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
        compose.onNodeWithText("Level 3: Strained").performScrollTo().assertIsDisplayed()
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
        compose.onNodeWithText("Level 4: Heavy").performScrollTo().assertIsDisplayed()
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

    @Test
    fun theMapIsSavedExportedAndDeleted() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container, clock = { today })
        val profile = NurseProfile(NurseSex.FEMALE, 45, 15, 40, CareSetting.HOSPITAL, true)
        val evaluation = viewModel.saveNurseMap(profile, List(7) { 2 }, comparison = 4)
        assertEquals(MapLevel.STRAINED, evaluation.level)
        val repo = app.container.nurseMapRepository
        val saved = await { repo.current().takeIf { !it.isEmpty } }
        assertEquals(profile, saved.profile)
        assertEquals(today, saved.latest?.date)
        assertEquals(4, saved.latest?.comparison)

        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(nurseMap = repo.current()) })
        val results = export.getJSONObject("nurseMap").getJSONArray("results")
        assertEquals(1, results.length())
        assertEquals(50.0, results.getJSONObject(0).getDouble("cbiScore"), 0.0)

        viewModel.deleteAllData()
        val cleared = await { repo.current().takeIf { it.isEmpty } }
        assertTrue(cleared.isEmpty)
        assertFalse(runBlocking { app.container.checkInRepository.exportJson(nurseMap = repo.current()) }.contains("nurseMap"))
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
