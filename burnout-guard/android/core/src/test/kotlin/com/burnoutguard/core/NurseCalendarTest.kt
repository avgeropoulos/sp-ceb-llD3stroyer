package com.burnoutguard.core

import java.io.File
import java.time.Instant
import java.time.LocalDateTime
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Replays evidence/golden/nurse_calendar_cases.json, written by the Python reference
 * (tools/nurse_calendar_engine.py --write-golden). The iOS tests replay the same file.
 */
class NurseCalendarGoldenTest {
    private val golden = JSONObject(File(System.getProperty("nurseCalendarGolden")).readText())

    private fun day(s: String) = DayKey.parse(s)!!

    private fun strings(a: JSONArray) = (0 until a.length()).map { a.getString(it) }

    @Test
    fun importMatchesTheReference() {
        val cases = golden.getJSONArray("importCases")
        assertEquals(6, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val events = c.getJSONArray("events").let { a ->
                (0 until a.length()).map { j ->
                    val e = a.getJSONObject(j)
                    CalendarEvent(
                        e.getString("title"), LocalDateTime.parse(e.getString("start")), LocalDateTime.parse(e.getString("end")),
                        e.getBoolean("allDay"),
                    )
                }
            }
            val got = NurseCalendar.importEvents(events, strings(c.getJSONArray("existingDates")).map(::day).toSet(), day(c.getString("today")))
            val expected = c.getJSONObject("expected")
            val shifts = expected.getJSONArray("shifts")
            assertEquals("$name shifts", shifts.length(), got.shifts.size)
            for (j in 0 until shifts.length()) {
                val s = shifts.getJSONObject(j)
                val g = got.shifts[j]
                assertEquals("$name shift $j date", s.getString("date"), g.date.toString())
                assertEquals("$name shift $j kind", s.getString("kind"), g.kind.id)
                assertEquals("$name shift $j start", s.getInt("start"), g.start)
                assertEquals("$name shift $j end", s.getInt("end"), g.end)
            }
            val skipped = expected.getJSONArray("skipped")
            assertEquals(
                "$name skipped",
                (0 until skipped.length()).map { skipped.getJSONObject(it).let { s -> s.getString("title") to s.getString("reason") } },
                got.skipped.map { it.title to it.reason.id },
            )
        }
    }

    @Test
    fun milestonesMatchTheReference() {
        val cases = golden.getJSONArray("milestoneCases")
        assertEquals(9, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val s = c.getJSONObject("stats")
            val scores = s.getJSONArray("mapScores")
            val stats = MilestoneStats(
                checkInDates = strings(s.getJSONArray("checkInDates")).map(::day),
                mapScores = (0 until scores.length()).map { scores.getDouble(it) },
                goodThings = s.getInt("goodThings"),
                sessionDays = s.getInt("sessionDays"),
                plannedShifts = s.getInt("plannedShifts"),
                hardShifts = s.getInt("hardShifts"),
            )
            val got = Milestones.milestones(stats)
            val e = c.getJSONObject("expected")
            assertEquals("$name reached", strings(e.getJSONArray("reached")), got.reached.map { it.id })
            assertEquals("$name next", if (e.isNull("next")) null else e.getString("next"), got.next?.id)
            val v = e.getJSONObject("values")
            for (metric in MilestoneMetric.entries) {
                val key = when (metric) {
                    MilestoneMetric.CHECK_INS -> "checkIns"
                    MilestoneMetric.BEST_STREAK -> "bestStreak"
                    MilestoneMetric.MAP_RESULTS -> "mapResults"
                    MilestoneMetric.MAP_DROP -> "mapDrop"
                    MilestoneMetric.GOOD_THINGS -> "goodThings"
                    MilestoneMetric.SESSION_DAYS -> "sessionDays"
                    MilestoneMetric.PLANNED_SHIFTS -> "plannedShifts"
                    MilestoneMetric.HARD_SHIFTS -> "hardShifts"
                }
                assertEquals("$name $key", v.getInt(key), got.values.of(metric))
            }
            assertEquals(8, v.length())
        }
    }
}

class NurseCalendarImportTest {
    private val today = DayKey(2026, 12, 7)

    private fun at(s: String) = LocalDateTime.parse(s)

    @Test
    fun theKindComesFromTheStartTime() {
        assertEquals(ShiftSleepKind.NIGHT, NurseCalendar.kindForStart(3 * 60 + 59))
        assertEquals(ShiftSleepKind.DAY, NurseCalendar.kindForStart(4 * 60))
        assertEquals(ShiftSleepKind.DAY, NurseCalendar.kindForStart(10 * 60 + 59))
        assertEquals(ShiftSleepKind.EVENING, NurseCalendar.kindForStart(11 * 60))
        assertEquals(ShiftSleepKind.EVENING, NurseCalendar.kindForStart(17 * 60 + 59))
        assertEquals(ShiftSleepKind.NIGHT, NurseCalendar.kindForStart(18 * 60))
    }

    @Test
    fun exactly4And16HoursAreShiftsAndTitlesAreKeptForThePreviewOnly() {
        val got = NurseCalendar.importEvents(
            listOf(
                CalendarEvent("Short", at("2026-12-08T07:00"), at("2026-12-08T11:00")),
                CalendarEvent("Long", at("2026-12-09T07:00"), at("2026-12-09T23:00")),
                CalendarEvent("Too long", at("2026-12-10T07:00"), at("2026-12-10T23:01")),
            ),
            emptySet(), today,
        )
        assertEquals(listOf("Short", "Long"), got.shifts.map { it.title })
        assertEquals(RosterShift(DayKey(2026, 12, 8), ShiftSleepKind.DAY, 7 * 60, 11 * 60), got.shifts[0].rosterShift())
        // The kind picker's correction.
        assertEquals(ShiftSleepKind.EVENING, got.shifts[1].rosterShift(ShiftSleepKind.EVENING).kind)
        assertEquals(listOf(ImportSkipReason.TOO_LONG), got.skipped.map { it.reason })
    }

    @Test
    fun eventsOutsideTheRangeAreNotListed() {
        val got = NurseCalendar.importEvents(
            listOf(
                CalendarEvent("Yesterday", at("2026-12-06T07:00"), at("2026-12-06T19:00")),
                CalendarEvent("Vacation", at("2026-12-08T00:00"), at("2026-12-09T00:00"), allDay = true),
            ),
            emptySet(), today,
        )
        assertEquals(2, got.skipped.size)
        assertEquals(listOf(SkippedEvent("Vacation", ImportSkipReason.ALL_DAY)), got.listedSkipped)
    }

    @Test
    fun addingToTheRosterKeepsOnePerDate() {
        val existing = ShiftRoster().setting(today, RosterShift.defaults(today, ShiftSleepKind.DAY))
        val added = NurseCalendar.adding(existing, listOf(RosterShift.defaults(today.adding(1), ShiftSleepKind.NIGHT)))
        assertEquals(listOf(today, today.adding(1)), added.shifts.map { it.date })
        assertEquals(ImportSkipReason.SAME_DAY, ImportSkipReason.fromId("sameDay"))
    }
}

class ShiftCalendarFileTest {
    private val today = DayKey(2026, 12, 7)
    private val now = Instant.parse("2026-12-07T15:04:05Z")

    @Test
    fun aNightShiftIsWrittenInFloatingLocalTime() {
        val night = RosterShift(DayKey(2026, 12, 8), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)
        val text = ShiftCalendarFile.write(listOf(night), commute = 30, now = now)
        val expected = listOf(
            "BEGIN:VCALENDAR",
            "VERSION:2.0",
            "PRODID:-//Shiftbloom//My shifts//EN",
            "CALSCALE:GREGORIAN",
            "METHOD:PUBLISH",
            "BEGIN:VEVENT",
            "UID:2026-12-08-shift@nurseburnoutguard",
            "DTSTAMP:20261207T150405Z",
            "DTSTART:20261208T190000",
            "DTEND:20261209T070000",
            "SUMMARY:Night shift",
            // Home 07:30, settled at 08:00, up at 15:00; caffeine until 02:00.
            "DESCRIPTION:Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.",
            "TRANSP:OPAQUE",
            "END:VEVENT",
            "END:VCALENDAR",
        ).joinToString("") { "$it\r\n" }
        assertEquals(expected, text)
        // Every line ends in CRLF; no bare LF.
        assertFalse(text.replace("\r\n", "").contains('\n'))
    }

    @Test
    fun titlesDescriptionsAndUids() {
        assertEquals("Day shift", ShiftCalendarFile.title(ShiftSleepKind.DAY))
        assertEquals("Evening shift", ShiftCalendarFile.title(ShiftSleepKind.EVENING))
        assertEquals("2026-12-10-shift@nurseburnoutguard", ShiftCalendarFile.uid(DayKey(2026, 12, 10)))
        // A day shift: sleep the night before.
        val day = RosterShift(DayKey(2026, 12, 10), ShiftSleepKind.DAY, 7 * 60, 19 * 60)
        assertEquals("Sleep 10:30 PM to 5:30 AM. Last caffeine 4:30 PM.", ShiftCalendarFile.description(day, 30) { ShiftCalendarFile.clock12(it) })
        val text = ShiftCalendarFile.write(listOf(day), 30, now) { m -> String.format("%02d:%02d", Math.floorMod(m, 1440) / 60, Math.floorMod(m, 60)) }
        assertTrue(text.contains("DTSTART:20261210T070000\r\nDTEND:20261210T190000\r\n"))
        assertNull(ShiftCalendarFile.description(RosterShift(DayKey(2026, 12, 10), ShiftSleepKind.DAY, 7 * 60, 8 * 60), 30) { "" })
        assertEquals("12:00 AM", ShiftCalendarFile.clock12(0))
        assertEquals("12:30 PM", ShiftCalendarFile.clock12(12 * 60 + 30))
        assertEquals("11:59 PM", ShiftCalendarFile.clock12(-1))
    }

    @Test
    fun onlyTheStripsShiftsAreWritten() {
        val roster = listOf(-1, 0, 13, 14).fold(ShiftRoster()) { r, d -> r.setting(today.adding(d), RosterShift.defaults(today.adding(d), ShiftSleepKind.DAY)) }
        assertEquals(listOf(today, today.adding(13)), ShiftCalendarFile.shifts(roster, today).map { it.date })
        assertEquals("BEGIN:VCALENDAR\r\nVERSION:2.0\r\n", ShiftCalendarFile.write(emptyList(), 30, now).take(30))
    }

    @Test
    fun textIsEscaped() {
        assertEquals("a\\\\b\\;c\\,d\\ne\\nf", ShiftCalendarFile.escape("a\\b;c,d\ne\r\nf"))
    }

    @Test
    fun longLinesFoldAt75OctetsWithoutSplittingACharacter() {
        val line = "DESCRIPTION:" + "x".repeat(200)
        val folded = ShiftCalendarFile.fold(line)
        val parts = folded.split("\r\n")
        assertTrue(parts.all { it.toByteArray(Charsets.UTF_8).size <= 75 })
        assertEquals(75, parts[0].length)
        assertTrue(parts.drop(1).all { it.startsWith(" ") })
        assertEquals(line, parts.first() + parts.drop(1).joinToString("") { it.substring(1) })
        // Multi-byte characters (a narrow no-break space and an emoji) stay whole.
        val wide = "DESCRIPTION:" + "Sleep 8:00 AM 😴 ".repeat(10)
        val wideParts = ShiftCalendarFile.fold(wide).split("\r\n")
        assertTrue(wideParts.all { it.toByteArray(Charsets.UTF_8).size <= 75 })
        assertEquals(wide, wideParts.first() + wideParts.drop(1).joinToString("") { it.substring(1) })
        // A short line is left alone.
        assertEquals("SUMMARY:Day shift", ShiftCalendarFile.fold("SUMMARY:Day shift"))
    }
}

class MilestonesTest {
    private val start = DayKey(2026, 11, 1)

    private fun run(n: Int, from: DayKey = start) = (0 until n).map { from.adding(it) }

    @Test
    fun badgesAndLinesAreTheSpecs() {
        assertEquals(14, Milestone.entries.size)
        assertEquals("First check-in", Milestone.FIRST_CHECK_IN.badge)
        assertEquals("You started. That's the hardest part.", Milestone.FIRST_CHECK_IN.line)
        assertEquals("7 check-ins in a row", Milestone.STREAK_7.badge)
        assertEquals("30 check-ins in a row", Milestone.STREAK_30.badge)
        assertEquals("streak7", Milestone.STREAK_7.id)
        assertEquals("A month in a row. Impressive.", Milestone.STREAK_30.line)
        assertEquals("Map score down 10", Milestone.MAP_DOWN_10.badge)
        assertEquals("Your map score came down 10 points.", Milestone.MAP_DOWN_10.line)
        assertEquals("10 recovery days", Milestone.SESSIONS_10.badge)
        assertEquals("Took a moment", Milestone.HARD_SHIFT_CARE.badge)
        assertEquals("You looked after yourself after a hard shift.", Milestone.HARD_SHIFT_CARE.line)
        // No em dashes anywhere.
        assertTrue(Milestone.entries.none { '—' in it.badge || '—' in it.line })
        assertEquals(Milestone.CHECK_INS_30, Milestone.fromId("checkIns30"))
    }

    @Test
    fun theNextLine() {
        val result = Milestones.milestones(MilestoneStats(checkInDates = run(5) + run(7, start.adding(10))))
        assertEquals(Milestone.CHECK_INS_30, result.next)
        assertEquals("Next: 30 check-ins (12 of 30)", Milestones.nextText(result))
        assertEquals(0.4f, result.progress(Milestone.CHECK_INS_30), 0.0001f)
        // A map score goal counts points down.
        val map = Milestones.milestones(MilestoneStats(checkInDates = run(120), mapScores = listOf(60.0, 58.4), goodThings = 50, sessionDays = 10, plannedShifts = 10))
        assertEquals(Milestone.MAP_DOWN_5, map.next)
        assertEquals("Next: Map score down 5 (Down 2 of 5 points)", Milestones.nextText(map))
        // Nothing yet.
        assertEquals("Next: First check-in (0 of 1)", Milestones.nextText(Milestones.milestones(MilestoneStats())))
        assertEquals("New milestone: 7 check-ins", Milestones.newMilestoneText(Milestone.CHECK_INS_7))
    }

    @Test
    fun aHardShiftIsNeverTheNextGoal() {
        val all = MilestoneStats(
            checkInDates = run(120), mapScores = listOf(70.0, 50.0), goodThings = 50, sessionDays = 10, plannedShifts = 10,
        )
        val result = Milestones.milestones(all)
        assertFalse(Milestone.HARD_SHIFT_CARE in result.reached)
        assertNull(result.next)
        assertNull(Milestones.nextText(result))
    }

    @Test
    fun newestFirstAndSeen() {
        val reached = listOf(Milestone.FIRST_CHECK_IN, Milestone.CHECK_INS_7, Milestone.STREAK_7, Milestone.FIRST_MAP)
        // First check-in seen on its own, then 7 check-ins and 7 days in a row together; the map is new.
        val seen = listOf("firstCheckIn", "checkIns7", "streak7")
        assertEquals(
            listOf(Milestone.FIRST_MAP, Milestone.STREAK_7, Milestone.CHECK_INS_7, Milestone.FIRST_CHECK_IN),
            Milestones.newestFirst(reached, seen),
        )
        assertEquals(listOf(Milestone.FIRST_MAP), Milestones.unseen(reached, seen))
        assertEquals(seen + "firstMap", Milestones.seeing(seen, reached))
        assertEquals(seen + "firstMap", Milestones.seeing(seen + "firstMap", reached))
    }

    @Test
    fun seenMilestonesAreExportedOnlyWhenThereAreAny() {
        assertFalse(DataExport.toJson(StoredData()).contains("seenMilestones"))
        val json = JSONObject(DataExport.toJson(StoredData(seenMilestones = listOf("firstCheckIn", "checkIns7"))))
        assertEquals(listOf("firstCheckIn", "checkIns7"), json.getJSONArray("seenMilestones").let { a -> (0 until a.length()).map { a.getString(it) } })
    }

    @Test
    fun seenBadgesStayReachedWhenACountFalls() {
        // Ten planned shifts were announced; trimming old shifts takes the count back to 4.
        val fewer = Milestones.milestones(MilestoneStats(checkInDates = run(1), plannedShifts = 4))
        assertFalse(Milestone.SHIFTS_PLANNED_10 in fewer.reached)
        val kept = Milestones.keepingSeen(fewer, listOf("firstCheckIn", "shiftsPlanned10"))
        assertEquals(listOf(Milestone.FIRST_CHECK_IN, Milestone.SHIFTS_PLANNED_10), kept.reached)
        assertEquals(Milestone.CHECK_INS_7, kept.next)
        assertEquals(4, kept.values.plannedShifts)
        // Nothing seen: exactly the engine's result.
        assertEquals(fewer, Milestones.keepingSeen(fewer, emptyList()))
    }
}
