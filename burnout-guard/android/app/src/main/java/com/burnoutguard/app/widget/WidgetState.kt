package com.burnoutguard.app.widget

import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.TrendAnalyzer

/**
 * What the home-screen widget shows (PRODUCT-v3 "Android home-screen widget").
 * Private by design: only whether today has a check-in and the streak, never
 * scores, moods or nudges.
 */
sealed interface WidgetState {
    /** "Good morning" and a "Check in" button. */
    data object NotCheckedIn : WidgetState

    /** "Checked in today", and "{n} mornings in a row" when [streak] is not null. */
    data class CheckedIn(val streak: Int?) : WidgetState

    /** The same, with no streak line when [simpleMode] is on (Shiftbloom's Simple mode, SB-10). */
    fun withoutStreak(simpleMode: Boolean): WidgetState = if (simpleMode && this is CheckedIn) CheckedIn(null) else this

    companion object {
        /** The streak line is hidden below 2 mornings. */
        fun of(checkedInToday: Boolean, streak: Int): WidgetState =
            if (!checkedInToday) NotCheckedIn else CheckedIn(streak.takeIf { it >= 2 })

        fun of(checkIns: List<CheckIn>, today: DayKey): WidgetState {
            val checkedIn = checkIns.any { it.day == today }
            val streak = if (checkedIn) TrendAnalyzer.report(checkIns, today).checkInStreak else 0
            return of(checkedIn, streak)
        }
    }
}
