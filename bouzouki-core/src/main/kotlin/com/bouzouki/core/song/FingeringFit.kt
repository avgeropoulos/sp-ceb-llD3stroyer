package com.bouzouki.core.song

import com.bouzouki.core.Instrument

/**
 * Learns fingering weights from tabs a player trusts (their own, or a good transcription of a record): a coordinate
 * search over every named weight ([Fingering.Weights.toMap]) for the weights under which [Fingering.place], given only
 * the tabs' pitches and timing, plays the most notes where the tabs do (course and fret). Each step tries a weight
 * halved, doubled, zeroed or nudged, and keeps a change only when it places more notes as written; the search stops
 * when no change helps (or after [rounds]). Fingering is learnt per instrument (number of courses): fit tabs of one.
 */
object FingeringFit {
    /** A tab to learn from: its notes as written, and when each starts (seconds). */
    class Example(val notes: List<TabNote>, val starts: List<Double>, val instrument: Instrument) {
        val midis = notes.map { instrument.midiAt(it.course, it.fret) }
        val legato = notes.map { it.articulation.isLegato }
        val slide = notes.map { it.articulation == Articulation.SLIDE }
    }

    /** [tab]'s notes as an example, timed by their columns ([secondsPerColumn] each). */
    fun example(tab: ParsedTab, secondsPerColumn: Double = 0.07) =
        Example(tab.notes, tab.notes.map { it.column * secondsPerColumn }, tab.instrument)

    /** How many notes of [examples] the weights [w] place as written (course and fret), and how many there are. */
    fun score(examples: List<Example>, w: Fingering.Weights): Pair<Int, Int> {
        var hit = 0
        var all = 0
        for (e in examples) {
            val cells = Fingering.place(e.midis, e.starts, e.instrument, e.legato, e.slide, w)
            for (i in e.notes.indices) { all++; if (cells[i] == e.notes[i].course to e.notes[i].fret) hit++ }
        }
        return hit to all
    }

    class Result(val weights: Fingering.Weights, val before: Int, val after: Int, val notes: Int, val changed: Map<String, Pair<Double, Double>>)

    fun fit(examples: List<Example>, base: Fingering.Weights, rounds: Int = 6): Result {
        var w = base
        var best = score(examples, w).first
        val before = best
        val total = examples.sumOf { it.notes.size }
        for (round in 0 until rounds) {
            var improved = false
            for (name in w.toMap().keys) {
                val v = w.toMap().getValue(name)
                val tries = (if (v == 0.0) listOf(0.1, 0.3, 1.0) else listOf(0.0, v * 0.5, v * 2, v * 0.25, v * 4, v + 0.25, v - 0.25)).distinct()
                for (t in tries) {
                    val cand = w.with(mapOf(name to t))
                    if (cand.toMap()[name] == v) continue // an integer weight that rounds back
                    val s = score(examples, cand).first
                    if (s > best) { best = s; w = cand; improved = true }
                }
            }
            if (!improved) break
        }
        val a = base.toMap(); val b = w.toMap()
        return Result(w, before, best, total, a.keys.filter { a[it] != b[it] }.associateWith { a.getValue(it) to b.getValue(it) })
    }
}
