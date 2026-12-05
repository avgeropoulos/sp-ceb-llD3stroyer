package com.burnoutguard.app.nurse

import android.content.Context
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTouchInput
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.ui.screens.BreathingGardenScreen
import com.burnoutguard.app.ui.screens.BubblePopScreen
import com.burnoutguard.app.ui.screens.CalmMatchScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.UnwindGame
import com.burnoutguard.app.ui.screens.UnwindPickerScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.MatchGame
import com.burnoutguard.core.Outlook
import java.util.Locale
import kotlin.random.Random
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** Nurse Burnout Guard's Unwind card and games, and its paywall prices (docs/PRODUCT-nurse.md). */
@RunWith(AndroidJUnit4::class)
class UnwindTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 11, 29)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    @Test
    fun todaysUnwindTileOpensTheGames() {
        var tapped = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = today, checkIn = null, nudge = null, streak = 3, outlook = Outlook.NeedMoreData(3, 14, 11),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {},
                    onScheduleLunch = { false }, onOpenUnwind = { tapped++ },
                )
            }
        }
        // The Unwind card moved off Today; its tile opens the games (docs/NURSE-NAV.md §2).
        compose.onNodeWithText("Unwind for a minute").assertDoesNotExist()
        compose.onNodeWithText("Unwind").performScrollTo().performClick()
        assertEquals(1, tapped)
    }

    @Test
    fun theUnwindScreenShowsTheCardAndOpensEachGame() {
        val opened = mutableListOf<UnwindGame>()
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { UnwindPickerScreen(onOpen = { opened += it }, onBack = {}) }
        }
        compose.onNodeWithText("Unwind for a minute").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Three light games for a short break. No scores to beat.").assertExists()
        compose.onNodeWithText("Pop drifting bubbles for a minute.").assertExists()
        compose.onNodeWithText("Find the six pairs.").assertExists()
        compose.onNodeWithText("Hold to breathe in, let go to breathe out. Each breath grows a flower.").assertExists()
        compose.onNodeWithText("Bubble pop").performScrollTo().performClick()
        compose.onNodeWithText("Calm match").performScrollTo().performClick()
        compose.onNodeWithText("Breathing garden").performScrollTo().performClick()
        assertEquals(listOf(UnwindGame.BUBBLES, UnwindGame.MATCH, UnwindGame.GARDEN), opened)
    }

    @Test
    fun calmMatchPlaysAKnownDeckToTheEnd() {
        val seed = 20261129L
        val deck = MatchGame(seed).symbols
        compose.mainClock.autoAdvance = false
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { CalmMatchScreen(onClose = {}, newSeed = { seed }) } }
        frames()
        compose.onNodeWithText("Moves: 0").assertExists()

        // One mismatch first: the two cards show, then turn back after 0.8 s.
        val a = 0
        val b = deck.indices.first { deck[it] != deck[a] }
        flip(a)
        flip(b)
        compose.onNodeWithText("Moves: 1").assertExists()
        compose.onNodeWithContentDescription("Card ${a + 1}, ${name(deck[a])}").assertExists()
        compose.onNodeWithContentDescription("Card ${b + 1}, ${name(deck[b])}").assertExists()
        compose.mainClock.advanceTimeBy(500)
        frames()
        // Still showing before 0.8 s.
        compose.onNodeWithContentDescription("Card ${a + 1}, ${name(deck[a])}").assertExists()
        compose.mainClock.advanceTimeBy(500)
        frames()
        compose.onNodeWithContentDescription("Card ${a + 1}, face down").assertExists()
        compose.onNodeWithContentDescription("Card ${b + 1}, face down").assertExists()

        // Then every pair, in order.
        for (pair in 0 until MatchGame.PAIR_COUNT) {
            val (first, second) = deck.indices.filter { deck[it] == pair }
            flip(first)
            flip(second)
            if (pair < MatchGame.PAIR_COUNT - 1) {
                assertEquals(2, compose.onAllNodesWithContentDescription("${name(pair)}, matched").fetchSemanticsNodes().size)
            }
        }
        compose.onNodeWithText("All six pairs in 7 moves.").assertIsDisplayed()
        compose.onNodeWithText("Again").assertExists()
        compose.onNodeWithText("Done").assertExists()

        compose.onNodeWithText("Again").performClick()
        frames()
        compose.onNodeWithText("Moves: 0").assertExists()
    }

    /** Lets the screen catch up: a few frames of the test clock. */
    private fun frames(count: Int = 3) = repeat(count) {
        compose.mainClock.advanceTimeByFrame()
        compose.waitForIdle()
    }

    private fun flip(index: Int) {
        compose.onNodeWithContentDescription("Card ${index + 1}, face down").performClick()
        frames()
    }

    private fun name(pair: Int) = listOf("leaf", "moon", "sun", "water drop", "star", "cloud")[pair]

    @Test
    fun breathingGardenGrowsSixFlowersAndRecordsTheBreathingDay() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val repository = app.container.checkInRepository
        val viewModel = AppViewModel(app.container, clock = { today })
        var now = 1_000.0
        var completions = 0
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                BreathingGardenScreen(
                    // As the app wires it: the breathing exercise's own call.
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
        val circle = compose.onNodeWithContentDescription("Hold to breathe in, let go to breathe out")
        compose.onNodeWithContentDescription("0 of 6 flowers").assertExists()

        // Too short: no flower, and a gentle hint.
        circle.performTouchInput { down(center) }
        frames()
        compose.onNodeWithText("Breathe in...").assertExists()
        now += 1.2
        circle.performTouchInput { up() }
        frames()
        compose.onNodeWithText("Try holding a little longer.").assertExists()
        compose.onNodeWithText("Breathe out...").assertExists()
        compose.onNodeWithContentDescription("0 of 6 flowers").assertExists()

        repeat(6) { breath ->
            now += 3.0
            circle.performTouchInput { down(center) }
            frames()
            now += 2.5
            circle.performTouchInput { up() }
            frames()
            compose.onNodeWithContentDescription("${breath + 1} of 6 flowers").assertExists()
        }
        compose.onNodeWithText("Six slow breaths. Nicely done.").assertIsDisplayed()
        compose.onNodeWithText("Done").assertExists()
        compose.onNodeWithText("Again").assertDoesNotExist()
        assertEquals(1, completions)

        val days = runBlocking { withTimeout(10_000) { repository.observeBreathingDays().first { it.isNotEmpty() } } }
        assertEquals(listOf(today), days)
    }

    @Test
    fun bubblePopCountsPopsAndEndsAfterSixtySeconds() {
        var now = 500.0
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                BubblePopScreen(onClose = {}, clock = { now }, reduceMotion = true, random = Random(7))
            }
        }
        frames()
        compose.onNodeWithText("Popped: 0").assertExists()
        compose.onNodeWithText("60 s left").assertExists()

        now += 0.5
        frames()
        compose.onNodeWithContentDescription("Bubble").performClick()
        frames()
        compose.onNodeWithText("Popped: 1").assertExists()

        now += 20.0
        frames()
        compose.onNodeWithText("40 s left").assertExists()

        now += 40.0
        frames()
        compose.onNodeWithText("Nice break. You popped 1 bubbles.").assertExists()
        compose.onNodeWithText("Done").assertExists()

        compose.onNodeWithText("Again").performClick()
        frames()
        compose.onNodeWithText("Popped: 0").assertExists()
        compose.onNodeWithText("60 s left").assertExists()
    }

    @Test
    fun driftingBubblesCanBePoppedWithAnimationsOn() {
        var now = 0.0
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                BubblePopScreen(onClose = {}, clock = { now }, reduceMotion = false, random = Random(3))
            }
        }
        frames()
        now = 0.4
        frames()
        // Halfway up the screen a few seconds later.
        now = 3.4
        frames()
        compose.onAllNodesWithContentDescription("Bubble")[0].performClick()
        frames()
        compose.onNodeWithText("Popped: 1").assertExists()
    }

    @Test
    fun paywallShowsTheNursePricesBeforeTheStoreLoads() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                PaywallScreen(
                    plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {},
                )
            }
        }
        compose.onNodeWithText("$59.99").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("$6.99").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Save 28%").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("$5.00 a month, billed yearly").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("About two months free").assertDoesNotExist()
        compose.onNodeWithText("Free for 7 days, then $59.99 per year.", substring = true).performScrollTo().assertIsDisplayed()
    }
}
