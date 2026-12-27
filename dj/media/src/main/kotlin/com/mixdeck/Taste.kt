package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.Suggestion
import com.mixdeck.engine.Twists
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.roundToLong

/**
 * What this user likes to play, learned on this device from what they do: which suggestions they
 * take and which they pass over, which songs they let play and which they drop, what they mix into
 * what, and what they mark "Not for me". Nothing leaves the device.
 *
 * It only nudges the suggestions ([verdict] is −1..1, worth at most a few points in
 * [com.mixdeck.engine.NextRank]) and always says why in plain words.
 *
 * **Artists, songs, eras and styles** each keep two counts, good and bad. An event adds to one of
 * them ([PICKED] … [SHOWN]), both fade by half every [HALF_LIFE_MS], and the opinion is
 *
 *     (good − bad) / (good + bad + prior)
 *
 * so one event says little, ten say a lot, and it never reaches ±1.
 *
 * **Tempo change, key fit and energy change** compare what the user takes with what they're offered:
 * both are counted in a few ranges (e.g. under 1%, 1–3%, 3–6%, 6–10%, more), start from what a
 * usual list offers ([Range.usual]), and the opinion of a range is (lift − 1) / (lift + 1), where
 * lift = its share of the songs taken / its share of the songs offered, held back until a few songs
 * were taken. A user who takes whatever comes has no opinion there; one who always takes the
 * smallest change soon does.
 *
 * **Pairs** the user mixed (and let play) are remembered longer ([PAIR_HALF_LIFE_MS]); **hidden**
 * songs ("Not for me") until the user picks one after all.
 *
 * Everything is bounded: at most [MAX_ARTISTS] artists, [MAX_SONGS] songs, [MAX_PAIRS] pairs and
 * [MAX_HIDDEN] hidden songs, the least used go first; the file stays under about 100 KB.
 */
class Taste(private val file: File?, private val clock: () -> Long = System::currentTimeMillis) {

    /** What's looked at in a song. */
    data class Traits(
        val name: SongName,
        /** The artist as written, for "you like Ludacris". */
        val artist: String = "",
        /** 0 = unknown. */
        val year: Int = 0,
        /** The style it was offered as a twist from ([com.mixdeck.engine.TwistBucket.id]), or null. */
        val style: String? = null,
        /** How it mixes with the song it was offered after: tempo change as a fraction, key fit 0..1, energy levels up. NaN = unknown. */
        val tempo: Double = Double.NaN,
        val key: Double = Double.NaN,
        val energy: Double = Double.NaN,
    ) {
        /** The same song with how it mixes, going by [s]. */
        fun mixing(s: Suggestion?): Traits = if (s == null) this else copy(
            tempo = if (s.fit.beat) abs(s.pitchToSync) else Double.NaN,
            key = if (s.fit.keyTrust >= 0.4) s.fit.key else Double.NaN,
            energy = s.fit.energyChange,
        )

        companion object {
            fun of(r: YtResult, year: Int = 0, style: String? = null) = Traits(SongName.of(r), shownArtist(Discovery.songOf(r).artist), year, style)

            fun of(t: Track) = Traits(SongName.of(t), shownArtist(Discovery.songOf(YtResult(t.source, t.id.removePrefix("yt_"), t.title, t.artist, 0)).artist), Discovery.yearOf(t.id.removePrefix("yt_")))

            private fun shownArtist(a: String) = a.trim().let { if (it.length <= 24) it else it.split(Regex("""\s*[,&]\s*""")).first().take(24).trim() }
        }
    }

    /** What the user's choices say about a song: −1 (avoids such songs) .. 1 (loves them), and the main reason in words. */
    class Verdict(val value: Double, val why: String?)

    /** Good and bad things that happened with one artist, song, era or style, fading since [at]. */
    private class Count(var good: Double, var bad: Double, var at: Long, val name: String = "") {
        fun fade(now: Long) { val f = faded(at, now, HALF_LIFE_MS); good *= f; bad *= f; at = maxOf(at, now) }
        fun opinion(now: Long, prior: Double): Double { val f = faded(at, now, HALF_LIFE_MS); return f * (good - bad) / (f * (good + bad) + prior) }
        fun size(now: Long) = faded(at, now, HALF_LIFE_MS) * (good + bad)
    }

    /** What was taken and what was offered in each range of something measured ([edges]: where ranges end). */
    private class Range(val edges: DoubleArray, val usual: DoubleArray) {
        val taken = DoubleArray(usual.size)
        val offered = DoubleArray(usual.size)
        var at = 0L

        fun of(x: Double) = edges.count { x >= it }

        fun fade(now: Long) {
            val f = faded(at, now, HALF_LIFE_MS)
            for (i in usual.indices) { taken[i] *= f; offered[i] *= f }
            at = maxOf(at, now)
        }

        fun opinion(x: Double, now: Long): Double {
            val b = of(x); val f = faded(at, now, HALF_LIFE_MS)
            val got = (f * taken[b] + RANGE_PRIOR * usual[b]) / (f * taken.sum() + RANGE_PRIOR)
            val had = (f * offered[b] + RANGE_PRIOR * usual[b]) / (f * offered.sum() + RANGE_PRIOR)
            val lift = got / had
            val n = f * taken.sum()
            return (lift - 1) / (lift + 1) * n / (n + RANGE_SURE)
        }
    }

    private val artists = LinkedHashMap<String, Count>()
    private val songs = LinkedHashMap<String, Count>()
    private val eras = LinkedHashMap<String, Count>()
    private val styles = LinkedHashMap<String, Count>()
    private val tempo = Range(doubleArrayOf(0.01, 0.03, 0.06, 0.10), doubleArrayOf(0.25, 0.30, 0.25, 0.12, 0.08))
    private val key = Range(doubleArrayOf(0.35, 0.60, 0.85), doubleArrayOf(0.30, 0.20, 0.20, 0.30))
    private val energy = Range(doubleArrayOf(-1.5, -0.5, 0.5, 1.5), doubleArrayOf(0.10, 0.20, 0.35, 0.25, 0.10))
    /** "a>b" → how often a was mixed into b (good), fading. */
    private val pairs = LinkedHashMap<String, Count>()
    /** Song keys marked "Not for me" → when. */
    private val hidden = LinkedHashMap<String, Long>()
    private var loaded = false

    // ------------------------------------------------------------------ what happened

    /**
     * The user took suggestion [t]. [passedOver]: the suggestions above it in the list, which they
     * saw and didn't take; [nearby]: ones just below it, offered at the same time.
     */
    @Synchronized fun picked(t: Traits, passedOver: List<Traits> = emptyList(), nearby: List<Traits> = emptyList()) {
        load()
        hidden.remove(t.name.key)
        count(t, PICKED)
        for (p in passedOver.takeLast(MAX_PASSED)) count(p, PASSED)
        took(t, passedOver.takeLast(MAX_PASSED) + nearby)
        changed()
    }

    /** Suggestions the user looked at without taking any: ones they never take slowly make room for others. */
    @Synchronized fun shown(list: List<Traits>) {
        if (list.isEmpty()) return
        load()
        val now = clock()
        for (t in list) add(songs, t.name.key, MAX_SONGS, SHOWN, now)
        changed()
    }

    /** A song played for over a minute. */
    @Synchronized fun played(t: Traits) { load(); count(t, PLAYED); changed() }

    /** [from] was mixed into [to], which was then left playing. [to]'s traits say how the two mix. */
    @Synchronized fun mixed(from: Traits, to: Traits) {
        load()
        count(to, MIXED)
        took(to, emptyList())
        val k = from.name.key + ">" + to.name.key
        val now = clock()
        val c = pairs.remove(k) ?: Count(0.0, 0.0, now)
        c.good = c.good * faded(c.at, now, PAIR_HALF_LIFE_MS) + 1; c.at = now
        pairs[k] = c
        trim(pairs, MAX_PAIRS) { it.good * faded(it.at, now, PAIR_HALF_LIFE_MS) }
        changed()
    }

    /** A song was started and taken off again within half a minute. */
    @Synchronized fun dropped(t: Traits) { load(); count(t, DROPPED); changed() }

    /** "Not for me": the song stays hidden, and such songs count a little less. */
    @Synchronized fun notForMe(t: Traits) {
        load()
        count(t, REJECTED)
        offered(listOf(t))
        hidden.remove(t.name.key)
        hidden[t.name.key] = clock()
        while (hidden.size > MAX_HIDDEN) hidden.remove(hidden.keys.first())
        changed()
    }

    /** Takes "Not for me" back. */
    @Synchronized fun undoNotForMe(t: Traits) {
        load()
        if (hidden.remove(t.name.key) == null) return
        count(t, REJECTED, back = true)
        changed()
    }

    // ------------------------------------------------------------------ what it says

    @Synchronized fun isHidden(name: SongName): Boolean { load(); return name.key in hidden }

    /** How sure it is that [from] into [to] works because the user did it before, 0..1 (the other way round counts half). */
    @Synchronized fun mixedBefore(from: SongName, to: SongName): Double {
        load()
        val now = clock()
        fun n(k: String) = pairs[k]?.let { it.good * faded(it.at, now, PAIR_HALF_LIFE_MS) } ?: 0.0
        return (PAIR_ONCE * maxOf(n(from.key + ">" + to.key), 0.5 * n(to.key + ">" + from.key))).coerceAtMost(1.0)
    }

    /**
     * What the user's choices say about [t]. The parts add up in points ([ARTIST_POINTS] …), at most
     * [FULL] either way. With [direction] up or down the user has just said what the energy should do,
     * so their usual taste in energy stays out of it.
     */
    @Synchronized fun verdict(t: Traits, direction: Direction = Direction.KEEP): Verdict {
        load()
        val now = clock()
        val parts = ArrayList<Pair<Double, String?>>()
        fun part(points: Double, good: String?, bad: String?) { if (points != 0.0) parts += points to if (points > 0) good else bad }
        /** One song says too little about a whole artist or style to claim "you like …". */
        fun Count.told(several: String, one: String? = null) = if (faded(at, now, HALF_LIFE_MS) * maxOf(good, bad) >= SEVERAL) several else one

        artists[t.name.artist]?.let {
            val who = t.artist.ifBlank { it.name }
            part(ARTIST_POINTS * it.opinion(now, ARTIST_PRIOR), it.told("you like $who"), it.told("you often pass over $who", "you passed over $who before"))
        }
        songs[t.name.key]?.let { part(SONG_POINTS * it.opinion(now, SONG_PRIOR), PLAYED_IT, "you passed it over before") }
        if (t.year > 0) eras[decade(t.year)]?.let {
            part(ERA_POINTS * it.opinion(now, ERA_PRIOR), "you like the ${decade(t.year)}", "you rarely pick songs from the ${decade(t.year)}")
        }
        t.style?.let { st -> styles[st]?.let {
            val name = Twists.bucket(st)?.name ?: st
            part(STYLE_POINTS * it.opinion(now, STYLE_PRIOR), it.told("you like $name"), it.told("you rarely pick $name"))
        } }
        if (!t.tempo.isNaN()) part(TEMPO_POINTS * tempo.opinion(t.tempo, now),
            if (t.tempo < 0.03) "you like small tempo changes" else if (t.tempo >= 0.06) "you like big tempo changes" else null,
            if (t.tempo >= 0.03) "you rarely pick this much tempo change" else null)
        if (!t.key.isNaN()) part(KEY_POINTS * key.opinion(t.key, now),
            if (t.key >= 0.85) "you like keys this close" else null,
            if (t.key < 0.6) "you rarely pick keys this far apart" else null)
        if (!t.energy.isNaN() && direction == Direction.KEEP) part(ENERGY_POINTS * energy.opinion(t.energy, now),
            when { t.energy >= 0.5 -> "you like to build up"; t.energy > -0.5 -> "you like to keep the energy"; else -> "you like to cool down" },
            if (abs(t.energy) >= 0.5) "you rarely pick a change of energy like this" else null)

        val sum = parts.sumOf { it.first }.coerceIn(-FULL, FULL)
        val why = parts.filter { it.first * sum > 0 && abs(it.first) >= WHY_POINTS && it.second != null }.maxByOrNull { abs(it.first) }?.second
        return Verdict(sum / FULL, why)
    }

    // ------------------------------------------------------------------ counting

    /** News worth [w] about a song's artist, the song, its era and style; [back] takes it back. */
    private fun count(t: Traits, w: Double, back: Boolean = false) {
        val now = clock()
        add(artists, t.name.artist, MAX_ARTISTS, w, now, t.artist, back)
        add(songs, t.name.key, MAX_SONGS, w, now, back = back)
        if (t.year > 0) add(eras, decade(t.year), 40, w, now, back = back)
        t.style?.let { add(styles, it, 60, w, now, back = back) }
    }

    private fun add(m: LinkedHashMap<String, Count>, k: String, max: Int, w: Double, now: Long, name: String = "", back: Boolean = false) {
        if (k.isEmpty()) return
        val c = m.remove(k) ?: if (back) return else Count(0.0, 0.0, now, name)
        c.fade(now)
        val d = if (back) -abs(w) else abs(w)
        if (w > 0) c.good = maxOf(0.0, c.good + d) else c.bad = maxOf(0.0, c.bad + d)
        m[k] = c // the latest goes last
        trim(m, max) { it.size(now) }
    }

    /** [t] was taken while [others] were on offer too. With nothing else on offer, the usual list stands in. */
    private fun took(t: Traits, others: List<Traits>) {
        val now = clock()
        for ((r, f) in ranges()) {
            val x = f(t)
            if (x.isNaN()) continue
            r.fade(now)
            r.taken[r.of(x)] += 1.0
            val o = others.map(f).filter { !it.isNaN() }
            if (o.isEmpty()) for (i in r.usual.indices) r.offered[i] += r.usual[i]
            else for (y in o + x) r.offered[r.of(y)] += 1.0 / (o.size + 1)
        }
    }

    private fun offered(l: List<Traits>) {
        val now = clock()
        for ((r, f) in ranges()) for (t in l) { val x = f(t); if (!x.isNaN()) { r.fade(now); r.offered[r.of(x)] += 0.5 } }
    }

    private fun ranges(): List<Pair<Range, (Traits) -> Double>> = listOf(tempo to { it.tempo }, key to { it.key }, energy to { it.energy })

    /** Keeps the [max] entries that weigh most (the newest always stays). */
    private fun trim(m: LinkedHashMap<String, Count>, max: Int, weight: (Count) -> Double) {
        if (m.size <= max) return
        val last = m.keys.last()
        val drop = m.entries.filter { it.key != last }.sortedBy { weight(it.value) }.take(m.size - max + max / 10).map { it.key }
        for (k in drop) m.remove(k)
    }

    // ------------------------------------------------------------------ the file

    private fun load() {
        if (loaded) return
        loaded = true
        val o = runCatching { JSONObject(file!!.readText()) }.getOrNull() ?: return
        fun counts(name: String, into: LinkedHashMap<String, Count>, max: Int) {
            val m = o.optJSONObject(name) ?: return
            val all = ArrayList<Pair<String, Count>>()
            for (k in m.keys()) {
                val a = m.optJSONArray(k) ?: continue
                val g = a.optDouble(0, 0.0); val b = a.optDouble(1, 0.0); val at = a.optLong(2)
                if (!(g >= 0) || !(b >= 0) || g > 1e6 || b > 1e6 || at <= 0) continue
                all += k to Count(g, b, at, a.optString(3))
            }
            // A JSON object has no order: oldest first, as they were added.
            for ((k, c) in all.sortedBy { it.second.at }.takeLast(max)) into[k] = c
        }
        runCatching {
            counts("artists", artists, MAX_ARTISTS); counts("songs", songs, MAX_SONGS)
            counts("eras", eras, 40); counts("styles", styles, 60); counts("pairs", pairs, MAX_PAIRS)
            fun range(name: String, r: Range) {
                val a = o.optJSONObject(name) ?: return
                val t = a.optJSONArray("taken"); val f = a.optJSONArray("offered")
                if (t == null || f == null || t.length() != r.taken.size || f.length() != r.offered.size) return
                for (i in r.taken.indices) {
                    r.taken[i] = t.optDouble(i, 0.0).takeIf { it >= 0 && it < 1e6 } ?: 0.0
                    r.offered[i] = f.optDouble(i, 0.0).takeIf { it >= 0 && it < 1e6 } ?: 0.0
                }
                r.at = a.optLong("at")
            }
            range("tempo", tempo); range("key", key); range("energy", energy)
            val h = o.optJSONObject("hidden")
            if (h != null) for ((k, at) in h.keys().asSequence().map { it to h.optLong(it) }.sortedBy { it.second }.toList().takeLast(MAX_HIDDEN)) hidden[k] = at
        }
    }

    private fun toJson(): JSONObject {
        fun r(x: Double) = (x * 1000).roundToLong() / 1000.0
        fun counts(m: Map<String, Count>) = JSONObject().apply {
            for ((k, c) in m) put(k, JSONArray().put(r(c.good)).put(r(c.bad)).put(c.at).also { if (c.name.isNotEmpty()) it.put(c.name) })
        }
        fun range(x: Range) = JSONObject().put("taken", JSONArray().apply { x.taken.forEach { put(r(it)) } })
            .put("offered", JSONArray().apply { x.offered.forEach { put(r(it)) } }).put("at", x.at)
        return JSONObject().put("v", 1)
            .put("artists", counts(artists)).put("songs", counts(songs)).put("eras", counts(eras)).put("styles", counts(styles))
            .put("tempo", range(tempo)).put("key", range(key)).put("energy", range(energy))
            .put("pairs", counts(pairs)).put("hidden", JSONObject().apply { for ((k, at) in hidden) put(k, at) })
    }

    private var saving = false

    /** Saves soon, off the caller's thread (decks and buttons call in here): events close together are saved once. */
    private fun changed() {
        if (file == null || saving) return
        saving = true
        SAVER.execute { flush() }
    }

    /** Saves now. */
    fun flush() {
        val f = file ?: return
        val text = synchronized(this) { saving = false; if (!loaded) return; toJson().toString() }
        synchronized(f.absolutePath.intern()) { f.writeSafely(text) }
    }

    companion object {
        // What happened, as good (+) or bad (−) news about a song's artist, era and style.
        const val PICKED = 1.0
        const val PLAYED = 1.0
        const val MIXED = 1.5
        const val DROPPED = -1.5
        const val REJECTED = -4.0
        const val PASSED = -0.2

        /** … and only about the song itself: on screen, but the user took nothing. */
        const val SHOWN = -0.25

        /** At most so many of the songs above the one taken count as passed over: further up they were seen long ago. */
        const val MAX_PASSED = 8

        /** News counts half after this long … */
        const val HALF_LIFE_MS = 45L * 24 * 3600_000

        /** … a pair that was mixed after this long. */
        const val PAIR_HALF_LIFE_MS = 120L * 24 * 3600_000

        /** How sure one mix makes it (two or more: fully). */
        private const val PAIR_ONCE = 0.8

        // The most each part can say, in points of the suggestion's 100. Together never more than [FULL].
        const val ARTIST_POINTS = 6.0
        const val SONG_POINTS = 3.0
        const val ERA_POINTS = 3.0
        const val STYLE_POINTS = 4.0
        const val TEMPO_POINTS = 4.0
        const val KEY_POINTS = 4.0
        const val ENERGY_POINTS = 3.0
        const val FULL = com.mixdeck.engine.NextRank.MAX_TASTE

        const val PLAYED_IT = "you've played it before"

        /** More than one song picked, played and mixed (3.5), or one "Not for me" (4). */
        private const val SEVERAL = 4.5

        /** Parts smaller than this aren't worth a reason. */
        private const val WHY_POINTS = 1.0

        // How much has to happen before an opinion is worth half of its points.
        private const val ARTIST_PRIOR = 6.0
        private const val SONG_PRIOR = 4.0
        private const val ERA_PRIOR = 10.0
        private const val STYLE_PRIOR = 6.0
        private const val RANGE_PRIOR = 6.0
        private const val RANGE_SURE = 6.0

        const val MAX_ARTISTS = 300
        const val MAX_SONGS = 400
        const val MAX_PAIRS = 300
        const val MAX_HIDDEN = 300

        private fun faded(at: Long, now: Long, half: Long): Double = if (now <= at) 1.0 else 0.5.pow((now - at) / half.toDouble())

        /** "2000s". */
        private fun decade(year: Int) = "${year / 10 * 10}s"

        private val SAVER = Executors.newSingleThreadExecutor { r -> Thread(r, "taste").apply { isDaemon = true; priority = Thread.MIN_PRIORITY } }
        private val open = ConcurrentHashMap<String, Taste>()

        /** One per file for the whole app: the decks and every library screen teach the same one. */
        fun shared(file: File): Taste = open.computeIfAbsent(file.absolutePath) { Taste(file) }
    }
}

/** Replaces the file's text in one go: a crash in the middle leaves the old text, never half of the new. Not being able to isn't an error. */
internal fun File.writeSafely(text: String) { runCatching { replaceSafely { it.writeText(text) } } }

/** Replaces the file in one go by what [write] puts in a new one: when that fails, or the app is killed in the middle, the old one is still there. */
internal fun File.replaceSafely(write: (File) -> Unit) {
    absoluteFile.parentFile?.mkdirs()
    // One at a time for each file: a deck and Auto DJ may have listened to the same song, and save it at the same moment.
    synchronized(REPLACING[Math.floorMod(absolutePath.hashCode(), REPLACING.size)]) {
        val tmp = File("$path.tmp")
        try {
            write(tmp)
            var tries = 0
            while (true) try {
                Files.move(tmp.toPath(), toPath(), StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE)
                break
            } catch (e: IOException) {
                // Windows won't replace a file that's just being read: that's over in a moment.
                if (++tries == 10) throw IOException("Couldn't save $name", e)
                Thread.sleep(20)
            }
        } finally {
            tmp.delete()
        }
    }
}

private val REPLACING = Array(32) { Any() }
