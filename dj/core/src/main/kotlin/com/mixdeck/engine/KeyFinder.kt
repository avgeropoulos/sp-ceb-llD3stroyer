package com.mixdeck.engine

import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Names a track's key from its spectrogram, which [FeatureExtractor] makes.
 *
 * [listen] boils the track down to how strongly each of the 12 notes sounds in four registers
 * (sub-bass, bass, middle, high). It corrects every frame for the track's tuning, measures each
 * third of a semitone against its neighbourhood (±6 semitones), so that broad sounds such as drums
 * vanish and a quiet note counts almost as much as a loud one, and folds the result into notes.
 * Frames in which a few notes clearly stand out count most.
 *
 * [decide] compares that with what a major and a minor key usually sound like, in all 12
 * positions, and turns the 24 scores into chances (a softmax). It does so for the track as a whole
 * and for every stretch of 16 seconds, and takes the average: a track that changes key gets a
 * lower chance than one that stays. The confidence is about the chance that the named key is
 * right; it also falls when the notes hardly look like any key, or when there is hardly a note.
 *
 * What a major and a minor key sound like ([MAJOR], [MINOR]) is learned: a softmax regression with
 * the same weights for all 12 positions, on the 1409 tracks with a key in the Beatport EDM Key
 * Dataset (Ángel Faraldo; CC BY-SA). Most dance music is in minor, other music less often, so major
 * tracks were weighted up to 40 % of the total. [PITCHED] and [RIGHT] are logistic regressions on
 * the same tracks (each judged by weights that were learned without it), on the songs, single
 * instruments and drums of BabySlakh (CC BY) and on synthetic music, drums and noise.
 *
 * The GiantSteps+ EDM Key Dataset (CC BY-SA) was used for testing only. Of its 460 tracks with one
 * key, 73 % come out right and 85 % right or mixable (same Camelot number, or one step with the same
 * letter); with a confidence of 0.6 or more, which two in three reach, it is 83 % and 93 %.
 */
internal object KeyFinder {
    /** The spectrogram's lowest and highest semitone (MIDI: A0 and E7) and its bins per semitone. */
    const val LO = 21
    const val HI = 100
    const val SUB = 3
    const val BINS = (HI - LO + 1) * SUB

    /** First semitone of each register (D1, F2, A♭3, D♭5) and the end of the last one (C7). */
    private val REGISTERS = intArrayOf(26, 41, 56, 73, 97)
    private const val REGS = 4
    private const val NOTES = REGS * 12
    private const val NEAR = 6 * SUB // a bin's neighbourhood, to either side
    private const val CLEAR_LO = (48 - LO) * SUB // C3 … C7: where instruments are told from drums
    private const val CLEAR_HI = (97 - LO) * SUB
    private const val PEAKS = 10
    private const val SILENT = 1e-3 // frames this far below the loudest one (-60 dB) are left out
    private const val STRETCH_SEC = 16.0

    /** What [listen] heard. */
    class Evidence(
        /** For each stretch of the track, how strongly each note sounds: four registers of 12 notes from C, summed over the frames … */
        val notes: Array<DoubleArray>,
        /** … and how much those frames counted, per register. */
        val weights: Array<DoubleArray>,
        /** How closely the sound keeps to the semitones: 0 = not at all (noise), 1 = nothing in between (one clean instrument). */
        val inTune: Double,
        /** How far the strongest bins stand out from their neighbourhood, in standard deviations. */
        val peaks: Double,
    )

    /** What [decide] made of it. */
    class Result(
        /** Null when there is hardly any pitched sound. */
        val key: MusicalKey?,
        /** About the chance that [key] is right, 0..1; 0 without a key. */
        val confidence: Double,
        /** The chance of each key, by [MusicalKey.index], if the track has one. */
        val chances: DoubleArray,
        /** The chance that there is pitched music at all. */
        val pitched: Double,
    )

    /** [spectrogram] has [BINS] magnitudes per frame, [LO]..[HI] in steps of 1/[SUB] semitone. Null when it is silent. */
    fun listen(spectrogram: FloatArray, frames: Int, tuneCents: Double, framesPerSec: Double): Evidence? {
        val level = DoubleArray(frames) { t -> var s = 0.0; for (j in t * BINS + CLEAR_LO until t * BINS + CLEAR_HI) s += spectrogram[j]; s }
        val gate = (level.maxOrNull() ?: 0.0) * SILENT
        if (gate <= 0) return null
        val stretches = max(1, (frames / (STRETCH_SEC * framesPerSec)).roundToInt())
        val notes = Array(stretches) { DoubleArray(NOTES) }; val weights = Array(stretches) { DoubleArray(REGS) }
        val shift = tuneCents * SUB / 100; val whole = floor(shift).toInt(); val part = (shift - whole).toFloat()
        val x = FloatArray(BINS); val y = FloatArray(BINS); val sum = DoubleArray(BINS + 1); val sumSq = DoubleArray(BINS + 1)
        val chroma = DoubleArray(12); val top = FloatArray(PEAKS)
        var gridCos = 0.0; var gridSin = 0.0; var gridAll = 0.0; var peakSum = 0.0; var heard = 0
        for (t in 0 until frames) {
            if (level[t] <= gate) continue
            heard++
            // In tune: the middle bin of each semitone sits on the note as this track tunes it.
            val off = t * BINS; var loudest = 0f
            for (j in 0 until BINS) {
                val a = spectrogram[off + (j + whole).coerceIn(0, BINS - 1)]; val b = spectrogram[off + (j + whole + 1).coerceIn(0, BINS - 1)]
                val v = a * (1 - part) + b * part
                x[j] = v; if (v > loudest) loudest = v
                sum[j + 1] = sum[j] + v; sumSq[j + 1] = sumSq[j] + v.toDouble() * v
            }
            // How far each bin stands out from its neighbourhood, in standard deviations.
            val least = 1e-6 * loudest + 1e-9
            for (j in 0 until BINS) {
                val a = max(0, j - NEAR); val b = min(BINS, j + NEAR + 1); val n = b - a
                val mean = (sum[b] - sum[a]) / n
                val above = x[j] - mean
                y[j] = if (above <= 0) 0f else (above / (sqrt(max(0.0, (sumSq[b] - sumSq[a]) / n - mean * mean)) + least)).toFloat()
            }
            // Notes put their energy in the middle bin of a semitone, drums and noise anywhere.
            for (j in CLEAR_LO until CLEAR_HI step SUB) {
                val l = y[j].toDouble() * y[j]; val m = y[j + 1].toDouble() * y[j + 1]; val r = y[j + 2].toDouble() * y[j + 2]
                gridCos += m - 0.5 * (l + r); gridSin += HALF_SQRT3 * (r - l); gridAll += l + m + r
            }
            top.fill(0f) // the strongest bins, weakest first
            for (j in CLEAR_LO until CLEAR_HI) {
                val v = y[j]
                if (v > top[0]) { var i = 0; while (i + 1 < PEAKS && top[i + 1] < v) { top[i] = top[i + 1]; i++ }; top[i] = v }
            }
            for (v in top) peakSum += v
            // The 12 notes in each register, at the same length whatever the level.
            val s = min(stretches - 1, (t.toLong() * stretches / frames).toInt())
            for (g in 0 until REGS) {
                chroma.fill(0.0)
                for (m in REGISTERS[g] until REGISTERS[g + 1]) {
                    val c = (m - LO) * SUB + 1
                    chroma[m % 12] += sqrt((y[c] + (y[c - 1] + y[c + 1]) * 2f / 3 + (y[c - 2] + y[c + 2]) / 3).toDouble())
                }
                var square = 0.0; var total = 0.0; var most = 0.0
                for (v in chroma) { square += v * v; total += v; if (v > most) most = v }
                if (square <= 0) continue
                val length = sqrt(square); val clear = (most - total / 12) / length
                for (i in 0 until 12) notes[s][g * 12 + i] += clear * chroma[i] / length
                weights[s][g] += clear
            }
        }
        if (gridAll <= 0) return null
        return Evidence(notes, weights, hypot(gridCos, gridSin) / gridAll, peakSum / (heard * PEAKS))
    }

    fun decide(heard: Evidence): Result {
        val notes = DoubleArray(NOTES); val weights = DoubleArray(REGS)
        val votes = DoubleArray(24); var voters = 0.0
        for (s in heard.notes.indices) {
            for (i in notes.indices) notes[i] += heard.notes[s][i]
            for (g in weights.indices) weights[g] += heard.weights[s][g]
            val w = heard.weights[s].sum()
            if (w <= 0) continue
            val vote = chances(scores(contrast(heard.notes[s], heard.weights[s])))
            for (k in votes.indices) votes[k] += w * vote[k]
            voters += w
        }
        val x = contrast(notes, weights); val scores = scores(x); val chances = chances(scores)
        if (voters > 0) for (k in chances.indices) chances[k] = (chances[k] + votes[k] / voters) / 2
        val best = chances.indices.maxBy { worth(chances, it) }
        val odds = ln(chances[best] / (1.0001 - chances[best]))
        val pitched = logistic(PITCHED[0] + PITCHED[1] * ln(heard.inTune + 0.02) + PITCHED[2] * heard.peaks + PITCHED[3] * odds)
        if (pitched < NO_KEY) return Result(null, 0.0, chances, pitched)
        // The angle between what sounds and what that key should sound like: 1 = just like it, 0 = nothing like it.
        val alike = scores[best] / max(1e-9, length(x) * length(if (best < 12) MAJOR else MINOR))
        val right = logistic(RIGHT[0] + RIGHT[1] * odds + RIGHT[2] * alike)
        return Result(MusicalKey.fromIndex(best), right * min(1.0, 2 * pitched), chances, pitched)
    }

    /** How far each note lies above or below the average of its register, per frame. */
    private fun contrast(notes: DoubleArray, weights: DoubleArray): DoubleArray {
        val x = DoubleArray(NOTES)
        for (g in 0 until REGS) {
            if (weights[g] <= 0) continue
            var mean = 0.0
            for (i in 0 until 12) mean += notes[g * 12 + i] / 12
            for (i in 0 until 12) x[g * 12 + i] = (notes[g * 12 + i] - mean) / weights[g]
        }
        return x
    }

    /** How well each of the 24 keys goes with the notes. */
    private fun scores(x: DoubleArray): DoubleArray {
        val out = DoubleArray(24)
        for (tonic in 0 until 12) for (g in 0 until REGS) for (i in 0 until 12) {
            val v = x[g * 12 + (tonic + i) % 12]
            out[tonic] += v * MAJOR[g * 12 + i]
            out[tonic + 12] += v * MINOR[g * 12 + i]
        }
        return out
    }

    private fun chances(scores: DoubleArray): DoubleArray {
        val z = DoubleArray(24) { if (it < 12) scores[it] else scores[it] + MINOR_BIAS }
        val top = z.max()
        for (k in z.indices) z[k] = exp(z[k] - top)
        val all = z.sum()
        for (k in z.indices) z[k] /= all
        return z
    }

    /**
     * What naming key [k] is worth: its chance, plus part of the chance of the keys next to it (a
     * fifth away, relative, parallel; the usual MIREX marks), because a DJ can still mix by a key
     * that is off by one of those.
     */
    private fun worth(chances: DoubleArray, k: Int): Double {
        val key = MusicalKey.fromIndex(k)
        return chances[k] + 0.5 * (chances[key.transpose(7).index] + chances[key.transpose(5).index]) +
            0.3 * chances[key.relative.index] + 0.2 * chances[(k + 12) % 24]
    }

    private fun length(x: DoubleArray): Double { var s = 0.0; for (v in x) s += v * v; return sqrt(s) }

    private fun logistic(z: Double) = 1 / (1 + exp(-z))

    private val HALF_SQRT3 = sqrt(3.0) / 2

    // ------------------------------------------------------------------------------ learned

    /** How much each note speaks for a major key: sub-bass, bass, middle and high register, each from the tonic up. */
    private val MAJOR = doubleArrayOf(
        3.4, 1.1, -2.0, 0.3, -0.7, 0.9, -2.4, 3.1, -1.5, -1.0, 1.9, -3.2,
        5.6, -1.8, -1.2, -1.2, 2.6, -1.2, -0.3, 3.3, -2.8, 0.4, -0.9, -2.4,
        8.4, -6.6, 4.3, -7.0, 7.8, -2.2, -5.4, 8.4, -6.3, 2.5, -2.5, -1.5,
        8.1, -6.3, 4.3, -5.5, 6.8, -2.3, -4.3, 7.3, -6.2, 1.1, -3.2, 0.0,
    )

    /** The same for a minor key. */
    private val MINOR = doubleArrayOf(
        3.2, 1.3, -3.9, 3.5, -1.1, -1.0, -1.1, 2.5, -3.1, 1.3, -0.1, -1.5,
        4.5, -0.9, -2.3, 2.1, -1.0, -0.5, -1.2, 4.1, -1.4, -2.5, 1.0, -2.0,
        8.5, -6.2, 0.5, 2.3, -0.5, -0.5, -4.2, 7.9, -3.7, -2.9, 3.6, -5.0,
        9.6, -6.2, -0.2, 4.0, -2.4, 0.9, -3.0, 7.5, -4.0, -2.9, 3.7, -6.9,
    )
    private const val MINOR_BIAS = 1.1

    /** Pitched music or only drums and noise: constant, ln(inTune), peaks, log odds of the best key. */
    private val PITCHED = doubleArrayOf(-12.0, 2.0, 7.3, 0.8)
    private const val NO_KEY = 0.1 // no key is named below this chance of pitched music

    /** Whether the best key is right: constant, its log odds, how much the track sounds like it. */
    private val RIGHT = doubleArrayOf(-0.27, 0.73, 1.62)
}
