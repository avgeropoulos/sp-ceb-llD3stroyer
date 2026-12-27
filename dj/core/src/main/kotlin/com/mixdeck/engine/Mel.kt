package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.expm1
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.ln1p
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * What a song sounds like, 50 times a second, in [BANDS] bands from 30 Hz to 11 kHz spaced the way
 * the ear hears (a mel spectrogram, on a log scale). It's the input of the small networks that
 * hear beats, bars and singing ([SoundNet]), and matches the one they were trained on exactly:
 * 22.05 kHz mono, 1024-sample Hann window, 441-sample hop, slaney mel bands, log(1 + 1000·x).
 * Audio at other rates (YouTube's is often 48 kHz) is brought to 22.05 kHz first, so it looks the same.
 */
internal class Mel(sampleRate: Int) {
    /** Halve the rate while it stays above 22.05 kHz: nothing above 11 kHz is used anyway. */
    private val halvings = generateSequence(0) { it + 1 }.first { sampleRate.toDouble() / (2 shl it) < RATE * 0.999 }
    /** Then this many samples are left for each one at 22.05 kHz. */
    private val ratio = sampleRate.toDouble() / (1 shl halvings) / RATE
    private val n = 1024
    private val hop = RATE / FPS
    private val window = DoubleArray(n) { 0.5 - 0.5 * cos(2 * PI * it / n) }
    /** Loudness on the training scale: |X| / √1024. */
    private val scale = 1000.0 / 32
    private val bandStart = IntArray(BANDS)
    private val bandW: Array<FloatArray>
    private val fir = halfBand()

    init {
        // Triangles between BANDS + 2 points equally spaced in mel (slaney), peak 1.
        val lo = hzToMel(30.0); val hi = hzToMel(11000.0)
        val pts = DoubleArray(BANDS + 2) { melToHz(lo + (hi - lo) * it / (BANDS + 1)) }
        val binHz = RATE.toDouble() / n
        bandW = Array(BANDS) { b ->
            val a = pts[b]; val c = pts[b + 1]; val e = pts[b + 2]
            val k0 = max(0, floor(a / binHz).toInt()); val k1 = min(n / 2, floor(e / binHz).toInt() + 1)
            bandStart[b] = k0
            FloatArray(k1 - k0 + 1) { val f = (k0 + it) * binHz; max(0.0, min((f - a) / (c - a), (e - f) / (e - c))).toFloat() }
        }
    }

    /** The spectrogram of [pcm], one array over time per band. The song is read a few seconds at a time, so an hour-long mix fits in a phone's memory. */
    fun of(pcm: Pcm, progress: (Float) -> Unit = {}): Array<FloatArray> {
        val size = (pcm.frames shr halvings).let { if (resample == null) it else (it / ratio).toInt() }
        val frames = size / hop + 1
        val out = Array(BANDS) { FloatArray(frames) }
        Cores.split(frames, 256, progress) {
            val fft = RealFft(n)
            val buf = DoubleArray(n); val mag = DoubleArray(n / 2 + 1);
            { from, to ->
                val x = mono(pcm, max(0, from * hop - n / 2 - 2), min(size, (to - 1) * hop + n / 2 + 1))
                for (t in from until to) frame(x, size, t, fft, buf, mag, out)
            }
        }
        return out
    }

    /** Frame [t] of the spectrogram, into [out]. [x] is the part of the song around it, at 22.05 kHz, where it has [size] samples. */
    private fun frame(x: Piece, size: Int, t: Int, fft: RealFft, buf: DoubleArray, mag: DoubleArray, out: Array<FloatArray>) {
        // Centred on the frame's time; the edges are mirrored, like in training.
        val at = t * hop - n / 2
        if (at >= 0 && at + n <= size) { val i0 = at - x.from; for (i in 0 until n) buf[i] = x.x[i0 + i] * window[i] }
        else for (i in 0 until n) {
            var j = at + i
            if (j < 0) j = -j
            if (j >= size) j = 2 * size - 2 - j
            buf[i] = x[j] * window[i]
        }
        fft.magnitude(buf, mag)
        for (b in 0 until BANDS) {
            val w = bandW[b]; val k = bandStart[b]
            var s = 0.0
            for (i in w.indices) if (k + i < mag.size) s += w[i] * mag[k + i]
            out[b][t] = ln1p(s * scale).toFloat()
        }
    }

    /** Part of the song at one rate: its samples from [from] on. Before and after the song there's silence. */
    private class Piece(val from: Int, val x: FloatArray) {
        operator fun get(i: Int) = if (i - from in x.indices) x[i - from] else 0f
    }

    /** Samples [a] until [b] of [pcm] in mono at 22.05 kHz. */
    private fun mono(pcm: Pcm, a: Int, b: Int): Piece {
        val h = resample ?: return halved(pcm, halvings, a, b)
        // A windowed sinc at each new sample's place, from a table of [PHASES] places.
        val taps = h[0].size; val half = taps / 2
        val src = halved(pcm, halvings, max(0, (a * ratio).toInt() - half), min(pcm.frames shr halvings, (b * ratio).toInt() + half + 2))
        return Piece(a, FloatArray(b - a) { i ->
            val at = (a + i) * ratio
            var k = at.toInt(); var p = ((at - k) * PHASES).roundToInt()
            if (p == PHASES) { k++; p = 0 }
            val w = h[p]; val from = k - half + 1; val f = from - src.from
            var s = 0f
            if (f >= 0 && f + taps <= src.x.size) for (j in 0 until taps) s += w[j] * src.x[f + j]
            else for (j in 0 until taps) s += w[j] * src[from + j]
            s
        })
    }

    /** Samples [a] until [b] of [pcm] in mono, after halving the rate [times] times (low-passed before each). */
    private fun halved(pcm: Pcm, times: Int, a: Int, b: Int): Piece {
        if (times == 0) return Piece(a, FloatArray(b - a) { (pcm.left(a + it) + pcm.right(a + it)) * 0.5f })
        val h = fir; val half = h.size / 2
        val src = halved(pcm, times - 1, max(0, 2 * a - half), min(pcm.frames shr (times - 1), 2 * b + half))
        return Piece(a, FloatArray(b - a) { i ->
            // Every other tap of a half-band filter is zero (except the middle one).
            val c = (a + i) * 2; val f = c - src.from
            var s = h[half] * src[c]
            var k = 1
            if (f >= half && f + half < src.x.size) while (k <= half) { s += h[half + k] * (src.x[f - k] + src.x[f + k]); k += 2 }
            else while (k <= half) { s += h[half + k] * (src[c - k] + src[c + k]); k += 2 }
            s
        })
    }

    /** The weights that make one sample out of [ratio], for [PHASES] places between two samples; null when the rate is right as it is. */
    private val resample: Array<FloatArray>? = if (abs(ratio - 1) < 0.001) null else {
        val cut = min(1.0, 1 / ratio) * 0.95
        val half = ceil(12 / cut).toInt()
        Array(PHASES) { p ->
            val h = DoubleArray(half * 2) { i ->
                val d = i - half + 1 - p.toDouble() / PHASES
                val a = PI * d * cut
                (if (abs(a) < 1e-9) 1.0 else sin(a) / a) * (0.5 + 0.5 * cos(PI * (d / half).coerceIn(-1.0, 1.0)))
            }
            val sum = h.sum()
            FloatArray(h.size) { (h[it] / sum).toFloat() }
        }
    }

    companion object {
        /** The loudness (a share of full scale) behind a value [x] of the spectrogram. */
        fun amplitude(x: Float): Double = expm1(x.toDouble()) / 1000

        const val BANDS = 128
        /** Frames per second. */
        const val FPS = 50
        private const val RATE = 22_050
        private const val PHASES = 512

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
