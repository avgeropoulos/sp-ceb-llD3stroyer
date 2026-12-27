package com.mixdeck.engine

import java.lang.management.ManagementFactory
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** Key lock, measured: notes keep their pitch and level, drums stay whole and on time, and nothing clicks. */
class KeyLockTest {
    private val sr = 44100

    // ------------------------------------------------------------------------------ what's played

    private fun pcm(x: FloatArray, rate: Int = sr) = ShortArrayPcm.fromFloats(x, x, rate)

    private fun notes(hz: DoubleArray, amp: Double, seconds: Double, rate: Int = sr) =
        FloatArray((seconds * rate).toInt()) { i -> hz.indices.sumOf { k -> amp * sin(2 * PI * hz[k] * i / rate + k) }.toFloat() }

    /** A deck at unity gain with [x] on it, its beat grid at [bpm] from the start. */
    private fun deck(x: Pcm, tempo: Double = 1.0, shift: Int = 0, keyLock: Boolean = true, out: Int = sr, bpm: Double = 0.0): Deck {
        val none = FloatArray(0)
        val d = Deck(0, out)
        d.load(x, TrackAnalysis(bpm, 0.0, 150, none, none, none), "", "", -14.0)
        d.pitchRange = 1.0
        d.pitch = tempo - 1; d.keyLock = keyLock; d.keyShift = shift
        return d
    }

    /** Plays [seconds] of [d], calling [before] with the block's number before each block. */
    private fun play(d: Deck, seconds: Double, block: Int = 256, out: Int = sr, before: (Int) -> Unit = {}): FloatArray {
        val n = (seconds * out / block).toInt()
        val y = FloatArray(n * block); val buf = FloatArray(block * 2)
        for (b in 0 until n) {
            before(b)
            d.render(buf, block)
            for (i in 0 until block) y[b * block + i] = buf[i * 2]
        }
        return y
    }

    // ------------------------------------------------------------------------------ notes

    /** How notes came out: how many cents off the worst one is, how much (dB) its level strays, and what's heard besides them (dB). */
    private class Heard(val cents: Double, val level: Double, val rest: Double) {
        override fun toString() = "%.2f cents off, level +-%.2f dB, the rest at %.0f dB".format(cents, level, rest)
    }

    /** Follows the notes at [hz] (each as loud as [amp]) in [y], a tenth of a second at a time. */
    private fun listen(y: FloatArray, hz: DoubleArray, amp: Double, rate: Int = sr): Heard {
        val w = rate / 10; val hop = rate / 40; val from = rate / 4
        val steps = (y.size - from - w) / hop
        val window = DoubleArray(w) { 0.5 - 0.5 * cos(2 * PI * (it + 0.5) / w) }; val total = window.sum()
        val phase = Array(hz.size) { DoubleArray(steps) }
        var level = 0.0; var rest = 0.0; var all = 0.0
        val left = DoubleArray(w)
        for (s in 0 until steps) {
            val at = from + s * hop
            for (i in 0 until w) left[i] = y[at + i].toDouble()
            for (k in hz.indices) {
                val f = 2 * PI * hz[k] / rate
                var re = 0.0; var im = 0.0
                for (i in 0 until w) { re += window[i] * y[at + i] * cos(f * (at + i)); im -= window[i] * y[at + i] * sin(f * (at + i)) }
                re *= 2 / total; im *= 2 / total
                level = max(level, abs(20 * log10(hypot(re, im) / amp)))
                phase[k][s] = atan2(im, re)
                for (i in 0 until w) left[i] -= re * cos(f * (at + i)) - im * sin(f * (at + i))
            }
            for (i in 0 until w) { rest += window[i] * left[i] * left[i]; all += window[i] * y[at + i] * y[at + i] }
        }
        val cents = hz.indices.maxOf { k ->
            // The slope of the phase is how far off the note is.
            val p = phase[k]
            for (s in 1 until steps) { var d = p[s] - p[s - 1]; while (d > PI) d -= 2 * PI; while (d < -PI) d += 2 * PI; p[s] = p[s - 1] + d }
            val ms = (steps - 1) / 2.0; val mp = p.average()
            var sp = 0.0; var ss = 0.0
            for (s in 0 until steps) { sp += (s - ms) * (p[s] - mp); ss += (s - ms) * (s - ms) }
            abs(1200 * ln(1 + sp / ss / hop * rate / (2 * PI) / hz[k]) / ln(2.0))
        }
        return Heard(cents, level, 10 * log10(rest / all))
    }

    private val settings = listOf(0.92 to 0, 0.97 to 0, 1.03 to 0, 1.08 to 0, 1.2 to 0, 1.0 to 1, 1.0 to -1, 1.0 to 2, 1.0 to -2, 1.06 to 1, 0.95 to -2)

    private fun keepsNotes(hz: DoubleArray, amp: Double, cents: Double, level: Double, rest: Double) {
        val x = pcm(notes(hz, amp, 6.0))
        for ((tempo, shift) in settings) {
            val d = deck(x, tempo, shift); d.startAt(0.0)
            val y = play(d, 4.5)
            val h = listen(y, DoubleArray(hz.size) { hz[it] * 2.0.pow(shift / 12.0) }, amp)
            // The further the tempo is from the pitch, the more often it hops.
            val most = if (abs(1 - tempo / 2.0.pow(shift / 12.0)) > 0.09) rest + 6 else rest
            assertTrue(h.cents < cents && h.level < level && h.rest < most, "at $tempo, $shift semitones: $h")
        }
    }

    @Test fun aNoteKeepsItsPitchAndLevel() = keepsNotes(doubleArrayOf(440.0), 0.5, cents = 0.5, level = 0.1, rest = -40.0)

    @Test fun aChordKeepsItsPitchAndLevel() = keepsNotes(doubleArrayOf(440.0, 554.365, 659.255), 0.22, cents = 2.0, level = 0.5, rest = -28.0)

    @Test fun aBassNoteKeepsItsPitchAndLevel() = keepsNotes(doubleArrayOf(55.0), 0.6, cents = 0.5, level = 0.1, rest = -40.0)

    /** Notes that are opposite in the two channels, so that there's nothing of them in mono: by themselves, and with a bass in the middle. */
    @Test fun wideSoundsStaySteadyToo() {
        for (bass in listOf(doubleArrayOf(), doubleArrayOf(110.0))) for (tempo in listOf(0.94, 1.03, 1.08)) {
            val pad = doubleArrayOf(329.63, 493.88)
            val wide = notes(pad, 0.2, 5.0); val middle = notes(bass, 0.2, 5.0)
            val x = ShortArrayPcm.fromFloats(FloatArray(wide.size) { middle[it] + wide[it] }, FloatArray(wide.size) { middle[it] - wide[it] }, sr)
            val d = deck(x, tempo); d.startAt(0.0)
            val h = listen(play(d, 4.0), pad + bass, 0.2)
            assertTrue(h.cents < 1 && h.level < 0.2 && h.rest < -35, "${bass.size} notes in the middle, at $tempo: $h")
        }
    }

    @Test fun otherSampleRates() {
        for ((rate, out) in listOf(44100 to 48000, 48000 to 44100, 22050 to 44100, 96000 to 48000)) {
            val x = pcm(notes(doubleArrayOf(110.0, 440.0), 0.3, 5.0, rate), rate)
            for ((tempo, shift) in listOf(1.06 to 0, 0.94 to 0, 1.0 to 2)) {
                val d = deck(x, tempo, shift, out = out); d.startAt(0.0)
                val k = 2.0.pow(shift / 12.0)
                val h = listen(play(d, 3.5, out = out), doubleArrayOf(110.0 * k, 440.0 * k), 0.3, out)
                assertTrue(h.cents < 1 && h.level < 0.3 && h.rest < -30, "$rate Hz at $out Hz, tempo $tempo, $shift semitones: $h")
            }
        }
    }

    // ------------------------------------------------------------------------------ drums

    /** Two bars of drums over and over at 125 BPM, every hit a little different, and where they start. */
    private fun drums(seconds: Double): Pair<FloatArray, IntArray> {
        val x = FloatArray((seconds * sr).toInt()); val hits = ArrayList<Int>(); val rnd = Random(5)
        fun hit(at: Int, len: Double, wave: (Double) -> Double) { for (i in 0 until min((len * sr).toInt(), x.size - at)) x[at + i] += wave(i.toDouble() / sr).toFloat() }
        fun noise() = rnd.nextDouble() * 2 - 1
        var step = 0
        while (true) {
            val at = (step * 0.12 * sr).toInt() + 2000
            if (at + sr / 4 > x.size) break
            val s = step % 32
            if (s % 4 == 0 || s == 14 || s == 31) hit(at, 0.3) { t -> 0.6 * sin(2 * PI * (48 * t + 3.5 * (1 - exp(-40 * t)))) * exp(-12 * t) + 0.3 * noise() * exp(-500 * t) }
            if (s % 8 == 4) hit(at, 0.2) { t -> (0.3 * noise() + 0.2 * sin(2 * PI * 190 * t)) * exp(-28 * t) }
            var last = 0.0
            if (s % 4 != 0) hit(at, 0.1) { t -> val v = noise(); val d = v - last; last = v; (if (s % 4 == 2) 0.12 else 0.06) * d * exp(-80 * t) }
            hits += at
            step++
        }
        return x to hits.toIntArray()
    }

    /** One drum hit in the output: how late it is (ms), how much its attack looks like the original's (1 = the same), and its level (dB). */
    private class Hit(val late: Double, val like: Double, val level: Double, val energy: Double)

    /** Looks for the attack of [x] at [at] in [y] around [expected], without the lows (the differences between samples). */
    private fun find(x: FloatArray, at: Int, y: FloatArray, expected: Double): Hit {
        val a = at - 88; val n = 528; val reach = 1100
        val s = FloatArray(n) { x[a + it] - x[a + it - 1] }
        val e = Math.round(expected).toInt() - 88
        val ss = s.sumOf { (it * it).toDouble() }
        var best = -1.0; var late = 0; var level = 0.0
        for (d in -reach..reach) {
            var xy = 0.0; var yy = 0.0
            for (i in 0 until n) { val v = y[e + d + i] - y[e + d + i - 1]; xy += s[i] * v; yy += v * v }
            val c = xy / sqrt(ss * yy + 1e-12)
            if (c > best) { best = c; late = d; level = xy / ss }
        }
        // All there is from 15 ms before it to 25 ms after it: much more if the hit is there twice, less if it's lost.
        fun energy(z: FloatArray, c: Int) = (c - 660..c + 1100).sumOf { i -> val v = z[i] - z[i - 1]; (v * v).toDouble() }
        return Hit(late * 1000.0 / sr, best, 20 * log10(level), 10 * log10(energy(y, e + 88 + late) / energy(x, at)))
    }

    @Test fun drumsStayWholeAndOnTime() {
        val (x, hits) = drums(12.0)
        val song = pcm(x)
        for (tempo in listOf(0.92, 0.94, 0.97, 1.03, 1.06, 1.08, 1.2)) {
            val d = deck(song, tempo); d.startAt(0.0)
            val y = play(d, 11.0 / tempo)
            val found = hits.filter { it > 4000 && it < 10.5 * sr }.map { find(x, it, y, it / tempo) }
            val late = found.map { abs(it.late) }.sorted()
            val what = "at $tempo"
            assertTrue(late[late.size / 2] < 1.0, "$what the typical hit is ${late[late.size / 2]} ms off")
            val nearly = late[late.size * 95 / 100]; val limit = if (tempo > 1.1) 3.5 else 3.0
            assertTrue(nearly < limit && late.last() < 6, "$what hits are up to ${late.last()} ms off, 95 of 100 within $nearly ms")
            assertTrue(found.count { it.like > 0.95 } > found.size * 0.95, "$what ${found.count { it.like <= 0.95 }} of ${found.size} attacks changed")
            assertTrue(found.all { it.like > 0.7 }, "$what an attack is only ${found.minOf { it.like }} like the original")
            assertTrue(found.count { abs(it.level) < 0.5 } > found.size * 0.95, "$what levels ${found.minOf { it.level }}..${found.maxOf { it.level }} dB")
            assertTrue(found.count { abs(it.energy) < 1 } > found.size * 0.95, "$what energy ${found.minOf { it.energy }}..${found.maxOf { it.energy }} dB: hits doubled or lost")
        }
    }

    /** With a key shift too: clicks on top of a chord, close together and far apart, come once each, when they should, and as loud. */
    @Test fun clicksComeOnceAndOnTime() {
        val chord = notes(doubleArrayOf(110.0, 277.18, 415.3), 0.02, 40.0)
        val rnd = Random(2)
        val at = generateSequence(6000) { it + (sr * (0.08 + 0.7 * rnd.nextDouble() * rnd.nextDouble())).toInt() }.takeWhile { it < chord.size - sr }.toList()
        val x = chord.copyOf()
        for (c in at) for (i in -40..40) x[c + i] += (0.7 * exp(-(i / 6.0) * (i / 6.0))).toFloat()
        val song = pcm(x)
        for ((tempo, shift) in settings + listOf(0.8 to 3, 1.3 to -3)) {
            val d = deck(song, tempo, shift); d.startAt(0.0)
            val y = play(d, 39.0 / tempo)
            // Everything louder than the chord ever is.
            val heard = ArrayList<Int>()
            var i = 0
            while (i < y.size) {
                if (y[i] > 0.35f) { var top = i; for (j in i until min(i + 80, y.size)) if (y[j] > y[top]) top = j; heard += top; i = top + 80 }
                i++
            }
            val expected = at.map { it / tempo }.filter { it < y.size - 1000 }
            assertEquals(expected.size, heard.count { it < expected.last() + 1000 }, "clicks at $tempo, $shift semitones")
            val worst = expected.indices.maxOf { abs(heard[it] - expected[it]) } * 1000 / sr
            assertTrue(worst < (if (tempo in 0.9..1.1) 3 else 5), "at $tempo, $shift semitones a click is $worst ms off")
            assertTrue(heard.all { y[it] > 0.56f && y[it] < 0.85f }, "at $tempo, $shift semitones clicks are ${heard.minOf { y[it] }}..${heard.maxOf { y[it] }} loud, not 0.7")
        }
    }

    // ------------------------------------------------------------------------------ nothing clicks

    private val chord = doubleArrayOf(65.4, 196.0, 261.63, 329.63, 523.25)

    /**
     * Plays a chord while [action] uses the deck (called with each block's number), and checks that
     * the output never steps more from one sample to the next than the chord does at the deck's speed,
     * give or take what a crossfade adds. With [record], or more than the same deck does without key lock.
     */
    private fun clickFree(
        what: String, tempo: Double = 1.06, shift: Int = 0, seconds: Double = 3.0, bpm: Double = 120.0, record: Boolean = false,
        start: (Deck) -> Unit = { it.startAt(44100.0) }, action: (Deck, Int) -> Unit,
    ) {
        val x = notes(chord, 0.12, 20.0)
        var steepest = 0f
        for (i in 1 until x.size) steepest = max(steepest, abs(x[i] - x[i - 1]))
        val d = deck(pcm(x), tempo, shift, bpm = bpm); val plain = deck(pcm(x), tempo, shift, keyLock = false, bpm = bpm)
        start(d); start(plain)
        val block = 64
        var last = 0f; var speed = 1.0; var lastPlain = 0f; var steps = 0f
        val buf = FloatArray(block * 2); val other = FloatArray(block * 2)
        for (b in 0 until (seconds * sr / block).toInt()) {
            action(d, b)
            val before = d.position
            d.render(buf, block)
            val moved = abs(d.position - before) / block
            val now = if (moved < 9) moved else speed // the play head went round a loop
            var allowed = steepest * max(1.3, max(speed, now) * 1.3) + 0.006
            speed = now
            if (record) {
                action(plain, b); plain.render(other, block)
                var most = 0f
                for (i in 0 until block) { most = max(most, abs(other[i * 2] - lastPlain)); lastPlain = other[i * 2] }
                allowed = max(allowed, max(steps, most) * 1.1 + 0.006); steps = most
            }
            for (i in 0 until block) {
                val v = buf[i * 2]
                assertTrue(abs(v) < 1f && !v.isNaN(), "$what: $v at block $b")
                assertTrue(abs(v - last) < allowed, "$what: a step of ${abs(v - last)} at ${b * block + i}, where the song has ${steepest * max(speed, 1.0)}")
                last = v
            }
        }
    }

    @Test fun switchingKeyLockDoesntClick() {
        clickFree("on and off") { d, b -> if (b % 90 == 45) d.keyLock = !d.keyLock }
        clickFree("on and off quickly") { d, b -> if (b % 5 == 0) d.keyLock = !d.keyLock }
        clickFree("on and off, slower", tempo = 0.9) { d, b -> if (b % 90 == 45) d.keyLock = !d.keyLock }
        clickFree("key shift") { d, b -> if (b % 100 == 50) d.keyShift = (b / 100) % 7 - 3 }
        clickFree("on and off with a key shift", tempo = 1.0, shift = 2) { d, b -> if (b % 90 == 45) d.keyLock = !d.keyLock }
    }

    @Test fun changingTempoDoesntClick() {
        clickFree("a slow slide") { d, b -> d.pitch = 0.08 * sin(b / 150.0) }
        clickFree("jumps") { d, b -> if (b % 60 == 0) d.pitch = listOf(0.06, -0.06, 0.0, 0.15, -0.3, 0.0, 0.5)[(b / 60) % 7] }
        clickFree("out of range and back") { d, b -> if (b % 120 == 60) d.pitch = if (d.pitch > 0.5) 0.06 else 0.8 }
        clickFree("nudges", tempo = 1.0) { d, b -> if (b % 200 == 20) d.jogMove(0.2) else if (b % 200 == 110) d.jogMove(-0.15) }
    }

    @Test fun loopsDontClick() {
        for (beats in listOf(4.0, 1.0, 0.25, 0.0625, 0.03125)) for (tempo in listOf(1.06, 0.93))
            clickFree("a loop of $beats beats at $tempo", tempo) { d, b -> if (b == 100) d.autoLoop(beats, quantize = false) }
        clickFree("a loop on and off") { d, b -> if (b == 100) d.autoLoop(0.25, quantize = false) else if (b > 100 && b % 37 == 0) d.loopToggle() }
        clickFree("a loop halved and doubled") { d, b -> if (b == 100) d.autoLoop(1.0, quantize = false) else if (b > 100 && b % 90 == 0) d.loopResize(if ((b / 90) % 2 == 0) 0.5 else 2.0) }
        clickFree("a loop halved until it buzzes") { d, b -> if (b == 100) d.autoLoop(1.0, quantize = false) else if (b > 100 && b % 90 == 0) d.loopResize(0.5) }
        for (left in listOf(5, 40, 100, 200, 300)) clickFree("a loop set $left frames before its end") { d, b ->
            if (b == 100) { d.loopInHere(false) } else if (b == 500) { d.loopOutHere(false); d.loopToggle(); d.beatJump(-(left + 64) * 2.0 / sr); d.loopToggle() }
        }
        clickFree("a jump by beats in a loop") { d, b -> if (b == 100) d.autoLoop(1.0, quantize = false) else if (b > 100 && b % 70 == 0) d.beatJump(if ((b / 70) % 2 == 0) 4.0 else -4.0) }
    }

    @Test fun jumpingAroundDoesntClick() {
        clickFree("seeking") { d, b -> if (b % 50 == 30) d.seekFraction(((b * 7919) % 90) / 100.0) }
        clickFree("dragging") { d, b -> if (b in 200..900) d.seekFraction(0.2 + b / 3000.0) }
        clickFree("small jumps") { d, b -> if (b % 60 == 30) d.beatJump(0.02 * ((b / 60) % 5 - 2)) }
        clickFree("hot cues") { d, b -> if (b == 20) d.hotCue(0, true) else if (b == 200) d.hotCue(1, false) else if (b > 200 && b % 70 == 0) d.hotCue((b / 70) % 2, b % 140 == 0) }
        clickFree("to the start and the end") { d, b -> if (b == 200) d.seekFraction(0.0) else if (b == 700) d.seekFraction(0.99) else if (b == 1500) d.startAt(1.0) }
        clickFree("starting again") { d, b -> if (b % 80 == 40) d.startAt(20000.0 + b * 100) }
    }

    @Test fun handingOverToTheRecordDoesntClick() {
        clickFree("scratching", record = true) { d, b ->
            if (b % 300 == 100) d.jogTouch(true)
            if (b % 300 in 100..199) d.jogMove(0.004 * sin(b / 6.0))
            if (b % 300 == 200) d.jogTouch(false)
        }
        clickFree("stopping and playing") { d, b -> if (b % 200 == 100) d.playPause() }
        clickFree("stopping and starting on the beat") { d, b -> if (b % 400 == 100) d.pause() else if (b % 400 == 300) d.startAt(d.position) }
        clickFree("spinning up", start = {}) { d, b -> if (b == 20) d.play() }
        clickFree("a key shift and scratching", tempo = 1.0, shift = -2) { d, b -> if (b % 200 == 50) d.jogTouch(true) else if (b % 200 == 120) d.jogTouch(false) }
    }

    // ------------------------------------------------------------------------------ a speed that's never still

    /** Tempos (by the time in seconds) of a deck that's kept on the other one's beat: a little different in every block. */
    private val wandering = listOf<Pair<String, (Double) -> Double>>(
        "2% up and down in 10 s" to { t -> 1 + 0.02 * sin(2 * PI * t / 10 + 0.5) },
        "2% up and down around +5%" to { t -> 1.05 + 0.02 * sin(2 * PI * t / 10) },
        "caught up with every 2 s" to { t -> 0.96 + 0.045 * exp(-(t % 2) / 0.4) },
        "trembling" to { t -> 1.03 + 0.005 * sin(t * 57) * sin(t * 13) },
    )

    /** Plays [d] at the tempo that [speed] gives for each moment. Also returns the play head before each 64 samples, and how often key lock went on or off. */
    private fun follow(d: Deck, seconds: Double, speed: (Double) -> Double): Triple<FloatArray, DoubleArray, Int> {
        d.pitch = speed(0.0) - 1; d.startAt(0.0)
        val heads = DoubleArray((seconds * sr / 64).toInt()); var switched = 0; var on = false
        val y = play(d, seconds, 64) { b ->
            heads[b] = d.position; d.pitch = speed(b * 64.0 / sr) - 1
            if (d.lock.active != on) { on = !on; switched++ }
        }
        return Triple(y, heads, switched)
    }

    @Test fun aWanderingSpeedDoesntClickOrBendNotes() {
        for ((what, speed) in wandering) {
            clickFree(what, seconds = 10.0) { d, b -> d.pitch = speed(b * 64.0 / sr) - 1 }
            val (y, _, switched) = follow(deck(pcm(notes(doubleArrayOf(110.0, 440.0), 0.3, 12.0))), 10.0, speed)
            val h = listen(y, doubleArrayOf(110.0, 440.0), 0.3)
            assertTrue(h.cents < 1 && h.level < 0.5 && h.rest < -30, "$what: $h")
            assertEquals(1, switched, "$what: key lock comes on once and stays")
        }
    }

    @Test fun drumsStayOnTimeAtAWanderingSpeed() {
        val (x, hits) = drums(12.0)
        for ((what, speed) in wandering) {
            val (y, heads) = follow(deck(pcm(x)), 10.0, speed)
            val found = hits.filter { it > 4000 && it < heads.last() - sr / 4 }.map { at ->
                val k = heads.indexOfFirst { it > at } - 1
                find(x, at, y, (k + (at - heads[k]) / (heads[k + 1] - heads[k])) * 64)
            }
            val late = found.map { abs(it.late) }.sorted()
            assertTrue(late[late.size / 2] < 1.0 && late[late.size * 95 / 100] < 3.0 && late.last() < 6, "$what: hits are typically ${late[late.size / 2]} ms off, 95 of 100 within ${late[late.size * 95 / 100]}, all within ${late.last()}")
            assertTrue(found.count { it.like > 0.95 && abs(it.level) < 0.5 && abs(it.energy) < 1 } > found.size * 0.95, "$what: hits changed, doubled or lost")
        }
    }

    /** So close to normal speed that nobody hears the pitch change, the record keeps playing. */
    @Test fun aSpeedCloseToNormalDoesntSwitchItOn() {
        fun speed(b: Int) = 0.0025 * sin(b / 40.0)
        val off = deck(song, keyLock = false); val on = deck(song)
        val a = play(off, 8.0) { if (it == 0) off.startAt(0.0); off.pitch = speed(it) }
        val b = play(on, 8.0) { if (it == 0) on.startAt(0.0); on.pitch = speed(it); assertFalse(on.lock.active) }
        assertContentEquals(a, b)
    }

    // ------------------------------------------------------------------------------ the deck around it

    /** Everything a person might do in a set, on block [b]; the nudges only if [nudge]. */
    private fun set(d: Deck, b: Int, nudge: Boolean) {
        when (b) {
            40 -> d.play()
            300 -> d.autoLoop(1.0, true)
            500 -> d.loopResize(0.5)
            560 -> d.autoLoop(0.5, true)
            600 -> d.hotCue(0, true)
            700 -> d.beatJump(4.0)
            760 -> d.hotCue(0, true)
            800 -> d.jogTouch(true)
            in 801..840 -> d.jogMove(0.01 * sin(b / 5.0))
            841 -> d.jogTouch(false)
            900 -> d.pause()
            930 -> d.startAt(200000.0)
            1000 -> d.seekFraction(0.5)
            1100 -> if (nudge) d.jogMove(0.1)
            1300 -> d.cueDown(false)
            1350 -> d.cueDown(false)
            1400 -> d.cueUp()
            1420 -> d.play()
        }
    }

    private val song by lazy { synthBeat(120.0, 20.0) }

    @Test fun thePlayHeadMovesTheSame() {
        for (tempo in listOf(1.0, 1.06, 0.9)) {
            val off = deck(song, tempo, 0, keyLock = false, bpm = 120.0); val on = deck(song, tempo, 2, keyLock = true, bpm = 120.0)
            val a = FloatArray(512); val b = FloatArray(512)
            for (k in 0 until 1600) {
                set(off, k, true); set(on, k, true)
                if (k == 1200) { off.pitch = -0.03; on.pitch = -0.03 }
                off.render(a, 256); on.render(b, 256)
                assertEquals(off.position, on.position, "the play head at block $k")
                assertEquals(off.playing, on.playing)
            }
        }
    }

    @Test fun atTheSongsOwnTempoNothingChanges() {
        val off = deck(song, keyLock = false, bpm = 120.0); val on = deck(song, bpm = 120.0)
        assertContentEquals(play(off, 9.0) { set(off, it, false) }, play(on, 9.0) { set(on, it, false) })
        assertFalse(on.lock.active)
        // Off it's all the same with a key shift waiting.
        val shifted = deck(song, 1.05, 2, keyLock = false, bpm = 120.0); val plain = deck(song, 1.05, 0, keyLock = false, bpm = 120.0)
        assertContentEquals(play(plain, 9.0) { set(plain, it, true) }, play(shifted, 9.0) { set(shifted, it, true) })
    }

    @Test fun backAtTheSongsOwnTempoItHandsOver() {
        val off = deck(song, keyLock = false); val on = deck(song)
        val a = play(off, 6.0) { if (it == 0) off.startAt(0.0); if (it == 200) off.pitch = 0.06; if (it == 400) off.pitch = 0.0 }
        val b = play(on, 6.0) { if (it == 0) on.startAt(0.0); if (it == 200) on.pitch = 0.06; if (it == 400) on.pitch = 0.0 }
        assertFalse(on.lock.active)
        assertEquals(off.position, on.position)
        // Once the tempo has stayed there for a moment it's the record again, to the last bit.
        val from = 400 * 256 + sr * 6 / 10
        assertContentEquals(a.copyOfRange(from, a.size), b.copyOfRange(from, b.size))
        assertFalse(a.copyOfRange(300 * 256, 400 * 256).contentEquals(b.copyOfRange(300 * 256, 400 * 256)), "key lock was on in between")
    }

    @Test fun farFromNormalSpeedItSoundsLikeARecord() {
        for (tempo in listOf(0.45, 1.65, 1.9)) {
            val off = deck(song, tempo, 0, keyLock = false); val on = deck(song, tempo, 1)
            assertContentEquals(play(off, 3.0) { if (it == 0) off.startAt(0.0) }, play(on, 3.0) { if (it == 0) on.startAt(0.0) })
        }
        for (tempo in listOf(0.51, 0.7, 1.4, 1.59)) for (shift in listOf(-3, 0, 3)) {
            val x = pcm(notes(doubleArrayOf(440.0), 0.5, 8.0))
            val d = deck(x, tempo, shift); d.startAt(0.0)
            val h = listen(play(d, 4.0), doubleArrayOf(440.0 * 2.0.pow(shift / 12.0)), 0.5)
            assertTrue(h.cents < 1 && h.level < 0.3 && h.rest < -25, "at $tempo, $shift semitones: $h")
        }
    }

    /** A start timed to the other deck's beat plays from exactly that frame, at full speed and the right pitch from the first sample. */
    @Test fun startsOnTheExactFrame() {
        val (x, hits) = drums(6.0)
        for ((tempo, shift) in listOf(1.06 to 0, 0.94 to 0, 1.0 to 0)) for (playing in listOf(false, true)) {
            val d = deck(pcm(x), tempo, shift)
            if (playing) { d.startAt(10000.0); play(d, 0.5) }
            val at = hits[9]
            d.startAt(at - 200.0)
            val y = play(d, 0.2)
            val h = find(x, at, FloatArray(2000) + y, 2000 + 200.0)
            assertTrue(abs(h.late) < 0.35 && h.like > 0.95, "started $playing at $tempo: ${h.late} ms late, ${h.like} like the original")
        }
    }

    /** Loops keep the first beat whole, right on time, each time round. */
    @Test fun loopsStayOnTheBeat() {
        val (x, hits) = drums(8.0)
        for (tempo in listOf(1.06, 0.94)) {
            val d = deck(pcm(x), tempo, bpm = 125.0)
            // A beat (four steps of 0.12 s) from a kick on, and round.
            val at = hits[16]; val length = hits[20] - at
            d.startAt(at.toDouble()); d.autoLoop(1.0, false)
            assertEquals(length.toDouble(), d.loopOut - d.loopIn, 2.0)
            val y = play(d, 4.0)
            val beat = (d.loopOut - d.loopIn) / tempo
            for (round in 1 until (y.size / beat).toInt()) {
                val h = find(x, at, y, round * beat)
                assertTrue(abs(h.late) < 0.5 && h.like > 0.9 && abs(h.level) < 1, "round $round at $tempo: ${h.late} ms late, ${h.like} like the original, ${h.level} dB")
            }
        }
    }

    @Test fun theBlockSizeDoesntMatter() {
        val takes = listOf(64, 256, 1000, 2048).map { block ->
            val d = deck(song, 1.05, 1); d.startAt(1000.0)
            play(d, 5.0, block).copyOf(4 * sr)
        }
        for (t in takes) assertContentEquals(takes[0], t)
    }

    @Test fun warmingUpIsQuick() {
        Deck.warmUp()
        val t = System.nanoTime(); Deck.warmUp()
        assertTrue(System.nanoTime() - t < 2e9)
    }

    @Test fun nothingIsAllocated() {
        val beans = ManagementFactory.getThreadMXBean() as? com.sun.management.ThreadMXBean ?: return
        val d = deck(song, 1.06, 1, bpm = 120.0); d.startAt(0.0)
        val buf = FloatArray(512)
        fun run(blocks: Int): Long {
            val before = beans.currentThreadAllocatedBytes
            for (b in 0 until blocks) {
                if (b % 100 == 0) d.seekFraction(0.1); if (b % 100 == 50) d.jogTouch(true); if (b % 100 == 60) d.jogTouch(false)
                if (b % 500 == 0) d.autoLoop(1.0, true); if (b % 90 == 0) d.keyLock = !d.keyLock
                d.render(buf, 256)
            }
            return beans.currentThreadAllocatedBytes - before
        }
        run(500)
        val bytes = run(2000)
        assertTrue(bytes < 2000, "$bytes bytes for 2000 blocks")
    }
}

/** What key lock hears ahead of the play head. */
class SongAheadTest {
    /** The bass it splits off is the song's own, in time with it, whatever the sample rate. */
    @Test fun theBassLinesUp() {
        for (rate in listOf(22050, 32000, 44100, 48000, 96000)) {
            fun at(f: Double, i: Int) = (0.4 * sin(2 * PI * f * i / rate)).toFloat()
            for ((hz, share) in listOf(40.0 to 1.0, 100.0 to 1.0, 400.0 to 0.0)) {
                val x = FloatArray(rate) { at(hz, it) }; val y = FloatArray(rate) { -at(hz, it) }
                val p = ShortArrayPcm.fromFloats(x, y, rate)
                val ahead = SongAhead()
                val start = rate / 2.0
                ahead.start(p, start)
                repeat(40) { ahead.listen(p, start + 0.2 * rate) }
                var worst = 0.0
                for (k in 0 until 1000) {
                    val f = start + k * 0.15 * rate / 1000
                    val s = 0.4 * sin(2 * PI * hz * f / rate) * share
                    ahead.bassAt(f)
                    worst = max(worst, max(abs(ahead.left - s), abs(ahead.right + s)))
                }
                assertTrue(worst < 0.4 * 0.02, "$hz Hz at $rate Hz: $worst off")
            }
        }
    }

    /** A steady chord whose notes beat against each other has no hits; drums on top of it are found where they start. */
    @Test fun findsHitsAndOnlyHits() {
        val rate = 44100
        val x = FloatArray(4 * rate) { i -> doubleArrayOf(110.0, 220.0, 261.63, 329.63, 392.0).sumOf { 0.06 * sin(2 * PI * it * i / rate + it) }.toFloat() }
        fun hits(): List<Int> {
            val p = ShortArrayPcm.fromFloats(x, x, rate)
            val ahead = SongAhead()
            ahead.start(p, rate / 2.0)
            val found = ArrayList<Int>()
            for (i in 0 until 2400) {
                ahead.listen(p, rate / 2.0 + i * 64)
                for (k in ahead.top.hits.from until ahead.top.hits.end) ahead.top.hits.at(k).let { if (it !in found) found += it }
            }
            return found
        }
        assertEquals(emptyList(), hits(), "a chord by itself")
        val rnd = Random(1)
        val at = (0 until 12).map { rate * 3 / 4 + it * 10007 }
        for (c in at) for (i in 0 until 4000) x[c + i] += ((rnd.nextDouble() - 0.5) * exp(-i / 700.0) * 0.6).toFloat()
        val found = hits()
        assertEquals(at.size, found.size, "$found for $at")
        for (k in at.indices) assertTrue(abs(found[k] - at[k]) < 0.003 * rate, "hit $k found ${(found[k] - at[k]) * 1000.0 / rate} ms late")
    }
}
