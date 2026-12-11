package com.burnoutguard.app

import com.burnoutguard.app.data.NurseProgressRecord
import com.burnoutguard.core.CareKind
import com.burnoutguard.core.CareReward
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseProgress

/*
 * Shiftbloom's care points (docs/NURSE-PROGRESS.md): what the app adds around :core's
 * NurseProgress.
 */

/**
 * The streak reminder's title and body on [today], or null when nothing should be sent: no
 * streak, or the user has already earned points today.
 */
fun streakReminderText(record: NurseProgressRecord, today: DayKey): Pair<String, String>? {
    val progress = NurseProgress.progress(record.events, today, record.goal, record.timeOff)
    if (!NurseProgress.remindsTonight(progress)) return null
    return NurseProgress.reminderTitle(progress.streak) to NurseProgress.REMINDER_BODY
}

/** What shows after an action, one at a time: the toast, the goal moment, then the level-up sheet. */
sealed interface CareMoment {
    /** "+10 care points" for about 2 seconds. */
    data class Toast(val points: Int, val level: Int) : CareMoment

    /** The once-a-day goal moment. */
    data class GoalMet(val today: Int, val goal: Int, val streak: Int, val shieldEarned: Boolean) : CareMoment

    /** The level-up sheet, from the old level to the new one. */
    data class LevelUp(val from: Int, val to: Int, val name: String) : CareMoment
}

/** The moments an action's reward shows, in order. None on a quiet (hard-shift) day. */
fun CareReward.moments(): List<CareMoment> = if (quiet) emptyList() else buildList {
    add(if (goalMoment) CareMoment.GoalMet(today, goal, streak, shieldEarned) else CareMoment.Toast(points, level))
    levelFrom?.let { add(CareMoment.LevelUp(it, level, levelName)) }
}

/** The rows of "What earns care points" (docs/NURSE-PROGRESS.md §1), in plain words: a string resource and the kind. */
val CARE_POINT_ROWS: List<Pair<Int, CareKind>> = listOf(
    R.string.progress_earn_check_in to CareKind.CHECK_IN,
    R.string.progress_earn_session to CareKind.SESSION,
    R.string.progress_earn_unwind to CareKind.UNWIND,
    R.string.progress_earn_good_things to CareKind.GOOD_THINGS,
    R.string.progress_earn_sleep_plan to CareKind.SLEEP_PLAN,
    R.string.progress_earn_hard_shift to CareKind.HARD_SHIFT,
    R.string.progress_earn_map to CareKind.MAP_RESULT,
    R.string.progress_earn_ce to CareKind.CE_LOGGED,
)
