package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Whatever the DJ does, the sound never steps: a step is heard as a click. Played with low, smooth tones, where nothing else hides one. */
class NoClicksTest {
    private val sr = 48000
    private val buf = FloatArray(512)

    /** Two low notes that wander, so that no two places fit together by chance. [gain]: how loud. */
    private fun tones(sec: Int, hz: Double, gain: Double, rate: Int = sr): Pcm {
        val n = sec * rate; val l = FloatArray(n); val r = FloatArray(n)
        for (i in 0 until n) { val t = i.toDouble() / rate
            l[i] = (gain * (0.7 * sin(2 * PI * hz * t + 3 * sin(t * 1.7)) + 0.3 * sin(2 * PI * hz * 1.51 * t))).toFloat()
            r[i] = (gain * (0.7 * sin(2 * PI * hz * 1.02 * t + 2 * sin(t * 1.3)) + 0.3 * sin(2 * PI * hz * 1.49 * t))).toFloat() }
        return ShortArrayPcm.fromFloats(l, r, rate)
    }
    private val none = FloatArray(0)
    private fun song(bpm: Double = 120.0) = TrackAnalysis(bpm, 0.1, 150, none, none, none)

    private fun mixer(gain: Double = 0.6, rate: Int = sr) = Mixer(sr).apply {
        master = 1f; crossfader = -1f
        decks[0].load(tones(60, 90.0, gain, rate), song(), "A", "", -14.0); decks[1].load(tones(60, 97.0, gain, rate), song(), "B", "", -14.0)
    }

    private var last = FloatArray(2); private var heard = 0f
    /** Plays [sec] and gives the largest step from one sample to the next. */
    private fun Mixer.steps(sec: Double, n: Int = 256): Double {
        var worst = 0f
        repeat((sec * sr / n).toInt().coerceAtLeast(1)) {
            render(buf, n)
            for (i in 0 until n) for (c in 0..1) { val v = buf[i * 2 + c]; worst = maxOf(worst, abs(v - last[c])); last[c] = v; heard = maxOf(heard, abs(v)) }
        }
        return worst.toDouble()
    }

    /** Does [what] over and over at odd moments. The tones alone move by 0.012 a sample. */
    private fun smooth(name: String, m: Mixer, times: Int = 40, between: Double = 0.3, what: (Int, Random) -> Unit) {
        val r = Random(7); last = FloatArray(2); heard = 0f
        for (d in m.decks) if (d.playing) d.seekFraction(0.1) // (so that no song ends meanwhile)
        m.steps(0.05)
        repeat(times) { k ->
            what(k, r)
            val s = m.steps(0.02 + between * r.nextDouble(), 192 + r.nextInt(65))
            assertTrue(s < 0.03, "$name, time $k: a step of $s")
        }
        assertTrue(heard > 0.2, "$name: something played")
    }

    private fun Mixer.playing() = apply { decks[0].play(); repeat(200) { render(buf, 256) } }

    @Test fun jumps() {
        for (rate in listOf(48000, 44100)) for (quantize in listOf(false, true)) for (tempo in listOf(0.0, 0.05)) {
            val m = mixer(rate = rate).playing(); val d = m.decks[0]; d.pitch = tempo; m.steps(0.5)
            for (i in 0..3) { d.seekFraction(0.1 + 0.17 * i); d.hotCue(i, false) }
            m.steps(0.1); val case = "$rate Hz, quantize $quantize, tempo $tempo"
            smooth("hot cues, $case", m) { k, _ -> d.hotCue(k % 4, quantize) }
            smooth("the song's overview, $case", m) { _, r -> d.seekFraction(0.1 + 0.6 * r.nextDouble()) }
            smooth("beat jumps, $case", m) { k, _ -> d.beatJump(if (k % 2 == 0) 4.0 else -3.0) }
        }
    }

    @Test fun loops() {
        for (quantize in listOf(false, true)) for (tempo in listOf(0.0, 0.05)) for (locked in listOf(false, true)) {
            val m = mixer().playing(); val d = m.decks[0]; d.keyLock = locked; d.pitch = tempo; m.steps(0.5)
            val case = "quantize $quantize, tempo $tempo, key lock $locked"
            for (beats in listOf(0.0625, 0.125, 0.25, 0.5, 1.0)) {
                d.autoLoop(beats, quantize); assertTrue(m.steps(2.2) < 0.03, "a loop of $beats beats, $case"); assertTrue(d.loopOn); d.autoLoop(beats, quantize)
                assertTrue(!d.loopOn); assertTrue(m.steps(0.4) < 0.03, "out of it again, $case")
            }
            smooth("loops set by hand, $case", m, 24) { k, _ -> if (k % 3 == 0) d.loopInHere(quantize) else if (k % 3 == 1) d.loopOutHere(quantize) else d.loopToggle() }
            d.autoLoop(1.0, quantize)
            smooth("loops made shorter and longer, $case", m, 24) { k, _ -> d.loopResize(if (k % 4 < 2) 0.5 else 2.0) }
        }
    }

    @Test fun cueAndPlay() {
        for (tempo in listOf(0.0, 0.05)) for (locked in listOf(false, true)) for (filter in listOf(0f, -0.8f)) {
            val m = mixer(); val d = m.decks[0]; d.keyLock = locked; d.pitch = tempo; d.filter = filter; d.eqLow = if (filter < 0) 0.5f else 0f; d.seekFraction(0.3); d.cueDown(false)
            val case = "tempo $tempo, key lock $locked, filter $filter"
            smooth("CUE held and let go, $case", m) { k, _ -> if (k % 2 == 0) d.cueDown(false) else d.cueUp() }
            d.cueUp()
            smooth("▶ and CUE, $case", m) { k, _ -> if (k % 2 == 0) d.playPause() else d.cueDown(false) }
            smooth("▶ on and off, $case", m) { _, _ -> d.playPause() }
            smooth("started on the beat, $case", m) { k, r -> if (k % 2 == 0) d.startAt(1e5 + 1e6 * r.nextDouble()) else d.pause() }
        }
        val m = mixer(); val d = m.decks[0]; d.seekFraction(0.3); d.cueDown(false); d.play(); m.steps(0.5); d.cueDown(false); m.steps(0.012)
        heard = 0f; m.steps(0.2); assertEquals(0f, heard, "CUE stops it at once")
    }

    @Test fun anotherSongOrNone() {
        for (volume in listOf(1f, 0.6f, 0f)) for (tempo in listOf(0.0, 0.05)) {
            val m = mixer(); val d = m.decks[0]; d.keyLock = true; val a = tones(20, 90.0, 0.6); val b = tones(20, 84.0, 0.6)
            smooth("another song over the one that plays, fader $volume, tempo $tempo", m, 24) { k, _ ->
                if (k == 0) d.play() else if (k % 3 == 1) { d.volume = volume; d.pitch = tempo; if (k % 2 == 0) { d.eqLow = -1f; d.fx.on = true } }
                else if (k % 3 == 2) d.load(if (k % 2 == 0) a else b, song(), "C", "", -14.0) else { d.seekFraction(0.2); d.play() }
            }
            smooth("eject, fader $volume, tempo $tempo", m, 12) { k, _ ->
                if (k % 2 == 0) { d.load(a, song(), "C", "", -14.0); d.volume = maxOf(volume, 0.7f); d.pitch = tempo; d.seekFraction(0.2); d.play() } else d.eject() }
        }
    }

    @Test fun effects() {
        val m = mixer(0.4).playing(); val d = m.decks[0]
        for (t in listOf(FxType.ECHO, FxType.FLANGER, FxType.REVERB)) {
            d.fx.type = t; m.steps(0.2)
            smooth("$t on and off", m) { _, _ -> d.fx.on = !d.fx.on }
            d.fx.on = true
            smooth("$t, its amount", m) { _, r -> d.fx.amount = r.nextFloat() }
        }
        smooth("one effect after another", m) { k, _ -> d.fx.type = listOf(FxType.ECHO, FxType.FLANGER, FxType.REVERB)[k % 3]; d.fx.on = k % 4 != 3 }
        // The crusher sounds rough by itself, but its button adds nothing.
        d.fx.type = FxType.CRUSH; d.fx.on = false; d.fx.amount = 0f
        smooth("the crusher at its lowest", m) { _, _ -> d.fx.on = !d.fx.on }
    }

    @Test fun faders() {
        val m = mixer().playing(); val d = m.decks[0]; m.decks[1].play()
        smooth("master volume", m) { _, r -> m.master = r.nextFloat() }; m.master = 1f
        smooth("volume fader", m) { _, r -> d.volume = r.nextFloat() }; d.volume = 1f
        smooth("trim", m) { _, r -> d.trimDb = -12.0 * r.nextDouble() }; d.trimDb = 0.0
        smooth("filter", m) { _, r -> d.filter = r.nextFloat() * 2 - 1 }; d.filter = 0f
        smooth("EQ", m) { _, r -> d.eqLow = r.nextFloat() * 1.5f - 1; d.eqMid = r.nextFloat() - 1 }; d.eqLow = 0f; d.eqMid = 0f
        smooth("crossfader", m) { _, r -> m.crossfader = r.nextFloat() * 2 - 1 }
        for (locked in listOf(true, false)) { d.keyLock = locked; smooth("tempo, key lock $locked", m) { _, r -> d.pitch = r.nextDouble() * 0.16 - 0.08 } }
        smooth("key lock on and off", m) { _, _ -> d.keyLock = !d.keyLock }
        d.keyLock = true
        smooth("another key", m) { _, r -> d.keyShift = r.nextInt(5) - 2 }
    }

    /** A recording that stops in the middle of a note. */
    @Test fun theVeryEnd() {
        for (tempo in listOf(0.0, 0.05)) for (locked in listOf(false, true)) for (end in listOf(2.0, 2.0013, 2.0027, 2.004)) {
            val m = Mixer(sr).apply { master = 1f; crossfader = -1f }; val n = (end * sr).toInt()
            val x = FloatArray(n) { (0.6 * sin(2 * PI * 90 * it / sr)).toFloat() }
            val d = m.decks[0]; d.load(ShortArrayPcm.fromFloats(x, x, sr), song(), "A", "", -14.0); d.keyLock = locked; d.pitch = tempo; d.startAt(sr * 0.5); last = FloatArray(2)
            val s = m.steps(2.5); assertTrue(!d.playing); assertTrue(s < 0.03, "tempo $tempo, key lock $locked, $end s long: a step of $s")
        }
    }

    /** The pads' own low sounds (the others are full of sharp hits), stopped, pressed again and changed. */
    @Test fun pads() {
        val low = listOf("DROP", "SUB BOOM", "HORN").map(Sampler.BANK::indexOf)
        val own = low.maxOf { s -> val m = Mixer(sr); m.sampler.assign(0, s); m.sampler.trigger(0); last = FloatArray(2); m.steps(1.0) }
        for (s in low) {
            val m = Mixer(sr); m.sampler.assign(0, s); m.sampler.trigger(0); last = FloatArray(2); m.steps(1.0)
            for (what in listOf<(Int) -> Unit>({ m.sampler.trigger(0) }, { if (it % 2 == 0) m.sampler.stop(0) else m.sampler.trigger(0) }, { m.sampler.assign(0, low[it % 3]); m.sampler.trigger(0) },
                { m.sampler.volume = if (it % 2 == 0) 0.2f else 1f; if (it % 7 == 0) m.sampler.trigger(0) })) repeat(30) { k ->
                what(k); val st = m.steps(0.03 + 0.011 * k)
                assertTrue(st < maxOf(own, 0.05) * 1.6, "${Sampler.BANK[s]}: a step of $st, its own largest is $own")
            }
        }
    }

    /** Two loud songs and an instrument on top: turned down smoothly, never over the limit, never bent. */
    @Test fun tooLoud() {
        val m = mixer(0.9).playing(); m.decks[1].play(); m.crossfader = 0f; m.steps(0.1)
        assertTrue(m.steps(0.5) < 0.04)
        m.bass.noteOn(28); heard = 0f
        val s = m.steps(3.0)
        assertTrue(s < 0.05, "a step of $s"); assertTrue(heard <= Limiter.CEILING + 1e-4, "as loud as $heard"); assertTrue(heard > 0.85, "and no quieter than it has to be: $heard")
    }

    @Test fun theLimiterLeavesTheRestAlone() {
        val l = Limiter(sr); val r = Random(3); val n = 20000; val x = FloatArray(n * 2) { (r.nextFloat() * 2 - 1) * 0.89f }; val y = x.copyOf()
        var at = 0; while (at < n) { val k = minOf(1 + r.nextInt(700), n - at); val b = y.copyOfRange(at * 2, (at + k) * 2); l.process(b, k); b.copyInto(y, at * 2); at += k }
        for (i in 0 until (n - l.delay) * 2) assertEquals(x[i], y[i + l.delay * 2], "sample $i, ${l.delay} frames later")
        // One loud peak: everything around it keeps its shape, and a second later it's as if nothing had happened.
        val z = FloatArray(sr * 4) { i -> (0.5 * sin(2 * PI * 100 * (i / 2) / sr)).toFloat() }; z[20000] = 3f; z[20001] = -3f; val before = z.copyOf()
        l.process(z, sr * 2)
        assertTrue(z.all { abs(it) <= Limiter.CEILING + 1e-6 }); assertEquals(Limiter.CEILING, abs(z[20000 + l.delay * 2]).toDouble(), 1e-6)
        for (i in 24000 until sr * 4) { val g = z[i] / before[i - l.delay * 2]; if (abs(before[i - l.delay * 2]) > 0.1) assertTrue(g in 0.29f..1.0001f && (i < 20000 + 2.4 * sr || g > 0.98f), "sample $i: $g") }
    }

    @Test fun brokenSoundDoesNotStick() {
        val l = Limiter(sr); val x = FloatArray(4000) { 0.5f }; x[1000] = Float.NaN; x[1400] = Float.POSITIVE_INFINITY; l.process(x, 2000)
        val y = FloatArray(sr * 4) { 0.5f }; l.process(y, sr * 2); assertEquals(0.5f, y.last(), 0.001f)
    }
}
