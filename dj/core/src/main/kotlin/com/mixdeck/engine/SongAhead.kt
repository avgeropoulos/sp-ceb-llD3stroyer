package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.round
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Listens ahead in a song for [KeyLock]: keeps the stretch around the play head at a low sample
 * rate, split into its bass and the rest, and finds where hits start (kicks, snares, hats, stabs).
 *
 * It runs on the audio thread, so it reads a hop of about 1.5 ms at a time and never allocates.
 */
internal class SongAhead {

    /** One band of the song, both channels in one. The ring is written twice, so any stretch of it can be read in one go. */
    class Band(size: Int) {
        val x = FloatArray(2 * size)
        val mask = size - 1
        /** Track frames per sample. */
        var step = 1; internal set
        /** The samples known, counted from the start of the song: [from] until [end]. */
        var from = 0; internal set
        var end = 0; internal set
        /** Hits, complete up to sample [sure]. */
        val hits = Hits()
        var sure = 0; internal set
        /** Running total of the squares. */
        private val squares = DoubleArray(size)

        internal fun add(v: Float) {
            val i = end and mask
            x[i] = v; x[i + mask + 1] = v
            end++
            squares[end and mask] = squares[i] + v * v
        }

        /** The mean square of the samples from [a] until [b]. */
        fun power(a: Int, b: Int): Double = if (b <= a) 0.0 else max(0.0, squares[b and mask] - squares[a and mask]) / (b - a)
    }

    /** Hits in order: the track frame each one starts at and how strong it is (how much louder it gets, see [rise]). */
    class Hits {
        private val at = IntArray(HITS)
        private val strength = FloatArray(HITS)
        var from = 0; private set
        var end = 0; private set

        fun at(k: Int) = at[k and (HITS - 1)]
        fun strength(k: Int) = strength[k and (HITS - 1)]

        internal fun clear() { from = 0; end = 0 }

        /** Adds one, or makes it part of the last one if that's less than [near] frames before it. */
        internal fun add(frame: Int, s: Float, near: Int) {
            val k = (end - 1) and (HITS - 1)
            if (end > from && frame - at[k] < near) {
                at[k] = min(at[k], frame); strength[k] = max(strength[k], s)
                return
            }
            at[end and (HITS - 1)] = frame; strength[end and (HITS - 1)] = s
            end++
            if (end - from > HITS) from = end - HITS
        }
    }

    /** The song without its bass, at 6 to 12.5 kHz, and its bass (below about [CROSSOVER]) at a quarter of that. */
    val top = Band(TOP_SIZE)
    val bass = Band(BASS_SIZE)
    /** What's around [CROSSOVER], where both bands have a part of the sound, at the bass's rate. */
    val seam = FloatArray(2 * BASS_SIZE)
    private val seamL = FloatArray(2 * BASS_SIZE)
    private val seamR = FloatArray(2 * BASS_SIZE)
    private val bassL = FloatArray(2 * BASS_SIZE)
    private val bassR = FloatArray(2 * BASS_SIZE)
    private var bassPerFrame = 1.0

    private var rate = 0
    /** Times the track's rate is halved to get to [top]'s. */
    private var halvings = 0
    /** The next hop to read, and samples put in [top]'s ring that still have their bass. */
    private var head = 0
    private var raw = 0

    // Filters: the last samples and the new ones, for each time the rate is halved and for each channel.
    private val stage = Array(MAX_HALVINGS) { Array(2) { FloatArray(HISTORY + (HOP shl MAX_HALVINGS)) } }
    /** Which sample number the first one of a hop is, after each halving (they're a few behind). */
    private val stageAt = IntArray(MAX_HALVINGS + 1)
    private val low = Array(2) { FloatArray(2 * TAPS + BASS_HOP) }
    private val lowTaps = FloatArray(TAPS + 1)
    private val seamTaps = FloatArray(TAPS + 1)
    private var before1 = 0f; private var before2 = 0f

    // The level of each hop in the treble, the middle and the bass, and how far it rises there.
    private val treble = FloatArray(HOPS)
    private val middle = FloatArray(HOPS)
    private val bassPower = FloatArray(HOPS)
    private val bassLevel = FloatArray(HOPS)
    private val trebleRise = FloatArray(HOPS)
    private val middleRise = FloatArray(HOPS)
    private val bassRise = FloatArray(HOPS)
    /** How far the middle and the treble rise above what's just been, whatever came before that, and where both do. */
    private val middleFresh = FloatArray(HOPS)
    private val trebleFresh = FloatArray(HOPS)
    private val bothRise = FloatArray(HOPS)
    /** The song's usual levels, and how many hops they were learned from. */
    private var trebleUsual = 0f; private var middleUsual = 0f; private var bassUsual = 0f
    private var learned = 0
    // The next hops to work out.
    private var riseEnd = 0; private var bassRiseEnd = 0
    private var hitEnd = 0; private var bassHitEnd = 0
    /** The bass's level over the hops before [bassRiseEnd] has to be worked out first. */
    private var fillBass = false

    /** A new song: its usual level isn't known yet. */
    fun reset() { learned = 0 }

    /** Starts listening a little before track frame [frame]. */
    fun start(p: Pcm, frame: Double) {
        if (p.sampleRate != rate) setRate(p.sampleRate)
        head = floor((frame - BACK * rate) / (HOP * top.step)).toInt()
        for (s in stage) for (c in s) c.fill(0f, 0, HISTORY)
        for (c in low) c.fill(0f)
        before1 = 0f; before2 = 0f
        raw = head * HOP + stageAt[halvings]
        bass.end = head * BASS_HOP + stageAt[halvings + 2] - TAPS
        bass.from = bass.end + 2 * TAPS + 4 // before that the filter ran on silence
        top.end = (bass.end + 2) * BASS_STEP
        top.from = (bass.from + 2) * BASS_STEP
        val first = top.from.floorDiv(HOP) + 1
        riseEnd = first + PAST + 1; hitEnd = riseEnd + NEAR
        bassRiseEnd = first + PAST + 14; bassHitEnd = bassRiseEnd + BASS_NEAR
        fillBass = true
        top.hits.clear(); bass.hits.clear()
        top.sure = hitEnd * HOP; bass.sure = bassHitEnd * BASS_HOP
    }

    private fun setRate(r: Int) {
        rate = r
        halvings = 0
        while (halvings < MAX_HALVINGS - 2 && rate shr halvings > 12500) halvings++
        top.step = 1 shl halvings; bass.step = top.step * BASS_STEP
        bassPerFrame = 1.0 / bass.step
        var at = 0
        for (s in 0..halvings + 2) { stageAt[s] = at; at = (at - 5).floorDiv(2) and 1.inv() }
        // Windowed-sinc filters: a low-pass for the bass and, as wide as the step from one band to
        // the other, a band-pass around the crossover.
        val fs = rate.toDouble() / bass.step
        val half = min(TAPS, (1.65 * fs / CROSSOVER_WIDTH).toInt())
        var lowSum = 0.0; var seamSum = 0.0
        for (k in 0..TAPS) {
            val window = if (k <= half) 0.54 + 0.46 * cos(PI * k / (half + 1)) else 0.0
            val l = window * sinc(2 * CROSSOVER / fs * k)
            lowTaps[k] = l.toFloat(); lowSum += if (k == 0) l else 2 * l
            seamTaps[k] = (window * cos(2 * PI * CROSSOVER / fs * k)).toFloat(); seamSum += if (k == 0) window else 2 * window
        }
        for (k in 0..TAPS) {
            lowTaps[k] = (lowTaps[k] / lowSum).toFloat()
            seamTaps[k] = (seamTaps[k] / seamSum).toFloat() // half as loud at the crossover, as either band is there
        }
        learned = 0
    }

    private fun sinc(x: Double) = if (x == 0.0) 1.0 else sin(PI * x) / (PI * x)

    /** Listens on up to track frame [frame], but only [CATCH_UP] hops at a time. */
    fun listen(p: Pcm, frame: Double) {
        var n = min(CATCH_UP, (frame / (HOP * top.step)).toInt() - head)
        while (n-- > 0) readHop(p)
        findHits()
    }

    /** The song's bass, in stereo, at the place [bassAt] was asked for. */
    var left = 0.0; private set
    var right = 0.0; private set

    /**
     * Reads the song's bass at track frame [frame] into [left] and [right], between samples like the
     * deck reads the song, with [more] times what's around the crossover on top.
     */
    fun bassAt(frame: Double, more: Double = 0.0) {
        val at = frame * bassPerFrame
        val i = floor(at).toInt()
        val t = at - i
        val k = (i - 1) and (BASS_SIZE - 1)
        // The curve of [cubic], as each sample's share.
        val a = ((1 - 0.5 * t) * t - 0.5) * t
        val b = (1.5 * t - 2.5) * t * t + 1
        val d = (0.5 * t - 0.5) * t * t
        val c = 1 - a - b - d
        left = a * bassL[k] + b * bassL[k + 1] + c * bassL[k + 2] + d * bassL[k + 3]
        right = a * bassR[k] + b * bassR[k + 1] + c * bassR[k + 2] + d * bassR[k + 3]
        if (more == 0.0) return
        left += more * (a * seamL[k] + b * seamL[k + 1] + c * seamL[k + 2] + d * seamL[k + 3])
        right += more * (a * seamR[k] + b * seamR[k + 1] + c * seamR[k + 2] + d * seamR[k + 3])
    }

    /** How alike the song is at track frames [a] and [b] around the crossover: 1 = in step, 0 = nothing in common, -1 = opposite waves. */
    fun inStep(a: Double, b: Double): Double {
        val back = (0.012 * rate / bass.step).toInt(); val n = (0.036 * rate / bass.step).toInt()
        val i = round(a * bassPerFrame).toInt() - back; val j = i + round((b - a) * bassPerFrame).toInt()
        if (min(i, j) < bass.from || max(i, j) + n >= bass.end) return 1.0
        val x = i and bass.mask; val y = j and bass.mask
        var xy = 0f; var xx = 0f; var yy = 0f
        for (k in 0 until n) { val u = seam[x + k]; val v = seam[y + k]; xy += u * v; xx += u * u; yy += v * v }
        return (xy / (sqrt(xx * yy) + 1e-9f)).toDouble()
    }

    // ------------------------------------------------------------------------------ reading a hop

    private fun readHop(p: Pcm) {
        val n = HOP * top.step
        val first = head * n
        val l = stage[0][0]; val r = stage[0][1]
        val skip = max(1, top.step / 4) - 1
        var bent = 0f // how much the wave bends from frame to frame: the treble
        for (i in 0 until n) {
            val f = first + i
            var a = 0f; var b = 0f
            if (f >= 0 && f < p.frames) { a = p.left(f); b = p.right(f) }
            l[HISTORY + i] = a; r[HISTORY + i] = b
            if (i and skip == 0) {
                val m = a + b
                val d = m - 2 * before1 + before2
                before2 = before1; before1 = m
                bent += d * d
            }
        }
        treble[head and (HOPS - 1)] = sqrt(bent / (n / (skip + 1))) * 0.5f

        // Halve the rate down to the top's, then twice more for the bass.
        var size = n
        for (s in 0 until halvings + 2) {
            if (s == halvings) {
                for (i in 0 until size) top.x[(raw + i) and top.mask] = stage[s][0][HISTORY + i] * LEFT + stage[s][1][HISTORY + i] * RIGHT
                raw += size
            }
            for (c in 0..1) {
                val x = stage[s][c]
                if (s == halvings + 1) halve(x, size, s, low[c], 2 * TAPS) else halve(x, size, s, stage[s + 1][c], HISTORY)
                System.arraycopy(x, size, x, 0, HISTORY)
            }
            size = size shr 1
        }
        splitBass()
        head++

        // Take the bass out of the top, as far as it's known by now.
        val until = min(raw, (bass.end - 2) * BASS_STEP)
        while (top.end < until) {
            val k = ((top.end shr 2) - 1) and bass.mask; val q = (top.end and 3) * 4
            top.add(top.x[top.end and top.mask] -
                (QUARTERS[q] * bass.x[k] + QUARTERS[q + 1] * bass.x[k + 1] + QUARTERS[q + 2] * bass.x[k + 2] + QUARTERS[q + 3] * bass.x[k + 3]))
            if (top.end and (HOP - 1) == 0) middle[((top.end shr 4) - 1) and (HOPS - 1)] = sqrt(top.power(top.end - HOP, top.end)).toFloat()
        }
        top.from = max(top.from, raw - top.mask)
        bass.from = max(bass.from, bass.end - bass.mask)
    }

    /** Keeps every other sample of [x] (its [n] new ones come after [HISTORY] old ones) through an 11-tap half-band filter. */
    private fun halve(x: FloatArray, n: Int, s: Int, to: FloatArray, at: Int) {
        var i = HISTORY + 2 * stageAt[s + 1] - stageAt[s]
        for (k in 0 until n / 2) {
            to[at + k] = 0.5f * x[i] + 0.29296875f * (x[i - 1] + x[i + 1]) - 0.048828125f * (x[i - 3] + x[i + 3]) + 0.005859375f * (x[i - 5] + x[i + 5])
            i += 2
        }
    }

    /** The next [BASS_HOP] samples of the bass and of what's around the crossover. */
    private fun splitBass() {
        val a = low[0]; val b = low[1]
        for (n in 0 until BASS_HOP) {
            val c = TAPS + n
            var l = lowTaps[0] * a[c]; var r = lowTaps[0] * b[c]; var sl = seamTaps[0] * a[c]; var sr = seamTaps[0] * b[c]
            for (k in 1..TAPS) {
                val x = a[c - k] + a[c + k]; val y = b[c - k] + b[c + k]
                l += lowTaps[k] * x; r += lowTaps[k] * y; sl += seamTaps[k] * x; sr += seamTaps[k] * y
            }
            val i = bass.end and bass.mask; val j = i + BASS_SIZE
            bassL[i] = l; bassL[j] = l; bassR[i] = r; bassR[j] = r
            seamL[i] = sl; seamL[j] = sl; seamR[i] = sr; seamR[j] = sr
            val s = sl * LEFT + sr * RIGHT; seam[i] = s; seam[j] = s
            bass.add(l * LEFT + r * RIGHT)
            if (bass.end and (BASS_HOP - 1) == 0) bassPower[((bass.end shr 2) - 1) and (HOPS - 1)] = bass.power(bass.end - BASS_HOP, bass.end).toFloat()
        }
        System.arraycopy(a, BASS_HOP, a, 0, 2 * TAPS)
        System.arraycopy(b, BASS_HOP, b, 0, 2 * TAPS)
    }

    // ------------------------------------------------------------------------------ hits

    /** Finds the hits in what was read: the biggest rise in level around, well above everything just before it. */
    private fun findHits() {
        val m = HOPS - 1
        val known = min(head, top.end.floorDiv(HOP))
        while (riseEnd + 1 < known) {
            val j = riseEnd++
            middleUsual = learn(middleUsual, middle[(j + 1) and m]); trebleUsual = learn(trebleUsual, treble[(j + 1) and m])
            middleRise[j and m] = jump(middle, j, middleUsual); trebleRise[j and m] = jump(treble, j, trebleUsual)
            middleFresh[j and m] = rise(middle, j, middleUsual, FRESH)
            trebleFresh[j and m] = if (treble[j and m] > TREBLY * middle[j and m]) rise(treble, j, trebleUsual, FRESH) else 0f
            val a = (j - 2) and m; val b = (j - 1) and m; val c = j and m
            bothRise[b] = min(max(middleFresh[a], max(middleFresh[b], middleFresh[c])), max(trebleFresh[a], max(trebleFresh[b], trebleFresh[c])))
            learned++
        }
        // The bass's level over 12 hops (17 ms), so that its own waves don't look like hits.
        val knownBass = bass.end.floorDiv(BASS_HOP)
        while (bassRiseEnd + 12 < knownBass) {
            val j = bassRiseEnd++
            if (fillBass) { for (k in j - PAST - 6..j + 6) bassLevel[k and m] = bassAround(k); fillBass = false }
            bassLevel[(j + 7) and m] = bassAround(j + 7)
            bassUsual = learn(bassUsual, bassLevel[(j + 7) and m])
            bassRise[j and m] = rise(bassLevel, j, bassUsual + LEAK * middleUsual, BASS_KEEP, 6)
        }
        val near = (0.010 * rate).toInt()
        val hop = HOP * top.step
        while (hitEnd + NEAR < riseEnd) {
            val j = hitEnd++
            if (middleRise[j and m] >= SHARP && isPeak(middleRise, j, NEAR)) top.hits.add(startOf(middle, j) * hop, middleRise[j and m], near)
            if (bothRise[j and m] >= BOTH && isPeak(bothRise, j, NEAR)) {
                // It starts where the one that rises most does: a chord may happen to swell just before a hat.
                val a = steepest(middleFresh, j); val b = steepest(trebleFresh, j)
                val start = if (trebleFresh[b and m] > middleFresh[a and m]) startOf(treble, b) else startOf(middle, a)
                top.hits.add(start * hop, bothRise[j and m], near)
            }
            if (trebleRise[j and m] >= SHARP && isPeak(trebleRise, j, NEAR)) top.hits.add(startOf(treble, j) * hop, trebleRise[j and m] * 0.8f, near)
        }
        while (bassHitEnd + BASS_NEAR < bassRiseEnd && bassHitEnd + NEAR < hitEnd) {
            val j = bassHitEnd++
            if (bassRise[j and m] < CLICK_SHARP || !isPeak(bassRise, j, BASS_NEAR)) continue
            // The bass is slow to rise, but a kick's click tells exactly when it starts, and that it is one.
            var at = j * hop - (0.003 * rate).toInt(); var click = 0f
            for (k in top.hits.from until top.hits.end) {
                val d = top.hits.at(k) - j * hop
                if (d > -0.015 * rate && d < 0.012 * rate && top.hits.strength(k) > click) { click = top.hits.strength(k); at = top.hits.at(k) }
            }
            if (click > 0 || bassRise[j and m] >= BASS_SHARP) bass.hits.add(at, bassRise[j and m], near)
        }
        top.sure = hitEnd * HOP; bass.sure = bassHitEnd * BASS_HOP
    }

    private fun bassAround(j: Int): Float {
        var s = 0f
        for (k in j - 6..j + 5) s += bassPower[k and (HOPS - 1)]
        return sqrt(s / 12)
    }

    private fun learn(usual: Float, now: Float) = usual + (now - usual) * (if (learned < 60) 1f / (learned + 1) else 0.004f)

    /**
     * How much louder it gets at hop [j] than it was in the [PAST] hops before, as a logarithm: 0.7 is
     * twice as loud. Louder than the loudest of them, not their average, as notes sounding together
     * beat against each other and that isn't a hit. Each hop further back counts only [keep] times as
     * much. A fifth of the song's [usual] level goes on both sides, so that next to nothing in a
     * quiet moment isn't a hit either. Levels taken over several hops see a hit coming [reach] hops
     * before it's there.
     */
    private fun rise(level: FloatArray, j: Int, usual: Float, keep: Float, reach: Int = 0): Float {
        val m = HOPS - 1
        var past = 0f; var share = 1f
        for (k in 3..PAST) { past = max(past, level[(j - reach - k) and m] * share); share *= keep }
        val now = (level[(j + reach) and m] + level[(j + reach + 1) and m]) * 0.5f
        val floor = 0.2f * usual + 1e-5f
        return if (now > 1.2f * past) ln((now + floor) / (past + floor)) else 0f
    }

    /**
     * [rise], or how far hop [j] stands out from the [CALM] hops before it, whichever is more: a hit can
     * come right after a louder sound has stopped. Notes that beat against each other dip only for a
     * moment, so they don't stand out as much, and that takes [LESS] more.
     */
    private fun jump(level: FloatArray, j: Int, usual: Float): Float {
        val m = HOPS - 1
        var calm = 0f
        for (k in 2..CALM + 1) calm += level[(j - k) and m] / CALM
        val a = level[j and m]; val b = level[(j + 1) and m]
        val floor = 0.2f * usual + 1e-5f
        return max(rise(level, j, usual, 1f), ln(((a + b + 2 * max(a, b)) * 0.25f + floor) / (calm + floor)) - LESS)
    }

    private fun isPeak(a: FloatArray, j: Int, around: Int): Boolean {
        val m = HOPS - 1; val v = a[j and m]
        for (k in 1..around) if (a[(j - k) and m] >= v || a[(j + k) and m] > v) return false
        return true
    }

    /** Which of hop [j] and its neighbours has the biggest [rise]. */
    private fun steepest(rise: FloatArray, j: Int): Int {
        val m = HOPS - 1
        val k = if (rise[(j - 1) and m] > rise[j and m]) j - 1 else j
        return if (rise[(j + 1) and m] > rise[k and m]) j + 1 else k
    }

    /** The hop where the hit whose level jumps at hop [j] starts: the first one a fifth of the way up. */
    private fun startOf(level: FloatArray, j: Int): Int {
        val m = HOPS - 1
        var before = 0f
        for (k in 6..12) before += level[(j - k) and m] / 7
        val enough = before + 0.2f * (max(level[j and m], level[(j + 1) and m]) - before)
        var k = j
        while (k > j - 6 && level[(k - 1) and m] > enough) k--
        return k
    }

    companion object {
        /**
         * How much of each channel is in the sound that's compared. Not the same, as what's opposite in
         * the two (wide pads and voices) would cancel out, and then nobody would notice that it warbles.
         */
        private const val LEFT = 0.7f
        private const val RIGHT = 0.3f

        /** Seconds kept behind the place it starts listening at. */
        private const val BACK = 0.075
        /** Hops read at a time at most: one is enough to keep up at normal speed. */
        private const val CATCH_UP = 8

        /** Where the bass ends, and how many Hz it takes to fade out there. */
        const val CROSSOVER = 200.0
        private const val CROSSOVER_WIDTH = 120.0

        /** A hop in [top]'s samples and in [bass]'s, and [top] samples per [bass] one. */
        private const val HOP = 16
        private const val BASS_STEP = 4
        private const val BASS_HOP = HOP / BASS_STEP

        // Ring sizes (powers of two): a third of a second of sound, and the levels of twice that.
        private const val TOP_SIZE = 4096
        private const val BASS_SIZE = 1024
        private const val HOPS = 512
        private const val HITS = 64

        private const val MAX_HALVINGS = 7
        private const val HISTORY = 16
        /** Half the length of the bass filter. */
        private const val TAPS = 48

        /** Hops (29 ms) a hit has to rise above, and hops around it in which only the biggest rise counts. */
        private const val PAST = 20
        private const val NEAR = 12
        private const val BASS_NEAR = 18
        /** How big a [jump] makes a hit, and hops it's compared with the average of. */
        private const val SHARP = 0.6f
        private const val CALM = 10
        private const val LESS = 0.4f
        /** A smaller one will do when the middle and the treble, if there is any, rise at once: notes don't do that. */
        private const val BOTH = 0.4f
        private const val FRESH = 0.9f
        private const val TREBLY = 0.02f
        /** The same for the bass, by itself or with a click; and what of the rest of the song may leak into it. */
        private const val BASS_SHARP = 0.45f
        private const val CLICK_SHARP = 0.2f
        private const val BASS_KEEP = 0.98f
        private const val LEAK = 0.02f

        /** A smooth curve through four samples, read [t] of the way from [y1] to [y2] (the same curve as [Deck]'s). */
        fun cubic(y0: Double, y1: Double, y2: Double, y3: Double, t: Double): Double {
            val c1 = 0.5 * (y2 - y0)
            val c2 = y0 - 2.5 * y1 + 2 * y2 - 0.5 * y3
            val c3 = 0.5 * (y3 - y0) + 1.5 * (y1 - y2)
            return ((c3 * t + c2) * t + c1) * t + y1
        }

        /** [cubic]'s share of each sample at 0, 1/4, 1/2 and 3/4 of the way. */
        private val QUARTERS = FloatArray(16) { i ->
            val k = i % 4
            cubic(if (k == 0) 1.0 else 0.0, if (k == 1) 1.0 else 0.0, if (k == 2) 1.0 else 0.0, if (k == 3) 1.0 else 0.0, i / 4 / 4.0).toFloat()
        }
    }
}
