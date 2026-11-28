package com.bouzouki.core.eval

import com.bouzouki.core.Instrument
import com.bouzouki.core.song.TabParser
import java.io.File
import kotlin.test.Test

/** Prints how the tab reader reads TAB_FILE (a tab kept outside the repository), note by note. */
class TabFileTest {
    @Test
    fun read() {
        val f = System.getenv("TAB_FILE")?.let { File(it) } ?: return
        val tab = TabParser.parse(f.readText(), Instrument.TETRACHORDO)
        println("instrument ${tab.instrument.name}, ${tab.notes.size} notes, warnings ${tab.warnings}")
        for (n in tab.notes) println("  sys ${n.system} bar ${n.bar} col ${n.column} course ${n.course} fret ${n.fret} ${n.articulation} midi ${tab.instrument.midiAt(n.course, n.fret)}" + if (n.stack.isNotEmpty()) " stack ${n.stack}" else "")
    }
}
