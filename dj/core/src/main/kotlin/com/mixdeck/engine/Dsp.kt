package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/** A stereo biquad filter (RBJ audio EQ cookbook), Direct Form I. */
class Biquad {
    private var b0 = 1.0; private var b1 = 0.0; private var b2 = 0.0
    private var a1 = 0.0; private var a2 = 0.0
    private val x1 = DoubleArray(2); private val x2 = DoubleArray(2)
    private val y1 = DoubleArray(2); private val y2 = DoubleArray(2)

    fun reset() { x1.fill(0.0); x2.fill(0.0); y1.fill(0.0); y2.fill(0.0) }

    /**
     * Fills channel [ch]'s history as if it had been passing [last] and [before] straight through,
     * so a filter switched on close to flat starts where the dry sound is (no click).
     */
    fun prime(ch: Int, last: Double, before: Double) { x1[ch] = last; y1[ch] = last; x2[ch] = before; y2[ch] = before }

    fun process(x: Double, ch: Int): Double {
        val y = b0 * x + b1 * x1[ch] + b2 * x2[ch] - a1 * y1[ch] - a2 * y2[ch]
        x2[ch] = x1[ch]; x1[ch] = x
        y2[ch] = y1[ch]; y1[ch] = if (abs(y) < 1e-25) 0.0 else y
        return y
    }

    private fun set(nb0: Double, nb1: Double, nb2: Double, na0: Double, na1: Double, na2: Double) {
        b0 = nb0 / na0; b1 = nb1 / na0; b2 = nb2 / na0; a1 = na1 / na0; a2 = na2 / na0
    }

    fun bypass() = set(1.0, 0.0, 0.0, 1.0, 0.0, 0.0)

    fun lowPass(sr: Int, f: Double, q: Double) {
        val w = 2 * PI * f / sr; val c = cos(w); val alpha = sin(w) / (2 * q)
        set((1 - c) / 2, 1 - c, (1 - c) / 2, 1 + alpha, -2 * c, 1 - alpha)
    }

    fun highPass(sr: Int, f: Double, q: Double) {
        val w = 2 * PI * f / sr; val c = cos(w); val alpha = sin(w) / (2 * q)
        set((1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + alpha, -2 * c, 1 - alpha)
    }

    fun peaking(sr: Int, f: Double, q: Double, gainDb: Double) {
        val a = 10.0.pow(gainDb / 40); val w = 2 * PI * f / sr; val c = cos(w); val alpha = sin(w) / (2 * q)
        set(1 + alpha * a, -2 * c, 1 - alpha * a, 1 + alpha / a, -2 * c, 1 - alpha / a)
    }

    fun lowShelf(sr: Int, f: Double, gainDb: Double) {
        val a = 10.0.pow(gainDb / 40); val w = 2 * PI * f / sr; val c = cos(w)
        val alpha = sin(w) / 2 * sqrt(2.0); val sa = 2 * sqrt(a) * alpha
        set(a * ((a + 1) - (a - 1) * c + sa), 2 * a * ((a - 1) - (a + 1) * c), a * ((a + 1) - (a - 1) * c - sa),
            (a + 1) + (a - 1) * c + sa, -2 * ((a - 1) + (a + 1) * c), (a + 1) + (a - 1) * c - sa)
    }

    fun highShelf(sr: Int, f: Double, gainDb: Double) {
        val a = 10.0.pow(gainDb / 40); val w = 2 * PI * f / sr; val c = cos(w)
        val alpha = sin(w) / 2 * sqrt(2.0); val sa = 2 * sqrt(a) * alpha
        set(a * ((a + 1) + (a - 1) * c + sa), -2 * a * ((a - 1) + (a + 1) * c), a * ((a + 1) + (a - 1) * c - sa),
            (a + 1) - (a - 1) * c + sa, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - sa)
    }
}

/**
 * DJ-style three-band EQ. Each knob goes from -1 (band killed) through 0 (flat) to +1 (+6 dB).
 */
class ThreeBandEq(private val sr: Int) {
    private val low = Biquad(); private val mid = Biquad(); private val high = Biquad()
    private var lowK = 0f; private var midK = 0f; private var highK = 0f
    /** The sound passes by the filters, unchanged. */
    private var flat = true
    /** All three knobs are back in the centre: samples until the filters have caught up and make no difference any more. */
    private var settling = 0
    /** The last two inputs, to prime the filters when a knob leaves the centre. */
    private val last1 = DoubleArray(2); private val last2 = DoubleArray(2)

    init { update() }

    /** Forgets what it heard. */
    fun reset() {
        low.reset(); mid.reset(); high.reset(); last1.fill(0.0); last2.fill(0.0)
        if (settling > 0) { settling = 0; flat = true }
    }

    fun set(lowKnob: Float, midKnob: Float, highKnob: Float) {
        if (lowKnob == lowK && midKnob == midK && highKnob == highK) return
        lowK = lowKnob; midK = midKnob; highK = highKnob
        update()
    }

    private fun update() {
        low.lowShelf(sr, 220.0, knobToDb(lowK))
        mid.peaking(sr, 1100.0, 0.7, knobToDb(midK))
        high.highShelf(sr, 4500.0, knobToDb(highK))
        if (lowK == 0f && midK == 0f && highK == 0f) {
            if (!flat) settling = sr / 50
        } else {
            settling = 0
            if (flat) for (ch in 0..1) for (b in arrayOf(low, mid, high)) b.prime(ch, last1[ch], last2[ch])
            flat = false
        }
    }

    fun process(x: Double, ch: Int): Double {
        last2[ch] = last1[ch]; last1[ch] = x
        if (flat) return x
        val y = high.process(mid.process(low.process(x, ch), ch), ch)
        if (ch == 1 && settling > 0 && --settling == 0) flat = true
        return y
    }

    companion object {
        /** -1 → -40 dB (a kill), 0 → 0 dB, +1 → +6 dB. */
        fun knobToDb(k: Float): Double = if (k >= 0) 6.0 * k else 40.0 * k
    }
}

/**
 * One-knob DJ filter. Turn left for a low-pass sweep, right for a high-pass sweep; centre is off.
 */
class DjFilter(private val sr: Int) {
    /** One side of the knob. It fades in and out over 8 ms, as the bass it held back doesn't return at once. */
    private inner class Side {
        val f = Biquad()
        var on = false
        private var mix = 0.0
        private val last1 = DoubleArray(2); private val last2 = DoubleArray(2)

        fun start() {
            on = true
            if (mix == 0.0) for (ch in 0..1) f.prime(ch, last1[ch], last2[ch])
        }

        fun reset() { f.reset(); last1.fill(0.0); last2.fill(0.0); mix = if (on) 1.0 else 0.0 }

        fun process(x: Double, ch: Int): Double {
            last2[ch] = last1[ch]; last1[ch] = x
            if (!on && mix == 0.0) return x
            if (ch == 0) mix = if (on) minOf(1.0, mix + 125.0 / sr) else maxOf(0.0, mix - 125.0 / sr)
            return x + (f.process(x, ch) - x) * mix
        }
    }

    private val low = Side(); private val high = Side()
    private var knob = 0f

    /** Forgets what it heard. */
    fun reset() { low.reset(); high.reset() }

    fun set(k: Float) {
        if (k == knob) return
        knob = k
        val amt = (abs(k) - 0.02) / 0.98
        if (k < -0.02f) { low.f.lowPass(sr, 18000.0 * (70.0 / 18000.0).pow(amt), 1.2); low.start() } else low.on = false
        if (k > 0.02f) { high.f.highPass(sr, 25.0 * (9000.0 / 25.0).pow(amt), 1.2); high.start() } else high.on = false
    }

    fun process(x: Double, ch: Int) = high.process(low.process(x, ch), ch)
}

enum class FxType(val label: String) { ECHO("ECHO"), FLANGER("FLANGER"), REVERB("REVERB"), CRUSH("CRUSH") }

/**
 * A per-deck effect slot. The echo and reverb keep ringing out after the effect is switched
 * off, the way a DJ "echo out" works.
 */
class EffectUnit(private val sr: Int) {
    var type = FxType.ECHO
        set(v) { if (v != field) { field = v; hush(); cut = true } }
    /** What still rang was cut off: the mixer smooths that over ([Deck.takeCut]). */
    internal var cut = false
    var on = false
    /** 0..1 wet amount. */
    var amount = 0.5f
    /** Echo time / flanger period in beats. */
    var beats = 0.75
    /** Beat length in seconds, kept up to date by the deck (0.5 s when the BPM is unknown). */
    var beatSeconds = 0.5

    // Echo
    private val echoLen = sr * 3
    private val echoBuf = Array(2) { FloatArray(echoLen) }
    private var echoPos = 0
    private var echoDelay = sr / 2.0
    /** How far the echo's input is on, 0..1: it eases in and out over 20 ms (an S-curve), so the repeats never click. */
    private var echoRamp = 0f
    private val echoRampStep = 1f / (sr * 0.02f)
    // Flanger
    private val flBuf = Array(2) { FloatArray(2048) }
    private var flPos = 0
    private var lfo = 0.0
    /** How far the flanger or crusher is on, 0..1: it eases in and out over 10 ms, so its button never clicks. */
    private var ramp = 0f
    private val rampStep = 1f / (sr * 0.01f)
    /** [amount], gliding to where it was put. */
    private var amt = 0.5f
    private val glide = (1 - exp(-1.0 / (0.01 * sr))).toFloat()
    // Reverb (Schroeder: 4 combs + 2 allpasses per channel)
    private val combLens = intArrayOf(1557, 1617, 1491, 1422)
    private val apLens = intArrayOf(225, 556)
    private val combs = Array(2) { ch -> Array(4) { FloatArray(scaleLen(combLens[it] + ch * 23)) } }
    private val combIdx = Array(2) { IntArray(4) }
    private val combLp = Array(2) { FloatArray(4) }
    private val aps = Array(2) { ch -> Array(2) { FloatArray(scaleLen(apLens[it] + ch * 23)) } }
    private val apIdx = Array(2) { IntArray(2) }
    private var revTail = 0
    // Crush
    private val hold = FloatArray(2)
    private var holdCount = 0

    private fun scaleLen(n: Int) = (n * sr / 44100.0).toInt().coerceAtLeast(1)

    /** Nothing of what played so far is left in it. */
    fun clear() { hush(); flBuf.forEach { it.fill(0f) } }

    /** Whatever still rings stops. (The flanger keeps the last moments of the song, for when it's chosen.) */
    private fun hush() {
        echoBuf.forEach { it.fill(0f) }
        combs.forEach { c -> c.forEach { it.fill(0f) } }; aps.forEach { a -> a.forEach { it.fill(0f) } }
        combLp.forEach { it.fill(0f) }; revTail = 0
        ramp = 0f; echoRamp = 0f; holdCount = 0
    }

    private fun ease() { ramp = if (on) minOf(1f, ramp + rampStep) else maxOf(0f, ramp - rampStep) }

    /** Processes one interleaved stereo block in place. */
    fun process(buf: FloatArray, frames: Int) {
        if (type != FxType.FLANGER) for (i in 0 until frames) {
            flBuf[0][flPos] = buf[i * 2]; flBuf[1][flPos] = buf[i * 2 + 1]; flPos = (flPos + 1) % flBuf[0].size
        }
        when (type) {
            FxType.ECHO -> echo(buf, frames)
            FxType.FLANGER -> flanger(buf, frames)
            FxType.REVERB -> reverb(buf, frames)
            FxType.CRUSH -> if (on || ramp > 0) crush(buf, frames)
        }
    }

    private fun echo(buf: FloatArray, frames: Int) {
        val target = (beats * beatSeconds * sr).coerceIn(sr * 0.02, echoLen - 2.0)
        val input = if (on) 1f else 0f
        for (i in 0 until frames) {
            amt += (amount - amt) * glide
            val feedback = 0.35f + 0.4f * amt
            val wet = 0.4f + 0.6f * amt
            echoRamp = if (echoRamp < input) minOf(input, echoRamp + echoRampStep) else maxOf(input, echoRamp - echoRampStep)
            val echoIn = echoRamp * echoRamp * (3 - 2 * echoRamp)
            echoDelay += (target - echoDelay) * 0.0005
            var rp = echoPos - echoDelay
            if (rp < 0) rp += echoLen
            val r0 = rp.toInt(); val fr = (rp - r0).toFloat(); val r1 = (r0 + 1) % echoLen
            for (ch in 0..1) {
                val b = echoBuf[ch]
                val d = b[r0] + (b[r1] - b[r0]) * fr
                val x = buf[i * 2 + ch]
                b[echoPos] = x * echoIn + d * feedback
                buf[i * 2 + ch] = x + d * wet
            }
            echoPos = (echoPos + 1) % echoLen
        }
    }

    private fun flanger(buf: FloatArray, frames: Int) {
        val periodSec = (beats * 8 * beatSeconds).coerceIn(0.5, 16.0)
        val inc = 1.0 / (periodSec * sr)
        val n = flBuf[0].size
        for (i in 0 until frames) {
            ease()
            amt += (amount - amt) * glide
            val mix = (0.3f + 0.5f * amt) * ramp
            lfo += inc; if (lfo >= 1) lfo -= 1
            val delay = sr * (0.0008 + 0.0042 * (0.5 - 0.5 * cos(2 * PI * lfo)))
            var rp = flPos - delay
            if (rp < 0) rp += n
            val r0 = rp.toInt(); val fr = (rp - r0).toFloat(); val r1 = (r0 + 1) % n
            for (ch in 0..1) {
                val b = flBuf[ch]
                val d = b[r0] + (b[r1] - b[r0]) * fr
                val x = buf[i * 2 + ch]
                b[flPos] = x + d * 0.6f * ramp
                buf[i * 2 + ch] = x * (1 - mix * 0.5f) + d * mix
            }
            flPos = (flPos + 1) % n
        }
    }

    private fun reverb(buf: FloatArray, frames: Int) {
        if (on) revTail = sr * 4 else if (revTail <= 0) return
        revTail -= frames
        val input = if (on) 0.05f else 0f
        val damp = 0.3f
        for (i in 0 until frames) {
            amt += (amount - amt) * glide
            val feedback = 0.80f + 0.12f * amt
            val wet = 0.25f + 0.55f * amt
            for (ch in 0..1) {
                val x = buf[i * 2 + ch]
                var sum = 0f
                for (c in 0 until 4) {
                    val b = combs[ch][c]; val idx = combIdx[ch][c]
                    val y = b[idx]
                    combLp[ch][c] = y * (1 - damp) + combLp[ch][c] * damp
                    b[idx] = x * input + combLp[ch][c] * feedback
                    combIdx[ch][c] = if (idx + 1 == b.size) 0 else idx + 1
                    sum += y
                }
                for (a in 0 until 2) {
                    val b = aps[ch][a]; val idx = apIdx[ch][a]
                    val bo = b[idx]
                    b[idx] = sum + bo * 0.5f
                    sum = bo - sum
                    apIdx[ch][a] = if (idx + 1 == b.size) 0 else idx + 1
                }
                buf[i * 2 + ch] = x + sum * wet
            }
        }
    }

    private fun crush(buf: FloatArray, frames: Int) {
        val bits = 12 - (amount * 9).toInt()
        val levels = (1 shl bits).toFloat()
        val step = 1 + (amount * 14).toInt()
        for (i in 0 until frames) {
            if (holdCount <= 0) {
                hold[0] = (buf[i * 2] * levels).toInt() / levels
                hold[1] = (buf[i * 2 + 1] * levels).toInt() / levels
                holdCount = step
            }
            holdCount--
            ease()
            buf[i * 2] += (hold[0] - buf[i * 2]) * ramp; buf[i * 2 + 1] += (hold[1] - buf[i * 2 + 1]) * ramp
        }
    }
}

/**
 * Where the sound is cut and goes on with something else, it goes on from the last sample and leaves it
 * over [most] samples: no click, and whatever comes next is whole from its first moment.
 */
internal class Seam(private val most: Int) {
    /** This sample's sound, set by [next]. */
    var left = 0.0; private set
    var right = 0.0; private set
    private var offL = 0.0; private var offR = 0.0
    private var len = most; private var todo = 0
    private var cut = false

    /** The next sample doesn't go on from the last one. Smoothed over fewer samples ([over]) if the next cut comes soon. */
    fun cut(over: Int = most) { cut = true; len = over.coerceIn(1, most) }

    fun next(l: Double, r: Double) {
        if (cut) { cut = false; offL = left - l; offR = right - r; todo = len }
        left = l; right = r
        if (todo > 0) { val f = todo.toDouble() / len; left += offL * f; right += offR * f; todo-- }
    }

    /** A block of interleaved stereo, with a [cut] before it or not. */
    fun process(buf: FloatArray, frames: Int, cut: Boolean) {
        if (cut) cut()
        for (i in 0 until frames) { next(buf[i * 2].toDouble(), buf[i * 2 + 1].toDouble()); buf[i * 2] = left.toFloat(); buf[i * 2 + 1] = right.toFloat() }
    }

    fun clear() { left = 0.0; right = 0.0; todo = 0; cut = false }
}

/** Passes interleaved stereo on [frames] frames later. */
class DelayLine(private val frames: Int) {
    private val ring = FloatArray(frames * 2)
    private var at = 0

    fun clear() = ring.fill(0f)

    fun process(buf: FloatArray, n: Int) {
        if (frames == 0) return
        for (i in 0 until n * 2) {
            val v = ring[at]; ring[at] = buf[i]; buf[i] = v
            if (++at == ring.size) at = 0
        }
    }
}

/**
 * Keeps the finished mix from overloading when two songs, an instrument and effects add up. It hears
 * the sound [delay] frames before it's played, so the level has come down smoothly by the time a loud
 * peak is played; then it comes back up slowly. Quieter sound passes through unchanged.
 */
class Limiter(sr: Int) {
    /** How much later the sound comes out, in frames: 3 ms. */
    val delay = (sr * 0.003).toInt()
    private val line = DelayLine(delay)
    private val release = 1.0 - exp(-1.0 / (0.25 * sr))

    /** Frames that share one gain: each peak and the [delay] before it. */
    private val n = delay + 1
    /** The gains the last [n] frames need that are still the lowest from there on, lowest first, and when they came (a ring). */
    private val low = DoubleArray(n + 1); private val lowAt = LongArray(n + 1)
    private var first = 0; private var count = 0
    private var now = 0L
    private var gain = 1.0
    /** The last [n] gains and their sum: their average is what's used, so the gain moves in slopes, not in steps. */
    private val gains = DoubleArray(n) { 1.0 }
    private var at = 0
    private var sum = n.toDouble()
    private var used = DoubleArray(0)

    fun process(buf: FloatArray, frames: Int) {
        if (used.size < frames) used = DoubleArray(frames)
        for (i in 0 until frames) {
            val peak = maxOf(abs(buf[i * 2]), abs(buf[i * 2 + 1])).toDouble()
            val need = if (peak > CEILING) CEILING / peak else 1.0
            while (count > 0 && low[(first + count - 1) % low.size] >= need) count--
            val k = (first + count) % low.size; low[k] = need; lowAt[k] = now; count++
            if (lowAt[first] <= now - n) { first = (first + 1) % low.size; count-- }
            now++
            val least = low[first]
            if (least < gain) gain = least else gain += (least - gain) * release
            sum += gain - gains[at]; gains[at] = gain
            if (++at == n) at = 0
            used[i] = sum / n
        }
        line.process(buf, frames)
        for (i in 0 until frames) {
            val g = used[i]
            buf[i * 2] = (buf[i * 2] * g).toFloat(); buf[i * 2 + 1] = (buf[i * 2 + 1] * g).toFloat()
        }
    }

    companion object {
        /** The loudest it lets through: 1 dB below full, for what a phone or sound card adds between the samples. */
        const val CEILING = 0.891
    }
}

fun dbToGain(db: Double): Double = 10.0.pow(db / 20)
fun gainToDb(g: Double): Double = 20 * ln(g.coerceAtLeast(1e-9)) / ln(10.0)
