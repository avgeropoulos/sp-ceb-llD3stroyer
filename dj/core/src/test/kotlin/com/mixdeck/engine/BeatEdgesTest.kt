package com.mixdeck.engine

import kotlin.math.abs
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** A deck that's right on a beat is on that beat, not a hair before it on the one before. */
class BeatEdgesTest {
    private val sr = 44100
    private class Silence(override val frames: Int) : Pcm {
        override val sampleRate = 44100
        override fun left(frame: Int) = 0f
        override fun right(frame: Int) = 0f
    }

    private fun deck(r: Random): Deck {
        val bpm = r.nextDouble(70.0, 180.0); val first = r.nextDouble(0.0, 60 / bpm)
        val moving = if (r.nextBoolean()) null else DoubleArray(300).also { t -> t[0] = first; for (i in 1 until t.size) t[i] = t[i - 1] + 60 / bpm * r.nextDouble(0.98, 1.02) }
        val a = TrackAnalysis(bpm, first, 150, FloatArray(1), FloatArray(1), FloatArray(1), beats = moving)
        return Deck(0, sr).apply { load(Silence(120 * sr), a, "", "", -14.0) }
    }

    @Test fun loopsStartOnTheBeatTheDeckIsOn() {
        val r = Random(5)
        repeat(3000) {
            val d = deck(r); val beat = r.nextInt(2, 120)
            d.startAt(d.frameAtBeat(beat.toDouble()))
            assertEquals(beat.toLong(), d.beatIndex())
            d.autoLoop(listOf(0.5, 1.0, 2.0, 4.0).random(r), true)
            assertTrue(abs(d.loopIn - d.position) < 1, "loop from ${d.loopIn}, the deck is at ${d.position}")
        }
    }

    /** A hot cue with quantize on keeps the beat going, and lands at the beat nearest the cue. */
    @Test fun hotCuesLandNearTheCue() {
        val r = Random(6)
        repeat(3000) {
            val d = deck(r); val cue = r.nextDouble(8.0, 60.0)
            d.startAt(d.frameAtBeat(cue)); d.hotCue(0, false)
            d.startAt(d.frameAtBeat(r.nextInt(8, 100) + listOf(0.0, r.nextDouble(), 1e-9, 1 - 1e-9).random(r)))
            val phase = d.beatPhase()
            d.hotCue(0, true)
            assertTrue(abs(d.beatPosition() - cue) < 0.5001, "cue at $cue, landed at ${d.beatPosition()}")
            val off = abs(d.beatPhase() - phase).let { minOf(it, 1 - it) }
            assertTrue(off < 1e-6, "phase $phase, then ${d.beatPhase()}")
        }
    }
}
