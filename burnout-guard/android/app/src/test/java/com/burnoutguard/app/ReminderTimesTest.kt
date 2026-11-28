package com.burnoutguard.app

import com.burnoutguard.app.reminders.ReminderTimes
import java.time.DayOfWeek
import java.time.Duration
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ReminderTimesTest {
    private val newYork = ZoneId.of("America/New_York")
    private val london = ZoneId.of("Europe/London")

    private fun at(text: String, zone: ZoneId = newYork) = ZonedDateTime.of(LocalDateTime.parse(text), zone)

    @Test
    fun laterTodayWhenTheTimeHasNotPassed() {
        val next = ReminderTimes.nextDaily(at("2026-11-28T06:00"), 7, 30)
        assertEquals(at("2026-11-28T07:30"), next)
    }

    @Test
    fun tomorrowWhenTodaysTimeHasPassed() {
        assertEquals(at("2026-11-29T07:30"), ReminderTimes.nextDaily(at("2026-11-28T09:15"), 7, 30))
    }

    @Test
    fun tomorrowWhenItIsExactlyTheReminderTime() {
        assertEquals(at("2026-11-29T07:30"), ReminderTimes.nextDaily(at("2026-11-28T07:30"), 7, 30))
    }

    @Test
    fun staysAtTheSameLocalTimeWhenClocksSpringForward() {
        // US clocks go forward at 02:00 on 8 March 2026: that day is 23 hours long.
        val now = at("2026-03-07T08:00")
        val next = ReminderTimes.nextDaily(now, 7, 30)
        assertEquals(at("2026-03-08T07:30"), next)
        assertEquals(Duration.ofHours(22).plusMinutes(30), ReminderTimes.delayUntil(now, next))
    }

    @Test
    fun staysAtTheSameLocalTimeWhenClocksFallBack() {
        // UK clocks go back at 02:00 on 25 October 2026: that day is 25 hours long.
        val now = at("2026-10-24T08:00", london)
        val next = ReminderTimes.nextDaily(now, 7, 30)
        assertEquals(at("2026-10-25T07:30", london), next)
        assertEquals(Duration.ofHours(24).plusMinutes(30), ReminderTimes.delayUntil(now, next))
    }

    @Test
    fun aTimeSkippedBySpringingForwardMovesLaterThatHour() {
        // 02:30 doesn't exist on 8 March 2026 in New York.
        val next = ReminderTimes.nextDaily(at("2026-03-08T01:00"), 2, 30)
        assertEquals(at("2026-03-08T03:30"), next)
    }

    @Test
    fun weeklyRecapIsTheNextSundayAtSix() {
        val saturday = at("2026-11-28T10:00")
        assertEquals(DayOfWeek.SATURDAY, saturday.dayOfWeek)
        assertEquals(at("2026-11-29T18:00"), ReminderTimes.nextWeekly(saturday))
        assertEquals(at("2026-11-29T18:00"), ReminderTimes.nextWeekly(at("2026-11-29T17:59")))
        assertEquals(at("2026-12-06T18:00"), ReminderTimes.nextWeekly(at("2026-11-29T18:00")))
    }

    @Test
    fun lunchReminderOnlyBeforeHalfPastTwelve() {
        assertEquals(at("2026-11-28T12:30"), ReminderTimes.lunchToday(at("2026-11-28T08:00")))
        assertEquals(at("2026-11-28T12:30"), ReminderTimes.lunchToday(at("2026-11-28T12:29:59")))
        assertNull(ReminderTimes.lunchToday(at("2026-11-28T12:30")))
        assertNull(ReminderTimes.lunchToday(at("2026-11-28T18:00")))
    }

    @Test
    fun delayIsNeverNegative() {
        assertEquals(Duration.ZERO, ReminderTimes.delayUntil(at("2026-11-28T09:00"), at("2026-11-28T08:00")))
    }
}
