package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * What the app needs to know about a track before it is mixed: its tempo, where the beats
 * are, and a coloured waveform (bass in one colour, highs in another, like DJ software).
 *
 * The beat grid counts beats from beat 0 at [firstBeatSec], the first beat of a bar: bars start at
 * multiples of 4. Most songs keep one tempo, so [bpm] says it all. When a band speeds up and slows
 * down, [beats] lists where every beat really is. [beatAt], [secOf] and [bpmAt] work for both.
 */
class TrackAnalysis(
    /** Beats per minute at normal speed (the average when it moves), or 0 when no steady beat was found. */
    val bpm: Double,
    /** Where the grid's beat 0 is, in seconds from the start: the first beat of a bar. */
    val firstBeatSec: Double,
    /** Waveform bins per second of audio. */
    val binsPerSecond: Int,
    /** Peak level per bin, 0..1. */
    val peak: FloatArray,
    /** Share of the bin's energy that is bass, 0..1 (used to colour the waveform). */
    val bass: FloatArray,
    /** Share of the bin's energy that is treble, 0..1. */
    val treble: FloatArray,
    /** The song's key at normal speed, if known. */
    val key: MusicalKey? = null,
    val keyConfidence: Float = 0f,
    /** Where every beat is, in seconds, when the tempo moves (a live band); null = a steady grid. */
    val beats: DoubleArray? = null,
    /** Which of [beats] is the grid's beat 0. */
    val beatZero: Int = 0,
    /** What happens where in the song, or null when it isn't known (no steady beat, an older analysis). */
    val map: SongMap? = null,
) {
    init {
        if (beats != null) require(beats.size >= 2 && beatZero in beats.indices) { "a moving grid needs its beats" }
    }

    /**
     * The same song with its tempo corrected to [newBpm] (e.g. doubled) and beat 0 at
     * [newFirstBeatSec]. A moving grid keeps following the band: doubling adds the beats between,
     * halving keeps every other one, and a new beat 0 moves the whole grid there.
     */
    fun withBpm(newBpm: Double, newFirstBeatSec: Double = firstBeatSec): TrackAnalysis {
        val moved = beats?.let { regrid(it, newBpm, newFirstBeatSec) }
        // The song's parts are counted in the old grid's bars, so they only hold for the same grid.
        val same = newBpm == bpm && newFirstBeatSec == firstBeatSec
        return TrackAnalysis(newBpm, newFirstBeatSec, binsPerSecond, peak, bass, treble, key, keyConfidence,
            moved?.first, moved?.second ?: 0, if (same) map else null)
    }

    private fun regrid(old: DoubleArray, newBpm: Double, newFirst: Double): Pair<DoubleArray, Int>? {
        if (bpm <= 0 || newBpm <= 0) return null
        val r = newBpm / bpm
        val (b, zero) = when {
            abs(r - 1) < 0.02 -> old to beatZero
            abs(r - 2) < 0.04 -> DoubleArray(old.size * 2 - 1) { if (it % 2 == 0) old[it / 2] else (old[it / 2] + old[it / 2 + 1]) / 2 } to beatZero * 2
            abs(r - 0.5) < 0.01 -> {
                val off = beatZero % 2
                DoubleArray((old.size - off + 1) / 2) { old[off + it * 2] } to beatZero / 2
            }
            else -> return null // another tempo altogether: a steady grid
        }
        if (b.size < 2) return null
        val near = b.indices.minByOrNull { abs(b[it] - newFirst) } ?: zero
        val at = if (newFirst == firstBeatSec) zero else near
        val shift = newFirst - b[at]
        return DoubleArray(b.size) { b[it] + shift } to at
    }

    fun withKey(newKey: MusicalKey?, confidence: Float) =
        TrackAnalysis(bpm, firstBeatSec, binsPerSecond, peak, bass, treble, newKey, confidence, beats, beatZero, map)

    /** Where [sec] is on the grid, in beats from beat 0 (2.5 = halfway through the third beat). 0 without a beat. */
    fun beatAt(sec: Double): Double {
        if (bpm <= 0) return 0.0
        val b = beats ?: return (sec - firstBeatSec) * bpm / 60
        val i = b.binarySearch(sec).let { if (it >= 0) it else -it - 2 }.coerceIn(0, b.size - 2)
        return i - beatZero + (sec - b[i]) / (b[i + 1] - b[i])
    }

    /** Where beat [beat] of the grid is, in seconds (the other way round from [beatAt]). */
    fun secOf(beat: Double): Double {
        if (bpm <= 0) return 0.0
        val b = beats ?: return firstBeatSec + beat * 60 / bpm
        val x = beat + beatZero
        val i = floor(x).toInt().coerceIn(0, b.size - 2)
        return b[i] + (x - i) * (b[i + 1] - b[i])
    }

    /** The tempo around [sec]: [bpm] on a steady grid, else the average over the few beats there. */
    fun bpmAt(sec: Double): Double {
        if (bpm <= 0) return 0.0
        val b = beats ?: return bpm
        val i = (beatAt(sec) + beatZero).toInt()
        val lo = (i - LOCAL_BEATS / 2).coerceIn(0, maxOf(0, b.size - 1 - LOCAL_BEATS))
        val hi = minOf(b.size - 1, lo + LOCAL_BEATS)
        return 60.0 * (hi - lo) / (b[hi] - b[lo])
    }

    /**
     * Where a freshly loaded song is cued, in seconds: the last bar line (every 4th beat from the
     * grid anchor, the waveform's long ticks) at or just before the first real sound, so ▶ starts
     * on a downbeat without a long silent intro. "Real sound" is the first waveform bin at 15% of
     * the song's loud level (its 90th-percentile peak). With no such bar, the first beat of the
     * grid; with no beat, the very start.
     */
    fun startCueSec(): Double {
        if (bpm <= 0) return 0.0
        // The first beat of the grid in the file.
        val firstBeat = secOf(ceil(beatAt(0.0) - 1e-6))
        if (peak.isEmpty() || binsPerSecond <= 0) return firstBeat
        val p90 = percentile(peak, 0.9)
        if (p90 <= 0f) return firstBeat
        val threshold = 0.15f * p90
        val first = peak.indexOfFirst { it >= threshold }
        if (first < 0) return firstBeat
        // A bin starts a few ms before the sound in it, and the grid can sit a little late: a bar
        // line up to 50 ms after the first sound still counts as "where the sound starts".
        val s = first.toDouble() / binsPerSecond + 0.05
        val cue = secOf(floor(beatAt(s) / 4) * 4)
        return if (cue >= 0) cue else firstBeat
    }

    private companion object {
        /** A moving grid's tempo is averaged over this many beats, so it glides instead of jumping at each beat. */
        const val LOCAL_BEATS = 8

        /** The [q] quantile of values in 0..1, from a histogram (fast enough to run under the mixer lock). */
        fun percentile(v: FloatArray, q: Double): Float {
            val buckets = IntArray(1024)
            for (x in v) buckets[(x.coerceIn(0f, 1f) * 1023).toInt()]++
            val want = (v.size * q).toLong()
            var seen = 0L
            for (k in buckets.indices) {
                seen += buckets[k]
                if (seen > want) return k / 1023f
            }
            return 1f
        }
    }
}

object Analyzer {
    const val BINS_PER_SECOND = 150
    private const val ENV_RATE = 100 // onset envelope frames per second

    /**
     * Finds [pcm]'s tempo, beats, bars and song map, and its waveform. With [fixed], the user put the
     * tempo and beat 0 right by hand: they're kept, and everything else is found around them.
     */
    fun analyze(pcm: Pcm, fixed: TrackAnalysis? = null, progress: (Float) -> Unit = {}): TrackAnalysis {
        val sr = pcm.sampleRate
        val binLen = max(1, sr / BINS_PER_SECOND)
        val bins = (pcm.frames + binLen - 1) / binLen
        val peak = FloatArray(bins); val bass = FloatArray(bins); val treble = FloatArray(bins)

        val hop = max(1, sr / ENV_RATE)
        val hops = pcm.frames / hop
        val envLow = DoubleArray(hops); val envMid = DoubleArray(hops); val envHigh = DoubleArray(hops)

        val lp = Biquad().apply { lowPass(sr, 180.0, 0.707) }
        val hp = Biquad().apply { highPass(sr, 2500.0, 0.707) }
        var bLow = 0.0; var bHigh = 0.0; var bAll = 0.0; var bPeak = 0f
        var hLow = 0.0; var hHigh = 0.0; var hAll = 0.0
        for (i in 0 until pcm.frames) {
            val x = (pcm.left(i) + pcm.right(i)) * 0.5
            val lo = lp.process(x, 0)
            val hi = hp.process(x, 0)
            val ax = abs(x).toFloat()
            if (ax > bPeak) bPeak = ax
            bLow += lo * lo; bHigh += hi * hi; bAll += x * x
            hLow += lo * lo; hHigh += hi * hi; hAll += x * x
            if ((i + 1) % binLen == 0 || i == pcm.frames - 1) {
                val b = i / binLen
                peak[b] = bPeak.coerceAtMost(1f)
                val tot = bAll + 1e-12
                bass[b] = (bLow / tot).toFloat().coerceIn(0f, 1f)
                treble[b] = (bHigh / tot * 4).toFloat().coerceIn(0f, 1f)
                bLow = 0.0; bHigh = 0.0; bAll = 0.0; bPeak = 0f
            }
            if ((i + 1) % hop == 0) {
                val h = i / hop
                if (h < hops) {
                    envLow[h] = hLow; envHigh[h] = hHigh; envMid[h] = max(0.0, hAll - hLow - hHigh)
                }
                hLow = 0.0; hHigh = 0.0; hAll = 0.0
            }
            if (i and 0xFFFF == 0) progress(i.toFloat() / pcm.frames * 0.8f)
        }

        if (fixed != null) { progress(1f); return TrackAnalysis(fixed.bpm, fixed.firstBeatSec, BINS_PER_SECOND, peak, bass, treble, beats = fixed.beats, beatZero = fixed.beatZero) }
        val onset = onsetEnvelope(envLow, envMid, envHigh)
        val (bpm, phaseHops) = detectTempo(onset)
        progress(1f)
        val firstBeat = if (bpm > 0) phaseHops * hop / sr.toDouble() else 0.0
        return TrackAnalysis(bpm, firstBeat, BINS_PER_SECOND, peak, bass, treble)
    }

    /** Spectral-flux style onset strength from three band energies. */
    internal fun onsetEnvelope(low: DoubleArray, mid: DoubleArray, high: DoubleArray): DoubleArray {
        val n = low.size
        val out = DoubleArray(n)
        fun flux(e: DoubleArray, i: Int, w: Double): Double {
            val a = ln(1 + 1000 * e[i]); val b = ln(1 + 1000 * e[i - 1])
            return max(0.0, a - b) * w
        }
        for (i in 1 until n) out[i] = flux(low, i, 1.4) + flux(mid, i, 0.8) + flux(high, i, 1.0)
        // Remove the slowly moving average so loud and quiet sections count the same.
        val win = 50
        val res = DoubleArray(n)
        var sum = 0.0
        for (i in 0 until n) {
            sum += out[i]
            if (i >= win) sum -= out[i - win]
            val mean = sum / minOf(i + 1, win)
            res[i] = max(0.0, out[i] - mean)
        }
        return res
    }

    /**
     * Finds the tempo and beat phase of an onset envelope sampled at [ENV_RATE] Hz.
     * Returns (bpm, phase in envelope frames), or (0, 0) if there is no clear beat.
     */
    internal fun detectTempo(env: DoubleArray): Pair<Double, Double> {
        val n = env.size
        if (n < ENV_RATE * 4) return 0.0 to 0.0
        val minLag = ENV_RATE * 60 / 200
        val maxLag = ENV_RATE * 60 / 55
        var energy = 0.0
        for (v in env) energy += v * v
        if (energy <= 1e-9) return 0.0 to 0.0

        // 1. Coarse tempo from the autocorrelation, weighted towards the usual dance range.
        val ac = DoubleArray(maxLag + 2)
        for (lag in minLag..maxLag + 1) {
            var s = 0.0
            for (i in lag until n) s += env[i] * env[i - lag]
            ac[lag] = s / (n - lag)
        }
        var bestLag = -1; var bestScore = 0.0
        for (lag in minLag..maxLag) {
            val bpm = 60.0 * ENV_RATE / lag
            val octaves = ln(bpm / 122.0) / ln(2.0)
            val w = exp(-0.5 * (octaves / 0.55) * (octaves / 0.55))
            // Reward lags whose multiples line up too (a real beat repeats every bar).
            val l2 = lag * 2
            val harm = if (l2 <= maxLag + 1) ac[l2] * 0.5 else 0.0
            val s = (ac[lag] + harm) * w
            if (s > bestScore) { bestScore = s; bestLag = lag }
        }
        if (bestLag < 0) return 0.0 to 0.0
        val coarse = fold(60.0 * ENV_RATE / bestLag)

        // 2. Fine tempo and phase with a comb over the whole track. Tempos a 3:2 apart are
        //    easy to confuse (a 1.5-beat period lines up with kicks and hi-hats), so try those
        //    too and keep whichever grid stands out most from its own off-grid average.
        val smooth = DoubleArray(n)
        for (i in 0 until n) smooth[i] = env[i] + 0.5 * (if (i > 0) env[i - 1] else 0.0) + 0.5 * (if (i + 1 < n) env[i + 1] else 0.0)
        var best = Comb(0.0, 0.0, 0.0, 0.0)
        for (cand in listOf(coarse, fold(coarse * 1.5), fold(coarse / 1.5))) {
            var b = Comb(0.0, 0.0, -1.0, 1.0)
            var bpm = cand * 0.975
            while (bpm <= cand * 1.025) {
                val r = combScore(smooth, bpm)
                if (r.score > b.score) b = r
                bpm += 0.02
            }
            // Prefer a whole-number tempo when it fits (almost all produced music uses one).
            val rounded = b.bpm.roundToInt().toDouble()
            if (abs(rounded - b.bpm) < 0.35) {
                val r = combScore(smooth, rounded)
                if (r.score >= b.score * 0.97) b = r
            }
            if (b.contrast > best.contrast) best = b
        }
        // No steady rhythm (speech, ambient, noise): the best grid barely beats the average.
        if (best.contrast < 2.5) return 0.0 to 0.0
        return best.bpm to best.phase
    }

    private class Comb(val bpm: Double, val phase: Double, val score: Double, val mean: Double) {
        val contrast get() = if (mean > 0) score / mean else 0.0
    }

    private fun fold(bpm: Double): Double {
        var b = bpm
        while (b < 78) b *= 2
        while (b >= 156) b /= 2
        return b
    }

    private fun combScore(env: DoubleArray, bpm: Double): Comb {
        val period = 60.0 * ENV_RATE / bpm
        var bestPhase = 0.0; var bestScore = -1.0; var sum = 0.0; var count = 0
        var phase = 0.0
        while (phase < period) {
            val s = combAt(env, period, phase)
            sum += s; count++
            if (s > bestScore) { bestScore = s; bestPhase = phase }
            phase += 0.5
        }
        return Comb(bpm, bestPhase, bestScore, sum / count)
    }

    private fun combAt(env: DoubleArray, period: Double, phase: Double): Double {
        var s = 0.0
        var t = phase
        val n = env.size - 1
        while (t < n) {
            val i = t.toInt(); val f = t - i
            s += env[i] * (1 - f) + env[i + 1] * f
            t += period
        }
        return s
    }

    /** RMS level of a whole track in dB, used for auto-gain so decks start at similar loudness. */
    fun loudnessDb(pcm: Pcm): Double {
        var sum = 0.0; var count = 0
        val step = max(1, pcm.frames / 400_000)
        var i = 0
        while (i < pcm.frames) {
            val x = (pcm.left(i) + pcm.right(i)) * 0.5
            sum += x * x; count++
            i += step
        }
        return gainToDb(sqrt(sum / max(1, count)))
    }
}
