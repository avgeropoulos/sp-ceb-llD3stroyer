package com.mixdeck.engine

import kotlin.math.abs
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** While MIX waits for the old song's next bar, that song may loop, jump or be held by a hand: the new one comes in on a bar line all the same. */
class MixOnTheBarTest {
    private val sr = 44100
    private val block = 256
    private val buf = FloatArray(block * 2)

    private class Silence(override val frames: Int) : Pcm {
        override val sampleRate = 44100
        override fun left(frame: Int) = 0f
        override fun right(frame: Int) = 0f
    }
    private fun song(bpm: Double, first: Double = 0.0) = TrackAnalysis(bpm, first, 150, FloatArray(1), FloatArray(1), FloatArray(1))
    private val Mixer.a get() = decks[0]
    private val Mixer.b get() = decks[1]

    /** A (120 BPM, a minute long) plays from beat [at]; B waits. */
    private fun mixer(at: Double, new: TrackAnalysis = song(124.0), style: AutoMix.Style = AutoMix.Style.SMOOTH) = Mixer(sr).apply {
        crossfader = -1f; autoMix.style = style
        a.load(Silence(60 * sr), song(120.0), "Old", "", -14.0); b.load(Silence(60 * sr), new, "New", "", -14.0)
        a.startAt(at * 0.5 * sr); render(buf, block)
    }

    /** The beats someone who dances to A has counted. */
    private var count = 0.0
    private fun Mixer.go() { render(buf, block); count += block / (0.5 * sr) }
    private fun Mixer.go(beats: Double) = repeat((beats * 0.5 * sr / block).toInt()) { go() }

    /** Plays until B comes in, at most [most] beats. */
    private fun Mixer.untilB(case: String, most: Double) { val from = count; while (!b.playing) { go(); assertTrue(count - from < most, "$case: nothing after ${count - from} beats") } }
    /** How far, in beats, [x] is from a bar line that's as far from B's beat [entry]. */
    private fun Mixer.offBar(x: Double, entry: Double = 0.0) = (x - (b.beatPosition() - entry)).let { it - 4 * Math.round(it / 4) }

    /** In a loop the bars are counted as they'd go on without it. */
    @Test fun outOfALoop() {
        var n = 0
        for ((new, style) in listOf(song(124.0) to AutoMix.Style.SMOOTH, song(124.0) to AutoMix.Style.QUICK, song(124.0) to AutoMix.Style.ECHO, song(170.0) to AutoMix.Style.SMOOTH))
            for (beats in listOf(0.25, 0.5, 1.0, 2.0, 4.0, 8.0, 16.0)) for (at in listOf(20.05, 21.4, 22.75, 23.9)) for (wait in listOf(0.0, 0.7, 2.2, 5.6)) {
                val case = "$style into ${new.bpm} BPM, a loop of $beats beats from beat $at, MIX $wait beats later"
                val m = mixer(at, new, style); count = m.a.beatPosition()
                m.a.autoLoop(beats, true); m.go(wait); m.autoMix.pressed(); assertEquals(AutoMix.State.ARMED, m.autoMix.state)
                val said = m.autoMix.beatsToStart(); val from = count
                m.untilB(case, 6.1); assertTrue(abs(m.offBar(count)) < 0.03, "$case: ${m.offBar(count)} beats beside the bar line")
                assertEquals(said, Math.round(kotlin.math.ceil(count - from - 0.03)).toInt(), "$case: when it said")
                if (new.bpm < 130) assertEquals(1, m.beatLock.deck, case) // on the beat, and held there
                assertTrue(m.a.loopOn, case); n++
            }
        assertEquals(448, n)
    }

    /** Out of the loop again before the new song is in: from there on the old song's own bars count. */
    @Test fun aLoopLeftWhileMixWaits() {
        for (new in listOf(song(124.0), song(170.0))) for (beats in listOf(0.5, 1.0, 2.0, 4.0, 8.0)) for (at in listOf(20.05, 21.4, 23.6)) for (out in listOf(0.3, 1.2, 1.9)) {
            val case = "into ${new.bpm} BPM, a loop of $beats beats from beat $at, left $out beats after MIX"
            val m = mixer(at, new); m.a.autoLoop(beats, true); m.go(0.1); m.autoMix.pressed(); m.go(out)
            if (m.autoMix.state != AutoMix.State.ARMED) continue // (it's in, or the last beats before an echo out have begun)
            m.a.loopToggle(); m.untilB(case, 6.1); assertTrue(abs(m.offBar(m.a.beatPosition())) < 0.03, "$case: ${m.offBar(m.a.beatPosition())} beats beside the bar line")
        }
        // ... and one that's switched on meanwhile.
        for (beats in listOf(1.0, 2.0, 4.0)) for (wait in listOf(0.3, 1.8, 2.9)) {
            val m = mixer(20.4); count = m.a.beatPosition(); m.autoMix.pressed(); m.go(wait); m.a.autoLoop(beats, true)
            m.untilB("a loop of $beats beats, $wait beats after MIX", 16.1); assertTrue(abs(m.offBar(count)) < 0.03, "a loop of $beats beats, $wait beats after MIX: ${m.offBar(count)}")
        }
    }

    /** Someone jumps in the old song, or holds it. */
    @Test fun jumpsAndHands() {
        for (loop in listOf(0.0, 2.0, 4.0, 8.0)) for (at in listOf(20.05, 21.4, 23.3)) for ((name, what) in listOf<Pair<String, (Mixer) -> Unit>>(
            "a hot cue further on" to { it.a.hotCue(0, true) }, "a hot cue before" to { it.a.hotCue(1, true) }, "one on the beat's edge" to { it.a.hotCue(0, false) }, "the overview" to { it.a.seekFraction(0.41) },
            "a hand on the record" to { m -> m.a.jogTouch(true); m.go(3.3); assertFalse(m.b.playing, "under the hand"); m.a.jogTouch(false) },
            "a scratch" to { m -> m.a.jogTouch(true); repeat(80) { m.a.jogMove(if (it % 20 < 10) 0.02 else -0.017); m.go(0.04); assertFalse(m.b.playing, "under the hand") }; m.a.jogTouch(false) })) {
            val case = "$name, in a loop of $loop beats, from beat $at"
            val m = mixer(at); m.a.hotCue(2, true); m.a.startAt(41 * 0.5 * sr); m.a.hotCue(0, true); m.a.startAt(7 * 0.5 * sr); m.a.hotCue(1, true); m.a.startAt(at * 0.5 * sr); m.go(0.02)
            if (loop > 0) m.a.autoLoop(loop, true)
            m.autoMix.pressed(); m.go(0.3); assertEquals(AutoMix.State.ARMED, m.autoMix.state); what(m)
            m.untilB(case, 17.0); assertTrue(abs(m.offBar(m.a.beatPosition())) < 0.03 || loop == 2.0, "$case: ${m.offBar(m.a.beatPosition())} beats beside the bar line")
            assertEquals(0.0, (m.a.beatPosition() - m.b.beatPosition()).let { it - Math.round(it) }, 0.03, "$case: on the beat")
        }
    }

    /** Where the new song comes in when its parts aren't known: its first bar line, or exactly where the DJ put the cue. */
    @Test fun theNewSongsOwnBars() {
        for ((new, cue, entry) in listOf(Triple(song(124.0), null, 0.0), Triple(song(124.0, -0.2), null, 4.0), Triple(song(124.0, 0.3), 0.0, 0.0), Triple(song(124.0, -0.2), 0.0, 4.0), Triple(song(124.0), 5.0, 5.0), Triple(song(124.0), 2.0, 2.0))) {
            val m = mixer(20.5, new); if (cue != null) { m.b.startAt(if (cue == 0.0) 0.0 else new.secOf(cue) * sr); m.b.pause(); m.b.cueDown(cue > 0) ; repeat(100) { m.go() } }
            m.autoMix.pressed(); m.untilB("cue at $cue", 17.0)
            assertEquals(entry, m.b.beatPosition(), 0.03, "cue at $cue, beat 0 at ${new.firstBeatSec}"); assertTrue(abs(m.offBar(m.a.beatPosition(), entry)) < 0.03)
        }
    }

    /** The old song ends before MIX gets to the bar line it waits for: the new one goes on at once, from its first beat and at full strength. */
    @Test fun theOldSongEndsFirst() {
        for ((new, style) in listOf(song(124.0) to AutoMix.Style.SMOOTH, song(124.0) to AutoMix.Style.QUICK, song(124.0) to AutoMix.Style.ECHO, song(170.0) to AutoMix.Style.SMOOTH)) for ((name, at, what) in listOf<Triple<String, Double, (Mixer) -> Unit>>(
            Triple("skipped to its end", 60.3) { it.a.seekFraction(1.0) }, Triple("skipped to its last beat", 60.3) { it.a.seekFraction(0.9935) },
            Triple("spun to its end by hand", 101.2) { m -> m.a.jogTouch(true); repeat(400) { m.a.jogMove(0.1); m.go(0.05) }; m.a.jogTouch(false) },
            Triple("let out of its last loop", 117.05) { it.a.loopToggle() })) {
            val case = "$name, $style into ${new.bpm} BPM"; val m = mixer(at, new, style); if (name.endsWith("loop")) { m.a.autoLoop(2.0, true); m.go(2.2) }
            m.autoMix.pressed(); assertEquals(AutoMix.State.ARMED, m.autoMix.state, case); m.go(0.1); what(m)
            var quiet = 0; var most = 0; repeat(4 * sr / block) { m.go(); quiet = if (m.a.playing || m.b.playing) 0 else quiet + 1; most = maxOf(most, quiet) }
            assertTrue(m.b.playing && !m.a.playing && most <= 2, "$case: nothing played for $most blocks"); assertEquals(AutoMix.State.IDLE, m.autoMix.state, case)
            assertEquals(1f, m.crossfader, case); assertEquals(0f, m.b.eqLow, case); assertEquals(1f, m.b.volume, case)
        }
    }

    /** The last beat of a song in a loop: there's time, so MIX waits for the beat. */
    @Test fun inTheLastBeatOfTheSong() {
        for (at in listOf(118.3, 118.8, 119.2)) for (beats in listOf(0.5, 1.0)) {
            val case = "a loop of $beats from beat $at of 120"
            val m = mixer(at); count = m.a.beatPosition(); m.a.autoLoop(beats, true); m.autoMix.pressed(); assertEquals(AutoMix.State.ARMED, m.autoMix.state, case); assertFalse(m.b.playing)
            m.untilB(case, 1.1); assertEquals(0.0, (count - m.b.beatPosition()).let { it - Math.round(it) }, 0.03, case); assertEquals(AutoMix.Kind.BEATS, m.autoMix.kind)
            m.go(4.0); assertEquals(AutoMix.State.IDLE, m.autoMix.state); assertTrue(m.b.playing); assertFalse(m.a.playing)
        }
    }
}
