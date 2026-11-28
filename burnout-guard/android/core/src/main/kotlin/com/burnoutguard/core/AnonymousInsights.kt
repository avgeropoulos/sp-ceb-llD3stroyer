package com.burnoutguard.core

import java.time.temporal.IsoFields
import java.util.Locale

/**
 * The only thing that could ever leave the device, and only after the user
 * opts in. It is deliberately coarse: one row per week, rounded averages and
 * ranges, no identifiers, no dates finer than the week, no free text.
 */
data class AnonymousWeeklyInsight(
    val schema: Int = 1,
    /** ISO week, for example "2026-W48". */
    val week: String,
    /** Broad field chosen by the user (for example "Nursing"), or null. */
    val field: String?,
    val checkInRange: String,
    val averageSleep: Double,
    val averageEnergy: Double,
    val averageMood: Double,
    val downtimeRange: String,
) {
    /**
     * The exact JSON that would be sent, with the same field names the iOS app
     * sends. `field` is left out when the user has not chosen one.
     */
    fun toJson(): String {
        val members = mutableListOf<Pair<String, String>>()
        members += "schema" to schema.toString()
        members += "week" to Json.string(week)
        if (field != null) members += "field" to Json.string(field)
        members += "checkInRange" to Json.string(checkInRange)
        members += "averageSleep" to Json.number(averageSleep)
        members += "averageEnergy" to Json.number(averageEnergy)
        members += "averageMood" to Json.number(averageMood)
        members += "downtimeRange" to Json.string(downtimeRange)
        return members.joinToString(separator = ",", prefix = "{", postfix = "}") { (name, value) ->
            "${Json.string(name)}:$value"
        }
    }

    companion object {
        /** Returns null unless the week has enough check-ins to be meaningful. */
        fun build(checkIns: List<CheckIn>, today: DayKey, field: String?): AnonymousWeeklyInsight? {
            val week = checkIns.filter { today.daysSince(it.day) in 0 until 7 }
            if (week.size < 4) return null

            val label = String.format(
                Locale.ROOT,
                "%04d-W%02d",
                today.date.get(IsoFields.WEEK_BASED_YEAR),
                today.date.get(IsoFields.WEEK_OF_WEEK_BASED_YEAR),
            )

            fun roundedHalf(values: List<Int>): Double {
                val mean = values.sum().toDouble() / values.size.toDouble()
                return roundHalfAwayFromZero(mean * 2) / 2
            }

            val downtime = week.count { it.hadDowntime }
            val trimmedField = field?.trim(::isWhitespaceOrNewline)

            return AnonymousWeeklyInsight(
                week = label,
                field = if (trimmedField.isNullOrEmpty()) null else trimmedField,
                checkInRange = if (week.size <= 5) "4-5" else "6-7",
                averageSleep = roundedHalf(week.map { it.sleep }),
                averageEnergy = roundedHalf(week.map { it.energy }),
                averageMood = roundedHalf(week.map { it.mood }),
                downtimeRange = if (downtime <= 2) "0-2" else if (downtime <= 5) "3-5" else "6-7",
            )
        }

        /** The same characters the iOS app trims: Unicode spaces, tab to carriage return, and next-line. */
        private fun isWhitespaceOrNewline(char: Char): Boolean =
            Character.isSpaceChar(char) || char in '\u0009'..'\u000D' || char == '\u0085'
    }
}

/** Fields offered during setup. Broad on purpose so a choice can't single anyone out. */
enum class ProfessionalField(val rawValue: String) {
    MEDICINE("Medicine"),
    NURSING("Nursing"),
    LAW("Law"),
    FIRST_RESPONSE("First response"),
    TECHNOLOGY("Technology"),
    OTHER("Other");

    companion object {
        fun fromRawValue(rawValue: String): ProfessionalField? = entries.firstOrNull { it.rawValue == rawValue }
    }
}
