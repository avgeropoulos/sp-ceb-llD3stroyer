package com.burnoutguard.app.nurse

import android.content.Context
import android.os.Looper
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsNotSelected
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isHeading
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.ui.screens.BurnoutMapQuestionsScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.OnboardingScreen
import com.burnoutguard.app.ui.screens.WelcomeScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.BreakAccess
import com.burnoutguard.core.CareSetting
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.FounderProfile
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseMapText
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NurseSex
import com.burnoutguard.core.ShiftLength
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** The Quick check and the Full check (docs/NURSE-MAP.md §12), and the sprouting welcome (docs/SHIFTBLOOM-POLISH.md §1). */
@RunWith(AndroidJUnit4::class)
class QuickCheckTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 12, 9)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()

    private fun questions(
        initial: NurseProfile? = null,
        defaultCheck: MapCheck = MapCheck.FULL,
        startWith: MapCheck? = null,
        onlyQuickAnswered: Boolean = false,
        onCancel: () -> Unit = {},
        onDone: (NurseProfile, List<Int?>, Int?, MapCheck) -> Unit = { _, _, _, _ -> },
    ) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            BurnoutMapQuestionsScreen(initial, onCancel, defaultCheck, startWith, onlyQuickAnswered, onDone)
        }
    }

    /** Sex, age, years, hours and setting: the Quick check's work page. */
    private fun fillQuickWorkPage() {
        tap("Female")
        val fields = compose.onAllNodes(hasSetTextAction())
        fields[0].performTextInput("41")
        fields[1].performTextInput("12")
        fields[2].performTextInput("40")
        tap("Hospital")
    }

    // -----------------------------------------------------------------------------------------
    // The choice
    // -----------------------------------------------------------------------------------------

    @Test
    fun theQuestionsStartWithTheChoice() {
        var cancelled = 0
        questions(defaultCheck = MapCheck.FULL, onCancel = { cancelled++ })
        compose.onNode(hasText("Burnout map") and isHeading()).assertIsDisplayed()
        compose.onNodeWithText("Quick check").assertIsDisplayed()
        compose.onNodeWithText("9 questions, about a minute. Nearly as accurate.").assertIsDisplayed()
        compose.onNodeWithText("Full check").assertIsDisplayed()
        compose.onNodeWithText(
            "17 questions, about 3 minutes. The most accurate, and it unlocks shift, break and staffing advice.",
        ).assertIsDisplayed()
        // A first map selects the Full check; each option is one radio button with its line.
        compose.onNode(hasText("Full check") and hasClickAction(), useUnmergedTree = false).assertIsSelected()
        compose.onNode(hasText("Quick check") and hasClickAction()).assertIsNotSelected()
        tap("Quick check")
        compose.onNode(hasText("Quick check") and hasClickAction()).assertIsSelected()
        compose.onNode(hasText("Full check") and hasClickAction()).assertIsNotSelected()
        // Into the Quick check, and back to the choice.
        compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("About your work").assertIsDisplayed()
        compose.onNodeWithText("Do you spend most of your time on direct patient care?").assertDoesNotExist()
        compose.onNodeWithText("Back").performClick()
        compose.onNode(hasText("Burnout map") and isHeading()).assertIsDisplayed()
        compose.onNode(hasText("Quick check") and hasClickAction()).assertIsSelected()
        compose.onNodeWithText("Cancel").performClick()
        assertEquals(1, cancelled)
    }

    @Test
    fun aRetakeSelectsTheCheckUsedLastTime() {
        questions(defaultCheck = MapCheck.QUICK)
        compose.onNode(hasText("Quick check") and hasClickAction()).assertIsSelected()
        compose.onNode(hasText("Full check") and hasClickAction()).assertIsNotSelected()
    }

    // -----------------------------------------------------------------------------------------
    // The Quick check
    // -----------------------------------------------------------------------------------------

    @Test
    fun theQuickCheckAsksNineQuestionsAndIsSavedAsQuick() {
        var done: Pair<Pair<NurseProfile, List<Int?>>, Pair<Int?, MapCheck>>? = null
        questions(defaultCheck = MapCheck.QUICK, onDone = { p, a, c, check -> done = (p to a) to (c to check) })
        compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("Next").assertIsNotEnabled()
        fillQuickWorkPage()
        // Five work questions only.
        compose.onNodeWithText("Your usual shift").assertDoesNotExist()
        compose.onNodeWithText("Are you able to take breaks on shift?").assertDoesNotExist()
        compose.onNodeWithText("Patients per nurse on a usual shift").assertDoesNotExist()
        compose.onNodeWithText("Next").assertIsEnabled().performClick()
        // Items 1, 2, 5 and 7, with the same wording and answers as the Full check.
        val asked = listOf(0, 1, 4, 6)
        asked.forEachIndexed { k, item ->
            compose.onNodeWithText(NurseMapText.cbiQuestions[item]).assertIsDisplayed()
            compose.onNodeWithText("How you've been feeling · Question ${k + 1} of 4").assertIsDisplayed()
            val button = if (k == 3) "Show my map" else "Next"
            compose.onNodeWithText(button).assertIsNotEnabled()
            tap(NurseMapText.cbiAnswers(item)[listOf(2, 3, 2, 3)[k]])
            compose.onNodeWithText(button).performClick()
        }
        // No comparison question in the Quick check.
        compose.onNodeWithText(NurseMapText.comparisonQuestion).assertDoesNotExist()
        val (input, rest) = done!!
        val (profile, answers) = input
        assertEquals(NurseMap.quickProfile(NurseSex.FEMALE, 41, 40, CareSetting.HOSPITAL, 12), profile)
        assertEquals(listOf(2, 3, null, null, 2, null, 3), answers)
        assertEquals(null to MapCheck.QUICK, rest)
        assertEquals(62.5, NurseMap.evaluate(profile, answers).cbiScore, 0.0)
    }

    @Test
    fun aQuickCheckKeepsTheFullChecksOtherAnswers() {
        val full = NurseProfile(NurseSex.MALE, 50, 20, 36, CareSetting.HOSPITAL, false, ShiftLength.TWELVE_PLUS, BreakAccess.SOMETIMES, 5)
        var saved: NurseProfile? = null
        questions(initial = full, defaultCheck = MapCheck.QUICK, onDone = { p, _, _, _ -> saved = p })
        compose.onNodeWithText("Next").performClick()
        // The five work answers are prefilled.
        compose.onNodeWithText("Next").assertIsEnabled().performClick()
        listOf(0, 1, 4, 6).forEachIndexed { k, item ->
            tap(NurseMapText.cbiAnswers(item)[1])
            compose.onNodeWithText(if (k == 3) "Show my map" else "Next").performClick()
        }
        assertEquals(full, saved)
    }

    /** The view model saves a Quick check's result marked quick, and the export says so. */
    @Test
    fun theQuickResultIsSavedAndExportedAsQuick() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container, clock = { today })
        val profile = NurseMap.quickProfile(NurseSex.FEMALE, 41, 40, CareSetting.HOSPITAL, 12)
        val evaluation = viewModel.saveNurseMap(profile, NurseMap.quickAnswers(listOf(2, 3, 2, 3)), null, MapCheck.QUICK)
        assertEquals(62.5, evaluation.cbiScore, 0.0)
        val repo = app.container.nurseMapRepository
        val saved = await { repo.current().takeIf { it.latest?.date == today && it.latest?.check == MapCheck.QUICK } }
        assertEquals(profile, saved.profile)
        assertTrue(saved.onlyQuickAnswered)
        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(nurseMap = repo.current()) })
        val result = export.getJSONObject("nurseMap").getJSONArray("results").let { it.getJSONObject(it.length() - 1) }
        assertEquals("quick", result.getString("check"))
        viewModel.deleteAllData().settle()
        await { repo.current().takeIf { it.isEmpty } }
    }

    // -----------------------------------------------------------------------------------------
    // Where you are, and the Full check after a Quick check
    // -----------------------------------------------------------------------------------------

    private fun quickRecord(check: MapCheck): NurseMapRecord {
        val profile = NurseMap.quickProfile(NurseSex.FEMALE, 41, 40, CareSetting.HOSPITAL, 12)
        val e = NurseMap.evaluate(profile, NurseMap.quickAnswers(listOf(2, 3, 2, 3)))
        return NurseMapRecord().adding(profile, NurseMapResult(today, e.cbiScore, e.likelihood, e.percentile, e.level, null, check))
    }

    private fun myPlan(record: NurseMapRecord, onTakeFullCheck: () -> Unit = {}) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            MyPlanScreen(record, today, onOpenSettings = {}, onStart = {}, onOpenStep = {}, onTakeFullCheck = onTakeFullCheck)
        }
    }

    @Test
    fun whereYouAreNotesAQuickCheckAndLinksToTheFullCheck() {
        var full = 0
        myPlan(quickRecord(MapCheck.QUICK)) { full++ }
        compose.onNodeWithText("From a Quick check").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Take the Full check for the most accurate map").performScrollTo().performClick()
        assertEquals(1, full)
        // The link is a button of at least 48 dp.
        val height = compose.onNode(hasText("Take the Full check for the most accurate map") and hasClickAction())
            .fetchSemanticsNode().size.height
        val density = compose.onRoot().fetchSemanticsNode().layoutInfo.density.density
        assertTrue(height / density >= 48f - 0.5f)
    }

    @Test
    fun whereYouAreSaysNothingAfterAFullCheck() {
        myPlan(quickRecord(MapCheck.FULL))
        compose.onNodeWithText("From a Quick check").assertDoesNotExist()
        compose.onNodeWithText("Take the Full check for the most accurate map").assertDoesNotExist()
    }

    @Test
    fun theFullCheckPrefillsWhatAQuickCheckAnswered() {
        val record = quickRecord(MapCheck.QUICK)
        var cancelled = 0
        questions(
            initial = record.profile, startWith = MapCheck.FULL, onlyQuickAnswered = record.onlyQuickAnswered,
            onCancel = { cancelled++ },
        )
        // Straight into the Full check: the five answered work questions are filled in...
        compose.onNodeWithText("About your work").assertIsDisplayed()
        compose.onNodeWithText("41").assertExists()
        compose.onNodeWithText("12").assertExists()
        compose.onNodeWithText("40").assertExists()
        compose.onNode(hasText("Female") and hasClickAction()).assertIsSelected()
        compose.onNode(hasText("Hospital") and hasClickAction()).assertIsSelected()
        // ...and what the Quick check only assumed is left to answer.
        compose.onNode(hasText("Yes") and hasClickAction()).performScrollTo().assertIsNotSelected()
        compose.onNodeWithText("Next").assertIsNotEnabled()
        compose.onNode(hasText("Patients per nurse on a usual shift") and hasSetTextAction()).performScrollTo().performTextInput("5")
        tap("Yes")
        tap("12 hours or more")
        tap("Sometimes")
        compose.onNodeWithText("Next").assertIsEnabled()
        // Opened by the link, so Cancel leaves without the choice.
        compose.onNodeWithText("Cancel").performClick()
        assertEquals(1, cancelled)
    }

    @Test
    fun aRecordWithAFullCheckPrefillsEverything() {
        val full = NurseProfile(NurseSex.FEMALE, 41, 12, 40, CareSetting.OUTPATIENT, true, null, BreakAccess.SOMETIMES)
        questions(initial = full, startWith = MapCheck.FULL)
        compose.onNodeWithText("Next").assertIsEnabled()
    }

    // -----------------------------------------------------------------------------------------
    // The welcome
    // -----------------------------------------------------------------------------------------

    @Test
    fun theWelcomeIsTheWholeOnboarding() {
        var finishes = 0
        val restoration = StateRestorationTester(compose)
        restoration.setContent { BurnoutGuardTheme(darkTheme = false) { OnboardingScreen { _, _, _, _ -> finishes++ } } }
        compose.onNode(hasText("Welcome to Shiftbloom") and isHeading()).assertIsDisplayed()
        compose.onNodeWithText("Burnout care for nurses, built around every shift.").assertIsDisplayed()
        // SB-03: the privacy promise, under the welcome line.
        compose.onNodeWithText("Your answers never leave this phone. No account. Your employer can't see them.").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Your plant grows every time you look after yourself.").performScrollTo().assertIsDisplayed()
        // Coming back to the screen (rotation, process death) keeps it.
        restoration.emulateSavedInstanceStateRestore()
        compose.onNodeWithText("Let's start").assertIsDisplayed()
        // "Let's start" finishes onboarding (docs/SHIFTBLOOM-FIRST-WEEK.md A.3): no story or privacy pages.
        compose.onNodeWithText("Let's start").performClick()
        assertEquals(1, finishes)
        compose.onNodeWithText(FounderProfile.story.first().title).assertDoesNotExist()
        compose.onNodeWithContentDescription("Page 1 of 4").assertDoesNotExist()
    }

    @Test
    fun theWelcomeTitleIsReadFirstAndThePlantIsHidden() {
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { WelcomeScreen(onStart = {}, reduceMotion = true) } }
        val nodes = compose.onRoot().fetchSemanticsNode().let { root ->
            fun walk(n: androidx.compose.ui.semantics.SemanticsNode): List<androidx.compose.ui.semantics.SemanticsNode> =
                listOf(n) + n.children.flatMap { walk(it) }
            walk(root)
        }
        val texts = nodes.mapNotNull { n ->
            n.config.getOrNull(androidx.compose.ui.semantics.SemanticsProperties.Text)?.joinToString { it.text }
        }
        assertEquals("Welcome to Shiftbloom", texts.first())
        // Nothing but the words and the button is read (the plant has no description).
        assertFalse(nodes.any { it.config.getOrNull(androidx.compose.ui.semantics.SemanticsProperties.ContentDescription) != null })
        // With animations off, it is all there at once and the button works.
        compose.onNodeWithText("Let's start").assertIsDisplayed().assertIsEnabled()
    }

    private fun androidx.compose.ui.test.junit4.ComposeContentTestRule.onRoot() = onNode(androidx.compose.ui.test.isRoot())

    /** Runs the main thread's queued work until [read] gives a value. */
    private fun <T : Any> await(read: suspend () -> T?): T {
        repeat(1200) {
            shadowOf(Looper.getMainLooper()).idle()
            runBlocking { read() }?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }
}
