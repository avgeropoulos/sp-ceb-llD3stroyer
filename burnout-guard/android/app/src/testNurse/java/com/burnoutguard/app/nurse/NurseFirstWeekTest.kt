package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.content.Context
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.TestListenableWorkerBuilder
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.PlannerReminder
import com.burnoutguard.app.coversPlannerShift
import com.burnoutguard.app.eveningReminderTime
import com.burnoutguard.app.reminders.PlannerReminderResult
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderResyncWorker
import com.burnoutguard.app.rosterBreakReminder
import com.burnoutguard.app.rosterShiftInProgress
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.NudgeCard
import com.burnoutguard.app.ui.screens.RING_CAPTION_TAG
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.YourProgressScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CareProgress
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** docs/SHIFTBLOOM-FIRST-WEEK.md on the nurse app's screens, view model and reminders. */
@RunWith(AndroidJUnit4::class)
class NurseFirstWeekTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val today = DayKey(2026, 12, 7)
    private val zone = ZoneId.of("America/Chicago")
    private val app get() = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication

    @Before
    fun setUp() {
        Locale.setDefault(Locale.US)
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
    }

    private fun at(text: String) = ZonedDateTime.of(LocalDateTime.parse(text), zone)

    private val breakNudge = Nudge(
        id = "breaks.claim", title = "Claim your break", body = "Body", reason = "Reason", action = NudgeAction.BREAK_REMINDER,
    )

    private fun today(
        nudge: Nudge? = breakNudge,
        offerReminder: Boolean = false,
        onAnswer: (Boolean, Int, Int) -> Boolean = { _, _, _ -> true },
        onOneMinute: () -> Unit = {},
        progress: CareProgress? = null,
    ) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            TodayScreen(
                today = today, checkIn = NurseStoreSampleData.checkIns.last(), nudge = nudge, streak = 5,
                outlook = Outlook.NeedMoreData(3, 14, 11), errorMessage = null, onDismissError = {}, onStartCheckIn = {},
                onStartBreathing = {}, onScheduleLunch = { false }, hour = 10, nurse = true, burnoutMap = BurnoutMapSamples.record,
                onOpenHardShift = {}, offerReminder = offerReminder, onAnswerReminder = onAnswer,
                onOpenOneMinuteBreathing = onOneMinute, progress = progress,
            )
        }
    }

    private fun y(text: String) = compose.onNodeWithText(text, useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y

    // D.12, C.10: one next step, "Hard shift?" under the check-in, no check-in streak line

    @Test
    fun afterTheCheckInTodayShowsTheNudgeOrTheNextStepNotBoth() {
        today(nudge = breakNudge)
        compose.onNodeWithText("Claim your break").assertExists()
        compose.onNodeWithText("Your next step").assertDoesNotExist()
        // The check-in streak and the outlook countdown are gone from the nurse Today.
        compose.onNodeWithText("5 days in a row").assertDoesNotExist()
        compose.onNodeWithText("11 more check-ins", substring = true).assertDoesNotExist()
        // "Hard shift?" sits directly under the check-in card, above the nudge.
        assertTrue(y("Today's check-in") < y("Hard shift?"))
        assertTrue(y("Hard shift?") < y("Claim your break"))
    }

    @Test
    fun withoutANudgeYourNextStepHasAOneMinuteLink() {
        var opened = 0
        today(nudge = null, onOneMinute = { opened++ })
        compose.onNodeWithText("Your next step").performScrollTo()
        compose.onNodeWithText("Only have a minute? One-minute breathing").performScrollTo().performClick()
        assertEquals(1, opened)
        // Under Start.
        assertTrue(y("Start") < y("Only have a minute? One-minute breathing"))
    }

    // B.5

    @Test
    fun theBreakButtonNamesTheShiftWhenThereIsOne() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                androidx.compose.foundation.layout.Column {
                    NudgeCard(breakNudge, onStartBreathing = {}, onScheduleLunch = { false }, breakIntoShift = true)
                }
            }
        }
        compose.onNodeWithText("Remind me 4 hours into my next shift").assertExists()
        compose.onNodeWithText("Remind me in 4 hours").assertDoesNotExist()
    }

    @Test
    fun theBreakReminderGoesFourHoursIntoTheNextShift() {
        val roster = ShiftRoster(listOf(RosterShift(today, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)))
        assertEquals(at("2026-12-07T23:00"), rosterBreakReminder(roster, 30, at("2026-12-07T10:00")))
        // Under way past the mark: 4 hours from now.
        assertEquals(at("2026-12-08T06:00"), rosterBreakReminder(roster, 30, at("2026-12-08T02:00")))
        assertTrue(rosterShiftInProgress(roster, 30, at("2026-12-08T02:00")))
        assertFalse(rosterShiftInProgress(roster, 30, at("2026-12-07T18:00")))
        assertNull(rosterBreakReminder(ShiftRoster(), 30, at("2026-12-07T10:00")))
    }

    // B.6

    @Test
    fun eveningRemindersMoveOrSkipAroundTheRoster() {
        // No roster: the plain next 19:00.
        assertEquals(at("2026-12-07T19:00"), eveningReminderTime(ShiftRoster(), 30, 19, 0, at("2026-12-07T10:00")))
        // A night shift tonight: skipped to tomorrow.
        val night = ShiftRoster(listOf(RosterShift(today, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)))
        assertEquals(at("2026-12-08T19:00"), eveningReminderTime(night, 30, 19, 0, at("2026-12-07T10:00")))
        // A long day to 21:30: moved to 22:30.
        val longDay = ShiftRoster(listOf(RosterShift(today, ShiftSleepKind.DAY, 7 * 60, 21 * 60 + 30)))
        assertEquals(at("2026-12-07T22:30"), eveningReminderTime(longDay, 30, 19, 0, at("2026-12-07T10:00")))
    }

    // Follow-up: one caffeine reminder per shift

    @Test
    fun theRosterCoversThePlannersOwnShift() {
        val planner = ShiftSleepSettings(ShiftSleepKind.NIGHT, today.adding(1), 19 * 60, 7 * 60, caffeineReminder = true)
        val roster = ShiftRoster(listOf(RosterShift(today.adding(1), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)), remindBeforeEachShift = true)
        val now = at("2026-12-07T10:00")
        assertTrue(roster.coversPlannerShift(planner, now))
        assertFalse(roster.copy(remindBeforeEachShift = false).coversPlannerShift(planner, now))
        assertFalse(roster.coversPlannerShift(planner.copy(start = 20 * 60), now))
        assertFalse(roster.coversPlannerShift(planner.copy(startDay = today.adding(20)), now))
    }

    // C.11, C.9

    private val leafy = CareProgress(
        total = 320, today = 10, goal = 20, goalMet = false, streak = 6, bestStreak = 13, shields = 1,
        shieldedDays = emptyList(), atRisk = false, level = 4, levelName = "Leafy", levelFloor = 300, nextLevelAt = 500,
        week = listOf(25, 20, 30, 15, 20, 35, 10),
    )

    @Test
    fun theRingHasATodayCaption() {
        today(progress = leafy)
        // The caption under the ring, hidden from TalkBack (the ring keeps its own label).
        val ring = compose.onNodeWithContentDescription("10 of 20 care points today", useUnmergedTree = true).fetchSemanticsNode()
        val caption = compose.onNodeWithTag(RING_CAPTION_TAG, useUnmergedTree = true).fetchSemanticsNode()
        assertTrue(caption.boundsInRoot.top >= ring.boundsInRoot.bottom - 1)
        assertEquals("Today", com.burnoutguard.core.NurseProgress.RING_CAPTION)
        compose.onNodeWithContentDescription("Your plant: Leafy, stage 4", useUnmergedTree = true).assertExists()
    }

    @Test
    fun yourProgressNamesTheStage() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { YourProgressScreen(leafy, today, onBack = {}, onOpenMilestones = {}) }
        }
        compose.onNodeWithText("Stage 4: Leafy").assertExists()
        compose.onNodeWithText("20 of 200 to Budding").assertExists()
    }

    // A.4

    @Test
    fun theReminderCardOffersTheTimeRoundedAndHidesOnEitherAnswer() {
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val answers = mutableListOf<Triple<Boolean, Int, Int>>()
        today(offerReminder = true, onAnswer = { r, h, m -> answers += Triple(r, h, m); true })
        compose.onNodeWithText("Same time tomorrow?").performScrollTo()
        compose.onNodeWithText("A gentle reminder at", substring = true).assertExists()
        compose.onNodeWithText("or pick another time.", substring = true).assertExists()
        compose.onNodeWithText("Remind me").performScrollTo().performClick()
        compose.waitForIdle()
        val (remind, hour, minute) = answers.single()
        assertTrue(remind)
        assertEquals(0, minute % 15)
        assertTrue(hour in 0..23)
        compose.onNodeWithText("Not now").performScrollTo().performClick()
        compose.waitForIdle()
        assertEquals(false, answers.last().first)
    }

    @Test
    fun noReminderCardWhenItIsNotOffered() {
        today(offerReminder = false)
        compose.onNodeWithText("Same time tomorrow?").assertDoesNotExist()
    }

    @Test
    fun onboardingLeavesTheReminderForTodayAndEitherAnswerClearsIt() {
        val container = app.container
        val vm = AppViewModel(container, clock = { DayKey(LocalDate.now()) })
        vm.completeOnboarding(wantsReminder = false, hour = 7, minute = 30)
        await { runBlocking { container.settingsRepository.current() }.takeIf { it.hasOnboarded && it.reminderCardPending } }
        val saved = runBlocking { container.settingsRepository.current() }
        assertTrue(saved.reminderCardPending)
        assertFalse(saved.reminderEnabled)
        assertTrue(vm.answerReminderCard(remind = false, hour = 21, minute = 15))
        await { runBlocking { container.settingsRepository.current() }.takeIf { !it.reminderCardPending } }
        assertFalse(runBlocking { container.settingsRepository.current() }.reminderEnabled)
    }

    @Test
    fun theFirstShiftSavedShowsTheWidgetTipOnce() {
        val container = app.container
        val realToday = DayKey(LocalDate.now())
        runBlocking { container.settingsRepository.setWidgetTipShown(false) }
        val vm = AppViewModel(container, clock = { realToday })
        vm.saveRosterShift(realToday.adding(1), RosterShift.defaults(realToday.adding(1), ShiftSleepKind.DAY))
        await { vm.widgetTip.value.takeIf { it } }
        vm.dismissWidgetTip()
        vm.saveRosterShift(realToday.adding(2), RosterShift.defaults(realToday.adding(2), ShiftSleepKind.DAY))
        await { runBlocking { container.shiftRosterRepository.current() }.takeIf { it.shifts.size == 2 } }
        repeat(20) { shadowOf(Looper.getMainLooper()).idle(); Thread.sleep(10) }
        assertFalse(vm.widgetTip.value)
        assertTrue(runBlocking { container.settingsRepository.current() }.widgetTipShown)
        vm.deleteAllData().settle()
    }

    // E.19

    @Test
    fun myShiftsOffersPickingUpAShiftAndTheWidgetTipOnce() {
        var picked = 0
        var dismissed = 0
        var tip by mutableStateOf(true)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                SleepTabScreen(
                    saved = null, latestShift = null, hasAccess = true, onChange = { emptyMap() }, onOpenSource = {},
                    onSeePlans = {}, onOpenSettings = {}, lately = null, now = at("2026-12-07T10:00"),
                    onPickUpAny = { picked++ },
                    onDismissWidgetTip = if (tip) ({ dismissed++; tip = false }) else null,
                )
            }
        }
        compose.onNodeWithText("Add your next shifts, or import them from your calendar in one tap.").assertExists()
        compose.onNodeWithText("Tip: add the Next shift widget to your home screen to see your sleep window at a glance.").assertExists()
        compose.onNodeWithText("OK").performScrollTo().performClick()
        assertEquals(1, dismissed)
        compose.onNodeWithText("Tip: add the Next shift widget", substring = true).assertDoesNotExist()
        compose.onNodeWithText("Thinking of picking up a shift?").performScrollTo().performClick()
        assertEquals(1, picked)
    }

    // E.18

    @Test
    fun outlookSaysHeadsUpBeforeARunOfNights() {
        val roster = ShiftRoster((1..3).map { RosterShift(today.adding(it), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60) })
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                InsightsTabScreen(
                    page = InsightsPage.OUTLOOK, onPage = {}, onOpenSettings = {},
                    checkIns = emptyList(), today = today, report = com.burnoutguard.core.TrendAnalyzer.report(emptyList(), today),
                    weekReview = null, onOpenWeekReview = {}, outlook = Outlook.NeedMoreData(0, 14, 14), savedField = "Nursing",
                    onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {}, roster = roster,
                )
            }
        }
        compose.onNodeWithText("Heads-up: your shifts include 3 nights in a row. This outlook is based on your check-ins only.")
            .performScrollTo().assertExists()
    }

    // Follow-up: the daily resync keeps "Remind me before each shift" going

    @Test
    fun theDailyResyncReschedulesThePerShiftReminders() {
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val container = app.container
        val realToday = DayKey(LocalDate.now())
        runBlocking {
            container.shiftRosterRepository.update {
                ShiftRoster(listOf(RosterShift(realToday.adding(3), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)), remindBeforeEachShift = true)
            }
        }
        val worker = TestListenableWorkerBuilder<ReminderResyncWorker>(app).build()
        runBlocking { worker.doWork() }
        val wm = WorkManager.getInstance(app)
        // The shift's slot is its day + 1.
        val infos = wm.getWorkInfosForUniqueWork(ReminderKind.ROSTER_WIND_DOWN.workName(4)).get()
        assertTrue(infos.any { it.state == WorkInfo.State.ENQUEUED })
        runBlocking { container.shiftRosterRepository.update { ShiftRoster() } }
        runBlocking { worker.doWork() }
        assertTrue(wm.getWorkInfosForUniqueWork(ReminderKind.ROSTER_WIND_DOWN.workName(4)).get().none { it.state == WorkInfo.State.ENQUEUED })
    }

    @Test
    fun thePlannersReminderStepsAsideForACoveredShift() {
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val container = app.container
        val now = ZonedDateTime.now()
        val day = DayKey(now.toLocalDate()).adding(2)
        runBlocking {
            container.shiftRosterRepository.update {
                ShiftRoster(listOf(RosterShift(day, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)), remindBeforeEachShift = true)
            }
        }
        val vm = AppViewModel(container)
        await { vm.shiftRoster.value?.takeIf { it.remindBeforeEachShift } }
        val results = vm.saveShiftSleep(ShiftSleepSettings(ShiftSleepKind.NIGHT, day, 19 * 60, 7 * 60, caffeineReminder = true), now)
        assertEquals(PlannerReminderResult.SET, results[PlannerReminder.CAFFEINE])
        val planner = WorkManager.getInstance(app).getWorkInfosForUniqueWork(ReminderKind.SHIFT_CAFFEINE.workName).get()
        assertTrue(planner.none { it.state == WorkInfo.State.ENQUEUED })
        // The save finishes on the main thread first (the stores are shared by every test).
        await { runBlocking { container.shiftSleepRepository.current() } }
        vm.deleteAllData().settle()
    }

    private fun <T : Any> await(read: suspend () -> T?): T {
        repeat(1200) {
            shadowOf(Looper.getMainLooper()).idle()
            runBlocking { read() }?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }
}
