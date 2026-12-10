package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Looper
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.calendar.CalendarReader
import com.burnoutguard.app.calendar.PhoneCalendar
import com.burnoutguard.app.calendar.ShiftCalendarShare
import com.burnoutguard.app.ui.screens.CALENDAR_PREVIEW_TAG
import com.burnoutguard.app.ui.screens.CalendarImportScreen
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.MilestonesCard
import com.burnoutguard.app.ui.screens.MyShiftsCard
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.tickedCalendars
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CalendarEvent
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Milestone
import com.burnoutguard.core.MilestoneStats
import com.burnoutguard.core.Milestones
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.TrendAnalyzer
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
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

/** Import from your calendar, add to your calendar, and milestones (docs/NURSE-CALENDAR.md). */
@RunWith(AndroidJUnit4::class)
class NurseCalendarTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val zone = ZoneId.of("America/New_York")
    /** Monday, Dec 7, late morning. */
    private val now = ZonedDateTime.of(2026, 12, 7, 10, 0, 0, 0, zone)
    private val today = DayKey(2026, 12, 7)
    private val app get() = ApplicationProvider.getApplicationContext<Context>() as Application

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private class FakeReader(
        private val calendars: List<PhoneCalendar>,
        private val events: Map<Long, List<CalendarEvent>>,
    ) : CalendarReader {
        val asked = mutableListOf<Set<Long>>()
        override fun calendars() = calendars
        override fun events(calendarIds: Set<Long>, from: LocalDate, days: Int, zone: ZoneId): List<CalendarEvent> {
            asked += calendarIds
            return calendarIds.flatMap { events[it].orEmpty() }
        }
    }

    private fun ev(title: String, start: String, end: String, allDay: Boolean = false) =
        CalendarEvent(title, LocalDateTime.parse(start), LocalDateTime.parse(end), allDay)

    private val reader = FakeReader(
        listOf(PhoneCalendar(1, "Work roster"), PhoneCalendar(2, "Family")),
        mapOf(
            1L to listOf(
                ev("Night 7p-7a", "2026-12-08T19:00", "2026-12-09T07:00"),
                ev("Day", "2026-12-10T07:00", "2026-12-10T19:30"),
                ev("Staff meeting", "2026-12-08T09:00", "2026-12-08T10:00"),
                ev("Vacation", "2026-12-09T00:00", "2026-12-10T00:00", allDay = true),
                ev("Taken", "2026-12-11T07:00", "2026-12-11T19:00"),
                ev("Next month", "2027-01-15T07:00", "2027-01-15T19:00"),
            ),
            2L to listOf(
                ev("Double", "2026-12-12T07:00", "2026-12-13T00:00"),
                ev("Second", "2026-12-10T15:00", "2026-12-10T23:00"),
            ),
        ),
    )

    /** Dec 11 already has a shift. */
    private val existing = ShiftRoster().setting(today.adding(4), RosterShift.defaults(today.adding(4), ShiftSleepKind.DAY))

    private fun inPreview(text: String) = compose.onNode(hasText(text) and hasAnyAncestor(hasTestTag(CALENDAR_PREVIEW_TAG)))

    private fun importScreen(chosen: Set<Long>? = null, onChoose: (Set<Long>) -> Unit = {}, onAdd: (List<RosterShift>) -> Unit = {}) =
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                CalendarImportScreen(
                    roster = existing, chosenCalendars = chosen, onChooseCalendars = onChoose, onAdd = onAdd, onBack = {},
                    now = now, reader = reader, io = Dispatchers.Unconfined,
                )
            }
        }

    @Test
    fun refusedAccessSaysHowToTurnItOn() {
        shadowOf(app).denyPermissions(Manifest.permission.READ_CALENDAR)
        importScreen()
        compose.waitForIdle()
        // The screen asks as soon as it opens.
        val request = shadowOf(compose.activity).lastRequestedPermission
        assertNotNull(request)
        assertEquals(listOf(Manifest.permission.READ_CALENDAR), request.requestedPermissions.toList())
        compose.onNodeWithText("Shiftbloom reads your calendar only to find your shifts. Nothing is sent anywhere.").assertExists()
        compose.runOnIdle {
            compose.activity.onRequestPermissionsResult(request.requestCode, request.requestedPermissions, intArrayOf(PackageManager.PERMISSION_DENIED))
        }
        compose.onNodeWithText("Calendar access is off. You can turn it on in Settings.").assertExists()
        compose.onNodeWithText("Open Settings").performClick()
        val started = shadowOf(compose.activity).nextStartedActivity
        assertEquals(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, started.action)
        assertEquals(Uri.fromParts("package", app.packageName, null), started.data)
        // Nothing was read.
        assertTrue(reader.asked.isEmpty())
    }

    @Test
    fun thePreviewListsShiftsAndSkipsWithReasonsAndAddsTheChosenOnes() {
        shadowOf(app).grantPermissions(Manifest.permission.READ_CALENDAR)
        val added = mutableListOf<List<RosterShift>>()
        importScreen(onAdd = { added += it })
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Found 2 shifts")).fetchSemanticsNodes().isNotEmpty() }
        // Both calendars are read the first time.
        assertEquals(setOf(1L, 2L), reader.asked.last())
        inPreview("Tue, Dec 8: Night, 7:00 PM to 7:00 AM").performScrollTo().assertExists()
        inPreview("Night 7p-7a").assertExists()
        inPreview("Thu, Dec 10: Day, 7:00 AM to 7:30 PM").assertExists()
        // Skipped: every reason but outside the 14 days.
        inPreview("Skipped 5").performScrollTo().performClick()
        for (reason in listOf(
            "Shorter than 4 hours", "All-day event", "Another event that day was used", "You already have a shift that day",
            "Longer than 16 hours",
        )) {
            inPreview(reason).performScrollTo().assertExists()
        }
        inPreview("Next month").assertDoesNotExist()
        // Switch one off and correct the other's kind.
        inPreview("Tue, Dec 8: Night, 7:00 PM to 7:00 AM").performScrollTo().assertIsOn().performClick().assertIsOff()
        compose.onNodeWithText("Add 1 shift").assertIsEnabled()
        compose.onNodeWithContentDescription("Kind, Day. Change").performScrollTo().performClick()
        compose.onNodeWithText("Evening").performClick()
        inPreview("Thu, Dec 10: Evening, 7:00 AM to 7:30 PM").assertExists()
        compose.onNodeWithText("Add 1 shift").performScrollTo().performClick()
        assertEquals(listOf(listOf(RosterShift(today.adding(3), ShiftSleepKind.EVENING, 7 * 60, 19 * 60 + 30))), added)
        compose.onNodeWithText("Added 1 shift.").assertExists()
    }

    @Test
    fun noShiftSwitchedOnMeansNothingToAdd() {
        shadowOf(app).grantPermissions(Manifest.permission.READ_CALENDAR)
        importScreen(chosen = setOf(1L))
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Found 2 shifts")).fetchSemanticsNodes().isNotEmpty() }
        inPreview("Tue, Dec 8: Night, 7:00 PM to 7:00 AM").performScrollTo().performClick()
        inPreview("Thu, Dec 10: Day, 7:00 AM to 7:30 PM").performScrollTo().performClick()
        compose.onNodeWithText("Add 0 shifts").assertIsNotEnabled()
    }

    @Test
    fun theCalendarChoiceIsRememberedById() {
        shadowOf(app).grantPermissions(Manifest.permission.READ_CALENDAR)
        val chosen = mutableListOf<Set<Long>>()
        importScreen(chosen = setOf(1L), onChoose = { chosen += it })
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Found 2 shifts")).fetchSemanticsNodes().isNotEmpty() }
        // Only the saved calendar is read: no "Second" on Dec 10, so nothing is skipped as the same day.
        assertEquals(setOf(1L), reader.asked.last())
        compose.onNodeWithText("Calendars to read").performScrollTo()
        compose.onNodeWithText("Work roster").performScrollTo().assertIsOn()
        compose.onNodeWithText("Family").performScrollTo().assertIsOff().performClick()
        assertEquals(listOf(setOf(1L, 2L)), chosen)
        // All ticked the first time, and when none of the saved calendars is left.
        val cals = listOf(PhoneCalendar(1, "A"), PhoneCalendar(2, "B"))
        assertEquals(setOf(1L, 2L), tickedCalendars(cals, null))
        assertEquals(setOf(1L, 2L), tickedCalendars(cals, setOf(9L)))
        assertEquals(setOf(2L), tickedCalendars(cals, setOf(2L, 9L)))
    }

    /** One test, because each DataStore is a single instance for the whole test run. */
    @Test
    fun importedShiftsAreSavedToTheRosterAndMilestonesAreSeenOnce() {
        val container = (app as BurnoutGuardApplication).container
        val realToday = DayKey(LocalDate.now())
        val first = AppViewModel(container, clock = { realToday })
        first.deleteAllData().settle()
        val repo = container.shiftRosterRepository
        val calendars = container.nurseCalendarRepository
        // Saving to the roster, next to a shift already there.
        first.saveRosterShift(realToday.adding(1), RosterShift.defaults(realToday.adding(1), ShiftSleepKind.DAY))
        await { repo.current().takeIf { it.shifts.size == 1 } }
        first.addImportedShifts(
            listOf(
                RosterShift(realToday.adding(2), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60),
                RosterShift(realToday.adding(3), ShiftSleepKind.EVENING, 15 * 60, 23 * 60 + 30),
            ),
        )!!.settle()
        val roster = runBlocking { repo.current() }
        assertEquals(listOf(realToday.adding(1), realToday.adding(2), realToday.adding(3)), roster.shifts.map { it.date })
        assertEquals(ShiftSleepKind.EVENING, roster.shifts.last().kind)
        // The calendar choice is remembered.
        first.setChosenCalendars(setOf(3L, 5L))
        await { runBlocking { calendars.current() }.chosenCalendars?.takeIf { it == setOf(3L, 5L) } }
        // A first check-in, then a later app open shows "New milestone: First check-in" once.
        first.saveCheckIn(sleep = 3, energy = 3, mood = 3, bodySignals = emptySet(), hadDowntime = true, tookLunchBreak = null)
        await { first.milestoneStats.value?.takeIf { it.checkInDates.isNotEmpty() } }
        assertNull(first.newMilestone.value)
        val second = AppViewModel(container, clock = { realToday })
        assertEquals(Milestone.FIRST_CHECK_IN, await { second.newMilestone.value })
        assertEquals(3, await { second.milestoneStats.value }.plannedShifts)
        second.milestoneShown()!!.settle()
        assertEquals(listOf("firstCheckIn"), runBlocking { calendars.current() }.seenMilestones)
        val third = AppViewModel(container, clock = { realToday })
        await { third.milestoneStats.value }
        repeat(10) { shadowOf(Looper.getMainLooper()).idle() }
        assertNull(third.newMilestone.value)
        // Exported while there are any; Delete clears them and the calendar choice.
        val export = JSONObject(runBlocking { container.checkInRepository.exportJson(seenMilestones = calendars.current().seenMilestones) })
        assertEquals("firstCheckIn", export.getJSONArray("seenMilestones").getString(0))
        // A shared copy of the shifts is left in the cache: Delete removes it.
        val shared = java.io.File(app.cacheDir, "shared-shifts/my-shifts.ics").apply { parentFile!!.mkdirs(); writeText("BEGIN:VCALENDAR") }
        third.deleteAllData().settle()
        assertFalse(shared.exists())
        val cleared = runBlocking { calendars.current() }
        assertNull(cleared.chosenCalendars)
        assertTrue(cleared.seenMilestones.isEmpty())
        assertFalse(runBlocking { container.checkInRepository.exportJson(seenMilestones = cleared.seenMilestones) }.contains("seenMilestones"))
    }

    @Test
    fun addToYourCalendarSharesAnIcsFile() {
        val roster = ShiftRoster()
            .setting(today.adding(-1), RosterShift.defaults(today.adding(-1), ShiftSleepKind.DAY))
            .setting(today.adding(1), RosterShift.defaults(today.adding(1), ShiftSleepKind.NIGHT))
        val intent = ShiftCalendarShare.intent(app, roster, 30, now)!!
        assertEquals(Intent.ACTION_SEND, intent.action)
        assertEquals("text/calendar", intent.type)
        assertTrue(intent.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
        @Suppress("DEPRECATION")
        val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)!!
        assertEquals("content", uri.scheme)
        assertEquals("${app.packageName}.shifts", uri.authority)
        assertEquals(uri, intent.clipData!!.getItemAt(0).uri)
        val text = java.io.File(app.cacheDir, "shared-shifts/my-shifts.ics").readText()
        assertTrue(text.startsWith("BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Shiftbloom//My shifts//EN\r\n"))
        // Only today on: tomorrow's night shift, in floating local time.
        assertTrue(text.contains("UID:2026-12-08-shift@nurseburnoutguard\r\n"))
        assertTrue(text.contains("DTSTART:20261208T190000\r\nDTEND:20261209T070000\r\nSUMMARY:Night shift\r\n"))
        assertTrue(Regex("DESCRIPTION:Sleep 8:00\\sAM to 3:00\\sPM\\. Last caffeine 2:00\\sAM\\.").containsMatchIn(text))
        assertFalse(text.contains("2026-12-06-shift"))
        // Nothing to add: no intent.
        assertNull(ShiftCalendarShare.intent(app, ShiftRoster(), 30, now))
    }

    @Test
    fun theMyShiftsRows() {
        var imports = 0
        var exports = 0
        var roster by androidx.compose.runtime.mutableStateOf(ShiftRoster())
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                MyShiftsCard(
                    roster, 30, now, onSaveShift = { _, _ -> }, onSetReminders = { false }, onLoadShift = {}, onOpenSource = {},
                    onImport = { imports++ }, onExport = { exports++ },
                )
            }
        }
        compose.onNodeWithText("One tap each time your roster changes.").assertExists()
        compose.onNodeWithText("Import from your calendar").performClick()
        assertEquals(1, imports)
        // No shift today or later: nothing to add yet.
        compose.onNodeWithText("Add to your calendar").assertIsNotEnabled()
        roster = existing
        compose.onNodeWithText("Add to your calendar").assertIsEnabled().performClick()
        assertEquals(1, exports)
    }

    @Test
    fun theMilestonesCard() {
        val stats = MilestoneStats(
            checkInDates = (0 until 12).map { today.adding(-it) }, mapScores = listOf(60.0, 58.4), goodThings = 12,
            sessionDays = 10, plannedShifts = 10, hardShifts = 1,
        )
        val result = Milestones.milestones(stats)
        // 8 reached: first check-in, 7 check-ins, 7 in a row, burnout map, 10 good things, 10 recovery days, 10 shifts planned, took a moment.
        assertEquals(8, result.reached.size)
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { MilestonesCard(result, seen = listOf("firstCheckIn", "checkIns7")) } }
        compose.onNodeWithText("Milestones").assertExists()
        compose.onNodeWithText("Next: 30 check-ins (12 of 30)").assertExists()
        // Newest first, up to 6: the two seen first are behind "See all".
        compose.onNodeWithContentDescription("Took a moment. You looked after yourself after a hard shift.").assertExists()
        compose.onNodeWithText("You looked after yourself after a hard shift.").assertExists()
        compose.onNodeWithContentDescription("First check-in. You started. That's the hardest part.").assertDoesNotExist()
        compose.onNodeWithText("See all").performClick()
        compose.onNodeWithContentDescription("First check-in. You started. That's the hardest part.").assertExists()
        compose.onNodeWithText("See fewer").assertExists()
    }

    @Test
    fun theMilestonesCardSitsUnderYourMonth() {
        val result = Milestones.milestones(MilestoneStats(checkInDates = listOf(today)))
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                InsightsTabScreen(
                    page = InsightsPage.TRENDS, onPage = {}, onOpenSettings = {}, checkIns = emptyList(), today = today,
                    report = TrendAnalyzer.report(emptyList(), today), weekReview = null, onOpenWeekReview = {},
                    outlook = Outlook.NeedMoreData(0, 14, 14), savedField = "Nursing", onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
                    milestones = result,
                )
            }
        }
        compose.onNodeWithText("Milestones").assertExists()
        compose.onNodeWithText("Next: 7 check-ins (1 of 7)").assertExists()
    }

    @Test
    fun todaysNewMilestoneRowShowsOnceAndOpensInsights() {
        var shown = 0
        var opened = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    hour = 10, nurse = true, newMilestone = Milestone.CHECK_INS_7,
                    onOpenMilestone = { opened++ }, onMilestoneShown = { shown++ },
                )
            }
        }
        compose.onNodeWithText("New milestone: 7 check-ins").performScrollTo().assertExists()
        compose.onNodeWithContentDescription("New milestone: 7 check-ins. Open Insights").performClick()
        compose.waitForIdle()
        assertEquals(1, shown)
        assertEquals(1, opened)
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
