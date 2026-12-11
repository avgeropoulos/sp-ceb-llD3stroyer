package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.os.Looper
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.R
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.app.rosterReminders
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.screens.SHIFT_DAY_SHEET_TAG
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.initialShiftSleep
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.ShiftType
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** My shifts on the Sleep tab (docs/NURSE-SHIFTS.md part 1). */
@RunWith(AndroidJUnit4::class)
class MyShiftsTest {
    @get:Rule
    val compose = createComposeRule()

    private val zone = ZoneId.of("America/New_York")
    /** Saturday, Dec 5, late morning. */
    private val now = ZonedDateTime.of(2026, 12, 5, 10, 0, 0, 0, zone)
    private val today = DayKey(2026, 12, 5)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun night(daysFromToday: Int) = RosterShift.defaults(today.adding(daysFromToday), ShiftSleepKind.NIGHT)
    private fun shift(daysFromToday: Int, kind: ShiftSleepKind, start: Int, end: Int) = RosterShift(today.adding(daysFromToday), kind, start, end)
    private fun roster(vararg shifts: RosterShift) = shifts.fold(ShiftRoster()) { r, s -> r.setting(s.date, s) }

    private fun inSheet(text: String) = compose.onNode(hasText(text) and hasAnyAncestor(hasTestTag(SHIFT_DAY_SHEET_TAG)))

    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo().assertExists()
    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()

    private val saves = mutableListOf<Pair<DayKey, RosterShift?>>()
    private val plannerChanges = mutableListOf<ShiftSleepSettings>()
    private val sources = mutableListOf<String>()
    private val sourceLists = mutableListOf<List<String>>()

    private fun sleepTab(roster: ShiftRoster, saved: ShiftSleepSettings? = null, onReminders: (Boolean) -> Boolean = { false }) =
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                SleepTabScreen(
                    saved = saved, latestShift = null, hasAccess = true,
                    onChange = { plannerChanges += it; emptyMap() },
                    onOpenSource = { sources += it }, onSeePlans = {}, onOpenSettings = {}, lately = null, now = now,
                    roster = roster, onSaveShift = { d, s -> saves += d to s }, onSetShiftReminders = onReminders,
                    onOpenSources = { sourceLists += listOf(it) },
                )
            }
        }

    @Test
    fun aRunOfNightsWithAShortBreakAQuickReturnAndAnOverlap() {
        sleepTab(
            roster(
                night(1), night(2), night(3),
                // Thursday 07:00: 24 hours after the last night.
                shift(5, ShiftSleepKind.DAY, 7 * 60, 19 * 60),
                // Friday evening, then Saturday 07:00: 7 hours 30 between.
                shift(6, ShiftSleepKind.EVENING, 15 * 60, 23 * 60 + 30),
                shift(7, ShiftSleepKind.DAY, 7 * 60, 15 * 60),
                // Monday night, then Tuesday 06:00, before it ends.
                night(9),
                shift(10, ShiftSleepKind.DAY, 6 * 60, 14 * 60),
            ),
        )
        shown("3 nights in a row from Sunday. Fatigue tends to build by the second and third night. Only 24 hours off after. A longer break after a run of nights went with less exhaustion.")
        shown("Only 7 hours between Friday and Saturday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        shown("Tuesday's shift starts before the one before it ends. Check the times.")
        // SB-01: the run of nights has two sources on one row, "Sources: A and B", which opens their list;
        // the quick return keeps its single "Source:" row.
        val night = EvidenceLibrary.entry("night-run-fatigue")!!.shortSource
        val rest = EvidenceLibrary.entry("rest-after-nights")!!.shortSource
        compose.onNodeWithText("Source: $night").assertDoesNotExist()
        tap("Sources: $night and $rest")
        tap("Source: " + EvidenceLibrary.entry("quick-returns")!!.shortSource)
        assertEquals(listOf("quick-returns"), sources)
        assertEquals(listOf(listOf("night-run-fatigue", "rest-after-nights")), sourceLists)
        compose.onNodeWithText("Add your next shifts, or import them from your calendar in one tap.").assertDoesNotExist()
    }

    @Test
    fun aRunOfNightsWithNoShortBreakAndAQuickReturnOfUnderAnHour() {
        sleepTab(
            roster(
                night(0), night(1), night(2),
                // Monday night ends 07:00; Tuesday starts 07:30.
                night(9), shift(10, ShiftSleepKind.DAY, 7 * 60 + 30, 15 * 60 + 30),
            ),
        )
        shown("3 nights in a row from Saturday. Fatigue tends to build by the second and third night.")
        compose.onNodeWithText("A longer break after a run of nights", substring = true).assertDoesNotExist()
        shown("Only less than an hour between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        compose.onNodeWithText("Source: " + EvidenceLibrary.entry("rest-after-nights")!!.shortSource).assertDoesNotExist()
        compose.onNodeWithText("Sources:", substring = true).assertDoesNotExist()
    }

    @Test
    fun theStripAndTheDaySheetSave() {
        sleepTab(ShiftRoster())
        shown("My shifts")
        shown("Add your next shifts, or import them from your calendar in one tap.")
        // Today first, with "Today" for screen readers; every tile says what it holds.
        compose.onNodeWithContentDescription("Today, Sat, Dec 5, Off").performScrollTo().performClick()
        compose.waitForIdle()
        inSheet("Saturday, December 5").assertExists()
        // "Off" is the day's state; Night brings the planner's default times.
        inSheet("Off").assertIsSelected()
        inSheet("Night").performClick()
        inSheet("7:00 PM").assertExists()
        inSheet("7:00 AM").assertExists()
        inSheet("next day").assertExists()
        inSheet("Save").assertIsEnabled().performClick()
        compose.waitForIdle()
        assertEquals(listOf(today to RosterShift(today, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)), saves)
    }

    @Test
    fun aSavedDayOpensWithItsTimesAndOffRemovesIt() {
        sleepTab(roster(shift(1, ShiftSleepKind.DAY, 6 * 60 + 30, 18 * 60 + 30)))
        compose.onNodeWithContentDescription("Sun, Dec 6, Day, 6:30 AM to 6:30 PM").performScrollTo().performClick()
        compose.waitForIdle()
        inSheet("6:30 AM").assertExists()
        // Another kind takes the planner's defaults; back to Day brings the saved times.
        inSheet("Evening").performClick()
        inSheet("3:00 PM").assertExists()
        inSheet("Day").performClick()
        inSheet("6:30 AM").assertExists()
        inSheet("Off").performClick()
        inSheet("Save").performClick()
        compose.waitForIdle()
        assertEquals(listOf(today.adding(1) to null), saves)
    }

    @Test
    fun theNextShiftLineLoadsThePlanner() {
        val planner = ShiftSleepSettings(ShiftSleepKind.DAY, today.adding(3), 7 * 60, 19 * 60, 30)
        sleepTab(roster(night(1), shift(3, ShiftSleepKind.DAY, 7 * 60, 19 * 60)), saved = planner)
        val line = "Next: Night, Sun 7:00 PM. Sleep 8:00 AM to 3:00 PM, last caffeine 2:00 AM."
        shown(line)
        // The planner kept its own upcoming shift until the line is tapped.
        assertTrue(plannerChanges.isEmpty())
        tap(line)
        compose.waitForIdle()
        val loaded = plannerChanges.last()
        assertEquals(ShiftSleepKind.NIGHT, loaded.kind)
        assertEquals(today.adding(1), loaded.startDay)
        assertEquals(19 * 60, loaded.start)
        assertEquals(7 * 60, loaded.end)
        shown("Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.")
    }

    @Test
    fun thePlannerDefaultsToTheNextScheduledShift() {
        val next = night(1)
        // Never used, or its last shift has ended: the next scheduled shift.
        assertEquals(today.adding(1), initialShiftSleep(null, null, next, now).startDay)
        val old = ShiftSleepSettings(ShiftSleepKind.DAY, today.adding(-2), 7 * 60, 19 * 60, 45, caffeineReminder = true)
        val fromOld = initialShiftSleep(old, null, next, now)
        assertEquals(ShiftSleepKind.NIGHT, fromOld.kind)
        assertEquals(today.adding(1), fromOld.startDay)
        assertEquals(45, fromOld.commute)
        // No schedule: as before.
        assertEquals(ShiftSleepKind.DAY, initialShiftSleep(null, null, null, now).kind)
    }

    @Test
    fun theReminderSwitchSaysWhenNotificationsAreOff() {
        shadowOf(ApplicationProvider.getApplicationContext<Application>()).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val asked = mutableListOf<Boolean>()
        sleepTab(roster(night(1)), onReminders = { asked += it; false })
        tap("Remind me before each shift")
        compose.waitForIdle()
        assertEquals(listOf(true), asked)
        shown("Couldn't set a reminder. Notifications may be turned off.")
        compose.onNodeWithText("Remind me before each shift").assertIsOff()
    }

    @Test
    fun remindersAreScheduledForEveryUpcomingShiftAndCancelled() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        WorkManagerTestInitHelper.initializeTestWorkManager(context)
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        // Today's day shift: its caffeine cut-off (last night) and wind-down have passed.
        val r = roster(shift(0, ShiftSleepKind.DAY, 7 * 60, 19 * 60), night(1), night(2), shift(20, ShiftSleepKind.DAY, 7 * 60, 19 * 60))
        val reminders = rosterReminders(r, 30, now)
        assertEquals(
            // Slots are the day + 1 (slot 0 is yesterday).
            listOf(ReminderKind.ROSTER_CAFFEINE to 2, ReminderKind.ROSTER_WIND_DOWN to 2, ReminderKind.ROSTER_CAFFEINE to 3, ReminderKind.ROSTER_WIND_DOWN to 3),
            reminders.map { it.kind to it.slot },
        )
        // Night on Sunday: caffeine until 02:00 Monday, wind down at 07:30 Monday.
        assertEquals(ZonedDateTime.of(2026, 12, 7, 2, 0, 0, 0, zone), reminders[0].target)
        assertEquals(ZonedDateTime.of(2026, 12, 7, 7, 30, 0, 0, zone), reminders[1].target)

        val scheduler = ReminderScheduler(context) { now }
        val work = WorkManager.getInstance(context)
        fun state(kind: ReminderKind, slot: Int) = work.getWorkInfosForUniqueWork(kind.workName(slot)).get().lastOrNull()?.state
        assertTrue(scheduler.scheduleRosterReminders(reminders))
        assertEquals(WorkInfo.State.ENQUEUED, state(ReminderKind.ROSTER_CAFFEINE, 2))
        assertEquals(WorkInfo.State.ENQUEUED, state(ReminderKind.ROSTER_WIND_DOWN, 3))
        assertNull(state(ReminderKind.ROSTER_CAFFEINE, 1))
        // Rescheduling replaces what the switch set before.
        assertTrue(scheduler.scheduleRosterReminders(reminders.take(2)))
        assertEquals(WorkInfo.State.CANCELLED, state(ReminderKind.ROSTER_CAFFEINE, 3))
        assertEquals(WorkInfo.State.ENQUEUED, state(ReminderKind.ROSTER_CAFFEINE, 2))
        // The planner's own two reminders are separate work.
        assertTrue(work.getWorkInfosForUniqueWork(ReminderKind.SHIFT_CAFFEINE.workName).get().isEmpty())
        scheduler.cancelRosterReminders()
        assertEquals(WorkInfo.State.CANCELLED, state(ReminderKind.ROSTER_CAFFEINE, 2))
        assertEquals(WorkInfo.State.CANCELLED, state(ReminderKind.ROSTER_WIND_DOWN, 2))
        // Without notifications nothing is set.
        shadowOf(context).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertFalse(scheduler.scheduleRosterReminders(reminders))
    }

    @Test
    fun lastNightsShiftKeepsThisMorningsWindDown() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        WorkManagerTestInitHelper.initializeTestWorkManager(context)
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        // 03:00, during the night shift that started yesterday at 19:00.
        val threeAm = ZonedDateTime.of(2026, 12, 5, 3, 0, 0, 0, zone)
        val reminders = rosterReminders(roster(night(-1), night(1)), 30, threeAm)
        // Yesterday's shift (slot 0) still has its wind-down at 07:30 this morning; its caffeine cut-off (02:00) has passed.
        assertEquals(RosterReminderSample(ReminderKind.ROSTER_WIND_DOWN, 0, ZonedDateTime.of(2026, 12, 5, 7, 30, 0, 0, zone)), reminders.first().let { RosterReminderSample(it.kind, it.slot, it.target) })
        assertEquals(listOf(0, 2, 2), reminders.map { it.slot })
        val scheduler = ReminderScheduler(context) { threeAm }
        assertTrue(scheduler.scheduleRosterReminders(reminders))
        val work = WorkManager.getInstance(context)
        assertEquals(WorkInfo.State.ENQUEUED, work.getWorkInfosForUniqueWork(ReminderKind.ROSTER_WIND_DOWN.workName(0)).get().last().state)
        scheduler.cancelRosterReminders()
        assertEquals(WorkInfo.State.CANCELLED, work.getWorkInfosForUniqueWork(ReminderKind.ROSTER_WIND_DOWN.workName(0)).get().last().state)
    }

    private data class RosterReminderSample(val kind: ReminderKind, val slot: Int, val target: ZonedDateTime)

    @Test
    fun shiftTimesKeepTheirClockTimeOnDaylightSavingDays() {
        // Clocks spring forward on 2026-03-08 and fall back on 2026-11-01 in New York.
        for (date in listOf(DayKey(2026, 3, 8), DayKey(2026, 11, 1))) {
            val morning = ZonedDateTime.of(date.date.minusDays(1), java.time.LocalTime.of(9, 0), zone)
            val start = com.burnoutguard.app.timeOfShiftMinute(DayKey(morning.toLocalDate()), 1, 19 * 60, morning)
            assertEquals(java.time.LocalTime.of(19, 0), start.toLocalTime())
            assertEquals(date.date, start.toLocalDate())
            // A night shift's wind-down the next morning (minute 1890 = 07:30 the next day).
            val windDown = com.burnoutguard.app.timeOfShiftMinute(DayKey(morning.toLocalDate()), 0, 1440 + 7 * 60 + 30, morning)
            assertEquals(java.time.LocalTime.of(7, 30), windDown.toLocalTime())
            // The day sheet's night before a DST day: 19:00 to 07:00 still plans to the clock.
            val night = rosterReminders(roster(RosterShift.defaults(DayKey(morning.toLocalDate()), ShiftSleepKind.NIGHT)), 30, morning)
            // Caffeine until 02:00 (which the clocks skip in March, so 03:00), wind down at 07:30.
            assertEquals(if (date.month == 3) listOf(3, 7) else listOf(2, 7), night.map { it.target.hour })
        }
    }

    @Test
    fun aPerShiftReminderUsesThePlannersWordsAndItsOwnId() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        Notifications.post(context, ReminderKind.ROSTER_CAFFEINE, slot = 3)
        Notifications.post(context, ReminderKind.ROSTER_WIND_DOWN, slot = 3)
        val manager = shadowOf(context.getSystemService(NotificationManager::class.java))
        assertEquals("Last call for caffeine", manager.getNotification(103).extras.getString(Notification.EXTRA_TITLE))
        assertEquals("Time to wind down", manager.getNotification(123).extras.getString(Notification.EXTRA_TITLE))
        // Clear of the planner's two single reminders (6 and 7).
        assertNull(manager.getNotification(ReminderKind.SHIFT_CAFFEINE.notificationId))
    }

    @Test
    fun theCheckInPreselectsYesterdaysScheduledShift() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                CheckInFlowScreen(existing = null, canCancel = true, onCancel = {}, scheduledShift = ShiftType.EVENING, onSave = {})
            }
        }
        fun next() = compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("Well").performScrollTo().performClick(); next()
        compose.onNodeWithText("Good").performScrollTo().performClick(); next()
        compose.onNodeWithText("Great").performScrollTo().performClick(); next()
        next()
        compose.onNodeWithText("Did you work a shift yesterday?").assertExists()
        compose.onNodeWithText("Evening shift").performScrollTo().assertIsSelected()
        // It can be changed.
        compose.onNodeWithText("Night shift").performScrollTo().performClick().assertIsSelected()
        compose.onNodeWithText("Next").assertIsEnabled()
    }

    @Test
    fun aDayOffIsNotPreselected() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                CheckInFlowScreen(existing = null, canCancel = true, onCancel = {}, scheduledShift = ShiftType.OFF, onSave = {})
            }
        }
        fun next() = compose.onNodeWithText("Next").performClick()
        compose.onNodeWithText("Well").performScrollTo().performClick(); next()
        compose.onNodeWithText("Good").performScrollTo().performClick(); next()
        compose.onNodeWithText("Great").performScrollTo().performClick(); next()
        next()
        compose.onNodeWithText("Next").assertIsNotEnabled()
    }

    /** One test, because each DataStore is a single instance for the whole test run. */
    @Test
    fun theRosterIsSavedPreselectsExportedAndDeleted() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val realToday = DayKey(java.time.LocalDate.now())
        val viewModel = AppViewModel(app.container, clock = { realToday })
        val repo = app.container.shiftRosterRepository
        viewModel.saveRosterShift(realToday.adding(-1), RosterShift.defaults(realToday.adding(-1), ShiftSleepKind.NIGHT))
        viewModel.saveRosterShift(realToday.adding(2), RosterShift.defaults(realToday.adding(2), ShiftSleepKind.DAY))
        await { repo.current().takeIf { it.shifts.size == 2 } }
        await { viewModel.yesterdaysScheduledShift.value }
        assertEquals(ShiftType.NIGHT, viewModel.yesterdaysScheduledShift.value)
        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(myShifts = repo.current()) })
        val shifts = export.getJSONObject("myShifts").getJSONArray("shifts")
        assertEquals(realToday.adding(2).toString(), shifts.getJSONObject(1).getString("date"))
        assertEquals("day", shifts.getJSONObject(1).getString("kind"))
        runBlocking { app.container.settingsRepository.setSnapshotSkipped(true) }
        viewModel.deleteAllData().settle()
        await { if (runBlocking { repo.current() }.isEmpty) Unit else null }
        assertFalse(runBlocking { app.container.checkInRepository.exportJson(myShifts = repo.current()) }.contains("myShifts"))
        // Delete also offers the free snapshot again.
        await { if (runBlocking { app.container.settingsRepository.current() }.snapshotSkipped) null else Unit }
    }

    @Test
    fun theRosterAndTheEntriesStayOutOfBackups() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        // The DataStore files live under files/, which every backup rule leaves out.
        for (rules in listOf(R.xml.data_extraction_rules, R.xml.full_backup_content)) {
            val parser = context.resources.getXml(rules)
            val excluded = mutableListOf<String>()
            while (parser.next() != org.xmlpull.v1.XmlPullParser.END_DOCUMENT) {
                if (parser.eventType == org.xmlpull.v1.XmlPullParser.START_TAG && parser.name == "exclude" &&
                    parser.getAttributeValue(null, "path") == "."
                ) {
                    excluded += parser.getAttributeValue(null, "domain")
                }
            }
            assertTrue(excluded.contains("file"))
        }
    }

    private fun <T : Any> await(read: suspend () -> T?): T {
        repeat(1200) { // up to 30 s: CI runners are slower than local machines
            shadowOf(Looper.getMainLooper()).idle()
            runBlocking { read() }?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }
}
