package com.burnoutguard.core

import java.time.Duration
import java.time.Instant
import java.time.Period
import java.time.format.DateTimeParseException

/*
 * Shiftbloom's trust release (docs/SHIFTBLOOM-TRUST.md, section 0), nurse edition only: the
 * always-free list, the access state, the roster state, the reminder classes and the trial end
 * date. Written once here so every screen reads the same thing; the iOS twin is
 * Sources/BurnoutGuardCore/ShiftbloomTrust.swift.
 */

/** One always-free part of the app (SB-04 home, SB-08 paywall), with its paywall label. */
enum class FreeFeature(val id: String, val label: String) {
    CHECK_IN("checkIn", "the daily check-in"),
    HARD_SHIFT("hardShift", "After a hard shift"),
    GOOD_THINGS("goodThings", "Three good things"),
    ROSTER("roster", "your roster"),
    LICENSES("licenses", "your license list"),
    HISTORY("history", "your history"),
    SETTINGS("settings", "Settings"),
    EXPORT_DELETE("exportDelete", "export and delete"),
}

/** The default always-free list (0.1). The owner can change it here, in one place. */
object ShiftbloomFree {
    val features: List<FreeFeature> = FreeFeature.entries.toList()

    /** "Always free in Shiftbloom: the daily check-in, ..., and export and delete." Built from [features]. */
    val ALWAYS_FREE_LINE: String = "Always free in Shiftbloom: " + ShiftbloomTrust.joinList(features.map { it.label }, serialComma = true) + "."
}

/** What the nurse can open right now (0.2). */
enum class AccessState {
    ACTIVE, TRIAL, TRIAL_ENDED, LAPSED, NEVER_SUBSCRIBED, OFFLINE;

    /** True when the paid features are open. */
    val hasAccess: Boolean get() = this == ACTIVE || this == TRIAL

    companion object {
        /** A nurse on a ward with no signal keeps her app this long after the store last said yes. */
        val OFFLINE_GRACE: Duration = Duration.ofHours(72)

        /**
         * [entitlement] is null when the store could not be asked. [currentIsTrial]: the current
         * purchase is an introductory (free) offer. [debugBypass] counts as active.
         */
        fun resolve(
            entitlement: Boolean?,
            everHadAccess: Boolean,
            lastAccessWasTrial: Boolean,
            lastConfirmedAt: Instant?,
            now: Instant,
            currentIsTrial: Boolean = false,
            debugBypass: Boolean = false,
        ): AccessState {
            if (debugBypass) return ACTIVE
            return when (entitlement) {
                true -> if (currentIsTrial) TRIAL else ACTIVE
                null -> if (lastConfirmedAt != null && !lastConfirmedAt.isAfter(now) &&
                    Duration.between(lastConfirmedAt, now) <= OFFLINE_GRACE
                ) ACTIVE else OFFLINE
                false -> when {
                    everHadAccess && lastAccessWasTrial -> TRIAL_ENDED
                    everHadAccess -> LAPSED
                    else -> NEVER_SUBSCRIBED
                }
            }
        }
    }
}

/** Where the roster puts the nurse right now (0.3). */
enum class RosterState {
    WORKING, SLEEPING, OFF;

    companion object {
        /**
         * [result] is `ShiftRoster.reminderSchedule(today, commute)` (it includes yesterday's
         * shift); [now] is minutes from midnight today. Working while a shift is under way;
         * sleeping for the rest of a busy stretch (the planned sleep window, and the short
         * get-ready gap between it and a day shift, which is part of the same stretch); off
         * otherwise. So it is working or sleeping exactly when a [FirstWeek.busyStretches]
         * stretch covers [now].
         */
        fun at(result: ShiftScheduleResult, now: Int): RosterState = when {
            FirstWeek.shiftInProgress(result, now) != null -> WORKING
            FirstWeek.busyStretches(result).any { it.covers(now) } -> SLEEPING
            else -> OFF
        }
    }
}

/** How a reminder behaves on the roster and during Time off (0.4). */
enum class ReminderClass {
    /** License, certification and trial reminders: always fire. */
    ESSENTIAL,
    /** Break, lunch and the planners' reminders: fire on the roster, quiet during Time off. */
    USER_TIMED,
    /** Check-in, streak, Three good things and the weekly recap: moved or skipped, quiet during Time off. */
    NON_URGENT;

    /** True when this class stays quiet while today is inside a Time off range. */
    val quietOnTimeOff: Boolean get() = this != ESSENTIAL

    /** True when this class moves out of a shift and its sleep window. */
    val movesOnRoster: Boolean get() = this == NON_URGENT
}

/** The move rule for non-urgent reminders (0.4): the evening rule, for every non-urgent kind. */
object QuietReminders {
    /**
     * When a non-urgent reminder planned for [minuteOfDay] on the day [day] days after today fires
     * (minutes from midnight today): at its time when no busy stretch covers it, else 1 hour after
     * the covering stretch ends if that is before 23:00 the same day, else null (skipped that day).
     */
    fun fireMinute(minuteOfDay: Int, day: Int, result: ShiftScheduleResult): Int? =
        FirstWeek.eveningReminderMinute(minuteOfDay, day, FirstWeek.busyStretches(result))

    fun fireMinute(minuteOfDay: Int, day: Int, busy: List<BusyStretch>): Int? =
        FirstWeek.eveningReminderMinute(minuteOfDay, day, busy)
}

/** A range of days off, both ends included (SB-10). */
data class TimeOffRange(val start: DayKey, val end: DayKey) {
    fun contains(day: DayKey): Boolean = day >= start && day <= end

    fun toValue(): Map<String, Any> = mapOf("start" to start.toString(), "end" to end.toString())

    companion object {
        fun fromValue(value: Map<String, Any?>): TimeOffRange? {
            val start = (value["start"] as? String)?.let(DayKey::parse) ?: return null
            val end = (value["end"] as? String)?.let(DayKey::parse) ?: return null
            return if (end < start) null else TimeOffRange(start, end)
        }

        /** The ranges as JSON, for storage on the phone. */
        fun encodeList(ranges: List<TimeOffRange>): String = Json.pretty(ranges.map { it.toValue() })

        /** Reads what [encodeList] wrote; anything unreadable gives an empty list (never a crash). */
        @Suppress("UNCHECKED_CAST")
        fun decodeList(text: String?): List<TimeOffRange> {
            if (text.isNullOrBlank()) return emptyList()
            return try {
                (JsonReader.parse(text) as List<Any?>).mapNotNull { (it as? Map<String, Any?>)?.let(::fromValue) }
            } catch (_: Exception) {
                emptyList()
            }
        }

        /** True when [day] is inside any of [ranges]. */
        fun covers(ranges: List<TimeOffRange>, day: DayKey): Boolean = ranges.any { it.contains(day) }

        /** The range covering [day], if any (the latest one if several do). */
        fun current(ranges: List<TimeOffRange>, day: DayKey): TimeOffRange? = ranges.lastOrNull { it.contains(day) }
    }
}

/** The free trial's dates (SB-08), from the store offer's free phase. */
object TrialOffer {
    /** [start] plus the ISO-8601 period of the free phase ("P7D", "P1W", "P1M", "P1Y"); null when it can't be read. */
    fun endDay(start: DayKey, isoPeriod: String?): DayKey? {
        if (isoPeriod.isNullOrBlank()) return null
        return try {
            val period = Period.parse(isoPeriod)
            if (period.isNegative || period.isZero) null else DayKey(start.date.plus(period))
        } catch (_: DateTimeParseException) {
            null
        }
    }

    /** The trial-ending reminder: 2 days before the end. */
    fun reminderDay(start: DayKey, end: DayKey): DayKey = maxOf(start, end.adding(-2))
}

object ShiftbloomTrust {
    /** "A", "A and B", "A, B and C" (the source rows, SB-01). */
    fun joinNames(names: List<String>): String = joinList(names, serialComma = false)

    /** Joins with commas and "and"; [serialComma] adds the comma before "and" for three or more. */
    fun joinList(items: List<String>, serialComma: Boolean): String = when (items.size) {
        0 -> ""
        1 -> items[0]
        2 -> "${items[0]} and ${items[1]}"
        else -> items.dropLast(1).joinToString(", ") + (if (serialComma) ", and " else " and ") + items.last()
    }

    /** The one-time rename of saved credential names to US spelling (SB-01). Only exact matches change. */
    private val LICENSE_RENAMES = mapOf("RN licence" to "RN license", "LPN/LVN licence" to "LPN/LVN license")

    fun usCredentialName(name: String): String = LICENSE_RENAMES[name] ?: name
}
