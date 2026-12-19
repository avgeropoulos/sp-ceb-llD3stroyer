package com.bouzouki.core.song

import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class RhythmTest {
    private val q = 24 // ticks in a quarter

    private fun place(starts: List<Double>, beat: Int = q, ends: List<Double>? = null): Rhythm.Placed {
        val raw = starts.toDoubleArray()
        val e = ends?.toDoubleArray() ?: DoubleArray(raw.size) { if (it + 1 < raw.size) raw[it + 1] else raw[it] + beat }
        return Rhythm.place(raw, e, beat)
    }

    @Test
    fun triplets() {
        // Eighth-note triplets over two beats, a little off as played, then straight eighths.
        val r = Random(3)
        val starts = listOf(0.0, 8.0, 16.0, 24.0, 32.0, 40.0, 48.0, 60.0, 72.0, 84.0).map { it + (r.nextDouble() - 0.5) * 1.2 }
        val p = place(starts)
        assertEquals(listOf(0, 8, 16, 24, 32, 40, 48, 60, 72, 84), p.starts.toList())
        assertEquals(mapOf(0 to 8, 1 to 8), p.triplets)
    }

    @Test
    fun sixteenthsStayStraight() {
        val r = Random(5)
        val grid = listOf(0, 6, 12, 18, 24, 30, 36, 42, 48, 60)
        val p = place(grid.map { it + (r.nextDouble() - 0.5) * 1.5 })
        assertEquals(grid, p.starts.toList())
        assertTrue(p.triplets.isEmpty())
    }

    @Test
    fun aNoteJustBeforeTheBeatIsOnIt() {
        val p = place(listOf(0.0, 23.0, 47.5))
        assertEquals(listOf(0, 24, 48), p.starts.toList())
    }

    @Test
    fun clashingNotesStayInOrderAndOnTheGrid() {
        // Two notes heard almost together inside a triplet beat: the second goes a step later, or the beat goes straight.
        val p = place(listOf(0.0, 8.0, 8.4, 16.0, 24.0))
        val s = p.starts.toList()
        assertTrue(s.zipWithNext().all { (a, b) -> b > a }, "$s")
        for (t in s) p.triplets[t / q]?.let { assertEquals(0, t % q % it, "$s ${p.triplets}") }
    }

    @Test
    fun endsAreOnTheGridAndBeforeTheNextNote() {
        val p = place(listOf(0.0, 8.0, 16.0, 30.0), ends = listOf(5.0, 13.0, 20.0, 40.0))
        assertEquals(listOf(8, 16, 24, 30), p.starts.toList().let { listOf(it[1], it[2], 24, it[3]) })
        for (k in p.starts.indices) {
            assertTrue(p.ends[k] > p.starts[k])
            if (k + 1 < p.starts.size) assertTrue(p.ends[k] <= p.starts[k + 1])
            p.triplets[p.ends[k] / q]?.let { assertEquals(0, p.ends[k] % q % it) }
        }
    }

    @Test
    fun eighthBeatsTakeSixteenthTriplets() {
        // 9/8: a beat is an eighth (12 ticks); sixteenth triplets in its first beat.
        val p = place(listOf(0.0, 4.0, 8.0, 12.0, 24.0), beat = 12)
        assertEquals(listOf(0, 4, 8, 12, 24), p.starts.toList())
        assertEquals(mapOf(0 to 4), p.triplets)
    }
}
