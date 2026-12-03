package com.burnoutguard.core

/**
 * The Sunday "week in review": the last 7 days (today and the 6 before)
 * compared with the 7 days before that. The iOS app has the same rules in
 * WeekReview.swift; both test suites check the same examples.
 */
data class WeekReview(
    val firstDay: DayKey,
    val lastDay: DayKey,
    val checkIns: Int,
    val averageStrain: Double?,
    val previousAverageStrain: Double?,
    val averageSleep: Double?,
    val averageEnergy: Double?,
    val averageMood: Double?,
    val downtimeDays: Int,
    val lunchAnswered: Int,
    val lunchBreakDays: Int,
    val breathingSessions: Int,
    /** Nurse edition: shifts worked this week, and how many were nights or 12+ hours. */
    val shiftsWorked: Int,
    val nightShifts: Int,
    val longShifts: Int,
    val stayedLateShifts: Int,
    /** Only when there are at least 2 check-ins and they differ. Ties go to the earlier day. */
    val lightestDay: DayKey?,
    val heaviestDay: DayKey?,
    val headline: Headline,
    val focus: Focus,
) {
    enum class Headline { NO_CHECK_INS, FIRST_WEEK, LIGHTER, SIMILAR, HEAVIER }

    /** One suggestion for next week. */
    enum class Focus { CHECK_IN, DOWNTIME, SLEEP, LUNCH, KEEP_GOING }

    companion object {
        fun make(checkIns: List<CheckIn>, breathingDays: Collection<DayKey> = emptyList(), today: DayKey): WeekReview {
            val sorted = checkIns.sortedBy { it.day }
            val thisWeek = sorted.filter { today.daysSince(it.day) in 0..6 }
            val lastWeek = sorted.filter { today.daysSince(it.day) in 7..13 }
            fun mean(xs: List<Double>): Double? = if (xs.isEmpty()) null else xs.sum() / xs.size

            val strain = mean(thisWeek.map { it.strain })
            val previous = mean(lastWeek.map { it.strain })
            val headline = when {
                thisWeek.isEmpty() -> Headline.NO_CHECK_INS
                strain != null && previous != null -> {
                    val change = strain - previous
                    when {
                        change <= -5 -> Headline.LIGHTER
                        change >= 5 -> Headline.HEAVIER
                        else -> Headline.SIMILAR
                    }
                }
                else -> Headline.FIRST_WEEK
            }

            var lightest: DayKey? = null
            var heaviest: DayKey? = null
            if (thisWeek.size >= 2) {
                val lo = thisWeek.minOf { it.strain }
                val hi = thisWeek.maxOf { it.strain }
                if (hi > lo) {
                    lightest = thisWeek.first { it.strain == lo }.day
                    heaviest = thisWeek.first { it.strain == hi }.day
                }
            }

            val downtime = thisWeek.count { it.hadDowntime }
            val lunchAnswered = thisWeek.count { it.tookLunchBreak != null }
            val lunchDays = thisWeek.count { it.tookLunchBreak == true }
            val sleep = mean(thisWeek.map { it.sleep.toDouble() })
            val focus = when {
                thisWeek.isEmpty() -> Focus.CHECK_IN
                downtime * 2 < thisWeek.size -> Focus.DOWNTIME
                sleep != null && sleep < 3 -> Focus.SLEEP
                lunchAnswered >= 3 && lunchDays * 2 < lunchAnswered -> Focus.LUNCH
                else -> Focus.KEEP_GOING
            }

            return WeekReview(
                firstDay = today.adding(-6), lastDay = today,
                checkIns = thisWeek.size,
                averageStrain = strain, previousAverageStrain = previous,
                averageSleep = sleep,
                averageEnergy = mean(thisWeek.map { it.energy.toDouble() }),
                averageMood = mean(thisWeek.map { it.mood.toDouble() }),
                downtimeDays = downtime, lunchAnswered = lunchAnswered, lunchBreakDays = lunchDays,
                breathingSessions = breathingDays.toSet().count { today.daysSince(it) in 0..6 },
                shiftsWorked = thisWeek.count { it.workedShift },
                nightShifts = thisWeek.count { it.shift == ShiftType.NIGHT },
                longShifts = thisWeek.count { it.workedShift && it.shiftLength == ShiftLength.TWELVE_PLUS },
                stayedLateShifts = thisWeek.count { it.workedShift && it.stayedLate == true },
                lightestDay = lightest, heaviestDay = heaviest,
                headline = headline, focus = focus,
            )
        }
    }
}
