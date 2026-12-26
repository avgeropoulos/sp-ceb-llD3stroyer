package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * Where, how and for how long to blend one song into the next. The new song starts at beat
 * [inBeat] of its own grid as the old one reaches [outBeat], and the blend lasts [beats] of the
 * old song's beats in [style] (never [AutoMix.Style.AUTO]).
 */
data class MixPlan(
    val outBeat: Double, val inBeat: Double, val beats: Double, val style: AutoMix.Style, val score: Double,
    /** What's good about it, in a few words each, the most important first ("after the last chorus"). */
    val why: List<String> = emptyList(),
)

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
 *  - with time on its hands ([Ask.patient], Auto DJ), the old song gets to play its best parts and
 *    is left at its outro or after its last chorus.
 *
 * All of it is plain arithmetic on bars; the weights are points out of about a hundred.
 */
object MixPlanner {
    /** One of the two songs: its grid and map, where it ends and where it would normally start, in beats of its grid. */
    class Song(val a: TrackAnalysis, val endBeat: Double, val cueBeat: Double = 0.0, /** The DJ put the cue there: start exactly there. */ val cueFixed: Boolean = false) {
        internal val map = a.map!!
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
    )

    /** Beats of the old song that must be left when the blend ends, so MIX ends it and not the end of the file. */
    const val END_MARGIN = 0.25

    /**
     * The best blend out of [from], now at beat [now], into [to]; null when not even two bars fit.
     * Both songs need a [TrackAnalysis.map].
     */
    fun plan(from: Song, now: Double, to: Song, ask: Ask): MixPlan? {
        val next = 4 * floor(now / 4) + 4
        val styles = if (ask.style == AutoMix.Style.AUTO) listOf(AutoMix.Style.SMOOTH, AutoMix.Style.FILTER, AutoMix.Style.ECHO, AutoMix.Style.QUICK) else listOf(ask.style)
        var best: MixPlan? = null
        for (style in styles) for (beats in lengths(ask, style)) {
            val last = min(max(next, now + ask.maxWait), from.endBeat - beats - END_MARGIN)
            var s = next
            while (s <= last + 1e-6) {
                for (b in entries(to, beats * ask.ratio, ask.ratio)) {
                    val p = rate(from, now, next, to, ask, s, b, beats, style)
                    if (best == null || p > best.score + 1e-6) best = MixPlan(s, b, beats, style, p)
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
    private fun gains(style: AutoMix.Style, p: Double, beats: Double): Pair<Double, Double> {
        val e = AutoMix.Companion::ease
        val (out, inn) = when (style) {
            AutoMix.Style.FILTER -> e((p - 0.6) / 0.4) to e(p / 0.55)
            AutoMix.Style.ECHO -> { val dry = 1 - min(4.0, beats / 4) / beats; e((p - dry) / (1 - dry)) to if (p < dry) 0.5 * e(p / dry) else 1.0 }
            else -> e(p) to e(p)
        }
        return cos(out * PI / 2) to sin(inn * PI / 2)
    }

    private fun rate(from: Song, now: Double, next: Double, to: Song, ask: Ask, s: Double, b: Double, beats: Double, style: AutoMix.Style): Double {
        val a = from.map; val m = to.map
        val bars = (beats / 4).roundToInt().coerceAtLeast(1)
        // ---- the blend, bar by bar
        var sing = 0.0; var quiet = 0.0; var bare = 0.0; var both = 0.0
        for (i in 0 until bars) {
            val (ga, gb) = gains(style, (i + 0.5) / bars, beats)
            val x = SongMap.barOf(s) + i; val y = SongMap.barOf(b + i * 4 * ask.ratio)
            val over = min(1.0, 2 * min(ga, gb))
            sing += a.vocalsAt(x) * m.vocalsAt(y) * over
            quiet += max(0.0, 0.6 - max(a.loudAt(x) * ga, m.loudAt(y) * gb))
            bare += max(0.0, 0.35 - max(a.drumsAt(x) * ga, m.drumsAt(y) * gb))
            both += min(1.0, over) * min(1f, a.loudAt(x) + 0.2f) * min(1f, m.loudAt(y) + 0.2f)
        }
        var score = 60.0 - 40 * sing / bars - 35 * quiet / bars - 12 * bare / bars
        // A long stretch of singing over singing is worse than a moment of it.
        score -= 3 * max(0.0, sing - 0.5)
        // ---- keys that clash: every bar the two are heard together costs
        val clash = max(0.0, 0.5 - ask.keyFit) * 2
        score -= 26 * clash * min(1.0, both / 4)

        // ---- where the old song is left
        val end = SongMap.barOf(s + beats + 0.01)
        score += phrase(a, end) + 0.35 * phrase(a, SongMap.barOf(s))
        // ---- where the new one comes in, and what's left once it's alone
        val alone = SongMap.barOf(b + beats * ask.ratio + 0.01)
        score += if (to.cueFixed) 0.0 else 0.35 * phrase(m, SongMap.barOf(b))
        score += landing(m, alone, 1.0) + landing(m, SongMap.barOf(b + 4 * floor(beats / 8) * ask.ratio), 0.4)
        score -= 28 * max(0.0, 0.65 - m.mean(m.loud, alone, alone + 8).toDouble())
        // Bars of the new song nobody gets to hear: an instrumental intro is easily missed, a verse isn't.
        for (y in SongMap.barOf(4 * ceil(to.cueBeat / 4 - 1e-6)) until SongMap.barOf(b))
            score -= 0.15 + 0.6 * m.vocalsAt(y) * m.loudAt(y) + 0.4 * max(0f, m.loudAt(y) - 0.5f)

        // ---- style and length: what was asked for, unless something else is clearly better
        score -= when (style) { AutoMix.Style.SMOOTH -> 0.0; AutoMix.Style.FILTER -> 3.0; AutoMix.Style.ECHO -> 4.0; else -> 9.0 } *
            (if (ask.style == AutoMix.Style.AUTO) 1 else 0)
        if (style != AutoMix.Style.QUICK) { var l = ask.bars * 4.0; while (l > beats + 0.1) { score -= 5; l /= 2 } }

        // ---- when
        if (!ask.patient) return score - 0.45 * (s - next)
        return score - leaving(from, s, beats)
    }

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
        val outro = m.sections.lastOrNull()?.takeIf { it.kind == SongMap.Kind.OUTRO }
        if (outro != null && SongMap.barOf(s) == outro.start) cost -= 8
        return cost
    }

    private fun why(from: Song, to: Song, ask: Ask, p: MixPlan): List<String> {
        val a = from.map; val m = to.map
        val out = ArrayList<String>()
        val s = SongMap.barOf(p.outBeat); val end = SongMap.barOf(p.outBeat + p.beats + 0.01)
        val alone = SongMap.barOf(p.inBeat + p.beats * ask.ratio + 0.01)
        val landed = m.sections.firstOrNull { it.start == alone }
        val left = a.sections.firstOrNull { it.end == end }
        val peaks = a.sections.filter { it.kind == SongMap.Kind.PEAK }
        when {
            a.sections.lastOrNull()?.let { it.kind == SongMap.Kind.OUTRO && it.start == s } == true -> out += "as the outro starts"
            left != null && left.kind == SongMap.Kind.PEAK && left == peaks.lastOrNull() && peaks.size > 1 -> out += "after the last chorus"
            left != null && left.kind == SongMap.Kind.PEAK -> out += "as the chorus ends"
            left != null && left.kind == SongMap.Kind.VERSE -> out += "as the verse ends"
        }
        if (landed?.kind == SongMap.Kind.PEAK) out += "its drop lands as the blend ends"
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
