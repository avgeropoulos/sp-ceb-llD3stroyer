package com.bouzouki.core.song

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sqrt

/**
 * A guess at a song's metre and where its bars start, from the bouzouki line and the song's beats, for a player who
 * hasn't chosen the metre: bar lines on the tab and the score, and the pick's direction, follow it.
 *
 * Each beat gets an accent from the notes that start on it: a long note, a note after a rest (a phrase starting) and
 * a note played together with others weigh more. A bar's first beat carries more of them than the others, so the
 * metre is the bar length (in beats) whose beats, counted from the right one, differ most, and the bars start there.
 * A melody says this only so clearly: anything but a clear three (3/4) or nine (9/4, zeibekiko) stays 4/4, and the
 * eighth-note metres (9/8, 7/8) are left for the player to choose, since the beats found may be any of their pulses.
 */
object MeterGuess {
    /** The guess: [meter], the beat (index into the song's beats) that starts a bar, and whether the line said so clearly. */
    data class Guess(val meter: Meter, val phase: Int, val sure: Boolean)

    /** Bars needed before a metre other than 4/4 is believed. */
    private const val MIN_BARS = 6

    /** The guess for [song] ([Meter.FOUR_FOUR], bars from its first beat, when there is too little to go by). */
    fun of(song: SongAnalysis): Guess = of(song.notes, song.beats)

    fun of(notes: List<SongNote>, beats: List<Double>): Guess {
        val a = accents(notes, beats) ?: return Guess(Meter.FOUR_FOUR, 0, false)
        val t4 = strength(a, 4)
        val t2 = strength(a, 2)
        val t3 = strength(a, 3)
        val t9 = strength(a, 9)
        val duple = max(t4, t2)
        val meter = when {
            a.size >= 9 * MIN_BARS && t9 > 2.5 && t9 > 1.4 * max(t3, duple) -> Meter.NINE_FOUR
            a.size >= 3 * MIN_BARS && t3 > 2.0 && t3 > 1.3 * duple -> Meter.THREE_FOUR
            else -> Meter.FOUR_FOUR
        }
        val sure = meter != Meter.FOUR_FOUR || (a.size >= 4 * MIN_BARS && duple > 2.0 && duple > 1.3 * t3)
        return Guess(meter, phaseOf(a, meter.num), sure)
    }

    /** The beat (index into [beats]) a bar of [beatsPerBar] beats starts on, for [notes]: 0 when it can't be told. */
    fun phase(notes: List<SongNote>, beats: List<Double>, beatsPerBar: Int): Int {
        if (beatsPerBar <= 1) return 0
        val a = accents(notes, beats) ?: return 0
        return phaseOf(a, beatsPerBar)
    }

    private fun phaseOf(a: DoubleArray, n: Int): Int {
        if (a.size < 2 * n) return 0
        val m = means(a, n)
        var best = 0
        for (p in 1 until n) if (m[p] > m[best] + 1e-9) best = p
        return best
    }

    /**
     * The accent on each of [beats] from [notes] starting on it (within a quarter of a beat), or null with too few
     * beats or notes to go by.
     */
    internal fun accents(notes: List<SongNote>, beats: List<Double>): DoubleArray? {
        val p = Beats.period(beats) ?: return null
        if (beats.size < 8 || notes.size < 8) return null
        val sorted = notes.sortedBy { it.start }
        val a = DoubleArray(beats.size)
        var lastEnd = Double.NEGATIVE_INFINITY
        var j = 0
        for ((i, n) in sorted.withIndex()) {
            while (j + 1 < beats.size && abs(beats[j + 1] - n.start) <= abs(beats[j] - n.start)) j++
            val restBefore = n.start - lastEnd >= 0.9 * p
            lastEnd = max(lastEnd, n.end)
            if (abs(beats[j] - n.start) > 0.25 * p) continue // between beats
            val together = (i > 0 && sorted[i - 1].start > n.start - 0.04) || (i + 1 < sorted.size && sorted[i + 1].start < n.start + 0.04)
            var w = 1.0 + ((n.end - n.start) / p).coerceIn(0.0, 3.0)
            if (restBefore) w += 1.0
            if (together) w += 0.5
            a[j] = max(a[j], w) // a chord counts once
        }
        return a
    }

    private fun means(a: DoubleArray, n: Int): DoubleArray {
        val sum = DoubleArray(n)
        val count = IntArray(n)
        for (k in a.indices) { sum[k % n] += a[k]; count[k % n]++ }
        return DoubleArray(n) { if (count[it] > 0) sum[it] / count[it] else 0.0 }
    }

    /**
     * How much more the best-placed first beat of an [n]-beat bar is accented than the bar's beats on average, in
     * standard errors, less what the best of [n] places gets by chance.
     */
    internal fun strength(a: DoubleArray, n: Int): Double {
        if (a.size < 2 * n) return 0.0
        val m = means(a, n)
        val mean = a.average()
        val sd = sqrt(a.sumOf { (it - mean) * (it - mean) } / a.size)
        if (sd < 1e-9) return 0.0
        val perClass = a.size / n
        val t = (m.max() - m.average()) / (sd / sqrt(perClass.toDouble()))
        return t - CHANCE[n.coerceAtMost(CHANCE.size - 1)]
    }

    /** About the largest of n standard normal draws, expected: what the best of n bar starts gets by chance. */
    private val CHANCE = doubleArrayOf(0.0, 0.0, 0.56, 0.85, 1.03, 1.16, 1.27, 1.35, 1.42, 1.49)

}
