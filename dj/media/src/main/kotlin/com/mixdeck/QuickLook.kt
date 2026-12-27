package com.mixdeck

import com.mixdeck.engine.Analyzer
import com.mixdeck.engine.FeatureExtractor
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.TrackProfile
import com.mixdeck.engine.TwistPlan
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.concurrent.CancellationException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.random.Random

/**
 * A quick look at a YouTube song that isn't on the device: fetch some of its audio
 * ([QuickPiece]: a little of the start and a longer part of its body), decode it with the platform's
 * decoder, find its tempo, key, energy and sound, and forget the audio. The result is a
 * [TrackProfile] NextTrack can rate, kept in a small cache ([QuickCache]) so the next visit to
 * Suggested is instant.
 *
 * [decode] is the platform's decoder, told to stop after [QuickPiece.SECONDS] or so. [fetch] gets
 * the piece and says where in it the song's body begins, in seconds (0 = it's all one part); it's
 * swapped in tests. Pieces live in [dir] (a cache folder, never My songs) only while they're
 * decoded. Several [analyse] calls can run at once.
 */
class QuickLook(
    private val dir: File,
    private val decode: (File, (Float) -> Unit) -> Pcm,
    /** How many songs are looked at at once (2 on the phone, 3 on the computer). */
    val parallel: Int = 2,
    private val fetch: (YtResult, File, () -> Boolean) -> Double = { r, f, c -> QuickPiece.fetch(r.url, f, c).bodySec },
    val cache: QuickCache = QuickCache.shared(File(dir, "quick.json")),
) {
    init {
        dir.mkdirs()
        // Pieces left behind when the app was killed mid-look.
        Net.deleteLeftovers(dir, 10 * 60_000L)
    }

    /** The cached look at video [videoId], if it's fresh. */
    fun cached(videoId: String): TrackProfile? = cache.get(videoId)

    /**
     * Looks at [r] (or takes the cached look). Throws [CancellationException] once [isCancelled] says
     * so. When somebody else is looking at the same song (the tab opens while suggestions are being
     * got ready), waits for that look instead of fetching the song twice.
     */
    fun analyse(r: YtResult, isCancelled: () -> Boolean): TrackProfile {
        val check = { if (isCancelled()) throw CancellationException("Stopped") }
        val mine = CountDownLatch(1)
        while (true) {
            cache.get(r.id)?.let { return it }
            val other = cache.looking.putIfAbsent(r.id, mine) ?: break
            while (!other.await(100, TimeUnit.MILLISECONDS)) check()
            check()
        }
        try { return look(r, isCancelled, check) } finally { cache.looking.remove(r.id); mine.countDown() }
    }

    private fun look(r: YtResult, isCancelled: () -> Boolean, check: () -> Unit): TrackProfile {
        dir.mkdirs() // the phone may have emptied its cache meanwhile
        val piece = File.createTempFile("look_" + r.id + ".", ".part", dir)
        val bodySec: Double
        val pcm = try {
            bodySec = fetch(r, piece, isCancelled)
            check()
            decode(piece) { check() }
        } finally { piece.delete() }
        check()
        // The beat doesn't run on from the start into the body, so the tempo comes from the body alone.
        val a = Analyzer.analyze(Tail.of(pcm, bodySec)) { check() }
        val f = FeatureExtractor.extract(pcm, a.bpm) { check() }
        val p = TrackProfile("yt_" + r.id, r.title, r.artist, a.bpm, f.key, f.keyConfidence, f.energy, f.timbre,
            r.durationSec.toDouble(), f.tuningCents)
        cache.put(r.id, p)
        return p
    }
}

/** [all] from frame [from] on. */
private class Tail(private val all: Pcm, private val from: Int) : Pcm {
    override val sampleRate get() = all.sampleRate
    override val frames = all.frames - from
    override fun left(frame: Int) = all.left(from + frame)
    override fun right(frame: Int) = all.right(from + frame)

    companion object {
        /** Everything after the first [sec] seconds; all of it when that leaves too little to find a beat in. */
        fun of(p: Pcm, sec: Double): Pcm {
            // A moment later: where the two parts meet, one sound cuts into another.
            val from = ((sec + 0.1) * p.sampleRate).toInt()
            return if (sec <= 0 || p.frames - from < MIN_SEC * p.sampleRate) p else Tail(p, from)
        }

        private const val MIN_SEC = 20
    }
}

/**
 * Quick looks by YouTube video id, in memory and in a small JSON file, forgotten after [ttlMs]
 * (a few days: enough for this week's sets, and a changed analysis soon takes over). At most
 * [MAX] entries; the oldest go first.
 */
class QuickCache(private val file: File, private val ttlMs: Long = TTL_MS, private val clock: () -> Long = System::currentTimeMillis) {
    private class Entry(val p: TrackProfile, val at: Long)

    private val map = LinkedHashMap<String, Entry>()
    private var loaded = false

    /** The songs being looked at right now; whoever waits for one is let go when it's done (or failed). */
    internal val looking = ConcurrentHashMap<String, CountDownLatch>()

    @Synchronized fun get(videoId: String): TrackProfile? {
        load()
        val e = map[videoId] ?: return null
        if (clock() - e.at >= ttlMs) { map.remove(videoId); return null }
        return e.p
    }

    @Synchronized fun put(videoId: String, p: TrackProfile) {
        load()
        map.remove(videoId)
        map[videoId] = Entry(p, clock())
        val now = clock()
        map.entries.removeAll { now - it.value.at >= ttlMs }
        while (map.size > MAX) map.remove(map.keys.first())
        save()
    }

    @Synchronized fun size(): Int { load(); return map.size }

    private fun load() {
        if (loaded) return
        loaded = true
        val arr = runCatching { JSONArray(file.readText()) }.getOrNull() ?: return
        val now = clock()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optInt("v") != VERSION) continue
            val at = o.optLong("at")
            if (now - at >= ttlMs) continue
            val p = runCatching { fromJson(o) }.getOrNull() ?: continue
            map[o.getString("vid")] = Entry(p, at)
        }
    }

    private fun save() {
        val arr = JSONArray()
        for ((vid, e) in map) arr.put(toJson(e.p).put("vid", vid).put("at", e.at).put("v", VERSION))
        file.writeSafely(arr.toString())
    }

    companion object {
        const val TTL_MS = 3 * 24 * 3600_000L
        const val MAX = 400

        /** Bump when the quick look changes, so older looks are taken again. */
        const val VERSION = 2

        private val open = ConcurrentHashMap<String, QuickCache>()

        /** One cache per file for the whole app (the phone opens a new library screen each time). */
        fun shared(file: File): QuickCache = open.computeIfAbsent(file.absolutePath) { QuickCache(file) }

        fun toJson(p: TrackProfile): JSONObject = JSONObject()
            .put("id", p.id).put("title", p.title).put("artist", p.artist).put("bpm", p.bpm)
            .put("key", p.key?.index ?: -1).put("keyConf", p.keyConfidence.toDouble())
            .put("energy", if (p.energy.isNaN()) JSONObject.NULL else p.energy.toDouble())
            .put("timbre", p.timbre?.let { t -> JSONArray().apply { t.forEach { put(it.toDouble()) } } } ?: JSONObject.NULL)
            .put("dur", p.durationSec).put("tuning", p.tuningCents.toDouble())

        fun fromJson(o: JSONObject): TrackProfile {
            val k = o.optInt("key", -1)
            return TrackProfile(
                o.getString("id"), o.optString("title"), o.optString("artist"), o.optDouble("bpm", 0.0),
                if (k in 0..23) MusicalKey.fromIndex(k) else null, o.optDouble("keyConf", 0.0).toFloat(),
                if (o.isNull("energy")) Float.NaN else o.optDouble("energy", Double.NaN).toFloat(),
                o.optJSONArray("timbre")?.let { a -> FloatArray(a.length()) { a.optDouble(it, 0.0).toFloat() } },
                o.optDouble("dur", 0.0), o.optDouble("tuning", 0.0).toFloat(),
            )
        }
    }
}

/** Where the Suggested tab finds YouTube songs to look at (the network part; swapped in tests). */
interface QuickFinder {
    /** What YouTube plays with [seed], best first (other artists included), and what speaks for each. */
    fun companions(seed: Track): Discovery.Companions

    /** What goes with [t], a song played before the playing one; null when that isn't known yet and [ask] is false. */
    fun earlier(t: Track, ask: Boolean): Discovery.Companions? = null

    /** Songs to try as twists for [seed], from the styles in [plans], best first and varied. */
    fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random): List<TwistSearch.Candidate>

    object YouTube : QuickFinder {
        override fun companions(seed: Track): Discovery.Companions =
            if (com.mixdeck.YouTube.isYouTubeUrl(seed.source)) Discovery.companions(seed.source)
            else Discovery.companionsTo(seed.title, seed.artist)

        override fun earlier(t: Track, ask: Boolean): Discovery.Companions? =
            if (com.mixdeck.YouTube.isYouTubeUrl(t.source)) Discovery.radio(t.source, ask) else Discovery.radioTo(t.title, t.artist, ask)

        override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random) =
            TwistSearch.find(seed, plans, skipIds, random)
    }
}
