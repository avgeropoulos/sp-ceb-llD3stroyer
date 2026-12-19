package com.bouzouki.core.song

import com.bouzouki.core.Dromos
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * A song's metre for its score: [num]/[den] a bar. One of the song's beats (as [Beats] found them) is a quarter note
 * in x/4 metres and an eighth in x/8 ones (the 9/8 of a karsilamas and the 7/8 of a kalamatianos are counted in
 * eighths), so a bar is [beats] of them.
 */
enum class Meter(val num: Int, val den: Int, val label: String) {
    FOUR_FOUR(4, 4, "4/4"),
    TWO_FOUR(2, 4, "2/4 (hasapiko, syrtos)"),
    THREE_FOUR(3, 4, "3/4"),
    NINE_FOUR(9, 4, "9/4 (zeibekiko)"),
    NINE_EIGHT(9, 8, "9/8 (karsilamas, aptaliko)"),
    SEVEN_EIGHT(7, 8, "7/8 (kalamatianos)");

    /** 32nds a bar has. */
    val bar32 get() = num * 32 / den

    /** 32nds one of the song's beats is. */
    val beat32 get() = 32 / den

    val beats get() = num

    companion object {
        fun of(name: String?): Meter = entries.firstOrNull { it.name == name } ?: FOUR_FOUR
    }
}

/** Which way the pick moves for a note: down (⊓) or up (V); a legato note isn't picked. */
enum class Stroke { DOWN, UP }

object PickStrokes {
    /**
     * The pick direction for notes starting at [at] (32nds from the song's first beat, bars of [bar32]), the way a
     * bouzouki player picks: down on each eighth, up between, when the notes around move in sixteenths (or faster);
     * down on each quarter and up on the eighths between when they move in eighths; counted from the bar line, so
     * every bar starts down. A note off that grid (a triplet, a free run) goes the other way from the note before, or
     * down after a pause (a quarter or more). A legato note ([legato]) isn't picked (null) and the pick carries on as
     * if it had been; a tremolo note ([tremolo]) starts down.
     */
    fun of(at: IntArray, legato: BooleanArray, tremolo: BooleanArray, bar32: Int = 32): List<Stroke?> {
        val n = at.size
        val out = arrayOfNulls<Stroke>(n)
        var last: Stroke? = null
        var lastAt = Int.MIN_VALUE / 2
        for (i in 0 until n) {
            val gapBefore = if (i > 0) at[i] - at[i - 1] else Int.MAX_VALUE
            val gapAfter = if (i + 1 < n) at[i + 1] - at[i] else Int.MAX_VALUE
            if (legato[i]) { last = last?.let { flip(it) }; lastAt = at[i]; continue }
            // The subdivision the notes move in here: sixteenths (or faster) or eighths.
            val unit = if (minOf(gapBefore, gapAfter) <= 2) 2 else 4
            val inBar = at[i] % bar32
            val s = when {
                tremolo[i] -> Stroke.DOWN
                inBar % unit == 0 -> if ((inBar / unit) % 2 == 0) Stroke.DOWN else Stroke.UP
                last == null || at[i] - lastAt >= 8 -> Stroke.DOWN
                else -> flip(last)
            }
            out[i] = s
            last = if (tremolo[i]) Stroke.UP else s // a tremolo ends on an up stroke, ready for the next down
            lastAt = at[i]
        }
        return out.toList()
    }

    private fun flip(s: Stroke) = if (s == Stroke.DOWN) Stroke.UP else Stroke.DOWN
}

/** The key signature a score in a dromos is written with. */
object KeySignature {
    /** Major keys by their number of sharps (+) or flats (-), as alphaTex names them. */
    private val MAJOR = mapOf(-7 to "Cb", -6 to "Gb", -5 to "Db", -4 to "Ab", -3 to "Eb", -2 to "Bb", -1 to "F",
        0 to "C", 1 to "G", 2 to "D", 3 to "A", 4 to "E", 5 to "B", 6 to "F#", 7 to "C#")
    private val MINOR = mapOf(-6 to "Ebminor", -5 to "Bbminor", -4 to "Fminor", -3 to "Cminor", -2 to "Gminor",
        -1 to "Dminor", 0 to "Aminor", 1 to "Eminor", 2 to "Bminor", 3 to "F#minor", 4 to "C#minor", 5 to "G#minor", 6 to "D#minor")

    /** The pitch classes of the major key with [k] sharps (or flats). */
    private fun majorScale(k: Int): Set<Int> { val tonic = Math.floorMod(7 * k, 12); return setOf(0, 2, 4, 5, 7, 9, 11).map { (it + tonic) % 12 }.toSet() }

    /**
     * Sharps (+) or flats (-) for [dromos] on [rootPc]: the signature the scale's notes need the fewest accidentals in,
     * the one nearest the root's own major or minor key on a tie (so D minore is one flat, D hitzaz two, as players
     * write them, with the F♯ marked where it falls).
     */
    fun accidentals(dromos: Dromos, rootPc: Int): Int {
        val pcs = dromos.semitones.map { (it + rootPc) % 12 }
        val minor = 3 in dromos.semitones
        val home = (-6..6).first { Math.floorMod(7 * it, 12) == Math.floorMod(rootPc + if (minor) 3 else 0, 12) }
        return (-6..6).minWith(compareBy<Int> { k -> pcs.count { it !in majorScale(k) } }.thenBy { abs(it - home) }.thenBy { abs(it) })
    }

    /** The signature as alphaTex writes it: the minor name when the root is the key's relative minor. */
    fun alphaTex(dromos: Dromos, rootPc: Int): String {
        val k = accidentals(dromos, rootPc)
        val relativeMinor = Math.floorMod(7 * k - 3, 12)
        return if (3 in dromos.semitones && rootPc == relativeMinor) MINOR.getValue(k) else MAJOR.getValue(k)
    }
}

/** Where the notes of a song fall on its score's grid of 32nds. */
object ScoreGrid {
    /** The seconds one 32nd lasts at [bpm] beats a minute, a beat being [meter]'s. */
    fun step(bpm: Double, meter: Meter) = 60.0 / bpm / meter.beat32

    /**
     * Where the song's bars are counted from: a whole bar before the beat the first bar starts on ([MeterGuess.phase]),
     * so that beat falls on a bar line and the notes before it make a bar of their own; the first note without beats.
     */
    fun origin(song: SongAnalysis, notes: List<SongNote>, bpm: Double, meter: Meter): Double {
        val first = notes.first().start
        val b = song.beats
        if (b.isEmpty() || b[0] > first) return first
        val phase = MeterGuess.phase(song.notes, b, meter.num)
        return if (phase == 0) b[0] else b[phase] - meter.num * 60.0 / bpm
    }

    /**
     * The first [count] bars of the score [positions] writes (start, end in seconds), at [bpm]: the first is the
     * one the first note is in.
     */
    fun barSpans(song: SongAnalysis, notes: List<SongNote>, bpm: Double, meter: Meter, count: Int): List<Pair<Double, Double>> {
        if (notes.isEmpty()) return emptyList()
        val origin = origin(song, notes, bpm, meter)
        val step = step(bpm, meter)
        val skip = ((notes.first().start - origin) / step).roundToInt().coerceAtLeast(0) / meter.bar32
        val barSeconds = meter.bar32 * step
        val first = origin + skip * barSeconds
        return List(count) { first + it * barSeconds to first + (it + 1) * barSeconds }
    }

    /** 32nds from the song's first bar line ([origin], less the empty bars before the first note) to each note of [notes] (sorted by start), strictly rising. */
    fun positions(song: SongAnalysis, notes: List<SongNote>, bpm: Double, meter: Meter): IntArray {
        if (notes.isEmpty()) return IntArray(0)
        val step = step(bpm, meter)
        val origin = origin(song, notes, bpm, meter)
        val at = IntArray(notes.size)
        for (i in notes.indices) {
            at[i] = ((notes[i].start - origin) / step).roundToInt().coerceAtLeast(0)
            if (i > 0 && at[i] <= at[i - 1]) at[i] = at[i - 1] + 1
        }
        // No empty bars before the first note (an intro without the bouzouki).
        val skip = at[0] / meter.bar32 * meter.bar32
        if (skip > 0) for (i in at.indices) at[i] -= skip
        return at
    }

    /**
     * [notes] (sorted by start) placed in the score's rhythm ([Rhythm]), in ticks from the same first bar line as
     * [positions] and [barSpans].
     */
    fun rhythm(song: SongAnalysis, notes: List<SongNote>, bpm: Double, meter: Meter): Rhythm.Placed {
        if (notes.isEmpty()) return Rhythm.Placed(IntArray(0), IntArray(0), emptyMap())
        val step = step(bpm, meter)
        val origin = origin(song, notes, bpm, meter)
        val skip = ((notes.first().start - origin) / step).roundToInt().coerceAtLeast(0) / meter.bar32 * meter.bar32
        val tick = step / Rhythm.TICKS_PER_32ND
        val from = origin + skip * step
        return Rhythm.place(DoubleArray(notes.size) { (notes[it].start - from) / tick },
            DoubleArray(notes.size) { (notes[it].end - from) / tick }, Rhythm.beatTicks(meter))
    }

    /** The pick direction of each of [song]'s notes (in start order). */
    fun strokes(song: SongAnalysis, meter: Meter = Meter.FOUR_FOUR, bpm: Double = AlphaTex.bpm(song)): List<Stroke?> {
        val notes = song.notes.sortedBy { it.start }
        val at = positions(song, notes, bpm, meter)
        return PickStrokes.of(at, BooleanArray(notes.size) { notes[it].articulation.isLegato },
            BooleanArray(notes.size) { notes[it].articulation == Articulation.TREMOLO }, meter.bar32)
    }
}

/**
 * The score's rhythm: where each note starts and stops, in ticks (96 to a whole note, so a 32nd is 3 and an eighth-note
 * triplet 8), each beat written straight (eighths, sixteenths, or 32nds where it takes them) or as triplets, whichever
 * fits the notes heard in it best, a finer grid having to fit enough better to be worth reading. A note pushed onto the
 * one before (two notes on one place) goes a little later; a triplet beat that can't hold that is written straight.
 */
object Rhythm {
    const val TICKS_PER_WHOLE = 96
    const val TICKS_PER_32ND = 3

    /** The notes' [starts] and [ends] in ticks, and the unit of each beat written as triplets (beat index to ticks). */
    class Placed(val starts: IntArray, val ends: IntArray, val triplets: Map<Int, Int>)

    /** Ticks a beat of [meter] lasts. */
    fun beatTicks(meter: Meter) = TICKS_PER_WHOLE / meter.den

    /**
     * Places notes starting at [raw] ticks and stopping at [rawEnd] ticks (from the first bar line; sorted by start)
     * in beats of [beat] ticks.
     */
    fun place(raw: DoubleArray, rawEnd: DoubleArray, beat: Int): Placed {
        val n = raw.size
        val grids = grids(beat)
        val beatOf = IntArray(n) { kotlin.math.floor((raw[it] + TOLERANCE * beat) / beat).toInt().coerceAtLeast(0) }
        // Each beat's grid: least squared error (in beats) of its notes' starts, plus the grid's own cost.
        val unit = HashMap<Int, Int>()
        val triplet = HashSet<Int>()
        var i = 0
        while (i < n) {
            var j = i
            while (j < n && beatOf[j] == beatOf[i]) j++
            val b = beatOf[i]
            var best = grids[0]
            var bestCost = Double.MAX_VALUE
            for (g in grids) {
                var cost = g.cost
                for (k in i until j) {
                    val off = raw[k] - b * beat
                    val e = (off - Math.round(off / g.unit) * g.unit) / beat
                    cost += e * e
                }
                if (cost < bestCost - 1e-12) { bestCost = cost; best = g }
            }
            unit[b] = best.unit
            if (best.triplet) triplet += b
            i = j
        }
        fun onGrid(t: Int): Boolean = (t / beat) !in triplet || (t % beat) % unit.getValue(t / beat) == 0
        fun snap(t: Double): Int {
            val b = kotlin.math.floor((t + TOLERANCE * beat) / beat).toInt().coerceAtLeast(0)
            val u = unit[b] ?: straightDefault(beat)
            return (b * beat + Math.round((t - b * beat) / u) * u).toInt().coerceAtLeast(0)
        }
        // Starts, strictly rising; a clash that lands off a triplet beat's grid writes that beat straight, and again.
        val starts = IntArray(n)
        var tries = 0
        outer@ while (true) {
            for (k in 0 until n) {
                var v = snap(raw[k])
                if (k > 0 && v <= starts[k - 1]) v = starts[k - 1] + minStep(starts[k - 1], beat, triplet, unit)
                if (!onGrid(v) && tries++ < 4 * n + 8) {
                    val b = v / beat
                    triplet -= b; unit[b] = TICKS_PER_32ND
                    continue@outer
                }
                starts[k] = v
            }
            break
        }
        // Ends: on their beat's grid, at least the shortest piece after the start, at most the next note's start.
        val ends = IntArray(n) { k ->
            val next = if (k + 1 < n) starts[k + 1] else Int.MAX_VALUE
            val least = starts[k] + minStep(starts[k], beat, triplet, unit)
            var e = snap(rawEnd[k]).coerceAtLeast(least)
            if (!onGrid(e)) e = least
            if (k + 1 == n) {
                // The last note: no longer than a bar's worth of beats past its start, ending on a beat or its grid.
                e = e.coerceAtMost(starts[k] + 4 * beat)
                if (!onGrid(e)) e = least
            }
            e.coerceAtMost(next)
        }
        return Placed(starts, ends, triplet.associateWith { unit.getValue(it) })
    }

    private fun minStep(t: Int, beat: Int, triplet: Set<Int>, unit: Map<Int, Int>): Int =
        if ((t / beat) in triplet) unit.getValue(t / beat) else TICKS_PER_32ND

    private fun straightDefault(beat: Int) = if (beat % 4 == 0 && (beat / 4) % TICKS_PER_32ND == 0) beat / 4 else TICKS_PER_32ND

    private class Grid(val unit: Int, val triplet: Boolean, val cost: Double)

    /** The grids a beat of [beat] ticks can be written on: straight halves, quarters, eighths of it; thirds, sixths. */
    private fun grids(beat: Int): List<Grid> = buildList {
        for ((div, cost) in listOf(2 to 0.0, 4 to 0.0006, 8 to 0.004)) {
            if (beat % div == 0 && (beat / div) % TICKS_PER_32ND == 0) add(Grid(beat / div, false, cost))
        }
        for ((div, cost) in listOf(3 to 0.0015, 6 to 0.005)) if (beat % div == 0 && beat / div >= 2) add(Grid(beat / div, true, cost))
    }

    /** How far before a beat (in beats) a note still counts as on it. */
    private const val TOLERANCE = 0.08
}
