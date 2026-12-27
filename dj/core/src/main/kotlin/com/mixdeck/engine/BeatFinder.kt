package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.ceil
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
 *  1. [track]: the most likely run of beats through the whole song, at one tempo that may move a
 *     little (so it keeps going through breaks).
 *  2. [bars]: which of those beats start a bar, decided over the whole song.
 *  3. [settle]: most songs keep one tempo to within a few milliseconds. Those get a steady grid,
 *     its tempo and phase measured on the attacks themselves ([Attacks]). A band that speeds up
 *     and slows down keeps every beat where it was played, smoothed over its neighbours.
 */
internal object BeatFinder {
    /**
     * Beats found: [times] in seconds, and each one's place in its bar (0 = the first beat) in [place].
     * [strength] is how likely the beats are on average, [peaked] how many times likelier than any
     * other moment of the song. [even]: they're exactly evenly spaced.
     */
    class Tracked(val times: DoubleArray, val place: IntArray, val beatsPerBar: Int, val strength: Double, val peaked: Double, val even: Boolean = false) {
        /** Whether this is music with a beat: not noise, a drone or silence, where any moment is as good as another. */
        val real get() = times.size >= 8 && strength >= 0.2 && peaked >= 1.9
    }

    /** The song's grid: a steady one ([beats] null) or every beat's time. [firstBeatSec] starts a bar. */
    class Grid(val bpm: Double, val firstBeatSec: Double, val beats: DoubleArray?, val beatZero: Int, val strength: Double, val beatsPerBar: Int)

    const val MIN_BPM = 55.0
    /** Songs slower than this always count twice as fast; up to [SLOW] when the music between the beats says so. */
    private const val SLOWEST = 60.0
    private const val SLOW = 75.0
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

    /** A run of beats: their times in seconds, and how well it explains what was heard (log probability a second). */
    class Run(val times: DoubleArray, val fit: Double) {
        /** The tempo most of it keeps. */
        val bpm: Double = if (times.size < 3) 0.0 else { val g = DoubleArray(times.size - 1) { times[it + 1] - times[it] }; g.sort(); 60 / g[g.size / 2] }
    }

    /**
     * The best run of beats given [beat] (likelihood per frame): the path with the highest
     * probability in a model where every beat is followed by the next after an interval close to
     * the last one. The whole song is tried at one stretch of tempos after the other, so it can't
     * slide from full to half speed on the way. Returns the beat times in seconds.
     *
     * (On 527 dance tracks the tempo is right for 91%, and half or double for another 5%.)
     */
    fun track(beat: FloatArray, mel: Array<FloatArray>): DoubleArray {
        val best = runs(beat).maxByOrNull { it.fit + feel(it.bpm) } ?: return DoubleArray(0)
        return quicker(best.times, mel)
    }

    /** The best run in each stretch of tempos from [MIN_BPM] to [MAX_BPM]. */
    fun runs(beat: FloatArray): List<Run> {
        val p = Paths(beat)
        val out = ArrayList<Run>()
        var lo = SHORT.toDouble()
        while (lo < LONG) {
            p.best(lo.roundToInt(), min(LONG, (lo * 1.16).roundToInt()), 4)?.let { out += it }
            lo *= 1.08
        }
        return out
    }

    /** How much likelier songs are to be counted at [bpm] than at other tempos, on the scale of [Run.fit]: it only settles close calls. */
    private fun feel(bpm: Double): Double {
        val octaves = ln(bpm / 125) / ln(2.0) / 0.9
        return -octaves * octaves
    }

    /** The model behind [track]: finds the best run for a stretch of tempos. */
    private class Paths(beat: FloatArray) {
        private val n = beat.size * RATE / Mel.FPS
        // Running sums of the log likelihood of "beat here" and "no beat here".
        private val on = DoubleArray(n + 1); private val off = DoubleArray(n + 1)

        init {
            for (t in 0 until n) {
                val x = t.toDouble() * Mel.FPS / RATE
                val i = x.toInt(); val f = x - i
                val a = (beat[min(i, beat.size - 1)] * (1 - f) + beat[min(i + 1, beat.size - 1)] * f).coerceIn(1e-4, 1 - 1e-4)
                on[t + 1] = on[t] + ln(a)
                off[t + 1] = off[t] + ln((1 - a) / (BEAT_SHARE - 1))
            }
        }

        /** The best run whose beats are [short] to [long] steps apart, changing by [span] steps at most from one to the next. */
        fun best(short: Int, long: Int, span: Int): Run? {
            if (n < long * 4) return null
            val k = long - short + 1
            // What it costs to move from one interval to the next.
            val cost = Array(k) { j -> DoubleArray(2 * span + 1) { d ->
                val from = j + d - span
                if (from < 0 || from >= k) Double.NEGATIVE_INFINITY else -INERTIA * abs((j + short).toDouble() / (from + short) - 1)
            } }
            val head = IntArray(k) { max(1, ((it + short).toDouble() / BEAT_SHARE).roundToInt()) }
            // score[t][j]: the best run whose last beat so far starts at t, coming from an interval of j.
            val keep = long + 1
            val score = Array(keep) { DoubleArray(k) { Double.NEGATIVE_INFINITY } }
            val back = ByteArray(n * k)
            // ending at t with an interval j: the segment (beat, then no beat) that ends just before t.
            var bestEnd = Double.NEGATIVE_INFINITY; var endT = -1; var endJ = -1
            for (t in 0 until n) {
                val row = score[t % keep]
                for (j in 0 until k) {
                    val len = j + short
                    val s = t - len
                    var v: Double; var b = -1
                    if (s < 0) {
                        // The first beat: nothing before it, any tempo.
                        v = if (t < long) off[t] else Double.NEGATIVE_INFINITY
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
                        if (s < long && off[t] > v && t < long) { v = off[t]; b = -1 }
                    }
                    row[j] = v
                    back[t * k + j] = b.toByte()
                    // A run may stop here: its last beat at t is followed by silence to the end.
                    if (t >= n - long) {
                        val h = min(n, t + head[j])
                        val e = v + on[h] - on[t] + off[n] - off[h]
                        if (e > bestEnd) { bestEnd = e; endT = t; endJ = j }
                    }
                }
            }
            if (endT < 0) return null
            val out = ArrayList<Double>()
            var t = endT; var j = endJ
            while (t >= 0) {
                out += t.toDouble() / RATE
                val b = back[t * k + j].toInt()
                if (b < 0) break
                t -= j + short
                j = b
            }
            out.reverse()
            return Run(out.toDoubleArray(), bestEnd * RATE / n)
        }
    }

    /**
     * [t] with the beats between them, when it's every other beat of the song: slower than one a
     * second, or slow with as much of a hit halfway (a house beat at 62 is really 124; a ballad at
     * 62 has its kick and snare on the beats and only hi-hats between them).
     */
    private fun quicker(t: DoubleArray, mel: Array<FloatArray>): DoubleArray {
        if (t.size < 3) return t
        val gaps = DoubleArray(t.size - 1) { t[it + 1] - t[it] }.also { it.sort() }
        val bpm = 60 / gaps[gaps.size / 2]
        val between = DoubleArray(t.size - 1) { (t[it] + t[it + 1]) / 2 }
        if (bpm >= SLOWEST && (bpm >= SLOW || hits(mel, between) < 0.9 * hits(mel, t))) return t
        return DoubleArray(2 * t.size - 1) { if (it % 2 == 0) t[it / 2] else between[it / 2] }
    }

    /** How hard notes and drums hit at [t] on average: the sum of low, middle and high parts, each next to its average in the song. */
    private fun hits(mel: Array<FloatArray>, t: DoubleArray): Double {
        val n = mel[0].size
        if (n < 8 || t.isEmpty()) return 0.0
        var sum = 0.0
        for ((from, to) in listOf(0 to 6, 6 to 40, 40 to mel.size)) {
            val rise = FloatArray(n)
            for (b in from until to) { val x = mel[b]; for (i in 1 until n - 1) { val d = x[i + 1] - x[i - 1]; if (d > 0) rise[i] += d } }
            var v = 0.0; var all = 0.0
            for (x in t) { val c = (x * Mel.FPS).roundToInt(); var m = 0f; for (i in max(0, c - 2)..min(n - 1, c + 2)) if (rise[i] > m) m = rise[i]; v += m }
            for (x in rise) all += x
            sum += v / t.size / (all / n + 1e-6)
        }
        return sum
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

    /**
     * [b]'s beats at one unchanging tempo, when that explains [beat] (nearly) as well: most songs
     * are made with a computer, and the run of beats may have slipped by half a beat in a quiet
     * part. Else [b] as it is.
     */
    fun even(b: Tracked, beat: FloatArray, bar: FloatArray): Tracked {
        val n = b.times.size
        if (n < 16) return b
        val gaps = DoubleArray(n - 1) { b.times[it + 1] - b.times[it] }.also { it.sort() }
        val middle = gaps[(n - 1) / 2] * Mel.FPS
        // What was heard, a little blurred: the grid's places fall between frames.
        val size = beat.size
        val a = FloatArray(size + 2) { i -> if (i >= size) 0f else 0.5f * beat[i] + 0.25f * beat[max(0, i - 1)] + 0.25f * beat[min(size - 1, i + 1)] }
        /** How likely the beats are that are [p] apart, from [from] until [end]. */
        fun score(p: Double, from: Double, end: Int = size): Double {
            var s = 0.0; var t = from; var k = 0
            while (t < end) { val i = t.toInt(); val f = (t - i).toFloat(); s += a[i] * (1 - f) + a[i + 1] * f; t += p; k++ }
            return s / k
        }
        // The periods tried are [step] apart around [centre], [half] to each side: fine enough that
        // the last beat of the song moves by half a frame from one to the next.
        var centre = middle; var step = 0.5 * middle / size; var half = (middle * 0.025 / step).toInt()
        var best = -1.0; var bi = 0; var bf = 0.0
        val beats = b.times.map { a[(it * Mel.FPS).roundToInt().coerceIn(0, size - 1)] }
        if (size <= SEARCHED) {
            val phases = ceil(middle * 1.025).toInt()
            val all = Array(2 * half + 1) { DoubleArray(phases) }
            Cores.split(all.size, 8) {
                { from, to -> for (i in from until to) { val p = middle + (i - half) * step; for (f in 0 until phases) all[i][f] = if (f < p) score(p, f.toDouble()) else -1.0 } }
            }
            for (i in all.indices) for (f in 0 until phases) if (all[i][f] > best) { best = all[i][f]; bi = i; bf = f.toDouble() }
        } else {
            // In a long mix that takes ages. Ten minutes of it, where the beat is clearest, show the tempo well enough …
            val w0 = (0..size - SEARCHED step SEARCHED / 10).maxByOrNull { w -> beats.indices.sumOf { k -> if (b.times[k] * Mel.FPS - w in 0.0..SEARCHED.toDouble()) beats[k].toDouble() else 0.0 } }!!
            val coarse = 0.5 * middle / SEARCHED
            val wide = (middle * 0.025 / coarse).toInt()
            val phases = ceil(middle * 1.025).toInt()
            val top = DoubleArray(2 * wide + 1); val at = IntArray(2 * wide + 1)
            Cores.split(top.size, 8) {
                { from, to -> for (i in from until to) { val p = middle + (i - wide) * coarse; for (f in 0 until phases) if (f < p) score(p, w0 + f.toDouble(), w0 + SEARCHED).let { if (it > top[i]) { top[i] = it; at[i] = f } } } }
            }
            val i = top.indices.maxByOrNull { top[it] }!!
            centre = middle + (i - wide) * coarse
            // … to look for it in all of the song, from a beat in the middle of them.
            val place = w0 + at[i] + Math.round(SEARCHED / 2 / centre) * centre
            half = (2 * coarse / step).toInt() + 16
            for (k in 16..2 * half - 16) for (d in -4..4) {
                val p = centre + (k - half) * step
                val from = (place + d) % p
                val v = score(p, from)
                if (v > best) { best = v; bi = k; bf = from }
            }
        }
        // The same measure for the beats as they were tracked.
        val moving = beats.sumOf { it.toDouble() } / n
        if (best < STEADY * moving) return b
        // Several grids next to each other fit as well: the middle of them, by where the song's middle beat falls.
        val mid = (size / 2 / middle).toInt()
        val place = (centre + (bi - half) * step) * mid + bf
        var w = 0.0; var sp = 0.0; var sm = 0.0
        for (i in 0..2 * half) {
            val p = centre + (i - half) * step
            for (d in -4..4) {
                val from = place + d - p * mid
                if (abs(i - bi) > 16 || from < 0 || from >= p) continue
                val v = score(p, from)
                if (v > 0.97 * best) { w++; sp += p; sm += place + d }
            }
        }
        val period = if (w > 0) sp / w else centre + (bi - half) * step
        var first = (if (w > 0) sm / w else place) - period * mid
        while (first >= period) first -= period
        while (first < 0) first += period
        val times = generateSequence(first / Mel.FPS) { it + period / Mel.FPS }.takeWhile { it < size.toDouble() / Mel.FPS }.toList().toDoubleArray()
        return bars(times, beat, bar).let { Tracked(it.times, it.place, it.beatsPerBar, it.strength, it.peaked, true) }
    }

    /** Up to this many frames (ten minutes), every tempo and place is tried on the whole song. */
    private const val SEARCHED = 600 * Mel.FPS

    /** An unchanging tempo is believed when its beats are at least this likely next to the tracked ones. */
    private const val STEADY = 0.8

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
        (if (b.even) steadied(b.times, attacks) else steady(b.times, attacks))?.let { (period, first) ->
            // Beat 0 is the first bar line in the song: times[i] sits on grid beat i, bars on i ≡ phase.
            val k = phase + b.beatsPerBar * ceil((-first / period - phase) / b.beatsPerBar - 1e-9)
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

    /**
     * (period, time of beat index 0) of the evenly spaced beats [t], put exactly on the attacks and
     * at a round tempo if they allow it. Null when the band only keeps time roughly: the attacks
     * are here a little early, there a little late.
     */
    private fun steadied(t: DoubleArray, attacks: Attacks): Pair<Double, Double>? {
        val n = t.size
        val at = ArrayList<Double>(); val off = ArrayList<Double>(); val weight = ArrayList<Double>()
        for (i in 0 until n - WIN / 2 step WIN / 2) {
            val e = min(n, i + WIN)
            val (o, w) = attacks.offset(e - i) { j -> t[i + j] }
            at += (i + e - 1) / 2.0; off += o; weight += w
        }
        if (at.isEmpty()) return null
        val period = (t[n - 1] - t[0]) / (n - 1)
        /** How far the attacks are from beats [p] apart: their usual place, and how far most of them are from it. */
        fun fit(p: Double): Triple<Double, Double, Double> {
            val r = at.indices.map { off[it] + (period - p) * at[it] }
            val m = middle(r, weight, 0.5)
            val d = r.map { abs(it - m) }
            return Triple(m, middle(d, weight, 0.5), middle(d, weight, 0.8))
        }
        // Made with a computer at a round tempo, almost always.
        val bpm = 60 / period
        for (step in doubleArrayOf(1.0, 0.5, 0.1)) {
            val p = 60 / (Math.round(bpm / step) * step)
            if (abs(p - period) * n / 2 > 0.030) continue
            val (m, usual, most) = fit(p)
            if (usual <= 0.006 && most <= 0.016) return p to t[0] + m
        }
        // Any other tempo: the line through the attacks.
        val used = BooleanArray(at.size) { true }
        var a = 0.0; var b = 0.0
        repeat(4) {
            val f = weighted(at, off, weight, used); a = f.first; b = f.second
            val d = at.indices.map { abs(off[it] - a - b * at[it]) }
            val usual = middle(d, weight, 0.5)
            for (k in at.indices) used[k] = d[k] <= max(0.010, 3 * usual)
        }
        val d = at.indices.map { abs(off[it] - a - b * at[it]) }
        if (abs(b) * n / 2 > 0.05 || middle(d, weight, 0.5) > 0.007 || middle(d, weight, 0.8) > 0.020) return null
        return period + b to t[0] + a
    }

    /** The value that [share] of the [weight] lies below. */
    private fun middle(v: List<Double>, weight: List<Double>, share: Double): Double {
        val order = v.indices.sortedBy { v[it] }
        val all = weight.sum() * share
        var s = 0.0
        for (i in order) { s += weight[i]; if (s >= all) return v[i] }
        return v[order.last()]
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

