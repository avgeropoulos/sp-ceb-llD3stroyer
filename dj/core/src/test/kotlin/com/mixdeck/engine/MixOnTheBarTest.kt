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
            m.go(40.0); assertEquals(0.0, m.b.pitch, 1e-6, "$case: back at its own tempo")
        }
    }

    /** A song that's running out is held in a loop: there's time again, so MIX waits for the bar and takes as long as ever. Let out of the loop meanwhile, the old song ends sooner, and so does the blend. */
    @Test fun theLastBarsInALoop() {
        for (style in listOf(AutoMix.Style.SMOOTH, AutoMix.Style.ECHO, AutoMix.Style.FILTER)) for (beats in listOf(0.5, 1.0, 2.0, 4.0, 8.0)) for (at in listOf(110.2, 113.7, 116.1, 118.3, 119.2)) for (out in listOf(null, 0.1, 1.3, 2.7, 6.4, 20.0)) {
            if (style != AutoMix.Style.SMOOTH && (at != 116.1 || beats < 2)) continue
            val case = "$style, a loop of $beats beats from beat $at of 120, left ${out ?: "no"} beats into the blend"
            val m = mixer(at, style = style); for ((d, hz) in listOf(m.a to 700.0, m.b to 1100.0)) d.load(Tone(60 * sr, hz), d.analysis!!, d.title, "", -14.0)
            m.a.startAt(at * 0.5 * sr); m.go(0.05); count = m.a.beatPosition(); m.a.autoLoop(beats, true); m.go(2.6); val usual = m.loudness(0.5)
            m.autoMix.pressed(); assertEquals(AutoMix.State.ARMED, m.autoMix.state, case)
            m.untilB(case, 4.1); assertTrue(abs(m.offBar(count)) < 0.03, "$case: ${m.offBar(count)} beats beside the bar line"); assertEquals(AutoMix.Kind.BARS, m.autoMix.kind, case); assertEquals(8, m.autoMix.runBars, case)
            if (out == null) m.go(33.0) else {
                m.go(out); m.a.loopToggle(); var low = 0.0; var longest = 0.0
                while (m.autoMix.state != AutoMix.State.IDLE || low > 0) { if (m.loudness(0.1) < usual - 5) low += 0.05 else low = 0.0; longest = maxOf(longest, low); assertTrue(longest <= 0.21, "$case: too quiet for $longest s"); assertTrue(count < at + 60, case) }
            }
            m.go(0.5); assertEquals(AutoMix.State.IDLE, m.autoMix.state, case); assertTrue(m.b.playing && !m.a.playing, case); assertEquals(usual, m.loudness(0.5), 1.0, "$case: the new song alone")
        }
    }

    /** An echo out whose old song ends right where the new one starts (or someone skips to its end just before that): it rings as long as any. */
    @Test fun theEchoOfASongThatEnds() {
        /** The beat the old song stopped at, and how loud its echo is from there on. */
        fun echo(end: Double, new: Double, press: Double, skip: Double? = null): Pair<Double, List<Double>> {
            val m = mixer(press, song(new), AutoMix.Style.ECHO); m.a.load(Tone((end * 0.5 * sr).toInt(), 700.0), song(120.0), "Old", "", -14.0); m.a.startAt(press * 0.5 * sr); m.go(0.1)
            m.autoMix.pressed(); assertEquals(AutoMix.State.ARMED, m.autoMix.state)
            while (m.a.playing) { m.go(); if (skip != null && m.a.beatPosition() > skip) m.a.seekFraction(1.0) }
            val at = m.a.beatPosition()
            m.go(0.05); assertEquals(AutoMix.State.RUNNING, m.autoMix.state, "a song that ends at beat $end, left at $skip"); assertTrue(m.b.playing, "a song that ends at beat $end, left at $skip")
            val heard = List(12) { m.loudness(0.25) }
            m.go(3.0); assertEquals(AutoMix.State.IDLE, m.autoMix.state); assertFalse(m.a.playing); assertFalse(m.a.fx.on); assertEquals(1f, m.a.dryLevel); assertEquals(1f, m.crossfader); return at to heard
        }
        for ((new, press) in listOf(170.0 to 112.7, 124.0 to 77.2)) { // (a cut, and a blend of 8 bars)
            val (stopped, usual) = echo(119.9, new, press); assertTrue(usual[3] > -32, "$usual")
            val out = Math.round(stopped - 0.1).toDouble() // where its sound goes, on a beat
            val others = listOf(echo(119.9, new, press, skip = out - 0.3)) + (if (new > 130) listOf(echo(out, new, press)) else listOf())
            // (Skipped, it's over up to 0.3 beats sooner: its echoes are at another place.)
            for ((_, x) in others) for (k in 0..7) assertTrue((k - 1..k + 1).any { abs(usual.getOrElse(it) { 0.0 } - x[k]) < 4 }, "into $new, $k quarter beats on: $x, usually $usual")
        }
    }
    private class Tone(override val frames: Int, val hz: Double) : Pcm {
        override val sampleRate = 44100
        override fun left(frame: Int) = (0.3 * kotlin.math.sin(2 * Math.PI * hz * frame / 44100)).toFloat()
        override fun right(frame: Int) = left(frame)
    }
    /** How loud the next [beats] are, in dB. */
    private fun Mixer.loudness(beats: Double): Double { var sum = 0.0; var n = 0; repeat((beats * 0.5 * sr / block).toInt()) { go(); for (x in buf) { sum += x * x; n++ } }; return 10 * kotlin.math.log10(sum / n + 1e-12) }

    /** A loop made shorter and longer again plays the song's own bars, and one of 2 beats its kicks and snares in turn, whatever went before. */
    @Test fun shorterAndLongerAgain() {
        val half = -0.5; val twice = -2.0
        for ((steps, per) in listOf(listOf(4.0, half, twice) to 4, listOf(4.0, half, half, twice, twice) to 4, listOf(8.0, half, half, half, twice, twice, twice) to 4, listOf(1.0, 4.0) to 4, listOf(2.0, 8.0) to 4, listOf(1.0, 8.0) to 4,
            listOf(1.0, 2.0) to 2, listOf(4.0, half, half, twice) to 2, listOf(0.5, 1.0, 2.0) to 2)) for (at in listOf(20.05, 21.4, 22.75, 23.9)) for (wait in listOf(0.6, 1.3, 2.7, 5.1)) {
            val case = "loops of $steps from beat $at, $wait beats each"; val m = mixer(at)
            for (s in steps) { if (s < 0) m.a.loopResize(-s) else m.a.autoLoop(s, true); m.go(wait) }
            m.autoMix.pressed(); assertEquals(AutoMix.State.ARMED, m.autoMix.state, case); m.untilB(case, 6.1)
            val x = m.a.beatPosition() - m.b.beatPosition(); assertEquals(0.0, x - per * Math.round(x / per), 0.03, "$case: beside what's heard")
        }
    }

    /** The DJ moves the new song's cue, or puts its beat right, while MIX counts down: it starts at its cue as it is then. */
    @Test fun aNewCueWhileMixWaits() {
        for ((new, style) in listOf(song(124.0) to AutoMix.Style.SMOOTH, song(124.0) to AutoMix.Style.QUICK, song(170.0) to AutoMix.Style.SMOOTH)) for (loop in listOf(0.0, 4.0)) for ((name, what) in listOf<Pair<String, (Deck) -> Unit>>(
            "a hot cue" to { it.hotCue(1, true) }, "CUE elsewhere" to { it.seekFraction(0.31); it.cueDown(true) }, "twice the BPM" to { it.setAnalysis(it.analysis!!.withBpm(it.bpm * 2)) }, "half the BPM" to { it.setAnalysis(it.analysis!!.withBpm(it.bpm / 2)) })) {
            val case = "$name, $style into ${new.bpm} BPM, a loop of $loop beats"; val m = mixer(20.4, new, style); val b = m.b
            b.seekFraction(new.secOf(48.0) / 60); b.hotCue(1, true); b.seekFraction(new.secOf(16.0) / 60); b.cueDown(true); assertEquals(16.0, b.beatPosition(), 1e-6)
            if (loop > 0) m.a.autoLoop(loop, true)
            m.autoMix.pressed(); m.go(0.3); assertEquals(AutoMix.State.ARMED, m.autoMix.state, case); what(b); val cue = b.cuePoint / sr; assertTrue(if (name.endsWith("BPM")) cue < 8 else cue > 15, case)
            m.untilB(case, 17.0); assertEquals(cue, b.positionSec, 0.02, "$case: where it starts")
        }
    }
}
