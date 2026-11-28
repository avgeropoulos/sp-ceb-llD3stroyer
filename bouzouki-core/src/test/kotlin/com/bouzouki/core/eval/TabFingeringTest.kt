package com.bouzouki.core.eval

import com.bouzouki.core.song.Fingering
import com.bouzouki.core.song.TabParser
import com.bouzouki.core.song.TuttutFingering
import java.io.File
import java.util.Locale
import kotlin.test.Test

/**
 * The fingering engines against a real player's tab (TAB_FILE, kept outside the repository): each engine is given the
 * tab's pitches only (times from its columns, TAB_STEP seconds a column) and scored on how often it plays a note on
 * the tab's course, and fret. Prints where they differ.
 */
class TabFingeringTest {
    @Test
    fun compare() {
        val f = System.getenv("TAB_FILE")?.let { File(it) } ?: return
        val step = System.getenv("TAB_STEP")?.toDouble() ?: 0.07
        val tab = TabParser.parse(f.readText(), com.bouzouki.core.Instrument.TETRACHORDO)
        val inst = tab.instrument
        val notes = tab.notes
        val midis = notes.map { inst.midiAt(it.course, it.fret) }
        val starts = notes.map { it.column * step }
        val legato = notes.map { it.articulation.isLegato }
        val slide = notes.map { it.articulation == com.bouzouki.core.song.Articulation.SLIDE }
        val engines = linkedMapOf(
            "hmm" to { Fingering.place(midis, starts, inst, legato, slide) },
            "tuttut" to { TuttutFingering.place(midis, inst, legato, TuttutFingering.Weights()) },
            "tuttut+courses" to { TuttutFingering.place(midis, inst, legato) },
        )
        for ((name, run) in engines) {
            val cells = run()
            val course = notes.indices.count { cells[it].first == notes[it].course }
            val fret = notes.indices.count { cells[it] == notes[it].course to notes[it].fret }
            println(String.format(Locale.US, "%-15s course %d/%d (%.1f%%), course and fret %d/%d", name, course, notes.size, 100.0 * course / notes.size, fret, notes.size))
            if (System.getenv("TAB_DIFF") != null) for (i in notes.indices) if (cells[i].first != notes[i].course)
                println("    #$i sys ${notes[i].system} midi ${midis[i]}: tab ${notes[i].course}/${notes[i].fret}, $name ${cells[i].first}/${cells[i].second}")
        }
        // The HMM's weights learnt from this tab.
        val fit = com.bouzouki.core.song.FingeringFit.fit(listOf(com.bouzouki.core.song.FingeringFit.example(tab, step)), Fingering.weights(inst))
        println("fit: ${fit.before} -> ${fit.after} of ${fit.notes}; changed ${fit.changed}")
    }
}
