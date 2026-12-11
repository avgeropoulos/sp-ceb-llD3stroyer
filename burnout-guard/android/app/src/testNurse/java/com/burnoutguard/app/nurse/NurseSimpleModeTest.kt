package com.burnoutguard.app.nurse

import android.content.Context
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.CareMoment
import com.burnoutguard.app.ui.screens.CareMomentsHost
import com.burnoutguard.app.ui.screens.LevelUpSheet
import com.burnoutguard.app.ui.screens.QueuedCareMoment
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CareKind
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Outlook
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** docs/SHIFTBLOOM-TRUST.md SB-10: Simple mode hides the plant, points and streak; nothing else changes. */
@RunWith(AndroidJUnit4::class)
class NurseSimpleModeTest {
    @get:Rule
    val compose = createComposeRule()

    @Before
    fun english() {
        Locale.setDefault(Locale.US)
    }

    private fun today(simple: Boolean) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            TodayScreen(
                today = NurseStoreSampleData.today, checkIn = null, nudge = null, streak = 8, outlook = Outlook.NeedMoreData(0, 14, 14),
                errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                progress = NurseProgressSamples.leafy, shieldUsedOn = NurseStoreSampleData.today.adding(-1), simpleMode = simple,
            )
        }
    }

    @Test
    fun todayHasNoPlantPointsRingOrStreak() {
        today(simple = true)
        compose.onNodeWithText("Leafy").assertDoesNotExist()
        compose.onNodeWithText("20 of 200 to Budding").assertDoesNotExist()
        compose.onNodeWithText("8 day streak", substring = true).assertDoesNotExist()
        compose.onNodeWithText("A shield kept your streak going", substring = true).assertDoesNotExist()
        // The check-in card comes first.
        compose.onNodeWithText("Start today's check-in").performScrollTo()
    }

    @Test
    fun withSimpleModeOffTheStripIsBack() {
        today(simple = false)
        compose.onNodeWithText("Leafy").assertExists()
    }

    @Test
    fun noToastGoalMomentOrLevelUpInSimpleMode() {
        var done by androidx.compose.runtime.mutableIntStateOf(0)
        var simple by mutableStateOf(true)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                Box {
                    CareMomentsHost(
                        listOf(
                            QueuedCareMoment(1, CareMoment.Toast(10, 2)),
                            QueuedCareMoment(2, CareMoment.LevelUp(1, 2, "Sprout")),
                        ).drop(done),
                        onDone = { done++ },
                        reduceMotion = true,
                        simpleMode = simple,
                    )
                }
            }
        }
        compose.waitForIdle()
        compose.onNodeWithText("+10 care points").assertDoesNotExist()
        compose.onNodeWithText("You grew to Sprout!").assertDoesNotExist()
        assertEquals(2, done)
    }

    @Test
    fun theFirstLevelUpOffersSimpleMode() {
        val answers = mutableListOf<Boolean>()
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                LevelUpSheet(CareMoment.LevelUp(1, 2, "Sprout"), onDismiss = {}, reduceMotion = true, grow = 1f, onSimpleOffer = { answers += it })
            }
        }
        compose.onNodeWithText("Prefer it simpler? You can hide the plant and points.").performScrollTo()
        compose.onNodeWithText("Keep it").assertExists()
        compose.onNodeWithText("Hide them").performScrollTo().performClick()
        assertEquals(listOf(true), answers)
        compose.onNodeWithText("Prefer it simpler?", substring = true).assertDoesNotExist()
    }

    /**
     * The offer is used up when a sheet carrying it appears, so closing that sheet with "Keep
     * going" (or a tap outside, or Back) never brings it back on the next level-up. The sheet on
     * screen keeps its offer while the shown flag is saved.
     */
    @Test
    fun theOfferIsUsedUpWhenShownNotOnlyWhenAnswered() {
        var shownFlag by mutableStateOf(false)
        var done by mutableStateOf(0)
        var shownCalls = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                Box {
                    CareMomentsHost(
                        listOf(
                            QueuedCareMoment(1, CareMoment.LevelUp(1, 2, "Sprout")),
                            QueuedCareMoment(2, CareMoment.LevelUp(2, 3, "Seedling")),
                        ).drop(done),
                        onDone = { done++ },
                        reduceMotion = true,
                        onSimpleOffer = if (!shownFlag) ({ _ -> }) else null,
                        onSimpleOfferShown = {
                            shownCalls++
                            shownFlag = true
                        },
                    )
                }
            }
        }
        compose.waitForIdle()
        assertEquals(1, shownCalls)
        // Still on the first sheet, though the flag is now saved.
        compose.onNodeWithText("Prefer it simpler? You can hide the plant and points.").performScrollTo()
        compose.onNodeWithText("Keep going").performScrollTo().performClick()
        compose.waitForIdle()
        assertEquals(1, done)
        // The next level-up has no offer.
        compose.onNodeWithText("Prefer it simpler?", substring = true).assertDoesNotExist()
        assertEquals(1, shownCalls)
    }

    /** Care events are still recorded in Simple mode, so turning it off shows the true total. */
    @Test
    fun eventsCountWhileSimpleModeIsOn() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
        val day = DayKey(2026, 12, 11)
        val viewModel = AppViewModel(app.container, clock = { day })
        viewModel.progressStart?.settle()
        val before = runBlocking { app.container.nurseProgressRepository.current() }.events.size
        viewModel.setProgressAccess(true)
        viewModel.setSimpleMode(true)?.settle()
        viewModel.recordCare(CareKind.SESSION, day)?.settle()
        val record = runBlocking { app.container.nurseProgressRepository.current() }
        assertTrue(record.simpleMode)
        assertEquals(before + 1, record.events.size)
        // Nothing was queued to celebrate.
        assertTrue(viewModel.careMoments.value.isEmpty())
        viewModel.setSimpleMode(false)?.settle()
        assertEquals(before + 1, runBlocking { app.container.nurseProgressRepository.current() }.events.size)
        viewModel.deleteAllData().settle()
    }
}
