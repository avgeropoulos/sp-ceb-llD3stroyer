package com.mixdeck.engine

import java.util.Locale
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.roundToInt
import kotlin.random.Random

/**
 * A style to borrow a "twist" from: a genre, era or scene with its usual tempo and energy, and the
 * searches that find its songs. [name] is what the DJ reads ("Twist: 70s disco at the same 118 BPM").
 */
data class TwistBucket(
    val id: String,
    val name: String,
    /** The style's usual tempo range at normal speed. */
    val minBpm: Double,
    val maxBpm: Double,
    /** Its usual energy on MixDeck's 1..10 scale. */
    val minEnergy: Float,
    val maxEnergy: Float,
    /** Searches that find its songs (one is picked per run, so runs vary). */
    val queries: List<String>,
    /** Words in a song's title or artist that say it's already this style (lower case). */
    val words: List<String> = emptyList(),
)

/** A style chosen for the playing song: how its tempo lines up (0 same, +1 double, −1 half) and how far off its range is. */
data class TwistPlan(val bucket: TwistBucket, val halfDouble: Int, val tempoOff: Double, val energyOff: Double)

/**
 * "Twists": songs from a different genre, era or scene that still mix well with the playing song —
 * a tempo that syncs (the same, or half/double time), a key next door on the Camelot wheel, and a
 * similar energy. A 2000s hip-hop song at 107 BPM can go to a funk record or an Afrobeats song at
 * the same tempo; at 87 BPM, to drum & bass at double time.
 *
 * Finding them works in two steps:
 *  1. [plan] picks a few styles whose usual tempo (or half/double) and energy are near the playing
 *     song's, leaving out the style the song itself belongs to. Media code searches YouTube for songs
 *     in those styles, keeping only artists outside the playing song's scene.
 *  2. Once a candidate is downloaded and analysed, [misfit] checks it with [NextTrack]: only songs
 *     that really sync, sit in a neighbouring key and keep the energy become twists, with a short
 *     [reason] the DJ sees. Most songs have no clear key (4 of 5 in a test with real ones). That's
 *     no clash: they may become twists, too, when the tempo hardly has to change. About a third of
 *     the songs tried pass; when only sure keys did, it was one in twenty.
 */
object Twists {
    /** Most tempo change SYNC may need for a twist (6% ≈ one semitone on vinyl-style decks). */
    const val MAX_TEMPO = 0.06

    /** … and with key lock, where a tempo change leaves the voices alone. */
    const val MAX_TEMPO_LOCKED = 0.10

    /** Most energy difference (1..10 scale) for a twist. */
    const val MAX_ENERGY = 2f

    /** Keys trusted below this confidence don't count as "in a neighbouring key". */
    const val KEY_TRUST = 0.3f

    /** Without a sure key, SYNC may move the tempo by this much at most: less than half a semitone, so what fits as recorded still does … */
    const val UNSURE_TEMPO = 0.03

    /** … or this much with key lock (the keys stay, and so do the voices). */
    const val UNSURE_TEMPO_LOCKED = 0.06

    /** From this confidence on a key is a fair guess: a twist mustn't clash with it. */
    const val KEY_GUESS = 0.15f

    /** [Fit.key] below this is a clash. */
    private const val KEY_CLASH = 0.3

    /** A style may sit this far (as a fraction) from the playing tempo and still be tried. */
    const val PLAN_TEMPO = 0.05

    /** … and this many energy levels away. */
    const val PLAN_ENERGY = 2.5

    /** Extra cost for styles that only line up at half/double time: a groove change. */
    private const val HALF_DOUBLE_COST = 0.02

    private fun b(
        id: String, name: String, bpm: ClosedFloatingPointRange<Double>, energy: ClosedFloatingPointRange<Float>,
        queries: List<String>, words: List<String> = emptyList(),
    ) = TwistBucket(id, name, bpm.start, bpm.endInclusive, energy.start, energy.endInclusive, queries, words)

    /**
     * The styles twists come from. Tempo and energy are typical, not strict: [fits] checks the real
     * song. The search words were tried out on YouTube Music: the first songs they bring are well
     * known and really of that style. (Deep house, nu-disco and moombahton had to go: what YouTube
     * finds for them is hardly known or of another style.)
     */
    val BUCKETS: List<TwistBucket> = listOf(
        b("disco", "70s disco", 110.0..128.0, 6f..8f, listOf("70s disco classics", "70s disco hits"), listOf("disco")),
        b("funk", "70s funk", 95.0..116.0, 5f..8f, listOf("70s funk classics", "70s funk hits"), listOf("funk")),
        b("soul", "Motown soul", 95.0..130.0, 4f..7f, listOf("motown classics", "motown hits"), listOf("motown", "soul")),
        b("boogie", "80s boogie", 105.0..122.0, 5f..7f, listOf("80s boogie funk", "80s funk hits"), listOf("boogie")),
        b("synthpop", "80s pop", 110.0..132.0, 5f..7f, listOf("80s synth pop hits", "80s new wave hits", "80s pop hits"), listOf("synth", "new wave")),
        b("italo", "Italo disco", 115.0..128.0, 6f..8f, listOf("italo disco classics", "italo disco hits"), listOf("italo")),
        b("newjack", "new jack swing", 100.0..116.0, 6f..8f, listOf("new jack swing", "new jack swing classics"), listOf("new jack")),
        b("boombap", "90s hip-hop", 84.0..98.0, 5f..7f, listOf("90s hip hop classics", "90s rap classics"), listOf("hip hop", "rap")),
        b("rnb", "2000s R&B", 85.0..105.0, 5f..7f, listOf("2000s rnb hits", "2000s r&b classics"), listOf("r&b", "rnb")),
        b("house", "90s house", 120.0..128.0, 6f..9f, listOf("90s house classics", "90s house hits"), listOf("house")),
        b("garage", "UK garage", 128.0..136.0, 6f..8f, listOf("uk garage classics", "uk garage anthems"), listOf("garage", "2 step")),
        b("dnb", "drum & bass", 168.0..178.0, 7f..9f, listOf("drum and bass anthems", "drum and bass classics"), listOf("drum and bass", "dnb", "jungle")),
        b("eurodance", "90s dance", 123.0..140.0, 7f..9f, listOf("90s dance hits", "eurodance hits", "90s techno hits"), listOf("eurodance", "techno")),
        b("bigbeat", "big beat", 120.0..138.0, 7f..9f, listOf("big beat classics"), listOf("big beat", "breakbeat")),
        b("afrobeats", "Afrobeats", 98.0..118.0, 5f..8f, listOf("afrobeats hits", "naija hits"), listOf("afrobeat", "afro", "naija")),
        b("amapiano", "amapiano", 108.0..116.0, 5f..7f, listOf("amapiano hits"), listOf("amapiano")),
        b("reggaeton", "reggaeton", 88.0..100.0, 6f..8f, listOf("reggaeton classics", "reggaeton hits"), listOf("reggaeton", "perreo")),
        b("dancehall", "dancehall", 90.0..105.0, 6f..8f, listOf("dancehall hits", "dancehall classics"), listOf("dancehall")),
        b("reggae", "roots reggae", 70.0..85.0, 3f..6f, listOf("roots reggae classics", "roots reggae hits"), listOf("reggae")),
        b("cumbia", "cumbia", 85.0..100.0, 5f..7f, listOf("cumbias clasicas", "cumbia hits"), listOf("cumbia")),
        b("baile", "baile funk", 125.0..135.0, 7f..9f, listOf("funk brasileiro", "baile funk"), listOf("baile", "funk carioca")),
        b("electroswing", "electro swing", 120.0..130.0, 6f..8f, listOf("electro swing", "electro swing hits"), listOf("swing")),
        b("indiedance", "indie dance", 115.0..130.0, 6f..8f, listOf("indie dance classics"), listOf("indie")),
        b("kpop", "K-pop", 100.0..130.0, 6f..8f, listOf("kpop hits", "kpop classics"), listOf("k-pop", "kpop")),
        b("acidjazz", "acid jazz", 95.0..115.0, 4f..6f, listOf("acid jazz classics"), listOf("jazz")),
    )

    fun bucket(id: String): TwistBucket? = BUCKETS.firstOrNull { it.id == id }

    /**
     * How a style's tempo lines up with [bpm] (the playing tempo): (half/double, how far outside its
     * range as a fraction, 0 = inside). The same tempo wins over half/double unless clearly better.
     */
    fun tempoMatch(bpm: Double, bucket: TwistBucket): Pair<Int, Double>? {
        if (!(bpm > 0) || !bpm.isFinite()) return null
        return listOf(0, 1, -1).map { hd ->
            val x = when (hd) { 1 -> bpm * 2; -1 -> bpm / 2; else -> bpm }
            val off = when {
                x < bucket.minBpm -> (bucket.minBpm - x) / bucket.minBpm
                x > bucket.maxBpm -> (x - bucket.maxBpm) / bucket.maxBpm
                else -> 0.0
            }
            hd to off
        }.minByOrNull { (hd, off) -> off + if (hd != 0) HALF_DOUBLE_COST else 0.0 }
    }

    /** Energy levels outside the style's usual range (0 inside; 0 when unknown). */
    fun energyOff(energy: Float, bucket: TwistBucket): Double = when {
        energy.isNaN() -> 0.0
        energy < bucket.minEnergy -> (bucket.minEnergy - energy).toDouble()
        energy > bucket.maxEnergy -> (energy - bucket.maxEnergy).toDouble()
        else -> 0.0
    }

    /** Styles a song already belongs to, going by words in its title and artist ("… (Deep House Remix)"). */
    fun sceneOf(text: String): Set<String> {
        val low = " " + text.lowercase(Locale.ROOT).replace(Regex("""[^\p{L}\p{N}&]+"""), " ") + " "
        return BUCKETS.filter { b -> b.words.any { w -> " $w " in low } }.map { it.id }.toSet()
    }

    /** The share of a style's songs that would sync with [bpm] within [maxTempo], if they're spread evenly over its usual tempos. */
    fun syncShare(bpm: Double, p: TwistPlan, maxTempo: Double = MAX_TEMPO): Double {
        val x = bpm * when { p.halfDouble > 0 -> 2.0; p.halfDouble < 0 -> 0.5; else -> 1.0 }
        val b = p.bucket
        return ((minOf(x * (1 + maxTempo), b.maxBpm) - maxOf(x * (1 - maxTempo), b.minBpm)) / (b.maxBpm - b.minBpm)).coerceIn(0.0, 1.0)
    }

    /**
     * Up to [count] styles to look for twists in, for a song playing at [bpm] with [energy]: styles
     * whose usual tempo (or half/double) is within [PLAN_TEMPO] and energy within [PLAN_ENERGY].
     * [exclude] (style ids) are left out: the playing song's own style and ones tried already.
     * Closer styles are likelier, and so are ones where most songs would sync ([syncShare]), but
     * [random] varies the choice so each run brings other styles.
     */
    fun plan(bpm: Double, energy: Float, exclude: Set<String> = emptySet(), count: Int = 4, random: Random = Random.Default): List<TwistPlan> {
        val pool = BUCKETS.filter { it.id !in exclude }.mapNotNull { b ->
            val (hd, off) = tempoMatch(bpm, b) ?: return@mapNotNull null
            val e = energyOff(energy, b)
            if (off > PLAN_TEMPO || e > PLAN_ENERGY) null else TwistPlan(b, hd, off, e)
        }.toMutableList()
        val out = ArrayList<TwistPlan>()
        while (out.size < count && pool.isNotEmpty()) {
            val w = pool.map { p -> (0.02 + syncShare(bpm, p)) * exp(-(p.tempoOff * 40 + (if (p.halfDouble != 0) 0.6 else 0.0) + p.energyOff * 0.5)) }
            var r = random.nextDouble() * w.sum()
            var i = 0
            while (i < pool.size - 1 && r >= w[i]) { r -= w[i]; i++ }
            out += pool.removeAt(i)
        }
        return out
    }

    /** True when keys [a] and [b] are neighbours on the Camelot wheel: the same, its relative (8A/8B), or one step (8A/9A). */
    fun camelotNeighbours(a: MusicalKey, b: MusicalKey): Boolean {
        val d = Math.floorMod(a.camelotNumber - b.camelotNumber, 12).let { minOf(it, 12 - it) }
        return d == 0 || (d == 1 && a.minor == b.minor)
    }

    /** Why a scored candidate is not a twist ("tempo", "key", "energy", "fit"), or null when it is one. [keyLock] = the decks keep the keys. */
    fun misfit(s: Suggestion, now: TrackProfile, keyLock: Boolean = false): String? {
        val c = s.track
        if (!(c.bpm > 0) || !(now.bpm > 0) || abs(s.pitchToSync) > (if (keyLock) MAX_TEMPO_LOCKED else MAX_TEMPO)) return "tempo"
        val from = s.keyFrom
        val to = s.keyTo
        if (keysSure(now, c)) {
            if (!s.keyInTune || from == null || to == null || !camelotNeighbours(from, to)) return "key"
        } else { // no sure key: fine when what can be heard of the keys doesn't clash, and the tempo stays or all the rest fits very well
            if (now.keyConfidence >= KEY_GUESS && c.keyConfidence >= KEY_GUESS && s.fit.key < KEY_CLASH) return "key"
            if (s.stars < 4 && abs(s.pitchToSync) > (if (keyLock) UNSURE_TEMPO_LOCKED else UNSURE_TEMPO)) return "key"
        }
        if (!now.energy.isNaN() && !c.energy.isNaN() && abs(now.energy - c.energy) > MAX_ENERGY) return "energy"
        if (s.stars < 3) return "fit"
        return null
    }

    /** Both songs have a key that can be relied on. */
    fun keysSure(now: TrackProfile, c: TrackProfile) = now.key != null && c.key != null && now.keyConfidence >= KEY_TRUST && c.keyConfidence >= KEY_TRUST

    /** True when a scored candidate mixes well enough to be offered as a twist. */
    fun fits(s: Suggestion, now: TrackProfile, keyLock: Boolean = false): Boolean = misfit(s, now, keyLock) == null

    /**
     * The line the DJ sees, e.g. "Twist: 70s disco at the same 107 BPM, 8A → 9A",
     * "Twist: drum & bass at double time (87 → 174 BPM), same key 8A". [playingBpm] is the playing
     * song's tempo as it plays now (its deck's tempo change included). Without [keysSure] nothing is
     * claimed about the keys.
     */
    fun reason(bucket: TwistBucket, s: Suggestion, playingBpm: Double, keysSure: Boolean = true): String {
        val bpm = playingBpm.roundToInt()
        val tempo = when {
            !(playingBpm > 0) || !(s.track.bpm > 0) -> null
            s.halfDouble > 0 -> "at double time ($bpm → ${bpm * 2} BPM)"
            s.halfDouble < 0 -> "at half time ($bpm → ${(playingBpm / 2).roundToInt()} BPM)"
            abs(s.pitchToSync) < 0.02 -> "at the same $bpm BPM"
            else -> "at $bpm BPM (${pct(s.pitchToSync)})"
        }
        val from = s.keyFrom
        val to = s.keyTo
        val key = when {
            from == null || to == null || !s.keyInTune || !keysSure -> null
            from == to -> "same key ${to.camelot}"
            else -> "${from.camelot} → ${to.camelot}"
        }?.let { if (s.keyShift != 0) "$it when shifted ${NextTrack.shiftWords(s.keyShift)}" else it }
        return "Twist: " + bucket.name + (tempo?.let { " $it" } ?: "") + (key?.let { ", $it" } ?: "")
    }

    private fun pct(f: Double): String {
        val v = (f * 100 * 10).roundToInt() / 10.0
        val s = if (v == v.toLong().toDouble()) "${abs(v).toLong()}" else String.format(Locale.ROOT, "%.1f", abs(v))
        return (if (v < 0) "−" else "+") + s + "%"
    }
}
