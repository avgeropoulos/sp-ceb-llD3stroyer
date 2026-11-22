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

    @Test fun interleavesTwistsAmongTheLikeThisSongs() {
        val l = (1..7).map { like("l$it") }
        val t = (1..3).map { twist("t$it") }
        assertEquals(listOf("l1", "l2", "l3", "t1", "l4", "l5", "l6", "t2", "l7", "t3"), QuickBoard.interleave(l, t).map { it.r.id })
        assertEquals(listOf("t1", "t2"), QuickBoard.interleave(emptyList(), t.take(2)).map { it.r.id })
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
        assertEquals(listOf("b", "a", "c"), rows.map { it.r.id }, "a song looked at goes above those waiting")
        assertEquals(QuickBoard.Status.DONE, rows[0].status)
        b.done("a", profile("a", 120.0, "8A", 6f))     // a perfect fit
        rows = b.rows(now, Direction.KEEP, 120.0)
        assertEquals(listOf("a", "b", "c"), rows.map { it.r.id }, "the better fit moves up")
        assertTrue(rows[0].s!!.stars > rows[1].s!!.stars)
        assertEquals(2, b.roundDone); assertEquals(3, b.roundTotal)
        assertEquals("c", b.next()?.id)
        assertNull(b.next())
        b.failed("c")
        assertEquals(QuickBoard.Status.NOT_CHECKED, b.rows(now, Direction.KEEP, 120.0).last().status)
        assertFalse(b.checking)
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
