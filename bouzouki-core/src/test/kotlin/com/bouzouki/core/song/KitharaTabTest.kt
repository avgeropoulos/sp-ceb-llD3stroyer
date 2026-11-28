package com.bouzouki.core.song

import com.bouzouki.core.Instrument
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Tabs as kithara.to writes them (lines made up here in that style): lowercase courses, quick groups, braces. */
class KitharaTabTest {
    private val tetra = Instrument.TETRACHORDO

    @Test
    fun readsGroupsBracesAndTabAmongTheChords() {
        val text = """
            Em       D
            d-(7,5,3,-)-----3-5----     } A
            a-(-----,9)-7-9--------9-7  }

            a-(8,7,8,7/7/)
            Em   G d-(57535) D
        """.trimIndent()
        val tab = TabParser.parse(text, tetra)
        val notes = tab.notes.map { it.course to it.fret }
        // The braced system, by column: the group on D, then A's 9 where D rests; then the rest of the line.
        assertEquals(listOf(3 to 7, 3 to 5, 3 to 3, 2 to 9, 2 to 7, 2 to 9, 3 to 3, 3 to 5, 2 to 9, 2 to 7), notes.take(10))
        // The short named line, and the course's notes written among the chords (five quick picks).
        assertEquals(listOf(2 to 8, 2 to 7, 2 to 8, 2 to 7, 2 to 7), notes.subList(10, 15))
        assertEquals(listOf(3 to 5, 3 to 7, 3 to 5, 3 to 3, 3 to 5), notes.subList(15, 20))
        assertEquals(20, notes.size)
        assertTrue(tab.warnings.none { "couldn't be read" in it }, tab.warnings.toString())
    }
}
