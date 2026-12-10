package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.DayChoice
import com.burnoutguard.app.ui.screens.NudgeCard
import com.burnoutguard.app.ui.screens.OnboardingScreen
import com.burnoutguard.app.ui.screens.OutlookScreen
import com.burnoutguard.app.ui.screens.WeekReviewScreen
import com.burnoutguard.app.ui.screens.WhatIfScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.WeekReview
import com.burnoutguard.core.WhatIf
import com.burnoutguard.core.WhatIfKind
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** The nurse wording on each screen (docs/PRODUCT-nurse.md), as the nurse flavor shows it. */
@RunWith(AndroidJUnit4::class)
class NurseScreensTest {
    @get:Rule
    val compose = createComposeRule()

    /** A Sunday. The week is Monday Nov 23 to Sunday Nov 29. */
    private val today = DayKey(2026, 11, 29)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun assertShown(text: String) {
        compose.onNodeWithText(text).performScrollTo().assertIsDisplayed()
    }

    private fun day(ago: Int, shift: ShiftType?, length: ShiftLength? = null, meal: Boolean? = null, late: Boolean? = null) = CheckIn(
        day = today.adding(-ago), sleep = 3, energy = 3, mood = 3, hadDowntime = ago % 2 == 0,
        tookLunchBreak = meal, shift = shift, shiftLength = length, stayedLate = late,
    )

    /** Four shifts (two nights, two of 12 hours or more, one stayed late), a day off and a day not answered. */
    private val week = listOf(
        day(6, ShiftType.DAY, ShiftLength.UP_TO_8, meal = true, late = false),
        day(5, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false, late = true),
        day(4, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false),
        day(3, ShiftType.OFF),
        day(2, ShiftType.EVENING, meal = false),
        day(1, null),
    )

    @Test
    fun weekReviewShowsTheShiftRowsAndCountsMealBreaksByShift() {
        val review = WeekReview.make(week, emptyList(), today)
        assertEquals(4, review.shiftsWorked)
        assertEquals(WeekReview.Focus.LUNCH, review.focus)
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { WeekReviewScreen(review, onBack = {}) } }

        assertShown("Check-ins: 6 of 7")
        assertShown("Shifts worked: 4 (nights: 2, 12 hours or more: 2)")
        assertShown("Stayed late: 1 of 4 shifts")
        assertShown("Meal breaks: 1 of 4 shifts answered")
        assertShown("Take a real meal break on two more shifts.")
        compose.onNodeWithText("Lunch breaks", substring = true).assertDoesNotExist()
        assertShown(
            "Shiftbloom offers general wellness education. It is not a medical device and does not diagnose, " +
                "treat, cure, or prevent any medical condition. For medical advice, diagnosis, or treatment, " +
                "talk with a healthcare professional.",
        )
    }

    @Test
    fun weekReviewLeavesTheShiftRowsOutWhenNoShiftWasWorked() {
        val review = WeekReview.make(listOf(day(1, ShiftType.OFF), day(2, null)), emptyList(), today)
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { WeekReviewScreen(review, onBack = {}) } }
        assertShown("Check-ins: 2 of 7")
        compose.onNodeWithText("Shifts worked", substring = true).assertDoesNotExist()
        compose.onNodeWithText("Stayed late", substring = true).assertDoesNotExist()
    }

    @Test
    fun whatIfMealBreakCardAndSteppers() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                WhatIfScreen(
                    kind = WhatIfKind.LUNCH,
                    result = WhatIf.AlreadyEveryDay,
                    choice = DayChoice(current = 2, target = 4),
                    onCurrentChange = {}, onTargetChange = { _, _ -> }, onOpenSource = {}, onBack = {},
                )
            }
        }
        assertShown("Take a real meal break")
        assertShown("Step away from the unit for a real meal break on shift.")
        assertShown("Shifts a week with a break now")
        assertShown("Shifts a week you'd aim for")
        compose.onNodeWithText("Days a week now").assertDoesNotExist()
    }

    @Test
    fun outlookNamesTheMealBreakCardAndShowsNursingCareersWithoutAPicker() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                OutlookScreen(Outlook.NeedMoreData(3, 14, 11), savedField = "Law", {}, {}, {})
            }
        }
        assertShown("Take a real meal break")
        assertShown("Careers and burnout: what studies found")
        for (field in listOf("Medicine", "Law", "Technology", "First response", "Other")) {
            compose.onNodeWithText(field).assertDoesNotExist()
        }
        val nursing = EvidenceLibrary.forField("Nursing", "career")
        assertTrue(nursing.isNotEmpty())
        assertShown("${nursing.first().wording} (${nursing.first().shortSource})")
    }

    @Test
    fun onboardingWelcomesNurses() {
        var finished: List<Any>? = null
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { OnboardingScreen { w, a, h, m -> finished = listOf(w, a, h, m) } } }
        // Only the sprouting welcome (docs/SHIFTBLOOM-POLISH.md §1, docs/SHIFTBLOOM-FIRST-WEEK.md A.3):
        // no founder story, no privacy page and no reminder page; the snapshot intro follows.
        assertShown("Welcome to Shiftbloom")
        assertShown("Burnout care for nurses, built around every shift.")
        assertShown("Your plant grows every time you look after yourself.")
        compose.onNodeWithText("Let's start").performClick()
        // Finished with no reminder: it is offered on Today after the first check-in (A.4).
        assertEquals(listOf(false, false, 7, 30), finished)
        compose.onNodeWithText(com.burnoutguard.core.FounderProfile.story.first().title).assertDoesNotExist()
    }

    private val breakNudge = Nudge(
        id = "breaks.claim", title = "Claim your break", body = "Body", reason = "Reason",
        action = NudgeAction.BREAK_REMINDER,
    )

    @Test
    fun breakNudgeSetsAReminderAndSaysWhen() {
        val app = ApplicationProvider.getApplicationContext<Application>()
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        var calls = 0
        val at = ZonedDateTime.of(2026, 11, 29, 15, 45, 0, 0, ZoneId.of("America/Chicago"))
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                NudgeCard(breakNudge, onStartBreathing = {}, onScheduleLunch = { false }, onScheduleBreak = { calls++; at })
            }
        }
        compose.onNodeWithText("Remind me at 12:30").assertDoesNotExist()
        compose.onNodeWithText("Remind me in 4 hours").performClick()
        compose.waitForIdle()
        assertEquals(1, calls)
        compose.onNodeWithText("Reminder set for 3:45", substring = true).assertExists()
        compose.onNodeWithText("Remind me in 4 hours").assertDoesNotExist()
    }

    @Test
    fun breakNudgeSaysWhenNotificationsAreOff() {
        val app = ApplicationProvider.getApplicationContext<Application>()
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                NudgeCard(breakNudge, onStartBreathing = {}, onScheduleLunch = { false }, onScheduleBreak = { null })
            }
        }
        compose.onNodeWithText("Remind me in 4 hours").performClick()
        compose.waitForIdle()
        compose.onNodeWithText("Couldn't set a reminder. Notifications may be turned off.").assertExists()
    }
}
