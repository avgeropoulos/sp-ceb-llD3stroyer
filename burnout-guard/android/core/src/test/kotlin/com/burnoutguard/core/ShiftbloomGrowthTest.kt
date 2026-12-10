package com.burnoutguard.core

import java.io.File
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Shiftbloom's growth features (docs/SHIFTBLOOM-GROWTH.md); the iOS tests check the same table. */
class ShiftbloomGrowthTest {
    @After
    fun reset() {
        Edition.current = Edition.GENERAL
        ContentLibrary.useBundled()
    }

    private fun day(text: String) = DayKey.parse(text)!!

    private data class Row(
        val name: String,
        val today: String,
        val asks: List<String>,
        val lastHardShift: String?,
        val todayMood: Int?,
        val streak: Int,
        val expected: Boolean,
        val firstOpen: String = "2026-12-01",
    )

    /** The spec's test table, every row (firstOpen 2026-12-01, moment goalMet). */
    private val table = listOf(
        Row("too early", "2026-12-03", emptyList(), null, 4, 5, false),
        Row("day 3 ok", "2026-12-04", emptyList(), null, 4, 3, true),
        Row("short streak", "2026-12-10", emptyList(), null, 4, 2, false),
        Row("asked 59 days ago", "2026-12-30", listOf("2026-11-01"), null, 4, 9, false),
        Row("asked 60 days ago", "2026-12-31", listOf("2026-11-01"), null, 4, 9, true),
        Row("three in a year", "2027-06-01", listOf("2026-07-01", "2026-10-01", "2027-01-15"), null, 5, 9, false),
        Row("hard shift yesterday", "2026-12-10", emptyList(), "2026-12-09", 4, 9, false),
        Row("hard shift 2 days ago", "2026-12-10", emptyList(), "2026-12-08", 4, 9, true),
        Row("low mood", "2026-12-10", emptyList(), null, 2, 9, false),
        Row("no mood yet", "2026-12-10", emptyList(), null, null, 9, true),
    )

    private fun Row.state() = ReviewState(
        firstOpen = day(firstOpen), asks = asks.map(::day), lastHardShift = lastHardShift?.let(::day),
        todayMood = todayMood, streak = streak,
    )

    @Test
    fun reviewPolicyMatchesTheSpecTable() {
        assertEquals(10, table.size)
        for (row in table) {
            assertEquals(row.name, row.expected, ReviewPolicy.shouldAsk(row.state(), ReviewMoment.GOAL_MET, day(row.today)))
        }
    }

    @Test
    fun theMomentDoesNotChangeTheRules() {
        for (row in table) for (moment in ReviewMoment.entries) {
            assertEquals("${row.name} at ${moment.id}", row.expected, ReviewPolicy.shouldAsk(row.state(), moment, day(row.today)))
        }
        assertEquals(listOf("goalMet", "levelUp", "milestone"), ReviewMoment.entries.map { it.id })
    }

    @Test
    fun reviewPolicyEdges() {
        val base = ReviewState(firstOpen = day("2026-12-01"), streak = 3)
        val today = day("2026-12-10")
        assertTrue(ReviewPolicy.shouldAsk(base, ReviewMoment.LEVEL_UP, today))
        // A hard shift today counts like yesterday; mood 1 like 2; mood 3 is fine.
        assertFalse(ReviewPolicy.shouldAsk(base.copy(lastHardShift = today), ReviewMoment.LEVEL_UP, today))
        assertFalse(ReviewPolicy.shouldAsk(base.copy(todayMood = 1), ReviewMoment.LEVEL_UP, today))
        assertTrue(ReviewPolicy.shouldAsk(base.copy(todayMood = 3), ReviewMoment.LEVEL_UP, today))
        // Two asks in the last year, the latest 60 or more days ago: one more is fine.
        val two = base.copy(asks = listOf(day("2026-03-01"), day("2026-08-01")))
        assertTrue(ReviewPolicy.shouldAsk(two, ReviewMoment.MILESTONE, today))
        // Asks older than a year no longer count.
        val old = base.copy(asks = listOf(day("2025-01-01"), day("2025-03-01"), day("2025-06-01")))
        assertTrue(ReviewPolicy.shouldAsk(old, ReviewMoment.MILESTONE, today))
    }

    @Test
    fun recordingAnAskKeepsTheLastYear() {
        val today = day("2026-12-10")
        assertEquals(
            listOf(day("2026-03-01"), today),
            ReviewPolicy.recording(listOf(day("2025-12-01"), day("2026-03-01")), today),
        )
        assertEquals(listOf(today), ReviewPolicy.recording(listOf(today), today))
    }

    @Test
    fun shareAndInviteText() {
        val link = "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html"
        assertEquals("Growing with Shiftbloom $link", ShiftbloomGrowth.shareText(link))
        assertEquals(
            "I've been using Shiftbloom to plan sleep around my shifts and keep burnout in check. Thought you might like it: $link",
            ShiftbloomGrowth.inviteText(link),
        )
        for (text in listOf(ShiftbloomGrowth.shareText(link), ShiftbloomGrowth.inviteText(link))) {
            assertFalse("no em dashes", text.contains('—'))
        }
    }

    @Test
    fun shareCardChips() {
        assertEquals(
            listOf("8 day streak", "320 care points", "6 milestones"),
            ShiftbloomGrowth.cardChips(streak = 8, total = 320, milestones = 6).map { it.text },
        )
        assertEquals(
            listOf(ShareCardChip.Kind.STREAK, ShareCardChip.Kind.POINTS, ShareCardChip.Kind.MILESTONES),
            ShiftbloomGrowth.cardChips(8, 320, 6).map { it.kind },
        )
        // Milestones only with 1 or more; "1 milestone" for one; no streak chip without a streak.
        assertEquals(listOf("1 day streak", "10 care points"), ShiftbloomGrowth.cardChips(1, 10, 0).map { it.text })
        assertEquals(listOf("3 day streak", "60 care points", "1 milestone"), ShiftbloomGrowth.cardChips(3, 60, 1).map { it.text })
        assertEquals(listOf("0 care points"), ShiftbloomGrowth.cardChips(0, 0, 0).map { it.text })
        assertEquals("Stage 4", ShiftbloomGrowth.cardLevelLine(4))
        assertEquals(
            "Leafy. Stage 4. 8 day streak. 320 care points. 6 milestones",
            ShiftbloomGrowth.cardSummary("Leafy", 4, ShiftbloomGrowth.cardChips(8, 320, 6)),
        )
    }

    @Test
    fun theShareLinkComesFromTheContentFileWithAFallback() {
        Edition.current = Edition.NURSE
        val bundled = ContentLibrary.bundled
        assertEquals("https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html", bundled.shareUrl)
        assertEquals(bundled.shareUrl, ShiftbloomGrowth.shareLink(bundled.shareUrl))
        assertEquals(ShiftbloomGrowth.FALLBACK_SHARE_LINK, ShiftbloomGrowth.shareLink(null))
        assertEquals(ShiftbloomGrowth.FALLBACK_SHARE_LINK, ShiftbloomGrowth.shareLink("  "))
        assertEquals(ShiftbloomGrowth.FALLBACK_SHARE_LINK, ShiftbloomGrowth.shareLink("http://example.com"))
        assertEquals("https://play.google.com/x", ShiftbloomGrowth.shareLink(" https://play.google.com/x "))
    }

    @Test
    fun contentFilesWithoutAShareLinkStillParse() {
        val dir = File(System.getProperty("contentFixtures"))
        val pack = ContentPack.decode(File(dir, "valid-newer.json").readBytes())
        assertNull(pack.shareUrl)
        assertTrue(pack.isUsable)
        assertNull(ContentLibrary.bundled.shareUrl)
    }
}
