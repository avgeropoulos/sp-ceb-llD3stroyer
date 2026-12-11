package com.burnoutguard.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/SHIFTBLOOM-FIRST-WEEK.md: the pure logic behind the first-week fixes. */
class ShiftbloomFirstWeekTest {
    private val today = DayKey(2026, 12, 7)

    private fun ev(ago: Int, kind: CareKind = CareKind.CHECK_IN) = CareEvent(today.adding(-ago), kind)

    private fun night(day: Int) = ScheduledShift(day, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)
    private fun dayShift(day: Int, end: Int = 19 * 60) = ScheduledShift(day, ShiftSleepKind.DAY, 7 * 60, end)
    private fun evening(day: Int) = ScheduledShift(day, ShiftSleepKind.EVENING, 15 * 60, 23 * 60)

    private fun busy(vararg shifts: ScheduledShift) = FirstWeek.busyStretches(ShiftSchedule.schedule(shifts.toList()))

    // A.1 No celebrations on a hard-shift day

    @Test
    fun aQuietRewardStillCountsButShowsNothing() {
        val goal = 20
        val first = NurseProgress.reward(emptyList(), ev(0), today, goal, null, 1, quiet = true)!!
        assertEquals(10, first.points)
        assertTrue(first.quiet)
        assertFalse(first.goalMoment)
        assertNull(first.levelFrom)
        // The goal is reached quietly: no goal moment, no shield line.
        val met = NurseProgress.reward(listOf(ev(0)), ev(0, CareKind.SESSION), today, goal, null, 1, quiet = true)!!
        assertEquals(20, met.today)
        assertFalse(met.goalMoment)
        assertFalse(met.shieldEarned)
        // Without the flag the same action opens the goal moment.
        assertTrue(NurseProgress.reward(listOf(ev(0)), ev(0, CareKind.SESSION), today, goal, null, 1)!!.goalMoment)
        // Past the day's cap nothing is added, quiet or not.
        assertNull(NurseProgress.reward(listOf(ev(0)), ev(0), today, goal, null, 1, quiet = true))
    }

    @Test
    fun aLevelUpOnAQuietDayWaitsForALaterDate() {
        val goal = 20
        val before = listOf(ev(3, CareKind.MAP_RESULT), ev(2, CareKind.MAP_RESULT), ev(0, CareKind.CE_LOGGED))
        val quiet = NurseProgress.reward(before, ev(0, CareKind.HARD_SHIFT), today, goal, null, 1, quiet = true)!!
        assertNull(quiet.levelFrom)
        assertEquals(1, quiet.heldLevelFrom)
        assertEquals(2, quiet.level)
        val events = before + ev(0, CareKind.HARD_SHIFT)
        // Opened again on the same (quiet) day: still nothing.
        assertNull(NurseProgress.pendingLevelUp(NurseProgress.progress(events, today, goal), levelSeen = 1, quietToday = true))
        // Opened the next day: the level-up from where it was last celebrated.
        val tomorrow = NurseProgress.progress(events, today.adding(1), goal)
        assertEquals(1, NurseProgress.pendingLevelUp(tomorrow, levelSeen = 1, quietToday = false))
        // Already celebrated: nothing.
        assertNull(NurseProgress.pendingLevelUp(tomorrow, levelSeen = 2, quietToday = false))
        // Not quiet: the level-up shows at once, as before.
        assertEquals(1, NurseProgress.reward(before, ev(0, CareKind.HARD_SHIFT), today, goal, null, 1)!!.levelFrom)
    }

    // A.4 The reminder after the first check-in

    @Test
    fun theReminderTimeIsRoundedToFifteenMinutes() {
        assertEquals(7 * 60 + 30, FirstWeek.roundedReminderMinute(7 * 60 + 37))
        assertEquals(7 * 60 + 45, FirstWeek.roundedReminderMinute(7 * 60 + 38))
        assertEquals(7 * 60 + 45, FirstWeek.roundedReminderMinute(7 * 60 + 45))
        assertEquals(0, FirstWeek.roundedReminderMinute(23 * 60 + 53))
        assertEquals(23 * 60 + 45, FirstWeek.roundedReminderMinute(23 * 60 + 52))
        assertEquals(0, FirstWeek.roundedReminderMinute(-1))
    }

    // B.5 The break reminder fits the shift

    @Test
    fun theBreakReminderAimsFourHoursIntoTheNextShift() {
        val result = ShiftSchedule.schedule(listOf(night(0)))
        // Before the shift: its start plus 4 hours (23:00).
        assertEquals(23 * 60, FirstWeek.breakReminderMinute(result, 10 * 60))
        assertEquals(19 * 60, FirstWeek.breakShift(result, 10 * 60)!!.absoluteStart)
        // Under way, before the 4-hour mark: still the mark.
        assertEquals(23 * 60, FirstWeek.breakReminderMinute(result, 20 * 60))
        // Under way, past the mark: 4 hours from now (01:00 plus 4 hours).
        assertEquals(1440 + 5 * 60, FirstWeek.breakReminderMinute(result, 1440 + 60))
        // No roster: null, so the plain "Remind me in 4 hours" stays.
        assertNull(FirstWeek.breakReminderMinute(ShiftSchedule.schedule(emptyList()), 600))
        // After the shift has ended and nothing later: null.
        assertNull(FirstWeek.breakReminderMinute(result, 1440 + 8 * 60))
    }

    @Test
    fun yesterdaysNightShiftCountsWhileItIsUnderWay() {
        val roster = ShiftRoster(listOf(RosterShift(today.adding(-1), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)))
        val result = roster.reminderSchedule(today, ShiftSleepSettings.DEFAULT_COMMUTE)
        assertEquals(-1, result.shifts.single().shift.day)
        // 02:00 today, 7 hours in: 4 hours from now.
        assertEquals(6 * 60, FirstWeek.breakReminderMinute(result, 2 * 60))
        assertTrue(FirstWeek.shiftInProgress(result, 2 * 60) != null)
        assertNull(FirstWeek.shiftInProgress(result, 8 * 60))
        // The strip's schedule starts today, so it does not see it.
        assertTrue(roster.schedule(today, ShiftSleepSettings.DEFAULT_COMMUTE).shifts.isEmpty())
    }

    // B.6 Evening reminders skip work and sleep

    @Test
    fun anEveningReminderSkipsANightShiftAndItsSleep() {
        val nights = busy(night(0))
        // Night 19:00 to 07:00, sleep 08:00 to 15:00: one stretch to 15:00 the next day.
        assertEquals(listOf(BusyStretch(19 * 60, 1440 + 15 * 60)), nights)
        // 19:00 is at work; 1 hour after the sleep is the next afternoon, not this evening: skipped.
        assertNull(FirstWeek.eveningReminderMinute(19 * 60, 0, nights))
        // The next evening is free.
        assertEquals(1440 + 19 * 60, FirstWeek.eveningReminderMinute(19 * 60, 1, nights))
        assertEquals(1440 + 19 * 60, FirstWeek.nextEveningReminderMinute(19 * 60, 10 * 60, nights))
    }

    @Test
    fun anEveningReminderMovesToAnHourAfterADayShift() {
        // Day 07:00 to 19:00: 19:00 itself is free (the shift has just ended).
        val days = busy(dayShift(0))
        assertEquals(19 * 60, FirstWeek.eveningReminderMinute(19 * 60, 0, days))
        // 18:00 is at work: moved to 20:00.
        assertEquals(20 * 60, FirstWeek.eveningReminderMinute(18 * 60, 0, days))
        // A long day to 21:30: 19:00 moves to 22:30.
        assertEquals(22 * 60 + 30, FirstWeek.eveningReminderMinute(19 * 60, 0, busy(dayShift(0, end = 21 * 60 + 30))))
        // To 22:30: 23:30 is too late, so that day is skipped.
        assertNull(FirstWeek.eveningReminderMinute(19 * 60, 0, busy(dayShift(0, end = 22 * 60 + 30))))
        // An evening shift and its sleep cover the evening: skipped.
        assertNull(FirstWeek.eveningReminderMinute(19 * 60, 0, busy(evening(0))))
        // No roster: the plain time, the next one after now.
        assertEquals(19 * 60, FirstWeek.eveningReminderMinute(19 * 60, 0, emptyList()))
        assertEquals(1440 + 19 * 60, FirstWeek.nextEveningReminderMinute(19 * 60, 20 * 60, emptyList()))
        // Every day covered: the plain time after the roster's 14 days.
        val all = busy(*(0 until 14).map(::evening).toTypedArray())
        assertEquals(14 * 1440 + 19 * 60, FirstWeek.nextEveningReminderMinute(19 * 60, 0, all))
    }

    // B.7 The check-in prefills the length

    @Test
    fun theLengthBandComesFromTheRosterTimes() {
        assertEquals(ShiftLength.UP_TO_8, FirstWeek.lengthBand(8 * 60))
        assertEquals(ShiftLength.UP_TO_8, FirstWeek.lengthBand(9 * 60 - 1))
        assertEquals(ShiftLength.ABOUT_10, FirstWeek.lengthBand(9 * 60))
        assertEquals(ShiftLength.ABOUT_10, FirstWeek.lengthBand(11 * 60 - 1))
        assertEquals(ShiftLength.TWELVE_PLUS, FirstWeek.lengthBand(11 * 60))
        assertEquals(ShiftLength.TWELVE_PLUS, FirstWeek.lengthBand(12 * 60))
        fun yesterday(start: Int, end: Int) =
            FirstWeek.checkInLength(ShiftRoster(listOf(RosterShift(today.adding(-1), ShiftSleepKind.DAY, start, end))), today)
        assertEquals(ShiftLength.TWELVE_PLUS, yesterday(7 * 60, 19 * 60))
        assertEquals(ShiftLength.UP_TO_8, yesterday(7 * 60, 15 * 60))
        // Across midnight: 15:00 to 01:00 is 10 hours.
        assertEquals(ShiftLength.ABOUT_10, yesterday(15 * 60, 60))
        assertNull(FirstWeek.checkInLength(ShiftRoster(listOf(RosterShift(today, ShiftSleepKind.DAY, 420, 1140))), today))
    }

    // C. One meaning per word

    @Test
    fun theNewWords() {
        val leafy = NurseProgress.progress((0 until 32).map { ev(it) }, today, 20)
        assertEquals("Stage 4: Leafy", NurseProgress.levelLine(leafy))
        assertEquals("Your plant: Leafy, stage 4", NurseProgress.plantLabel(leafy.levelName, leafy.level))
        assertEquals("20 of 200 to Budding", NurseProgress.barLine(leafy))
        assertEquals("You grew to Blooming!", NurseProgress.levelUpTitle("Blooming"))
        assertEquals("Stage 4", ShiftbloomGrowth.cardLevelLine(4))
        assertEquals("Today", NurseProgress.RING_CAPTION)
        assertEquals("7 check-ins in a row", Milestone.STREAK_7.badge)
        assertEquals("30 check-ins in a row", Milestone.STREAK_30.badge)
        // The ids don't change (the golden cases and the seen list use them).
        assertEquals("streak7", Milestone.STREAK_7.id)
        assertEquals("streak30", Milestone.STREAK_30.id)
        assertEquals("Average day strain", MonthRecap.DAY_STRAIN_LABEL)
        assertEquals("Burnout map score", MonthRecap.MAP_LABEL)
    }

    // E.17 Your month shifts row

    @Test
    fun theShiftsRowNamesNightsAndLongShifts() {
        assertEquals("12 shifts: 4 nights, 3 of them 12 hours or longer", MonthRecap.shiftsValue(12, 4, 3))
        assertEquals("1 shift: 1 night, 1 of them 12 hours or longer", MonthRecap.shiftsValue(1, 1, 1))
        assertEquals("2 shifts: 0 nights, 0 of them 12 hours or longer", MonthRecap.shiftsValue(2, 0, 0))
    }

    // E.18 Outlook heads-up

    @Test
    fun theOutlookHeadsUpNamesARunOfNightsOrAShortGap() {
        val run = ShiftSchedule.schedule(listOf(night(1), night(2), night(3)))
        assertEquals(
            "Heads-up: your shifts include 3 nights in a row. This outlook is based on your check-ins only.",
            FirstWeek.outlookHeadsUp(run),
        )
        // A run that starts after the next 7 days: nothing.
        assertNull(FirstWeek.outlookHeadsUp(ShiftSchedule.schedule(listOf(night(7), night(8), night(9)))))
        // Evening to 23:00, then a day shift at 07:00: 8 hours between.
        val quick = ShiftSchedule.schedule(listOf(evening(0), dayShift(1)))
        assertEquals(
            "Heads-up: your shifts include a short gap between shifts. This outlook is based on your check-ins only.",
            FirstWeek.outlookHeadsUp(quick),
        )
        // The run comes first.
        assertTrue(FirstWeek.outlookHeadsUp(ShiftSchedule.schedule(listOf(evening(0), dayShift(1), night(2), night(3), night(4))))!!.contains("3 nights"))
        assertNull(FirstWeek.outlookHeadsUp(ShiftSchedule.schedule(listOf(dayShift(0), dayShift(2)))))
        assertNull(FirstWeek.outlookHeadsUp(ShiftSchedule.schedule(emptyList())))
    }

    @Test
    fun noEmDashes() {
        val words = listOf(
            FirstWeek.outlookHeadsUp(ShiftSchedule.schedule(listOf(night(1), night(2), night(3))))!!,
            MonthRecap.shiftsValue(2, 1, 1), MonthRecap.DAY_STRAIN_LABEL, MonthRecap.MAP_LABEL,
            Milestone.STREAK_7.badge, Milestone.STREAK_30.badge,
        )
        assertTrue(words.none { '—' in it })
    }
}
