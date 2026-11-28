package com.bouzouki.core.song

import com.bouzouki.core.Dromos
import kotlin.test.Test
import kotlin.test.assertEquals

class ScoreTest {
    private fun strokes(at: IntArray, legato: Set<Int> = emptySet(), tremolo: Set<Int> = emptySet(), bar: Int = 32) =
        PickStrokes.of(at, BooleanArray(at.size) { it in legato }, BooleanArray(at.size) { it in tremolo }, bar)
            .joinToString("") { when (it) { Stroke.DOWN -> "D"; Stroke.UP -> "U"; null -> "-" } }

    @Test
    fun eighthsAlternateFromTheBeat() {
        assertEquals("DUDUDUDU", strokes(IntArray(8) { it * 4 }))
        // An eighth off the beat after a quarter is an up stroke.
        assertEquals("DDU", strokes(intArrayOf(0, 8, 12)))
    }

    @Test
    fun sixteenthsAlternateFromEachEighth() {
        assertEquals("DUDUDUDU", strokes(IntArray(8) { it * 2 }))
        // Sixteenths then eighths: the eighths are counted in eighths again (down on the beat).
        assertEquals("DUDUDUDU", strokes(intArrayOf(0, 2, 4, 6, 8, 12, 16, 20)))
    }

    @Test
    fun legatoNotesArentPickedAndThePickCarriesOn() {
        assertEquals("D-DU", strokes(intArrayOf(0, 2, 4, 6), legato = setOf(1)))
    }

    @Test
    fun tremoloStartsDownAndEveryBarStartsDown() {
        assertEquals("DU", strokes(intArrayOf(0, 12), tremolo = setOf(0)))
        // 9/8: a bar of 36 32nds (nine eighths); its second bar starts down too.
        assertEquals("DUDUDUDUDD", strokes(IntArray(10) { it * 4 }, bar = 36))
    }

    @Test
    fun offTheGridTheStrokesAlternate() {
        // Triplet eighths (32nds 0, 3, 5, 8 rounded): off the grid alternate from the note before.
        assertEquals("DUDD", strokes(intArrayOf(0, 3, 5, 8)))
    }

    @Test
    fun keySignaturesAsPlayersWriteThem() {
        val d = 2
        assertEquals(-1, KeySignature.accidentals(Dromos.MINORE, d))
        assertEquals("Dminor", KeySignature.alphaTex(Dromos.MINORE, d))
        assertEquals(-2, KeySignature.accidentals(Dromos.HITZAZ, d)) // Bb Eb, with the F# marked
        assertEquals(2, KeySignature.accidentals(Dromos.MATZORE, d))
        assertEquals("D", KeySignature.alphaTex(Dromos.MATZORE, d))
        assertEquals(0, KeySignature.accidentals(Dromos.MINORE, 9))
        assertEquals("Aminor", KeySignature.alphaTex(Dromos.MINORE, 9))
        assertEquals(-1, KeySignature.accidentals(Dromos.NIHAVENT, d)) // D harmonic minor: Dm with the C#
        assertEquals(1, KeySignature.accidentals(Dromos.RAST, d)) // D mixolydian: G major's
    }

    @Test
    fun metresBars() {
        assertEquals(listOf(32, 16, 24, 72, 36, 28), Meter.entries.map { it.bar32 })
        assertEquals(Meter.NINE_FOUR, Meter.of("NINE_FOUR"))
        assertEquals(Meter.FOUR_FOUR, Meter.of(null))
    }
}
