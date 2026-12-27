package com.mixdeck

import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.TrackAnalysis
import com.mixdeck.engine.TrackFeatures
import com.mixdeck.engine.TrackProfile
import org.json.JSONArray
import org.json.JSONObject
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.util.concurrent.TimeUnit
import java.util.concurrent.locks.ReentrantLock

/** A song saved on the phone, ready to load onto a deck. */
data class Track(
    val id: String,
    val title: String,
    val artist: String,
    val source: String,
    val durationSec: Double = 0.0,
    val bpm: Double = 0.0,
    val firstBeatSec: Double = 0.0,
    val loudnessDb: Double = Double.NaN,
    val added: Long = System.currentTimeMillis(),
    /** Musical key as MusicalKey.index (0..23), or -1 if unknown. */
    val keyIndex: Int = -1,
    val keyConfidence: Float = 0f,
    val tuningCents: Float = 0f,
    /** 1..10, NaN if not analysed. */
    val energy: Float = Float.NaN,
    val timbre: FloatArray? = null,
    /** Which version of the key/energy analysis produced the fields above (0 = never analysed). */
    val featuresVersion: Int = 0,
    /** Downloaded by the old "Find new songs like this" rather than picked by the user (kept for older libraries). */
    val discovered: Boolean = false,
    /**
     * Saved for a Spotify song: Spotify's length for it (0 otherwise). The YouTube upload matched
     * to it may be longer or shorter, so a Spotify list recognises the song by this length.
     */
    val listedSec: Double = 0.0,
    /** Which version of the beat analysis found the tempo, beat 1 and the song map (0 = the first one). */
    val gridVersion: Int = 0,
    /** The tempo or beat 1 was put right by hand: a newer analysis never changes them. */
    val gridFixed: Boolean = false,
) {
    val analyzed get() = !loudnessDb.isNaN()
    /** The tempo and beats come from today's analysis (or from the user). */
    val hasGrid get() = analyzed && gridVersion >= GRID_VERSION
    val hasFeatures get() = analyzed && featuresVersion >= FEATURES_VERSION
    val key: MusicalKey? get() = if (keyIndex in 0..23) MusicalKey.fromIndex(keyIndex) else null

    /** The length to compare with a Spotify song's: Spotify's own when it was saved for one. */
    val listedLength get() = if (listedSec > 0) listedSec else durationSec

    /** This song with the tempo, beat 1 and loudness that were found ([byHand]: the tempo or beat 1 is the user's own). */
    fun with(a: TrackAnalysis, loudnessDb: Double, durationSec: Double, byHand: Boolean = gridFixed) =
        copy(bpm = a.bpm, firstBeatSec = a.firstBeatSec, loudnessDb = loudnessDb, durationSec = durationSec, gridVersion = GRID_VERSION, gridFixed = byHand)

    /** This song with its key, energy and sound. */
    fun with(f: TrackFeatures) = copy(
        keyIndex = f.key?.index ?: -1, keyConfidence = f.keyConfidence, tuningCents = f.tuningCents,
        energy = f.energy, timbre = f.timbre, featuresVersion = FEATURES_VERSION,
    )

    /** What the next-song suggester needs to know about this song. */
    fun profile() = TrackProfile(id, title, artist, bpm, key, keyConfidence, energy, timbre, durationSec,
        if (tuningCents.isFinite()) tuningCents else 0f)

    fun toJson(): JSONObject = JSONObject()
        .put("id", id).put("title", title).put("artist", artist).put("source", source)
        .put("durationSec", durationSec).put("bpm", bpm).put("firstBeatSec", firstBeatSec)
        .put("loudnessDb", if (loudnessDb.isNaN()) JSONObject.NULL else loudnessDb).put("added", added)
        .put("keyIndex", keyIndex).put("keyConfidence", keyConfidence.toDouble()).put("tuningCents", tuningCents.toDouble())
        .put("energy", if (energy.isNaN()) JSONObject.NULL else energy.toDouble())
        .put("timbre", timbre?.let { t -> JSONArray().apply { t.forEach { put(it.toDouble()) } } } ?: JSONObject.NULL)
        .put("featuresVersion", featuresVersion).put("discovered", discovered).put("listedSec", listedSec)
        .put("gridVersion", gridVersion).put("gridFixed", gridFixed)

    companion object {
        /** Bump when key/energy/timbre analysis changes so older songs get re-analysed. */
        const val FEATURES_VERSION = 2

        /** Bump when the tempo / beat / song map analysis changes, so older songs get it when next loaded. */
        const val GRID_VERSION = 2

        fun fromJson(o: JSONObject) = Track(
            o.getString("id"), o.optString("title"), o.optString("artist"), o.optString("source"),
            o.optDouble("durationSec", 0.0), o.optDouble("bpm", 0.0), o.optDouble("firstBeatSec", 0.0),
            if (o.isNull("loudnessDb")) Double.NaN else o.optDouble("loudnessDb", Double.NaN), o.optLong("added"),
            keyIndex = o.optInt("keyIndex", -1),
            keyConfidence = o.optDouble("keyConfidence", 0.0).toFloat(),
            tuningCents = o.optDouble("tuningCents", 0.0).toFloat(),
            energy = if (o.isNull("energy") || !o.has("energy")) Float.NaN else o.optDouble("energy", Double.NaN).toFloat(),
            timbre = o.optJSONArray("timbre")?.let { a -> FloatArray(a.length()) { a.optDouble(it, 0.0).toFloat() } },
            featuresVersion = o.optInt("featuresVersion", 0),
            discovered = o.optBoolean("discovered", false),
            listedSec = o.optDouble("listedSec", 0.0),
            gridVersion = o.optInt("gridVersion", 0),
            gridFixed = o.optBoolean("gridFixed", false),
        )
    }
}

/**
 * Downloaded songs, their analysis (BPM, beat grid, waveform), and imported Spotify lists, kept
 * under [baseDir] (the app's files folder on the phone, a MixDeck folder on the computer).
 */
class TrackStore(private val baseDir: File) {
    companion object {
        /** What [findByName] compares: title and artist, trimmed and in lower case. */
        fun nameKey(title: String, artist: String) = title.trim().lowercase() + "\u0000" + artist.trim().lowercase()

        /** Lengths this close (seconds) are the same recording; 0 means unknown, which always matches. */
        const val SAME_LENGTH_SEC = 8.0

        /** Whether a song [a] seconds long can be the one [b] seconds long (see [SAME_LENGTH_SEC]). */
        fun sameLength(a: Double, b: Double) = a <= 0 || b <= 0 || kotlin.math.abs(a - b) <= SAME_LENGTH_SEC

        /** One lock per song file, shared by every TrackStore (the phone makes one per screen). */
        private val locks = java.util.concurrent.ConcurrentHashMap<String, ReentrantLock>()

        /** Per song folder: the songs played, when they couldn't be saved ([history]; every TrackStore of a folder shares them). */
        private val unsaved = HashMap<String, List<Pair<String, Long>>>()

        /** The song folders whose leftover downloads were cleared since the app started. */
        private val swept = java.util.concurrent.ConcurrentHashMap.newKeySet<String>()

        /** A temporary download nobody has written to for this long was cut off (the app quit or was killed). */
        const val LEFTOVER_MS = 60 * 60_000L
    }

    private val dir = File(baseDir, "tracks").apply {
        mkdirs()
        // Once per run: half downloads left by a run that was cut off (a download still running isn't that old).
        if (swept.add(absolutePath)) Net.deleteLeftovers(this, LEFTOVER_MS)
    }
    private val spotifyFile = File(baseDir, "spotify.json")

    /** What this user likes to play, learned from what they do: one for the whole app, kept with the songs. */
    val taste: Taste by lazy { Taste.shared(File(baseDir, "taste.json")) }

    /** Names this song folder, for what's remembered per folder while the app runs. */
    internal val folder: String get() = baseDir.absolutePath

    fun audioFile(id: String) = File(dir, "$id.audio")
    private fun metaFile(id: String) = File(dir, "$id.json")
    private fun waveFile(id: String) = File(dir, "$id.wave")
    private fun gridFile(id: String) = File(dir, "$id.grid")

    /** Song [id] is saved and can be read (one that an older version left half written, when it crashed, is fetched again). */
    fun has(id: String) = audioFile(id).exists() && get(id) != null

    /**
     * Hold this while checking [has], downloading and saving song [id] (see [withLock]), so the same
     * song picked twice (two decks, a re-pick, the tutorial) is downloaded once.
     */
    fun lockFor(id: String): ReentrantLock = locks.computeIfAbsent(audioFile(id).absolutePath) { ReentrantLock() }

    /**
     * Runs [block] holding song [id]'s lock ([lockFor]). While another download of the same song
     * holds it, [poll] runs every quarter second: throw from it to stop waiting (the pick changed).
     */
    fun <T> withLock(id: String, poll: () -> Unit = {}, block: () -> T): T {
        val l = lockFor(id)
        while (!l.tryLock(250, TimeUnit.MILLISECONDS)) poll()
        try { return block() } finally { l.unlock() }
    }

    fun get(id: String): Track? = runCatching { Track.fromJson(JSONObject(metaFile(id).readText())) }.getOrNull()

    fun save(t: Track) = metaFile(t.id).replaceSafely { it.writeText(t.toJson().toString()) }

    /** No songs are saved (quick: it doesn't read them). */
    fun isEmpty(): Boolean = dir.list { _, n -> n.endsWith(".json") }.isNullOrEmpty()

    fun all(): List<Track> = dir.listFiles { f -> f.name.endsWith(".json") }.orEmpty()
        .mapNotNull { f -> runCatching { Track.fromJson(JSONObject(f.readText())) }.getOrNull() }
        .filter { audioFile(it.id).exists() }
        .sortedByDescending { it.added }

    fun delete(id: String) { audioFile(id).delete(); metaFile(id).delete(); waveFile(id).delete(); gridFile(id).delete() }

    /**
     * A saved song with this title and artist (ignoring case and spaces around them) and, when both
     * are known, about [durationSec] long (see [Track.listedLength]), e.g. a Spotify song saved
     * before: it loads offline instead of being matched and downloaded again. Another version with
     * the same names (a live take, an edit) doesn't count.
     */
    fun findByName(title: String, artist: String, durationSec: Double = 0.0): Track? {
        val key = nameKey(title, artist)
        return all().firstOrNull { nameKey(it.title, it.artist) == key && sameLength(it.listedLength, durationSec) }
    }

    fun saveAnalysis(t: Track, a: TrackAnalysis, loudnessDb: Double, durationSec: Double): Track =
        (get(t.id) ?: t).with(a, loudnessDb, durationSec).also { saveAnalysis(it, a) }

    /** Saves [t], whose tempo and beat 1 are [a]'s already ([Track.with]), with the rest of [a]. */
    fun saveAnalysis(t: Track, a: TrackAnalysis) {
        // The song's own file last: it says that the other two are there.
        waveFile(t.id).replaceSafely { f ->
            DataOutputStream(f.outputStream().buffered()).use { out ->
                out.writeInt(1); out.writeInt(a.binsPerSecond); out.writeInt(a.peak.size)
                for (arr in arrayOf(a.peak, a.bass, a.treble)) {
                    val b = ByteArray(arr.size) { (arr[it].coerceIn(0f, 1f) * 255).toInt().toByte() }
                    out.write(b)
                }
            }
        }
        GridFile.write(gridFile(t.id), GridFile.Grid(a.beats, a.beatZero, a.map))
        save(t)
    }

    fun loadAnalysis(t: Track): TrackAnalysis? {
        if (!t.analyzed || !waveFile(t.id).exists()) return null
        return runCatching {
            DataInputStream(waveFile(t.id).inputStream().buffered()).use { inp ->
                if (inp.readInt() != 1) return null
                val bps = inp.readInt(); val n = inp.readInt()
                val arrs = Array(3) {
                    val b = ByteArray(n); inp.readFully(b)
                    FloatArray(n) { i -> (b[i].toInt() and 0xFF) / 255f }
                }
                val g = GridFile.read(gridFile(t.id))
                TrackAnalysis(t.bpm, t.firstBeatSec, bps, arrs[0], arrs[1], arrs[2], t.key, t.keyConfidence,
                    g?.beats, g?.beatZero ?: 0, g?.map, t.tuningCents)
            }
        }.getOrNull()
    }

    /** Stores the key/energy/timbre analysis for a song. */
    fun saveFeatures(t: Track, key: MusicalKey?, keyConfidence: Float, tuningCents: Float, energy: Float, timbre: FloatArray): Track =
        (get(t.id) ?: t).with(TrackFeatures(key, keyConfidence, tuningCents, energy, timbre)).also(::save)

    private val historyFile = File(baseDir, "history.json")

    /** Remembers that a song was loaded onto a deck (so suggestions don't repeat it). */
    fun markPlayed(id: String, now: Long = System.currentTimeMillis()): Unit = synchronized(unsaved) {
        val plays = (listOf(id to now) + history().filter { it.first != id }).take(100)
        val arr = JSONArray()
        plays.forEach { (i, t) -> arr.put(JSONObject().put("id", i).put("t", t)) }
        // With no room left to save them they're remembered for as long as the app runs.
        if (runCatching { historyFile.replaceSafely { it.writeText(arr.toString()) } }.isSuccess) unsaved.remove(folder) else unsaved[folder] = plays
    }

    /** Recently loaded songs, newest first, as (id, time in ms). */
    fun history(): List<Pair<String, Long>> = synchronized(unsaved) {
        unsaved[folder] ?: runCatching {
            val arr = JSONArray(historyFile.readText())
            (0 until arr.length()).map { arr.getJSONObject(it).let { o -> o.getString("id") to o.getLong("t") } }
        }.getOrDefault(emptyList())
    }

    /** Songs loaded within the last [withinMs] (default 3 hours): a DJ set rarely repeats a song. */
    fun recentlyPlayed(withinMs: Long = 3 * 3600_000L, now: Long = System.currentTimeMillis()): Set<String> =
        history().filter { now - it.second <= withinMs }.map { it.first }.toSet()

    /**
     * Remembers a beat grid the user fixed by hand (e.g. doubled the BPM, or moved beat 1). It's
     * never replaced by a newer analysis. The song map is made again for it when the song is next loaded.
     */
    fun updateGrid(id: String, a: TrackAnalysis) {
        val t = get(id) ?: return
        // Energy is measured against the beat, so a corrected tempo means checking the song again.
        val tempoChanged = kotlin.math.abs(a.bpm - t.bpm) > 0.5
        GridFile.write(gridFile(id), GridFile.Grid(a.beats, a.beatZero, a.map))
        save(t.copy(bpm = a.bpm, firstBeatSec = a.firstBeatSec, featuresVersion = if (tempoChanged) 0 else t.featuresVersion,
            gridFixed = true, gridVersion = if (a.map != null) t.gridVersion else 0))
    }

    fun spotifyLists(): List<SpotifyList> = runCatching {
        val arr = JSONArray(spotifyFile.readText())
        (0 until arr.length()).map { i ->
            val o = arr.getJSONObject(i)
            val ts = o.getJSONArray("tracks")
            SpotifyList(o.getString("url"), o.getString("name"), (0 until ts.length()).map { j ->
                val t = ts.getJSONObject(j)
                SpotifyTrack(t.getString("title"), t.optString("artist"), t.optLong("durationSec"))
            })
        }
    }.getOrDefault(emptyList())

    /** Keeps an imported list. False when it couldn't be saved (the storage is full): the lists that were there still are. */
    fun saveSpotifyList(list: SpotifyList): Boolean {
        val lists = listOf(list) + spotifyLists().filter { it.url != list.url }
        val arr = JSONArray()
        lists.take(30).forEach { l ->
            val ts = JSONArray()
            l.tracks.forEach { ts.put(JSONObject().put("title", it.title).put("artist", it.artist).put("durationSec", it.durationSec)) }
            arr.put(JSONObject().put("url", l.url).put("name", l.name).put("tracks", ts))
        }
        return runCatching { spotifyFile.replaceSafely { it.writeText(arr.toString()) } }.isSuccess
    }
}
