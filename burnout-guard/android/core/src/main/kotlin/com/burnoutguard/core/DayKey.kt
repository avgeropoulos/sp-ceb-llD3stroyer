package com.burnoutguard.core

import java.time.Clock
import java.time.DateTimeException
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import java.util.Locale

/**
 * A calendar day (no time, no time zone). Check-ins are keyed by the day the
 * user was living in when they answered, so travel never shifts history.
 */
data class DayKey(val date: LocalDate) : Comparable<DayKey> {

    /** Throws [DateTimeException] if the three numbers are not a real calendar day. */
    constructor(year: Int, month: Int, day: Int) : this(LocalDate.of(year, month, day))

    val year: Int get() = date.year
    val month: Int get() = date.monthValue
    val day: Int get() = date.dayOfMonth

    fun adding(days: Int): DayKey = DayKey(date.plusDays(days.toLong()))

    /** Whole days from [other] to this day (positive when this day is later). */
    fun daysSince(other: DayKey): Int = ChronoUnit.DAYS.between(other.date, date).toInt()

    override fun compareTo(other: DayKey): Int = date.compareTo(other.date)

    /** Always "yyyy-MM-dd" with plain digits, whatever the phone's language. */
    override fun toString(): String = String.format(Locale.ROOT, "%04d-%02d-%02d", year, month, day)

    companion object {
        /** The day the user is living in right now. */
        fun today(clock: Clock = Clock.systemDefaultZone()): DayKey = DayKey(LocalDate.now(clock))

        /** The calendar day that [instant] falls on in [zone]. */
        fun of(instant: Instant, zone: ZoneId = ZoneId.systemDefault()): DayKey =
            DayKey(instant.atZone(zone).toLocalDate())

        /** Reads "yyyy-MM-dd". Returns null for anything that is not a real calendar day. */
        fun parse(string: String): DayKey? {
            val parts = string.split('-').filter { it.isNotEmpty() }.mapNotNull(::plainInt)
            if (parts.size != 3) return null
            return try {
                DayKey(parts[0], parts[1], parts[2])
            } catch (_: DateTimeException) {
                null
            }
        }

        private fun plainInt(text: String): Int? {
            val digits = if (text.startsWith('+') || text.startsWith('-')) text.substring(1) else text
            if (digits.isEmpty() || digits.any { it !in '0'..'9' }) return null
            return text.toIntOrNull()
        }
    }
}
