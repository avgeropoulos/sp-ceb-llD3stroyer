package com.burnoutguard.app

import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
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
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CheckInFlowTest {
    @get:Rule
    val compose = createComposeRule()

    private var saved: CheckInAnswers? = null

    private fun show(existing: CheckIn? = null) {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                CheckInFlowScreen(existing = existing, canCancel = true, onCancel = {}, onSave = { saved = it })
            }
        }
    }

    private fun tap(text: String) {
        val node = compose.onNodeWithText(text)
        // Answers sit in a scrolling column; the buttons below it don't scroll.
        try {
            node.performScrollTo()
        } catch (_: AssertionError) {
        }
        node.performClick()
    }

    private fun answerFirstFourScreens() {
        compose.onNodeWithText("Next").assertIsNotEnabled()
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
    fun savesTheOptionalLunchAnswer() {
        show()
        answerFirstFourScreens()
        compose.onNodeWithText("Yesterday's recovery").assertExists()
        compose.onNodeWithText("Save check-in").assertIsNotEnabled()
        tap("Not really")
        tap("No")
        compose.onNodeWithText("Save check-in").assertIsEnabled().performClick()

        val answers = saved!!
        assertEquals(4, answers.sleep)
        assertEquals(4, answers.energy)
        assertEquals(5, answers.mood)
        assertEquals(setOf(BodySignal.HEADACHE), answers.bodySignals)
        assertEquals(false, answers.hadDowntime)
        assertEquals(false, answers.tookLunchBreak)
    }

    @Test
    fun didntWorkYesterdayIsStoredAsNotAnswered() {
        show()
        answerFirstFourScreens()
        compose.onAllNodesWithText("Yes")[0].performClick() // downtime
        tap("Didn't work yesterday")
        tap("Save check-in")
        assertEquals(true, saved!!.hadDowntime)
        assertNull(saved!!.tookLunchBreak)
    }

    @Test
    fun editingPrefillsBothRecoveryAnswers() {
        show(
            CheckIn(
                day = DayKey(2026, 11, 28), sleep = 2, energy = 3, mood = 4,
                hadDowntime = true, tookLunchBreak = true,
            )
        )
        repeat(4) { tap("Next") }
        val yes = compose.onAllNodesWithText("Yes")
        yes[0].assertIsSelected()
        yes[1].assertIsSelected()
        tap("Save check-in")
        assertEquals(2, saved!!.sleep)
        assertEquals(true, saved!!.tookLunchBreak)
    }
}
