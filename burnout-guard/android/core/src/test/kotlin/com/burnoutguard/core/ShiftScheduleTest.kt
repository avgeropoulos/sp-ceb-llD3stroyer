package com.burnoutguard.core

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** My shifts and Three good things (docs/NURSE-SHIFTS.md): wording, the roster and the entries. */
class ShiftScheduleTest {
    private val today = DayKey(2026, 12, 5)
    private fun n(day: Int) = ScheduledShift(day, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)
    private val names = listOf("Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri")

    @Test
    fun alertWording() {
        assertEquals(
            "4 nights in a row from Monday. Fatigue tends to build by the second and third night.",
            ShiftSchedule.nightRunText(4, "Monday", null),
        )
        // 55 hours is not short.
        assertEquals(
            "3 nights in a row from Monday. Fatigue tends to build by the second and third night.",
            ShiftSchedule.nightRunText(3, "Monday", 55 * 60),
        )
        assertEquals(
            "3 nights in a row from Tuesday. Fatigue tends to build by the second and third night. Only 54 hours off after. A longer break after a run of nights went with less exhaustion.",
            ShiftSchedule.nightRunText(3, "Tuesday", 55 * 60 - 1),
        )
        assertEquals(
            "Only 1 hour between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.",
            ShiftSchedule.quickReturnText(119, "Monday", "Tuesday"),
        )
        assertEquals(
            "Only less than an hour between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.",
            ShiftSchedule.quickReturnText(59, "Monday", "Tuesday"),
        )
        assertEquals(
            "Wednesday's shift starts before the one before it ends. Check the times.",
            ShiftSchedule.overlapText("Wednesday"),
        )
    }

    @Test
    fun alertsFromASchedule() {
        val result = ShiftSchedule.schedule(
            listOf(
                n(0), n(1), n(2),
                ScheduledShift(4, ShiftSleepKind.DAY, 7 * 60, 19 * 60),
                ScheduledShift(6, ShiftSleepKind.EVENING, 15 * 60, 23 * 60 + 30),
                ScheduledShift(7, ShiftSleepKind.DAY, 7 * 60, 15 * 60),
                n(9), ScheduledShift(10, ShiftSleepKind.DAY, 6 * 60, 14 * 60),
            ),
        )
        val alerts = ShiftSchedule.alerts(result) { names[it % 7] }
        assertEquals(listOf(ShiftAlert.Kind.NIGHT_RUN, ShiftAlert.Kind.QUICK_RETURN, ShiftAlert.Kind.OVERLAP), alerts.map { it.kind })
        assertEquals(
            "3 nights in a row from Sat. Fatigue tends to build by the second and third night. Only 24 hours off after. A longer break after a run of nights went with less exhaustion.",
            alerts[0].text,
        )
        assertEquals(listOf("night-run-fatigue", "rest-after-nights"), alerts[0].evidenceIds)
        assertEquals("Only 7 hours between Fri and Sat shifts. Short gaps between shifts are linked with shorter sleep and fatigue.", alerts[1].text)
        assertEquals(listOf("quick-returns"), alerts[1].evidenceIds)
        assertEquals("Tue's shift starts before the one before it ends. Check the times.", alerts[2].text)
        assertEquals(emptyList<String>(), alerts[2].evidenceIds)
        // A long enough break: only the run's own source.
        val long = ShiftSchedule.schedule(listOf(n(0), n(1), n(2), ScheduledShift(6, ShiftSleepKind.DAY, 7 * 60, 19 * 60)))
        assertEquals(listOf("night-run-fatigue"), ShiftSchedule.alerts(long) { names[it] }.single().evidenceIds)
    }

    @Test
    fun shiftsThePlannerRejectsAreLeftOut() {
        val result = ShiftSchedule.schedule(listOf(ScheduledShift(0, ShiftSleepKind.DAY, 9 * 60, 12 * 60), n(1)))
        assertEquals(listOf(1), result.shifts.map { it.shift.day })
    }

    @Test
    fun theRosterIsKeyedByDate() {
        val night = RosterShift.defaults(today, ShiftSleepKind.NIGHT)
        assertEquals(RosterShift(today, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60), night)
        var roster = ShiftRoster()
            .setting(today.adding(-3), RosterShift.defaults(today.adding(-3), ShiftSleepKind.DAY))
            .setting(today.adding(-1), RosterShift.defaults(today.adding(-1), ShiftSleepKind.EVENING))
            .setting(today.adding(2), night)
        // Saved on the date given, one per date.
        assertEquals(today.adding(2), roster.on(today.adding(2))!!.date)
        roster = roster.setting(today.adding(2), RosterShift.defaults(today, ShiftSleepKind.DAY))
        assertEquals(ShiftSleepKind.DAY, roster.on(today.adding(2))!!.kind)
        assertEquals(3, roster.shifts.size)
        // "Off" clears the date.
        assertNull(roster.setting(today.adding(2), null).on(today.adding(2)))
        // Loading keeps yesterday (for the check-in) but not before; the strip shows today on.
        val loaded = roster.loaded(today)
        assertEquals(listOf(today.adding(-1), today.adding(2)), loaded.shifts.map { it.date })
        assertEquals(listOf(today.adding(2)), loaded.upcoming(today).map { it.date })
        assertEquals(ShiftType.EVENING, loaded.checkInShift(today))
        assertNull(ShiftRoster().checkInShift(today))
        // Day offsets within the 14 days, with the planner's commute.
        val far = loaded.setting(today.adding(14), night)
        assertEquals(listOf(ScheduledShift(2, ShiftSleepKind.DAY, 7 * 60, 19 * 60, 45)), far.scheduled(today, 45))
        assertEquals(14, ShiftRoster.stripDays(today).size)
    }

    @Test
    fun theRosterRoundTripsAndIsExported() {
        val roster = ShiftRoster(listOf(RosterShift(today, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60 + 30)), remindBeforeEachShift = true)
        assertEquals(roster, ShiftRoster.decode(roster.encode()))
        assertEquals(ShiftRoster(), ShiftRoster.decode("not json"))
        assertEquals(ShiftRoster(), ShiftRoster.decode(null))
        val json = JSONObject(DataExport.toJson(StoredData(myShifts = roster)))
        val exported = json.getJSONObject("myShifts")
        assertTrue(exported.getBoolean("remindBeforeEachShift"))
        val shift = exported.getJSONArray("shifts").getJSONObject(0)
        assertEquals("2026-12-05", shift.getString("date"))
        assertEquals("night", shift.getString("kind"))
        assertEquals(450, shift.getInt("end"))
        assertFalse(DataExport.toJson(StoredData()).contains("myShifts"))
    }
}

class ThreeGoodThingsTest {
    private val today = DayKey(2026, 12, 5)

    @Test
    fun savingReplacesTheDateAndCounts() {
        var record = GoodThingsRecord()
        assertFalse(record.isDone(today))
        assertFalse(ThreeGoodThings.canSave(listOf(GoodThing(" "), GoodThing(""), GoodThing(""))))
        assertTrue(ThreeGoodThings.canSave(listOf(GoodThing(""), GoodThing("", "why"), GoodThing(""))))
        record = record.saving(today, listOf(GoodThing(" A colleague helped me ", "We were short"), GoodThing(""), GoodThing("x".repeat(250))))
        assertTrue(record.isDone(today))
        assertEquals(listOf(GoodThing("A colleague helped me", "We were short"), GoodThing("x".repeat(200))), record.entry(today)!!.items)
        record = record.saving(today.adding(-29), listOf(GoodThing("a"))).saving(today.adding(-30), listOf(GoodThing("b")))
        assertEquals(3, record.count(today))
        assertEquals(listOf(today, today.adding(-29)), record.recent(today).map { it.date })
        // Editing replaces the entry; clearing every field removes it.
        record = record.saving(today, listOf(GoodThing("one")))
        assertEquals(2, record.count(today))
        assertFalse(record.saving(today, listOf(GoodThing(""))).isDone(today))
    }

    @Test
    fun theTodayRowAndTheFields() {
        assertFalse(ThreeGoodThings.showsTodayRow(17, done = false))
        assertTrue(ThreeGoodThings.showsTodayRow(18, done = false))
        assertFalse(ThreeGoodThings.showsTodayRow(21, done = true))
        assertEquals(List(3) { GoodThing("") }, ThreeGoodThings.editableItems(null))
        assertEquals(1, ThreeGoodThings.firstEmptyIndex(listOf(GoodThing("a"), GoodThing(""), GoodThing("c"))))
        assertNull(ThreeGoodThings.firstEmptyIndex(listOf(GoodThing("a"), GoodThing("b"), GoodThing("c"))))
    }

    @Test
    fun theRecordRoundTripsAndIsExported() {
        val record = GoodThingsRecord(listOf(GoodThingsEntry(today, listOf(GoodThing("I took a real break", "")))), reminderEnabled = true, reminderHour = 20, reminderMinute = 30)
        assertEquals(record, GoodThingsRecord.decode(record.encode()))
        assertEquals(GoodThingsRecord(), GoodThingsRecord.decode("{"))
        val exported = JSONObject(DataExport.toJson(StoredData(goodThings = record))).getJSONObject("threeGoodThings")
        assertEquals("20:30", exported.getString("reminderTime"))
        val entry = exported.getJSONArray("entries").getJSONObject(0)
        assertEquals("2026-12-05", entry.getString("date"))
        assertEquals("I took a real break", entry.getJSONArray("items").getJSONObject(0).getString("what"))
        assertFalse(DataExport.toJson(StoredData()).contains("threeGoodThings"))
    }
}
