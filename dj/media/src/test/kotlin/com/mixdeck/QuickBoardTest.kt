package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.NowPlaying
import com.mixdeck.engine.TrackProfile
import com.mixdeck.engine.Twists
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class QuickBoardTest {
    private fun yt(id: String) = YtResult("https://www.youtube.com/watch?v=$id", id, "Song $id", "Artist $id", 200)
    private fun like(id: String) = QuickBoard.Find(yt(id))
    private fun twist(id: String) = QuickBoard.Find(yt(id), Twists.BUCKETS.first())
    private fun profile(id: String, bpm: Double, key: String, energy: Float) =
        TrackProfile("yt_$id", "Song $id", "Artist $id", bpm, MusicalKey.fromCamelot(key), 0.8f, energy, null, 200.0)

    private val now = NowPlaying(TrackProfile("seed", "Seed", "Seed Artist", 120.0, MusicalKey.fromCamelot("8A"), 0.8f, 6f, null, 200.0), 0.0)

    @Test fun aTwistIsLookedAtAfterEveryThreeOthers() {
        val b = QuickBoard()
        b.add((1..7).map { like("l$it") })
        assertEquals("l1", b.next()?.id)
        b.add((1..3).map { twist("t$it") }) // they're found a little later
        assertEquals(listOf("l2", "l3", "t1", "l4", "l5", "l6", "t2", "l7", "t3", null), List(10) { b.next()?.id })
        b.add(listOf(twist("t4"), twist("t5")))
        assertEquals(listOf("t4", "t5"), List(2) { b.next()?.id }, "nothing else to look at")
    }

    @Test fun countsTheTwistsThatFitOrMay() {
        val b = QuickBoard()
        b.add(listOf(like("a"), twist("good"), twist("bad"), twist("lost"), twist("waits")))
        assertEquals(4, b.twists(now, Direction.KEEP))
        b.done("a", profile("a", 120.0, "8A", 6f)); b.done("good", profile("good", 121.0, "9A", 6f))
        b.done("bad", profile("bad", 120.0, "2A", 6f)); b.failed("lost")
        assertEquals(2, b.twists(now, Direction.KEEP), "one fits, one waits")
    }

    @Test fun reranksAsResultsArrive() {
        val b = QuickBoard()
        assertEquals(3, b.add(listOf(like("a"), like("b"), like("c"))))
        // Nothing looked at yet: all rows "analysing", in the order they're looked at.
        assertEquals(listOf("a", "b", "c"), b.rows(now, Direction.KEEP, 120.0).map { it.r.id })
        assertTrue(b.rows(now, Direction.KEEP, 120.0).all { it.status == QuickBoard.Status.CHECKING && it.s == null })
        assertEquals("a", b.next()?.id); assertEquals("b", b.next()?.id)
        b.done("b", profile("b", 132.0, "3B", 6f))     // 10% off, clashing key
        var rows = b.rows(now, Direction.KEEP, 120.0)
        assertEquals(listOf("a", "c", "b"), rows.map { it.r.id }, "a song that doesn't mix goes below those still waiting")
        assertEquals(QuickBoard.Status.DONE, rows[2].status)
        b.done("c", profile("c", 120.0, "8A", 6f))     // a perfect fit
        rows = b.rows(now, Direction.KEEP, 120.0)
        assertEquals(listOf("c", "a", "b"), rows.map { it.r.id }, "a good one goes above them")
        b.done("a", profile("a", 121.0, "9A", 6f))
        rows = b.rows(now, Direction.KEEP, 120.0)
        assertEquals(listOf("c", "a", "b"), rows.map { it.r.id })
        assertTrue(rows[0].rated.stars > rows[2].rated.stars)
        assertEquals(3, b.roundDone); assertEquals(3, b.roundTotal)
        b.add(listOf(like("d")))
        assertEquals("d", b.next()?.id)
        assertNull(b.next())
        b.failed("d")
        assertEquals(QuickBoard.Status.NOT_CHECKED, b.rows(now, Direction.KEEP, 120.0).first { it.r.id == "d" }.status)
        assertFalse(b.checking)
    }

    private fun known(id: String, strength: Double, sources: Int = 1, year: Int = 0) =
        QuickBoard.Find(yt(id), found = Discovery.Found(yt(id), strength, sources, year))

    @Test fun whatEverybodyPlaysAfterItCountsBeforeAndAfterListening() {
        val b = QuickBoard()
        b.add(listOf(known("stranger", 0.1), known("everybody", 0.85, 3)))
        assertEquals(listOf("everybody", "stranger"), b.rows(now, Direction.KEEP, 120.0, "Seed").map { it.r.id }, "before listening")
        assertEquals("Often played after Seed", b.rows(now, Direction.KEEP, 120.0, "Seed")[0].rated.why)
        // The key of the strong one can't be told: it stays above a stranger that fits perfectly.
        b.done("stranger", profile("stranger", 120.0, "8A", 6f))
        b.done("everybody", TrackProfile("yt_everybody", "Song", "A", 122.0, null, 0f, 6.5f, null, 200.0))
        val rows = b.rows(now, Direction.KEEP, 120.0, "Seed")
        assertEquals(listOf("everybody", "stranger"), rows.map { it.r.id })
        assertTrue(rows[0].rated.why.startsWith("Often played after Seed · "), rows[0].rated.why)
        // … but not when it can't be mixed.
        b.done("everybody", profile("everybody", 150.0, "8A", 6f))
        assertEquals(listOf("stranger", "everybody"), b.rows(now, Direction.KEEP, 120.0, "Seed").map { it.r.id })
    }

    @Test fun hiddenSongsAreLeftOut() {
        val b = QuickBoard()
        b.add(listOf(like("a"), like("b")))
        assertEquals(listOf("b"), b.rows(now, Direction.KEEP, 120.0, hidden = { it.r.id == "a" }).map { it.r.id })
    }

    @Test fun oneGoodTwistIsAlwaysInView() {
        val b = QuickBoard()
        for (i in 1..8) b.addDone(known("l$i", 0.9 - i * 0.02, 2), profile("l$i", 120.0, "8A", 6f))
        b.addDone(twist("t"), profile("t", 121.0, "9A", 6f))
        val rows = b.rows(now, Direction.KEEP, 120.0)
        assertEquals("t", rows[com.mixdeck.engine.NextRank.TWIST_SLOT].r.id)
        assertEquals(rows[3].twist, rows[3].rated.why)
    }

    @Test fun keyLockLetsATwistChangeItsTempoMore() {
        val b = QuickBoard()
        b.addDone(twist("t"), profile("t", 130.0, "8A", 6f))  // 7.7% slower
        assertTrue(b.rows(now, Direction.KEEP, 120.0).isEmpty())
        assertEquals(1, b.rows(now.copy(keyLock = true), Direction.KEEP, 120.0).size)
    }

    @Test fun directionChangesTheOrder() {
        val b = QuickBoard()
        b.add(listOf(like("calm"), like("lift")))
        b.next(); b.next()
        b.done("calm", profile("calm", 120.0, "8A", 4.5f))
        b.done("lift", profile("lift", 120.0, "8A", 7f))
        assertEquals("lift", b.rows(now, Direction.UP, 120.0).first().r.id)
        assertEquals("calm", b.rows(now, Direction.DOWN, 120.0).first().r.id)
    }

    @Test fun twistsThatDontMixInAreLeftOut() {
        val b = QuickBoard()
        b.add(listOf(twist("good"), twist("far")))
        b.next(); b.next()
        b.done("good", profile("good", 121.0, "9A", 6f))
        b.done("far", profile("far", 100.0, "8A", 6f))   // 20% tempo change: not a twist
        val rows = b.rows(now, Direction.KEEP, 120.0)
        assertEquals(listOf("good"), rows.map { it.r.id })
        assertEquals(QuickBoard.Kind.TWIST, rows[0].kind)
        assertTrue(rows[0].twist!!.startsWith("Twist: "))
        assertEquals(1, b.misfits)
    }

    @Test fun cachedLooksGoStraightInAndDuplicatesAreSkipped() {
        val b = QuickBoard()
        assertTrue(b.addDone(like("a"), profile("a", 120.0, "8A", 6f)))
        assertEquals(1, b.add(listOf(like("a"), like("b"))))
        assertEquals("b", b.next()?.id, "the cached one isn't looked at again")
        assertEquals(listOf(QuickBoard.Status.DONE, QuickBoard.Status.CHECKING), b.rows(now, Direction.KEEP, 120.0).map { it.status })
        assertEquals("a", b.find("a")?.r?.id); assertNull(b.find("zz"))
    }

    @Test fun stopLeavesTheRestNotChecked() {
        val b = QuickBoard()
        b.add(listOf(like("a"), like("b"), like("c")))
        b.next()
        assertEquals(2, b.stopWaiting())
        assertNull(b.next())
        assertTrue(b.checking, "the song being looked at still finishes or fails")
        b.failed("a")
        assertFalse(b.checking)
        assertEquals(3, b.roundFailed)
        // A new batch starts a new round.
        b.add(listOf(like("d")))
        assertEquals(1, b.roundTotal); assertEquals(0, b.roundDone)
    }
}
