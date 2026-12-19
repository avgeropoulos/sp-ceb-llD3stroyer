package com.bouzouki.core.song

import com.bouzouki.core.Dromos
import com.bouzouki.core.Instrument
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class ChordsTest {
    private val fps = BasicPitch.ANNOTATIONS_FPS

    private fun song(notes: List<SongNote> = emptyList(), dromos: Dromos? = Dromos.MINORE) =
        SongAnalysis("id", "", Instrument.TRICHORDO, notes, dromos, 2)

    /** Activations sounding [chords] (midi notes) for [seconds] each, one after another. */
    private fun heard(seconds: Double, vararg chords: List<Int>): BasicPitch.Activations {
        val per = (seconds * fps).toInt()
        val frames = Array(per * chords.size) { t ->
            FloatArray(BasicPitch.N_KEYS).also { row -> for (m in chords[t / per]) row[m - BasicPitch.MIDI_OFFSET] = 0.8f }
        }
        return BasicPitch.Activations(frames, Array(frames.size) { FloatArray(BasicPitch.N_KEYS) })
    }

    private fun spans(n: Int, len: Double = 2.0) = List(n) { it * len to (it + 1) * len }

    @Test
    fun theBandsChordsBarByBar() {
        // Dm, Gm, A (the D minor's dominant, its C# outside the scale), Dm: bass then the triad.
        val act = heard(2.0, listOf(38, 62, 65, 69), listOf(43, 62, 67, 70), listOf(45, 61, 64, 69), listOf(38, 57, 62, 65))
        val got = ChordSource(song(), act).over(spans(4)).map { it?.name(flats = true) }
        assertEquals(listOf("Dm", "Gm", "A", "Dm"), got)
    }

    @Test
    fun theBassNamesTheRoot() {
        // A and C over C in the bass: C major's, not A minor's (C E G A: both triads half there).
        val act = heard(2.0, listOf(36, 60, 64, 67, 69))
        assertEquals(Chord(0, false), ChordSource(song(dromos = null), act).over(spans(1)).single())
    }

    @Test
    fun aPassingNoteDoesntChangeTheChord() {
        // A bar of Dm, then a bar that is Dm but for a short neighbour E: still Dm.
        val notes = listOf(
            SongNote(0.0, 0.5, 62, 0, 0), SongNote(0.5, 1.0, 65, 0, 0), SongNote(1.0, 2.0, 69, 0, 0),
            SongNote(2.0, 3.0, 62, 0, 0), SongNote(3.0, 3.2, 64, 0, 0), SongNote(3.2, 4.0, 65, 0, 0),
        )
        assertEquals(listOf("Dm", "Dm"), ChordSource(song(notes), null).over(spans(2)).map { it?.name() })
    }

    @Test
    fun silenceHasNoChord() {
        val notes = listOf(SongNote(0.0, 1.5, 62, 0, 0), SongNote(0.5, 1.5, 65, 0, 0), SongNote(1.0, 2.0, 69, 0, 0))
        val got = ChordSource(song(notes), null).over(spans(2))
        assertEquals(Chord(2, true), got[0])
        assertNull(got[1])
    }

    @Test
    fun names() {
        assertEquals("Bb", Chord(10, false).name(flats = true))
        assertEquals("A#m", Chord(10, true).name())
        assertEquals("F#", Chord(6, false).name())
    }
}
