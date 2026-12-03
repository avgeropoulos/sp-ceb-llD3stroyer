package com.burnoutguard.app.nurse

import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsNotSelected
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.CheckInAnswers
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** Nurse Burnout Guard's six-step check-in (docs/PRODUCT-nurse.md "Check-in (nurse)"). */
@RunWith(AndroidJUnit4::class)
class NurseCheckInFlowTest {
    @get:Rule
    val compose = createComposeRule()

    private var saved: CheckInAnswers? = null

    private fun show(existing: CheckIn? = null) {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                // No nurse = true here: the nurse flavor's default must be the six-step flow.
                CheckInFlowScreen(existing = existing, canCancel = true, onCancel = {}, onSave = { saved = it })
            }
        }
    }

    private fun tap(text: String, index: Int = 0) {
        val node = compose.onAllNodesWithText(text)[index]
        try {
            node.performScrollTo()
        } catch (_: AssertionError) {
        }
        node.performClick()
    }

    private fun answerFirstFourScreens() {
        compose.onNodeWithContentDescription("Question 1 of 6").assertExists()
        tap("Well")
        tap("Next")
        tap("Good")
        tap("Next")
        tap("Great")
        tap("Next")
        tap("Headache")
        tap("Next")
    }

    @Test
    fun savesTheShiftAnswers() {
        show()
        answerFirstFourScreens()
        compose.onNodeWithContentDescription("Question 5 of 6").assertExists()
        compose.onNodeWithText("Yesterday's shift").assertExists()
        compose.onNodeWithText("Did you work a shift yesterday?").assertExists()
        // The shift is required; the details only appear once a shift was worked.
        compose.onNodeWithText("Next").assertIsNotEnabled()
        compose.onNodeWithText("How long was it?").assertDoesNotExist()
        tap("Night shift")
        compose.onNodeWithText("Next").assertIsEnabled()
        compose.onNodeWithText("Optional. They help the app notice runs of long shifts and missed breaks.").assertExists()
        tap("12 hours or more")
        // "Did you get a real meal break?" then "Did you stay late?": the first No, the second Yes.
        tap("No", 0)
        tap("Yes", 1)
        tap("Next")

        compose.onNodeWithContentDescription("Question 6 of 6").assertExists()
        compose.onNodeWithText("Yesterday's recovery").assertExists()
        compose.onNodeWithText("And a real lunch break, away from work?").assertDoesNotExist()
        compose.onNodeWithText("Didn't work yesterday").assertDoesNotExist()
        compose.onNodeWithText("Save check-in").assertIsNotEnabled()
        tap("Not really")
        compose.onNodeWithText("Save check-in").assertIsEnabled().performClick()

        val answers = saved!!
        assertEquals(4, answers.sleep)
        assertEquals(4, answers.energy)
        assertEquals(5, answers.mood)
        assertEquals(setOf(BodySignal.HEADACHE), answers.bodySignals)
        assertEquals(false, answers.hadDowntime)
        assertEquals(ShiftType.NIGHT, answers.shift)
        assertEquals(ShiftLength.TWELVE_PLUS, answers.shiftLength)
        assertEquals(false, answers.tookLunchBreak)
        assertEquals(true, answers.stayedLate)
    }

    @Test
    fun theOptionalShiftAnswersCanBeLeftOutOrCleared() {
        show()
        answerFirstFourScreens()
        tap("Day shift")
        tap("About 10 hours")
        tap("About 10 hours") // tapping again clears it
        tap("Yes", 0)
        tap("Next")
        tap("Yes")
        tap("Save check-in")
        val answers = saved!!
        assertEquals(ShiftType.DAY, answers.shift)
        assertNull(answers.shiftLength)
        assertEquals(true, answers.tookLunchBreak)
        assertNull(answers.stayedLate)
    }

    @Test
    fun dayOffClearsTheShiftDetails() {
        show()
        answerFirstFourScreens()
        tap("Evening shift")
        tap("8 hours or less")
        tap("Yes", 0)
        tap("Yes", 1)
        tap("Day off")
        compose.onNodeWithText("How long was it?").assertDoesNotExist()
        compose.onNodeWithText("Did you get a real meal break?").assertDoesNotExist()
        // Back to a working shift: the earlier details are gone, not restored.
        tap("Evening shift")
        compose.onNodeWithText("8 hours or less").assertIsNotSelected()
        tap("Day off")
        tap("Next")
        tap("Yes")
        tap("Save check-in")
        val answers = saved!!
        assertEquals(ShiftType.OFF, answers.shift)
        assertNull(answers.shiftLength)
        assertNull(answers.tookLunchBreak)
        assertNull(answers.stayedLate)
        assertEquals(true, answers.hadDowntime)
    }

    @Test
    fun editingPrefillsEveryAnswer() {
        show(
            CheckIn(
                day = DayKey(2026, 11, 28), sleep = 2, energy = 3, mood = 4,
                hadDowntime = false, tookLunchBreak = true,
                shift = ShiftType.NIGHT, shiftLength = ShiftLength.ABOUT_10, stayedLate = false,
            ),
        )
        repeat(4) { tap("Next") }
        compose.onNodeWithText("Night shift").assertIsSelected()
        compose.onNodeWithText("About 10 hours").assertIsSelected()
        compose.onAllNodesWithText("Yes")[0].assertIsSelected() // meal break
        compose.onAllNodesWithText("No")[1].assertIsSelected() // stayed late
        tap("Next")
        compose.onNodeWithText("Not really").assertIsSelected()
        tap("Save check-in")
        val answers = saved!!
        assertEquals(2, answers.sleep)
        assertEquals(ShiftType.NIGHT, answers.shift)
        assertEquals(ShiftLength.ABOUT_10, answers.shiftLength)
        assertEquals(true, answers.tookLunchBreak)
        assertEquals(false, answers.stayedLate)
        assertEquals(false, answers.hadDowntime)
    }
}
