package com.mixdeck.engine

import com.mixdeck.engine.SongMap.Kind
import kotlin.math.ceil
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/**
 * Finds a song's parts ([SongMap]) from its spectrogram and beat grid: measures every bar, splits
 * the song where the music changes, and names the parts by how full they sound.
 */
internal object SongMapper {
    /** What [SoundNet] hears per frame, in this order: singing, drums (and bass guitar, which isn't used). */
    const val VOICE = 0
    const val DRUMS = 1

    /** A part is at most this many bars (longer ones are split where they change most). */
    private const val LONGEST = 40

    /**
     * The map of a song with spectrogram [mel] on [grid] (its tempo and beats; the rest isn't
     * used). [heard] is the likelihood of singing and drums ([VOICE], [DRUMS]) at [heardFps] a
     * second. Null without a beat, or for less than four bars.
     */
    fun map(mel: Array<FloatArray>, heard: Array<FloatArray>, heardFps: Double, grid: TrackAnalysis, durationSec: Double): SongMap? {
        if (grid.bpm <= 0) return null
        val first = floor(grid.beatAt(0.0) / 4 + 1e-6).toInt()
        val n = ceil(grid.beatAt(durationSec) / 4 - 1e-6).toInt() - first
        if (n < 4) return null
        val edges = DoubleArray(n + 1) { grid.secOf(4.0 * (first + it)).coerceIn(0.0, durationSec) }

        val bars = Bars(mel, edges)
        val voice = clear(perBar(heard[VOICE], heardFps, edges))
        val drums = clear(perBar(heard[DRUMS], heardFps, edges))

        // The song itself: without silence before and after it.
        val ref = percentile(bars.level, 0.85)
        // The low end, next to the song's bass-heavy bars.
        val low = percentile(bars.low, 0.85)
        val bass = FloatArray(n) { (1 + (bars.low[it] - low) / LOW_RANGE).toFloat().coerceIn(0f, 1f) }
        var from = 0; var to = n
        while (to - from > 4 && bars.level[from] < ref - SILENT) from++
        while (to - from > 4 && bars.level[to - 1] < ref - SILENT) to--

        val cuts = split(bars, voice, drums, bass, from, to)
        val kinds = name(cuts, bars, voice, drums, bass, percentile(bars.level.copyOfRange(from, to), 0.85))
        val sections = ArrayList<SongMap.Section>()
        fun add(kind: Kind, a: Int, b: Int) {
            if (b <= a) return
            val last = sections.lastOrNull()
            // Bits too short to be a part of their own belong to the same kind of part before them.
            if (last != null && last.kind == kind && (b - a < 4 || last.bars < 4)) sections[sections.size - 1] = last.copy(end = first + b)
            else sections += SongMap.Section(kind, first + a, first + b)
        }
        add(Kind.INTRO, 0, from)
        for (i in kinds.indices) add(kinds[i], cuts[i], cuts[i + 1])
        add(Kind.OUTRO, to, n)
        return SongMap(
            first, FloatArray(n) { (1 + (bars.level[it] - ref) / SongMap.LOUD_RANGE_DB).toFloat().coerceIn(0f, 1f) },
            drums, bass, voice, sections,
        )
    }

    /** Per bar: the average spectrum in 32 bands, the attacks in 8, and the level in dB: of everything, and of the lowest notes. */
    private class Bars(mel: Array<FloatArray>, edges: DoubleArray) {
        val n = edges.size - 1
        val tone = Array(n) { DoubleArray(32) }
        val hits = Array(n) { DoubleArray(8) }
        val level = DoubleArray(n) { SILENCE }
        val low = DoubleArray(n) { SILENCE }

        init {
            Cores.split(n, 8) { { from, to -> for (i in from until to) hear(mel, edges, i) } }
        }

        /** Bar [i]. */
        private fun hear(mel: Array<FloatArray>, edges: DoubleArray, i: Int) {
            val frames = mel[0].size
            val a = min(frames - 1, (edges[i] * Mel.FPS).toInt()); val b = min(frames, max(a + 1, (edges[i + 1] * Mel.FPS).toInt()))
            val len = b - a
            var power = 0.0; var lowPower = 0.0
            for (m in mel.indices) {
                val x = mel[m]
                var s = 0.0; var f = 0.0
                for (t in a until b) {
                    s += x[t]
                    if (t >= 2) { val d = x[t] - x[t - 2]; if (d > 0) f += d }
                    val amp = Mel.amplitude(x[t]); power += amp * amp
                    if (m < LOW_BANDS) lowPower += amp * amp
                }
                tone[i][m * 32 / mel.size] += s / len / (mel.size / 32)
                hits[i][m * 8 / mel.size] += f / len / (mel.size / 8)
            }
            level[i] = 10 * log10(power / len + 1e-9)
            low[i] = 10 * log10(lowPower / len + 1e-9)
        }
    }

    private const val SILENCE = -90.0
    /** The low end: the bands up to about 160 Hz. */
    private const val LOW_BANDS = 5
    /** This many dB below its usual level, the low end is gone. */
    private const val LOW_RANGE = 15.0
    /** A bar this many dB below the song's loud parts is silence. */
    private const val SILENT = 30.0

    private fun perBar(p: FloatArray, fps: Double, edges: DoubleArray) = FloatArray(edges.size - 1) { i ->
        val a = min(p.size - 1, (edges[i] * fps).toInt()); val b = min(p.size, max(a + 1, (edges[i + 1] * fps).toInt()))
        var s = 0f
        for (t in a until b) s += p[t]
        s / (b - a)
    }

    /**
     * Yes or no from what was heard in each bar. How sure the network is differs from song to song,
     * so it goes by the song's own clearest bars; and singing or drums rarely come for a single bar.
     * (On full songs with known tracks this is right for 89% of the bars for singing and 94% for drums.)
     */
    private fun clear(v: FloatArray): FloatArray {
        val top = max(0.4, percentile(DoubleArray(v.size) { v[it].toDouble() }, 0.9))
        return FloatArray(v.size) { i ->
            val x = (0.5 * v[i] + 0.25 * v[max(0, i - 1)] + 0.25 * v[min(v.size - 1, i + 1)]) / top
            (1 / (1 + exp(-(x - 0.37) * 9))).toFloat()
        }
    }

    /**
     * Splits bars [from] until [to] where the music changes: the split with the least variation
     * inside each part, where every part has a price that's lowest for whole 8-bar phrases.
     */
    private fun split(bars: Bars, voice: FloatArray, drums: FloatArray, bass: FloatArray, from: Int, to: Int): IntArray {
        val n = to - from
        val dims = 32 + 8 + 1 + 3
        val v = Array(n) { DoubleArray(dims) }
        // Each group of measurements scaled to its own spread over the song, then weighted.
        fun group(at: Int, size: Int, weight: Double, get: (Int, Int) -> Double) {
            val mean = DoubleArray(size) { d -> var s = 0.0; for (i in 0 until n) s += get(from + i, d); s / n }
            var all = 0.0; var sq = 0.0
            for (i in 0 until n) for (d in 0 until size) { val x = get(from + i, d); all += x; sq += x * x }
            val k = (n * size).toDouble()
            val sd = sqrt(max(1e-9, sq / k - (all / k) * (all / k)))
            for (i in 0 until n) for (d in 0 until size) v[i][at + d] = (get(from + i, d) - mean[d]) / sd * weight / sqrt(size.toDouble())
        }
        group(0, 32, 1.5) { i, d -> bars.tone[i][d] }
        group(32, 8, 1.1) { i, d -> bars.hits[i][d] }
        for (i in 0 until n) {
            v[i][40] = bars.level[from + i].coerceAtLeast(-60.0) / 3.0 * 1.2
            v[i][41] = voice[from + i] * HEARD_WEIGHT; v[i][42] = drums[from + i] * HEARD_WEIGHT; v[i][43] = bass[from + i] * HEARD_WEIGHT
        }
        val sum = Array(n + 1) { DoubleArray(dims) }; val sq = DoubleArray(n + 1)
        for (i in 0 until n) { var s = 0.0; for (d in 0 until dims) { sum[i + 1][d] = sum[i][d] + v[i][d]; s += v[i][d] * v[i][d] }; sq[i + 1] = sq[i] + s }
        fun spread(a: Int, b: Int): Double {
            var m = 0.0
            for (d in 0 until dims) { val x = sum[b][d] - sum[a][d]; m += x * x }
            return sq[b] - sq[a] - m / (b - a)
        }
        val best = DoubleArray(n + 1) { Double.POSITIVE_INFINITY }; val back = IntArray(n + 1)
        best[0] = 0.0
        for (j in 1..n) for (i in max(0, j - LONGEST) until j) {
            var p = price(j - i)
            if (j == n) p = min(p, 1.5) // the last part ends where the song does
            if (i == 0) p = min(p, 2.0) // the first may start with a pick-up
            val c = best[i] + spread(i, j) + PART_PRICE + p
            if (c < best[j]) { best[j] = c; back[j] = i }
        }
        val cuts = ArrayList<Int>()
        var j = n
        while (j > 0) { cuts += from + j; j = back[j] }
        cuts += from
        return cuts.reversed().toIntArray()
    }

    private const val PART_PRICE = 7.5
    private const val HEARD_WEIGHT = 3.2

    private fun price(bars: Int): Double = when {
        bars < 2 -> 14.0
        bars < 3 -> 10.0
        bars < 4 -> 8.0
        bars % 8 == 0 -> 0.0
        bars % 4 == 0 -> 1.2
        bars % 2 == 0 -> 3.0
        else -> 4.0
    }

    private class Part(val start: Int, val end: Int, val level: Double, val drums: Double, val bass: Double, val voice: Double, val top: Double) {
        val bars get() = end - start
        /** Something that belongs to a full arrangement is missing. */
        val thin get() = level < -3.5 || drums < 0.35 || bass < 0.25
    }

    /** What each part between [cuts] is. [ref]: the level of the song's loud parts. */
    private fun name(cuts: IntArray, bars: Bars, voice: FloatArray, drums: FloatArray, bass: FloatArray, ref: Double): Array<Kind> {
        val from = cuts.first(); val to = cuts.last(); val n = to - from
        val treble = DoubleArray(bars.n) { i -> (5 until 8).sumOf { bars.hits[i][it] } / 3 }
        val loudTreble = percentile(treble.copyOfRange(from, to), 0.85) + 1e-9
        fun mean(a: FloatArray, s: Int, e: Int): Double { var x = 0.0; for (i in s until e) x += a[i]; return x / (e - s) }
        fun mean(a: DoubleArray, s: Int, e: Int): Double { var x = 0.0; for (i in s until e) x += a[i]; return x / (e - s) }
        val parts = List(cuts.size - 1) { val s = cuts[it]; val e = cuts[it + 1]
            Part(s, e, mean(bars.level, s, e) - ref, mean(drums, s, e), mean(bass, s, e), mean(voice, s, e), mean(treble, s, e) / loudTreble) }
        val k = parts.size
        val kind = Array(k) { Kind.VERSE }
        val sung = mean(voice, from, to) > 0.25

        // From the start: everything before the song has really begun (its first words, or its full beat).
        var i = 0
        while (i < k - 1 && parts[i].end - from <= max(4.0, 0.3 * n)) {
            val p = parts[i]
            if (p.thin && (p.voice < 0.4 || p.level < -6) || sung && p.voice < 0.35) kind[i++] = Kind.INTRO else break
        }
        val firstPart = i
        // From the end: what's left when the singing or the full beat is over.
        var j = k - 1
        while (j > firstPart && parts[j].start - from >= min(n - 4.0, 0.7 * n)) {
            val p = parts[j]
            if (p.thin || sung && p.voice < 0.35) kind[j--] = Kind.OUTRO else break
        }
        val lastPart = j
        for (x in firstPart + 1 until lastPart) {
            val p = parts[x]
            // Loud parts aren't breaks, even when the drums can't be made out behind the guitars.
            if (p.level < -4.5 || p.level < -2.2 && (p.drums < 0.3 || p.bass < 0.2)) kind[x] = Kind.BREAK
        }
        // How full the rest sounds: level, singing, the top end. The fullest parts are the choruses / drops.
        val rest = (firstPart..lastPart).filter { kind[it] == Kind.VERSE }
        if (rest.isNotEmpty()) {
            val full = rest.map { val p = parts[it]; p.level + (if (sung) 1.2 * p.voice else 0.0) + 1.5 * min(1.2, p.top) }
            val long = rest.indices.filter { parts[rest[it]].bars >= 4 }.ifEmpty { rest.indices.toList() }
            val hi = long.maxOf { full[it] }; val lo = long.minOf { full[it] }
            if (hi - lo >= 1.0) {
                val th = hi - max(0.7, 0.45 * (hi - lo))
                for (x in rest.indices) if (full[x] >= th) kind[rest[x]] = Kind.PEAK
            }
        }
        for (x in firstPart until lastPart) {
            val p = parts[x]
            // A build-up grows: louder, or busier at the top, towards its end.
            val third = max(1, p.bars / 3)
            val grows = p.bars >= 2 && (mean(bars.level, p.end - third, p.end) > mean(bars.level, p.start, p.start + third) + 1.0 ||
                mean(treble, p.end - third, p.end) > 1.3 * mean(treble, p.start, p.start + third) + 0.05 * loudTreble)
            if (kind[x + 1] == Kind.PEAK && (kind[x] == Kind.VERSE || kind[x] == Kind.BREAK) && p.bars <= 16 && grows && p.bass < 0.4 && p.level < parts[x + 1].level - 1.5) kind[x] = Kind.BUILD
        }
        return kind
    }

    private fun percentile(v: DoubleArray, q: Double): Double = v.sorted()[min(v.size - 1, (v.size * q).toInt())]
}
