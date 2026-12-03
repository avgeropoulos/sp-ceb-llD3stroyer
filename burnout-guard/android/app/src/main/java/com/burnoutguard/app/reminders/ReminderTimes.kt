package com.burnoutguard.app.reminders

import java.time.DayOfWeek
import java.time.Duration
import java.time.LocalTime
import java.time.ZonedDateTime
import java.time.temporal.TemporalAdjusters

/**
 * When each local reminder should next fire. Pure functions of the current
 * time, so they are easy to test across daylight-saving changes.
 *
 * Times are built from the local date and wall-clock time, then placed in the
 * zone. On the night clocks spring forward, a time that doesn't exist (for
 * example 02:30) moves forward by the gap; on the night they fall back, the
 * earlier of the two moments is used. Either way it is the user's local time.
 */
object ReminderTimes {
    val LUNCH_TIME: LocalTime = LocalTime.of(12, 30)
    val RECAP_DAY: DayOfWeek = DayOfWeek.SUNDAY
    val RECAP_TIME: LocalTime = LocalTime.of(18, 0)
    const val TRIAL_REMINDER_DAYS = 5L
    /** Nurse Burnout Guard's break reminder: shifts aren't 9 to 5, so it is relative to now. */
    val BREAK_DELAY: Duration = Duration.ofHours(4)

    /** The next time the clock reads [hour]:[minute], strictly after [now]. */
    fun nextDaily(now: ZonedDateTime, hour: Int, minute: Int): ZonedDateTime {
        val time = LocalTime.of(hour.coerceIn(0, 23), minute.coerceIn(0, 59))
        val today = ZonedDateTime.of(now.toLocalDate(), time, now.zone)
        return if (today.isAfter(now)) today else ZonedDateTime.of(now.toLocalDate().plusDays(1), time, now.zone)
    }

    /** The next [day] at [time], strictly after [now]. */
    fun nextWeekly(now: ZonedDateTime, day: DayOfWeek = RECAP_DAY, time: LocalTime = RECAP_TIME): ZonedDateTime {
        val date = now.toLocalDate().with(TemporalAdjusters.nextOrSame(day))
        val candidate = ZonedDateTime.of(date, time, now.zone)
        return if (candidate.isAfter(now)) {
            candidate
        } else {
            ZonedDateTime.of(now.toLocalDate().with(TemporalAdjusters.next(day)), time, now.zone)
        }
    }

    /** 12:30 today, or null if it is already 12:30 or later. */
    fun lunchToday(now: ZonedDateTime): ZonedDateTime? {
        val lunch = ZonedDateTime.of(now.toLocalDate(), LUNCH_TIME, now.zone)
        return if (lunch.isAfter(now)) lunch else null
    }

    /** The break reminder's time: exactly [BREAK_DELAY] from [now], whatever the clock does in between. */
    fun breakReminder(now: ZonedDateTime): ZonedDateTime = now.plus(BREAK_DELAY)

    /** How long to wait from [now] until [target] (never negative). */
    fun delayUntil(now: ZonedDateTime, target: ZonedDateTime): Duration {
        val delay = Duration.between(now.toInstant(), target.toInstant())
        return if (delay.isNegative) Duration.ZERO else delay
    }
}
