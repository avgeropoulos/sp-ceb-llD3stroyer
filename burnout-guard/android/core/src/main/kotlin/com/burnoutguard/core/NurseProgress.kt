package com.burnoutguard.core

import java.time.format.TextStyle
import java.util.Locale

/*
 * Shiftbloom's care points, streaks with shields, levels and the growing plant
 * (docs/NURSE-PROGRESS.md). The reference is tools/nurse_progress_engine.py; the tests replay
 * evidence/golden/nurse_progress_cases.json, as the iOS tests do.
 */

/** What earns care points: the points each, and how many count on one day. */
enum class CareKind(val id: String, val points: Int, val perDay: Int) {
    /** Today's check-in. */
    CHECK_IN("checkIn", 10, 1),
    /** A finished breathing, paced breathing, muscle relaxation or body scan. */
    SESSION("session", 10, 2),
    /** A finished Unwind game. */
    UNWIND("unwind", 5, 2),
    /** Three good things saved. */
    GOOD_THINGS("goodThings", 10, 1),
    /** A shift sleep plan saved, or a shift added to My shifts. */
    SLEEP_PLAN("sleepPlan", 5, 1),
    /** After a hard shift completed. */
    HARD_SHIFT("hardShift", 10, 1),
    /** A burnout map result. */
    MAP_RESULT("mapResult", 20, 1),
    /** CE hours logged. */
    CE_LOGGED("ceLogged", 5, 1);

    companion object {
        fun byId(id: String): CareKind? = entries.firstOrNull { it.id == id }
    }
}

/** One action that earned (or could earn) points, on the local [date]. */
data class CareEvent(val date: DayKey, val kind: CareKind) {
    /** "2026-12-07:checkIn", as stored on the phone. */
    fun encode(): String = "$date:${kind.id}"

    companion object {
        fun decode(text: String): CareEvent? {
            val parts = text.trim().split(':')
            if (parts.size != 2) return null
            val date = DayKey.parse(parts[0]) ?: return null
            val kind = CareKind.byId(parts[1]) ?: return null
            return CareEvent(date, kind)
        }
    }
}

/** A level: its number (from 1), its name, the points it starts at and the next level's threshold. */
data class CareLevel(val level: Int, val name: String, val floor: Int, val next: Int)

/** The whole progress state on [today] (docs/NURSE-PROGRESS.md §2). */
data class CareProgress(
    val total: Int,
    val today: Int,
    val goal: Int,
    val goalMet: Boolean,
    val streak: Int,
    val bestStreak: Int,
    val shields: Int,
    /** Missed days a shield covered, oldest first. */
    val shieldedDays: List<DayKey>,
    /** True while the streak is above 0 and today has no points yet. */
    val atRisk: Boolean,
    val level: Int,
    val levelName: String,
    val levelFloor: Int,
    val nextLevelAt: Int,
    /** Points on each of the last 7 days, oldest first (today last). */
    val week: List<Int>,
)

/** What an action just did: points added, and whether it opens the goal moment or the level-up sheet. */
data class CareReward(
    val points: Int,
    /** Today's points first reached the goal: the goal moment, instead of the toast. */
    val goalMoment: Boolean,
    val today: Int,
    val goal: Int,
    val streak: Int,
    /** A shield was earned today (for the goal moment's extra line). */
    val shieldEarned: Boolean,
    /** The level before, when the level rose (else null). */
    val levelFrom: Int?,
    val level: Int,
    val levelName: String,
    /**
     * A quiet day (the date has a hard-shift entry, docs/SHIFTBLOOM-FIRST-WEEK.md A.1): the
     * event still counts, but nothing shows (no toast, no goal moment, no level-up sheet).
     */
    val quiet: Boolean = false,
    /** On a quiet day, the level before when the level rose: the level-up waits for a later date. */
    val heldLevelFrom: Int? = null,
)

object NurseProgress {
    val GOALS = listOf(10, 20, 30, 50)
    const val DEFAULT_GOAL = 20
    /** The source under "What earns care points": game elements in health apps add a small benefit in trials. */
    const val SOURCE_ID = "gamified-health-apps"
    const val SHIELD_EVERY = 7
    const val SHIELD_MAX = 2
    val LEVELS = listOf(0, 50, 150, 300, 500, 800, 1200, 1700, 2300, 3000, 4000, 5000)
    val LEVEL_NAMES = listOf(
        "Seed", "Sprout", "Seedling", "Leafy", "Budding", "Blooming", "Flourishing",
        "Thriving", "Rooted", "Evergreen", "Grove", "Forest",
    )

    /** The points of each day, with the per-day caps applied. */
    fun dayPoints(events: List<CareEvent>): Map<DayKey, Int> {
        val counts = HashMap<Pair<DayKey, CareKind>, Int>()
        val out = HashMap<DayKey, Int>()
        for (e in events) {
            val key = e.date to e.kind
            val n = counts[key] ?: 0
            if (n >= e.kind.perDay) continue
            counts[key] = n + 1
            out[e.date] = (out[e.date] ?: 0) + e.kind.points
        }
        return out
    }

    /** The level for [total] points. From 5000, "Forest", then "Forest 2" and up every 1000. */
    fun levelFor(total: Int): CareLevel {
        var i = 0
        while (i + 1 < LEVELS.size && total >= LEVELS[i + 1]) i++
        if (i == LEVELS.size - 1) {
            val extra = (total - LEVELS.last()) / 1000
            val floor = LEVELS.last() + extra * 1000
            val name = if (extra == 0) LEVEL_NAMES.last() else "${LEVEL_NAMES.last()} ${extra + 1}"
            return CareLevel(LEVELS.size + extra, name, floor, floor + 1000)
        }
        return CareLevel(i + 1, LEVEL_NAMES[i], LEVELS[i], LEVELS[i + 1])
    }

    /** The name of level [level] (from 1). */
    fun levelName(level: Int): String =
        if (level <= LEVELS.size) LEVEL_NAMES[level.coerceAtLeast(1) - 1] else "${LEVEL_NAMES.last()} ${level - LEVELS.size + 1}"

    /**
     * The progress on [today] with the daily [goal]. A day is active when it earned any points.
     * A missed day uses a shield when one is held (the streak carries on), otherwise the streak
     * ends. A shield is earned each time the streak reaches a multiple of 7 (at most 2 held).
     * Today, until it is active, neither adds to nor breaks the streak.
     *
     * Time off (docs/SHIFTBLOOM-TRUST.md SB-10, `time_off` in tools/nurse_progress_engine.py): a
     * day inside one of [timeOff] with points still counts; without points it is skipped (no
     * break, no shield used). Today inside time off is never at risk.
     */
    fun progress(events: List<CareEvent>, today: DayKey, goal: Int, timeOff: List<TimeOffRange> = emptyList()): CareProgress {
        val pts = dayPoints(events)
        val total = pts.filterKeys { it <= today }.values.sum()
        var streak = 0
        var best = 0
        var shields = 0
        val used = mutableListOf<DayKey>()
        if (pts.isNotEmpty()) {
            var d = pts.keys.min()
            while (d <= today) {
                if ((pts[d] ?: 0) > 0) {
                    streak++
                    best = maxOf(best, streak)
                    if (streak % SHIELD_EVERY == 0) shields = minOf(SHIELD_MAX, shields + 1)
                } else if (d < today && TimeOffRange.covers(timeOff, d)) {
                    // Paused: no break, no shield used.
                } else if (d < today) {
                    if (streak > 0 && shields > 0) {
                        shields--
                        used += d
                    } else {
                        streak = 0
                    }
                }
                d = d.adding(1)
            }
        }
        val todayPts = pts[today] ?: 0
        val level = levelFor(total)
        val weekStart = today.adding(-6)
        return CareProgress(
            total = total, today = todayPts, goal = goal, goalMet = todayPts >= goal,
            streak = streak, bestStreak = best, shields = shields, shieldedDays = used,
            atRisk = streak > 0 && todayPts == 0 && !TimeOffRange.covers(timeOff, today),
            level = level.level, levelName = level.name, levelFloor = level.floor, nextLevelAt = level.next,
            week = (0 until 7).map { pts[weekStart.adding(it)] ?: 0 },
        )
    }

    /** True when a shield was earned today: today's points took the streak to a multiple of 7 with room for one more. */
    fun shieldEarnedToday(events: List<CareEvent>, today: DayKey, goal: Int, timeOff: List<TimeOffRange> = emptyList()): Boolean =
        progress(events, today, goal, timeOff).shields > progress(events.filter { it.date != today }, today, goal, timeOff).shields

    /**
     * What adding [event] to [before] did: the points it added (0 when the day's cap for its kind
     * is already reached), whether it opens the goal moment (today's points reach the goal and the
     * moment was not shown on this day yet) and the level before when the level rose above
     * [levelSeen] (the highest level already celebrated). Null when it added nothing.
     *
     * [quiet]: the day has a hard-shift entry. The points still count, but there is no goal
     * moment and no level-up ([CareReward.quiet] hides the toast too); a level that rose is kept
     * in [CareReward.heldLevelFrom] for [pendingLevelUp] on a later date.
     */
    fun reward(
        before: List<CareEvent>,
        event: CareEvent,
        today: DayKey,
        goal: Int,
        goalMomentDay: DayKey?,
        levelSeen: Int,
        quiet: Boolean = false,
        timeOff: List<TimeOffRange> = emptyList(),
    ): CareReward? {
        val after = before + event
        val was = progress(before, today, goal, timeOff)
        val now = progress(after, today, goal, timeOff)
        val points = now.total - was.total
        if (points <= 0) return null
        val rose = if (now.level > was.level && now.level > levelSeen) was.level else null
        if (quiet) {
            return CareReward(
                points = points, goalMoment = false, today = now.today, goal = goal, streak = now.streak,
                shieldEarned = false, levelFrom = null, level = now.level, levelName = now.levelName,
                quiet = true, heldLevelFrom = rose,
            )
        }
        val goalMoment = now.goalMet && event.date == today && goalMomentDay != today
        return CareReward(
            points = points, goalMoment = goalMoment, today = now.today, goal = goal, streak = now.streak,
            shieldEarned = goalMoment && shieldEarnedToday(after, today, goal, timeOff),
            levelFrom = rose,
            level = now.level, levelName = now.levelName,
        )
    }

    /**
     * A level-up held back on a quiet day, to show when the app opens: the level celebrated last
     * ([levelSeen]) when [progress] is above it, unless [quietToday] (today has a hard-shift entry
     * too). Quiet rewards leave [levelSeen] where it was, so the rise waits for a later date.
     */
    fun pendingLevelUp(progress: CareProgress, levelSeen: Int, quietToday: Boolean): Int? =
        if (!quietToday && progress.level > levelSeen) levelSeen.coerceAtLeast(1) else null

    /** The most recent missed day a shield covered in the last 7 days, if it was not shown yet ([seen] is the last one shown). */
    fun shieldToShow(progress: CareProgress, today: DayKey, seen: DayKey?): DayKey? =
        progress.shieldedDays.lastOrNull()?.takeIf { it >= today.adding(-7) && it < today && (seen == null || it > seen) }

    /** The evening reminder goes out only while there is a streak and today has no points yet. */
    fun remindsTonight(progress: CareProgress): Boolean = progress.streak > 0 && progress.today == 0

    /**
     * The events rebuilt once, when the feature first ships, from data already stored: one per
     * check-in date, per breathing-log day (a session), per good-things entry, per hard-shift
     * entry, per map result date and per CE entry date. Unwind and sleep plans only count from
     * then on. Days and kinds already in [existing] are not added again. Oldest first.
     */
    fun backfill(
        existing: List<CareEvent> = emptyList(),
        checkIns: Collection<DayKey> = emptyList(),
        breathingDays: Collection<DayKey> = emptyList(),
        goodThings: Collection<DayKey> = emptyList(),
        hardShifts: Collection<DayKey> = emptyList(),
        mapResults: Collection<DayKey> = emptyList(),
        ceEntries: Collection<DayKey> = emptyList(),
    ): List<CareEvent> {
        val have = existing.map { it.date to it.kind }.toSet()
        val rebuilt = listOf(
            CareKind.CHECK_IN to checkIns, CareKind.SESSION to breathingDays, CareKind.GOOD_THINGS to goodThings,
            CareKind.HARD_SHIFT to hardShifts, CareKind.MAP_RESULT to mapResults, CareKind.CE_LOGGED to ceEntries,
        ).flatMap { (kind, days) -> days.toSortedSet().map { CareEvent(it, kind) } }
            .filter { (it.date to it.kind) !in have }
        return (existing + rebuilt).sortedWith(compareBy<CareEvent> { it.date }.thenBy { it.kind.id })
    }

    // -----------------------------------------------------------------------------------------
    // Wording
    // -----------------------------------------------------------------------------------------

    /** The bar's line: "{total - floor} of {next - floor} to {next name}". */
    fun barLine(progress: CareProgress): String =
        "${progress.total - progress.levelFloor} of ${progress.nextLevelAt - progress.levelFloor} to ${levelFor(progress.nextLevelAt).name}"

    /** The bar's fill, 0 to 1. */
    fun barFraction(progress: CareProgress): Float =
        ((progress.total - progress.levelFloor).toFloat() / (progress.nextLevelAt - progress.levelFloor)).coerceIn(0f, 1f)

    /** "{streak} day streak", or "Start a streak today" at 0. */
    fun streakText(streak: Int): String = if (streak == 0) "Start a streak today" else "$streak day streak"

    /** "1 shield", "2 shields". */
    fun shieldsText(shields: Int): String = if (shields == 1) "1 shield" else "$shields shields"

    const val AT_RISK = "Any small step today keeps your streak."

    /** The toast: "+10 care points". */
    fun toastText(points: Int): String = "+$points care points"

    const val GOAL_MET = "Daily goal met!"
    const val SHIELD_EARNED = "You earned a shield. It protects your streak on a day you can't make it."

    /** The goal ring for screen readers: "10 of 20 care points today". */
    fun ringDescription(today: Int, goal: Int): String = "$today of $goal care points today"

    /** The plant for screen readers: "Your plant: Leafy, stage 4". Plant levels are called stages; burnout keeps "Level". */
    fun plantLabel(name: String, level: Int): String = "Your plant: $name, stage $level"

    /** "Stage 4: Leafy" on Your progress. */
    fun levelLine(progress: CareProgress): String = "Stage ${progress.level}: ${progress.levelName}"

    /** The small caption under the goal ring on Today's strip. */
    const val RING_CAPTION = "Today"

    /** "You grew to Blooming!" */
    fun levelUpTitle(name: String): String = "You grew to $name!"

    /** The level-up sheet's line for [level] (Forest and up share one). */
    fun levelUpLine(level: Int): String = when (level) {
        2 -> "Small steps add up."
        3 -> "You keep showing up for yourself."
        4 -> "This is becoming a habit."
        5 -> "Something good is starting."
        6 -> "Look at you bloom."
        7 -> "Steady care, real growth."
        8 -> "You make looking after yourself look easy."
        9 -> "Deep roots carry you through hard weeks."
        10 -> "Through every season."
        11 -> "You've grown a whole grove."
        else -> if (level >= 12) "A forest of good days." else ""
    }

    /** Today's quiet row after a shield was used: "A shield kept your streak going on Tuesday. Rest matters too." */
    fun shieldUsedText(day: DayKey, locale: Locale = Locale.US): String =
        "A shield kept your streak going on ${day.date.dayOfWeek.getDisplayName(TextStyle.FULL, locale)}. Rest matters too."

    /** The evening reminder's title: "Keep your 6 day streak going". */
    fun reminderTitle(streak: Int): String = "Keep your $streak day streak going"

    const val REMINDER_BODY = "A one-minute check-in or a few slow breaths is enough."

    /** The reminder's hour and minute (19:00). */
    const val REMINDER_HOUR = 19
    const val REMINDER_MINUTE = 0
}
