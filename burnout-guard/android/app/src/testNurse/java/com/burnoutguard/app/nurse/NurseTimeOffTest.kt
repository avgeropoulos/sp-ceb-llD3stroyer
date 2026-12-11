package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.app.NotificationManager
import android.content.Context
import android.net.Uri
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.Data
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.TestListenableWorkerBuilder
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderWorker
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CareEvent
import com.burnoutguard.core.CareKind
import com.burnoutguard.core.Credential
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseToolsRecord
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.QuietReminders
import com.burnoutguard.core.ReminderClass
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.RosterState
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.TimeOffRange
import com.burnoutguard.core.reminderSchedule
import java.io.File
import java.time.LocalDate
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.After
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

/**
 * docs/SHIFTBLOOM-TRUST.md SB-10 Time off, and SB-06b reminders on the roster: what a reminder
 * does when it goes off. Run on the real clock, as the worker reads it.
 */
@RunWith(AndroidJUnit4::class)
class NurseTimeOffTest {
    @get:Rule
    val compose = createComposeRule()

    private val app: BurnoutGuardApplication get() = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
    private val container get() = app.container
    private val realToday: DayKey get() = DayKey(LocalDate.now())

    @Before
    fun setUp() {
        Locale.setDefault(Locale.US)
        // Real background threads instead of the test SynchronousExecutor, which runs every queued
        // WorkManager task recursively on one stack and overflows once enough reminders are queued.
        WorkManagerTestInitHelper.initializeTestWorkManager(
            app,
            androidx.work.Configuration.Builder()
                .setExecutor(java.util.concurrent.Executors.newSingleThreadExecutor())
                .setTaskExecutor(java.util.concurrent.Executors.newSingleThreadExecutor())
                .build(),
        )
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
    }

    @After
    fun clear() {
        ReminderWorker.clock = { ZonedDateTime.now() }
        runBlocking {
            container.nurseProgressRepository.clear()
            container.shiftRosterRepository.clear()
            container.nurseToolsRepository.clear()
            container.settingsRepository.setReminderEnabled(false)
        }
    }

    private val notifications get() = shadowOf(app.getSystemService(NotificationManager::class.java))

    private fun run(kind: ReminderKind, extra: (Data.Builder) -> Data.Builder = { it }) {
        val data = extra(
            Data.Builder()
                .putString(ReminderWorker.KEY_KIND, kind.name)
                .putLong(ReminderWorker.KEY_TARGET, System.currentTimeMillis()),
        ).build()
        val worker = TestListenableWorkerBuilder<ReminderWorker>(app).setInputData(data).build()
        runBlocking { worker.doWork() }
    }

    private fun posted(id: Int) = notifications.allNotifications.isNotEmpty() && runCatching { notifications.getNotification(id) }.getOrNull() != null

    /** A credential that is 30 days from expiring today, with its reminders on. */
    private fun credentialDue() = runBlocking {
        container.nurseToolsRepository.update { NurseToolsRecord(credentials = listOf(Credential("rn", "RN license", realToday.adding(30)))) }
    }

    private fun credentialRun() = run(ReminderKind.CREDENTIAL) { it.putString(ReminderWorker.KEY_CREDENTIAL, "rn").putInt(ReminderWorker.KEY_DAYS, 30).putInt(ReminderWorker.KEY_SLOT, 0) }

    @Test
    fun insideTimeOffTheStreakReminderIsQuietAndTheLicenseReminderPosts() {
        val today = realToday
        runBlocking {
            container.nurseProgressRepository.update {
                it.copy(
                    events = listOf(CareEvent(today.adding(-2), CareKind.CHECK_IN), CareEvent(today.adding(-1), CareKind.CHECK_IN)),
                    reminderEnabled = true,
                    timeOff = listOf(TimeOffRange(today.adding(-1), today.adding(10))),
                )
            }
        }
        credentialDue()
        app.getSystemService(NotificationManager::class.java).cancelAll()
        run(ReminderKind.STREAK)
        assertFalse(posted(ReminderKind.STREAK.notificationId))
        credentialRun()
        assertTrue(posted(ReminderKind.CREDENTIAL.notificationId))
        assertEquals(ReminderClass.ESSENTIAL, ReminderKind.CREDENTIAL.reminderClass)
        assertEquals(ReminderClass.NON_URGENT, ReminderKind.STREAK.reminderClass)
        // Outside time off the same streak reminder goes out.
        runBlocking { container.nurseProgressRepository.update { it.copy(timeOff = emptyList()) } }
        run(ReminderKind.STREAK)
        assertTrue(posted(ReminderKind.STREAK.notificationId))
    }

    /**
     * SB-06b: a check-in reminder going off inside the planned sleep after a night shift posts
     * nothing and is set again for exactly its moved time (1 hour after the busy stretch ends,
     * [QuietReminders.fireMinute]); a license reminder in the same window posts. The worker runs
     * on a fixed clock, 10:00 today, so the test reads the same at any hour.
     */
    @Test
    fun theMorningReminderMovesOutOfSleepAndTheLicenseReminderDoesNot() {
        val zone = java.time.ZoneId.systemDefault()
        val now = realToday.date.atTime(10, 0).atZone(zone)
        ReminderWorker.clock = { now }
        val nowMinute = 10 * 60
        // A 12-hour night that ended at 08:00: with the 30-minute commute its sleep began at 08:30.
        val date = realToday.adding(-1)
        val shift = RosterShift(date, ShiftSleepKind.NIGHT, 20 * 60, 8 * 60)
        val roster = runBlocking { container.shiftRosterRepository.update { ShiftRoster().setting(date, shift) } }
        val schedule = roster.reminderSchedule(realToday, 30)
        assertEquals(RosterState.SLEEPING, RosterState.at(schedule, nowMinute))
        val moved = QuietReminders.fireMinute(nowMinute, 0, schedule)
        assertNotNull(moved)
        assertTrue("moved to $moved", moved!! > nowMinute)
        runBlocking {
            container.settingsRepository.setReminderEnabled(true)
            container.settingsRepository.setReminderTime(10, 0)
        }
        credentialDue()
        app.getSystemService(NotificationManager::class.java).cancelAll()
        run(ReminderKind.MORNING)
        assertFalse(posted(ReminderKind.MORNING.notificationId))
        // Read WorkManager's database directly: a ListenableFuture.get() here can overflow the stack under Robolectric.
        val dao = androidx.work.impl.WorkManagerImpl.getInstance(app).workDatabase.workSpecDao()
        var enqueued = dao.getWorkSpecIdAndStatesForName(ReminderKind.MORNING.workName).filter { it.state == WorkInfo.State.ENQUEUED }
        val deadline = System.currentTimeMillis() + 10_000
        while (enqueued.isEmpty() && System.currentTimeMillis() < deadline) {
            org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idle()
            Thread.sleep(20)
            enqueued = dao.getWorkSpecIdAndStatesForName(ReminderKind.MORNING.workName).filter { it.state == WorkInfo.State.ENQUEUED }
        }
        val work = enqueued.single()
        val spec = dao.getWorkSpec(work.id)
        val target = java.time.Instant.ofEpochMilli(spec!!.input.getLong(ReminderWorker.KEY_TARGET, 0))
        assertEquals(realToday.date.atStartOfDay(zone).plusMinutes(moved.toLong()).toInstant(), target)
        credentialRun()
        assertTrue(posted(ReminderKind.CREDENTIAL.notificationId))
    }

    @Test
    fun todaysLineNamesTheRange() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = DayKey(2026, 12, 22), checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    timeOff = TimeOffRange(DayKey(2026, 12, 20), DayKey(2027, 1, 10)),
                )
            }
        }
        compose.onNodeWithText("Time off from Dec 20 to Jan 10. Your streak is paused and reminders are quiet.").assertExists()
    }

    @Test
    fun timeOffIsExportedAndDeleteClearsIt() {
        val day = DayKey(2026, 12, 18)
        val viewModel = AppViewModel(container, clock = { day })
        viewModel.saveTimeOff(DayKey(2026, 12, 20), DayKey(2027, 1, 10))?.settle()
        assertEquals(listOf(TimeOffRange(DayKey(2026, 12, 20), DayKey(2027, 1, 10))), runBlocking { container.nurseProgressRepository.current() }.timeOff)
        val file = File(app.cacheDir, "time-off-${System.nanoTime()}.json")
        viewModel.exportData(app.contentResolver, Uri.fromFile(file))
        repeat(1200) {
            shadowOf(android.os.Looper.getMainLooper()).idle()
            if (file.exists() && file.length() > 0) return@repeat
            Thread.sleep(25)
        }
        val range = JSONObject(file.readText()).getJSONArray("timeOff").getJSONObject(0)
        assertEquals("2026-12-20", range.getString("start"))
        assertEquals("2027-01-10", range.getString("end"))
        file.delete()
        viewModel.deleteAllData().settle()
        assertTrue(runBlocking { container.nurseProgressRepository.current() }.timeOff.isEmpty())
    }

    @Test
    fun endingTimeOffEarlyKeepsTheDaysAlreadyPast() {
        // Saved ahead on Dec 18, ended early on Dec 25.
        var day = DayKey(2026, 12, 18)
        val viewModel = AppViewModel(container, clock = { day })
        viewModel.saveTimeOff(DayKey(2026, 12, 20), DayKey(2027, 1, 10))?.settle()
        day = DayKey(2026, 12, 25)
        viewModel.endTimeOffNow()?.settle()
        val ranges = runBlocking { container.nurseProgressRepository.current() }.timeOff
        assertEquals(listOf(TimeOffRange(DayKey(2026, 12, 20), DayKey(2026, 12, 24))), ranges)
        assertNull(TimeOffRange.current(ranges, day))
        assertNotNull(TimeOffRange.current(ranges, DayKey(2026, 12, 22)))
        viewModel.deleteAllData().settle()
    }

    /**
     * SB-10: Time off can't be back-dated. On Dec 11, "Dec 1 to Dec 15" pauses Dec 11 to 15 only,
     * so a streak broken on Dec 5 stays broken and the past days' progress is unchanged.
     */
    @Test
    fun aPastDatedSaveDoesNotChangeThePast() {
        val day = DayKey(2026, 12, 11)
        val viewModel = AppViewModel(container, clock = { day })
        // Checked in Dec 1 to 3, missed Dec 4 to 9, then Dec 10.
        val events = (1..3).map { CareEvent(DayKey(2026, 12, it), CareKind.CHECK_IN) } + CareEvent(DayKey(2026, 12, 10), CareKind.CHECK_IN)
        runBlocking { container.nurseProgressRepository.update { it.copy(events = events) } }
        val before = (1..10).map { com.burnoutguard.core.NurseProgress.progress(events, DayKey(2026, 12, it), 1, emptyList()) }
        viewModel.saveTimeOff(DayKey(2026, 12, 1), DayKey(2026, 12, 15))?.settle()
        val saved = runBlocking { container.nurseProgressRepository.current() }.timeOff
        assertEquals(listOf(TimeOffRange(DayKey(2026, 12, 11), DayKey(2026, 12, 15))), saved)
        val after = (1..10).map { com.burnoutguard.core.NurseProgress.progress(events, DayKey(2026, 12, it), 1, saved) }
        assertEquals(before, after)
        // A range wholly in the past saves nothing.
        viewModel.saveTimeOff(DayKey(2026, 12, 1), DayKey(2026, 12, 5))?.settle()
        assertEquals(saved, runBlocking { container.nurseProgressRepository.current() }.timeOff)
        viewModel.deleteAllData().settle()
    }

    /** Editing the current range keeps its start and leaves no overlapping copies. */
    @Test
    fun editingTheCurrentRangeKeepsItsStart() {
        var day = DayKey(2026, 12, 18)
        val viewModel = AppViewModel(container, clock = { day })
        viewModel.saveTimeOff(DayKey(2026, 12, 20), DayKey(2027, 1, 10))?.settle()
        day = DayKey(2026, 12, 25)
        // The screen shows the start as it is; only the end changes.
        viewModel.saveTimeOff(DayKey(2026, 12, 20), DayKey(2027, 1, 3))?.settle()
        assertEquals(listOf(TimeOffRange(DayKey(2026, 12, 20), DayKey(2027, 1, 3))), runBlocking { container.nurseProgressRepository.current() }.timeOff)
        // Even a From earlier than the range can't reach back past today.
        viewModel.saveTimeOff(DayKey(2026, 12, 1), DayKey(2027, 1, 5))?.settle()
        assertEquals(listOf(TimeOffRange(DayKey(2026, 12, 20), DayKey(2027, 1, 5))), runBlocking { container.nurseProgressRepository.current() }.timeOff)
        viewModel.deleteAllData().settle()
    }
}
