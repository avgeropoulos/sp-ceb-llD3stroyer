package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.tan

/**
 * How loud a recording sounds, the way radio and streaming services measure it (ITU-R BS.1770, in LUFS):
 * through a filter that hears like an ear, in blocks of 0.4 s, leaving out silence and whatever is far
 * quieter than the rest. So the main parts of two songs come out equally loud: a long quiet outro doesn't
 * make a song come in too loud, and neither does a thin bass.
 */
object Loudness {
    /** What silence measures. */
    const val SILENT = -70.0

    /** The golden ratio: its multiples never fall into a pattern. */
    private const val GOLDEN = 0.6180339887498949

    fun lufs(pcm: Pcm): Double {
        val sr = pcm.sampleRate.toDouble(); val n = pcm.frames
        val block = min((0.4 * sr).toInt(), n)
        if (block <= 0) return SILENT
        // A block every 0.7 s says as much as the whole song (within 0.1 dB); of a mix of hours, 600 will do.
        // They're spread unevenly: in step with the beat (at 85.7 BPM) each would hear the same part of it.
        val step = max(0.7 * sr, n / 600.0)
        val warm = (0.05 * sr).toInt()
        val left = Ear(sr); val right = Ear(sr)
        val power = DoubleArray(1 + ((n - block) / step).toInt()) { k ->
            val from = min(n - block, ((k + k * GOLDEN % 1) * step).toInt())
            left.clear(); right.clear()
            for (i in max(0, from - warm) until from) { left.hear(pcm.left(i)); right.hear(pcm.right(i)) }
            var sum = 0.0
            for (i in from until from + block) {
                val l = left.hear(pcm.left(i)); val r = right.hear(pcm.right(i))
                sum += l * l + r * r
            }
            sum / block
        }
        val silence = 10.0.pow((SILENT + 0.691) / 10)
        val all = power.filter { it > silence }
        if (all.isEmpty()) return SILENT
        // (Never empty: the loudest block is above a tenth of the average.)
        val gate = max(silence, all.average() / 10)
        return -0.691 + 10 * log10(all.filter { it > gate }.average())
    }

    /** The standard's filter for one channel: a shelf that lifts the highs by 4 dB, then a cut of the lowest bass. */
    private class Ear(sr: Double) {
        private val b0: Double; private val b1: Double; private val b2: Double; private val a1: Double; private val a2: Double
        private val c1: Double; private val c2: Double
        private var s1 = 0.0; private var s2 = 0.0; private var t1 = 0.0; private var t2 = 0.0

        init {
            var k = tan(PI * 1681.974450955533 / sr); var q = 0.7071752369554196
            val high = 10.0.pow(3.999843853973347 / 20); val mid = high.pow(0.4996667741545416)
            var a0 = 1 + k / q + k * k
            b0 = (high + mid * k / q + k * k) / a0; b1 = 2 * (k * k - high) / a0; b2 = (high - mid * k / q + k * k) / a0
            a1 = 2 * (k * k - 1) / a0; a2 = (1 - k / q + k * k) / a0
            k = tan(PI * 38.13547087602444 / sr); q = 0.5003270373238773
            a0 = 1 + k / q + k * k
            c1 = 2 * (k * k - 1) / a0; c2 = (1 - k / q + k * k) / a0
        }

        fun clear() { s1 = 0.0; s2 = 0.0; t1 = 0.0; t2 = 0.0 }

        fun hear(x: Float): Double {
            val y = b0 * x + s1
            s1 = b1 * x - a1 * y + s2; s2 = b2 * x - a2 * y
            val z = y + t1
            t1 = -2 * y - c1 * z + t2; t2 = y - c2 * z
            return z
        }
    }
}
