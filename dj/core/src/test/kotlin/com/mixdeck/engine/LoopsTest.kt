package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** Loops stay on the beat, wherever they're set, and a hand on the record holds it. */
class LoopsTest {
    private val sr = 48000
    private val buf = FloatArray(512)
    private val none = FloatArray(0)

    /** A song of [sec] seconds at 120 BPM (a beat is 24000 frames), with beat 0 at [first]. */
    private fun mixer(sec: Double = 60.0, first: Double = 0.1) = Mixer(sr).apply {
        val x = FloatArray((sec * sr).toInt()) { (0.5 * sin(2 * PI * 90 * it / sr)).toFloat() }
        for (d in decks) d.load(ShortArrayPcm.fromFloats(x, x, sr), TrackAnalysis(120.0, first, 150, none, none, none), "A", "", -14.0)
    }
    private fun Mixer.run(sec: Double, n: Int = 256) = repeat((sec * sr / n).toInt()) { render(buf, n) }

    /** Before the first beat, after the last whole bar, in a file that's a little too short: it goes round, as long as it should be. */
    @Test fun loopsFitInTheSong() {
        for (quantize in listOf(true, false)) for (locked in listOf(false, true)) for ((sec, first, at) in listOf(Triple(10.0, 0.4, 0.1), Triple(10.0, 0.0, 8.7), Triple(10.0, 0.02, 8.1), Triple(10.0, 0.0, 9.9), Triple(3.997, 0.0, 2.1))) {
            val m = mixer(sec, first); val d = m.decks[0]; d.keyLock = locked; d.pitch = if (locked) 0.05 else 0.0
            d.startAt(at * sr); m.run(0.05); d.autoLoop(4.0, quantize)
            val case = "from $at s of $sec, beat 0 at $first, quantize $quantize, key lock $locked: ${d.loopIn / sr}..${d.loopOut / sr}"
            assertTrue(d.loopIn >= 0 && d.loopOut <= sec * sr && d.position in d.loopIn..d.loopOut, case); assertEquals(4 * 24000.0, d.loopOut - d.loopIn, 1e-6, case)
            // The beat goes on through every turn.
            val beat = d.beatPosition(); var frames = 0
            repeat(300) { m.render(buf, 256); frames += 256; val off = (d.beatPosition() - beat - frames * (1 + d.pitch) / 24000).let { it - Math.round(it) }; assertTrue(abs(off) < 0.01, "$case: off the beat by $off after $frames") }
            assertTrue(d.playing && d.loopOn, case)
        }
    }

    @Test fun madeLongerOrSetByHandTheyStillFit() {
        val m = mixer(10.0, 0.0); val d = m.decks[0]; d.startAt(8.1 * sr); m.run(0.05); d.autoLoop(4.0, true); assertEquals(8.0 * sr, d.loopIn, 1e-6)
        d.loopResize(2.0); assertEquals(6.0 * sr, d.loopIn, 1e-6); assertEquals(10.0 * sr, d.loopOut, 1e-6); assertEquals(8.0, d.loopBeats)
        d.loopResize(0.5); assertEquals(8.0 * sr, d.loopOut, 1e-6); m.run(5.0); assertTrue(d.playing && d.position in d.loopIn..d.loopOut)
        // Longer than the song: all of it.
        d.loopResize(8.0); assertEquals(0.0, d.loopIn); assertEquals(10.0 * sr, d.loopOut); m.run(25.0); assertTrue(d.playing)
        // OUT, when the nearest beat is after the end.
        val e = mixer(9.9, 0.0); val f = e.decks[0]; f.startAt(9.0 * sr - 100); f.loopInHere(true); e.run(0.85); f.loopOutHere(true)
        assertEquals(24000.0 * 2, f.loopOut - f.loopIn, 1e-6); assertEquals(9.9 * sr, f.loopOut, 1.0); e.run(3.0); assertTrue(f.playing && f.loopOn)
    }

    /** A hand holds the record: whatever moves the play head, that's the place it holds, and there it stays. */
    @Test fun aHandHoldsTheRecordWhereverItGoes() {
        for ((name, jump) in listOf<Pair<String, (Deck) -> Unit>>("a hot cue" to { it.hotCue(0, false) }, "a hot cue on the beat" to { it.hotCue(0, true) }, "the overview" to { it.seekFraction(0.5) },
            "CUE" to { it.cueDown(false) }, "back into the loop" to { it.loopToggle() }, "a shorter loop" to { it.loopToggle(); it.loopResize(0.25) }, "SYNC" to { it.syncTo(it) })) for (locked in listOf(false, true)) {
            val m = mixer(); val d = m.decks[0]; d.keyLock = locked; d.pitch = 0.05
            d.startAt(5.0 * sr); m.run(0.1); d.hotCue(0, false); d.loopInHere(false); m.run(1.0); d.loopOutHere(false); d.loopToggle(); m.run(3.0)
            d.jogTouch(true); m.run(0.2); jump(d); val at = d.position; m.run(0.5)
            assertEquals(at, d.position, 0.002 * sr, "$name with a hand on the record, key lock $locked")
            d.jogMove(0.1); m.run(0.3); assertEquals(at + 0.18 * sr, d.position, 0.004 * sr, "$name, then turned on"); d.jogTouch(false)
        }
    }

    /** Turned over the end of a loop and then held: the record goes round with the hand, and stands still with it. */
    @Test fun scratchedOverALoopsEnd() {
        for (beats in listOf(4.0, 1.0, 0.25)) {
            val m = mixer(); val d = m.decks[0]; d.startAt(sr * 20.0); m.run(0.3); d.autoLoop(beats, true); m.run(0.05)
            while (d.loopOut - d.position > 0.05 * sr) m.run(0.006)
            d.jogTouch(true); repeat(20) { d.jogMove(256.0 / sr / 1.8); m.run(0.006) }; m.run(0.2)
            val at = d.position; m.run(0.5); assertEquals(at, d.position, 0.001 * sr, "held still in a loop of $beats beats")
        }
        // Back past the start of the song and then on again: heard at once.
        val m = mixer(); val d = m.decks[0]; d.startAt(sr * 0.5); m.run(0.1); d.jogTouch(true); repeat(40) { d.jogMove(-0.1); m.run(0.01) }; m.run(0.2); assertEquals(0.0, d.position, 5.0)
        d.jogMove(0.1); m.run(0.2); assertEquals(0.18 * sr, d.position, 0.003 * sr)
    }

    /** A hot cue at the very end of a loop leads out of it, and one at its start back to that. */
    @Test fun hotCuesAtTheEdgesOfALoop() {
        for (quantize in listOf(false, true)) for (late in listOf(-0.05, 0.0, 0.05)) for (atEnd in listOf(true, false)) {
            val m = mixer(); val d = m.decks[0]; d.startAt(10.1 * sr); m.run(0.05); d.autoLoop(4.0, true)
            // (the hot cue is set on that beat, before the loop)
            d.loopToggle(); d.pause(); d.seekFraction((if (atEnd) d.loopOut else d.loopIn) / (60.0 * sr)); d.hotCue(0, true); d.seekFraction(d.loopIn / (60.0 * sr)); d.loopToggle(); d.play()
            m.run(1.0 + late); d.hotCue(0, quantize); assertEquals(!atEnd, d.loopOn, "quantize $quantize, $late s late, at the ${if (atEnd) "end" else "start"}")
            m.run(0.4); assertEquals(d.hotCues[0] + 0.4 * sr, d.position, 0.09 * sr)
        }
    }

    /** CUE to a place after the loop: ▶ plays from there. */
    @Test fun cueAfterTheLoop() {
        val m = mixer(); val d = m.decks[0]; d.seekFraction(0.5); d.cueDown(false); d.startAt(10.1 * sr); m.run(0.05); d.autoLoop(4.0, true); m.run(1.0); assertTrue(d.loopOn)
        d.cueDown(false); assertEquals(30.0 * sr, d.position); d.play(); m.run(0.5); assertTrue(d.position > 30.0 * sr); assertFalse(d.loopOn)
    }

    /** Back into the loop from after it: on the beat of the song on the other deck, if that's what quantize is for. */
    @Test fun backIntoTheLoopOnTheBeat() {
        for (wait in listOf(3.03, 3.2, 3.37)) for (beats in listOf(4.0, 0.25)) {
            val m = mixer(); val d = m.decks[0]; d.startAt(10.1 * sr); m.run(0.05); d.autoLoop(beats, true); m.run(1.0); d.loopToggle(); m.run(wait)
            val phase = d.beatPhase(); d.loopToggle(true); assertTrue(d.loopOn); assertEquals(phase, d.beatPhase(), 1e-6, "as far into the beat as it was"); assertTrue(abs(d.position - d.loopIn) <= 12001, "${d.position} next to ${d.loopIn}")
            m.run(3.0); assertTrue(d.position in d.loopIn..d.loopOut)
            d.loopToggle(); m.run(2.2); d.loopToggle(); assertEquals(d.loopIn, d.position, 1e-6, "without it right to the start")
        }
    }
}
