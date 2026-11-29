package com.burnoutguard.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** The same examples are in the iOS WeekReviewTests. */
class WeekReviewTest {
    private val today = DayKey(2026, 11, 29)

    private fun entry(daysAgo: Int, sleep: Int = 4, energy: Int = 4, mood: Int = 4, downtime: Boolean = true, lunch: Boolean? = null) =
        CheckIn(day = today.adding(-daysAgo), sleep = sleep, energy = energy, mood = mood, hadDowntime = downtime, tookLunchBreak = lunch)

    @Test
    fun emptyWeek() {
        val r = WeekReview.make(listOf(entry(9)), today = today)
        assertEquals(WeekReview.Headline.NO_CHECK_INS, r.headline)
        assertEquals(WeekReview.Focus.CHECK_IN, r.focus)
        assertEquals(0, r.checkIns)
        assertNull(r.averageStrain)
        assertEquals(entry(9).strain, r.previousAverageStrain!!, 0.0)
        assertEquals(DayKey(2026, 11, 23), r.firstDay)
    }

    @Test
    fun firstWeekAndDayRange() {
        val r = WeekReview.make(listOf(entry(0), entry(6)), today = today)
        assertEquals(WeekReview.Headline.FIRST_WEEK, r.headline)
        assertEquals(2, r.checkIns)
        assertNull("equal strain: no lightest or heaviest day", r.lightestDay)
    }

    @Test
    fun heavierWeekWithDowntimeFocus() {
        val last = (7..13).map { entry(it) }
        val thisWeek = (0..4).map { entry(it, sleep = 2, energy = 2, mood = 2, downtime = it == 0) }
        val r = WeekReview.make(last + thisWeek, today = today)
        assertEquals(WeekReview.Headline.HEAVIER, r.headline)
        assertEquals(WeekReview.Focus.DOWNTIME, r.focus)
        assertEquals(1, r.downtimeDays)
        assertEquals(today, r.lightestDay)
        assertEquals("ties go to the earlier day", today.adding(-4), r.heaviestDay)
    }

    @Test
    fun lighterWeekSleepThenLunchFocus() {
        val last = (7..13).map { entry(it, sleep = 2, energy = 2, mood = 2, downtime = false) }
        val sleepy = (0..6).map { entry(it, sleep = 2, energy = 5, mood = 5) }
        val r1 = WeekReview.make(last + sleepy, today = today)
        assertEquals(WeekReview.Headline.LIGHTER, r1.headline)
        assertEquals(WeekReview.Focus.SLEEP, r1.focus)
        val lunches = (0..6).map { entry(it, lunch = it < 2) }
        val r2 = WeekReview.make(lunches, today = today)
        assertEquals(WeekReview.Focus.LUNCH, r2.focus)
        assertEquals(7, r2.lunchAnswered)
        assertEquals(2, r2.lunchBreakDays)
        val good = (0..6).map { entry(it, lunch = true) }
        assertEquals(WeekReview.Focus.KEEP_GOING, WeekReview.make(good + last, today = today).focus)
    }

    @Test
    fun similarWeekAndBreathing() {
        val both = (0..13).map { entry(it) }
        val breathing = listOf(today, today, today.adding(-6), today.adding(-7), today.adding(1))
        val r = WeekReview.make(both, breathing, today)
        assertEquals(WeekReview.Headline.SIMILAR, r.headline)
        assertEquals(2, r.breathingSessions)
        assertEquals(4.0, r.averageSleep!!, 0.0)
    }
}
