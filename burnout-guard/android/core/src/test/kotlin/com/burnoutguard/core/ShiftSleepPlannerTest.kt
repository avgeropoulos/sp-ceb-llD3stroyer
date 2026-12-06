package com.burnoutguard.core

import java.io.File
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Replays evidence/golden/shift_sleep_cases.json, written by the Python reference
 * (tools/shift_sleep_engine.py --write-golden): the same whole minutes in the same
 * order, and every invalid case rejected. The iOS tests replay the same file.
 */
class ShiftSleepPlannerGoldenTest {
    private val golden = JSONObject(File(System.getProperty("shiftSleepGolden")).readText())

    private fun kind(o: JSONObject) = ShiftSleepKind.fromId(o.getString("kind"))!!

    @Test
    fun everyCaseMatchesTheReference() {
        val cases = golden.getJSONArray("cases")
        assertTrue(cases.length() >= 10)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val plan = ShiftSleepPlanner.plan(kind(c), c.getInt("start"), c.getInt("end"), c.getInt("commute"))
            assertNotNull(name, plan)
            val expected = c.getJSONObject("expected")
            assertEquals("$name length", expected.getInt("length"), plan!!.length)
            assertEquals("$name sleepStart", expected.getInt("sleepStart"), plan.sleepStart)
            assertEquals("$name sleepEnd", expected.getInt("sleepEnd"), plan.sleepEnd)
            val items = expected.getJSONArray("items")
            val want = (0 until items.length()).map { items.getJSONObject(it).let { o -> o.getString("id") to o.getInt("minute") } }
            assertEquals(name, want, plan.items.map { it.id.id to it.minute })
        }
    }

    @Test
    fun invalidCasesAreRejected() {
        val cases = golden.getJSONArray("invalidCases")
        assertTrue(cases.length() > 0)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            assertNull(c.getString("name"), ShiftSleepPlanner.plan(kind(c), c.getInt("start"), c.getInt("end"), c.getInt("commute")))
        }
    }

    /** My shifts (docs/NURSE-SHIFTS.md): night runs, quick returns, overlaps and each shift's plan, exactly. */
    @Test
    fun everyScheduleCaseMatchesTheReference() {
        val cases = golden.getJSONArray("scheduleCases")
        assertTrue(cases.length() >= 10)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val input = c.getJSONArray("shifts").let { a ->
                (0 until a.length()).map { a.getJSONObject(it) }.map { o ->
                    ScheduledShift(o.getInt("day"), kind(o), o.getInt("start"), o.getInt("end"), o.getInt("commute"))
                }
            }
            val result = ShiftSchedule.schedule(input)
            val expected = c.getJSONObject("expected")

            val shifts = expected.getJSONArray("shifts")
            assertEquals("$name shifts", shifts.length(), result.shifts.size)
            for (k in 0 until shifts.length()) {
                val want = shifts.getJSONObject(k)
                val got = result.shifts[k]
                assertEquals("$name shift $k", ScheduledShift(want.getInt("day"), kind(want), want.getInt("start"), want.getInt("end"), want.getInt("commute")), got.shift)
                val plan = want.getJSONObject("plan")
                assertEquals("$name shift $k length", plan.getInt("length"), got.plan.length)
                assertEquals("$name shift $k sleepStart", plan.getInt("sleepStart"), got.plan.sleepStart)
                assertEquals("$name shift $k sleepEnd", plan.getInt("sleepEnd"), got.plan.sleepEnd)
                val items = plan.getJSONArray("items")
                assertEquals(
                    "$name shift $k items",
                    (0 until items.length()).map { items.getJSONObject(it).let { o -> o.getString("id") to o.getInt("minute") } },
                    got.plan.items.map { it.id.id to it.minute },
                )
            }

            val runs = expected.getJSONArray("nightRuns")
            assertEquals(
                "$name nightRuns",
                (0 until runs.length()).map { runs.getJSONObject(it) }.map { o ->
                    NightRun(o.getInt("firstDay"), o.getInt("nights"), if (o.isNull("restMinutes")) null else o.getInt("restMinutes"))
                },
                result.nightRuns,
            )
            val quick = expected.getJSONArray("quickReturns")
            assertEquals(
                "$name quickReturns",
                (0 until quick.length()).map { quick.getJSONObject(it) }.map { o -> QuickReturn(o.getInt("fromDay"), o.getInt("toDay"), o.getInt("gapMinutes")) },
                result.quickReturns,
            )
            val overlaps = expected.getJSONArray("overlaps")
            assertEquals(
                "$name overlaps",
                (0 until overlaps.length()).map { overlaps.getJSONObject(it) }.map { o -> ShiftOverlap(o.getInt("fromDay"), o.getInt("toDay")) },
                result.overlaps,
            )
        }
    }
}

class ShiftSleepPlannerTest {
    @Test
    fun timesOutsideTheDayAreRejected() {
        assertNull(ShiftSleepPlanner.plan(ShiftSleepKind.DAY, -1, 600, 30))
        assertNull(ShiftSleepPlanner.plan(ShiftSleepKind.DAY, 420, 1440, 30))
    }

    @Test
    fun lengthsWrapPastMidnight() {
        assertEquals(720, ShiftSleepPlanner.shiftLength(19 * 60, 7 * 60))
        assertEquals(1440, ShiftSleepPlanner.shiftLength(600, 600))
        assertTrue(ShiftSleepPlanner.isValidLength(18 * 60, 22 * 60))
        assertTrue(!ShiftSleepPlanner.isValidLength(9 * 60, 12 * 60))
    }

    @Test
    fun theNightShiftHasTheNightExtras() {
        val plan = ShiftSleepPlanner.plan(ShiftSleepKind.NIGHT, 19 * 60, 7 * 60, 30)!!
        assertEquals(1440 + 7 * 60 + 60, plan.sleepStart)
        assertEquals(plan.sleepStart - 360, plan.minute(ShiftSleepItemId.CAFFEINE_CUTOFF))
        assertNotNull(plan.minute(ShiftSleepItemId.NAP))
        assertNotNull(plan.minute(ShiftSleepItemId.SUNGLASSES))
        assertNotNull(plan.minute(ShiftSleepItemId.DRIVE_CHECK))
        // An 8-hour day shift has none of them.
        val day = ShiftSleepPlanner.plan(ShiftSleepKind.DAY, 7 * 60, 15 * 60, 15)!!
        assertNull(day.minute(ShiftSleepItemId.NAP))
        assertNull(day.minute(ShiftSleepItemId.DRIVE_CHECK))
    }

    @Test
    fun theSettingsRoundTripAndAreExported() {
        val settings = ShiftSleepSettings(ShiftSleepKind.NIGHT, DayKey(2026, 12, 5), 19 * 60, 7 * 60, 45, caffeineReminder = true)
        assertEquals(settings, ShiftSleepSettings.decode(settings.encode()))
        assertNull(ShiftSleepSettings.decode("not json"))
        assertNull(ShiftSleepSettings.decode(null))
        val json = JSONObject(DataExport.toJson(StoredData(shiftSleep = settings)))
        val exported = json.getJSONObject("shiftSleep")
        assertEquals("night", exported.getString("kind"))
        assertEquals("2026-12-05", exported.getString("startDay"))
        assertEquals(45, exported.getInt("commute"))
        assertTrue(exported.getBoolean("caffeineReminder"))
        assertTrue(!DataExport.toJson(StoredData()).contains("shiftSleep"))
    }
}
