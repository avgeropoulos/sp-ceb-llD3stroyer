package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.log10
import kotlin.math.round
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

/** MIX: the one-tap blend from the playing deck into the waiting one. */
class AutoMixTest {
    private val sr = 44100
    private val block = 256

    private companion object {
        val pcmA = synthBeat(93.0, 60.0)
        val pcmB = synthBeat(95.0, 60.0, seed = 2)
        val anA = Analyzer.analyze(pcmA)
        val anB = Analyzer.analyze(pcmB)

        // Two beats with no sharp edges, so anything sharp in the mix is MIX's doing: 120 and 124 BPM,
        // each with its own bass note (45 / 70 Hz) and pad (330 / 262 Hz), on a known beat grid.
        val smoothA = smoothBeat(120.0, 60.0, 45.0, 330.0)
        val smoothB = smoothBeat(124.0, 60.0, 70.0, 262.0)

        fun smoothBeat(bpm: Double, seconds: Double, bassHz: Double, padHz: Double, sr: Int = 44100): ShortArrayPcm {
            val n = (seconds * sr).toInt()
            val out = FloatArray(n)
            val beat = 60.0 / bpm
            for (i in 0 until n) {
                val t = i.toDouble() / sr
                val tb = t % beat
                // A soft 110 Hz kick: 8 ms raised-cosine attack, decaying, tapered to nothing before the next beat.
                val att = if (tb < 0.008) 0.5 - 0.5 * cos(PI * tb / 0.008) else 1.0
                val taper = if (tb > 0.8 * beat) 0.5 + 0.5 * cos(PI * (tb - 0.8 * beat) / (0.2 * beat)) else 1.0
                val kick = sin(2 * PI * 110 * tb) * att * taper * exp(-tb * 7) * 0.35
                out[i] = (kick + sin(2 * PI * bassHz * t) * 0.25 + sin(2 * PI * padHz * t) * 0.1).toFloat()
            }
            return ShortArrayPcm.fromFloats(out, out, sr)
        }

        /** A beat grid from 0 s with the music starting there (so the first downbeat, and phrase 1, is beat 0). */
        fun grid(bpm: Double, seconds: Int): TrackAnalysis {
            val n = 150 * seconds
            return TrackAnalysis(bpm, 0.0, 150, FloatArray(n) { 0.5f }, FloatArray(n), FloatArray(n))
        }
    }

    private val buf = FloatArray(block * 2)
    private fun Mixer.run(blocks: Int) = repeat(blocks) { render(buf, block) }
    private val Mixer.a get() = decks[0]
    private val Mixer.b get() = decks[1]

    /** "Air Force Ones" (93 BPM) plays on A for a second; "Grillz" (95 BPM) waits on B. */
    private fun setup(bAnalysis: TrackAnalysis = anB, style: AutoMix.Style = AutoMix.Style.SMOOTH): Mixer {
        val m = Mixer(sr)
        m.a.load(pcmA, anA, "Air Force Ones", "Nelly", -14.0)
        m.b.load(pcmB, bAnalysis, "Grillz", "Nelly", -14.0)
        m.autoMix.style = style
        m.a.play()
        m.run(sr / block)
        return m
    }

    /** The smooth beats: A (120 BPM) plays for [playSec]; B (124 BPM) waits. Quiet, so the limiter never acts. */
    private fun smoothSetup(style: AutoMix.Style = AutoMix.Style.SMOOTH, playSec: Double = 1.0): Mixer {
        val m = Mixer(sr)
        m.master = 0.4f
        m.a.load(smoothA, grid(120.0, 60), "Low Rider", "War", -14.0)
        m.b.load(smoothB, grid(124.0, 60), "Pick Up the Pieces", "AWB", -14.0)
        m.autoMix.style = style
        m.a.play()
        m.run((playSec * sr / block).toInt())
        return m
    }

    /** Collects the left channel of everything rendered through [render]. */
    private class Tape {
        var x = FloatArray(1 shl 16); var n = 0
        fun add(b: FloatArray, frames: Int) {
            if (n + frames > x.size) x = x.copyOf(maxOf(x.size * 2, n + frames))
            for (i in 0 until frames) x[n + i] = b[i * 2]
            n += frames
        }
    }

    private fun Mixer.render(tape: Tape) { render(buf, block); tape.add(buf, block) }

    /** The largest second difference: a smooth (low-pitched) signal keeps it tiny, a step in gain shows up at once. */
    private fun maxD2(x: FloatArray, from: Int, to: Int): Double {
        var mx = 0.0
        for (i in maxOf(2, from) until to) mx = maxOf(mx, abs(x[i] - 2.0 * x[i - 1] + x[i - 2]))
        return mx
    }

    /** The amplitude of [f] Hz in [n] samples of [x] from [start] (a Hann-windowed DFT bin). */
    private fun amp(x: FloatArray, start: Int, n: Int, f: Double): Double {
        val w = 2 * PI * f / sr
        var re = 0.0; var im = 0.0; var ws = 0.0
        for (i in 0 until n) {
            val h = 0.5 - 0.5 * cos(2 * PI * i / (n - 1))
            re += x[start + i] * h * cos(w * i); im -= x[start + i] * h * sin(w * i); ws += h
        }
        return 2 * sqrt(re * re + im * im) / ws
    }

    /** Runs block by block until MIX is idle again (at most [maxSec] seconds), calling [each] after every block. */
    private fun Mixer.runMix(maxSec: Double = 60.0, each: () -> Unit = {}): Int {
        var blocks = 0
        while (autoMix.state != AutoMix.State.IDLE && blocks < maxSec * sr / block) { run(1); blocks++; each() }
        assertEquals(AutoMix.State.IDLE, autoMix.state, "MIX finished")
        return blocks
    }

    private fun phaseErrorSec(m: Mixer): Double {
        val d = abs(m.a.beatPhase() - m.b.beatPhase()).let { minOf(it, 1 - it) }
        return d * 60 / m.a.effectiveBpm
    }

    /** (a) B starts from its cue (its first downbeat) on one of A's bar lines and stays in phase. */
    @Test fun startsOnTheBarInPhase() {
        val m = setup()
        m.mixPressed()
        assertEquals(AutoMix.State.ARMED, m.autoMix.state)
        val n = m.autoMix.beatsToStart()
        assertEquals("Grillz starts on deck B in $n beat${if (n == 1) "" else "s"} · tap MIX to cancel", m.autoMix.message)
        assertTrue(n in 1..16, "starts within 4 bars ($n beats)")
        var fbAtStart = 0.0
        var blocks = 0
        while (!m.b.playing && blocks < 15 * sr / block) { fbAtStart = m.a.beatPosition(); m.run(1); blocks++ }
        assertTrue(m.b.playing, "B started")
        assertEquals(AutoMix.State.RUNNING, m.autoMix.state)
        val offBar = fbAtStart - 4 * round(fbAtStart / 4)
        assertTrue(abs(offBar) < 0.05, "B started ${"%.3f".format(offBar)} beats from A's bar line")
        assertEquals("Mixing into Grillz over 8 bars · touch the crossfader to take over", m.autoMix.message)
        m.run(2 * sr / block)
        val err = phaseErrorSec(m)
        assertTrue(err < 0.001, "beats ${"%.2f".format(err * 1000)} ms apart after 2 s")
    }

    /** (b) The crossfader only moves one way, from A's end to B's, on an S-curve (slow, faster, slow). */
    @Test fun crossfaderMovesOneWay() {
        val m = setup()
        m.crossfader = 0f
        m.mixPressed()
        assertEquals(-1f, m.crossfader, "from the centre to A's end before B comes in")
        var last = m.crossfader
        var steps = ArrayList<Float>()
        m.runMix {
            assertTrue(m.crossfader >= last, "never moves back (${m.crossfader} after $last)")
            if (m.autoMix.state == AutoMix.State.RUNNING) steps += m.crossfader - last
            last = m.crossfader
        }
        assertEquals(1f, m.crossfader)
        val k = steps.size
        val edge = steps.subList(0, k / 10).average(); val middle = steps.subList(k * 45 / 100, k * 55 / 100).average()
        assertTrue(middle > 3 * edge, "eased: ${"%.5f".format(edge)} per block at the start, ${"%.5f".format(middle)} in the middle")
    }

    /** (c) The basses swap gradually over the bar around the middle (beats 14 to 18 of 32), never both full. */
    @Test fun bassSwapsSmoothlyAroundTheMiddle() {
        val m = setup()
        m.mixPressed()
        assertEquals(-1f, m.b.eqLow, "the incoming bass is held back")
        var lowA = m.a.eqLow; var lowB = m.b.eqLow
        var swappedAt = -1.0; var messages = 0; var seq = m.autoMix.messageSeq
        m.runMix {
            if (m.autoMix.state != AutoMix.State.RUNNING) return@runMix
            val done = m.autoMix.done
            assertTrue(abs(m.a.eqLow - lowA) < 0.08 && abs(m.b.eqLow - lowB) < 0.08,
                "LOW knobs glide (A ${m.a.eqLow} after $lowA, B ${m.b.eqLow} after $lowB at beat $done)")
            lowA = m.a.eqLow; lowB = m.b.eqLow
            if (done < 13.9) assertEquals(-1f, lowB, "B's bass held back at beat $done")
            if (done < 13.9) assertEquals(0f, lowA, "A's bass full at beat $done")
            val power = AutoMix.knobToGain(lowA).let { it * it } + AutoMix.knobToGain(lowB).let { it * it }
            assertTrue(power <= 1.001, "bass EQs add up to ${"%.3f".format(power)} of one full bass at beat $done")
            if (m.autoMix.messageSeq != seq) {
                seq = m.autoMix.messageSeq
                if (m.autoMix.message == "Bass swapped") { messages++; swappedAt = done }
            }
        }
        assertEquals(1, messages)
        assertTrue(swappedAt in 18.0..18.1, "the swap was done at beat $swappedAt")
        assertEquals(0f, m.b.eqLow)
    }

    /** (d) At the end A is stopped on a clean channel and B plays alone. */
    @Test fun finishesClean() {
        val m = setup()
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.RUNNING) m.run(1)
        // Things the user may touch during a smooth blend that aren't a take-over (MIX doesn't move them).
        m.a.fx.on = true; m.a.filter = 0.3f; m.a.trimDb = 2.0; m.a.autoLoop(4.0, true)
        m.runMix()
        assertFalse(m.a.playing)
        assertEquals(listOf(0f, 0f, 0f), listOf(m.a.eqLow, m.a.eqMid, m.a.eqHigh))
        assertEquals(0f, m.a.filter); assertEquals(0.0, m.a.trimDb)
        assertFalse(m.a.fx.on); assertFalse(m.a.loopOn)
        assertEquals(1f, m.crossfader)
        assertTrue(m.b.playing)
        assertEquals(listOf(0f, 0f, 0f), listOf(m.b.eqLow, m.b.eqMid, m.b.eqHigh))
        assertEquals("Now playing Grillz · tap NEXT for what fits after it", m.autoMix.message)
    }

    /** (e) Touching the crossfader takes over: everything stays where it is. */
    @Test fun touchingTheCrossfaderTakesOver() {
        val m = setup()
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.done < 6) m.run(1)
        val eq = m.decks.map { listOf(it.eqLow, it.eqMid, it.eqHigh) }
        m.crossfader = 0.3f
        m.run(1)
        assertEquals(AutoMix.State.IDLE, m.autoMix.state)
        assertEquals(0.3f, m.crossfader)
        assertEquals(eq, m.decks.map { listOf(it.eqLow, it.eqMid, it.eqHigh) })
        assertTrue(m.a.playing && m.b.playing)
        assertEquals("You've got it: MIX stopped at bar 2 of 8", m.autoMix.message)
        m.run(sr / block)
        assertEquals(0.3f, m.crossfader, "and MIX leaves it alone afterwards")
        m.run(sr / block)
        assertEquals(m.crossfaderGains(), m.channelGains, "the crossfader's own curve, 2 s later")
    }

    /** Turning a knob MIX moves (LOW, or the mids and highs it eases) or a volume fader also takes over; so does a second tap. */
    @Test fun otherControlsTakeOver() {
        for (touch in listOf<(Mixer) -> Unit>({ it.b.eqLow = -0.5f }, { it.a.volume = 0.8f }, { it.b.volume = 0.7f },
            { it.b.eqHigh = 0.3f }, { it.a.eqMid = -0.4f }, { it.b.pitch += 0.01 }, { it.a.pitch -= 0.01 }, { it.mixPressed() })) {
            val m = setup()
            m.mixPressed()
            while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.done < 2) m.run(1)
            touch(m)
            val tempos = m.a.pitch to m.b.pitch
            m.run(1)
            assertEquals(AutoMix.State.IDLE, m.autoMix.state)
            assertTrue(m.autoMix.message!!.startsWith("You've got it: MIX stopped at bar 1 of 8"))
            m.run(12 * sr / block) // (past the middle of the blend, where MIX would move the tempos)
            assertEquals(tempos, m.a.pitch to m.b.pitch, "nothing moves a tempo any more")
        }
        // While waiting for the bar: a second tap cancels and B stays stopped.
        val m = setup()
        m.mixPressed()
        m.mixPressed()
        assertEquals(AutoMix.State.IDLE, m.autoMix.state)
        assertEquals("MIX cancelled", m.autoMix.message)
        m.run(5 * sr / block)
        assertFalse(m.b.playing)
    }

    /** Cancelled before B started (nothing was heard): the crossfader and B's knobs and trim go back to how they were. */
    @Test fun cancellingBeforeTheStartPutsThingsBack() {
        for (cancel in listOf<(Mixer) -> Unit>({ it.mixPressed() }, { it.playPressed(1) })) {
            val m = setup()
            m.crossfader = 0f; m.b.eqLow = -0.2f; m.b.eqHigh = 0.1f; m.b.trimDb = 1.5
            m.mixPressed()
            assertEquals(-1f, m.crossfader); assertEquals(-1f, m.b.eqLow)
            assertEquals(0.0, m.b.trimDb, "B brought to A's loudness")
            cancel(m)
            m.run(1)
            assertEquals(AutoMix.State.IDLE, m.autoMix.state)
            assertEquals("MIX cancelled", m.autoMix.message)
            assertEquals(0f, m.crossfader, "crossfader back in the middle")
            assertEquals(-0.2f, m.b.eqLow, "B's LOW back where it was")
            assertEquals(0.1f, m.b.eqHigh); assertEquals(1.5, m.b.trimDb)
        }
        // Moving the crossfader cancels too, and it stays where the user put it.
        val m = setup()
        m.crossfader = 0f
        m.mixPressed()
        m.crossfader = -0.5f
        m.run(1)
        assertEquals(AutoMix.State.IDLE, m.autoMix.state)
        assertEquals(-0.5f, m.crossfader)
        assertEquals(0f, m.b.eqLow, "B's LOW back to flat")
    }

    /** Mid-blend, A is paused, ejected or gets a new song: B carries on alone, at full volume with its bass. */
    @Test fun theOldDeckGoingFinishesTheMix() {
        for (gone in listOf<(Mixer) -> Unit>({ it.a.pause() }, { it.a.eject() }, { it.a.load(pcmB, anB, "Hot in Herre", "Nelly", -14.0) })) {
            val m = setup()
            m.mixPressed()
            while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.done < 6) m.run(1)
            assertEquals(-1f, m.b.eqLow, "before the swap")
            gone(m)
            m.run(1)
            assertEquals(AutoMix.State.IDLE, m.autoMix.state)
            assertEquals(1f, m.crossfader, "all the way to B")
            assertEquals(0f, m.b.eqLow, "B's bass is back")
            assertTrue(m.b.playing)
            assertFalse(m.a.playing)
            assertEquals("Now playing Grillz · tap NEXT for what fits after it", m.autoMix.message)
            m.run(2 * sr / block)
            assertEquals(1f, m.channelGains.second, "B at full volume once MIX has handed back")
        }
    }

    /** The new song ends mid-blend (shorter than the MIX): A plays on as it was before MIX. */
    @Test fun theNewSongEndingGoesBackToTheOldOne() {
        val short = synthBeat(95.0, 12.0, seed = 3)
        val m = setup()
        // Without its parts MIX can't tell how short it is (with them it would blend faster).
        val noParts = Analyzer.analyze(short).let { TrackAnalysis(it.bpm, it.firstBeatSec, it.binsPerSecond, it.peak, it.bass, it.treble) }
        m.b.load(short, noParts, "Jingle", "Nelly", -14.0)
        m.autoMix.bars = 16
        m.crossfader = 0f
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.IDLE) m.run(1)
        assertFalse(m.b.playing, "the jingle ended")
        assertTrue(m.a.playing)
        assertEquals(-1f, m.crossfader, "back to A's end, where MIX started")
        assertEquals(0f, m.a.eqLow, "A has its bass")
        assertEquals("MIX stopped: Jingle isn't playing", m.autoMix.message)
    }

    /** (f) Six beats left: a short mix that finishes before A runs out. */
    @Test fun shortMixFinishesBeforeTheEnd() {
        val m = setup()
        val frames = pcmA.frames
        m.a.seekFraction((frames - 6.2 * m.a.framesPerBeat) / frames)
        m.mixPressed()
        assertEquals("Short mix: 6 beats left in Air Force Ones", m.autoMix.message)
        assertEquals(AutoMix.Kind.BEATS, m.autoMix.kind)
        var leftAtEnd = 0.0
        m.runMix(maxSec = 6.0) { if (m.autoMix.state == AutoMix.State.IDLE) leftAtEnd = (frames - m.a.position) / m.a.framesPerBeat }
        assertTrue(leftAtEnd > 0.1, "finished $leftAtEnd beats before A's end")
        assertFalse(m.a.playing)
        assertTrue(m.b.playing)
        assertEquals(1f, m.crossfader)
        assertEquals("Now playing Grillz · tap NEXT for what fits after it", m.autoMix.message)
    }

    /** (g) No beat to follow: B starts now and fades in over 10 seconds, the basses crossing at 5. */
    @Test fun noBeatFadesOverTenSeconds() {
        val m = setup(anB.withBpm(0.0))
        m.mixPressed()
        assertTrue(m.b.playing, "starts now")
        assertEquals("No beat to follow: fading over 10 seconds", m.autoMix.message)
        var crossAt = -1
        var n = 0
        val blocks = m.runMix { n++; if (crossAt < 0 && m.b.eqLow > m.a.eqLow) crossAt = n }
        val secs = blocks * block.toDouble() / sr
        assertTrue(abs(secs - 10) < 0.02, "faded over $secs s")
        val crossSec = crossAt * block.toDouble() / sr
        assertTrue(abs(crossSec - 5) < 0.05, "basses crossed at $crossSec s")
        assertEquals(1f, m.crossfader)
        assertFalse(m.a.playing)
    }

    /** A short loop on A never reaches the bar line: B starts on A's next whole beat instead. */
    @Test fun loopOnTheOldDeckStartsOnTheNextBeat() {
        val m = setup()
        m.a.autoLoop(1.0, true)
        m.mixPressed()
        var blocks = 0
        while (!m.b.playing && blocks < 10 * sr / block) { m.run(1); blocks++ }
        assertTrue(m.b.playing)
        val beats = blocks * block.toDouble() / sr * m.a.effectiveBpm / 60
        assertTrue(beats <= 5.5 + 0.02, "started after $beats beats")
        m.run(sr / block)
        assertTrue(phaseErrorSec(m) < 0.001, "in phase")
    }

    @Test fun needsAPlayingDeckAndASongToMixInto() {
        val m = Mixer(sr)
        m.a.load(pcmA, anA, "Air Force Ones", "Nelly", -14.0)
        m.mixPressed()
        assertEquals("Start a song first: press ▶ on deck A or B", m.autoMix.message)
        m.a.play()
        m.mixPressed()
        assertEquals("Load the next song first: tap NEXT", m.autoMix.message)
        assertEquals(AutoMix.State.IDLE, m.autoMix.state)
        assertEquals(2, m.autoMix.messageSeq)
    }

    @Test fun bothPlayingBlendsAtOnceOutOfTheFavouredDeck() {
        val m = setup()
        m.b.play()
        m.crossfader = 0.4f // favours B
        m.mixPressed()
        assertEquals(AutoMix.State.RUNNING, m.autoMix.state)
        assertEquals(1, m.autoMix.from)
        assertEquals("Mixing into Air Force Ones over 8 bars · touch the crossfader to take over", m.autoMix.message)
        var last = m.crossfader
        m.runMix { assertTrue(m.crossfader <= last); last = m.crossfader }
        assertEquals(-1f, m.crossfader)
        assertFalse(m.b.playing); assertTrue(m.a.playing)
    }

    @Test fun lengthIsFourToThirtyTwoBars() {
        val m = Mixer(sr)
        m.autoMix.bars = 16
        assertEquals(16, m.autoMix.bars)
        m.autoMix.bars = 5
        assertEquals(8, m.autoMix.bars, "anything else is the default")
        val s = setup()
        s.autoMix.bars = 4
        s.mixPressed()
        while (s.autoMix.state != AutoMix.State.RUNNING) s.run(1)
        assertEquals(4, s.autoMix.runBars)
        // Counted at A's tempo, block by block (A follows B's tempo glide in the second half).
        var beats = 0.0
        s.runMix { beats += block.toDouble() / sr * s.a.effectiveBpm / 60 }
        assertTrue(abs(beats - 16) < 0.05, "4 bars took $beats beats")
    }

    // ------------------------------------------------------------------ smoothness

    /**
     * No clicks: every style, rendered from two smooth beats, never has a sample-to-sample jump
     * bigger than the songs themselves have when they play alone. The check catches a 0.2% step.
     */
    @Test fun noClicksInAnyStyle() {
        // How sharp the songs are on their own: A, then B at its own tempo.
        val solo = smoothSetup()
        val base = Tape()
        repeat(3 * sr / block) { solo.render(base) }
        val baseA = maxD2(base.x, block, base.n)
        solo.crossfader = 1f; solo.a.pause(); solo.b.play()
        repeat(sr / block) { solo.render(buf, block) }
        val startB = base.n
        repeat(3 * sr / block) { solo.render(base) }
        val baseB = maxD2(base.x, startB + block, base.n)
        val limit = 1.3 * (baseA + baseB)
        // The detector works: a 0.2% step in A's level, where A is loudest, is caught.
        val stepped = base.x.copyOf(startB)
        var peak = sr; for (i in sr until 2 * sr) if (abs(stepped[i]) > abs(stepped[peak])) peak = i
        for (i in peak until stepped.size) stepped[i] *= 1.002f
        assertTrue(maxD2(stepped, peak - 4, peak + 4) > limit, "a 0.2% step stands out (limit ${"%.6f".format(limit)})")

        for (style in AutoMix.STYLES) {
            val m = smoothSetup(style)
            val tape = Tape()
            m.mixPressed()
            var guard = 0
            while (m.autoMix.state != AutoMix.State.IDLE && guard++ < 40 * sr / block) m.render(tape)
            repeat(4 * sr / block) { m.render(tape) } // and the glide and hand-back after it
            assertEquals(AutoMix.State.IDLE, m.autoMix.state, "$style finished")
            val d2 = maxD2(tape.x, block, tape.n)
            assertTrue(d2 < limit, "$style: largest jump ${"%.6f".format(d2)}, the songs alone ${"%.6f".format(baseA)} / ${"%.6f".format(baseB)}")
        }
        // A fade without a beat, too.
        val m = smoothSetup()
        m.b.setAnalysis(m.b.analysis!!.withBpm(0.0))
        val tape = Tape()
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.IDLE) m.render(tape)
        assertTrue(maxD2(tape.x, block, tape.n) < limit, "no-beat fade")
    }

    /**
     * Bass never doubled: measured in the mix, A's bass note and B's add up to no more than one
     * full bass at any moment, and both are never near full together (nor is the bass ever gone).
     */
    @Test fun bassNeverDoubled() {
        for (style in AutoMix.STYLES) {
            val m = smoothSetup(style)
            val tape = Tape()
            val pitchA = ArrayList<Double>(); val pitchB = ArrayList<Double>(); val running = ArrayList<Boolean>()
            fun rec() { m.render(tape); pitchA += m.a.pitch; pitchB += m.b.pitch; running += m.autoMix.state == AutoMix.State.RUNNING }
            repeat(sr / block) { rec() }
            val win = 8192
            val fullA = amp(tape.x, 0, win, 45.0)
            m.mixPressed()
            var guard = 0
            while (m.autoMix.state != AutoMix.State.IDLE && guard++ < 40 * sr / block) rec()
            repeat(7 * sr / block) { rec() } // Quick's tempo glide carries on after the blend, at most 1% a bar
            val fullB = amp(tape.x, tape.n - win, win, 70.0 * (1 + m.b.pitch))
            assertEquals(0.0, m.b.pitch, "$style: B back at its own tempo")
            var minPower = 9.0; var maxPower = 0.0; var windows = 0
            var s = 0
            while (s + win < tape.n) {
                val b0 = s / block; val b1 = (s + win) / block
                if ((b0 until b1).all { running[it] }) {
                    val mid = (b0 + b1) / 2
                    val ra = amp(tape.x, s, win, 45.0 * (1 + pitchA[mid])) / fullA
                    val rb = amp(tape.x, s, win, 70.0 * (1 + pitchB[mid])) / fullB
                    val power = ra * ra + rb * rb
                    minPower = minOf(minPower, power); maxPower = maxOf(maxPower, power); windows++
                    // One full bass is 1 (doubled would be 2); the kicks make the measurement wobble by about 7%.
                    assertTrue(power < 1.2, "$style: basses add up to ${"%.2f".format(power)} (A ${"%.2f".format(ra)}, B ${"%.2f".format(rb)}) at ${s / sr.toDouble()} s")
                    assertTrue(minOf(ra, rb) < 0.75, "$style: both basses near full (A ${"%.2f".format(ra)}, B ${"%.2f".format(rb)})")
                }
                s += 2048
            }
            assertTrue(windows > 5, "$style: measured $windows windows")
            assertTrue(minPower > 0.3, "$style: the bass never drops out (lowest ${"%.2f".format(minPower)})")
        }
    }

    /**
     * Phrases: B starts from its first downbeat on the A bar that makes the blend end where one of
     * A's phrases does (16 beats from its first downbeat), or where A's sound stops for an echo out.
     */
    @Test fun blendEndsOnThePhrase() {
        for ((style, playSec) in listOf(AutoMix.Style.SMOOTH to 1.0, AutoMix.Style.SMOOTH to 4.6, AutoMix.Style.ECHO to 1.0)) {
            val m = smoothSetup(style, playSec)
            m.mixPressed()
            var startBeat = Double.NaN
            var endBeat = Double.NaN
            var dryEnd = Double.NaN
            var guard = 0
            while (m.autoMix.state != AutoMix.State.IDLE && guard++ < 40 * sr / block) {
                val before = m.a.beatPosition()
                m.run(1)
                if (startBeat.isNaN() && m.b.playing) {
                    startBeat = before
                    // B starts on its own phrase line (its cue, beat 0 of its grid), as far into it as A is past the bar.
                    assertTrue(m.b.beatPosition() in 0.0..0.2, "B started at its beat ${m.b.beatPosition()}")
                }
                if (dryEnd.isNaN() && style == AutoMix.Style.ECHO && !m.a.playing) dryEnd = before
                if (m.autoMix.state == AutoMix.State.IDLE) endBeat = before
            }
            assertTrue(abs(startBeat - 4 * round(startBeat / 4)) < 0.05, "$style: started on a bar ($startBeat)")
            val phraseAt = if (style == AutoMix.Style.ECHO) dryEnd else endBeat
            val off = phraseAt - 16 * round(phraseAt / 16)
            assertTrue(abs(off) < 0.4, "$style after $playSec s: started at beat $startBeat, the phrase point at $phraseAt")
        }
        // No room for a phrase before A's song ends: the next bar, as before.
        val m = smoothSetup()
        m.a.seekFraction(82.5 * m.a.framesPerBeat / m.a.pcm!!.frames)
        m.mixPressed()
        assertEquals(2, m.autoMix.beatsToStart(), "starts on the next bar (beat 84)")
    }

    /**
     * Tempo: B starts at A's 120 BPM and glides to its own 124 over the second half, A following so
     * the beats stay together; it never jumps, and B ends at exactly its own tempo.
     */
    @Test fun tempoGlidesToTheNewSongsOwn() {
        val m = smoothSetup()
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.RUNNING) m.run(1)
        assertEquals(120.0, m.b.effectiveBpm, 1e-6, "matched to A")
        var pa = m.a.pitch; var pb = m.b.pitch
        var worstPhase = 0.0
        m.runMix {
            assertTrue(abs(m.a.pitch - pa) < 0.0005 && abs(m.b.pitch - pb) < 0.0005, "tempo glides (B ${m.b.pitch} after $pb)")
            pa = m.a.pitch; pb = m.b.pitch
            if (m.autoMix.state == AutoMix.State.RUNNING) {
                worstPhase = maxOf(worstPhase, phaseErrorSec(m))
                if (m.autoMix.done < 15.9) assertEquals(120.0, m.b.effectiveBpm, 1e-6, "no glide before halfway")
            }
        }
        assertTrue(worstPhase < 0.001, "beats ${"%.2f".format(worstPhase * 1000)} ms apart at worst")
        repeat(2 * sr / block) { m.run(1); assertTrue(abs(m.b.pitch - pb) < 0.0005); pb = m.b.pitch }
        assertEquals(0.0, m.b.pitch, "B at its own tempo")
        assertEquals(124.0, m.b.effectiveBpm)

        // A can't reach 124 BPM within its ±2% range: B keeps A's tempo through the blend, then glides alone (at most 1% a bar).
        val n = smoothSetup()
        n.a.pitchRange = 0.02
        n.mixPressed()
        n.runMix { assertTrue(abs(n.a.pitch) <= 0.02 + 1e-12) }
        assertEquals(120.0, n.b.effectiveBpm, 1e-3, "still at A's tempo when the blend ends")
        var last = n.b.pitch; var secs = 0.0
        while (n.b.pitch != 0.0 && secs < 20) {
            n.run(1); secs += block.toDouble() / sr
            val bar = 4 * 60 / n.b.bpm
            assertTrue(abs(n.b.pitch - last) <= 0.01 * 2 * block.toDouble() / sr / bar, "under 1% a bar on average, 2% at the steepest")
            last = n.b.pitch
        }
        assertEquals(0.0, n.b.pitch)
        assertTrue(secs > 6, "took $secs s for 3.2%")
    }

    /** Level: B comes in at A's loudness (A turned up 3 dB, its fader at 90%), and stays there. */
    @Test fun newSongArrivesAtTheSameLoudness() {
        val m = Mixer(sr)
        m.master = 0.3f
        m.a.load(smoothA, grid(120.0, 60), "Low Rider", "War", Analyzer.loudnessDb(smoothA))
        m.b.load(smoothB, grid(124.0, 60), "Pick Up the Pieces", "AWB", Analyzer.loudnessDb(smoothB))
        m.a.trimDb = 3.0; m.a.volume = 0.9f
        m.a.play()
        m.run(sr / block)
        val tape = Tape()
        repeat(2 * sr / block) { m.render(tape) }
        val before = loudness(tape.x, 0, tape.n)
        m.mixPressed()
        assertEquals(3 + 40 * log10(0.9), m.b.trimDb, 0.051, "B's trim")
        m.runMix()
        m.run(3 * sr / block)
        val start = tape.n
        repeat(2 * sr / block) { m.render(tape) }
        val diff = loudness(tape.x, start, tape.n) - before
        assertTrue(abs(diff) < 0.5, "B is ${"%.2f".format(diff)} dB from A")
    }

    private fun loudness(x: FloatArray, from: Int, to: Int) = x.copyOfRange(from, to).let { Loudness.lufs(ShortArrayPcm.fromFloats(it, it, sr)) }

    /** Every style runs to the end and leaves a clean handover; each hands back without a jump when the crossfader is touched. */
    @Test fun everyStyleFinishesAndHandsBack() {
        for (style in AutoMix.STYLES - AutoMix.Style.AUTO) {
            val m = smoothSetup(style)
            m.a.fx.type = FxType.REVERB; m.a.fx.amount = 0.3f
            m.mixPressed()
            while (m.autoMix.state != AutoMix.State.RUNNING) m.run(1)
            assertEquals(when (style) {
                AutoMix.Style.SMOOTH -> "Mixing into Pick Up the Pieces over 8 bars · touch the crossfader to take over"
                AutoMix.Style.ECHO -> "Mixing into Pick Up the Pieces over 8 bars with an echo out · touch the crossfader to take over"
                AutoMix.Style.FILTER -> "Mixing into Pick Up the Pieces over 8 bars with a filter sweep · touch the crossfader to take over"
                AutoMix.Style.QUICK -> "Quick mix into Pick Up the Pieces · touch the crossfader to take over"
                AutoMix.Style.AUTO -> error("chosen per song")
            }, m.autoMix.message)
            assertEquals(if (style == AutoMix.Style.QUICK) 4.0 else 32.0, m.autoMix.length)
            var echoed = false; var filtered = 0f
            m.runMix { if (m.a.fx.on) echoed = true; filtered = maxOf(filtered, m.a.filter) }
            assertEquals(style == AutoMix.Style.ECHO, echoed, "$style: echo")
            assertEquals(style == AutoMix.Style.FILTER, filtered > 0.7f, "$style: high-pass up to $filtered")
            assertFalse(m.a.playing); assertTrue(m.b.playing)
            assertEquals(1f, m.crossfader)
            assertEquals(listOf(0f, 0f, 0f, 0f), listOf(m.b.eqLow, m.b.eqMid, m.b.eqHigh, m.b.filter))
            assertEquals(listOf(0f, 0f, 0f, 0f), listOf(m.a.eqLow, m.a.eqMid, m.a.eqHigh, m.a.filter))
            assertFalse(m.a.fx.on)
            assertEquals(FxType.REVERB, m.a.fx.type, "$style: A's effect as it was"); assertEquals(0.3f, m.a.fx.amount)
            assertEquals(1f, m.a.dryLevel)

            // Take-over at 60% (and in the echo's tail): the gains carry on from where MIX had them.
            for (at in if (style == AutoMix.Style.ECHO) listOf(0.6, 0.95) else listOf(0.6)) {
                val t = smoothSetup(style)
                t.mixPressed()
                while (t.autoMix.state != AutoMix.State.RUNNING || t.autoMix.progress < at) t.run(1)
                val g = t.channelGains
                t.crossfader = t.crossfader + 0.1f
                t.run(1)
                assertEquals(AutoMix.State.IDLE, t.autoMix.state)
                assertTrue(t.autoMix.message!!.startsWith("You've got it"), "$style: ${t.autoMix.message}")
                val g2 = t.channelGains
                assertTrue(abs(g2.first - g.first) < 0.01 && abs(g2.second - g.second) < 0.01, "$style at $at: $g then $g2")
                var last = g2
                repeat(2 * sr / block) {
                    t.run(1)
                    val now = t.channelGains
                    assertTrue(abs(now.first - last.first) < 0.01 && abs(now.second - last.second) < 0.01, "$style: glides back ($last, $now)")
                    last = now
                }
                assertEquals(t.crossfaderGains(), t.channelGains, "$style: the crossfader's own curve after the hand-back")
                assertTrue(t.b.playing)
                if (at > 0.9) {
                    assertFalse(t.a.playing, "the echoed-out song stays out")
                    assertEquals(1f, t.a.dryLevel, "and its sound is back on for next time")
                }
            }
        }
    }

    /** Quick: one bar, starting on the next bar, whatever the length setting. */
    @Test fun quickIsFourBeats() {
        val m = smoothSetup(AutoMix.Style.QUICK)
        m.autoMix.bars = 32
        assertEquals(2.0, m.autoMix.mixSeconds(0), 1e-9)
        m.mixPressed()
        assertTrue(m.autoMix.beatsToStart() <= 4)
        while (m.autoMix.state != AutoMix.State.RUNNING) m.run(1)
        assertEquals(AutoMix.Kind.BEATS, m.autoMix.kind)
        assertNotNull(m.autoMix.message)
        val blocks = m.runMix()
        assertTrue(blocks * block.toDouble() / sr < 2.2, "about 2 s at 120 BPM")
    }

    // ------------------------------------------------------------------ planned blends

    /** The smooth beats with their parts known: A is 30 bars (outro from bar 24), B 31 (its drop at bar 12). */
    private fun mapped(bpm: Double, vararg parts: Triple<SongMap.Kind, Int, Float>): TrackAnalysis {
        val n = parts.sumOf { it.second }
        val loud = FloatArray(n); val vox = FloatArray(n)
        val secs = ArrayList<SongMap.Section>(); var b = 0
        for ((k, bars, v) in parts) {
            for (i in b until b + bars) { loud[i] = if (k == SongMap.Kind.PEAK) 1f else 0.7f; vox[i] = v }
            secs += SongMap.Section(k, b, b + bars); b += bars
        }
        val on = FloatArray(n) { 0.8f }
        val g = grid(bpm, 60)
        return TrackAnalysis(g.bpm, 0.0, g.binsPerSecond, g.peak, g.bass, g.treble, map = SongMap(0, loud, on, on, vox, secs))
    }

    private fun mappedSetup(playSec: Double = 1.0, style: AutoMix.Style = AutoMix.Style.AUTO): Mixer {
        val m = Mixer(sr)
        m.master = 0.4f
        val a = mapped(120.0, Triple(SongMap.Kind.INTRO, 4, 0f), Triple(SongMap.Kind.VERSE, 8, 0.9f), Triple(SongMap.Kind.PEAK, 12, 0.9f), Triple(SongMap.Kind.OUTRO, 6, 0f))
        val b = mapped(124.0, Triple(SongMap.Kind.INTRO, 12, 0f), Triple(SongMap.Kind.PEAK, 12, 0.9f), Triple(SongMap.Kind.OUTRO, 7, 0f))
        m.a.load(smoothA, a, "Low Rider", "War", -14.0)
        m.b.load(smoothB, b, "Pick Up the Pieces", "AWB", -14.0)
        m.autoMix.style = style; m.autoMix.bars = 4
        m.a.play()
        m.run((playSec * sr / block).toInt())
        return m
    }

    /** With both songs' parts known, the new song comes in where its drop lands as the blend ends. */
    @Test fun followsThePlan() {
        val m = mappedSetup()
        val p = assertNotNull(m.autoMix.planFor(0, 1, patient = true, maxWait = 1e9))
        assertEquals(24 * 4.0, p.outBeat, "at A's outro"); assertEquals(16.0, p.beats); assertEquals(8 * 4.0, p.inBeat, "the drop (bar 12) lands as the 4-bar blend ends")
        // Auto DJ waits for the moment, then hands the plan over.
        while (m.a.beatPosition() < p.outBeat - 6) m.run(1)
        m.autoMix.follow(p)
        assertEquals(AutoMix.State.ARMED, m.autoMix.state); assertEquals(p, m.autoMix.plan)
        assertTrue(", as the outro starts · tap MIX to cancel" in m.autoMix.message!!, m.autoMix.message)
        while (!m.b.playing) m.run(1)
        assertTrue(abs(m.a.beatPosition() - 96) < 0.05, "A at ${m.a.beatPosition()}")
        assertTrue(abs(m.b.beatPosition() - 32) < 0.05, "B at ${m.b.beatPosition()}")
        assertTrue(phaseErrorSec(m) < 0.003)
        m.runMix()
        assertTrue(abs(m.b.beatPosition() - 48) < 0.2, "the drop as A is gone: B at ${m.b.beatPosition()}")
        assertFalse(m.a.playing); assertTrue(m.b.playing); assertEquals(0f, m.b.eqLow)
    }

    /** A tap on MIX starts within 16 beats, on the plan's bar; the DJ's own cue is where the song comes in. */
    @Test fun aTapStartsSoonFromTheDjsCue() {
        val m = mappedSetup(playSec = 9.0)
        m.b.seekFraction(5 * 4 * 60.0 / 124 / 60); m.b.cueDown(true) // bar 5
        val cue = m.b.cuePoint
        val fb = m.a.beatPosition()
        m.mixPressed()
        assertEquals(AutoMix.State.ARMED, m.autoMix.state)
        assertTrue(m.autoMix.beatsToStart() <= AutoMix.PRESS_WAIT, "in ${m.autoMix.beatsToStart()} beats from $fb")
        assertEquals(20.0, m.autoMix.plan!!.inBeat)
        while (!m.b.playing) m.run(1)
        assertTrue(abs(m.b.position - cue) < 0.05 * m.b.framesPerBeat, "from the cue")
        m.runMix()
        assertFalse(m.a.playing); assertTrue(m.b.playing)
    }

    /** Someone moves a song while MIX counts down: what's drawn as the place where both play is where they will, or nothing at all. */
    @Test fun thePlanIsWhereItHappens() {
        fun counting(): Mixer { val m = mappedSetup(playSec = 42.0); m.autoMix.follow(assertNotNull(m.autoMix.planFor(0, 1, patient = true, maxWait = 1e9))); assertEquals(AutoMix.State.ARMED, m.autoMix.state); return m }
        val cued = counting(); val p = cued.autoMix.plan!!; assertEquals(96.0, p.outBeat); assertEquals(32.0, p.inBeat)
        cued.b.seekFraction(5 * 4 * 60.0 / 124 / 60); cued.b.cueDown(true); cued.run(2)
        assertEquals(p.copy(inBeat = 20.0), cued.autoMix.plan)
        while (!cued.b.playing) cued.run(1)
        assertTrue(abs(cued.b.beatPosition() - 20) < 0.05, "B at ${cued.b.beatPosition()}")
        // A hand on the old song for a moment: the same place.
        val held = counting(); held.a.jogTouch(true); held.run(20); held.a.jogTouch(false); held.run(20); assertEquals(p, held.autoMix.plan)
        val jumped = counting(); jumped.a.beatJump(-32.0); jumped.run(2)
        assertEquals(null, jumped.autoMix.plan) // (on the next bar now, wherever that is)
        while (!jumped.b.playing) jumped.run(1)
        assertTrue(jumped.a.beatPosition() < 70, "A at ${jumped.a.beatPosition()}")
    }

    /** Another song on the deck, a new cue or another MIX length: a place that was found before that isn't used. */
    @Test fun aPlanForSomethingElseIsntFollowed() {
        for (change in listOf<(Mixer) -> Unit>({ m -> m.b.load(smoothB, mapped(124.0, Triple(SongMap.Kind.INTRO, 8, 0f), Triple(SongMap.Kind.PEAK, 23, 0.9f)), "Another", "", -14.0) },
            { m -> m.b.seekFraction(5 * 4 * 60.0 / 124 / 60); m.b.cueDown(true) }, { it.autoMix.bars = 8 })) {
            val m = mappedSetup(playSec = 42.0) // beat 84; the outro is at 96
            val p = assertNotNull(m.autoMix.planFor(0, 1, patient = true, maxWait = 1e9))
            change(m)
            m.autoMix.follow(p)
            assertEquals(AutoMix.State.ARMED, m.autoMix.state)
            assertTrue(m.autoMix.plan !== p); assertTrue(m.autoMix.beatsToStart() <= AutoMix.PRESS_WAIT)
        }
        val m = mappedSetup(playSec = 42.0)
        val p = assertNotNull(m.autoMix.planFor(0, 1, patient = true, maxWait = 1e9))
        m.autoMix.follow(p); assertTrue(m.autoMix.plan === p, "nothing changed: this very one")
    }

    /** The search for the best place in a song takes a while: the music must not wait for it. */
    @Test fun planningDoesntHoldUpTheMusic() {
        val m = mappedSetup()
        var held = 0; var free = 0
        val a = m.b.analysis!!
        val watched = object : AbstractList<SongMap.Section>() {
            override val size get() = a.map!!.sections.size
            override fun get(index: Int): SongMap.Section { if (Thread.holdsLock(m.lock)) held++ else free++; return a.map!!.sections[index] }
        }
        val map = a.map!!.let { SongMap(it.firstBar, it.loud, it.drums, it.bass, it.vocals, watched) }
        m.b.load(smoothB, TrackAnalysis(a.bpm, a.firstBeatSec, a.binsPerSecond, a.peak, a.bass, a.treble, map = map), "B", "", -14.0)
        held = 0; free = 0
        m.mixPressed()
        assertNotNull(m.autoMix.plan)
        assertTrue(free > 50 && held < free / 10, "$held looks at the song's parts while the music waits, $free while it plays")
    }

    /** A loop on the old song can't be planned around: MIX goes by the bars alone. */
    @Test fun loopsAndUnknownPartsGoByTheBars() {
        val m = mappedSetup()
        m.a.autoLoop(4.0, true)
        assertEquals(null, m.autoMix.planFor(0, 1))
        m.mixPressed()
        assertEquals(null, m.autoMix.plan); assertEquals(AutoMix.State.ARMED, m.autoMix.state)
        val plain = smoothSetup(AutoMix.Style.AUTO)
        plain.mixPressed()
        assertEquals(null, plain.autoMix.plan); assertEquals(AutoMix.Style.SMOOTH, plain.autoMix.runStyle)
    }

    // ------------------------------------------------------------------ tempos too far apart

    /** A (120 BPM) plays; B is a song at 152 BPM, which A's beat can't be matched to. */
    private fun farApart(known: Boolean, style: AutoMix.Style = AutoMix.Style.AUTO): Mixer {
        val m = mappedSetup(style = style)
        val b = mapped(152.0, Triple(SongMap.Kind.INTRO, 4, 0f), Triple(SongMap.Kind.PEAK, 16, 0.9f), Triple(SongMap.Kind.OUTRO, 7, 0f))
        m.b.load(smoothBeat(152.0, 60.0, 70.0, 262.0), if (known) b else grid(152.0, 60), "Fast One", "", -14.0)
        if (!known) m.a.setAnalysis(grid(120.0, 60))
        return m
    }

    /** Songs too far apart in tempo aren't stretched: the old one echoes out on a bar and the new one starts right there, on its own first beat. */
    @Test fun temposFarApartEchoOut() {
        for (known in listOf(true, false)) for (style in listOf(AutoMix.Style.AUTO, AutoMix.Style.SMOOTH)) {
            val what = "${if (known) "planned" else "by the bars"}, $style"
            val m = farApart(known, style)
            val tape = Tape()
            m.mixPressed()
            assertTrue(m.autoMix.cut, what); assertEquals(known, m.autoMix.plan != null, what)
            assertEquals(0.0, m.b.pitch, what); assertEquals(0f, m.b.eqLow, what)
            val said = m.autoMix.beatsToStart()
            val from = m.a.beatPosition()
            while (!m.b.playing && m.autoMix.state != AutoMix.State.IDLE) m.render(tape)
            val at = m.a.beatPosition()
            assertTrue(abs(at / 4 - Math.round(at / 4)) * 4 < 0.03, "$what: starts on A's bar, at beat $at")
            assertEquals(said, kotlin.math.ceil(at - 0.03 - from).toInt(), "$what: when it said")
            // Beat for beat: B's first one is where A's would have been.
            val first = m.autoMix.plan?.inBeat ?: 0.0
            val late = (m.b.beatPosition() - first) * 60 / 152 - (at - Math.round(at)) * 60 / 120
            assertTrue(abs(late) < 0.006, "$what: B is ${late * 1000} ms late") // (within a block: a song can't start before its first sound)
            val startB = tape.n
            assertFalse("Bass" in m.autoMix.message!!, "$what: no basses to swap: ${m.autoMix.message}")
            m.run(1)
            assertEquals(1f, m.autoMix.channelGains(m.crossfaderGains()).second, 0.01f, "$what: at full volume at once")
            var left = -1.0
            while (m.autoMix.state != AutoMix.State.IDLE) { m.render(tape); if (left < 0 && !m.a.playing) left = m.b.beatPosition() - first }
            assertTrue(left in 0.0..0.3, "$what: A's own sound stops as B starts ($left)")
            repeat(2 * sr / block) { m.render(tape) }
            assertEquals(0.0, m.b.pitch, "$what: at its own tempo"); assertTrue(m.b.playing); assertFalse(m.a.playing)
            assertEquals(1f, m.a.dryLevel); assertFalse(m.a.fx.on); assertEquals(0f, m.a.eqLow); assertEquals(1f, m.crossfader)
            assertTrue(maxD2(tape.x, block, startB - 2 * block) < 0.002, "$what: nothing clicks before")
            assertTrue(maxD2(tape.x, startB + block * 2, tape.n) < 0.002, "$what: nothing clicks after")
        }
    }

    private fun TrackAnalysis.inKey(camelot: String) = TrackAnalysis(bpm, firstBeatSec, binsPerSecond, peak, bass, treble, MusicalKey.fromCamelot(camelot)!!, 0.9f, map = map)

    /** Moved to fit the playing song's key as it was loaded, a song that comes in on an echo out plays in its own key: they hardly meet. */
    @Test fun afterAnEchoOutTheNewSongIsInItsOwnKey() {
        for (picked in listOf(false, true)) {
            val m = farApart(known = true)
            m.decks.forEach { it.keyLock = true }
            m.a.setAnalysis(m.a.analysis!!.inKey("8A")); m.b.setAnalysis(m.b.analysis!!.inKey("3A"))
            m.sync(1); m.matchKey(1)
            val fits = m.b.keyShift; assertTrue(fits != 0 && m.b.pitch < -0.1, "moved to fit: $fits, ${m.b.pitch}")
            m.b.keyPicked = picked // the DJ's own choice stays
            m.mixPressed(); assertTrue(m.autoMix.cut)
            while (m.autoMix.state != AutoMix.State.IDLE) m.run(1)
            assertTrue(m.b.playing); assertEquals(0.0, m.b.pitch); assertEquals(if (picked) fits else 0, m.b.keyShift)
        }
    }

    /** Cancelled before the new song started, its tempo and key are as they were too, unless the DJ moved them since. */
    @Test fun cancellingPutsTheTempoAndKeyBack() {
        fun armed(): Mixer {
            val m = mappedSetup()
            m.decks.forEach { it.keyLock = true }
            m.a.setAnalysis(m.a.analysis!!.inKey("8A")); m.b.setAnalysis(m.b.analysis!!.inKey("3A"))
            m.mixPressed()
            assertEquals(AutoMix.State.ARMED, m.autoMix.state)
            assertTrue(m.b.pitch != 0.0 && m.b.keyShift != 0, "MIX matched them: ${m.b.pitch}, ${m.b.keyShift}")
            return m
        }
        val m = armed(); m.mixPressed()
        assertEquals("MIX cancelled", m.autoMix.message); assertEquals(0.0, m.b.pitch); assertEquals(0, m.b.keyShift)
        val n = armed(); n.b.pitch = 0.02; n.b.keyShift = 2; n.b.keyPicked = true; n.mixPressed()
        assertEquals(0.02, n.b.pitch); assertEquals(2, n.b.keyShift)
        // Before an echo out: back to the tempo it was loaded with.
        val far = farApart(known = true); far.sync(1); val synced = far.b.pitch; assertTrue(synced < -0.1)
        far.mixPressed(); assertEquals(0.0, far.b.pitch); far.mixPressed()
        assertEquals("MIX cancelled", far.autoMix.message); assertEquals(synced, far.b.pitch)
    }

    /** Cancelled in the last beats before the new song: the old one has its bass and its sound back. */
    @Test fun anEchoOutCanBeCancelled() {
        val m = farApart(known = true)
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.RUNNING) m.run(1)
        while (m.autoMix.done < 1.9) m.run(1)
        assertTrue(m.a.fx.on); assertFalse(m.b.playing); assertTrue(m.a.eqLow < -0.9f)
        m.mixPressed()
        assertEquals("MIX cancelled", m.autoMix.message)
        m.run(2)
        assertEquals(AutoMix.State.IDLE, m.autoMix.state)
        assertTrue(m.a.playing); assertFalse(m.b.playing); assertFalse(m.a.fx.on)
        assertEquals(0f, m.a.eqLow); assertEquals(1f, m.a.dryLevel); assertEquals(0f, m.crossfader)
    }

    /** The same when someone touches the new song's deck in those beats, or takes its song off: it hasn't been heard. */
    @Test fun touchingTheNewDeckBeforeAnEchoOutCancelsIt() {
        for (touch in listOf<(Mixer) -> Unit>({ it.b.eqMid = 0.2f }, { it.b.eject() }, { it.b.volume = 0.5f })) {
            val m = farApart(known = true)
            m.mixPressed()
            while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.done < 1.5) m.run(1)
            touch(m); m.run(2)
            assertEquals("MIX cancelled", m.autoMix.message)
            assertTrue(m.a.playing); assertFalse(m.b.playing); assertEquals(0f, m.a.eqLow); assertEquals(1f, m.a.dryLevel)
        }
    }

    /** The old song ends while MIX gets the echo ready: the new one starts there all the same. */
    @Test fun anEchoOutAtTheVeryEnd() {
        val m = farApart(known = false)
        m.a.seekFraction((60 - 1.2) / 60)
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.IDLE) m.run(1)
        assertTrue(m.b.playing); assertFalse(m.a.playing); assertEquals(0.0, m.b.pitch); assertEquals(1f, m.crossfader)
    }

    @Test fun keysByTheirPlaceOnTheWheel() {
        fun fit(a: String, b: String) = AutoMix.blendFit(MusicalKey.fromCamelot(a)!!, MusicalKey.fromCamelot(b)!!)
        assertEquals(1.0, fit("8A", "8A")); assertTrue(fit("8A", "9A") > 0.8); assertTrue(fit("12A", "1A") > 0.8); assertTrue(fit("8A", "8B") > 0.8)
        assertTrue(fit("8A", "3A") < 0.2, "a semitone apart"); assertTrue(fit("8A", "2A") < 0.2)
    }
}
