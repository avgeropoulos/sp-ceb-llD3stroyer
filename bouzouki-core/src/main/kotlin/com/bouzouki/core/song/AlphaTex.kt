package com.bouzouki.core.song

import kotlin.math.max
import kotlin.math.roundToInt

/**
 * A song's line as alphaTex, the text alphaTab (github.com/CoderLine/alphaTab, MPL-2.0) reads its tablature from: one
 * track, a tab staff with a string per course (the course's own pitch; alphaTab has no octave pairs), standard
 * notation above it if asked, bars of the song's metre ([Meter]) at its tempo, the pick's direction over each note. Note times are placed on the beat grid
 * ([SongAnalysis.beats], else [DEFAULT_BPM]), each beat straight or in triplets as fits best ([Rhythm]); each note lasts until the next (a longer gap is a note then rests), split at bar lines. A hammer-on or pull-off is
 * marked on the note it starts from (`h`), as alphaTab writes it, a slide too (`sl`), and tremolo as tremolo picking
 * (`tp 16`). Checked against alphaTab's own parser (bouzouki-core's AlphaTexTest).
 */
object AlphaTex {
    const val DEFAULT_BPM = 100.0

    /** A length alphaTab writes: its [ticks] ([Rhythm]), its duration (4 a quarter), dotted, or a triplet's. */
    private class Piece(val ticks: Int, val duration: Int, val dotted: Boolean = false, val triplet: Boolean = false)

    /** Straight note lengths, longest first. */
    private val LENGTHS = listOf(96 to (1 to false), 72 to (2 to true), 48 to (2 to false), 36 to (4 to true), 24 to (4 to false),
        18 to (8 to true), 12 to (8 to false), 9 to (16 to true), 6 to (16 to false), 3 to (32 to false))
        .map { (t, d) -> Piece(t, d.first, d.second) }

    /** Triplet lengths (two thirds of the written one), longest first. */
    private val TRIPLETS = listOf(16 to 4, 8 to 8, 4 to 16, 2 to 32).map { (t, d) -> Piece(t, d, triplet = true) }

    /**
     * How the score is written: its [meter]; standard notation above the tab ([notation], in the song's key
     * signature, [KeySignature]); and the pick's direction over each picked note ([strokes], [PickStrokes]).
     */
    data class Options(
        val meter: Meter = Meter.FOUR_FOUR, val notation: Boolean = false, val strokes: Boolean = true,
        /** Chord symbols over the bars, where the chord changes ([ChordSource]); none when null. */
        val chords: ChordSource? = null,
    )

    /** The tempo the song's beats say (their median spacing), or [DEFAULT_BPM]. */
    fun bpm(song: SongAnalysis): Double {
        val gaps = song.beats.zipWithNext { a, b -> b - a }.filter { it in 0.2..1.5 }.sorted()
        return if (gaps.size < 4) DEFAULT_BPM else 60.0 / gaps[gaps.size / 2]
    }

    /** The quarter-note tempo alphaTab plays [bpm] beats of [meter] at. */
    fun quarterTempo(bpm: Double, meter: Meter) = bpm * 4 / meter.den

    fun of(song: SongAnalysis, bpm: Double = bpm(song), options: Options = Options()): String {
        val inst = song.instrument
        val meter = options.meter
        val bar = meter.bar32
        val notes = song.notes.sortedBy { it.start }
        val sb = StringBuilder()
        sb.append("\\title \"").append(song.title.replace("\\", "\\\\").replace("\"", "\\\"").replace('\n', ' ')).append("\"\n")
        sb.append("\\tempo ").append(quarterTempo(bpm, meter).roundToInt().coerceIn(30, 300)).append('\n')
        sb.append("\\track \"Bouzouki\"\n\\staff {").append(if (options.notation) "score tabs" else "tabs").append("}\n")
        sb.append("\\tuning (").append(inst.courses.reversed().joinToString(" ") { com.bouzouki.core.Instrument.pitchName(it.openMidi) }).append(")\n")
        sb.append("\\ts ").append(meter.num).append(' ').append(meter.den).append('\n')
        if (options.notation && song.dromos != null) sb.append("\\ks ").append(KeySignature.alphaTex(song.dromos, song.rootPc)).append('\n')
        val barT = meter.bar32 * Rhythm.TICKS_PER_32ND
        val beatT = Rhythm.beatTicks(meter)
        var triplets: Map<Int, Int> = emptyMap() // beats written as triplets ([Rhythm])
        var pos = 0 // ticks written so far
        var chordNames: List<String?> = emptyList() // each bar's chord symbol, set once the notes' places are known
        var lastChord: String? = null
        var lastDuration = -1
        fun duration(d: Int) { if (d != lastDuration) { sb.append(':').append(d).append(' '); lastDuration = d } }
        /**
         * The pieces [len] ticks from [pos] take, as alphaTab writes lengths: split at bar lines, and inside a triplet
         * beat as triplets of it.
         */
        fun pieces(len: Int): List<Piece> {
            val out = ArrayList<Piece>()
            var left = len
            var p = pos
            while (left > 0) {
                val b = p / beatT
                val take = if (b in triplets) {
                    val limit = minOf(left, (b + 1) * beatT - p, barT - p % barT)
                    TRIPLETS.firstOrNull { it.ticks <= limit } ?: TRIPLETS.last()
                } else {
                    var limit = minOf(left, barT - p % barT)
                    var k = b + 1
                    while (k * beatT < p + limit) { if (k in triplets) { limit = k * beatT - p; break }; k++ }
                    LENGTHS.firstOrNull { it.ticks <= limit } ?: LENGTHS.last()
                }
                out += take
                p += take.ticks
                left -= take.ticks
            }
            return out
        }
        /** Writes [len] ticks of one note or rest ([write] gets the piece's index and how many there are, and gives the
         * note and its beat's properties). */
        fun emit(len: Int, write: (index: Int, count: Int) -> Pair<String, List<String>>) {
            val ps = pieces(len)
            for ((k, piece) in ps.withIndex()) {
                duration(piece.duration)
                val (text, beat) = write(k, ps.size)
                var props = beat
                if (piece.dotted) props = props + "d"
                if (piece.triplet) props = props + "tu 3"
                if (pos % barT == 0) chordNames.getOrNull(pos / barT)?.takeIf { it != lastChord }?.let {
                    lastChord = it
                    props = props + "ch \"$it\""
                }
                sb.append(text).append(if (props.isEmpty()) " " else props.joinToString(" ", " {", "} "))
                pos += piece.ticks
                if (pos % barT == 0) sb.append("|\n")
            }
        }
        val rest: (Int, Int) -> Pair<String, List<String>> = { _, _ -> "r" to emptyList() }
        if (notes.isEmpty()) { emit(barT, rest); return sb.toString().trimEnd() + "\n" }
        val placed = ScoreGrid.rhythm(song, notes, bpm, meter)
        triplets = placed.triplets
        val at = placed.starts
        options.chords?.let { src ->
            val flats = song.dromos?.let { KeySignature.accidentals(it, song.rootPc) < 0 } ?: false
            val bars = at.last() / barT + 2
            chordNames = src.over(ScoreGrid.barSpans(song, notes, bpm, meter, bars)).map { it?.name(flats) }
        }
        val strokes = if (options.strokes) PickStrokes.of(ScoreGrid.positions(song, notes, bpm, meter),
            BooleanArray(notes.size) { notes[it].articulation.isLegato },
            BooleanArray(notes.size) { notes[it].articulation == Articulation.TREMOLO }, meter.bar32) else null
        emit(at[0], rest)
        for ((i, n) in notes.withIndex()) {
            val next = if (i + 1 < notes.size) at[i + 1] else placed.ends[i]
            val gap = next - at[i]
            val nextNote = notes.getOrNull(i + 1)
            // A note hammered, pulled or slid from rings on into it (no rest between).
            val leadsOn = nextNote != null && nextNote.course == n.course && nextNote.articulation.isLegato
            val sounding = if (leadsOn) gap else placed.ends[i] - at[i]
            val props = buildList {
                if (nextNote != null && nextNote.course == n.course) when (nextNote.articulation) {
                    Articulation.HAMMER, Articulation.PULL -> add("h")
                    Articulation.SLIDE -> add("sl")
                    else -> {}
                }
            }
            val string = inst.courses.size - n.course
            val tremolo = n.articulation == Articulation.TREMOLO
            val stroke = when (strokes?.get(i)) { Stroke.DOWN -> "sd"; Stroke.UP -> "su"; null -> null }
            // The note (its first piece; a long one is tied on, so it rings, and the last piece leads on to the next note),
            // then rests for the rest of the gap.
            emit(sounding) { k, count ->
                val note = (if (k == 0) "${n.fret}.$string" else "-.$string") +
                    if (k == count - 1 && props.isNotEmpty()) props.joinToString(" ", "{", "}") else ""
                note to buildList { if (tremolo) add("tp 16"); if (k == 0 && stroke != null) add(stroke) }
            }
            emit(gap - sounding, rest)
        }
        if (pos % barT != 0) emit(barT - pos % barT, rest)
        return sb.toString().trimEnd() + "\n"
    }
}
