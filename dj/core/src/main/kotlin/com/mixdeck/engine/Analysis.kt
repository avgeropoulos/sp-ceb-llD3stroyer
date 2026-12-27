package com.mixdeck.engine

import java.util.concurrent.CancellationException
import java.util.concurrent.CompletableFuture
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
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
    /** How far the recording sits from standard A = 440 Hz tuning, in cents (−50..+50). */
    val tuningCents: Float = 0f,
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
            moved?.first, moved?.second ?: 0, if (same) map else null, tuningCents)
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

    fun withKey(newKey: MusicalKey?, confidence: Float, tuning: Float = 0f) =
        TrackAnalysis(bpm, firstBeatSec, binsPerSecond, peak, bass, treble, newKey, confidence, beats, beatZero, map, tuning)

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

    /**
     * Finds [pcm]'s tempo, beats, bars and song map, and its waveform. With [fixed], the user put the
     * tempo and beat 0 right by hand: they're kept, and everything else is found around them.
     * [progress] is called now and then on this thread; an exception from it stops the analysis.
     */
    fun analyze(pcm: Pcm, fixed: TrackAnalysis? = null, progress: (Float) -> Unit = {}): TrackAnalysis {
        val seconds = pcm.frames / pcm.sampleRate.toDouble()
        var attacks: Attacks? = null
        var wave: Array<FloatArray>? = null
        var mel: Array<FloatArray>? = null
        // The waveform and the attacks are measured next to the spectrogram, on their own threads.
        Cores.together({ mel = Mel(pcm.sampleRate).of(pcm) { progress(it * 0.45f) } }, listOf({ wave = waveform(pcm) }, { if (fixed == null) attacks = Attacks(pcm) }))
        val (peak, bass, treble) = wave!!
        val spectrum = mel!!
        fun result(bpm: Double, first: Double, beats: DoubleArray? = null, zero: Int = 0, map: SongMap? = null) =
            TrackAnalysis(bpm, first, BINS_PER_SECOND, peak, bass, treble, beats = beats, beatZero = zero, map = map)

        val grid = if (fixed != null) result(fixed.bpm, fixed.firstBeatSec, fixed.beats, fixed.beatZero) else {
            val heard = BEATS.run(spectrum) { progress(0.45f + it * 0.25f) }
            val run = BeatFinder.bars(BeatFinder.track(heard[0], spectrum), heard[0], heard[1])
            progress(0.8f)
            val g = if (!run.real) null else BeatFinder.settle(BeatFinder.even(run, heard[0], heard[1]), attacks!!, seconds)
            if (g == null) result(0.0, 0.0) else result(g.bpm, g.firstBeatSec, g.beats, g.beatZero)
        }
        if (grid.bpm <= 0) { progress(1f); return grid }
        val parts = PARTS.run(spectrum) { progress(0.8f + it * 0.18f) }
        val map = SongMapper.map(spectrum, parts, PARTS.rate, grid, seconds)
        progress(1f)
        return result(grid.bpm, grid.firstBeatSec, grid.beats, grid.beatZero, map)
    }

    /**
     * [analyze] and [FeatureExtractor.extract] (key, energy and sound) side by side: for a new song
     * that needs both, that's a lot quicker than one after the other.
     */
    fun listen(pcm: Pcm, fixed: TrackAnalysis? = null, progress: (Float) -> Unit = {}): Pair<TrackAnalysis, TrackFeatures> {
        val tempo = CompletableFuture<Double>()
        var analysis: TrackAnalysis? = null
        var features: TrackFeatures? = null
        Cores.together({
            try {
                analysis = analyze(pcm, fixed, progress).also { tempo.complete(it.bpm) }
            } catch (e: Throwable) {
                tempo.completeExceptionally(e) // no use going on with the rest
                throw e
            }
        }, listOf { features = FeatureExtractor.extract(pcm, { tempo.get() }) { if (tempo.isCompletedExceptionally) throw CancellationException() } })
        return analysis!! to features!!
    }

    /** Hears beats and the first beats of bars. */
    private val BEATS by lazy { SoundNet.resource("beats.net") }
    /** Hears singing, drums and bass. */
    private val PARTS by lazy { SoundNet.resource("parts.net") }

    /** Just the waveform: what's left to show when a song is too long to listen to all of it. */
    fun waveformOnly(pcm: Pcm): TrackAnalysis = waveform(pcm).let { (peak, bass, treble) -> TrackAnalysis(0.0, 0.0, BINS_PER_SECOND, peak, bass, treble) }

    /** Peak level, bass share and treble share of each waveform bin. */
    private fun waveform(pcm: Pcm): Array<FloatArray> {
        val sr = pcm.sampleRate
        val binLen = max(1, sr / BINS_PER_SECOND)
        val bins = (pcm.frames + binLen - 1) / binLen
        val peak = FloatArray(bins); val bass = FloatArray(bins); val treble = FloatArray(bins)
        val lp = Biquad().apply { lowPass(sr, 180.0, 0.707) }
        val hp = Biquad().apply { highPass(sr, 2500.0, 0.707) }
        var low = 0.0; var high = 0.0; var all = 0.0; var top = 0f
        for (i in 0 until pcm.frames) {
            val x = (pcm.left(i) + pcm.right(i)) * 0.5
            val lo = lp.process(x, 0); val hi = hp.process(x, 0)
            val ax = abs(x).toFloat()
            if (ax > top) top = ax
            low += lo * lo; high += hi * hi; all += x * x
            if ((i + 1) % binLen == 0 || i == pcm.frames - 1) {
                val b = i / binLen
                peak[b] = top.coerceAtMost(1f)
                bass[b] = (low / (all + 1e-12)).toFloat().coerceIn(0f, 1f)
                treble[b] = (high / (all + 1e-12) * 4).toFloat().coerceIn(0f, 1f)
                low = 0.0; high = 0.0; all = 0.0; top = 0f
            }
        }
        return arrayOf(peak, bass, treble)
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
