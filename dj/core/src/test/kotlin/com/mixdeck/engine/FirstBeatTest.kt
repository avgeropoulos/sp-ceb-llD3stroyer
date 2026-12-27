package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals
import kotlin.test.assertTrue

/** The very start of a song: whatever leads back to it keeps the beat, and its first beat is heard where it belongs. */
class FirstBeatTest {
    private val sr = 48000
    private val beat = 24000
    private val block = 256
    private val buf = FloatArray(block * 2)
    private val none = FloatArray(0)

    /** A minute at 120 BPM: a knock on every beat, the first one [first] seconds into the file. */
    private fun knocking(first: Double): Pcm {
        val x = FloatArray(60 * sr) { i -> val t = i / sr.toDouble() - first; val at = t - Math.floor(t / 0.5) * 0.5; if (t >= 0 && at < 0.01) (0.8 * sin(2 * PI * 1000 * at + PI / 2)).toFloat() else 0f }
        return ShortArrayPcm.fromFloats(x, x, sr)
    }

    /** Deck A, the only one that's heard, and deck B play the same beat, both [into] of the way into it. */
    private fun together(first: Double, into: Double) = Mixer(sr).apply {
        master = 1f; crossfader = -1f
        for (d in decks) { d.load(knocking(first), TrackAnalysis(120.0, first, 150, none, none, none), "A", "", -14.0); d.keyLock = false }
        decks[0].startAt(0.0); decks[0].hotCue(0, true); for (d in decks) d.startAt((first + 10) * sr + into * beat)
    }

    /** Plays [sec] seconds; how far, in beats, the knocks are from B's beats at the most, and how many there are. */
    private fun Mixer.knocks(sec: Double): Pair<Double, Int> {
        var worst = 0.0; var n = 0; var quiet = 1000
        repeat((sec * sr / block).toInt()) {
            val from = decks[1].beatPosition()
            render(buf, block)
            for (i in 0 until block) if (abs(buf[i * 2]) < 0.05) quiet++ else { if (quiet > 900) { n++; val at = from + (i - 0.003 * sr) / beat; worst = maxOf(worst, abs(at - Math.round(at))) }; quiet = 0 } // (the limiter hears 3 ms ahead)
        }
        return worst to n
    }

    @Test fun backToTheFirstBeat() {
        for (first in listOf(0.0, 0.004, 0.11)) for (into in listOf(0.55, 0.8, 0.97, 0.0, 0.3)) for ((name, press) in listOf<Pair<String, (Mixer) -> Unit>>("a hot cue" to { it.decks[0].hotCue(0, true) },
            "back into its first loop" to { m -> val d = m.decks[0]; val at = d.position; d.startAt(first * sr); d.autoLoop(4.0, true); d.loopToggle(); d.startAt(at); d.loopToggle(true) },
            "SYNC" to { m -> m.decks[0].startAt(first * sr); m.decks[0].syncTo(m.decks[1]) })) {
            val case = "$name, $into into the beat, the first one at $first s"
            val m = together(first, into); press(m)
            assertEquals(0.0, (m.decks[0].beatPosition() - m.decks[1].beatPosition()).let { it - Math.round(it) }, 1e-6, case)
            assertTrue(abs(m.decks[0].beatPosition()) <= 0.51, "$case: at beat ${m.decks[0].beatPosition()}")
            // Pressed before the beat (more than half way into the last one), it's on time for the first one.
            val (off, n) = m.knocks(1.9); assertTrue(off < 0.012, "$case: a knock $off beats beside the beat"); assertTrue(n >= if (into > 0.5) 4 else 3, "$case: $n knocks")
        }
    }

    /** A song that waits before its start is stopped, held or cued like any other. */
    @Test fun beforeTheSong() {
        for ((name, press) in listOf<Pair<String, (Deck) -> Unit>>("❚❚" to { it.pause() }, "a hand on the record" to { it.jogTouch(true) }, "CUE" to { it.cueDown(false) })) {
            val m = together(0.0, 0.6); val d = m.decks[0]; d.hotCue(0, true); assertTrue(d.position < 0); press(d); repeat(60) { m.render(buf, block) }
            assertEquals(0.0, d.position, 1.0, name)
        }
        // (Held there, not a sound of the song gets out; let go, it begins at once.)
        for (lock in listOf(false, true)) for (into in listOf(0.55, 0.7, 0.8, 0.9, 0.95)) {
            val m = together(0.0, into); val d = m.decks[0]; d.keyLock = lock; repeat(20) { m.render(buf, block) }; d.startAt(10.0 * sr + into * beat); m.render(buf, block); d.hotCue(0, true); m.render(buf, block); m.render(buf, block); assertTrue(d.position < 0)
            d.jogTouch(true, forceScratch = true); var most = 0f; repeat(60) { m.render(buf, block); if (it > 1) for (x in buf) most = maxOf(most, abs(x)) }; assertTrue(most < 0.01, "$into into the beat, key lock $lock: a tick of $most")
            d.jogTouch(false); most = 0f; repeat(5) { m.render(buf, block); for (x in buf) most = maxOf(most, abs(x)) }; assertTrue(most > 0.3, "$into into the beat, key lock $lock: let go, but only $most within ${5000 * block / sr} ms")
        }
        val m = together(0.0, 0.6); val d = m.decks[0]; d.hotCue(0, true); d.hotCue(1, false); assertEquals(0.0, d.hotCues[1]); d.loopInHere(false); assertEquals(0.0, d.loopIn)
        d.autoLoop(1.0, true); assertEquals(0.0, d.loopIn); repeat(1000) { m.render(buf, block) }; assertTrue(d.loopOn && d.position in 0.0..24000.0)
        // OUT makes a loop of whole beats there, too, even where the song doesn't start on one.
        val o = together(0.4, 0.6); val e = o.decks[0]; e.startAt(0.0); e.loopInHere(true); assertEquals(0.0, e.loopIn, "the nearest beat isn't in the song, so from the very start"); repeat(150) { o.render(buf, block) }
        e.loopOutHere(true); assertEquals(2.0 * beat, e.loopOut - e.loopIn, 1e-6)
    }

    /** With a hand on the record there's no beat to keep: a hot cue is where it was set. */
    @Test fun aHotCueUnderTheHand() {
        for (into in listOf(0.2, 0.45, 0.7)) {
            val m = together(0.0, into); val d = m.decks[0]; d.clearHotCue(0); d.startAt(20.0 * sr); d.hotCue(0, true); d.startAt(30 * sr + into * beat)
            d.jogTouch(true); d.hotCue(0, true); assertEquals(20.0 * sr, d.position); d.jogTouch(false)
        }
    }

    /** A song whose first beat lies a hair before the file is cued at its very start, not on the second beat. */
    @Test fun theCueIsOnTheFirstBeat() {
        for (first in listOf(-0.008, -0.002, 0.0, 0.004)) assertEquals(maxOf(0.0, first), TrackAnalysis(120.0, first, 150, none, none, none).startCueSec(), 1e-9)
        assertNotEquals(0.0, TrackAnalysis(120.0, -0.1, 150, none, none, none).startCueSec()) // half way into a beat
    }
}
