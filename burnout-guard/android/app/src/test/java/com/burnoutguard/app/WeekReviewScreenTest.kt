package com.burnoutguard.app

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.TrendsScreen
import com.burnoutguard.app.ui.screens.WeekReviewScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.WeekReview
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class WeekReviewScreenTest {
    @get:Rule
    val compose = createComposeRule()

    /** A Sunday. The week is Monday Nov 23 to Sunday Nov 29. */
    private val today = DayKey(2026, 11, 29)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun day(ago: Int, sleep: Int, energy: Int, mood: Int, downtime: Boolean, lunch: Boolean? = null) = CheckIn(
        day = today.adding(-ago), sleep = sleep, energy = energy, mood = mood,
        bodySignals = emptySet(), hadDowntime = downtime, tookLunchBreak = lunch,
    )

    /** An easy week before, then a heavy week with little downtime. */
    private val heavierWeek: List<CheckIn> =
        (7..13).map { day(it, sleep = 4, energy = 4, mood = 4, downtime = true) } +
            listOf(
                day(6, 3, 3, 3, downtime = true, lunch = true),
                day(5, 2, 2, 2, downtime = false, lunch = false),
                day(4, 2, 2, 3, downtime = false, lunch = false),
                day(3, 1, 2, 2, downtime = false),
                day(2, 3, 3, 3, downtime = true, lunch = true),
            )

    private fun show(review: WeekReview) {
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { WeekReviewScreen(review, onBack = {}) } }
    }

    private fun assertShown(text: String) {
        compose.onNodeWithText(text).performScrollTo().assertIsDisplayed()
    }

    @Test
    fun showsHeadlineFocusAndRowsForAKnownWeek() {
        val review = WeekReview.make(heavierWeek, listOf(today.adding(-1), today.adding(-20)), today)
        assertEquals(WeekReview.Headline.HEAVIER, review.headline)
        assertEquals(WeekReview.Focus.DOWNTIME, review.focus)
        show(review)

        assertShown("Your week in review")
        assertShown("Nov 23 to Nov 29")
        assertShown("A heavier week than the one before.")
        assertShown("Check-ins: 5 of 7")
        // (35 + 68 + 61 + 74 + 35) / 5 = 54.6 and 17.5, shown as whole numbers rounded half away from zero.
        assertShown("Average strain: 55 (the week before: 18)")
        assertShown("Sleep 2.2 · Energy 2.4 · Mood 2.6 (out of 5)")
        assertShown("Days with real downtime: 2 of 5")
        assertShown("Lunch breaks: 2 of 4 days answered")
        assertShown("Breathing sessions: 1")
        assertShown("Lightest day: Monday")
        assertShown("Toughest day: Thursday")
        assertShown("One thing for next week")
        assertShown("Plan one evening with work properly switched off.")
        assertShown(
            "Burnout Guard offers general wellness education. It is not a medical device and does not diagnose, " +
                "treat, cure, or prevent any medical condition. For medical advice, diagnosis, or treatment, " +
                "talk with a healthcare professional.",
        )
    }

    @Test
    fun anEmptyWeekHidesMissingRows() {
        val review = WeekReview.make(emptyList(), emptyList(), today)
        show(review)
        assertShown("No check-ins this week yet.")
        assertShown("Check-ins: 0 of 7")
        assertShown("Breathing sessions: 0")
        assertShown("Check in on a few mornings so next week has something to show.")
        listOf("Average strain", "Sleep ", "Days with real downtime", "Lunch breaks", "Lightest day", "Toughest day")
            .forEach { compose.onNodeWithText(it, substring = true).assertDoesNotExist() }
    }

    @Test
    fun trendsCardShowsHeadlineAndOpensTheScreen() {
        val review = WeekReview.make(heavierWeek, emptyList(), today)
        var opened = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TrendsScreen(heavierWeek, today, TrendAnalyzer.report(heavierWeek, today), review, onOpenWeekReview = { opened++ })
            }
        }
        compose.onNodeWithText("Nov 23 to Nov 29").assertIsDisplayed()
        compose.onNodeWithText("A heavier week than the one before.").assertIsDisplayed()
        compose.onNodeWithText("Your week in review").performClick()
        assertEquals(1, opened)
    }
}
