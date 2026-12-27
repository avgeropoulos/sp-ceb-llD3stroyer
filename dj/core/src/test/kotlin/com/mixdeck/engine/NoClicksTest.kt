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

    /** Two low notes that wander, so that no two places fit together by chance, cut out of the middle of a song. [gain]: how loud. */
    private fun tones(sec: Int, hz: Double, gain: Double, rate: Int = sr): Pcm {
        val n = sec * rate; val l = FloatArray(n); val r = FloatArray(n)
        for (i in 0 until n) { val t = i.toDouble() / rate
            l[i] = (gain * (0.7 * sin(2 * PI * hz * t + 3 * sin(t * 1.7) + 1) + 0.3 * sin(2 * PI * hz * 1.51 * t + 1))).toFloat()
            r[i] = (gain * (0.7 * sin(2 * PI * hz * 1.02 * t + 2 * sin(t * 1.3) - 1) + 0.3 * sin(2 * PI * hz * 1.49 * t - 1))).toFloat() }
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

    /** A hand that moves the record to and fro: it turns round without a tick, and so does a record that's pushed from a standstill. */
    @Test fun scratching() {
        for ((perSec, turns) in listOf(1.5 to 0.12, 4.0 to 0.08, 7.0 to 0.06)) for (locked in listOf(false, true)) {
            val m = mixer().playing(); val d = m.decks[0]; d.keyLock = locked; d.jogTouch(true); m.bends(0.2)
            var worst = 0.0; var was = 0.0
            for (k in 0 until 750) { val now = turns * sin(2 * PI * perSec * k * 0.008); d.jogMove(now - was); was = now; worst = maxOf(worst, m.bends(0.008, 192)) }
            d.jogTouch(false); worst = maxOf(worst, m.bends(0.5))
            assertTrue(worst < 0.02, "$perSec times a second, key lock $locked: $worst")
            d.pause(); m.bends(1.0); d.jogTouch(true); d.jogMove(0.05); val pushed = m.bends(0.3); assertTrue(pushed < 0.02, "from a standstill: $pushed")
        }
    }

    private var before = FloatArray(2)
    /** Plays [sec] and gives the sharpest corner in the sound: a click has one at any speed of the record, a smooth tone hasn't. */
    private fun Mixer.bends(sec: Double, n: Int = 256): Double {
        var worst = 0f
        repeat((sec * sr / n).toInt().coerceAtLeast(1)) {
            render(buf, n)
            for (i in 0 until n) for (c in 0..1) { val v = buf[i * 2 + c]; worst = maxOf(worst, abs(v - 2 * last[c] + before[c])); before[c] = last[c]; last[c] = v; heard = maxOf(heard, abs(v)) }
        }
        return worst.toDouble()
    }

    /** Thousands of things a DJ can do, in any order and at any moment, often two within a few milliseconds. */
    @Test fun anythingAtAnyMoment() {
        for ((seed, rate) in listOf(1 to 48000, 2 to 44100, 3 to 48000, 4 to 22050)) {
            val m = mixer(rate = rate).playing(); val d = m.decks[0]; val r = Random(seed); val songs = listOf(d.pcm!!, m.decks[1].pcm!!)
            fun load(k: Int) { d.load(songs[k], song(), "A", "", -14.0); d.seekFraction(0.2 + 0.3 * r.nextDouble()) }
            val acts = listOf<Pair<String, () -> Unit>>(
                "overview" to { d.seekFraction(0.1 + 0.7 * r.nextDouble()) }, "hot cue" to { d.hotCue(r.nextInt(4), r.nextBoolean()) }, "clear hot cue" to { d.clearHotCue(r.nextInt(4)) },
                "loop" to { d.autoLoop(listOf(0.125, 0.5, 1.0, 4.0).random(r), r.nextBoolean()) }, "loop size" to { d.loopResize(if (r.nextBoolean()) 0.5 else 2.0) },
                "loop in" to { d.loopInHere(r.nextBoolean()) }, "loop out" to { if (d.loopOut > d.loopIn) d.loopToggle(r.nextBoolean()) else d.loopOutHere(r.nextBoolean()) },
                "cue" to { d.cueDown(r.nextBoolean()) }, "cue up" to { d.cueUp() }, "play" to { m.playPressed(0) },
                "MIX's start" to { if (!d.playing) { if (d.loopOn) d.loopToggle(); d.startAt((5 + 40 * r.nextDouble()) * rate) } },
                "load" to { load(r.nextInt(2)); if (r.nextInt(3) > 0) d.play() }, "eject" to { d.eject() },
                "the very start" to { d.seekFraction(0.01 * r.nextDouble()) }, "the first hot cue" to { d.clearHotCue(0); d.seekFraction(0.0); d.hotCue(0, r.nextBoolean()) }, "the first hot cue again" to { d.hotCue(0, true) },
                "the very end" to { d.seekFraction(1 - 0.003 * r.nextDouble()) }, "the other deck" to { m.playPressed(1) }, "SYNC" to { m.sync(r.nextInt(2)) },
                "touch" to { d.jogTouch(true) }, "let go" to { d.jogTouch(false) }, "let go" to { d.jogTouch(false) }, "jog" to { d.jogMove(r.nextDouble() * 0.1 - 0.05) },
                "effect" to { d.fx.on = !d.fx.on }, "effect type" to { d.fx.type = listOf(FxType.ECHO, FxType.FLANGER, FxType.REVERB).random(r) }, "effect amount" to { d.fx.amount = r.nextFloat() },
                "EQ" to { d.eqLow = r.nextFloat() * 1.5f - 1; d.eqMid = r.nextFloat() * 1.5f - 1; d.eqHigh = r.nextFloat() - 1 }, "EQ flat" to { d.eqLow = 0f; d.eqMid = 0f; d.eqHigh = 0f },
                "filter" to { d.filter = if (r.nextBoolean()) r.nextFloat() * 2 - 1 else 0f }, "volume" to { d.volume = if (r.nextBoolean()) r.nextFloat() else 1f }, "trim" to { d.trimDb = -6 * r.nextDouble() },
                "tempo" to { d.pitch = if (r.nextBoolean()) r.nextDouble() * 0.16 - 0.08 else 0.0 }, "KEY" to { d.keyLock = !d.keyLock }, "key" to { d.keyShift = r.nextInt(5) - 2 }, "own key" to { d.keyShift = 0 },
                "split cue" to { m.splitCue = !m.splitCue }, "headphones" to { d.headphone = !d.headphone })
            val done = ArrayDeque<String>(); last = FloatArray(2); before = FloatArray(2); heard = 0f; m.bends(0.1)
            repeat(2500) { k ->
                if (!d.loaded || d.positionSec > 50 && !d.playing && r.nextInt(3) == 0) { load(0); d.play() }
                if (m.decks[1].positionSec > 50) m.decks[1].seekFraction(0.1)
                val (name, press) = acts.random(r); press()
                done += "$name (at ${d.positionSec}, playing ${d.playing}, loop ${d.loopOn}, ${d.fx.type} ${d.fx.on})"; if (done.size > 4) done.removeFirst()
                repeat(1 + r.nextInt(if (r.nextInt(4) == 0) 3 else 30)) { val b = m.bends(0.0, 192 + r.nextInt(65)); assertTrue(b < 0.03, "seed $seed, action $k: a corner of $b after ${done.joinToString(", ")}") }
            }
            assertTrue(heard > 0.2, "something played")
        }
    }

    /** [press] comes when [left] samples of a loop are left. Gives the largest step from there on. */
    private fun atTheEnd(m: Mixer, left: Int, from: Double, press: (Deck) -> Unit): Double {
        val d = m.decks[0]; if (d.loopOn) d.loopToggle()
        d.startAt(sr * from); m.steps(0.3); d.loopInHere(false); m.steps(0.5); d.loopOutHere(false); m.steps(0.1); assertTrue(d.loopOn)
        while (d.loopOut - d.position > d.speed * (256 + left)) m.steps(0.0, 256)
        m.steps(0.0, (((d.loopOut - d.position) / d.speed).toInt() - left).coerceAtLeast(1))
        press(d); return m.steps(0.03)
    }

    /** Pressed in the last moment of a loop, while its start already fades in under its end. */
    @Test fun theLastMomentOfALoop() {
        val bad = ArrayList<String>()
        fun check(name: String, steps: List<Double>) { if (steps.any { it > 0.03 }) bad += "$name: ${steps.count { it > 0.03 }} of ${steps.size} click, the largest step is ${steps.max()}" }
        for ((name, press) in listOf<Pair<String, (Deck) -> Unit>>("½" to { it.loopResize(0.5) }, "a hot cue" to { it.hotCue(0, false) }, "CUE" to { it.cueDown(false) },
            "the overview" to { it.seekFraction(0.7) }, "a jump back in the loop" to { it.beatJump(-0.4) }, "out of the loop" to { it.loopToggle() })) {
            val m = mixer(); m.decks[0].seekFraction(0.1); m.decks[0].hotCue(0, false)
            check(name, (1..190 step 7).map { atTheEnd(m, it, 20 + it * 0.1, press) })
        }
        // Key lock hands over from one way of playing to the other, up to 7 ms before the loop turns round.
        for ((name, locked, press) in listOf<Triple<String, Boolean, (Deck) -> Unit>>(Triple("KEY on", false) { it.keyLock = true }, Triple("KEY off", true) { it.keyLock = false },
            Triple("❚❚", true) { it.pause() }, Triple("a hand on the record", true) { it.jogTouch(true) }, Triple("KEY off and a hot cue", true) { it.keyLock = false; it.hotCue(0, false) })) {
            val m = mixer(); m.decks[0].pitch = 0.05; m.decks[0].seekFraction(0.1); m.decks[0].hotCue(0, false)
            check(name, (1..400 step 13).map { k -> m.decks[0].jogTouch(false); m.decks[0].keyLock = locked; atTheEnd(m, k, 15 + k * 0.05, press) })
        }
        assertEquals(emptyList<String>(), bad)
    }

    /** A loop file, cut to the bar: its end goes on into its start. (Held tones that fit four beats exactly.) */
    @Test fun aLoopAtTheEdgeOfTheSong() {
        val x = FloatArray(4 * sr) { (0.6 * sin(2 * PI * 90 * it / sr + 1)).toFloat() }; val bad = ArrayList<String>()
        for (locked in listOf(false, true)) for (tempo in listOf(0.0, 0.05)) for ((from, beats) in listOf(0.0 to 4.0, 2.0 to 4.0, 0.0 to 8.0)) {
            val m = Mixer(sr).apply { master = 1f; crossfader = -1f }; val d = m.decks[0]
            d.load(ShortArrayPcm.fromFloats(x, x, sr), TrackAnalysis(120.0, 0.0, 150, none, none, none), "A", "", -14.0); d.keyLock = locked; d.pitch = tempo
            d.startAt((from + 0.1) * sr + 0.3); last = FloatArray(2); m.steps(0.1); d.autoLoop(beats, true); assertEquals(from * sr, d.loopIn)
            val s = m.steps(9.0); assertTrue(d.loopOn && d.playing, "it still goes round")
            if (s > 0.03) bad += "$beats beats from $from s, tempo $tempo, key lock $locked: a step of $s"
            // At the song's own tempo not even the turn is heard: it's the wave itself, going on.
            if (tempo == 0.0) { var most = 0f; repeat(800) { m.render(buf, 256); for (v in buf) most = maxOf(most, abs(v)) }; if (s > 0.0075 || most > 0.61f) bad += "$beats beats from $from s: a step of $s, as loud as $most" }
        }
        assertEquals(emptyList<String>(), bad)
    }

    /** Split cue: the headphone side is as smooth as the mix, and so is switching it on and off. */
    @Test fun headphones() {
        val a = tones(20, 90.0, 0.4); val b = tones(20, 84.0, 0.4); val bad = ArrayList<String>()
        for ((name, what) in listOf<Pair<String, (Mixer) -> Unit>>("another song" to { it.decks[1].load(b, song(), "C", "", -14.0) }, "eject" to { it.decks[1].eject() }, "another effect" to { it.decks[1].fx.type = FxType.FLANGER },
            "its headphone button" to { it.decks[1].headphone = false }, "the other one's" to { it.decks[0].headphone = true }, "split cue" to { it.splitCue = false }, "and on again" to { it.splitCue = true })) {
            val m = mixer(); m.splitCue = name != "and on again"; m.decks[0].play(); m.crossfader = 0f; val d = m.decks[1]; last = FloatArray(2)
            val steps = (0 until 12).map { k ->
                m.splitCue = name != "and on again"; m.decks[0].headphone = false
                d.load(a, song(), "B", "", -14.0); d.headphone = true; d.fx.type = FxType.ECHO; d.fx.on = true; d.seekFraction(0.1 + 0.05 * k); d.play(); m.steps(0.7 + 0.013 * k)
                what(m); m.steps(0.05)
            }
            if (steps.any { it > 0.03 }) bad += "$name: ${steps.count { it > 0.03 }} of ${steps.size} click, the largest step is ${steps.max()}"
        }
        assertEquals(emptyList<String>(), bad)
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

    /** Round the effects and back to ECHO: its first repeat eases in, as when it's switched on. */
    @Test fun backToEcho() {
        val m = mixer(0.4).playing(); val f = m.decks[0].fx; f.on = true; m.steps(1.0)
        val steps = (0 until 10).map { k ->
            for (t in listOf(FxType.FLANGER, FxType.REVERB, FxType.ECHO)) { f.type = t; m.steps(0.05 + 0.003 * k) }
            m.steps(0.7)
        }
        assertTrue(steps.all { it < 0.03 }, "${steps.count { it > 0.03 }} of ${steps.size} click, the largest step is ${steps.max()}")
    }

    /** The filter turned while the deck is stopped: the song starts filtered, not with a knock. */
    @Test fun filteredFromTheStart() {
        fun start(knob: Float, whileStopped: Boolean, locked: Boolean): Float {
            val m = Mixer(sr).apply { master = 1f; crossfader = -1f }; val d = m.decks[0]; d.load(tones(10, 60.0, 0.5), song(), "A", "", -14.0)
            d.keyLock = locked; d.pitch = if (locked) 0.05 else 0.0
            fun turn() { for (k in 1..20) { d.filter = knob * k / 20; m.steps(0.0) } }
            if (!whileStopped) turn()
            d.play(); m.steps(1.0); d.pause(); m.steps(0.4); if (whileStopped) turn(); m.steps(0.2)
            heard = 0f; d.play(); m.steps(0.016); return heard
        }
        for (knob in listOf(-0.7f, 0.3f, 0.7f, 1f)) for (locked in listOf(false, true))
            assertEquals(start(knob, false, locked), start(knob, true, locked), 0.004f, "filter at $knob, key lock $locked: as loud as when it was turned while playing")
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

    /** ... and something is pressed right then: in its last moments, or just after it has stopped. */
    @Test fun asTheRecordingRunsOut() {
        val bad = ArrayList<String>(); val x = FloatArray(3 * sr + 57) { (0.6 * sin(2 * PI * 90 * it / sr + 1)).toFloat() }
        for (locked in listOf(false, true)) for (tempo in listOf(0.0, 0.05)) for ((name, press) in listOf<Pair<String, (Deck) -> Unit>>("a hot cue" to { it.hotCue(0, false) }, "a hot cue on the beat" to { it.hotCue(0, true) }, "CUE" to { it.cueDown(false) },
            "the overview" to { it.seekFraction(0.4) }, "right to the end" to { it.seekFraction(1.0) }, "MIX's start" to { it.startAt(0.7 * sr) }, "back into the loop" to { it.loopToggle(false) }, "out of the loop" to { it.loopToggle(true); it.loopToggle(true) })) {
            val steps = (-9..9).map { k ->
                val m = Mixer(sr).apply { master = 1f; crossfader = -1f }; val d = m.decks[0]; d.load(ShortArrayPcm.fromFloats(x, x, sr), song(), "A", "", -14.0); d.keyLock = locked; d.pitch = tempo
                d.startAt(0.5 * sr); d.hotCue(0, false); d.loopInHere(false); last = FloatArray(2); m.steps(0.2); d.loopOutHere(false); d.loopToggle(); d.startAt(2.9 * sr); m.steps(0.05)
                while (d.playing && d.pcm!!.frames - d.position > -minOf(k, 0) * 32) m.steps(0.0, 16); if (k > 0) m.steps(0.0, k * 28); press(d); m.steps(0.05)
            }
            if (steps.any { it > 0.03 }) bad += "$name, tempo $tempo, key lock $locked: ${steps.count { it > 0.03 }} of ${steps.size} click, the largest step is ${steps.max()}"
        }
        assertEquals(emptyList<String>(), bad)
    }

    /** Started in time with the other deck, right where a loop turns round or ends with the recording. */
    @Test fun startedAtTheEndOfALoop() {
        for (locked in listOf(false, true)) for (tempo in listOf(0.0, 0.05)) for (from in listOf(20.1, 58.1)) for (before in listOf(0.0, 0.5, 1.0, 20.0, 60.0, 100.0, 200.0)) {
            val m = mixer(); val d = m.decks[0]; d.keyLock = locked; d.pitch = tempo; d.startAt(from * sr); d.autoLoop(4.0, true); d.pause(); m.steps(0.5); assertTrue(d.loopOn)
            last = FloatArray(2); d.startAt(d.loopOut - before); val s = m.steps(0.1); assertTrue(s < 0.03, "$before samples before the end of a loop from $from s, tempo $tempo, key lock $locked: a step of $s")
        }
    }

    /** Back to a first beat that comes before the recording's first sound does: silence, and then a recording that begins in the middle of a note. */
    @Test fun beforeTheRecordingBegins() {
        for (rate in listOf(48000, 44100)) for (locked in listOf(false, true)) for (tempo in listOf(0.0, 0.05, -0.08)) {
            val m = mixer(rate = rate).playing(); val d = m.decks[0]; d.keyLock = locked; d.pitch = tempo; d.seekFraction(0.0); d.hotCue(0, true); m.steps(0.5); var early = 0
            smooth("the first beat again, $rate Hz, key lock $locked, tempo $tempo", m, 60, 1.1) { k, _ -> if (k == 0) { d.clearHotCue(0); d.seekFraction(0.0); d.hotCue(0, false) }; d.hotCue(0, true); if (d.position < 0) early++ }
            assertTrue(early > 10, "$early")
        }
    }

    /** What the echo and the reverb add to the song, from the moment they're switched on until after they're off again. */
    @Test fun theyComeInSoftly() {
        for (type in listOf(FxType.ECHO, FxType.REVERB)) for (at in listOf(3, 7, 8)) {
            fun played(with: Boolean): FloatArray {
                val m = mixer().playing(); val d = m.decks[0]; d.fx.type = type; d.fx.amount = 1f; val all = FloatArray(2 * 512 * 200)
                for (k in 0 until 200) { if (k == at || k == 100 + at) d.fx.on = with && k == at; val b = FloatArray(1024); m.render(b, 512); b.copyInto(all, k * 1024) }
                return all
            }
            val dry = played(false); val wet = played(true); var most = 0f; var loud = 0f
            val x = FloatArray(dry.size) { wet[it] - dry[it] } // (left and right in turn)
            for (i in 4 until x.size) { most = maxOf(most, abs(x[i] - 2 * x[i - 2] + x[i - 4])); loud = maxOf(loud, abs(x[i])) }
            assertTrue(most < 0.003f && loud > 0.05f, "$type: a corner of $most in what it adds, which is $loud at the loudest")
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
