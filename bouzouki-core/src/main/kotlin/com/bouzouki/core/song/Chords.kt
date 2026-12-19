package com.bouzouki.core.song

import kotlin.math.max
import kotlin.math.min

/** A major or minor chord on [root] (pitch class 0..11, 0 = C). */
data class Chord(val root: Int, val minor: Boolean) {
    /** e.g. "Dm", "Bb", "F#": flats when [flats] (the song's key signature has them), sharps otherwise. */
    fun name(flats: Boolean = false): String = (if (flats) FLAT_NAMES else SHARP_NAMES)[root] + if (minor) "m" else ""

    /** The chord's three pitch classes: root, third, fifth. */
    val tones: IntArray get() = intArrayOf(root, (root + if (minor) 3 else 4) % 12, (root + 7) % 12)

    companion object {
        private val SHARP_NAMES = listOf("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B")
        private val FLAT_NAMES = listOf("C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B")
    }
}

/**
 * Estimates the chord over stretches of a song (its bars), as chord symbols over a score or a tab: a guide to what the
 * band plays, not a transcription. What each stretch sounds is folded into one octave: the pitches the analysis heard
 * ([BasicPitch.Activations], the band's instruments the bouzouki was separated with: strums, bass, the line), the
 * lowest of them counted again (the bass names the root), and the bouzouki line's notes. Each major or minor triad is
 * scored by how much of that its three notes hold, a chord of the song's dromos a little more, and the chords are
 * chosen together, a change costing a little, so one passing note doesn't change the chord. A song with only its line
 * (from a tab) gets chords from the line alone, a rougher guess. Everything is worked out on the phone.
 */
class ChordSource private constructor(
    private val song: SongAnalysis,
    private val chroma: Array<FloatArray>?, // frame -> 12 pitch classes, then the bass's 12
) {
    private val fps = BasicPitch.ANNOTATIONS_FPS.toDouble()

    constructor(song: SongAnalysis, act: BasicPitch.Activations?) : this(song, act?.let { chromaOf(it) })

    /** The same sounds with [other]'s line (the song fingered again, or edited): no need to fold the activations again. */
    fun forSong(other: SongAnalysis): ChordSource = if (other === song) this else ChordSource(other, chroma)

    /** Whether there is more than the line to go by. */
    val heard: Boolean get() = chroma != null

    /** The chord over each of [spans] (start, end in seconds; in order), or null where nothing sounds. */
    fun over(spans: List<Pair<Double, Double>>): List<Chord?> {
        if (spans.isEmpty()) return emptyList()
        val scores = spans.map { (a, b) -> scores(a, b) }
        // Viterbi: the best-scoring chords, a change costing CHANGE; a silent span keeps the chord before it.
        val n = CANDIDATES.size
        var best = DoubleArray(n)
        val back = Array(spans.size) { IntArray(n) }
        for ((i, s) in scores.withIndex()) {
            val next = DoubleArray(n)
            val top = best.indices.maxByOrNull { best[it] } ?: 0
            for (c in 0 until n) {
                val stay = best[c]
                val move = best[top] - CHANGE
                back[i][c] = if (i == 0 || stay >= move) c else top
                next[c] = max(stay, move) + (s?.get(c) ?: 0.0)
            }
            best = next
        }
        val out = arrayOfNulls<Chord>(spans.size)
        var c = best.indices.maxByOrNull { best[it] } ?: 0
        for (i in spans.indices.reversed()) {
            out[i] = if (scores[i] == null) null else CANDIDATES[c]
            c = back[i][c]
        }
        return out.toList()
    }

    /** Each candidate chord's score over [a]..[b], or null when too little sounds there to tell. */
    private fun scores(a: Double, b: Double): DoubleArray? {
        val c = DoubleArray(12)
        val bass = DoubleArray(12)
        chroma?.let { ch ->
            val f0 = max(0, (a * fps).toInt())
            val f1 = min(ch.size, (b * fps).toInt())
            for (t in f0 until f1) {
                val row = ch[t]
                for (pc in 0 until 12) { c[pc] += row[pc].toDouble(); bass[pc] += row[12 + pc].toDouble() }
            }
        }
        // The line: each note by how long it sounds in the span (as frames of a full activation), its first beat's more.
        val lineWeight = if (chroma != null) LINE_WITH_BAND else 1.0
        for (n in song.notes) {
            val overlap = min(b, n.end) - max(a, n.start)
            if (overlap <= 0) continue
            val onBeat = if (n.start >= a - 0.05 && n.start < a + 0.1) 1.5 else 1.0
            c[n.midi % 12] += overlap * fps * lineWeight * onBeat
        }
        val total = c.sum()
        if (total < MIN_FRAMES) return null
        for (pc in 0 until 12) c[pc] /= total
        val bassTotal = bass.sum()
        if (bassTotal > 0) for (pc in 0 until 12) bass[pc] /= bassTotal
        val dromos = song.dromos
        return DoubleArray(CANDIDATES.size) { k ->
            val ch = CANDIDATES[k]
            val t = ch.tones
            val inside = c[t[0]] + c[t[1]] + c[t[2]]
            var s = c[t[0]] + THIRD * c[t[1]] + FIFTH * c[t[2]] - OUTSIDE * (1 - inside) + BASS * bass[t[0]]
            if (dromos != null) {
                val inScale = t.count { dromos.contains(song.rootPc, it) }
                if (inScale == 3) s += IN_DROMOS
                if (ch.root == Math.floorMod(song.rootPc, 12) && ch.minor == (dromos.semitones[2] == 3)) s += TONIC
            }
            s
        }
    }

    companion object {
        /** Each frame of [act] folded into one octave (12), then its lowest note's pitch class (12). */
        private fun chromaOf(act: BasicPitch.Activations): Array<FloatArray> = act.frames.let { frames ->
            Array(frames.size) { t ->
                val row = frames[t]
                val out = FloatArray(24)
                var bass = -1
                for (k in row.indices) {
                    val v = row[k]
                    if (v < ON) continue
                    val midi = BasicPitch.MIDI_OFFSET + k
                    out[midi % 12] += v
                    if (bass < 0 && midi < BASS_BELOW) bass = k
                }
                if (bass >= 0) out[12 + (BasicPitch.MIDI_OFFSET + bass) % 12] += row[bass]
                out
            }
        }

        /** Every major and minor triad, C major first. */
        val CANDIDATES: List<Chord> = (0 until 12).flatMap { listOf(Chord(it, false), Chord(it, true)) }

        private const val ON = 0.3f
        private const val BASS_BELOW = 55 // G3: the lowest note under this is the bass
        private const val THIRD = 0.8
        private const val FIFTH = 0.7
        private const val OUTSIDE = 0.5
        private const val BASS = 0.35
        private const val IN_DROMOS = 0.08
        private const val TONIC = 0.04
        private const val CHANGE = 0.12
        private const val LINE_WITH_BAND = 0.5
        /** Less than this (frames of a full activation) in a span is silence. */
        private const val MIN_FRAMES = 8.0
    }
}
