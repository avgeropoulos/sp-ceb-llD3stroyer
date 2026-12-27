package com.mixdeck.engine

import kotlin.math.abs
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** With key lock, a song whose key clashes is moved a semitone or two: the same rule for suggestions, loading and MIX. */
class KeyMatchTest {
    private val sr = 8000

    private fun Mixer.load(i: Int, bpm: Double, camelot: String?, conf: Float = 0.9f, cents: Float = 0f) {
        val secs = 60
        val a = TrackAnalysis(bpm, 0.0, 150, FloatArray(150 * secs) { 0.5f }, FloatArray(150 * secs), FloatArray(150 * secs))
            .withKey(camelot?.let { MusicalKey.fromCamelot(it)!! }, conf, cents)
        decks[i].load(ShortArrayPcm(ShortArray(sr * secs * 2), sr), a, "Song $i", "Someone", -14.0)
    }

    private fun mixer(a: String?, b: String?, lock: Boolean = true, bpmB: Double = 122.0, conf: Float = 0.9f, cents: Float = 0f): Mixer {
        val m = Mixer(sr)
        for (d in m.decks) d.keyLock = lock
        m.load(0, 120.0, a); m.load(1, bpmB, b, conf, cents)
        return m
    }

    private fun profile(d: Deck) = TrackProfile("t${d.index}", d.title + d.index, d.artist + d.index, d.bpm, d.key, d.analysis!!.keyConfidence, 6f, null, 60.0, d.analysis!!.tuningCents)

    /** What the suggestion promised is what the deck does. */
    @Test fun loadingDoesWhatTheSuggestionSaid() {
        var moved = 0
        for (a in 1..12) for (la in listOf("A", "B")) for (b in 1..12) for (lb in listOf("A", "B")) for (cents in listOf(0f, 30f)) {
            val m = mixer("$a$la", "$b$lb", cents = cents)
            m.decks[0].pitch = 0.03 // key lock: the playing song's tempo doesn't matter
            val s = NextTrack.score(NowPlaying(profile(m.decks[0]), 0.03, keyLock = true), profile(m.decks[1]))
            m.matchKey(1)
            assertEquals(s.keyShift, m.decks[1].keyShift, "$a$la → $b$lb, $cents cents")
            if (cents == 0f) assertEquals(s.keyTo, m.decks[1].soundingKey)
            if (s.keyShift != 0) moved++
        }
        assertTrue(moved > 100, "clashes are moved: $moved")
    }

    @Test fun nothingMovesWithoutAReason() {
        fun shift(m: Mixer): Int { m.matchKey(1); return m.decks[1].keyShift }
        assertEquals(0, shift(mixer("8A", "9A")), "they fit already")
        assertEquals(0, shift(mixer("8A", "3A", lock = false)), "no key lock")
        assertEquals(0, shift(mixer("8A", "3A", conf = 0.2f)), "a guess at the key")
        assertEquals(0, shift(mixer("8A", null)))
        assertTrue(shift(mixer("8A", "3A")) != 0, "a semitone apart")
        // The DJ picked this song's key: it stays, 0 too.
        val m = mixer("8A", "3A")
        m.decks[1].keyPicked = true
        assertEquals(0, shift(m))
        m.load(1, 122.0, "3A")
        assertTrue(shift(m) != 0, "the next song starts afresh")
    }

    /** Holding KEY finds a fit for any two keys, by as little as possible, even when the keys aren't sure. */
    @Test fun askedForItAlwaysFits() {
        for (a in 1..12) for (b in 1..12) for (l in listOf("AA", "AB", "BB")) {
            val m = mixer("$a${l[0]}", "$b${l[1]}", conf = 0.2f)
            val n = NextTrack.shiftToFit(m.decks[0], m.decks[1], asked = true)!!
            m.decks[1].keyShift = n
            val r = NextTrack.relation(m.decks[0].soundingKey!!, m.decks[1].soundingKey!!)
            assertTrue(r.fit >= 0.6 && abs(n) <= 2, "$a${l[0]} and $b${l[1]}: moved $n gives ${r.move}")
        }
        assertNull(NextTrack.shiftToFit(mixer("8A", null).decks[0], mixer("8A", null).decks[1], asked = true))
        assertEquals(0, NextTrack.shiftToFit(mixer("8A", "8A").decks[0], mixer("8A", "8A").decks[1], asked = true))
    }

    /** The other deck without key lock, sped up a semitone: its key as heard is what counts. */
    @Test fun goesByWhatTheOtherDeckSoundsLike() {
        val m = mixer("8A", "8A")
        m.decks[0].keyLock = false; m.decks[0].pitch = Math.pow(2.0, 1 / 12.0) - 1
        assertEquals("3A", m.decks[0].soundingKey!!.camelot)
        m.matchKey(1)
        assertEquals("3A", m.decks[1].soundingKey!!.camelot)
    }

    // ------------------------------------------------------------------ MIX

    private fun Mixer.start(): Mixer {
        val buf = FloatArray(512)
        decks[0].play(); repeat(40) { render(buf, 256) }
        mixPressed()
        return this
    }

    @Test fun mixMovesTheKeyBeforeTheSongComesIn() {
        val m = mixer("8A", "3A").start()
        assertTrue(!m.decks[1].playing && m.decks[1].keyShift != 0)
        assertTrue(NextTrack.relation(m.decks[0].soundingKey!!, m.decks[1].soundingKey!!).fit >= 0.6)
        val shift = m.decks[1].keyShift
        val buf = FloatArray(512)
        while (m.autoMix.state != AutoMix.State.IDLE) m.render(buf, 256)
        assertEquals(shift, m.decks[1].keyShift, "it stays: a key that jumps while the song plays is heard")
    }

    @Test fun mixLeavesTheKeyAlone() {
        assertEquals(0, mixer("8A", "9A").start().decks[1].keyShift, "they fit")
        assertEquals(0, mixer("8A", "3A", lock = false).start().decks[1].keyShift, "no key lock")
        val picked = mixer("8A", "3A"); picked.decks[1].keyPicked = true
        assertEquals(0, picked.start().decks[1].keyShift, "the DJ's choice")
        // Too far apart to blend: an echo out, where the keys hardly meet.
        val far = mixer("8A", "3A", bpmB = 90.0).start()
        assertTrue(far.autoMix.runStyle == AutoMix.Style.ECHO || far.decks[1].pitch == 0.0)
        assertEquals(0, far.decks[1].keyShift)
        // Already playing: moving it now would be heard.
        val both = mixer("8A", "3A"); both.decks[1].play()
        assertEquals(0, both.start().decks[1].keyShift)
    }

    /** 14% apart: too far to blend like vinyl, fine with key lock. */
    @Test fun keyLockBlendsTemposThatAreFurtherApart() {
        assertEquals(0.0, mixer("8A", "8A", lock = false, bpmB = 105.0).start().decks[1].pitch, "an echo out, at its own speed")
        assertTrue(abs(mixer("8A", "8A", bpmB = 105.0).start().decks[1].pitch - (120.0 / 105 - 1)) < 1e-3, "a blend, on the beat")
    }
}
