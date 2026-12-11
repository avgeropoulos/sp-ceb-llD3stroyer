package com.burnoutguard.core

import java.io.File
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Replays evidence/golden/nurse_progress_cases.json, written by the Python reference
 * (tools/nurse_progress_engine.py --write-golden). The iOS tests replay the same file.
 */
class NurseProgressGoldenTest {
    private val golden = JSONObject(File(System.getProperty("nurseProgressGolden")).readText())

    private fun day(s: String) = DayKey.parse(s)!!

    private fun ints(a: JSONArray) = (0 until a.length()).map { a.getInt(it) }

    @Test
    fun theTablesMatchTheReference() {
        val points = golden.getJSONObject("points")
        assertEquals(CareKind.entries.size, points.length())
        for (kind in CareKind.entries) {
            assertEquals(kind.id, listOf(kind.points, kind.perDay), ints(points.getJSONArray(kind.id)))
        }
        assertEquals(NurseProgress.LEVELS, ints(golden.getJSONArray("levels")))
        val names = golden.getJSONArray("levelNames")
        assertEquals(NurseProgress.LEVEL_NAMES, (0 until names.length()).map { names.getString(it) })
    }

    @Test
    fun everyCaseMatchesTheReference() {
        val cases = golden.getJSONArray("cases")
        assertEquals(12, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val events = c.getJSONArray("events").let { a ->
                (0 until a.length()).map { j ->
                    val e = a.getJSONObject(j)
                    CareEvent(day(e.getString("date")), CareKind.byId(e.getString("kind"))!!)
                }
            }
            val got = NurseProgress.progress(events, day(c.getString("today")), c.getInt("goal"))
            val e = c.getJSONObject("expected")
            assertEquals("$name total", e.getInt("total"), got.total)
            assertEquals("$name today", e.getInt("today"), got.today)
            assertEquals("$name goal", e.getInt("goal"), got.goal)
            assertEquals("$name goalMet", e.getBoolean("goalMet"), got.goalMet)
            assertEquals("$name streak", e.getInt("streak"), got.streak)
            assertEquals("$name bestStreak", e.getInt("bestStreak"), got.bestStreak)
            assertEquals("$name shields", e.getInt("shields"), got.shields)
            val used = e.getJSONArray("shieldedDays")
            assertEquals("$name shieldedDays", (0 until used.length()).map { used.getString(it) }, got.shieldedDays.map { it.toString() })
            assertEquals("$name atRisk", e.getBoolean("atRisk"), got.atRisk)
            assertEquals("$name level", e.getInt("level"), got.level)
            assertEquals("$name levelName", e.getString("levelName"), got.levelName)
            assertEquals("$name levelFloor", e.getInt("levelFloor"), got.levelFloor)
            assertEquals("$name nextLevelAt", e.getInt("nextLevelAt"), got.nextLevelAt)
            assertEquals("$name week", ints(e.getJSONArray("week")), got.week)
        }
    }

    @Test
    fun everyTimeOffCaseMatchesTheReference() {
        val cases = golden.getJSONArray("timeOffCases")
        assertEquals(9, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val events = c.getJSONArray("events").let { a ->
                (0 until a.length()).map { j ->
                    val e = a.getJSONObject(j)
                    CareEvent(day(e.getString("date")), CareKind.byId(e.getString("kind"))!!)
                }
            }
            val ranges = c.getJSONArray("timeOff").let { a ->
                (0 until a.length()).map { j -> a.getJSONObject(j).let { r -> TimeOffRange(day(r.getString("start")), day(r.getString("end"))) } }
            }
            val got = NurseProgress.progress(events, day(c.getString("today")), c.getInt("goal"), ranges)
            val e = c.getJSONObject("expected")
            assertEquals("$name total", e.getInt("total"), got.total)
            assertEquals("$name today", e.getInt("today"), got.today)
            assertEquals("$name goal", e.getInt("goal"), got.goal)
            assertEquals("$name goalMet", e.getBoolean("goalMet"), got.goalMet)
            assertEquals("$name streak", e.getInt("streak"), got.streak)
            assertEquals("$name bestStreak", e.getInt("bestStreak"), got.bestStreak)
            assertEquals("$name shields", e.getInt("shields"), got.shields)
            val used = e.getJSONArray("shieldedDays")
            assertEquals("$name shieldedDays", (0 until used.length()).map { used.getString(it) }, got.shieldedDays.map { it.toString() })
            assertEquals("$name atRisk", e.getBoolean("atRisk"), got.atRisk)
            assertEquals("$name level", e.getInt("level"), got.level)
            assertEquals("$name levelName", e.getString("levelName"), got.levelName)
            assertEquals("$name levelFloor", e.getInt("levelFloor"), got.levelFloor)
            assertEquals("$name nextLevelAt", e.getInt("nextLevelAt"), got.nextLevelAt)
            assertEquals("$name week", ints(e.getJSONArray("week")), got.week)
        }
    }

    @Test
    fun everyLevelCaseMatchesTheReference() {
        val cases = golden.getJSONArray("levelCases")
        assertEquals(10, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val total = c.getInt("total")
            val e = c.getJSONArray("expected")
            val got = NurseProgress.levelFor(total)
            assertEquals("level for $total", e.getInt(0), got.level)
            assertEquals("name for $total", e.getString(1), got.name)
            assertEquals("floor for $total", e.getInt(2), got.floor)
            assertEquals("next for $total", e.getInt(3), got.next)
            assertEquals("levelName(${got.level})", got.name, NurseProgress.levelName(got.level))
        }
    }
}

class NurseProgressTest {
    private val today = DayKey(2026, 12, 7)

    private fun ev(ago: Int, kind: CareKind = CareKind.CHECK_IN) = CareEvent(today.adding(-ago), kind)

    @Test
    fun eventsAreStoredAsDateAndKind() {
        val e = CareEvent(today, CareKind.GOOD_THINGS)
        assertEquals("2026-12-07:goodThings", e.encode())
        assertEquals(e, CareEvent.decode(e.encode()))
        assertNull(CareEvent.decode("2026-12-07:nothing"))
        assertNull(CareEvent.decode("tomorrow:checkIn"))
    }

    @Test
    fun theBackfillRebuildsHistoryOncePerDayAndKind() {
        val events = NurseProgress.backfill(
            existing = listOf(ev(0, CareKind.UNWIND), ev(1)),
            checkIns = listOf(today.adding(-1), today.adding(-2)),
            breathingDays = listOf(today.adding(-2), today.adding(-2)),
            goodThings = listOf(today.adding(-3)),
            hardShifts = listOf(today.adding(-4)),
            mapResults = listOf(today.adding(-5), today.adding(-5)),
            ceEntries = listOf(today.adding(-6)),
        )
        assertEquals(
            listOf(
                ev(6, CareKind.CE_LOGGED), ev(5, CareKind.MAP_RESULT), ev(4, CareKind.HARD_SHIFT), ev(3, CareKind.GOOD_THINGS),
                ev(2), ev(2, CareKind.SESSION), ev(1), ev(0, CareKind.UNWIND),
            ),
            events,
        )
        val p = NurseProgress.progress(events, today, 20)
        assertEquals(5 + 20 + 10 + 10 + 20 + 10 + 5, p.total)
        assertEquals(7, p.streak)
        // Nothing rebuilt twice.
        assertEquals(events, NurseProgress.backfill(existing = events, checkIns = listOf(today.adding(-1))))
    }

    @Test
    fun rewardsGiveTheToastTheGoalMomentOnceAndTheLevelUp() {
        val goal = 20
        // The first check-in of the day: 10 points, under the goal.
        val first = NurseProgress.reward(emptyList(), ev(0), today, goal, null, 1)!!
        assertEquals(10, first.points)
        assertFalse(first.goalMoment)
        // A second check-in adds nothing.
        assertNull(NurseProgress.reward(listOf(ev(0)), ev(0), today, goal, null, 1))
        // A session carries today to the goal: the goal moment.
        val met = NurseProgress.reward(listOf(ev(0)), ev(0, CareKind.SESSION), today, goal, null, 1)!!
        assertTrue(met.goalMoment)
        assertEquals(20, met.today)
        assertEquals(1, met.streak)
        assertFalse(met.shieldEarned)
        // Once a day.
        assertFalse(NurseProgress.reward(listOf(ev(0), ev(0, CareKind.SESSION)), ev(0, CareKind.SESSION), today, goal, today, 1)!!.goalMoment)
        // Six days, then today's check-in and map result reach the goal and the 7th day: a shield.
        val six = (1..6).map { ev(it) } + ev(0)
        val shield = NurseProgress.reward(six, ev(0, CareKind.MAP_RESULT), today, goal, null, 2)!!
        assertTrue(shield.goalMoment)
        assertTrue(shield.shieldEarned)
        assertEquals(7, shield.streak)
        // 40 points so far; a map result passes 50: Sprout.
        val before = listOf(ev(3, CareKind.MAP_RESULT), ev(2, CareKind.MAP_RESULT))
        val up = NurseProgress.reward(before, ev(0, CareKind.CE_LOGGED), today, goal, null, 1)!!
        assertNull(up.levelFrom)
        val sprout = NurseProgress.reward(before + ev(0, CareKind.CE_LOGGED), ev(0, CareKind.CHECK_IN), today, goal, null, 1)!!
        assertEquals(1, sprout.levelFrom)
        assertEquals(2, sprout.level)
        assertEquals("Sprout", sprout.levelName)
        // Already celebrated (for example from the backfill): no sheet.
        assertNull(NurseProgress.reward(before + ev(0, CareKind.CE_LOGGED), ev(0, CareKind.CHECK_IN), today, goal, null, 2)!!.levelFrom)
    }

    @Test
    fun theShieldRowShowsTheLatestShieldedDayOnce() {
        // Seven days in a row, then yesterday missed: a shield covers it.
        val events = (2..8).map { ev(it) }
        val p = NurseProgress.progress(events, today, 20)
        assertEquals(listOf(today.adding(-1)), p.shieldedDays)
        assertEquals(today.adding(-1), NurseProgress.shieldToShow(p, today, null))
        assertNull(NurseProgress.shieldToShow(p, today, today.adding(-1)))
        assertEquals("A shield kept your streak going on Sunday. Rest matters too.", NurseProgress.shieldUsedText(today.adding(-1)))
        // Long ago: not shown.
        assertNull(NurseProgress.shieldToShow(p, today.adding(30), null))
    }

    @Test
    fun theReminderGoesOutOnlyWithAStreakAndNothingToday() {
        assertFalse(NurseProgress.remindsTonight(NurseProgress.progress(emptyList(), today, 20)))
        assertTrue(NurseProgress.remindsTonight(NurseProgress.progress(listOf(ev(1), ev(2)), today, 20)))
        assertFalse(NurseProgress.remindsTonight(NurseProgress.progress(listOf(ev(1), ev(0, CareKind.UNWIND)), today, 20)))
        assertEquals("Keep your 6 day streak going", NurseProgress.reminderTitle(6))
        assertEquals("A one-minute check-in or a few slow breaths is enough.", NurseProgress.REMINDER_BODY)
        assertEquals(19, NurseProgress.REMINDER_HOUR)
    }

    @Test
    fun theWords() {
        val leafy = NurseProgress.progress((0 until 32).map { ev(it) }, today, 20)
        assertEquals("Leafy", leafy.levelName)
        assertEquals("20 of 200 to Budding", NurseProgress.barLine(leafy))
        assertEquals(0.1f, NurseProgress.barFraction(leafy), 0.0001f)
        assertEquals("Start a streak today", NurseProgress.streakText(0))
        assertEquals("6 day streak", NurseProgress.streakText(6))
        assertEquals("1 shield", NurseProgress.shieldsText(1))
        assertEquals("2 shields", NurseProgress.shieldsText(2))
        assertEquals("Any small step today keeps your streak.", NurseProgress.AT_RISK)
        assertEquals("+10 care points", NurseProgress.toastText(10))
        assertEquals("Daily goal met!", NurseProgress.GOAL_MET)
        assertEquals("You earned a shield. It protects your streak on a day you can't make it.", NurseProgress.SHIELD_EARNED)
        assertEquals("10 of 20 care points today", NurseProgress.ringDescription(10, 20))
        assertEquals("Your plant: Leafy, stage 4", NurseProgress.plantLabel("Leafy", 4))
        assertEquals("You grew to Blooming!", NurseProgress.levelUpTitle("Blooming"))
        val lines = (2..13).map(NurseProgress::levelUpLine)
        assertEquals(
            listOf(
                "Small steps add up.", "You keep showing up for yourself.", "This is becoming a habit.", "Something good is starting.",
                "Look at you bloom.", "Steady care, real growth.", "You make looking after yourself look easy.",
                "Deep roots carry you through hard weeks.", "Through every season.", "You've grown a whole grove.",
                "A forest of good days.", "A forest of good days.",
            ),
            lines,
        )
        // Forest and up.
        assertEquals("Forest 2", NurseProgress.levelName(13))
        assertNotNull(NurseProgress.levelFor(6000).name)
        // No em dashes anywhere.
        val all = lines + listOf(NurseProgress.SHIELD_EARNED, NurseProgress.REMINDER_BODY, NurseProgress.AT_RISK)
        assertTrue(all.none { '—' in it })
    }

    @Test
    fun careEventsAreExportedOnlyWhenThereAreAny() {
        assertFalse(DataExport.toJson(StoredData()).contains("careEvents"))
        val json = JSONObject(DataExport.toJson(StoredData(careEvents = listOf(ev(0, CareKind.SESSION), ev(1)))))
        val rows = json.getJSONArray("careEvents")
        assertEquals(2, rows.length())
        assertEquals("2026-12-06", rows.getJSONObject(0).getString("date"))
        assertEquals("checkIn", rows.getJSONObject(0).getString("kind"))
        assertEquals("session", rows.getJSONObject(1).getString("kind"))
    }
}
