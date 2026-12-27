package com.mixdeck.engine

import java.util.Locale
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * "What should I play next?" with everything that speaks for a song. [NextTrack] says how well it
 * mixes; this adds whether it belongs after the playing song: people play the two together, it goes
 * with the last few songs too, it's from the same years, this user likes such songs.
 *
 *     base  = weighted mean of  mix 56 · together 32 · era 12      (parts nobody knows are left out)
 *     score = base + set (0..6) + mixed before (0..15) + taste (±8) + similar artist (3) − same artist again (0..10)
 *     score = at most what the tempo and the keys allow (see "veto"), 0..100
 *
 * **Mix** is NextTrack's four fits with its own weights for the direction. An uncertain key counts as
 * [KEY_UNSURE] (songs with no clear key rarely clash). A song nobody has listened to yet counts as
 * [MIX_UNHEARD], what songs from the same lists turn out to be on average, so a strong companion
 * waits near the top instead of at the end.
 *
 * **Together** is how strongly YouTube ties the two ([Evidence.together]): the best single sign that
 * a crowd that likes this song will like that one. It weighs more than half of the mix: the
 * strongest companion wins over a stranger that mixes perfectly, but not over a good companion that
 * mixes much better.
 *
 * **Veto.** Some things can't be mixed however popular they are: a big tempo stretch ([Fit.cap]),
 * and keys that clash when both are known for sure ([CLASH_CAP]). Those cap the score at 1-2 stars.
 *
 * **Twists** (songs from another style) have no "together" by definition: they get [TWIST_TOGETHER],
 * so one that mixes really well lands among the good companions and a so-so one below them.
 *
 * All pure functions: no clock, no files, no network.
 */
object NextRank {
    /** What's known about a song besides how it mixes. The defaults mean "nothing". */
    data class Evidence(
        /** How strongly YouTube ties it to the playing song, 0..1; 0 = asked, but not in its lists. NaN = not asked. */
        val together: Double = Double.NaN,
        /** How many different lists agree on it (radio, mix, "you might also like" …). */
        val sources: Int = 0,
        /** YouTube Music names its artist as similar to the playing song's. */
        val similarArtist: Boolean = false,
        /** The years the two came out, 0 = unknown. */
        val year: Int = 0,
        val nowYear: Int = 0,
        /** How well it goes with the songs played before this one, 0..1, and with how many of them. */
        val set: Double = 0.0,
        val setSongs: Int = 0,
        /** The artist was played lately: 1 = the playing song's, 2 = the one before … 0 = not in the last few. */
        val artistAgo: Int = 0,
        /** What the user's own choices say about songs like this, −1 (never) .. 1 (always), and why ("you like Ludacris"). */
        val taste: Double = 0.0,
        val tasteWhy: String? = null,
        /** The user has mixed these two before and let it play, 0..1 (fades with time). */
        val mixedBefore: Double = 0.0,
        /** A twist's own line ("Twist: 70s disco …"), or null for a song like this one. */
        val twist: String? = null,
    )

    /** A song's place: [score] 0..100, [stars] 1..5, the one line shown under its title and the longer reasons. */
    data class Rated(val score: Float, val stars: Int, val why: String, val reasons: List<Reason>, val heard: Boolean)

    // ------------------------------------------------------------------ weights

    const val W_MIX = 56.0
    const val W_TOGETHER = 32.0
    const val W_ERA = 12.0

    /** How well an uncertain key counts as fitting, how an unknown energy and sound do, and a song not listened to yet. */
    const val KEY_UNSURE = 0.55
    private const val ENERGY_UNSURE = 0.6
    private const val SOUND_UNSURE = 0.5
    const val MIX_UNHEARD = 0.5

    /** What a twist gets for "together". */
    const val TWIST_TOGETHER = 0.45

    // Points on top of the weighted mean, each bounded. The set so far counts little: in 14 playlists people
    // made, what goes with the songs before the last one was hardly likelier to come next.
    const val MAX_SET = 6.0
    const val MAX_MIXED_BEFORE = 15.0
    const val MAX_TASTE = 8.0
    private const val SIMILAR_ARTIST = 3.0

    /** Points off when the artist was played 1, 2, 3 … songs ago (1 = it's playing now). */
    private val REPEAT = doubleArrayOf(0.0, 10.0, 9.0, 6.0, 4.0, 2.0)

    /** Points off for each song by the same artist already higher in the list. */
    private const val SAME_ARTIST_IN_LIST = 5.0

    /** Years apart → fit … */
    private val ERA_X = doubleArrayOf(3.0, 6.0, 10.0, 16.0, 25.0, 40.0)
    private val ERA_Y = doubleArrayOf(1.0, 0.85, 0.65, 0.4, 0.2, 0.1)

    /** … but a later year counts only half against a song: it's often just the year of a reissue. An earlier one is certain. */
    private const val ERA_LATER = 0.5

    /** The most a song can score when its keys clash for sure: 2 stars. Distant keys are held back less. */
    const val CLASH_CAP = 54.0
    private val CLASH_X = doubleArrayOf(0.12, 0.30)
    private val CLASH_Y = doubleArrayOf(CLASH_CAP, 100.0)

    /** The keys' trust from which a clash starts to hold a song back, and from which it does so fully. */
    private const val CLASH_TRUST_LOW = 0.5
    private const val CLASH_TRUST_HIGH = 0.9

    /** Minimum score for 5, 4, 3 and 2 stars. (3: one that mixes really well, though YouTube never lists the two together.) */
    private val STAR_MIN = doubleArrayOf(84.0, 72.0, 55.0, 44.0)

    /** The best twist never sits lower than this (from 0), so there's always a surprise in view … */
    const val TWIST_SLOT = 3

    /** … when it has at least this many stars. */
    const val TWIST_STARS = 3

    // ------------------------------------------------------------------ one song

    /**
     * Rates one song. [s] is how it mixes with the playing song, or null while nobody has listened to
     * it. [after] is the playing song's short title, for the reasons.
     */
    fun rate(s: Suggestion?, e: Evidence, after: String, direction: Direction = Direction.KEEP): Rated {
        val mix = mix(s, direction)
        val together = if (e.twist != null) TWIST_TOGETHER else e.together
        val era = if (e.twist != null) Double.NaN else eraFit(e.year, e.nowYear)
        var sum = W_MIX * mix; var weight = W_MIX
        if (!together.isNaN()) { sum += W_TOGETHER * together.coerceIn(0.0, 1.0); weight += W_TOGETHER }
        if (!era.isNaN()) { sum += W_ERA * era; weight += W_ERA }
        var total = 100 * sum / weight
        total += MAX_SET * e.set.coerceIn(0.0, 1.0)
        total += MAX_MIXED_BEFORE * e.mixedBefore.coerceIn(0.0, 1.0)
        total += MAX_TASTE * e.taste.coerceIn(-1.0, 1.0)
        if (e.similarArtist) total += SIMILAR_ARTIST
        // Two they've mixed before are welcome again, whoever sings them.
        if (e.artistAgo > 0 && e.mixedBefore < 0.5) total -= REPEAT[min(e.artistAgo, REPEAT.size - 1)]
        val veto = veto(s)
        total = min(total, veto).coerceIn(0.0, 100.0)
        val score = ((total * 10).roundToInt() / 10.0).toFloat()
        return Rated(score, stars(score.toDouble()), why(s, e, after, veto), reasons(s, e, after, veto), s != null)
    }

    /** How well it mixes, 0..1. */
    fun mix(s: Suggestion?, direction: Direction = Direction.KEEP): Double {
        val f = s?.fit ?: return MIX_UNHEARD
        val w = NextTrack.weights(direction)
        val key = KEY_UNSURE + (f.key - KEY_UNSURE) * f.keyTrust
        return (w[0] * key + w[1] * f.tempo + w[2] * (if (f.energy.isNaN()) ENERGY_UNSURE else f.energy) +
            w[3] * (if (f.sound.isNaN()) SOUND_UNSURE else f.sound)) / w.sum()
    }

    /** The most a song can score whatever else speaks for it (100 = no limit). */
    fun veto(s: Suggestion?): Double {
        val f = s?.fit ?: return 100.0
        val sure = ((f.keyTrust - CLASH_TRUST_LOW) / (CLASH_TRUST_HIGH - CLASH_TRUST_LOW)).coerceIn(0.0, 1.0)
        val clash = 100 - (100 - interp(f.key, CLASH_X, CLASH_Y)) * sure
        return min(f.cap, clash)
    }

    /** How well a song from [year] goes with one from [nowYear], 0..1 by the years between them; NaN when either isn't known. */
    fun eraFit(year: Int, nowYear: Int): Double {
        if (year <= 0 || nowYear <= 0) return Double.NaN
        val fit = interp(abs(year - nowYear).toDouble(), ERA_X, ERA_Y)
        return if (year > nowYear) 1 - ERA_LATER * (1 - fit) else fit
    }

    fun stars(score: Double): Int = 5 - STAR_MIN.count { score < it }

    /**
     * Turns a place in several lists into one strength, 0..1: [fused] is the sum of weight / (25 + rank)
     * over the lists. First in the radio alone gives 0.74, first in radio and mix 0.88, the middle of
     * the radio 0.5, the end of it 0.38, only in a neighbour's radio 0.28.
     */
    fun strength(fused: Double): Double = if (fused > 0) 1 - exp(-fused / 0.0285) else 0.0

    // ------------------------------------------------------------------ the list

    /**
     * Puts rated songs in order, best first. Each further song by an artist already in the list counts
     * a little less, and the best twist (from [TWIST_STARS] stars) stays within the first few places.
     * [artist] is a key to compare (empty = unknown). Songs that score the same keep their order.
     */
    fun <T> order(items: List<T>, rated: (T) -> Rated, artist: (T) -> String, twist: (T) -> Boolean): List<T> {
        val left = items.toMutableList()
        val out = ArrayList<T>(items.size)
        val seen = HashMap<String, Int>()
        while (left.isNotEmpty()) {
            var best = 0; var bestScore = -1e9
            for ((i, x) in left.withIndex()) {
                val a = artist(x)
                val v = rated(x).score - SAME_ARTIST_IN_LIST * (if (a.isEmpty()) 0 else seen[a] ?: 0)
                if (v > bestScore + 1e-6) { bestScore = v; best = i }
            }
            val x = left.removeAt(best)
            artist(x).let { if (it.isNotEmpty()) seen[it] = (seen[it] ?: 0) + 1 }
            out += x
        }
        val t = out.indexOfFirst { twist(it) && rated(it).heard }
        if (t > TWIST_SLOT && rated(out[t]).stars >= TWIST_STARS) out.add(TWIST_SLOT, out.removeAt(t))
        return out
    }

    // ------------------------------------------------------------------ words

    /** A piece of the one-line reason: how much it matters and its place in the line. */
    private class Bit(val text: String, val points: Double, val place: Int)

    /**
     * The one line under a suggestion: its up to three best points, then what holds it back, e.g.
     * "Often played after Hot in Herre · same tempo · 8A → 9A", "You've mixed these two before · same key 8A",
     * "Same era (2002) · a little more energy", "Often played after Dreams, but the keys clash (8A → 2A)".
     */
    private fun why(s: Suggestion?, e: Evidence, after: String, veto: Double): String {
        if (e.twist != null) return e.twist + (warning(s, veto)?.let { ", but $it" } ?: "")
        val bits = ArrayList<Bit>()
        if (e.mixedBefore >= MIXED) bits += Bit("you've mixed these two before", 100.0, 0)
        when {
            e.mixedBefore >= MIXED || e.together.isNaN() -> {}
            e.together >= OFTEN -> bits += Bit("often played after $after", 40 * e.together, 1)
            e.together >= SOMETIMES -> bits += Bit("goes with $after", 24 * e.together, 1)
            e.similarArtist -> bits += Bit("an artist like the one playing", 8.0, 1)
        }
        // Rarer news than the tempo and the key, which the row shows anyway.
        if (e.setSongs >= 2) bits += Bit("goes with your last ${e.setSongs + 1} songs", 16.0 + 5 * e.setSongs, 2)
        if (e.tasteWhy != null && e.taste >= 0.15) bits += Bit(e.tasteWhy, 12 + 12 * e.taste, 3)
        val warn = warning(s, veto)
        if (s != null) {
            tempoBit(s)?.let { bits += it }
            keyBit(s)?.let { bits += it }
            energyBit(s)?.let { bits += it }
        }
        eraFit(e.year, e.nowYear).let { if (it >= 1.0) bits += Bit("same era (${e.year})", 9.0, 4) }
        val best = bits.sortedByDescending { it.points }.take(if (warn != null) 1 else 3).sortedBy { it.place }.joinToString(" · ") { it.text }
        val line = when {
            best.isEmpty() && warn == null -> if (s == null) "Not listened to yet" else "Mixes fairly well"
            best.isEmpty() -> warn!!
            warn == null -> best
            else -> "$best, but $warn"
        }
        return line.replaceFirstChar { it.titlecase(Locale.ROOT) }
    }

    /** What stands in the way of a good mix, in a few words, or null. */
    private fun warning(s: Suggestion?, veto: Double): String? {
        if (s == null || veto >= STAR_MIN[1]) return null
        val f = s.fit
        return when {
            !f.beat -> "it has no steady beat to sync"
            f.cap <= veto + 1e-9 -> "it needs ${NextTrack.fmtPct(s.pitchToSync)} tempo"
            else -> "the keys clash" + if (s.keyFrom != null && s.keyTo != null) " (${s.keyFrom.camelot} → ${s.keyTo.camelot})" else ""
        }
    }

    private fun tempoBit(s: Suggestion): Bit? {
        if (!s.fit.beat || s.fit.cap < 100) return null
        val p = abs(s.pitchToSync)
        val feel = when { s.halfDouble > 0 -> " at double time"; s.halfDouble < 0 -> " at half time"; else -> "" }
        return when {
            p < 0.005 -> Bit("same tempo$feel", 22.0, 5)
            p <= 0.03 -> Bit("${NextTrack.fmtPct(s.pitchToSync)} tempo$feel", 14.0, 5)
            p <= 0.045 -> Bit("${NextTrack.fmtPct(s.pitchToSync)} tempo$feel", 6.0, 5)
            else -> null
        }
    }

    private fun keyBit(s: Suggestion): Bit? {
        val a = s.keyFrom; val b = s.keyTo
        if (a == null || b == null || !s.keyInTune || s.fit.keyTrust < 0.4 || s.fit.key < 0.5) return null
        return when {
            s.keyShift != 0 -> Bit("fits shifted ${NextTrack.shiftWords(s.keyShift)}", 20.0, 6)
            a == b -> Bit("same key ${b.camelot}", 24.0, 6)
            else -> Bit("${a.camelot} → ${b.camelot}", 20 * s.fit.key, 6)
        }
    }

    private fun energyBit(s: Suggestion): Bit? =
        if (s.fit.energy >= 0.8) NextTrack.energyPhrase(s.fit.energyChange)?.let { Bit(it, if (it == "same energy") 5.0 else 7.0, 7) } else null

    /** The reasons shown when a suggestion is opened: what else speaks for it first, then how it mixes. */
    private fun reasons(s: Suggestion?, e: Evidence, after: String, veto: Double): List<Reason> {
        val out = ArrayList<Reason>()
        if (e.mixedBefore >= MIXED) out += Reason("You've mixed these two before and let it play.", true)
        when {
            e.twist != null || e.together.isNaN() -> {}
            e.together >= OFTEN -> out += Reason(sentence("On YouTube, people often play it after $after${agree(e.sources)}"), true)
            e.together >= SOMETIMES -> out += Reason(sentence("YouTube lists it with $after${agree(e.sources)}"), true)
        }
        if (e.similarArtist) out += Reason("YouTube Music calls the artist similar to the one playing.", true)
        when {
            e.setSongs >= 2 -> out += Reason("It goes with the ${e.setSongs} songs you played before this one, too.", true)
            e.setSongs == 1 -> out += Reason("It goes with a song you played before this one, too.", true)
        }
        if (e.tasteWhy != null && abs(e.taste) >= 0.15) out += Reason(sentence(e.tasteWhy), e.taste > 0)
        if (e.year > 0 && e.nowYear > 0 && e.twist == null) {
            val d = abs(e.year - e.nowYear)
            if (d <= 3) out += Reason("From the same years (${e.year}).", true)
            else if (d > 16 && e.year < e.nowYear) out += Reason("From another time (${e.year}).", false)
        }
        if (e.artistAgo > 0 && e.mixedBefore < 0.5) out += Reason(
            if (e.artistAgo == 1) "The same artist as the one playing, so it's held back a little."
            else "You played this artist ${e.artistAgo - 1} song${if (e.artistAgo == 2) "" else "s"} before this one, so it's held back a little.", false)
        if (s != null) out += s.reasons
        // Asked, and in none of the lists: what a good mix lacks when it doesn't get more stars.
        if (e.twist == null && e.sources == 0 && e.together < SOMETIMES) out += Reason(sentence("YouTube doesn't list it among the songs to play after $after"), false)
        return out
    }

    /** Capital first, full stop last, unless a name brings its own ("You like The Notorious B.I.G.", "… after Where Is the Love?"). */
    private fun sentence(text: String) = text.replaceFirstChar { it.titlecase(Locale.ROOT) } + if (text.last() in ".!?…") "" else "."

    private fun agree(sources: Int) = if (sources >= 2) " ($sources of its lists agree)" else ""

    /** From here on YouTube ties two songs so strongly that people "often" play them together; below, they "go with" each other. */
    const val OFTEN = 0.55
    const val SOMETIMES = 0.35

    /** From here on [Evidence.mixedBefore] is worth telling: one good mix counts for some seven months. */
    const val MIXED = 0.25

    private fun interp(x: Double, xs: DoubleArray, ys: DoubleArray): Double {
        if (x.isNaN()) return ys.last()
        if (x <= xs[0]) return ys[0]
        for (i in 1 until xs.size) if (x <= xs[i]) return ys[i - 1] + (x - xs[i - 1]) / (xs[i] - xs[i - 1]) * (ys[i] - ys[i - 1])
        return ys.last()
    }
}
