package com.burnoutguard.core

import kotlin.math.abs

/*
 * Your month (docs/NURSE-MONTH.md part 1), Shiftbloom only. A recap of the
 * calendar month so far, from data already on the phone. The same rules and wording as
 * Sources/BurnoutGuardCore/MonthRecap.swift; MonthRecapTest mirrors MonthRecapTests.swift.
 */
data class MonthRecap(
    /** "December". Fixed English names, like the rest of the recap's wording. */
    val monthName: String,
    /** The bold sentence above the rows, or the "check in a few more days" line when [isEarly]. */
    val headline: String,
    val rows: List<Row>,
    /** Fewer than 3 check-ins in the window: only the check-ins row, and [headline] is the plain line below it. */
    val isEarly: Boolean,
) {
    data class Row(val label: String, val value: String)

    /** One summary for TalkBack: the title and month, the headline, then each row. */
    val accessibilitySummary: String
        get() {
            val parts = listOf("$TITLE, $monthName.") +
                (if (isEarly) emptyList() else listOf(headline)) +
                rows.map { "${it.label}: ${it.value}." } +
                (if (isEarly) listOf(headline) else emptyList())
            return parts.joinToString(" ")
        }

    companion object {
        const val TITLE = "Your month"
        const val EARLY_LINE = "Check in a few more days to see your month take shape."
        /** The check-in's 0 to 100 summary is the "day strain" (docs/SHIFTBLOOM-TRUST.md SB-02b). */
        const val DAY_STRAIN_LABEL = "Average day strain"
        const val MAP_LABEL = "Burnout map score"
        internal const val MINIMUM_CHECK_INS = 3
        internal const val MAX_ROWS = 7
        internal const val STRAIN_GAP = 2
        internal const val MAP_DROP = 5
        internal const val HABIT_DAYS = 20
        internal const val GOOD_THINGS_MANY = 10

        internal val MONTH_NAMES = listOf(
            "January", "February", "March", "April", "May", "June", "July",
            "August", "September", "October", "November", "December",
        )

        /**
         * The recap for the month containing [today], from the 1st to today, against the whole
         * previous month.
         *
         * @param hardShifts the dates of saved "After a hard shift" entries.
         * @param sessions the breathing log: one day per day with a finished session (breathing,
         *   paced breathing, muscle relaxation or body scan). Each day counts once.
         */
        fun make(
            today: DayKey,
            checkIns: List<CheckIn>,
            goodThings: List<GoodThingsEntry>,
            sessions: List<DayKey>,
            mapResults: List<NurseMapResult>,
            hardShifts: List<DayKey> = emptyList(),
        ): MonthRecap {
            val monthName = MONTH_NAMES[today.month.coerceIn(1, 12) - 1]
            val (previousYear, previousMonth) = previousMonth(today)
            fun inWindow(day: DayKey) = day.year == today.year && day.month == today.month && day <= today

            val month = checkIns.filter { inWindow(it.day) }
            val last = checkIns.filter { it.day.year == previousYear && it.day.month == previousMonth }
            val n = month.map { it.day }.toSet().size
            val d = today.day
            val checkInRow = Row("Check-ins", "$n of $d ${if (d == 1) "day" else "days"}")

            if (n < MINIMUM_CHECK_INS) {
                return MonthRecap(monthName, EARLY_LINE, listOf(checkInRow), isEarly = true)
            }

            val rows = mutableListOf(checkInRow)

            // Strain: the same per-check-in score as Trends (CheckIn.strain), averaged the same way.
            val strain = TrendAnalyzer.mean(month.map { it.strain }) ?: 0.0
            val lastStrain = TrendAnalyzer.mean(last.map { it.strain })
            val change = lastStrain?.let { strain - it }
            rows += Row(DAY_STRAIN_LABEL, strainValue(strain, change))

            val shifts = month.filter { it.workedShift }
            if (shifts.isNotEmpty()) {
                val nights = shifts.count { it.shift == ShiftType.NIGHT }
                val long = shifts.count { it.shiftLength == ShiftLength.TWELVE_PLUS }
                rows += Row("Shifts", shiftsValue(shifts.size, nights, long))
            }

            val answered = shifts.filter { it.tookLunchBreak != null }
            if (answered.isNotEmpty()) {
                val breaks = answered.count { it.tookLunchBreak == true }
                rows += Row("Meal breaks", "$breaks of ${answered.size} ${if (answered.size == 1) "shift" else "shifts"}")
            }

            val good = goodThings.filter { inWindow(it.date) }.sumOf { it.items.size }
            if (good >= 1) rows += Row("Three good things", "$good noted")

            // After a hard shift (docs/NURSE-TOOLS.md part 3): saved entries in the window, one per date.
            val hard = hardShifts.filter(::inWindow).toSet().size
            if (hard >= 1) rows += Row("Hard shifts", "$hard")

            val recovery = sessions.filter(::inWindow).toSet().size
            if (recovery >= 1) rows += Row("Recovery sessions", "$recovery")

            // sortedBy is stable, like Swift's sort on these dates.
            val maps = mapResults.filter { inWindow(it.date) }.sortedBy { it.date }
            var mapFall = 0
            if (maps.size >= 2) {
                val a = NurseMap.rounded(maps.first().cbiScore)
                val b = NurseMap.rounded(maps.last().cbiScore)
                mapFall = a - b
                rows += Row(MAP_LABEL, "$a to $b")
            }

            val headline = when {
                mapFall >= MAP_DROP -> "Your map score came down $mapFall points this month."
                change != null && change < 0 && whole(-change) >= STRAIN_GAP -> "A lighter month than the last one."
                n >= HABIT_DAYS -> "You checked in on $n days this month. That's a strong habit."
                good >= GOOD_THINGS_MANY -> "$good good things noted this month."
                else -> "Here's your month so far."
            }

            return MonthRecap(monthName, headline, rows.take(MAX_ROWS), isEarly = false)
        }

        /** "12 shifts: 4 nights, 3 of them 12 hours or longer", with "1 shift" and "1 night" for one. */
        fun shiftsValue(shifts: Int, nights: Int, long: Int): String {
            val s = if (shifts == 1) "1 shift" else "$shifts shifts"
            val n = if (nights == 1) "1 night" else "$nights nights"
            return "$s: $n, $long of them 12 hours or longer"
        }

        /** "41, down 3 from last month (lighter)", "41, up 3 from last month (tougher)", "41, about the same as last month", or "41" with no last month. */
        fun strainValue(strain: Double, change: Double?): String {
            val a = "${whole(strain)}"
            if (change == null) return a
            val x = whole(abs(change))
            if (x < STRAIN_GAP) return "$a, about the same as last month"
            return a + if (change < 0) ", down $x from last month (lighter)" else ", up $x from last month (tougher)"
        }

        internal fun previousMonth(day: DayKey): Pair<Int, Int> =
            if (day.month == 1) (day.year - 1) to 12 else day.year to (day.month - 1)

        internal fun whole(x: Double): Int = roundHalfAwayFromZero(x).toInt()
    }
}
