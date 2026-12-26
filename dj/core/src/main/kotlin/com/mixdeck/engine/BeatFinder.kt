package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Turns "how likely is a beat / a bar's first beat now" ([SoundNet]'s answer, [Mel.FPS] times a
 * second) into a beat grid:
 *
 *  1. [track]: the most likely run of beats through the whole song, whose tempo may change only
 *     gently from beat to beat (so it keeps going through breaks).
 *  2. [bars]: which of those beats start a bar, decided over the whole song.
 *  3. [settle]: most songs keep one tempo to within a few milliseconds. Those get a steady grid,
 *     its tempo and phase measured on the attacks themselves ([Attacks]). A band that speeds up
 *     and slows down keeps every beat where it was played, smoothed over its neighbours.
 */
internal object BeatFinder {
    /**
     * Beats found: [times] in seconds, and each one's place in its bar (0 = the first beat) in [place].
     * [strength] is how likely the beats are on average, [peaked] how many times likelier than any
     * other moment of the song.
     */
    class Tracked(val times: DoubleArray, val place: IntArray, val beatsPerBar: Int, val strength: Double, val peaked: Double) {
        /** Whether this is music with a beat: not noise, a drone or silence, where any moment is as good as another. */
        val real get() = times.size >= 8 && strength >= 0.2 && peaked >= 1.9
    }

    /** The song's grid: a steady one ([beats] null) or every beat's time. [firstBeatSec] starts a bar. */
    class Grid(val bpm: Double, val firstBeatSec: Double, val beats: DoubleArray?, val beatZero: Int, val strength: Double, val beatsPerBar: Int)

    const val MIN_BPM = 55.0
    /** Songs slower than this count twice as fast. */
    private const val SLOWEST = 60.0
    const val MAX_BPM = 215.0

    /** The tracker's time steps per second. */
    private const val RATE = 100
    private val SHORT = floor(60 * RATE / MAX_BPM).toInt()
    private val LONG = (60 * RATE / MIN_BPM).roundToInt()

    /** How strongly the tempo resists change from one beat to the next. */
    private const val INERTIA = 100.0
    /** The beat takes up this share of the time between two beats. */
    private const val BEAT_SHARE = 16

    // ------------------------------------------------------------------ 1. the run of beats

    /**
     * The best run of beats given [beat] (likelihood per frame): the path with the highest
     * probability in a model where every beat is followed by the next after an interval close to
     * the last one. Returns the beat times in seconds.
     */
    fun track(beat: FloatArray): DoubleArray {
        val n = beat.size * RATE / Mel.FPS
        if (n < LONG * 4) return DoubleArray(0)
        val k = LONG - SHORT + 1
        // Running sums of the log likelihood of "beat here" and "no beat here".
        val on = DoubleArray(n + 1); val off = DoubleArray(n + 1)
        for (t in 0 until n) {
            val x = t.toDouble() * Mel.FPS / RATE
            val i = x.toInt(); val f = x - i
            val a = (beat[min(i, beat.size - 1)] * (1 - f) + beat[min(i + 1, beat.size - 1)] * f).coerceIn(1e-4, 1 - 1e-4)
            on[t + 1] = on[t] + ln(a)
            off[t + 1] = off[t] + ln((1 - a) / (BEAT_SHARE - 1))
        }
        // How far the interval may move between two beats, and what that costs.
        val span = 14
        val cost = Array(k) { j -> DoubleArray(2 * span + 1) { d ->
            val from = j + d - span
            if (from < 0 || from >= k) Double.NEGATIVE_INFINITY else -INERTIA * abs((j + SHORT).toDouble() / (from + SHORT) - 1)
        } }
        val head = IntArray(k) { max(1, ((it + SHORT).toDouble() / BEAT_SHARE).roundToInt()) }
        // score[t][j]: the best run whose last beat so far starts at t, coming from an interval of j.
        val keep = LONG + 1
        val score = Array(keep) { DoubleArray(k) { Double.NEGATIVE_INFINITY } }
        val back = ByteArray(n.toLong().let { require(it * k < Int.MAX_VALUE); (it * k).toInt() })
        // ending at t with an interval j: the segment (beat, then no beat) that ends just before t.
        var bestEnd = Double.NEGATIVE_INFINITY; var endT = -1; var endJ = -1
        for (t in 0 until n) {
            val row = score[t % keep]
            for (j in 0 until k) {
                val len = j + SHORT
                val s = t - len
                var v: Double; var b = -1
                if (s < 0) {
                    // The first beat: nothing before it, any tempo.
                    v = if (t < LONG) off[t] else Double.NEGATIVE_INFINITY
                } else {
                    val prev = score[s % keep]; val c = cost[j]
                    v = Double.NEGATIVE_INFINITY
                    val lo = max(0, j - span); val hi = min(k - 1, j + span)
                    for (q in lo..hi) {
                        val x = prev[q] + c[q - j + span]
                        if (x > v) { v = x; b = q }
                    }
                    val h = head[j]
                    v += on[s + h] - on[s] + off[t] - off[s + h]
                    if (s < LONG && off[t] > v && t < LONG) { v = off[t]; b = -1 }
                }
                row[j] = v
                back[t * k + j] = b.toByte()
                // A run may stop here: its last beat at t is followed by silence to the end.
                if (t >= n - LONG) {
                    val h = min(n, t + head[j])
                    val e = v + on[h] - on[t] + off[n] - off[h]
                    if (e > bestEnd) { bestEnd = e; endT = t; endJ = j }
                }
            }
        }
        if (endT < 0) return DoubleArray(0)
        val out = ArrayList<Double>()
        var t = endT; var j = endJ
        while (t >= 0) {
            out += t.toDouble() / RATE
            val b = back[t * k + j].toInt()
            if (b < 0) break
            t -= j + SHORT
            j = b
        }
        out.reverse()
        return quicker(out.toDoubleArray())
    }

    /** Beats slower than one a second are nearly always every other beat of the song: [t] with the ones between them. */
    private fun quicker(t: DoubleArray): DoubleArray {
        if (t.size < 3) return t
        val gaps = DoubleArray(t.size - 1) { t[it + 1] - t[it] }.also { it.sort() }
        if (gaps[gaps.size / 2] <= 60 / SLOWEST) return t
        return DoubleArray(2 * t.size - 1) { if (it % 2 == 0) t[it / 2] else (t[it / 2] + t[it / 2 + 1]) / 2 }
    }

    // ------------------------------------------------------------------ 2. bars

    /**
     * Which beats start a bar: the most likely count 1-2-3-4 through all of [times], where losing
     * count (an extra or missing beat) is possible but rare. Songs in 3 are told apart from songs in 4.
     */
    fun bars(times: DoubleArray, beat: FloatArray, bar: FloatArray): Tracked {
        val n = times.size
        val one = DoubleArray(n) { near(bar, times[it]) }
        var strength = 0.0
        for (t in times) strength += near(beat, t)
        strength = if (n > 0) strength / n else 0.0
        val four = count(one, 4)
        val three = count(one, 3)
        // Songs in 3 are rare here: they have to be clearly likelier.
        val inThree = three.second > four.second + 0.02 * n + 6
        val path = if (inThree) three.first else four.first
        val mean = if (beat.isEmpty()) 0.0 else beat.average()
        return Tracked(times, path, if (inThree) 3 else 4, strength, strength / max(1e-3, mean))
    }

    /** The highest value of [a] within 60 ms of [sec]. */
    private fun near(a: FloatArray, sec: Double): Double {
        val c = (sec * Mel.FPS).roundToInt()
        var m = 0f
        for (i in max(0, c - 3)..min(a.size - 1, c + 3)) if (a[i] > m) m = a[i]
        return m.toDouble()
    }

    private fun count(one: DoubleArray, m: Int): Pair<IntArray, Double> {
        val n = one.size
        val slip = ln(1e-4)
        var v = DoubleArray(m)
        val from = Array(n) { ByteArray(m) }
        for (i in 0 until n) {
            val p = one[i].coerceIn(0.005, 0.98)
            val yes = ln(p); val no = ln(1 - p)
            val w = DoubleArray(m)
            val top = v.indices.maxByOrNull { v[it] }!!
            for (s in 0 until m) {
                val prev = (s + m - 1) % m
                var best = v[prev]; var b = prev
                if (i > 0 && v[top] + slip > best) { best = v[top] + slip; b = top }
                w[s] = best + if (s == 0) yes else no
                from[i][s] = b.toByte()
            }
            v = w
        }
        var s = v.indices.maxByOrNull { v[it] }!!
        val total = v[s]
        val path = IntArray(n)
        for (i in n - 1 downTo 0) { path[i] = s; s = from[i][s].toInt() }
        return path to total
    }

    // ------------------------------------------------------------------ 3. the grid

    /** Windows of this many beats are timed together. */
    private const val WIN = 32

    /**
     * The grid for the beats in [b], timed on [attacks]. A steady one when the song keeps its tempo
     * (every stretch of [WIN] beats within a few ms of it), else every beat where it was played.
     */
    fun settle(b: Tracked, attacks: Attacks, durationSec: Double): Grid? {
        val n = b.times.size
        if (n < 8) return null
        val phase = phaseOf(b)
        steady(b.times, attacks)?.let { (period, first) ->
            // Beat 0 is the first bar line in the song: times[i] sits on grid beat i, bars on i ≡ phase.
            val k = phase + b.beatsPerBar * kotlin.math.ceil((-first / period - phase) / b.beatsPerBar - 1e-9)
            return Grid(60 / period, first + k * period, null, 0, b.strength, b.beatsPerBar)
        }
        val t = follow(b.times, attacks)
        // Carry the grid on to both ends of the song at the tempo there.
        val head = (t[min(4, n - 1)] - t[0]) / min(4, n - 1); val tail = (t[n - 1] - t[max(0, n - 5)]) / min(4, n - 1)
        val before = max(0, floor(t[0] / head).toInt()); val after = max(0, floor((durationSec - t[n - 1]) / tail).toInt() + 1)
        val all = DoubleArray(before + n + after) {
            when { it < before -> t[0] - (before - it) * head; it < before + n -> t[it - before]; else -> t[n - 1] + (it - before - n + 1) * tail }
        }
        val zero = Math.floorMod(before + phase, b.beatsPerBar).coerceAtMost(all.size - 1)
        return Grid(60.0 * (n - 1) / (t[n - 1] - t[0]), all[zero], all, zero, b.strength, b.beatsPerBar)
    }

    /** Which beats start bars for most of the song: beat i does when i ≡ this (mod the beats in a bar). */
    fun phaseOf(b: Tracked): Int {
        val votes = IntArray(b.beatsPerBar)
        for (i in b.place.indices) votes[Math.floorMod(i - b.place[i], b.beatsPerBar)]++
        return votes.indices.maxByOrNull { votes[it] }!!
    }

    /** (period, time of beat index 0) of a steady tempo that fits [t] all the way through, or null. */
    private fun steady(t: DoubleArray, attacks: Attacks): Pair<Double, Double>? {
        val n = t.size
        // Each window's own line through its beats, moved onto the attacks heard around it.
        val at = ArrayList<Double>(); val sec = ArrayList<Double>(); val weight = ArrayList<Double>()
        var i = 0
        while (i < n) {
            val e = min(n, i + WIN)
            if (e - i >= WIN / 2 || i == 0) {
                val (slope, inter) = line(t, i, e)
                val (off, w) = attacks.offset(e - i) { j -> inter + slope * (i + j) }
                val mid = (i + e - 1) / 2.0
                at += mid; sec += inter + slope * mid + off; weight += w
            }
            i += WIN / 2
        }
        if (at.isEmpty()) return null
        // A line through the windows, leaving out ones that don't agree (a break, an odd fill).
        val used = BooleanArray(at.size) { true }
        var a = 0.0; var b = 0.0
        repeat(4) {
            val fit = weighted(at, sec, weight, used)
            a = fit.first; b = fit.second
            val r = at.indices.map { abs(sec[it] - a - b * at[it]) }
            val med = r.sorted()[r.size / 2]
            for (k in at.indices) used[k] = r[k] <= max(0.012, 3 * med)
        }
        if (b <= 0) return null
        val r = at.indices.map { abs(sec[it] - a - b * at[it]) }.sorted()
        // The beats as tracked must agree too, everywhere: a tempo change shows here first.
        val beats = t.indices.map { abs(t[it] - a - b * it) }.sorted()
        val ok = r[r.size / 2] <= 0.007 && r[(r.size * 0.85).toInt().coerceAtMost(r.size - 1)] <= 0.022 &&
            beats[(n * 0.9).toInt().coerceAtMost(n - 1)] <= 0.045
        if (!ok) return null
        // Made with a computer at a round tempo, almost always: use it when it fits as well.
        val bpm = 60 / b
        for (step in doubleArrayOf(1.0, 0.5, 0.1)) {
            val round = Math.round(bpm / step) * step
            val p = 60 / round
            val drift = abs(p - b) * n / 2
            if (drift <= 0.004) {
                val m = at.indices.filter { used[it] }.let { ix -> ix.sumOf { weight[it] * (sec[it] - p * at[it]) } / ix.sumOf { weight[it] } }
                return p to m
            }
        }
        return b to a
    }

    /** Least squares line through t[from until to] against the index: (slope, value at index 0). */
    private fun line(t: DoubleArray, from: Int, to: Int): Pair<Double, Double> {
        val n = (to - from).toDouble()
        var sx = 0.0; var sy = 0.0; var sxx = 0.0; var sxy = 0.0
        for (i in from until to) { sx += i; sy += t[i]; sxx += i.toDouble() * i; sxy += i * t[i] }
        val d = n * sxx - sx * sx
        val slope = if (d > 0) (n * sxy - sx * sy) / d else 0.5
        return slope to (sy - slope * sx) / n
    }

    private fun weighted(x: List<Double>, y: List<Double>, w: List<Double>, used: BooleanArray): Pair<Double, Double> {
        var s = 0.0; var sx = 0.0; var sy = 0.0; var sxx = 0.0; var sxy = 0.0
        for (i in x.indices) if (used[i]) { val q = w[i]; s += q; sx += q * x[i]; sy += q * y[i]; sxx += q * x[i] * x[i]; sxy += q * x[i] * y[i] }
        val d = s * sxx - sx * sx
        if (d <= 1e-9) return (if (s > 0) sy / s else 0.0) to 0.0
        val b = (s * sxy - sx * sy) / d
        return (sy - b * sx) / s to b
    }

    /**
     * Every beat where it was played: moved onto its attack (within 35 ms of where the tracker put
     * it), then smoothed so one early or late hit doesn't bend the grid.
     */
    private fun follow(t: DoubleArray, attacks: Attacks): DoubleArray {
        val n = t.size
        val z = DoubleArray(n); val w = DoubleArray(n)
        for (i in 0 until n) { val (o, s) = attacks.near(t[i], 0.035); z[i] = t[i] + o; w[i] = 0.15 + s }
        // Minimise Σ w (x - z)² + λ Σ (second difference of x)²: a banded system, solved directly.
        val lam = 6.0
        val d0 = DoubleArray(n); val d1 = DoubleArray(n); val d2 = DoubleArray(n)
        for (i in 0 until n) d0[i] = w[i]
        for (i in 1 until n - 1) {
            d0[i - 1] += lam; d0[i] += 4 * lam; d0[i + 1] += lam
            d1[i - 1] -= 2 * lam; d1[i] -= 2 * lam
            d2[i - 1] += lam
        }
        val x = DoubleArray(n) { w[it] * z[it] }
        // LDLᵀ for a symmetric matrix with two bands.
        val l1 = DoubleArray(n); val l2 = DoubleArray(n)
        for (i in 0 until n) {
            var d = d0[i]
            if (i >= 1) d -= l1[i - 1] * l1[i - 1] * d0[i - 1]
            if (i >= 2) d -= l2[i - 2] * l2[i - 2] * d0[i - 2]
            d0[i] = d
            if (i + 1 < n) l1[i] = (d1[i] - if (i >= 1) l2[i - 1] * l1[i - 1] * d0[i - 1] else 0.0) / d
            if (i + 2 < n) l2[i] = d2[i] / d
        }
        for (i in 0 until n) { if (i >= 1) x[i] -= l1[i - 1] * x[i - 1]; if (i >= 2) x[i] -= l2[i - 2] * x[i - 2] }
        for (i in 0 until n) x[i] /= d0[i]
        for (i in n - 1 downTo 0) { if (i + 1 < n) x[i] -= l1[i] * x[i + 1]; if (i + 2 < n) x[i] -= l2[i] * x[i + 2] }
        for (i in 1 until n) if (x[i] <= x[i - 1]) return t // never out of order
        return x
    }
}

/**
 * Where notes and drum hits begin, to about 2 ms: how sharply the low, middle and high parts of the
 * sound rise at each moment. Used to put the grid exactly on the beat, once it's known roughly.
 */
internal class Attacks(pcm: Pcm) {
    private val rate = 500
    private val rise: FloatArray

    init {
        val hop = pcm.sampleRate.toDouble() / rate
        val n = (pcm.frames / hop).toInt()
        val low = DoubleArray(n); val mid = DoubleArray(n); val high = DoubleArray(n)
        val lp = Biquad().apply { lowPass(pcm.sampleRate, 150.0, 0.707) }
        val hp = Biquad().apply { highPass(pcm.sampleRate, min(2500.0, pcm.sampleRate * 0.4), 0.707) }
        var a = 0.0; var b = 0.0; var c = 0.0; var h = 0; var next = hop
        for (i in 0 until pcm.frames) {
            val x = (pcm.left(i) + pcm.right(i)) * 0.5
            val l = lp.process(x, 0); val t = hp.process(x, 0); val m = x - l - t
            a += l * l; b += m * m; c += t * t
            if (i + 1 >= next) {
                if (h < n) { low[h] = a; mid[h] = b; high[h] = c }
                h++; next += hop; a = 0.0; b = 0.0; c = 0.0
            }
        }
        val r = DoubleArray(n)
        for ((e, w) in listOf(low to 1.0, mid to 0.8, high to 0.7)) {
            // Energy just after against just before, over 10 ms, above the band's quiet level.
            val mean = e.average()
            if (mean <= 0) continue
            val sum = DoubleArray(n + 1); for (i in 0 until n) sum[i + 1] = sum[i] + e[i] / mean
            fun over(from: Int, to: Int) = sum[to.coerceIn(0, n)] - sum[from.coerceIn(0, n)]
            for (i in 0 until n) r[i] += w * max(0.0, ln((0.05 + over(i, i + 5)) / (0.05 + over(i - 5, i))))
        }
        rise = FloatArray(n) { r[it].toFloat() }
    }

    private fun at(sec: Double): Double {
        val x = sec * rate; val i = floor(x).toInt()
        if (i < 0 || i + 1 >= rise.size) return 0.0
        val f = x - i
        return rise[i] * (1 - f) + rise[i + 1] * f
    }

    /**
     * How far off the attacks a run of [n] beats at [place] is, in seconds, within ±60 ms: all of
     * them laid on top of each other, where the common attack stands out. Also how clearly it does.
     */
    fun offset(n: Int, place: (Int) -> Double): Pair<Double, Double> {
        val half = 30 // ±60 ms in 2 ms steps
        val p = DoubleArray(2 * half + 1)
        for (j in 0 until n) { val t = place(j); for (d in -half..half) p[d + half] += at(t + d / rate.toDouble()) }
        val s = DoubleArray(p.size) { i ->
            var v = 0.0; var w = 0.0
            for (q in -2..2) { val k = i + q; if (k in p.indices) { val g = 3.0 - abs(q); v += g * p[k]; w += g } }
            // Beats are where the tracker heard them unless the attacks say otherwise.
            v / w * (1 - 0.25 * (abs(i - half).toDouble() / half))
        }
        val k = s.indices.maxByOrNull { s[it] }!!
        val mean = s.average()
        if (mean <= 0) return 0.0 to 0.01
        val off = if (k in 1 until s.size - 1) {
            val den = s[k - 1] - 2 * s[k] + s[k + 1]
            if (den < 0) 0.5 * (s[k - 1] - s[k + 1]) / den else 0.0
        } else 0.0
        return (k - half + off) / rate to max(0.01, s[k] / mean - 1)
    }

    /** The strongest attack within [reach] seconds of [sec]: how far away, and how strong (0..1). */
    fun near(sec: Double, reach: Double): Pair<Double, Double> {
        val r = (reach * rate).toInt()
        var best = 0.0; var at = 0
        for (d in -r..r) {
            val v = at(sec + d / rate.toDouble()) * exp(-0.5 * (2.0 * d / r) * (2.0 * d / r))
            if (v > best) { best = v; at = d }
        }
        return at / rate.toDouble() to min(1.0, best / 3)
    }
}

