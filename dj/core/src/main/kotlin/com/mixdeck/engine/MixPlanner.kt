package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * Where, how and for how long to blend one song into the next. The new song starts at beat
 * [inBeat] of its own grid as the old one reaches [outBeat], and the blend lasts [beats] of the
 * old song's beats in [style] (never [AutoMix.Style.AUTO]).
 *
 * With [cut] the two songs aren't blended: the old one leaves on an echo at [outBeat] and the new
 * one starts there at once, at its own tempo ([beats] is how long the echo rings).
 */
data class MixPlan(
    val outBeat: Double, val inBeat: Double, val beats: Double, val style: AutoMix.Style, val score: Double,
    /** What's good about it, in a few words each, the most important first ("after the last chorus"). */
    val why: List<String> = emptyList(),
    val cut: Boolean = false,
    /**
     * A [SMOOTH][AutoMix.Style.SMOOTH] blend's new song is all in after this part of it (1 = just as
     * the old one is gone): sooner when the old song dies down by itself and would leave a hole.
     */
    val inBy: Double = 1.0,
) {
    /** What it was made for ([AutoMix.follow] checks that it still is so). */
    internal var asked: AutoMix.Question? = null

    /** The beat of the blend around which the basses swap: a bar line, halfway through the new song's rise. */
    val swapAt: Double get() = swapAt(beats, inBy)

    companion object {
        fun swapAt(beats: Double, inBy: Double): Double = if (beats < 8) beats / 2 else (4 * (beats * inBy / 8).roundToInt().coerceAtLeast(1)).toDouble()
    }
}

/**
 * Plans a blend the way a careful DJ would, from what's known about both songs ([SongMap]): it
 * tries every sensible place to leave the old song, place to enter the new one, length and style,
 * imagines each blend bar by bar and keeps the one that sounds best:
 *
 *  - nobody sings over somebody else;
 *  - the room never goes quiet and the drums don't drop out;
 *  - the blend ends where a part of the old song ends (or on an 8-bar phrase), and the new song
 *    comes in at the start of a part, ideally with its drop or chorus landing as the blend ends;
 *  - the new song isn't left in a quiet intro or a break once it's alone;
 *  - songs whose keys clash overlap only briefly;
 *  - it's not where a band slows down or speeds up (the last bars of a live song, often);
 *  - a song isn't sped up or slowed down much to fit: with tempos far apart, or no good place to
 *    blend, the old song echoes out and the new one starts right there ([MixPlan.cut]);
 *  - with time on its hands ([Ask.patient], Auto DJ), the old song gets to play its best parts and
 *    is left at its outro or after its last chorus.
 *
 * All of it is plain arithmetic on bars; the weights are points out of about a hundred.
 */
object MixPlanner {
    /** One of the two songs: its grid and map, where it ends and where it would normally start, in beats of its grid. */
    class Song(val a: TrackAnalysis, val endBeat: Double, val cueBeat: Double = 0.0, /** The DJ put the cue there: start exactly there. */ val cueFixed: Boolean = false) {
        internal val map = a.map!!

        /** How long each bar of [map] lasts, in seconds, when the band's tempo wanders. */
        private val lengths = if (a.beats == null) null else FloatArray(map.loud.size) { i -> val at = 4.0 * (map.firstBar + i); (a.secOf(at + 4) - a.secOf(at)).toFloat() }

        /** How far apart the band's fastest and slowest bars are from bar [from] until [to] (0.05 = 5%); 0 when it keeps time. */
        internal fun wander(from: Int, to: Int): Double {
            val l = lengths ?: return 0.0
            var lo = Float.MAX_VALUE; var hi = 0f
            for (x in from until to) { val v = l.getOrNull(x - map.firstBar) ?: continue; if (v < lo) lo = v; if (v > hi) hi = v }
            return if (hi > 0) (hi / lo - 1).toDouble() else 0.0
        }
    }

    class Ask(
        /** The MIX length asked for, in bars; a shorter one is used when it sounds clearly better. */
        val bars: Int,
        /** The style asked for, or [AutoMix.Style.AUTO] to choose. */
        val style: AutoMix.Style = AutoMix.Style.AUTO,
        /** At most this many beats until the new song starts. */
        val maxWait: Double = 16.0,
        /** How well the keys go together as they'll sound, 0..1 (0.5 = not known). */
        val keyFit: Double = 0.5,
        /** Beats of the new song per beat of the old one: 1, or 2 / 0.5 at double / half time. */
        val ratio: Double = 1.0,
        /** No hurry: wait for the best place (Auto DJ). Otherwise every beat of waiting costs a little. */
        val patient: Boolean = false,
        /** How much the new song has to be sped up or slowed down to match the old one's beat (0.05 = 5%). */
        val stretch: Double = 0.0,
    )

    /** Beats of the old song that must be left when the blend ends, so MIX ends it and not the end of the file. */
    const val END_MARGIN = 0.25

    /** Beats the echo of a [MixPlan.cut] rings, and beats MIX needs before it to get the echo ready. */
    const val CUT_TAIL = 4.0
    const val CUT_LEAD = 2.0
    /** A song sped up or slowed down by more than this no longer sounds like itself: cut, whatever style was asked for. */
    const val TOO_FAR = 0.12

    /**
     * The best blend out of [from], now at beat [now] (and starting at beat [notBefore] or later),
     * into [to]; null when not even two bars fit. Both songs need a [TrackAnalysis.map].
     */
    fun plan(from: Song, now: Double, to: Song, ask: Ask, notBefore: Double = 0.0): MixPlan? {
        val next = 4 * floor(now / 4) + 4
        val first = max(next, 4 * ceil(notBefore / 4))
        val styles = if (ask.style == AutoMix.Style.AUTO) listOf(AutoMix.Style.SMOOTH, AutoMix.Style.FILTER, AutoMix.Style.ECHO, AutoMix.Style.QUICK) else listOf(ask.style)
        var best: MixPlan? = null
        if (ask.stretch <= TOO_FAR) for (style in styles) for (beats in lengths(ask, style)) {
            val last = min(max(next, now + ask.maxWait), from.endBeat - beats - END_MARGIN)
            var s = first
            while (s <= last + 1e-6) {
                for (b in entries(to, beats * ask.ratio, ask.ratio)) for (inBy in if (style == AutoMix.Style.SMOOTH) IN_BY else ALL_OF_IT) {
                    val p = rate(from, now, next, to, ask, s, b, beats, style, inBy)
                    if (best == null || p > best.score + 1e-6) best = MixPlan(s, b, beats, style, p, inBy = inBy)
                }
                s += 4
            }
        }
        if (ask.style == AutoMix.Style.AUTO || ask.stretch > TOO_FAR) {
            val last = min(max(next, now + ask.maxWait), from.endBeat - END_MARGIN)
            var s = if (first - now > CUT_LEAD) first else first + 4
            while (s <= last + 1e-6) {
                for (b in entries(to, 0.0, ask.ratio)) {
                    val p = rateCut(from, now, next, to, ask, s, b)
                    if (best == null || p > best.score + 1e-6) best = MixPlan(s, b, CUT_TAIL, AutoMix.Style.ECHO, p, cut = true)
                }
                s += 4
            }
        }
        return best?.let { it.copy(why = why(from, to, ask, it)) }
    }

    /** The lengths worth trying, in beats: what was asked, and shorter ones. */
    private fun lengths(ask: Ask, style: AutoMix.Style): List<Double> {
        if (style == AutoMix.Style.QUICK) return listOf(AutoMix.QUICK_BEATS)
        return listOf(ask.bars, ask.bars / 2, ask.bars / 4).filter { it >= 2 }.map { it * 4.0 }
    }

    /**
     * Where the new song could start: its cue (the first bar with music), and places that make one
     * of its parts start as the blend starts, at its middle (where the basses swap) or as it ends.
     */
    private fun entries(to: Song, beats: Double, ratio: Double): List<Double> {
        if (to.cueFixed) return listOf(to.cueBeat)
        val first = 4 * ceil(to.cueBeat / 4 - 1e-6)
        val far = min(first + MAX_SKIP * 4, to.endBeat * 0.4)
        val out = sortedSetOf(first)
        for (sec in to.map.sections) {
            val at = sec.start * 4.0
            for (b in listOf(at, at - beats, at - 4 * floor(beats / 8))) if (b > first && b <= far) out += 4 * floor(b / 4)
        }
        return out.toList()
    }

    /** How loud the old song and the new one are at [p] (0..1 through the blend) in [style], as [AutoMix] fades them. */
    private fun gains(style: AutoMix.Style, p: Double, beats: Double, inBy: Double = 1.0): Pair<Double, Double> {
        val e = AutoMix.Companion::ease
        val (out, inn) = when (style) {
            AutoMix.Style.FILTER -> e((p - 0.6) / 0.4) to e(p / 0.55)
            AutoMix.Style.ECHO -> { val dry = 1 - min(4.0, beats / 4) / beats; e((p - dry) / (1 - dry)) to if (p < dry) 0.5 * e(p / dry) else 1.0 }
            else -> e(p) to e(p / inBy)
        }
        return cos(out * PI / 2) to sin(inn * PI / 2)
    }

    private fun rate(from: Song, now: Double, next: Double, to: Song, ask: Ask, s: Double, b: Double, beats: Double, style: AutoMix.Style, inBy: Double): Double {
        val a = from.map; val m = to.map
        val bars = (beats / 4).roundToInt().coerceAtLeast(1)
        // ---- the blend, bar by bar
        var sing = 0.0; var quiet = 0.0; var bare = 0.0; var both = 0.0
        for (i in 0 until bars) {
            val (ga, gb) = gains(style, (i + 0.5) / bars, beats, inBy)
            val x = SongMap.barOf(s) + i; val y = SongMap.barOf(b + i * 4 * ask.ratio)
            val over = min(1.0, 2 * min(ga, gb))
            sing += a.vocalsAt(x) * m.vocalsAt(y) * over
            // (Early and late in the bar: a last chord dies away within it, and a song that comes in slowly isn't there yet.)
            for (part in EARLY_AND_LATE) {
                val (oa, ob) = gains(style, (i + part) / bars, beats, inBy)
                val la = if (part < 0.5) a.loudAt(x) else min(a.loudAt(x), (a.loudAt(x) + a.loudAt(x + 1)) / 2)
                quiet += 0.5 * hole(la, oa, m.loudAt(y), ob)
            }
            bare += max(0.0, 0.35 - max(a.drumsAt(x) * ga, m.drumsAt(y) * gb))
            both += min(1.0, over) * min(1f, a.loudAt(x) + 0.2f) * min(1f, m.loudAt(y) + 0.2f)
        }
        var score = 60.0 - 40 * sing / bars - 25 * quiet / bars - 5 * quiet - 12 * bare / bars - 2 * (1 - inBy)
        // A long stretch of singing over singing is worse than a moment of it.
        score -= 3 * max(0.0, sing - 0.5)
        // ---- keys that clash: every bar the two are heard together costs
        val clash = max(0.0, 0.5 - ask.keyFit) * 2
        score -= 26 * clash * min(1.0, both / 4)

        // ---- a band that slows down or speeds up right there takes the other song with it
        score -= 150 * max(0.0, from.wander(SongMap.barOf(s), SongMap.barOf(s) + bars) - 0.025)
        score -= 150 * max(0.0, to.wander(SongMap.barOf(b), SongMap.barOf(b) + (bars * ask.ratio).roundToInt()) - 0.025)

        // ---- a song that's sped up or slowed down doesn't sound like itself
        score -= 250 * max(0.0, ask.stretch - 0.04) + 350 * max(0.0, ask.stretch - 0.08)

        // ---- where the old song is left
        val end = SongMap.barOf(s + beats + 0.01)
        score += phrase(a, end) + 0.35 * phrase(a, SongMap.barOf(s))
        // ---- where the new one comes in, and what's left once it's alone
        val alone = SongMap.barOf(b + beats * ask.ratio + 0.01)
        score += if (to.cueFixed) 0.0 else 0.35 * phrase(m, SongMap.barOf(b))
        score += landing(m, alone, 1.0) + landing(m, SongMap.barOf(b + MixPlan.swapAt(beats, inBy) * ask.ratio + 0.01), 0.4)
        score -= entering(to, b, alone)

        // ---- style and length: what was asked for, unless something else is clearly better
        score -= when (style) { AutoMix.Style.SMOOTH -> 0.0; AutoMix.Style.FILTER -> 3.0; AutoMix.Style.ECHO -> 4.0; else -> 9.0 } *
            (if (ask.style == AutoMix.Style.AUTO) 1 else 0)
        if (style != AutoMix.Style.QUICK) { var l = ask.bars * 4.0; while (l > beats + 0.1) { score -= 5; l /= 2 } }

        // ---- when
        if (!ask.patient) return score - 0.45 * (s - next)
        return score - leaving(from, s, beats)
    }

    /** What it costs when the new song, coming in at beat [b], plays alone from bar [alone]: a quiet stretch then, and everything skipped before. */
    private fun entering(to: Song, b: Double, alone: Int): Double {
        val m = to.map
        var cost = 28 * max(0.0, 0.65 - m.mean(m.loud, alone, alone + 8).toDouble())
        // Bars of the new song nobody gets to hear: an instrumental intro is easily missed, a verse isn't.
        for (y in SongMap.barOf(4 * ceil(to.cueBeat / 4 - 1e-6)) until SongMap.barOf(b))
            cost += 0.15 + 0.6 * m.vocalsAt(y) * m.loudAt(y) + 0.4 * max(0f, m.loudAt(y) - 0.5f)
        return cost
    }

    /** Points for a [MixPlan.cut] where the old song stops at beat [s] and the new one starts at beat [b]. */
    private fun rateCut(from: Song, now: Double, next: Double, to: Song, ask: Ask, s: Double, b: Double): Double {
        val a = from.map; val m = to.map
        val out = SongMap.barOf(s + 0.01); val inn = SongMap.barOf(b)
        // It's sudden, so it has to be clearly better than a blend, or the only thing that works.
        var score = 60.0 - CUT_PRICE
        // Going from full to quiet at once is a hole; the end of a song that has faded already is one too.
        val before = a.mean(a.loud, out - 2, out).toDouble()
        for (i in 0 until 4) score -= 7 * hole(0f, 0.0, m.loudAt(inn + i), 1.0)
        score -= 14 * hole(before.toFloat(), 1.0, 0f, 0.0)
        score += phrase(a, out) + (if (to.cueFixed) 0.0 else 0.35 * phrase(m, inn)) + landing(m, inn, 1.0)
        // Words cut off in the middle.
        score -= 8 * min(a.vocalsAt(out - 1), a.vocalsAt(out))
        score -= entering(to, b, inn)
        return if (!ask.patient) score - 0.45 * (s - next) else score - leaving(from, s, 0.0)
    }

    /**
     * How empty it sounds, 0 (as full as the songs' loud parts, or nearly) to 1.25 (next to
     * nothing), with the old song's bar at loudness [la] turned down to [ga] and the new one's [lb] at [gb].
     */
    private fun hole(la: Float, ga: Double, lb: Float, gb: Double): Double {
        fun power(l: Float, g: Double) = if (l <= 0f || g <= 0.0) 0.0 else g * g * 10.0.pow(SongMap.LOUD_RANGE_DB * (l - 1) / 10)
        val db = 10 * log10(power(la, ga) + power(lb, gb) + 1e-3)
        return (-(db + 3.5) / 10).coerceIn(0.0, 1.25)
    }

    private const val CUT_PRICE = 24.0
    /** How soon in a smooth blend the new song may be all in ([MixPlan.inBy]). */
    private val IN_BY = listOf(1.0, 0.6, 0.3, 0.12)
    private val EARLY_AND_LATE = doubleArrayOf(0.25, 0.75)
    private val ALL_OF_IT = listOf(1.0)

    /** Points for a place [bar] in a song: a new part starts there, or it's a whole phrase into one. */
    private fun phrase(m: SongMap, bar: Int): Double {
        if (bar >= m.endBar) return 8.0
        val sec = m.sectionAt(bar) ?: return 0.0
        return when (val into = bar - sec.start) {
            0 -> 10.0
            else -> if (into % 8 == 0) 6.0 else if (into % 4 == 0) 2.5 else if (into % 2 == 0) -2.0 else -6.0
        }
    }

    /** Points when a part of the new song starts at [bar]: the bigger the moment, the better. */
    private fun landing(m: SongMap, bar: Int, weight: Double): Double {
        val sec = m.sections.firstOrNull { it.start == bar } ?: return 0.0
        return weight * when (sec.kind) {
            SongMap.Kind.PEAK -> 10.0
            SongMap.Kind.VERSE -> 6.0
            SongMap.Kind.BUILD -> 3.0
            else -> 0.0
        }
    }

    /**
     * What leaving the old song at beat [s] costs when there's no hurry: too early in the song, in
     * the middle of its best part, or before its last chorus has played (long songs may go sooner).
     */
    private fun leaving(from: Song, s: Double, beats: Double): Double {
        val m = from.map
        val minutes = from.a.bpm.let { if (it > 0) (s + beats) / it else 0.0 }
        val played = (s + beats * 0.5) / from.endBeat.coerceAtLeast(1.0)
        var cost = 45 * max(0.0, 0.55 - played)
        val end = SongMap.barOf(s + beats + 0.01)
        val peaks = m.sections.filter { it.kind == SongMap.Kind.PEAK }
        val done = peaks.count { it.end <= end }
        if (peaks.isNotEmpty() && done < peaks.size) cost += 14 * (1 - 0.7 * min(1.0, max(0.0, minutes - 3.0) / 1.5)) * (peaks.size - done) / peaks.size + if (done == 0) 8 else 0
        // The best part deserves to be heard whole: every bar of it that fades away costs, cutting it short more.
        val begin = SongMap.barOf(s)
        cost += 1.4 * peaks.sumOf { (min(it.end, end) - max(it.start, begin)).coerceAtLeast(0) }
        if (peaks.any { it.start <= end - 1 && it.end > end }) cost += 10
        // The outro is where it's meant to be left.
        if (SongMap.barOf(s) == m.outroStart) cost -= 8
        return cost
    }

    private fun why(from: Song, to: Song, ask: Ask, p: MixPlan): List<String> {
        val a = from.map; val m = to.map
        val out = ArrayList<String>()
        val s = SongMap.barOf(p.outBeat); val end = if (p.cut) s else SongMap.barOf(p.outBeat + p.beats + 0.01)
        val alone = if (p.cut) SongMap.barOf(p.inBeat) else SongMap.barOf(p.inBeat + p.beats * ask.ratio + 0.01)
        val landed = m.sections.firstOrNull { it.start == alone }
        val left = a.sections.firstOrNull { it.end == end }
        val peaks = a.sections.filter { it.kind == SongMap.Kind.PEAK }
        when {
            a.outroStart == s -> out += "as the outro starts"
            left != null && left.kind == SongMap.Kind.PEAK && left == peaks.lastOrNull() && peaks.size > 1 -> out += "after the last chorus"
            left != null && left.kind == SongMap.Kind.PEAK -> out += "as the chorus ends"
            left != null && left.kind == SongMap.Kind.VERSE -> out += "as the verse ends"
        }
        if (p.cut) {
            if (ask.stretch > 0.06) out += "an echo out, because the tempos are far apart"
            else if (ask.keyFit < 0.3) out += "an echo out, because the keys clash"
            if (landed?.kind == SongMap.Kind.PEAK) out += "straight into its best part"
            return out
        }
        if (landed?.kind == SongMap.Kind.PEAK) out += "its drop lands as the blend ends"
        else if (p.inBy < 0.5 && m.sections.any { it.kind == SongMap.Kind.PEAK && it.start == SongMap.barOf(p.inBeat) }) out += "straight into its best part"
        else if (landed?.kind == SongMap.Kind.VERSE) out += "its first verse starts as the blend ends"
        val bars = (p.beats / 4).roundToInt()
        if (ask.keyFit < 0.3 && p.beats < ask.bars * 4) out += "short, because the keys clash"
        val va = a.mean(a.vocals, s, s + bars); val vb = m.mean(m.vocals, SongMap.barOf(p.inBeat), SongMap.barOf(p.inBeat) + bars)
        if ((va > 0.5f) != (vb > 0.5f) && abs(va - vb) > 0.35f) out += "no singing over singing"
        return out
    }

    /** The new song's intro is never skipped by more than this many bars. */
    private const val MAX_SKIP = 64
}
