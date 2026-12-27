package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** The beat grid: a steady one, and one that follows a band that speeds up and slows down. */
class BeatGridTest {
    private val none = FloatArray(1500)

    private fun steady() = TrackAnalysis(120.0, 1.25, 150, none, none, none)

    /** Beats around 100 BPM whose tempo swings by ±3%. */
    private fun moving(): TrackAnalysis {
        val b = DoubleArray(200)
        b[0] = 0.4
        for (i in 1 until b.size) b[i] = b[i - 1] + 0.6 * (1 + 0.03 * sin(i / 20.0))
        val avg = 60.0 * (b.size - 1) / (b.last() - b.first())
        return TrackAnalysis(avg, b[2], 150, none, none, none, beats = b, beatZero = 2)
    }

    @Test fun placesAndTimesAreTheSameThingBothWays() {
        for (a in listOf(steady(), moving())) {
            assertEquals(0.0, a.beatAt(a.firstBeatSec), 1e-9)
            for (beat in listOf(-6.5, -1.0, 0.0, 0.25, 7.5, 64.0, 150.3, 400.0)) assertEquals(beat, a.beatAt(a.secOf(beat)), 1e-7)
        }
        assertEquals(1.25 + 2.0, steady().secOf(4.0), 1e-12)
    }

    @Test fun theLocalTempoFollowsTheBand() {
        val a = moving()
        val slow = a.bpmAt(a.secOf(30.0)); val fast = a.bpmAt(a.secOf(92.0))
        assertTrue(slow in 96.5..98.0, "$slow"); assertTrue(fast in 102.0..103.5, "$fast")
        assertEquals(120.0, steady().bpmAt(3.0))
        // It glides: no jump bigger than 1% from one beat to the next.
        var last = a.bpmAt(a.secOf(0.0))
        for (i in 1..190) { val b = a.bpmAt(a.secOf(i.toDouble())); assertTrue(abs(b / last - 1) < 0.01); last = b }
    }

    @Test fun fixingTheTempoKeepsFollowing() {
        val a = moving()
        val twice = a.withBpm(a.bpm * 2)
        assertEquals(a.secOf(5.0), twice.secOf(10.0), 1e-9)
        assertEquals(a.secOf(5.5), twice.secOf(11.0), 1e-9)
        val half = a.withBpm(a.bpm / 2)
        assertEquals(a.secOf(6.0), half.secOf(3.0), 1e-9)
        val back = a.withBpm(a.bpm, a.secOf(3.2))
        assertEquals(0.0, back.beatAt(a.secOf(3.2)), 1e-9)
        assertNull(a.withBpm(133.0).beats, "a different tempo altogether is a steady grid")
    }

    @Test fun aDeckLoopsAndJumpsOnTheMovingGrid() {
        val a = moving()
        val sr = 8000
        val m = Mixer(sr)
        val d = m.decks[0]
        d.load(ShortArrayPcm(ShortArray(sr * 130 * 2), sr), a, "Live band", "", -14.0)
        d.startAt(a.secOf(40.0) * sr)
        assertEquals(40.0, d.beatPosition(), 1e-6)
        d.autoLoop(4.0, quantize = true)
        assertEquals(a.secOf(44.0) * sr, d.loopOut, 1e-3)
        // ×2 and ½ end on a beat too, though the band's beats aren't all the same length.
        for ((factor, end) in listOf(2.0 to 48.0, 2.0 to 56.0, 0.5 to 48.0, 0.5 to 44.0, 0.5 to 42.0, 0.5 to 41.0, 0.5 to 40.5, 2.0 to 41.0, 2.0 to 42.0, 2.0 to 44.0)) {
            d.loopResize(factor); assertEquals(a.secOf(end) * sr, d.loopOut, 1e-3); assertEquals(end - 40, d.loopBeats, 1e-9)
        }
        d.loopToggle()
        d.beatJump(16.0)
        assertEquals(56.0, d.beatPosition(), 1e-6)
        assertEquals(a.bpmAt(d.positionSec), d.effectiveBpm, 1e-9)
        assertEquals(a.secOf(56.0) * sr, d.nearestBeat(d.position + 100), 1e-3)
        assertEquals(a.beatAt(130.0) - 56.0, d.beatsLeft, 1e-6)
    }

    @Test fun keyLockKeepsTheKey() {
        val d = Deck(0, 44100)
        val key = MusicalKey.fromCamelot("8A")!!
        d.load(ShortArrayPcm(ShortArray(20000), 44100), TrackAnalysis(120.0, 0.0, 150, none, none, none, key, 1f), "", "", -14.0)
        d.pitch = 0.06
        assertEquals(key.transpose(1), d.soundingKey)
        d.keyLock = true
        assertEquals(key, d.soundingKey)
        d.keyShift = -1
        assertEquals(key.transpose(-1), d.soundingKey)
        assertEquals(-1.0, d.pitchSemitones)
        d.keyShift = 9
        assertEquals(Deck.MAX_KEY_SHIFT, d.keyShift)
    }
}
