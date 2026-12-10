package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.Data
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.TestListenableWorkerBuilder
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.CareMoment
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.data.NurseProgressRecord
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.app.reminders.ReminderWorker
import com.burnoutguard.app.streakReminderText
import com.burnoutguard.app.ui.screens.CareMomentsHost
import com.burnoutguard.app.ui.screens.LevelUpSheet
import com.burnoutguard.app.ui.screens.QueuedCareMoment
import com.burnoutguard.app.ui.screens.SettingsScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.YourProgressScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CareEvent
import com.burnoutguard.core.CareKind
import com.burnoutguard.core.CareProgress
import com.burnoutguard.core.CeEntry
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.NurseProgress
import com.burnoutguard.core.Outlook
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** Care points, streaks and the growing plant (docs/NURSE-PROGRESS.md). */
@RunWith(AndroidJUnit4::class)
class NurseProgressTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val today = DayKey(2026, 12, 7)
    private val app get() = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication

    @Before
    fun setUp() {
        Locale.setDefault(Locale.US)
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
    }

    private fun progress(
        today: Int = 10, goal: Int = 20, streak: Int = 6, shields: Int = 1, atRisk: Boolean = false,
    ) = CareProgress(
        total = 320, today = today, goal = goal, goalMet = today >= goal, streak = streak, bestStreak = 13, shields = shields,
        shieldedDays = emptyList(), atRisk = atRisk, level = 4, levelName = "Leafy", levelFloor = 300, nextLevelAt = 500,
        week = listOf(25, 20, 30, 15, 20, 35, today),
    )

    private fun todayScreen(progress: CareProgress?, shieldUsedOn: DayKey? = null, onOpen: () -> Unit = {}, onShown: () -> Unit = {}) =
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    hour = 10, nurse = true, progress = progress, onOpenProgress = onOpen,
                    shieldUsedOn = shieldUsedOn, onShieldRowShown = onShown,
                )
            }
        }

    @Test
    fun theStripShowsThePlantLevelRingStreakAndShieldsAndOpensYourProgress() {
        var opened = 0
        todayScreen(progress(), onOpen = { opened++ })
        compose.onNodeWithContentDescription("Your plant: Leafy, stage 4", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("Leafy", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("20 of 200 to Budding", useUnmergedTree = true).assertExists()
        compose.onNodeWithContentDescription("10 of 20 care points today", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("6 day streak", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("1 shield", useUnmergedTree = true).assertExists()
        compose.onNodeWithText(NurseProgress.AT_RISK, useUnmergedTree = true).assertDoesNotExist()
        // Above the check-in card.
        val strip = compose.onNodeWithText("Leafy", useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y
        val checkIn = compose.onNodeWithText("Start today's check-in").fetchSemanticsNode().positionInRoot.y
        assertTrue(strip < checkIn)
        compose.onNodeWithText("6 day streak", useUnmergedTree = true).performClick()
        assertEquals(1, opened)
    }

    @Test
    fun theStripWithoutAStreakOrShields() {
        todayScreen(progress(today = 0, streak = 0, shields = 0))
        compose.onNodeWithText("Start a streak today", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("0 shields", useUnmergedTree = true).assertDoesNotExist()
        compose.onNodeWithContentDescription("0 of 20 care points today", useUnmergedTree = true).assertExists()
    }

    @Test
    fun theStripAtRiskWithTwoShields() {
        todayScreen(progress(today = 0, streak = 3, shields = 2, atRisk = true))
        compose.onNodeWithText("2 shields", useUnmergedTree = true).assertExists()
        compose.onNodeWithText("Any small step today keeps your streak.", useUnmergedTree = true).assertExists()
    }

    @Test
    fun noStripWithoutProgress() {
        todayScreen(null)
        compose.onNodeWithText("Leafy", useUnmergedTree = true).assertDoesNotExist()
    }

    @Test
    fun theShieldUsedRowShowsOnce() {
        var shown = 0
        todayScreen(progress(), shieldUsedOn = today.adding(-1), onShown = { shown++ })
        compose.onNodeWithText("A shield kept your streak going on Sunday. Rest matters too.", useUnmergedTree = true).assertExists()
        compose.waitForIdle()
        assertEquals(1, shown)
    }

    @Test
    fun theToastThenTheGoalMomentThenTheLevelUpSheet() {
        val done = mutableListOf<Long>()
        var moments by androidx.compose.runtime.mutableStateOf(
            listOf(
                QueuedCareMoment(1, CareMoment.Toast(10, 4)),
                QueuedCareMoment(2, CareMoment.GoalMet(today = 20, goal = 20, streak = 7, shieldEarned = true)),
                QueuedCareMoment(3, CareMoment.LevelUp(5, 6, "Blooming")),
            ),
        )
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                Box(Modifier.fillMaxSize()) {
                    CareMomentsHost(moments, onDone = { id ->
                        done += id
                        moments = moments.filterNot { it.id == id }
                    }, reduceMotion = true)
                }
            }
        }
        compose.mainClock.advanceTimeBy(500)
        compose.onNodeWithText("+10 care points", useUnmergedTree = true).assertExists()
        compose.mainClock.advanceTimeBy(2_500)
        assertEquals(listOf(1L), done)
        // The goal moment: the line, the streak and the shield; a tap closes it.
        compose.mainClock.advanceTimeBy(500)
        compose.onNodeWithText("Daily goal met!").assertExists()
        compose.onNodeWithText("7 day streak").assertExists()
        compose.onNodeWithText("You earned a shield. It protects your streak on a day you can't make it.").assertExists()
        compose.onNodeWithText("Daily goal met!").performClick()
        compose.mainClock.advanceTimeBy(100)
        assertEquals(listOf(1L, 2L), done)
        // The level-up sheet stays until "Keep going".
        compose.mainClock.advanceTimeBy(5_000)
        compose.onNodeWithText("You grew to Blooming!").assertExists()
        compose.onNodeWithText("Look at you bloom.").assertExists()
        compose.onNodeWithContentDescription("Your plant: Blooming, stage 6").assertExists()
        assertEquals(listOf(1L, 2L), done)
        compose.onNodeWithText("Keep going").performClick()
        compose.mainClock.advanceTimeBy(100)
        assertEquals(listOf(1L, 2L, 3L), done)
    }

    @Test
    fun theGoalMomentClosesByItselfAfterTwoAndAHalfSeconds() {
        var closed = 0
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                com.burnoutguard.app.ui.screens.GoalMoment(CareMoment.GoalMet(20, 20, 1, false), onDismiss = { closed++ }, reduceMotion = false)
            }
        }
        compose.mainClock.advanceTimeBy(1_000)
        compose.onNodeWithText("1 day streak").assertExists()
        compose.onNodeWithText(NurseProgress.SHIELD_EARNED).assertDoesNotExist()
        assertEquals(0, closed)
        compose.mainClock.advanceTimeBy(2_000)
        assertEquals(1, closed)
    }

    @Test
    fun theLevelUpSheetHasALinePerLevel() {
        var closed = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { LevelUpSheet(CareMoment.LevelUp(1, 2, "Sprout"), onDismiss = { closed++ }, reduceMotion = true) }
        }
        compose.onNodeWithText("You grew to Sprout!").assertExists()
        compose.onNodeWithText("Small steps add up.").assertExists()
        compose.onNodeWithText("Keep going").performScrollTo().performClick()
        assertEquals(1, closed)
    }

    @Test
    fun yourProgressShowsTheWeekWhatEarnsPointsAndMilestones() {
        var milestones = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                YourProgressScreen(progress(), today = today, onBack = {}, onOpenMilestones = { milestones++ })
            }
        }
        compose.onNodeWithText("Your progress").assertExists()
        compose.onNodeWithContentDescription("Your plant: Leafy, stage 4").assertExists()
        compose.onNodeWithText("320").assertExists()
        compose.onNodeWithContentDescription("Monday: 10 care points").performScrollTo().assertExists()
        compose.onNodeWithContentDescription("Sunday: 35 care points").assertExists()
        compose.onNodeWithText("Daily goal: 20").performScrollTo().assertExists()
        compose.onNodeWithText("What earns care points").performScrollTo().assertExists()
        compose.onNodeWithText("A finished Unwind game").performScrollTo().assertExists()
        compose.onNodeWithText("5 points each, twice a day").performScrollTo().assertExists()
        compose.onNodeWithText("CE hours logged").performScrollTo().assertExists()
        compose.onNodeWithText("Milestones").performScrollTo().performClick()
        assertEquals(1, milestones)
    }

    @Test
    fun settingsChangesTheGoalAndTheReminder() {
        val goals = mutableListOf<Int>()
        val switches = mutableListOf<Boolean>()
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                SettingsScreen(
                    settings = AppSettings(hasOnboarded = true), onSetReminderEnabled = { true }, onSetReminderTime = { _, _ -> },
                    onSetWeeklyRecap = { true }, onSetShareInsights = {}, onOpenInsights = {}, onExport = {}, onDeleteAll = {},
                    onRestore = {}, subscriptionError = null, onDismissSubscriptionError = {}, onOpenStory = {}, onOpenSources = {},
                    careGoal = 20, onSetCareGoal = { goals += it }, streakReminder = true,
                    onSetStreakReminder = { switches += it; true },
                )
            }
        }
        compose.onNodeWithText("Daily care goal").performScrollTo().assertExists()
        compose.onNodeWithText("Small is fine. A check-in and one breath count.").assertExists()
        compose.onNodeWithContentDescription("20 care points a day").assertIsSelected()
        compose.onNodeWithContentDescription("30 care points a day").performScrollTo().performClick()
        assertEquals(listOf(30), goals)
        compose.onNodeWithText("Streak reminder").performScrollTo().performClick()
        assertEquals(listOf(false), switches)
    }

    @Test
    fun theStreakReminderRule() {
        val yesterday = CareEvent(today.adding(-1), CareKind.CHECK_IN)
        assertNull(streakReminderText(NurseProgressRecord(), today))
        assertEquals(
            "Keep your 1 day streak going" to "A one-minute check-in or a few slow breaths is enough.",
            streakReminderText(NurseProgressRecord(events = listOf(yesterday)), today),
        )
        // Already active today: nothing.
        assertNull(streakReminderText(NurseProgressRecord(events = listOf(yesterday, CareEvent(today, CareKind.UNWIND))), today))
        // 19:00 today from the morning; tomorrow from 20:00.
        val zone = ZoneId.of("America/Chicago")
        fun delayFrom(time: String): Long {
            ReminderScheduler(app) { ZonedDateTime.of(LocalDateTime.parse(time), zone) }.scheduleStreakReminder()
            return WorkManager.getInstance(app).getWorkInfosForUniqueWork(ReminderKind.STREAK.workName).get()
                .single { it.state == WorkInfo.State.ENQUEUED }.initialDelayMillis
        }
        assertEquals(9 * 3_600_000L, delayFrom("2026-12-07T10:00"))
        assertEquals(23 * 3_600_000L, delayFrom("2026-12-07T20:00"))
    }

    /** One test, because each DataStore is a single instance for the whole test run. */
    @Test
    fun actionsAreRecordedWithCapsGoalMomentOnceLevelUpExportDeleteAndTheReminderAtFireTime() {
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val realToday = DayKey(LocalDate.now())
        val container = app.container
        val repo = container.nurseProgressRepository
        val vm = AppViewModel(container, clock = { realToday })
        vm.deleteAllData().settle()
        vm.progressStart?.settle()
        vm.setCareGoal(20)!!.settle()

        // Without a subscription nothing is earned.
        vm.recordUnwindGame()
        idle()
        assertTrue(runBlocking { repo.current() }.events.isEmpty())

        vm.setProgressAccess(true)
        vm.saveCheckIn(sleep = 3, energy = 3, mood = 3, bodySignals = emptySet(), hadDowntime = true, tookLunchBreak = null)
        await { vm.careProgress.value?.takeIf { it.today == 10 } }
        // Editing today's check-in adds nothing.
        vm.saveCheckIn(sleep = 4, energy = 3, mood = 3, bodySignals = emptySet(), hadDowntime = true, tookLunchBreak = null)
        // Three breathing sessions: two count.
        repeat(3) { vm.recordBreathingSession() }
        await { vm.careProgress.value?.takeIf { it.today == 30 } }
        // Three Unwind games: two count (the garden is one).
        vm.recordUnwindGame()
        vm.recordBreathingSession(CareKind.UNWIND)
        vm.recordUnwindGame()
        await { vm.careProgress.value?.takeIf { it.today == 40 } }
        vm.saveGoodThings(realToday, listOf(GoodThing("A colleague helped me")))
        vm.addCeEntry(CeEntry("ce1", "rn", realToday.adding(-20), "Sepsis update", "ANCC", 2.0))
        await { vm.careProgress.value?.takeIf { it.today == 55 } }
        // After a hard shift: it counts, but the day goes quiet (no toast, docs/SHIFTBLOOM-FIRST-WEEK.md A.1).
        val before = vm.careMoments.value.size
        vm.saveHardShift(listOf("Tired"), "")
        await { vm.careProgress.value?.takeIf { it.today == 65 } }
        idle()
        assertEquals(before, vm.careMoments.value.size)
        val record = runBlocking { repo.current() }
        assertEquals(1, record.events.count { it.kind == CareKind.CHECK_IN })
        assertEquals(2, record.events.count { it.kind == CareKind.SESSION })
        assertEquals(2, record.events.count { it.kind == CareKind.UNWIND })
        assertEquals(1, record.events.count { it.kind == CareKind.CE_LOGGED && it.date == realToday })
        assertEquals(realToday, record.goalMomentDay)
        assertEquals(2, record.levelSeen)

        // What showed: the toast, the goal moment once (the session that reached 20), more toasts, and Sprout at 55.
        val shown = vm.careMoments.value.map { it.moment }
        assertEquals(CareMoment.Toast(10, 1), shown.first())
        assertEquals(1, shown.count { it is CareMoment.GoalMet })
        assertEquals(CareMoment.GoalMet(today = 20, goal = 20, streak = 1, shieldEarned = false), shown[1])
        assertEquals(listOf(CareMoment.LevelUp(1, 2, "Sprout")), shown.filterIsInstance<CareMoment.LevelUp>())
        vm.careMoments.value.forEach { vm.careMomentDone(it.id) }
        assertTrue(vm.careMoments.value.isEmpty())

        // The goal changes in Settings.
        vm.setCareGoal(50)!!.settle()
        await { vm.careProgress.value?.takeIf { it.goal == 50 && it.goalMet } }

        // The reminder: switched on, it is scheduled; at fire time nothing is sent today (already active)...
        assertTrue(vm.setStreakReminder(true))
        await { runBlocking { repo.current() }.takeIf { it.reminderEnabled } }
        val manager = shadowOf(app.getSystemService(NotificationManager::class.java))
        runWorker()
        assertNull(manager.getNotification(ReminderKind.STREAK.notificationId))
        // ...but with yesterday's streak and nothing today, it is.
        runBlocking { repo.update { it.copy(events = listOf(CareEvent(realToday.adding(-2), CareKind.CHECK_IN), CareEvent(realToday.adding(-1), CareKind.CHECK_IN))) } }
        runWorker()
        val posted = manager.getNotification(ReminderKind.STREAK.notificationId)
        assertNotNull(posted)
        assertEquals("Keep your 2 day streak going", posted.extras.getString(Notification.EXTRA_TITLE))
        assertEquals("A one-minute check-in or a few slow breaths is enough.", posted.extras.getCharSequence(Notification.EXTRA_TEXT).toString())
        assertTrue(
            WorkManager.getInstance(app).getWorkInfosForUniqueWork(ReminderKind.STREAK.workName).get().any { it.state == WorkInfo.State.ENQUEUED },
        )

        // Exported while there are any; Delete clears them and keeps the goal and the switch.
        val events = runBlocking { repo.current() }.events
        val export = JSONObject(runBlocking { container.checkInRepository.exportJson(careEvents = events) })
        assertEquals("checkIn", export.getJSONArray("careEvents").getJSONObject(0).getString("kind"))
        vm.deleteAllData().settle()
        val cleared = runBlocking { repo.current() }
        assertTrue(cleared.events.isEmpty())
        assertTrue(cleared.backfilled)
        assertEquals(50, cleared.goal)
        assertFalse(runBlocking { container.checkInRepository.exportJson(careEvents = cleared.events) }.contains("careEvents"))
        assertTrue(vm.setStreakReminder(false))
        vm.setCareGoal(20)!!.settle()
    }

    /** History from before the feature is rebuilt once, without a level-up sheet. */
    @Test
    fun theBackfillRunsOnceFromStoredData() {
        val realToday = DayKey(LocalDate.now())
        val container = app.container
        val repo = container.nurseProgressRepository
        val first = AppViewModel(container, clock = { realToday })
        first.deleteAllData().settle()
        first.saveCheckIn(sleep = 3, energy = 3, mood = 3, bodySignals = emptySet(), hadDowntime = true, tookLunchBreak = null)
        first.recordBreathingSession()
        first.saveGoodThings(realToday, listOf(GoodThing("A patient thanked me")))
        await { runBlocking { container.goodThingsRepository.current() }.entry(realToday) }
        await { runBlocking { container.checkInRepository.checkIns() }.takeIf { it.isNotEmpty() } }
        await { runBlocking { container.checkInRepository.observeBreathingDays().first() }.takeIf { it.isNotEmpty() } }
        // As on the first open after the update.
        runBlocking { repo.update { it.copy(events = emptyList(), backfilled = false) } }
        val second = AppViewModel(container, clock = { realToday })
        second.progressStart!!.settle()
        val rebuilt = runBlocking { repo.current() }
        assertTrue(rebuilt.backfilled)
        assertEquals(
            setOf(CareKind.CHECK_IN, CareKind.SESSION, CareKind.GOOD_THINGS),
            rebuilt.events.filter { it.date == realToday }.map { it.kind }.toSet(),
        )
        assertEquals(30, second.careProgress.value?.today ?: await { second.careProgress.value }.today)
        assertTrue(second.careMoments.value.isEmpty())
        // Not again.
        runBlocking { repo.update { it.copy(events = emptyList()) } }
        AppViewModel(container, clock = { realToday }).progressStart!!.settle()
        assertTrue(runBlocking { repo.current() }.events.isEmpty())
        first.deleteAllData().settle()
    }

    private fun runWorker() {
        val worker = TestListenableWorkerBuilder<ReminderWorker>(app)
            .setInputData(
                Data.Builder().putString(ReminderWorker.KEY_KIND, ReminderKind.STREAK.name)
                    .putLong(ReminderWorker.KEY_TARGET, System.currentTimeMillis()).build(),
            )
            .build()
        runBlocking { worker.doWork() }
    }

    private fun idle() {
        repeat(20) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(10)
        }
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
