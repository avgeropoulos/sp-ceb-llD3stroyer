package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.round
import kotlin.math.sqrt

/**
 * Key lock (master tempo) for one deck: the play head moves at the song's new tempo while the sound
 * keeps the pitch it should have.
 *
 * The recording itself is played, at the speed that gives that pitch, in long untouched pieces. The
 * play head moves a little faster or slower than that, so every so often the sound hops back to it
 * with a short crossfade. What keeps the hops from being heard:
 *
 * - Hits (kicks, snares, hats, stabs) are found a quarter of a second ahead ([SongAhead]). Hops go
 *   between them, so each is heard once and whole, and they're made so that the sound is right on
 *   the play head when the next hit comes: a synced blend stays tight.
 * - Where to hop and how far is chosen by comparing the sound with itself: the two pieces that are
 *   faded into each other should be as alike as possible, whole waves of a steady note apart.
 * - The bass, below about 200 Hz, hops by itself: its long waves need longer hops than the rest.
 *
 * It all happens on the audio thread, a little every [TICK] samples, without allocating.
 */
internal class KeyLock(private val sr: Int) {

    /** What the deck wants from key lock. [HOME]: nothing, but it can hand over when it won't be heard, as vinyl sounds the same. */
    enum class Want { VINYL, KEY, HOME }

    /** Key lock's reader is heard (or still fades back to vinyl). */
    var active = false; private set
    /** This sample's sound, set by [next]. */
    var left = 0.0; private set
    var right = 0.0; private set
    /** How much of the vinyl reader belongs in the sound now: 0 while key lock plays, rising to 1 as it hands over. */
    var vinyl = 0.0; private set

    /** Where one band of the song is read, in track frames, and the piece it's fading out of. */
    private class Reader {
        var at = 0.0
        var old = 0.0
        /** Samples left in the crossfade from [old] to [at]. */
        var fade = 0
        var fadeLen = 1
        /** How alike the two pieces are, 0..1: unlike ones need more gain halfway through the fade. */
        var alike = 0.0

        /** It reads what the play head is at, give or take half a frame. */
        fun isAt(pos: Double) = fade == 0 && abs(at - pos) < 0.5
        fun put(pos: Double) { at = pos; fade = 0 }
        fun set(o: Reader) { at = o.at; old = o.old; fade = o.fade; fadeLen = o.fadeLen; alike = o.alike }
    }

    /** A whole sound: the bass and everything above it. */
    private class Voice {
        val bass = Reader()
        val top = Reader()
        /**
         * How much louder both play what's around the crossover, where each has a part of the sound: read at
         * different places the parts don't add up like they do in the song, and that would leave a dip.
         */
        var fill = 0.0
        /** Both read the same place, so it's just the song as recorded. */
        val whole get() = top.at == bass.at && top.fade == 0 && bass.fade == 0 && fill == 0.0

        fun put(pos: Double) { bass.put(pos); top.put(pos); fill = 0.0 }
        fun set(o: Voice) { bass.set(o.bass); top.set(o.top); fill = o.fill }
    }

    private val now = Voice()
    /** What [now]'s fill glides to. */
    private var fillTo = 0.0
    private val fillGlide = 1 - exp(-1.0 / (0.004 * sr))
    /** What was playing before a jump, and the samples left of the crossfade out of it. */
    private val before = Voice()
    private var swap = 0
    private var swapLen = 1

    /** Read speed (the pitch) in track frames per output sample, gliding to [speedTo]. */
    private var speed = 1.0
    private var speedTo = 1.0
    private val glide = 1 - exp(-1.0 / (0.012 * sr))
    /** Samples left of the fade back to vinyl. */
    private var leaving = 0
    private val leaveLen = (sr * 0.007).toInt()
    private val jumpLen = (sr * 0.005).toInt()
    private val loopLen = (sr * 0.006).toInt()

    private var rate = 44100
    private val ahead = SongAhead()
    /** Start listening ahead (again) once the sound from before a jump, which still needs what was heard, is gone. */
    private var listenAgain = false
    /** The play head was moved, so the sound has to jump after it. */
    private var elsewhere = false
    /** The loop end that the start of the loop is already fading in for, or 0. */
    private var wrapAt = 0.0

    private val topHops = Hopper(ahead.top, Style(fade = 10.0, compare = 12.0, hold = 15.0, drift = 10.0, slack = 2.5, close = 1.5, strict = 1.5, grid = 4, lagStep = 2, lagsPerTick = 12))
    private val bassHops = Hopper(ahead.bass, Style(fade = 18.0, compare = 20.0, hold = 40.0, drift = 14.0, slack = 4.0, close = 3.0, strict = 2.0, grid = 1, lagStep = 1, lagsPerTick = 24))
    private val sums = FloatArray(STARTS + WINDOW)

    /** A new song, or none: silence, and nothing known. */
    fun reset() {
        active = false; vinyl = 0.0; leaving = 0; swap = 0
        ahead.reset()
    }

    // ------------------------------------------------------------------------------ the sound

    /** Reads one sample into [left] and [right] and moves on. Only while [active]. [pos] is the play head. */
    fun next(p: Pcm, pos: Double) {
        if (speed != speedTo) {
            speed += (speedTo - speed) * glide
            if (abs(speed - speedTo) < 1e-7) speed = speedTo
        }
        if (topHops.ready && now.top.at >= topHops.at) hop(now.top, topHops, pos)
        if (bassHops.ready && now.bass.at >= bassHops.at) hop(now.bass, bassHops, pos)
        if (now.fill != fillTo) {
            now.fill += (fillTo - now.fill) * fillGlide
            if (abs(now.fill - fillTo) < 1e-4) now.fill = fillTo
        }
        play(p, now)
        if (swap > 0) {
            val l = left; val r = right
            play(p, before)
            val w = ease(1 - (swap - 0.5) / swapLen)
            left = left * (1 - w) + l * w
            right = right * (1 - w) + r * w
            swap--
        }
        if (leaving > 0) {
            vinyl = ease(1 - (leaving - 0.5) / leaveLen)
            if (--leaving == 0) active = false
        }
    }

    private fun hop(r: Reader, h: Hopper, pos: Double) {
        h.ready = false
        r.old = r.at
        r.at = if (h.home) pos else r.at + h.lag
        // At the song's own pitch the reader sits on whole frames, so the recording comes out untouched.
        if (!h.home && speedTo == 1.0) r.at = round(r.at)
        r.fade = h.fade; r.fadeLen = h.fade; r.alike = h.alike
    }

    private fun play(p: Pcm, v: Voice) {
        val t = v.top; val b = v.bass
        read(p, t.at)
        if (v.whole) {
            left = readL; right = readR
            t.at += speed; b.at = t.at
            return
        }
        // Everything above the bass is the song minus its bass, where the top is read.
        val fill = v.fill
        ahead.bassAt(t.at, -fill)
        var l = readL - ahead.left; var r = readR - ahead.right
        if (t.fade > 0) {
            read(p, t.old); ahead.bassAt(t.old, -fill)
            val w = ease(1 - (t.fade - 0.5) / t.fadeLen); val g = level(w, t.alike)
            l = (l * w + (readL - ahead.left) * (1 - w)) * g
            r = (r * w + (readR - ahead.right) * (1 - w)) * g
            t.fade--; t.old += speed
        }
        ahead.bassAt(b.at, fill)
        var bl = ahead.left; var br = ahead.right
        if (b.fade > 0) {
            ahead.bassAt(b.old, fill)
            val w = ease(1 - (b.fade - 0.5) / b.fadeLen); val g = level(w, b.alike)
            bl = (bl * w + ahead.left * (1 - w)) * g
            br = (br * w + ahead.right * (1 - w)) * g
            b.fade--; b.old += speed
        }
        left = l + bl; right = r + br
        t.at += speed; b.at += speed
    }

    private var readL = 0.0
    private var readR = 0.0

    /** The recording at [pos], between frames like the vinyl reader does it, with silence before and after the song. */
    private fun read(p: Pcm, pos: Double) {
        val i = floor(pos).toInt()
        val t = pos - i
        if (i < 1 || i + 2 >= p.frames) {
            readL = SongAhead.cubic(leftOr0(p, i - 1), leftOr0(p, i), leftOr0(p, i + 1), leftOr0(p, i + 2), t)
            readR = SongAhead.cubic(rightOr0(p, i - 1), rightOr0(p, i), rightOr0(p, i + 1), rightOr0(p, i + 2), t)
        } else if (t == 0.0) {
            readL = p.left(i).toDouble(); readR = p.right(i).toDouble()
        } else {
            readL = SongAhead.cubic(p.left(i - 1).toDouble(), p.left(i).toDouble(), p.left(i + 1).toDouble(), p.left(i + 2).toDouble(), t)
            readR = SongAhead.cubic(p.right(i - 1).toDouble(), p.right(i).toDouble(), p.right(i + 1).toDouble(), p.right(i + 2).toDouble(), t)
        }
    }

    private fun leftOr0(p: Pcm, i: Int) = if (i in 0 until p.frames) p.left(i).toDouble() else 0.0
    private fun rightOr0(p: Pcm, i: Int) = if (i in 0 until p.frames) p.right(i).toDouble() else 0.0

    /** A fade's shape: 0..1, flat at both ends. */
    private fun ease(x: Double) = x * x * (3 - 2 * x)

    /** What keeps a crossfade between two pieces that are [alike] as loud as they are, [w] of the way. */
    private fun level(w: Double, alike: Double) = 1 / sqrt(w * w + (1 - w) * (1 - w) + 2 * alike * w * (1 - w))

    // ------------------------------------------------------------------------------ following the deck

    /** The play head was put somewhere else. */
    fun moved() { elsewhere = true; wrapAt = 0.0 }

    /** The play head went from the end of the loop to its start. */
    fun looped() { if (wrapAt > 0) wrapAt = 0.0 else elsewhere = true }

    /**
     * Runs every [TICK] samples, and right away when the deck starts at full speed ([started],
     * [Deck.startAt]). [pos] is the play head, [step] how fast it moves (track frames per sample) and
     * [pitchStep] how fast the sound should. A loop is on when [loopOut] is after [loopIn].
     */
    fun control(want: Want, p: Pcm, pos: Double, step: Double, pitchStep: Double, started: Boolean, loopIn: Double, loopOut: Double) {
        if (!active) {
            if (want == Want.KEY) begin(p, pos, if (started) pitchStep else step, pitchStep)
            return
        }
        if (leaving > 0 && (want == Want.VINYL || !started)) return
        val home = want == Want.HOME
        if (want == Want.VINYL || home && swap == 0 && now.top.isAt(pos) && now.bass.isAt(pos)) {
            leaving = leaveLen; topHops.clear(); bassHops.clear()
            return
        }
        speedTo = pitchStep
        if (started) { speed = pitchStep; jump(pos, jumpLen); return }

        val left = if (loopOut > loopIn && step > 0 && pos < loopOut) (loopOut - pos) / step else Double.MAX_VALUE
        if (wrapAt > 0) {
            // The start of the loop is fading in already, unless the loop was changed at the last moment.
            if (wrapAt == loopOut) return
            moved()
        }
        if (swap > 0) return
        if (elsewhere || max(abs(now.top.at - pos), abs(now.bass.at - pos)) > TOO_FAR * rate) { jump(pos, jumpLen); return }
        // The start of the loop fades in just before the end of it, so that its first hit is whole.
        if (left > TICK && left <= min(loopLen.toDouble(), (loopOut - loopIn) / step / 3) + TICK) {
            jump(loopIn - left * speed, left.toInt())
            wrapAt = loopOut
            return
        }
        if (listenAgain) { ahead.start(p, pos); listenAgain = false }
        ahead.listen(p, max(now.top.at, now.bass.at) + LOOK * rate)
        val top = now.top.at; val bass = now.bass.at
        fillTo = if (top == bass) 0.0 else min(1.0, sqrt(2 / (1 + max(-0.5, ahead.inStep(top, bass)))) - 1)
        val end = left - loopLen - TICK
        plan(topHops, now.top, now.bass, pos, step, home, end)
        plan(bassHops, now.bass, now.top, pos, step, home, end)
    }

    /** Takes over from vinyl without a seam: the same place at the same speed, which then glides to the right pitch. */
    private fun begin(p: Pcm, pos: Double, from: Double, to: Double) {
        rate = p.sampleRate
        now.put(if (from == 1.0 && to == 1.0) round(pos) else pos)
        swap = 0; vinyl = 0.0; leaving = 0; fillTo = 0.0
        speed = from; speedTo = to
        elsewhere = false; wrapAt = 0.0; listenAgain = false
        topHops.clear(); bassHops.clear()
        ahead.start(p, pos)
        active = true
    }

    /** Plays on from track frame [pos], fading out what was playing over [len] samples. */
    private fun jump(pos: Double, len: Int) {
        before.set(now)
        now.put(if (speedTo == 1.0) round(pos) else pos)
        swap = len; swapLen = len
        if (leaving > 0) { // it was fading out: go on from there
            swap = leaving; swapLen = leaveLen
            leaving = 0; vinyl = 0.0
        }
        topHops.clear(); bassHops.clear(); fillTo = 0.0
        elsewhere = false; listenAgain = true
    }

    // ------------------------------------------------------------------------------ planning hops

    /** How one band hops (times in ms). */
    private class Style(
        val fade: Double,
        /** How long a stretch of the two pieces is compared. */
        val compare: Double,
        /** How long a hit gets to unfold before the next hop. */
        val hold: Double,
        /** How far the sound may get from the play head between hits. */
        val drift: Double,
        /**
         * How far off a hit may come for a hop that's heard less, how close is close enough not to hop
         * at all, and how far off starts to count.
         */
        val slack: Double, val close: Double, val strict: Double,
        /** Samples between the starts (1 or 4) and between the lags that are tried, and how many lags are tried per tick. */
        val grid: Int, val lagStep: Int, val lagsPerTick: Int,
    )

    /**
     * One band's next hop. First [plan] works out where it may start and how far it may go (its lag),
     * then [search] tries a few lags per tick, and the best one waits until the reader gets there.
     */
    private class Hopper(val band: SongAhead.Band, val style: Style) {
        var ready = false
        /** Hop when the reader gets to track frame [at], by [lag] frames, or right to the play head when it goes [home]. */
        var at = 0.0
        var lag = 0.0
        var home = false
        var fade = 1
        var alike = 0.0

        var searching = false
        /** The lags to try and the next one, and the starts: [starts] of them from sample [first] on. */
        var lagFrom = 0; var lagTo = 0; var lagNext = 0
        var first = 0; var starts = 0
        /** Samples compared, and lags tried per tick. */
        var window = 0; var perTick = 1
        /** Reader, drift and slip when the search began, and the furthest it may drift. */
        var from = 0.0; var drift = 0.0; var slip = 0.0; var limit = 0.0
        /** The last hit and the next one (or [NONE]): a hop fits in between. */
        var last = -NONE; var hit = NONE
        /** The hop is there to bring that next hit on time: how far off it would come without, and how much that matters. */
        var forHit = false; var off = 0.0; var weight = 0.0
        /** A hit that's taken care of: it will come this far off, which is as good as it gets. */
        var settled = NONE; var settledOff = 0.0
        var best = 0f; var bestLag = 0; var bestStart = -1
        /** For each start, 1 / how loud it is there: hops hide where it's quiet. */
        val hush = FloatArray(STARTS)
        /** For each lag (in bass samples, from [clashFrom] on), how badly the bands would clash. */
        val clash = FloatArray(CLASHES)
        var clashFrom = 0

        fun clear() { ready = false; searching = false; home = false; settled = NONE }

        /** What was found will bring the hit [off] frames late: that will do. */
        fun settle(off: Double) { settled = hit; settledOff = off }
    }

    /**
     * Looks after band [h], read by [r] (and the other band by [other]). The loop's end is [end]
     * samples away. [home]: just get back to the play head.
     */
    private fun plan(h: Hopper, r: Reader, other: Reader, pos: Double, step: Double, home: Boolean, end: Double) {
        if (h.searching) { search(h, r); return }
        val s = h.style; val band = h.band
        val ms = rate / 1000.0
        val at = r.at
        // How far the sound is from the play head, and how much further it gets per track frame it plays.
        val drift = at - pos
        val slip = 1 - step / speed
        if (h.ready) {
            // Look again if the tempo changed so much that the hop would bring the next hit at the wrong time.
            if (!h.forHit || abs(drift + slip * (h.hit - at) + h.lag * (1 - slip) - h.settledOff) < ms) return
            h.ready = false
        }
        val fade = s.fade * sr / 1000; val fadeFrames = fade * speed
        val tick = TICK * speed
        val free = at + r.fade * speed // when the last hop is done
        h.window = min((s.compare * ms / band.step).toInt() / s.grid, WINDOW) * s.grid
        // What's known, up to there and for its hits; nothing past the end of the loop is going to be heard.
        val stop = at + end * speed
        val known = min(min(band.sure, band.end - h.window - 3) * band.step.toDouble(), stop) - fadeFrames
        var next = NONE; var last = -NONE; var strength = 0f
        for (k in band.hits.from until band.hits.end) {
            val t = band.hits.at(k).toDouble()
            if (t > at + 1) { if (t < stop) { next = t; strength = band.hits.strength(k) }; break }
            last = t
        }
        h.from = at; h.drift = drift; h.slip = slip; h.last = last; h.hit = next; h.home = home; h.forHit = false
        h.best = Float.MAX_VALUE; h.bestStart = -1

        if (home) {
            if (r.isAt(pos) || abs(slip) > 3e-4) return // there already, or the tempo is still on its way
            // The best moment in the next 150 ms, away from hits.
            h.lagFrom = round(-drift / band.step).toInt(); h.lagTo = h.lagFrom; h.perTick = 1
            val until = min(min(at + 150 * ms, known - abs(drift)), next - GAP * ms - fadeFrames - max(0.0, -drift))
            val soon = max(free + 2 * tick, last + 4 * ms)
            starts(h, if (until < soon) free else soon, if (until < soon) free else until)
            h.searching = true
            return
        }

        h.limit = s.drift * ms * (1 + 1.2 * max(0.0, abs(slip) - 0.1))
        val drifted = if (slip > 0) at + (h.limit - drift) / slip else if (slip < 0) at + (-h.limit - drift) / slip else NONE
        h.off = drift + slip * (next - at)
        val forHit = next < NONE && (next < drifted || abs(h.off) < 1.35 * h.limit || next < at + 40 * ms)
        if (forHit && (abs(h.off) <= s.close * ms * (if (strength < 1) 1.6 - 0.6 * strength else 1.0) ||
                next == h.settled && abs(h.off - h.settledOff) < ms)) return // it comes right as it is, or as right as it can
        if (!forHit && drifted > at + 130 * ms) return // no hurry
        h.forHit = forHit
        val exact = -h.off / (1 - slip)
        if (forHit) {
            h.weight = 0.3 * min(1f, strength)
            h.lagFrom = floor((exact - s.slack * ms) / band.step / s.lagStep).toInt() * s.lagStep; h.lagTo = ceil((exact + s.slack * ms) / band.step).toInt()
        } else {
            val far = (2 * h.limit / band.step).toInt(); val near = (3.5 * ms / band.step).toInt()
            h.lagFrom = if (slip > 0) -far else near; h.lagTo = if (slip > 0) -near else far
        }
        // It may start after the last hit, and after the search, until just before the hit or until it has drifted too far.
        h.perTick = (s.lagsPerTick * (1 + 4 * max(0.0, abs(slip) - 0.1))).toInt()
        val soon = max(free, at + ((h.lagTo - h.lagFrom) / s.lagStep / h.perTick + 2) * tick)
        var a = max(soon, last + s.hold * ms)
        var b = min(if (forHit) next - GAP * ms - fadeFrames else max(drifted, soon + 4 * ms), known)
        if (b < a && !forHit) {
            if (b < free) return
            a = max(free + tick, min(b, soon)); b = max(a, b)
        } else if (b < a) {
            // Hits so close together that there's only the last moment before the next one, or not even that.
            val t = next - GAP * ms - fadeFrames - max(0.0, exact)
            if (t < max(soon, last + 2 * ms)) {
                if (stop > at + 2 * fadeFrames) squeeze(h, free)
                return
            }
            a = t; b = t
        }
        starts(h, a, b)
        clashes(h, at, other.at)
        h.searching = true
    }

    /** Sets the starts to try, from track frame [a] to [b], and looks how loud it is at each. */
    private fun starts(h: Hopper, a: Double, b: Double) {
        val band = h.band; val grid = h.style.grid
        val every = (grid * band.step).toDouble()
        val from = ceil(a / every).toInt(); val to = max(from, floor(b / every).toInt())
        h.starts = min(to - from + 1, STARTS); h.first = (to - h.starts + 1) * grid
        h.lagNext = h.lagFrom
        val perMs = rate / 1000.0 / band.step
        val back = (100 * perMs).toInt(); val on = (60 * perMs).toInt()
        for (n in 0 until h.starts) {
            val i = h.first + n * grid
            val around = band.power(max(band.from, i - back), min(band.end, i + on))
            h.hush[n] = (1 / (0.6 * around + 0.4 * band.power(i, i + h.window) + 1e-9)).toFloat() / h.window
        }
    }

    /**
     * The two bands overlap around the crossover. When they're read at different places a note there
     * is heard twice, out of step, and could cancel itself out until the next hop, so a hop should
     * leave the bands in step there. This works out how badly they would clash for each lag.
     */
    private fun clashes(h: Hopper, at: Double, other: Double) {
        val bass = ahead.bass; val seam = ahead.seam
        val lagsPer = bass.step / h.band.step
        h.clashFrom = h.lagFrom.floorDiv(lagsPer) - 1
        val count = min(CLASHES, h.lagTo.floorDiv(lagsPer) + 3 - h.clashFrom)
        // Compared from about where the hop will be.
        val on = max(0, (h.first + h.starts / 2 * h.style.grid) / lagsPer - (at / bass.step).toInt())
        val i = round(other / bass.step).toInt() + on
        val j = i + round((at - other) / bass.step).toInt() + h.clashFrom
        val n = min((48 * rate / 1000) / bass.step, bass.end - 1 - max(i, j + count))
        for (k in 0 until count) {
            var sum = 0f
            if (n >= 24 && i >= bass.from && j + k >= bass.from) {
                val a = i and bass.mask; val b = (j + k) and bass.mask
                for (m in 0 until n) { val d = seam[a + m] - seam[b + m]; sum += d * d }
                sum /= n
            }
            h.clash[k] = sum
        }
    }

    /** Tries a few more lags with every start they fit; when all are done, the best pair is the next hop. */
    private fun search(h: Hopper, r: Reader) {
        val s = h.style; val band = h.band; val x = band.x; val grid = s.grid; val window = h.window
        val ms = rate / 1000.0
        val fadeFrames = s.fade * sr / 1000 * speed
        val every = (grid * band.step).toDouble(); val first = (h.first * band.step).toDouble()
        val blocks = window / grid
        var turns = h.perTick
        while (turns-- > 0 && h.lagNext <= h.lagTo) {
            val lag = h.lagNext; h.lagNext += s.lagStep
            val far = lag * band.step.toDouble()
            // The starts with both pieces known.
            var a = max(0, ceil((band.from - h.first - lag) / grid.toDouble()).toInt())
            var b = min(h.starts - 1, floor((band.end - window - 1 - h.first - max(0, lag)) / grid.toDouble()).toInt())
            var extra = 0f; var times = 1f
            if (!h.home) {
                if (h.forHit) {
                    val off = (h.off + far * (1 - h.slip)) / (s.strict * ms)
                    extra = (h.weight * off * off).toFloat()
                } else {
                    // Hopping less often is better, but very long hops are heard.
                    val long = abs(far) / (20 * ms)
                    times = (2 * h.limit / abs(far)).toFloat(); extra = (0.15 + 0.6 * long * long / times).toFloat()
                    // From where it gets well back, but not too far to the other side of the play head.
                    val side = if (h.slip > 0) h.limit else -h.limit
                    a = max(a, ceil(((-side * 1.05 - far - h.drift) / h.slip + h.from - first) / every).toInt())
                    b = min(b, floor(((side * 0.5 - far - h.drift) / h.slip + h.from - first) / every).toInt())
                }
                val c = lag * band.step.toFloat() / ahead.bass.step - h.clashFrom
                val k = c.toInt().coerceIn(0, CLASHES - 2)
                extra += 2 * (h.clash[k] + (h.clash[k + 1] - h.clash[k]) * (c - k)) * h.hush[h.starts / 2] * window
                // The piece that's skipped must not have the next hit in it, nor one that's played again the last.
                b = min(b, floor((h.hit - GAP * ms - fadeFrames - max(0.0, far) - first) / every).toInt())
                if (lag < 0) a = max(a, ceil((h.last + 4 * ms - far - first) / every).toInt())
            }
            if (b < a) continue
            var i = (h.first + a * grid) and band.mask; var j = (h.first + a * grid + lag) and band.mask
            if (grid == 1) for (k in 0 until b - a + blocks) { val d = x[i + k] - x[j + k]; sums[k] = d * d }
            else for (k in 0 until b - a + blocks) {
                val d0 = x[i] - x[j]; val d1 = x[i + 1] - x[j + 1]; val d2 = x[i + 2] - x[j + 2]; val d3 = x[i + 3] - x[j + 3]
                sums[k] = d0 * d0 + d1 * d1 + (d2 * d2 + d3 * d3)
                i += 4; j += 4
            }
            var unlike = 0f
            for (k in 0 until blocks) unlike += sums[k]
            for (k in a..b) {
                val cost = (unlike * h.hush[k] + extra) * times
                if (cost < h.best) { h.best = cost; h.bestLag = lag; h.bestStart = k }
                unlike += sums[k - a + blocks] - sums[k - a]
            }
        }
        if (h.lagNext <= h.lagTo) return
        h.searching = false
        if (h.bestStart < 0) {
            // Nothing fits. Without a hit to be on time for, it tries again from here.
            if (h.forHit) squeeze(h, r.at + r.fade * speed)
            return
        }
        if (h.forHit) {
            h.settle(h.off + h.bestLag * band.step * (1 - h.slip))
            if (h.bestLag == 0) return // better a little off than a hop there
        }
        val i = h.first + h.bestStart * grid
        var lag = h.bestLag
        var fine = 0.0
        if (!h.home) {
            // Between the lags tried: where the two pieces differ least.
            var here = unlike(band, i, lag, window)
            if (s.lagStep > 1) {
                val less = unlike(band, i, h.bestLag - 1, window); val more = unlike(band, i, h.bestLag + 1, window)
                if (less < here) { here = less; lag = h.bestLag - 1 }
                if (more < here) { here = more; lag = h.bestLag + 1 }
            }
            val less = unlike(band, i, lag - 1, window); val more = unlike(band, i, lag + 1, window)
            val bend = less - 2 * here + more
            if (bend > 1e-12f && less < UNKNOWN && more < UNKNOWN) fine = (0.5 * (less - more) / bend).coerceIn(-0.5, 0.5)
        }
        h.at = (i * band.step).toDouble()
        h.lag = (lag + fine) * band.step
        h.fade = (s.fade * sr / 1000).toInt()
        h.alike = alike(band, i, lag, window)
        h.ready = true
    }

    /**
     * Hops without choosing the place, as there's no room for that: just before the next hit, from
     * [free] on, to where that comes on time, or as near as it gets without touching it or the last one.
     */
    private fun squeeze(h: Hopper, free: Double) {
        val ms = rate / 1000.0
        val fade = h.style.fade * sr / 1000 * speed
        val exact = -h.off / (1 - h.slip)
        val from = max(free, h.hit - GAP * ms - fade - max(0.0, exact))
        val room = h.hit - GAP / 2 * ms - from
        val lag = exact.coerceIn(min(0.0, h.last + 4 * ms - from), max(0.0, room - 2 * ms))
        h.settle(h.off + lag * (1 - h.slip))
        if (abs(lag) < 0.5 * ms || room < 2 * ms) return // better a little off
        h.at = from; h.lag = lag; h.alike = 0.0
        h.fade = (min(fade, room - max(0.0, lag)) / speed).toInt()
        h.ready = true
    }

    /** How much the [n] samples from [i] differ from those [lag] further on. */
    private fun unlike(b: SongAhead.Band, i: Int, lag: Int, n: Int): Float {
        if (i + lag < b.from || i + max(0, lag) + n >= b.end) return UNKNOWN
        val a = i and b.mask; val c = (i + lag) and b.mask
        var sum = 0f
        for (k in 0 until n) { val d = b.x[a + k] - b.x[c + k]; sum += d * d }
        return sum
    }

    /** How alike they are: 1 = the same wave, 0 = nothing in common. */
    private fun alike(b: SongAhead.Band, i: Int, lag: Int, n: Int): Double {
        val a = i and b.mask; val c = (i + lag) and b.mask
        var xy = 0f; var xx = 0f; var yy = 0f
        for (k in 0 until n) { val x = b.x[a + k]; val y = b.x[c + k]; xy += x * y; xx += x * x; yy += y * y }
        return (xy / (sqrt(xx * yy) + 1e-12f)).toDouble().coerceIn(0.0, 1.0)
    }

    companion object {
        /** Key lock looks after itself every this many samples. */
        const val TICK = 64
        /** The tempos it can hold the key at; beyond them the deck sounds like vinyl. */
        const val MIN_TEMPO = 0.5
        const val MAX_TEMPO = 1.6

        /** Seconds it listens ahead of the sound. */
        private const val LOOK = 0.24
        /** Further than this from the play head (seconds) the sound jumps after it. */
        private const val TOO_FAR = 0.04
        /** A hop is done this long (ms) before the next hit. */
        private const val GAP = 1.0
        private const val NONE = 1e15
        private const val UNKNOWN = 1e30f
        /** Starts tried at most (145 ms), steps between them compared at most, and lags the bands' clash is worked out for. */
        private const val STARTS = 400
        private const val WINDOW = 128
        private const val CLASHES = 256
    }
}
