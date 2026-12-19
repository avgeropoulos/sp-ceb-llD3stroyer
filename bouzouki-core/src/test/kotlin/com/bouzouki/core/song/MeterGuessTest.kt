package com.bouzouki.core.song

import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class MeterGuessTest {
    private val p = 0.5

    /**
     * A melody over [bars] bars of [n] beats, bars starting at beat [phase]: a long note (or a dyad) on each bar's first
     * beat, eighths elsewhere, with some notes left out and the timing a little off, as a played line is.
     */
    private fun line(n: Int, bars: Int, phase: Int = 0, seed: Int = 1, accent: Boolean = true): Pair<List<SongNote>, List<Double>> {
        val r = Random(seed)
        val total = bars * n + phase
        val beats = List(total + 2) { it * p }
        val notes = ArrayList<SongNote>()
        fun add(t: Double, len: Double, midi: Int) {
            val j = (r.nextDouble() - 0.5) * 0.03
            notes += SongNote(t + j, t + j + len, midi, 1, midi - 50)
        }
        for (k in 0 until total) {
            val t = k * p
            val first = (k - phase) % n == 0 && k >= phase
            if (first && accent) {
                add(t, 1.3 * p, 62 + r.nextInt(5))
                if (r.nextBoolean()) add(t, 1.3 * p, 57)
            } else {
                if (r.nextDouble() < 0.85) add(t, 0.45 * p, 60 + r.nextInt(7))
                if (r.nextDouble() < 0.7) add(t + p / 2, 0.45 * p, 60 + r.nextInt(7))
            }
        }
        return notes to beats
    }

    @Test
    fun aClearThreeIsThreeFour() {
        for (seed in 1..5) {
            val (notes, beats) = line(3, 16, seed = seed)
            val g = MeterGuess.of(notes, beats)
            assertEquals(Meter.THREE_FOUR, g.meter, "seed $seed")
            assertEquals(0, g.phase)
            assertTrue(g.sure)
        }
    }

    @Test
    fun aClearFourStaysFourFourAndFindsTheBar() {
        for (seed in 1..5) {
            val (notes, beats) = line(4, 12, phase = 1, seed = seed)
            val g = MeterGuess.of(notes, beats)
            assertEquals(Meter.FOUR_FOUR, g.meter, "seed $seed")
            assertEquals(1, g.phase, "seed $seed")
        }
    }

    @Test
    fun zeibekikoNine() {
        val (notes, beats) = line(9, 8, phase = 2)
        val g = MeterGuess.of(notes, beats)
        assertEquals(Meter.NINE_FOUR, g.meter)
        assertEquals(2, g.phase)
    }

    @Test
    fun anEvenLineSaysNothing() {
        for (seed in 1..5) {
            val (notes, beats) = line(4, 12, seed = seed, accent = false)
            val g = MeterGuess.of(notes, beats)
            assertEquals(Meter.FOUR_FOUR, g.meter, "seed $seed")
            assertFalse(g.sure, "seed $seed")
        }
    }

    @Test
    fun tooLittleIsFourFourFromTheFirstBeat() {
        val (notes, beats) = line(3, 2)
        assertEquals(MeterGuess.Guess(Meter.FOUR_FOUR, 0, false), MeterGuess.of(notes.take(5), beats))
        assertEquals(0, MeterGuess.phase(emptyList(), emptyList(), 4))
    }

    @Test
    fun theScoreStartsItsBarsWhereTheLineDoes() {
        // Bars from beat 1: the note on beat 0 is a pickup, three beats into a bar of rests.
        val (notes, beats) = line(4, 12, phase = 1)
        val song = SongAnalysis("id", "", com.bouzouki.core.Instrument.TRICHORDO, notes, null, 2, beats = beats)
        val at = ScoreGrid.positions(song, notes.sortedBy { it.start }, 120.0, Meter.FOUR_FOUR)
        assertEquals(24, at[0])
        assertEquals(32, at[notes.sortedBy { it.start }.indexOfFirst { it.start > 0.4 }])
    }
}
