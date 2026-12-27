package com.mixdeck.engine

import java.io.DataInputStream
import java.io.InputStream
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min

/**
 * A small neural network that listens to a song's spectrogram ([Mel]) and says, for every moment,
 * how likely something is (a beat, the first beat of a bar, singing, drums). It's a chain of
 * [Layer]s: optionally small filters over neighbouring bands and moments ([Grid]), then
 * convolutions over time that look twice as far with every layer, so the last ones hear whole
 * phrases.
 *
 * The weights are a small file shipped with the app (see [load]). [run] is plain arithmetic over
 * arrays, laid out so the JVM and Android vectorise it. It keeps no state: use it from any thread.
 */
internal class SoundNet private constructor(private val bands: Int, private val front: List<Grid>, private val stem: Layer, private val blocks: List<Layer>, private val head: Layer) {
    /** A convolution over time: weights by output, input and tap, a bias per output, taps [dilation] apart. */
    private class Layer(val inputs: Int, val outputs: Int, val taps: Int, val dilation: Int, val w: FloatArray, val bias: FloatArray)

    /**
     * A layer of small filters moved over bands and time, [bandStep] bands and [timeStep] moments at
     * a step. Weights by output, input, band and tap. Its results are laid out output by output,
     * band by band, which is how the next layer takes them.
     */
    private class Grid(val inputs: Int, val outputs: Int, val bandTaps: Int, val taps: Int, val bandStep: Int, val timeStep: Int, val w: FloatArray, val bias: FloatArray)

    /** How many things it tells apart. */
    val outputs get() = head.outputs

    /** Frames of the spectrogram for each answer. */
    private val step = front.fold(1) { a, g -> a * g.timeStep }

    /** Answers per second. */
    val rate get() = Mel.FPS.toDouble() / step

    /** How far it looks to each side, in moments of its answers. */
    private val reach = stem.taps / 2 + blocks.sumOf { it.taps / 2 * it.dilation } + front.size + 1
    /** That of the first layers alone. */
    private val near = stem.taps / 2 + front.sumOf { it.taps / 2 } + 1

    /** The likelihood (0..1) of each output for every moment ([rate] a second) of [mel] (one array over time per band). */
    fun run(mel: Array<FloatArray>, progress: (Float) -> Unit = {}): Array<FloatArray> {
        val whole = if (front.isEmpty()) pooled(mel, 0, mel[0].size) else null
        val total = mel[0].size / step
        val out = Array(outputs) { FloatArray(total) }
        // Long songs go through in pieces that overlap by what the network looks at, so memory stays small.
        val margin = min(reach, MAX_REACH)
        var at = 0
        while (at < total) {
            val end = min(total, at + PIECE)
            val from = max(0, at - margin); val to = min(total, end + margin)
            // (The answers' last frames may be left over: only the song's own end sees them.)
            val first = max(0, from - near); val last = if (to + near >= total) mel[0].size else (to + near) * step
            val x = whole ?: front.fold(pooled(mel, first * step, last)) { a, g -> grid(g, a) }
            val skip = if (whole != null) 0 else first
            val y = piece(x, from - skip, to - skip) { progress((at + (end - at) * it) / total) }
            for (o in y.indices) for (t in at until end) out[o][t] = (1 / (1 + exp(-y[o][t - from].toDouble()))).toFloat()
            at = end
        }
        progress(1f)
        return out
    }

    /** Frames [from] until [to], with neighbouring bands averaged down to the [bands] the network was trained on. */
    private fun pooled(mel: Array<FloatArray>, from: Int, to: Int): Array<FloatArray> {
        val g = mel.size / bands
        if (g <= 1 && from == 0 && to == mel[0].size) return mel
        return Array(bands) { b -> FloatArray(to - from) { t -> var s = 0f; for (k in 0 until g) s += mel[b * g + k][from + t]; s / g } }
    }

    /** One [Grid] layer over [x] (inputs × bands arrays over time); outside the picture counts as 0. */
    private fun grid(g: Grid, x: Array<FloatArray>): Array<FloatArray> {
        val bands = x.size / g.inputs; val n = x[0].size
        val outBands = (bands + g.bandStep - 1) / g.bandStep
        val outN = n / g.timeStep
        val out = Array(g.outputs * outBands) { FloatArray(outN) }
        Cores.split(out.size, max(1, out.size / 16)) {
            val sum = FloatArray(n);
            { from, to ->
                for (k in from until to) {
                    val o = k / outBands; val b0 = k % outBands * g.bandStep - g.bandTaps / 2
                    sum.fill(g.bias[o])
                    for (i in 0 until g.inputs) for (f in 0 until g.bandTaps) {
                        val band = b0 + f
                        if (band < 0 || band >= bands) continue
                        val src = x[i * bands + band]
                        for (tap in 0 until g.taps) {
                            val s = tap - g.taps / 2
                            add1(sum, src, g.w[((o * g.inputs + i) * g.bandTaps + f) * g.taps + tap], s, max(0, -s), min(n, n - s))
                        }
                    }
                    val y = out[k]
                    for (t in 0 until outN) y[t] = max(0f, sum[t * g.timeStep])
                }
            }
        }
        return out
    }

    private fun piece(x: Array<FloatArray>, from: Int, to: Int, progress: (Float) -> Unit): Array<FloatArray> {
        val n = to - from
        val h = Array(stem.outputs) { FloatArray(n) }
        conv(stem, x, from, h, n)
        for (a in h) for (t in a.indices) if (a[t] < 0f) a[t] = 0f
        val y = Array(stem.outputs) { FloatArray(n) }
        for ((i, b) in blocks.withIndex()) {
            conv(b, h, 0, y, n)
            for (c in h.indices) { val a = h[c]; val r = y[c]; for (t in 0 until n) a[t] += if (r[t] > 0f) r[t] else 0f }
            progress((i + 1f) / blocks.size)
        }
        val o = Array(head.outputs) { FloatArray(n) }
        conv(head, h, 0, o, n)
        return o
    }

    /** out = conv(x) for [n] moments; x starts at moment [off]. Moments outside x count as silence. */
    private fun conv(l: Layer, x: Array<FloatArray>, off: Int, out: Array<FloatArray>, n: Int) {
        // Not worth sharing when it's little work.
        val piece = if (n.toLong() * l.inputs * l.outputs * l.taps < 4_000_000) l.outputs else max(1, l.outputs / 8)
        Cores.split(l.outputs, piece) { { from, to -> for (o in from until to) convOne(l, x, off, out, n, o) } }
    }

    /** Output [o] of [conv]. */
    private fun convOne(l: Layer, x: Array<FloatArray>, off: Int, out: Array<FloatArray>, n: Int, o: Int) {
        val size = x[0].size
        val y = out[o]
        y.fill(l.bias[o], 0, n)
        for (tap in 0 until l.taps) {
            val shift = (tap - l.taps / 2) * l.dilation + off
            val lo = max(0, -shift); val hi = min(n, size - shift)
            if (hi <= lo) continue
            // Four inputs at a time: fewer trips through y.
            var i = 0
            while (i + 4 <= l.inputs) {
                val k = (o * l.inputs + i) * l.taps + tap
                add4(y, x[i], x[i + 1], x[i + 2], x[i + 3], l.w[k], l.w[k + l.taps], l.w[k + 2 * l.taps], l.w[k + 3 * l.taps], shift, lo, hi)
                i += 4
            }
            while (i < l.inputs) { add1(y, x[i], l.w[(o * l.inputs + i) * l.taps + tap], shift, lo, hi); i++ }
        }
    }

    private fun add4(y: FloatArray, a: FloatArray, b: FloatArray, c: FloatArray, d: FloatArray, wa: Float, wb: Float, wc: Float, wd: Float, s: Int, lo: Int, hi: Int) {
        for (t in lo until hi) y[t] += wa * a[t + s] + wb * b[t + s] + wc * c[t + s] + wd * d[t + s]
    }

    private fun add1(y: FloatArray, a: FloatArray, w: Float, s: Int, lo: Int, hi: Int) { for (t in lo until hi) y[t] += w * a[t + s] }

    companion object {
        /** Moments worked on at once (4 minutes at 50 a second), and the most context taken on each side. */
        private const val PIECE = 12_000
        private const val MAX_REACH = 2_200
        private const val MAGIC = 0x4D584E32

        /**
         * Reads a network: "MXN2", the number of bands it takes, of [Grid] layers and of all layers, then per layer its
         * sizes (inputs, outputs, taps, dilation; for a [Grid] inputs, outputs, band taps, taps, band
         * step, time step), the largest weight of each output (float) with its weights as 16-bit
         * fractions of it, and the biases (floats).
         */
        fun load(input: InputStream): SoundNet = DataInputStream(input.buffered()).use { d ->
            require(d.readInt() == MAGIC) { "not a network file" }
            val bands = d.readInt(); val grids = d.readInt(); val layers = d.readInt()
            fun weights(outputs: Int, each: Int) = FloatArray(outputs * each).also { w ->
                for (c in 0 until outputs) {
                    val m = d.readFloat() / 32767f
                    for (j in 0 until each) w[c * each + j] = d.readShort() * m
                }
            }
            fun floats(n: Int) = FloatArray(n) { d.readFloat() }
            val front = List(grids) {
                val s = IntArray(6) { d.readInt() }
                Grid(s[0], s[1], s[2], s[3], s[4], s[5], weights(s[1], s[0] * s[2] * s[3]), floats(s[1]))
            }
            val rest = List(layers - grids) {
                val s = IntArray(4) { d.readInt() }
                Layer(s[0], s[1], s[2], s[3], weights(s[1], s[0] * s[2]), floats(s[1]))
            }
            SoundNet(bands, front, rest.first(), rest.subList(1, rest.size - 1), rest.last())
        }

        /** The network shipped as resource [name]. */
        fun resource(name: String): SoundNet =
            load(SoundNet::class.java.getResourceAsStream("/mixdeck/$name") ?: error("missing /mixdeck/$name"))
    }
}
