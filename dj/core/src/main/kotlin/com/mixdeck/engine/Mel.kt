package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.expm1
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.ln1p
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * What a song sounds like, 50 times a second, in [BANDS] bands from 30 Hz to 11 kHz spaced the way
 * the ear hears (a mel spectrogram, on a log scale). It's the input of the small networks that
 * hear beats, bars and singing ([SoundNet]), and matches the one they were trained on exactly:
 * 22.05 kHz mono, 1024-sample Hann window, 441-sample hop, slaney mel bands, log(1 + 1000·x).
 * Audio at other rates keeps the same frame rate and bands.
 */
internal class Mel(sampleRate: Int) {
    /** Halve the rate until it's near 22 kHz: everything above 11 kHz is left out anyway. */
    val decimate = generateSequence(1) { it * 2 }.first { sampleRate / it <= 26_000 }
    private val rate = sampleRate.toDouble() / decimate
    /** The window: the power of two nearest 46 ms. */
    private val n = generateSequence(64) { it * 2 }.first { it * 1.41 >= 1024 * rate / 22050 }
    private val hop = rate / FPS
    private val window = DoubleArray(n) { 0.5 - 0.5 * cos(2 * PI * it / n) }
    /** Loudness on the training scale: |X| / √1024 at 22.05 kHz, whatever the window's length here. */
    private val scale = 1000.0 * 1024 / n / 32
    private val fft = RealFft(n)
    private val bandStart = IntArray(BANDS)
    private val bandW: Array<FloatArray>
    private val fir = halfBand()

    init {
        // Triangles between BANDS + 2 points equally spaced in mel (slaney), peak 1.
        val lo = hzToMel(30.0); val hi = hzToMel(min(11000.0, rate / 2))
        val pts = DoubleArray(BANDS + 2) { melToHz(lo + (hi - lo) * it / (BANDS + 1)) }
        val binHz = rate / n
        bandW = Array(BANDS) { b ->
            val a = pts[b]; val c = pts[b + 1]; val e = pts[b + 2]
            val k0 = max(0, floor(a / binHz).toInt()); val k1 = min(n / 2, floor(e / binHz).toInt() + 1)
            bandStart[b] = k0
            FloatArray(k1 - k0 + 1) { val f = (k0 + it) * binHz; max(0.0, min((f - a) / (c - a), (e - f) / (e - c))).toFloat() }
        }
    }

    /** The spectrogram of [pcm] (or its frames [from] until [to] at 50 a second), one array over time per band. */
    fun of(pcm: Pcm, progress: (Float) -> Unit = {}): Array<FloatArray> {
        val x = mono(pcm)
        val frames = (x.size / hop).toInt() + 1
        val out = Array(BANDS) { FloatArray(frames) }
        val buf = DoubleArray(n); val mag = DoubleArray(n / 2 + 1)
        for (t in 0 until frames) {
            // Centred on the frame's time; the edges are mirrored, like in training.
            val at = Math.round(t * hop).toInt() - n / 2
            if (at >= 0 && at + n <= x.size) for (i in 0 until n) buf[i] = x[at + i] * window[i]
            else for (i in 0 until n) {
                var j = at + i
                if (j < 0) j = -j
                if (j >= x.size) j = 2 * x.size - 2 - j
                buf[i] = if (j in x.indices) x[j] * window[i] else 0.0
            }
            fft.magnitude(buf, mag)
            for (b in 0 until BANDS) {
                val w = bandW[b]; val k = bandStart[b]
                var s = 0.0
                for (i in w.indices) if (k + i < mag.size) s += w[i] * mag[k + i]
                out[b][t] = ln1p(s * scale).toFloat()
            }
            if (t and 0xFF == 0) progress(t.toFloat() / frames)
        }
        return out
    }

    /** Mono at [rate], low-passed before each halving. */
    private fun mono(pcm: Pcm): FloatArray {
        var x = FloatArray(pcm.frames) { (pcm.left(it) + pcm.right(it)) * 0.5f }
        var d = decimate
        while (d > 1) {
            val h = fir; val half = h.size / 2
            val src = x
            x = FloatArray(src.size / 2) { i ->
                val c = i * 2
                // Every other tap of a half-band filter is zero (except the middle one).
                var s = h[half] * src[c]
                var k = 1
                while (k <= half) {
                    val a = if (c - k >= 0) src[c - k] else 0f
                    val b = if (c + k < src.size) src[c + k] else 0f
                    s += h[half + k] * (a + b)
                    k += 2
                }
                s
            }
            d /= 2
        }
        return x
    }

    companion object {
        /** The loudness (a share of full scale) behind a value [x] of the spectrogram. */
        fun amplitude(x: Float): Double = expm1(x.toDouble()) / 1000

        const val BANDS = 128
        /** Frames per second. */
        const val FPS = 50

        private fun halfBand(): FloatArray {
            val half = 31
            var sum = 0.0
            val h = DoubleArray(half * 2 + 1) { i ->
                val k = i - half
                val sinc = if (k == 0) 0.5 else if (k % 2 == 0) 0.0 else sin(PI * k / 2) / (PI * k)
                val w = 0.42 + 0.5 * cos(PI * k / (half + 1)) + 0.08 * cos(2 * PI * k / (half + 1))
                (sinc * w).also { sum += it }
            }
            return FloatArray(h.size) { (h[it] / sum).toFloat() }
        }

        private const val LIN = 200.0 / 3
        private const val BREAK_MEL = 1000.0 / LIN
        private val LOG_STEP = ln(6.4) / 27
        private fun hzToMel(f: Double) = if (f < 1000) f / LIN else BREAK_MEL + ln(f / 1000) / LOG_STEP
        private fun melToHz(m: Double) = if (m < BREAK_MEL) m * LIN else 1000 * exp(LOG_STEP * (m - BREAK_MEL))
    }
}

/** FFT of a real block (through a half-size complex one). Not thread-safe: one per thread. */
internal class RealFft(val n: Int) {
    private val half = n / 2
    private val cosT = DoubleArray(half / 2) { cos(2 * PI * it / half) }
    private val sinT = DoubleArray(half / 2) { sin(2 * PI * it / half) }
    private val wc = DoubleArray(half + 1) { cos(2 * PI * it / n) }
    private val ws = DoubleArray(half + 1) { sin(2 * PI * it / n) }
    private val rev = IntArray(half).also { r ->
        val bits = Integer.numberOfTrailingZeros(half)
        for (i in 0 until half) r[i] = Integer.reverse(i) ushr (32 - bits)
    }
    private val re = DoubleArray(half); private val im = DoubleArray(half)

    /** |X[k]| of [x] for k = 0..n/2, into [out]. */
    fun magnitude(x: DoubleArray, out: DoubleArray) {
        for (m in 0 until half) { val r = rev[m]; re[r] = x[2 * m]; im[r] = x[2 * m + 1] }
        var len = 2
        while (len <= half) {
            val hl = len / 2; val step = half / len
            var i = 0
            while (i < half) {
                var k = 0
                for (j in i until i + hl) {
                    val c = cosT[k]; val s = sinT[k]
                    val ur = re[j + hl]; val ui = im[j + hl]
                    val tr = ur * c + ui * s; val ti = ui * c - ur * s
                    re[j + hl] = re[j] - tr; im[j + hl] = im[j] - ti
                    re[j] += tr; im[j] += ti
                    k += step
                }
                i += len
            }
            len *= 2
        }
        for (k in 0..half) {
            val a = re[k % half]; val b = im[k % half]
            val c = re[(half - k) % half]; val d = im[(half - k) % half]
            val xr = 0.5 * ((a + c) + wc[k] * (b + d) - ws[k] * (a - c))
            val xi = 0.5 * ((b - d) - wc[k] * (a - c) - ws[k] * (b + d))
            out[k] = sqrt(xr * xr + xi * xi)
        }
    }
}
