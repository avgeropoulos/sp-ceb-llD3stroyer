package com.burnoutguard.core

/*
 * Shiftbloom's growth features (docs/SHIFTBLOOM-GROWTH.md), nurse app only: when to ask for a
 * store review, the share card's wording and the invite text. The iOS app has the same rules in
 * ShiftbloomGrowth.swift. Nothing here holds health data: the share card shows only the level,
 * the streak, care points and the number of milestones, never a burnout score, a map position,
 * a mood, a sleep answer, a hard shift, pay or shift times.
 */

/** The happy moment the review prompt may follow. */
enum class ReviewMoment(val id: String) {
    /** The goal moment was dismissed. */
    GOAL_MET("goalMet"),

    /** "Keep going" was tapped on the level-up sheet. */
    LEVEL_UP("levelUp"),

    /** The New milestone row was tapped. */
    MILESTONE("milestone"),
}

/** What the review policy looks at. */
data class ReviewState(
    val firstOpen: DayKey,
    /** The dates of earlier asks. */
    val asks: List<DayKey> = emptyList(),
    /** The date of the last hard-shift entry, or null. */
    val lastHardShift: DayKey? = null,
    /** Today's mood answer from 1 to 5, or null before today's check-in. */
    val todayMood: Int? = null,
    /** The current care points streak. */
    val streak: Int,
)

object ReviewPolicy {
    const val MIN_DAYS_SINCE_FIRST_OPEN = 3
    const val MIN_STREAK = 3
    const val DAYS_BETWEEN_ASKS = 60
    const val MAX_ASKS_PER_YEAR = 3

    /**
     * True only when every rule holds: at least 3 days since the first open, a streak of 3 or
     * more, no ask in the last 60 days, fewer than 3 asks in the last 365 days, no hard-shift
     * entry today or yesterday, and today's mood (when answered) is not 1 or 2. The moment does
     * not change the rules.
     */
    @Suppress("UNUSED_PARAMETER")
    fun shouldAsk(state: ReviewState, moment: ReviewMoment, today: DayKey): Boolean {
        if (today.daysSince(state.firstOpen) < MIN_DAYS_SINCE_FIRST_OPEN) return false
        if (state.streak < MIN_STREAK) return false
        val ages = state.asks.map { today.daysSince(it) }
        if (ages.any { it < DAYS_BETWEEN_ASKS }) return false
        if (ages.count { it < 365 } >= MAX_ASKS_PER_YEAR) return false
        state.lastHardShift?.let { if (today.daysSince(it) <= 1) return false }
        state.todayMood?.let { if (it <= 2) return false }
        return true
    }

    /** The asks after one on [today], keeping only the last 365 days, oldest first. */
    fun recording(asks: List<DayKey>, today: DayKey): List<DayKey> =
        (asks + today).filter { today.daysSince(it) < 365 }.distinct().sorted()
}

/** One rounded chip on the share card. */
data class ShareCardChip(val kind: Kind, val text: String) {
    enum class Kind { STREAK, POINTS, MILESTONES }
}

object ShiftbloomGrowth {
    const val APP_NAME = "Shiftbloom"

    /** Where share cards and invites link when the content file has no share link. */
    const val FALLBACK_SHARE_LINK = "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html"

    /** The card's size in pixels, rendered at 1x. */
    const val CARD_WIDTH = 1080
    const val CARD_HEIGHT = 1350
    const val CARD_CORNER_RADIUS = 64f
    const val CARD_PLANT_HEIGHT = 520f
    const val CARD_FILE_NAME = "Shiftbloom-progress.png"

    /** The content file's share link when it is a web link, otherwise the website page. */
    fun shareLink(share: String?): String {
        val link = share?.trim()
        return if (link != null && link.startsWith("https://")) link else FALLBACK_SHARE_LINK
    }

    /** "Growing with Shiftbloom {link}" */
    fun shareText(link: String): String = "Growing with Shiftbloom $link"

    /** The invite's message. */
    fun inviteText(link: String): String =
        "I've been using Shiftbloom to plan sleep around my shifts and keep burnout in check. Thought you might like it: $link"

    /** "Stage {n}" under the plant stage name (plant levels are called stages, docs/SHIFTBLOOM-FIRST-WEEK.md C.9). */
    fun cardLevelLine(level: Int): String = "Stage $level"

    /**
     * Up to 3 chips: "{streak} day streak" (while there is a streak), "{total} care points", and
     * "{milestones} milestones" only with 1 or more ("1 milestone" for one).
     */
    fun cardChips(streak: Int, total: Int, milestones: Int): List<ShareCardChip> = buildList {
        if (streak > 0) add(ShareCardChip(ShareCardChip.Kind.STREAK, "$streak day streak"))
        add(ShareCardChip(ShareCardChip.Kind.POINTS, "$total care points"))
        if (milestones > 0) {
            add(ShareCardChip(ShareCardChip.Kind.MILESTONES, if (milestones == 1) "1 milestone" else "$milestones milestones"))
        }
    }

    /** The card's description for screen readers and the share preview: the level and the chips. */
    fun cardSummary(levelName: String, level: Int, chips: List<ShareCardChip>): String =
        (listOf(levelName, cardLevelLine(level)) + chips.map { it.text }).joinToString(". ")
}
