package com.mixdeck

import com.mixdeck.engine.NextRank
import org.json.JSONArray
import org.json.JSONObject
import org.schabi.newpipe.extractor.NewPipe
import org.schabi.newpipe.extractor.ServiceList
import org.schabi.newpipe.extractor.exceptions.ContentNotAvailableException
import org.schabi.newpipe.extractor.playlist.PlaylistInfo
import org.schabi.newpipe.extractor.playlist.PlaylistInfoItem
import org.schabi.newpipe.extractor.services.youtube.YoutubeParsingHelper
import org.schabi.newpipe.extractor.services.youtube.linkHandler.YoutubeSearchQueryHandlerFactory
import org.schabi.newpipe.extractor.stream.StreamInfoItem
import java.io.IOException
import java.text.Normalizer
import java.util.Locale
import java.util.concurrent.Callable
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * Finds new songs on YouTube that would plausibly come next after a song.
 *
 * Sources for one video ("a round", about 0.7-1.5 s, the first two asked in parallel):
 *  - YouTube Music radio for the song (playlist RDAMVM<id>, asked from music.youtube.com directly,
 *    because NewPipe has no extractor for it). The best source: same genre, era and mood, ~50 songs.
 *  - The YouTube "Mix" for the video (playlist RD<id>, NewPipe's mix extractor). Good, a bit more
 *    same-artist, and drifts towards kids' hits for big pop songs. It only exists for videos that
 *    play here, so its failure is the first hint that the video is blocked or removed.
 *  - YouTube Music's "Related" tab for the song ("You might also like"), asked as soon as the radio
 *    answers: mostly other artists. Only songs YouTube Music knows as songs have one.
 *  - Only when the mix failed or both lists are short: the watch page (NewPipe stream extractor).
 *    Its failure confirms the video can't be played here, in which case the radio for it is junk
 *    too (YouTube Music then serves whatever is popular locally); its related videos are noisy
 *    (long mixes, unrelated videos), so they only fill gaps, and only with things that look like songs.
 * Results are merged by weighted reciprocal-rank fusion (songs several sources agree on rise),
 * junk is dropped (shorts, mixes over 10 min, live, karaoke, covers, nightcore/slowed/8D, ...),
 * every upload of the same song is collapsed into its best upload, the seed song (and covers of
 * it) is removed, the seed's artist gets at most [maxSeedArtist] songs and no other artist more
 * than [maxPerArtist], unless the list would otherwise be short ([varietyPick]).
 *
 * One hop further: once a round worked, the radios of the best [hops] songs by other artists are
 * asked too (in parallel, at most [extraTimeoutMs]), so "like this" reaches past the seed's artist
 * and its closest scene.
 *
 * What speaks for each song is kept ([Found]): how high it stands in how many lists, its year and
 * album, whether its artist is "similar" to the seed's. [companions] returns it all; [related] and
 * [relatedTo] only the songs.
 *
 * Fallbacks: if the video can't be played here (blocked label video, removed upload) and its radio
 * is only what's popular locally ([belongs]), or it gives too few songs, another upload of the same
 * song is found by search and used instead; as a last resort the list is topped up with other
 * songs by the same artist.
 *
 * All calls block (network), so call them off the UI thread. They throw [IOException] only when
 * nothing at all could be reached (offline, rate limited); otherwise they return what was found,
 * possibly an empty list.
 */
object Discovery {
    /** Who sings a song and what it is called, cleaned for display ("Nelly", "Ride Wit Me"). */
    data class SongId(val artist: String, val title: String)

    /** A song YouTube offers after another one, and what speaks for it. */
    data class Found(
        val r: YtResult,
        /** How strongly YouTube ties the two, 0..1: its places in all the lists that have it, added up ([NextRank.strength]). */
        val strength: Double = Double.NaN,
        /** How many different lists have it: the radio, the mix, "You might also like", its neighbours' radios. */
        val sources: Int = 0,
        /** When it came out, as YouTube Music says; 0 = unknown (also for a "Greatest Hits": that year isn't the song's). */
        val year: Int = 0,
        val album: String = "",
        /** How often the video was watched; 0 = unknown (songs show their album instead). */
        val views: Long = 0,
        /** YouTube Music calls its artist similar to the other song's. */
        val similarArtist: Boolean = false,
    )

    /** What goes with a song, best first. */
    class Companions(
        /** The song itself as YouTube Music knows it, or null. */
        val seed: Found?,
        val songs: List<Found>,
        /** Artists YouTube Music calls similar to the song's. */
        val similarArtists: List<String> = emptyList(),
        /** Every list that matters answered. When not, the songs are asked for again sooner. */
        val complete: Boolean = true,
    ) {
        /** The song's year, or the years its companions come from when YouTube doesn't say; 0 = unknown. */
        val year: Int by lazy { seed?.year?.takeIf { it > 0 } ?: usualYear(songs) }
    }

    /** Shortest and longest song kept, in seconds: drops shorts and clips, and mixes/compilations. */
    @Volatile var minSec = 90L
    @Volatile var maxSec = 600L

    /** At most this many songs by one artist, unless the list would be short. */
    @Volatile var maxPerArtist = 2

    /**
     * At most this many songs by the seed's own artist (the seed not counted): "like this" should
     * reach other artists. More only when the list would otherwise be very short.
     */
    @Volatile var maxSeedArtist = 1

    /**
     * How many of the best songs by other artists get their own radio asked too ("one hop"), so the
     * list reaches artists the seed's radio alone doesn't. 0 turns it off.
     */
    @Volatile var hops = 2

    /** The hop and the "Related" tab get at most this long on top of the first round. */
    @Volatile var extraTimeoutMs = 3_000L

    /** Give up on a round of sources after this long. */
    @Volatile var timeoutMs = 12_000L

    /**
     * Also ask the watch page for related videos when the radio and mix already worked. Off by
     * default: it costs a heavy extra request (the player) and its videos are mostly noise.
     */
    @Volatile var alwaysUseWatchPage = false

    /** How long a song's suggestions are reused before asking YouTube again … */
    @Volatile var cacheMs = 60 * 60_000L

    /** … and when part of YouTube didn't answer. */
    @Volatile var cachePartMs = 4 * 60_000L

    /** Optional trace of what happened (sources, timings, why songs were dropped). */
    @Volatile var log: ((String) -> Unit)? = null

    private val pool = Executors.newCachedThreadPool { r -> Thread(r, "discovery").apply { isDaemon = true } }

    // ---------------------------------------------------------------- public API

    /**
     * Songs that would plausibly come next after this YouTube video, with what speaks for each: up
     * to [KEEP] of them, best first, junk filtered, duplicates and the seed song removed. Asked once
     * per song (see [cacheMs]); two callers at the same time share one answer.
     */
    fun companions(videoUrl: String): Companions {
        val id = idOf(videoUrl)
        YouTube.init()
        return cached("v:$id") { discover(id, null, null) }
    }

    /** [companions] for a song we only know by title and artist (e.g. a file from the phone): it's looked up on YouTube first. */
    fun companionsTo(title: String, artist: String): Companions {
        YouTube.init()
        val hint = hintOf(title, artist)
        return cached("t:" + nameOf(hint)) { companionsToUncached(hint) }
    }

    /**
     * What goes with a song played earlier: only its radio (one request), or everything when
     * [companions] has been asked for it lately. Enough to see which songs go with several. With
     * [ask] off, only what's known already, else null.
     */
    fun radio(videoUrl: String, ask: Boolean = true): Companions? {
        val id = idOf(videoUrl)
        (fresh("v:$id") ?: fresh("r:$id"))?.let { return it }
        if (!ask) return null
        YouTube.init()
        return cached("r:$id") { radioOnly(id, null) }
    }

    /** [radio] for a song we only know by title and artist. */
    fun radioTo(title: String, artist: String, ask: Boolean = true): Companions? {
        val hint = hintOf(title, artist)
        (fresh("t:" + nameOf(hint)) ?: fresh("rt:" + nameOf(hint)))?.let { return it }
        if (!ask) return null
        YouTube.init()
        return cached("rt:" + nameOf(hint)) {
            findSong(hint).firstOrNull()?.let { radioOnly(it.id, hint) } ?: Companions(null, emptyList())
        }
    }

    /** Only the songs of [companions], the first [limit]. */
    fun related(videoUrl: String, limit: Int = 20): List<YtResult> = companions(videoUrl).songs.take(limit).map { it.r }

    /** Only the songs of [companionsTo], the first [limit]. */
    fun relatedTo(title: String, artist: String, limit: Int = 20): List<YtResult> = companionsTo(title, artist).songs.take(limit).map { it.r }

    private fun idOf(videoUrl: String) = YouTube.videoId(videoUrl) ?: throw IllegalArgumentException("Not a YouTube video link: $videoUrl")
    private fun hintOf(title: String, artist: String) = SongId(artist.trim(), stripDecorations(title.trim().replace(TRACK_NO, "")))
    private fun nameOf(h: SongId) = "${key(h.artist)}|${key(h.title)}"

    /**
     * Songs in a style, for twists (see [TwistSearch]), the best matches first: what YouTube Music
     * finds for [query] ("70s disco classics") and people have played [WELL_KNOWN] times or more. Such
     * a search is full of songs nobody knows with the style's name in their title, and a twist works
     * because the crowd knows the song. Only the first [KNOWN_TOP]: further down come famous songs of
     * any style. Where the search finds too few (UK garage, big beat), a playlist somebody made for
     * the style helps out, see [styleOrder]. Cached like suggestions.
     */
    fun styleSongs(query: String): List<YtResult> {
        YouTube.init()
        return cachedList("s:$query") {
            val found = runCatching { songRows(ytm("search", "search") { put("query", query).put("params", ONLY_SONGS) }) }
                .onFailure { trace("style '$query': no songs (${it.javaClass.simpleName}: ${it.message?.take(80)})") }.getOrDefault(emptyList())
            val known = found.filter { it.second >= WELL_KNOWN && junkReason(it.first) == null }.map { it.first }.take(KNOWN_TOP)
            val all = styleOrder(known) {
                runCatching { playlistSongs(query) }
                    .onFailure { trace("style '$query': playlist failed (${it.javaClass.simpleName}: ${it.message?.take(80)})") }.getOrDefault(emptyList())
            }
            trace("style '$query': ${known.size} well-known songs of ${found.size} + ${all.size - known.size} from a playlist")
            all.ifEmpty { found.map { it.first } }
        }
    }

    /**
     * A style's songs, best first: the [known] ones the search found when there are enough. Else a
     * playlist's songs ([listed], with how often each upload was seen): the ones people know lead,
     * as whoever made the list knows the style better than the search does, and the rest go last.
     */
    internal fun styleOrder(known: List<YtResult>, listed: () -> List<Pair<YtResult, Long>>): List<YtResult> {
        if (known.size >= ENOUGH_KNOWN) return known
        val (seen, rest) = listed().filter { junkReason(it.first) == null }.partition { it.second >= WELL_SEEN }
        return (seen.map { it.first } + known + rest.map { it.first }).distinctBy { it.id }
    }

    /** A playlist with a few channels' own uploads advertises them (made by a computer, mostly): that's nobody's pick of a style. */
    internal fun isAdvert(channels: List<String>) = channels.distinct().size * 3 < channels.size

    /** The songs in YouTube Music's answer to a search, and how often each was played (0 = it doesn't say). */
    internal fun songRows(root: JSONObject): List<Pair<YtResult, Long>> {
        val items = mutableListOf<JSONObject>()
        collect(root, "musicResponsiveListItemRenderer", items)
        return items.mapNotNull {
            val vid = it.optJSONObject("playlistItemData")?.optString("videoId").orEmpty()
            val cols = it.optJSONArray("flexColumns")
            if (vid.length != 11 || cols == null) return@mapNotNull null
            fun col(i: Int) = runs(cols.optJSONObject(i)?.optJSONObject("musicResponsiveListItemFlexColumnRenderer")?.optJSONObject("text"))
            val by = col(1).split("•").map { p -> p.trim() } // "Robin S • Show Me Love • 4:30"
            val plays = (1 until cols.length()).firstNotNullOfOrNull { i -> col(i).split("•").firstNotNullOfOrNull { p -> count(p.trim()) } } ?: 0L
            YtResult("https://www.youtube.com/watch?v=$vid", vid, col(0), cleanChannel(by.first()), by.drop(1).map(::parseDuration).firstOrNull { d -> d > 0 } ?: -1)
                .takeIf { r -> r.title.isNotBlank() }?.let { r -> r to plays }
        }
    }

    /** "346M views", "1.9bn plays", "1,234 views" as a number; null for anything else. */
    internal fun count(text: String): Long? = COUNT.matchEntire(text)?.let { m ->
        val unit = m.groupValues[2].lowercase(Locale.ROOT)
        val n = (if (unit.isEmpty()) m.groupValues[1].replace(",", "") else m.groupValues[1]).toDoubleOrNull() ?: return null
        (n * when (unit) { "k" -> 1e3; "m" -> 1e6; "b", "bn" -> 1e9; else -> 1.0 }).toLong()
    }

    private val COUNT = Regex("""([\d.,]+)[\s\u00a0]*(k|m|b|bn)?[\s\u00a0]+(?:views?|plays?)""", RegexOption.IGNORE_CASE)

    /** Runs [tasks] at once on discovery's threads and waits at most [timeoutMs] for all of them; slow ones fail with a timeout. */
    fun <T> inParallel(tasks: List<() -> T>, timeoutMs: Long): List<Result<T>> {
        val deadline = System.nanoTime() + timeoutMs * 1_000_000
        val fs = tasks.map { t -> pool.submit(Callable { t() }) }
        return fs.map { await(it, deadline) }
    }

    /** Forgets cached suggestions (e.g. after the user asks for fresh ones). */
    fun clearCache() {
        synchronized(resultCache) { resultCache.clear() }
        synchronized(companionCache) { companionCache.clear() }
    }

    /** The song in a result, for display and for comparing with the library: artist and title without "(Official Video)", "ft. ..." etc. */
    fun songOf(r: YtResult): SongId = synchronized(parsedCache) { parsedCache[r.id] }?.let { SongId(it.artist, it.song) }
        ?: parse(r.title, r.artist, null, emptyMap(), emptyList(), emptyList()).let { SongId(it.artist, it.song) }

    /** The year a video's song came out, if YouTube said so while the app was running; else 0. */
    fun yearOf(videoId: String): Int = synchronized(years) { years[videoId] ?: 0 }

    /** True if two songs are the same song (any upload, any language/script of the same title, covers included). */
    fun sameSong(a: SongId, b: SongId): Boolean = same(parsedHint(a), parsedHint(b))

    /** Title without decorations: "Nelly - Grillz ft. Paul Wall (Official Video) [HD]" -> "Nelly - Grillz". */
    fun stripDecorations(title: String): String = cleanTitle(title)

    /** Comparison key for song or artist names: lower case, no accents or punctuation, Greek transliterated. */
    fun key(s: String): String = skeleton(normalize(s))

    /**
     * Variety, as indices into [artists] (comparison keys of the songs' artists, best song first):
     * the seed's artist ([seedArtist]) keeps at most [maxSeed] songs and every other artist
     * [maxOther]. "Καζαντζίδης" and "Στέλιος Καζαντζίδης" count as one artist. When that leaves fewer
     * than [limit] songs, skipped songs by other artists come back first (in order), then the seed
     * artist's, but only while the list is still under half of [limit].
     */
    fun varietyPick(artists: List<String>, seedArtist: String, limit: Int, maxSeed: Int, maxOther: Int): List<Int> {
        val canon = ArrayList<Set<String>>()
        fun artistOf(k: String): String {
            if (k.isEmpty()) return k
            val w = k.split(' ').filter { it.length >= 2 }.toSet()
            if (w.isEmpty()) return k
            val i = canon.indexOfFirst { c -> c.containsAll(w) || w.containsAll(c) }
            if (i >= 0) return "#$i"
            canon += w
            return "#${canon.size - 1}"
        }
        val seed = artistOf(seedArtist)
        val perArtist = HashMap<String, Int>()
        val picked = ArrayList<Int>()
        val skippedOther = ArrayList<Int>()
        val skippedSeed = ArrayList<Int>()
        for ((i, k) in artists.withIndex()) {
            if (picked.size >= limit) break
            val a = artistOf(k)
            val n = perArtist[a] ?: 0
            val isSeed = a.isNotEmpty() && a == seed
            if (a.isNotEmpty() && n >= (if (isSeed) maxSeed else maxOther)) {
                (if (isSeed) skippedSeed else skippedOther) += i; continue
            }
            perArtist[a] = n + 1
            picked += i
        }
        for (i in skippedOther) { if (picked.size >= limit) break; picked += i }
        for (i in skippedSeed) { if (picked.size >= (limit + 1) / 2) break; picked += i }
        return picked
    }

    /** Why a result is not a usable song (short, compilation, live, karaoke, cover, slowed, ...), or null if it is fine. */
    fun junkReason(r: YtResult): String? = junkReason(r.title, r.durationSec, false, null)

    // ---------------------------------------------------------------- cache

    private val resultCache = LinkedHashMap<String, Pair<Long, List<YtResult>>>()
    private val companionCache = LinkedHashMap<String, Pair<Long, Companions>>()
    private val TRACK_NO = Regex("""^\s*\d{1,3}\s*[-._)]\s*""")

    /** Songs kept per song asked about: more than anyone scrolls through, so "More like this" needs no new request. */
    const val KEEP = 80

    /** Played so often, a song is one many people know … */
    private const val WELL_KNOWN = 5_000_000L

    /** … or when one upload of it was seen so often: that's only a part of its plays. */
    private const val WELL_SEEN = 1_000_000L

    /** With this many well-known songs a style needs no more. */
    private const val ENOUGH_KNOWN = 8
    private const val KNOWN_TOP = 15

    /** YouTube Music's own code for "songs only" in a search. */
    private const val ONLY_SONGS = "Eg-KAQwIARAAGAAgACgAMABqChAEEAUQAxAKEAk%3D"

    /** Fewer than this and another upload of the song is tried … */
    private const val ENOUGH = 12

    /** … or the list is topped up with the artist's own songs. */
    private const val WANTED = 20

    /** One lock per song being asked about (a few songs may share one), so nobody asks YouTube the same thing twice at once. */
    private val asking = Array(16) { Any() }

    /** The cached answer for [k], if it's fresh. */
    private fun fresh(k: String): Companions? = synchronized(companionCache) {
        companionCache[k]?.let { (t, v) -> v.takeIf { System.currentTimeMillis() - t < if (v.complete) cacheMs else cachePartMs } }
    }

    private fun cached(k: String, compute: () -> Companions): Companions {
        fresh(k)?.let { return it }
        return synchronized(asking[Math.floorMod(k.hashCode(), asking.size)]) {
            fresh(k) ?: compute().also { v ->
                // An answer cut short (its screen closed, the song changed) isn't what YouTube thinks.
                if (v.songs.isNotEmpty() && !Thread.currentThread().isInterrupted) synchronized(companionCache) {
                    companionCache.remove(k)
                    companionCache[k] = System.currentTimeMillis() to v
                    if (companionCache.size > 64) companionCache.remove(companionCache.keys.first())
                }
            }
        }
    }

    private fun cachedList(k: String, compute: () -> List<YtResult>): List<YtResult> {
        val now = System.currentTimeMillis()
        synchronized(resultCache) { resultCache[k]?.let { (t, v) -> if (now - t < cacheMs) return v } }
        val v = compute()
        if (v.isNotEmpty()) synchronized(resultCache) {
            resultCache[k] = now to v
            if (resultCache.size > 64) resultCache.remove(resultCache.keys.first())
        }
        return v
    }

    private fun companionsToUncached(hint: SongId): Companions {
        val uploads = findSong(hint)
        trace("relatedTo '${hint.artist} - ${hint.title}': ${uploads.size} matching uploads" +
            uploads.take(3).joinToString("") { "\n   ${it.id} ${it.title} | ${it.artist}" })
        if (uploads.isEmpty()) {
            // Not on YouTube under that name: other songs by the artist are still a sensible guess.
            if (hint.artist.isBlank()) return Companions(null, emptyList())
            val cands = runCatching { artistSongs(hint.artist) }.getOrElse { throw IOException("YouTube search failed", it) }
            return Companions(null, rank(cands, emptySet(), parsedHint(hint), KEEP))
        }
        return discover(uploads.first().id, hint, uploads.drop(1))
    }

    /** A song's radio alone, ranked like everything else. */
    private fun radioOnly(id: String, hint: SongId?): Companions {
        val radio = ytmRadio(id)
        val seed = parsedSeed(hint, radio.seed?.r, radio.cands)
        return Companions(radio.seed?.let(::foundSeed), rank(radio.cands, setOf(id), seed, KEEP), complete = radio.cands.isNotEmpty())
    }

    // ---------------------------------------------------------------- the search

    /**
     * Where a song came from and how much that source counts. TAB = YouTube Music's "Related" tab
     * for the song ("You might also like": mostly other artists); HOP = the radio of one of the best
     * songs by another artist, which reaches further from the seed's own scene.
     *
     * The weights (and [RANK_SOFT]) come from checking how often each source's songs are in the
     * playlists people made around five very different songs: the radio's in 9% of them (its first five
     * 15%), the mix's about as often, songs in both 17%, songs only the tab or a neighbour's radio has 4%.
     */
    private enum class Src(val weight: Double) { RADIO(1.0), MIX(0.6), TAB(0.25), HOP(0.25), RELATED(0.2), ARTIST(0.1) }

    /** A song's vote in a list is weight / (this + its place): the first few count more, but the fortieth still counts. */
    private const val RANK_SOFT = 25.0

    /** A neighbour's radio shorter than this isn't a real one (YouTube Music has none for some videos): left out. */
    private const val HOP_MIN = 20

    /** YouTube Music's answer for one video: the seed as it describes it, its radio, and its "Related" tab's id (if it has one). */
    private class Radio(val seed: Cand?, val cands: List<Cand>, val relatedTab: String?)

    /** YouTube Music's "Related" tab: "You might also like", and the artists it calls similar. */
    private class Tab(val cands: List<Cand>, val similarArtists: List<String>)

    /** A song offered by one source, at a rank (1 = first) in that source's list; [w] scales the source's weight. */
    private data class Cand(
        val r: YtResult, val src: Src, val rank: Int,
        val channel: String, val ytmArtist: String? = null, val videoType: String? = null, val short: Boolean = false,
        val w: Double = 1.0, val year: Int = 0, val album: String = "", val views: Long = 0,
    )

    /**
     * One video's sources. Strong = a real radio or mix came back (not just the noisy related
     * videos). [junkRadio]: the video can't be played here and the radio isn't about it.
     */
    private class Round(
        val cands: List<Cand>, val seed: Cand?, val similar: List<String>, val unavailable: Boolean, val junkRadio: Boolean, val strong: Boolean,
        val failures: List<Throwable>, val asked: Int, val complete: Boolean,
    )

    private fun discover(seedId: String, hint: SongId?, knownUploads: List<YtResult>?): Companions {
        val t0 = System.nanoTime()
        val rounds = ArrayList<Round>()
        val extra = ArrayList<Cand>()
        val seedIds = mutableSetOf(seedId)
        val failures = ArrayList<Throwable>()
        var asked = 0
        // A video that can't be played here can get a radio of whatever is popular locally: ignore it.
        // Once some upload gave a real radio/mix, the weak rounds' (noisy) songs count for less.
        fun candidates(): List<Cand> {
            val anyStrong = rounds.any { it.strong }
            return rounds.flatMap { r ->
                val c = if (r.junkRadio) r.cands.filter { it.src != Src.RADIO } else r.cands
                if (anyStrong && !r.strong) c.map { it.copy(w = 0.3) } else c
            } + extra
        }

        val first = round(seedId)
        rounds += first; failures += first.failures; asked += first.asked
        val seed = parsedSeed(hint, first.seed?.r, candidates())
        fun ranked() = rank(candidates(), seedIds, seed, KEEP, rounds.flatMap { it.similar })
        var result = ranked()

        if (!first.strong || result.size < ENOUGH) {
            trace(if (first.junkRadio) "seed $seedId is not playable here: trying other uploads" else "weak sources (${result.size} songs): trying other uploads")
            val uploads = knownUploads ?: runCatching { otherUploads(seed, seedId) }.getOrElse { failures += it; emptyList() }
            for (u in uploads.filter { it.id !in seedIds }.take(3)) {
                if (elapsedMs(t0) > timeoutMs * 2) break
                seedIds += u.id
                val r = round(u.id)
                rounds += r; failures += r.failures; asked += r.asked
                result = ranked()
                if (r.strong && result.size >= ENOUGH) break
            }
        }
        if (hops > 0 && rounds.any { it.strong } && elapsedMs(t0) < timeoutMs) {
            val hopCands = hop(result.map { it.r }, seedIds, seed)
            if (hopCands.isNotEmpty()) { extra += hopCands; result = ranked() }
        }
        if (result.size < WANTED && seed.artist.isNotBlank()) {
            asked++
            runCatching { artistSongs(seed.artist) }.onSuccess { extra += it }.onFailure { failures += it }
            result = ranked()
        }
        trace("done in ${elapsedMs(t0)} ms: ${result.size} songs, ${failures.size}/$asked sources failed")
        if (result.isEmpty() && asked > 0 && failures.size >= asked) {
            throw IOException("Couldn't reach YouTube for suggestions", failures.firstOrNull())
        }
        // The song's own year: the first upload YouTube Music knows as a song (a video has no year).
        val known = rounds.mapNotNull { it.seed }
        return Companions((known.firstOrNull { it.year > 0 } ?: known.firstOrNull())?.let(::foundSeed), result,
            rounds.flatMap { it.similar }.distinct(), complete = rounds.any { it.strong && it.complete })
    }

    private fun foundSeed(c: Cand): Found {
        rememberYear(c.r.id, songYear(c))
        return Found(c.r, 1.0, 0, songYear(c), c.album, c.views)
    }

    /** Asks the radio, the mix and the watch page's related videos for one video, in parallel. */
    private fun round(id: String): Round {
        val t0 = System.nanoTime()
        val deadline = t0 + timeoutMs * 1_000_000
        val radioF = pool.submit(Callable { ytmRadio(id) })
        // The "Related" tab needs the radio's answer: asked as soon as it's in, alongside the mix.
        val tabF = pool.submit(Callable { radioF.get().relatedTab?.let { ytmRelated(it) } ?: Tab(emptyList(), emptyList()) })
        val mixF = pool.submit(Callable { mix(id) })
        var relF = if (alwaysUseWatchPage) pool.submit(Callable { watchRelated(id) }) else null
        val radio = await(radioF, deadline)
        val mix = await(mixF, deadline)
        val radioN = radio.getOrNull()?.cands?.size ?: 0
        val mixN = mix.getOrNull()?.size ?: 0
        // A mix exists only for videos that play here. Without one, the watch page tells us whether
        // the video is playable at all (if not, its radio is junk) and adds its related videos.
        val needWatchPage = mix.isFailure || (radioN < 15 && mixN < 10)
        if (relF == null && needWatchPage) relF = pool.submit(Callable { watchRelated(id) })
        val rel = relF?.let { await(it, if (needWatchPage) deadline else minOf(deadline, System.nanoTime() + 1_500_000_000L)) }
        val unavailable = rel?.exceptionOrNull() is ContentNotAvailableException
        // The tab has had the mix's time already; it gets a little more, never the whole deadline.
        val tab = await(tabF, minOf(deadline, System.nanoTime() + minOf(extraTimeoutMs, 1_500L) * 1_000_000))
        val asked = listOfNotNull(radio, mix, rel)
        val failures = asked.mapNotNull { it.exceptionOrNull() }.filter { it !is ContentNotAvailableException && it !is TimeoutException }
        trace("round $id in ${elapsedMs(t0)} ms: radio ${desc(radio)}, related tab ${desc(tab)}, mix ${desc(mix)}, watch page ${rel?.let { desc(it) } ?: "not needed"}" +
            if (unavailable) " -> not playable here" else "")
        val music = radio.getOrNull()?.seed
        // The watch page names the video best; YouTube Music knows when it came out.
        val seed = rel?.getOrNull()?.first?.let { r -> music?.copy(r = r, channel = r.artist) ?: Cand(r, Src.RELATED, 0, r.artist) }
            ?: music ?: mix.getOrNull()?.firstOrNull { it.r.id == id }
        val junkRadio = unavailable && !(radio.getOrNull()?.let { belongs(it, tab.getOrNull()) } ?: false)
        if (unavailable && radioN > 0) trace("round $id: its radio is ${if (junkRadio) "only what's popular here" else "about the song all the same"}")
        val strong = !junkRadio && (radioN >= 15 || mixN >= 10)
        val cands = radio.getOrNull()?.cands.orEmpty() + tab.getOrNull()?.cands.orEmpty() + mix.getOrNull().orEmpty() + rel?.getOrNull()?.second.orEmpty()
        return Round(cands, seed, tab.getOrNull()?.similarArtists.orEmpty(), unavailable, junkRadio, strong, failures, asked.size,
            complete = radioN > 0 && tab.isSuccess && (mixN > 0 || unavailable))
    }

    /**
     * Whether a radio is about its song. For a video that can't be played here YouTube Music
     * sometimes answers with whatever is popular locally; a real radio has the song's own artist
     * among the first songs, or shares artists with the song's "Related" tab.
     */
    private fun belongs(radio: Radio, tab: Tab?): Boolean {
        val seed = radio.seed ?: return false
        val named = key(seed.r.title + " " + seed.r.artist)
        fun artists(c: Cand): List<String> =
            (if (c.ytmArtist != null) listOf(c.ytmArtist, firstArtist(c.ytmArtist)) else splitParts(cleanTitle(c.r.title)) + cleanChannel(c.channel))
                .map { key(it) }.filter { it.replace(" ", "").length >= 4 }
        if (radio.cands.any { c -> c.rank <= 20 && artists(c).any { containsWords(named, it) } }) return true
        val around = (tab?.cands.orEmpty().flatMap(::artists) + tab?.similarArtists.orEmpty().map { key(it) }).toSet()
        return radio.cands.flatMap(::artists).distinct().count { it in around } >= 3
    }

    /**
     * One hop: the radios of the best [hops] songs by other artists than the seed's, in parallel,
     * for at most [extraTimeoutMs]. Their songs count for less than the seed's own radio, but songs
     * both radios offer rise, and they bring artists the seed's radio didn't. Failures are ignored.
     */
    private fun hop(result: List<YtResult>, seedIds: Set<String>, seed: Parsed): List<Cand> {
        val t0 = System.nanoTime()
        val seedArtist = seed.artistKey
        val seen = HashSet<String>()
        val via = result.filter { r ->
            val a = key(songOf(r).artist)
            a.isNotEmpty() && (seedArtist.isEmpty() || !containsWords(a, seedArtist)) && seen.add(a)
        }.take(hops)
        if (via.isEmpty()) return emptyList()
        val deadline = t0 + extraTimeoutMs * 1_000_000
        val fs = via.map { r -> pool.submit(Callable { ytmRadio(r.id, Src.HOP).cands.filter { it.r.id !in seedIds }.takeIf { it.size >= HOP_MIN }.orEmpty() }) }
        val got = fs.map { await(it, deadline) }
        trace("hop via ${via.joinToString { it.title }} in ${elapsedMs(t0)} ms: ${got.joinToString { desc(it) }}")
        return got.flatMap { it.getOrNull().orEmpty() }
    }

    private fun <T> await(f: Future<T>, deadlineNanos: Long): Result<T> = try {
        Result.success(f.get(maxOf(1L, (deadlineNanos - System.nanoTime()) / 1_000_000), TimeUnit.MILLISECONDS))
    } catch (e: ExecutionException) {
        Result.failure(e.cause ?: e)
    } catch (e: TimeoutException) {
        f.cancel(true); Result.failure(e)
    } catch (e: InterruptedException) {
        f.cancel(true); Thread.currentThread().interrupt(); Result.failure(e)
    }

    private fun desc(r: Result<*>): String = r.fold(
        { v -> val n = when (v) { is Radio -> v.cands.size; is Tab -> v.cands.size; is Pair<*, *> -> (v.second as? List<*>)?.size; is List<*> -> v.size; else -> null }; "${n ?: "?"} items" },
        { e -> "failed (${e.javaClass.simpleName}: ${e.message?.take(80)})" })

    // ---------------------------------------------------------------- sources

    /** Asks YouTube Music's web API ([endpoint] "next" or "browse") with [fields] added to the request. */
    private fun ytm(endpoint: String, what: String, fields: JSONObject.() -> Unit): JSONObject {
        val body = JSONObject()
            .put("context", JSONObject().put("client", JSONObject()
                .put("clientName", "WEB_REMIX").put("clientVersion", ytmVersion())
                .put("hl", "en").put("gl", runCatching { NewPipe.getPreferredContentCountry().countryCode }.getOrNull() ?: "US")))
            .apply(fields)
        val headers = mapOf(
            "Content-Type" to listOf("application/json"),
            "Origin" to listOf("https://music.youtube.com"),
            "Referer" to listOf("https://music.youtube.com/"),
            "X-YouTube-Client-Name" to listOf("67"),
            "X-YouTube-Client-Version" to listOf(ytmVersion()),
        )
        val resp = NewPipe.getDownloader().post("https://music.youtube.com/youtubei/v1/$endpoint?prettyPrint=false", headers, body.toString().toByteArray(Charsets.UTF_8))
        if (resp.responseCode() !in 200..299) throw IOException("YouTube Music $what: HTTP ${resp.responseCode()}")
        return JSONObject(resp.responseBody())
    }

    /** YouTube Music's radio for a video: the seed as YouTube Music describes it, the queue after it, and its "Related" tab. */
    private fun ytmRadio(id: String, src: Src = Src.RADIO): Radio {
        val root = ytm("next", "radio") {
            put("videoId", id).put("playlistId", "RDAMVM$id").put("isAudioOnly", true).put("enablePersistentPlaylistPanel", true)
        }
        val tabs = mutableListOf<JSONObject>()
        collect(root, "tabRenderer", tabs)
        val relatedTab = tabs.firstOrNull { !it.optBoolean("unselectable") && it.optJSONObject("endpoint")?.optJSONObject("browseEndpoint")
            ?.optString("browseId").orEmpty().startsWith("MPTR") }
            ?.optJSONObject("endpoint")?.optJSONObject("browseEndpoint")?.optString("browseId")
        val panels = mutableListOf<JSONObject>()
        collect(root, "playlistPanelRenderer", panels)
        val contents = panels.firstOrNull()?.optJSONArray("contents") ?: return Radio(null, emptyList(), relatedTab)
        var seed: Cand? = null
        val out = mutableListOf<Cand>()
        var rank = 0
        for (i in 0 until contents.length()) {
            val renderers = mutableListOf<JSONObject>()
            collect(contents.opt(i), "playlistPanelVideoRenderer", renderers) // a song and its video counterpart share a rank
            val entry = renderers.mapNotNull { radioCand(it, src, rank + 1) }
            if (entry.isEmpty()) continue
            val own = entry.firstOrNull { it.r.id == id }
            if (own != null) {
                // The song itself, maybe as a video next to its album version, which knows the year.
                if (seed == null) seed = entry.firstOrNull { it.year > 0 }?.let { own.copy(year = it.year, album = it.album) } ?: own
                continue
            }
            rank++
            out += entry
        }
        return Radio(seed, out, relatedTab)
    }

    private fun radioCand(v: JSONObject, src: Src, rank: Int): Cand? {
        val vid = v.optString("videoId")
        if (vid.length != 11) return null
        val by = Byline.of(runTexts(v.optJSONObject("longBylineText") ?: v.optJSONObject("shortBylineText")))
        val artist = cleanChannel(by.artist)
        val type = v.optJSONObject("navigationEndpoint")?.optJSONObject("watchEndpoint")
            ?.optJSONObject("watchEndpointMusicSupportedConfigs")?.optJSONObject("watchEndpointMusicConfig")
            ?.optString("musicVideoType")?.removePrefix("MUSIC_VIDEO_TYPE_")?.ifBlank { null }
        val r = YtResult("https://www.youtube.com/watch?v=$vid", vid, runs(v.optJSONObject("title")), artist, parseDuration(runs(v.optJSONObject("lengthText"))))
        return Cand(r, src, rank, artist, ytmArtist = if (type == "ATV" || type == "OMV") artist else null, videoType = type,
            year = by.year, album = by.album, views = by.views)
    }

    /**
     * What YouTube Music writes under a title: "Nelly • Nellyville • 2002" for a song,
     * "Farruko • 346M views • 3M likes" for a video.
     */
    internal class Byline(val artist: String, val album: String, val year: Int, val views: Long) {
        companion object {
            private val YEAR = Regex("""(?:19|20)\d\d""")

            fun of(runs: List<String>): Byline {
                val parts = runs.joinToString("").split("•").map { it.trim() }
                var album = ""; var year = 0; var views = 0L
                for (p in parts.drop(1)) {
                    val v = count(p)
                    when {
                        v != null -> views = v
                        YEAR.matches(p) -> year = p.toInt()
                        p.endsWith(" likes") || p.endsWith(" like") -> {}
                        album.isEmpty() -> album = p
                    }
                }
                return Byline(parts.first(), album, year, views)
            }
        }
    }

    /**
     * An album that collects older songs ("Greatest Hits", "Ta Kalitera", "Vacances & tubes 2022"):
     * its year says nothing about when the song came out.
     */
    internal fun isCollection(album: String): Boolean = COLLECTION.containsMatchIn(lower(album))

    private val COLLECTION = rx("""\b(hits?|greatest|(the\s+)?(very\s+)?best|essentials?|anthology|antologia|anthologia|ανθολογια|collections?|collected|coleccion|colecao|legacy|gold|golden|platinum|ultimate|classics?|clasicos|classicos|classiques|number\s+(ones?|1'?s?)|singles|complete|playlist|party|vol(ume)?\s*\.?\s*\d+|tubes|chansons|exitos|lo\s+mejor|lo\s+esencial|grandes|sucessos|melhores|megaliter\p{L}+|μεγαλυτερ\p{L}+|megales|μεγαλεσ|epitihi\p{L}+|epitix\p{L}+|epityxi\p{L}+|επιτυχι\p{L}+|kaliter\p{L}+|kalyter\p{L}+|καλυτερ\p{L}+|hris\p{L}\s+diskothiki|χρυση\s+δισκοθηκη|ermin\p{L}+|ερμηνει\p{L}+|zeibeki\p{L}+|zeimpeki\p{L}+|ζειμπεκικ\p{L}+|afieroma|αφιερωμα|tribute|years|decades?|\d0s|top\s+\d+|\d+\s+(songs|tracks|hits)|dj\s+mix|continuous\s+mix|compilation|sampler|class\s+of|radio\s+mix\s+\d{4}|remembering|treasury|rarities|unreleased|soundtrack|motion\s+picture|ost)\b""")

    /** The year a song came out going by one upload, or 0 when that upload can't tell. */
    private fun songYear(c: Cand): Int = if (c.year in 1920..2100 && !isCollection(c.album)) c.year else 0

    /** The year most of a song's companions come from (the middle one of the best), or 0 when they're from all over. */
    internal fun usualYear(songs: List<Found>): Int {
        val y = songs.filter { it.year > 0 }.take(15).map { it.year }.sorted()
        if (y.size < 5 || y[y.size * 3 / 4] - y[y.size / 4] > 10) return 0
        return y[y.size / 2]
    }

    /**
     * YouTube Music's "Related" tab for a song: its "You might also like" songs, mostly by other
     * artists, and its "Similar artists". (The other shelves are playlists, "Other performances" of
     * the song itself, the artist's albums and "More from" the artist.)
     */
    private fun ytmRelated(browseId: String): Tab {
        val root = ytm("browse", "related") { put("browseId", browseId) }
        val shelves = mutableListOf<JSONObject>()
        collect(root, "musicCarouselShelfRenderer", shelves)
        val out = ArrayList<Cand>()
        val similar = ArrayList<String>()
        for (shelf in shelves) {
            val head = mutableListOf<JSONObject>()
            collect(shelf.opt("header"), "title", head)
            val title = head.firstOrNull()?.let { runs(it) }.orEmpty().lowercase(Locale.ROOT)
            if (title.startsWith("more from") || title.startsWith("other performances")) continue
            if ("artists" in title) {
                val cards = mutableListOf<JSONObject>()
                collect(shelf.opt("contents"), "musicTwoRowItemRenderer", cards)
                similar += cards.map { runs(it.optJSONObject("title")) }.filter { it.isNotBlank() }
                continue
            }
            val items = mutableListOf<JSONObject>()
            collect(shelf.opt("contents"), "musicResponsiveListItemRenderer", items)
            for (it in items) {
                val vid = it.optJSONObject("playlistItemData")?.optString("videoId").orEmpty()
                if (vid.length != 11) continue
                val cols = it.optJSONArray("flexColumns") ?: continue
                fun col(i: Int) = cols.optJSONObject(i)?.optJSONObject("musicResponsiveListItemFlexColumnRenderer")?.optJSONObject("text")
                val name = runs(col(0))
                val by = Byline.of(runTexts(col(1)))
                val artist = cleanChannel(by.artist)
                if (name.isBlank()) continue
                // No length here: a typical song length passes the junk filter, the download checks the real one.
                val r = YtResult("https://www.youtube.com/watch?v=$vid", vid, name, artist, 200)
                out += Cand(r, Src.TAB, out.size + 1, artist, ytmArtist = artist.ifBlank { null }, videoType = if (by.views > 0) null else "ATV",
                    album = runs(col(2)), views = by.views)
            }
        }
        return Tab(out, similar)
    }

    /** YouTube's "Mix" for a video (first page, ~25 videos). */
    private fun mix(id: String): List<Cand> {
        val info = PlaylistInfo.getInfo(ServiceList.YouTube, "https://www.youtube.com/watch?v=$id&list=RD$id")
        return info.relatedItems.mapIndexedNotNull { i, item -> streamCand(item, Src.MIX, i + 1) }
    }

    /** The watch page: (the video itself, its related videos). Throws ContentNotAvailableException when it can't be played here. */
    private fun watchRelated(id: String): Pair<YtResult, List<Cand>> {
        val ex = ServiceList.YouTube.getStreamExtractor("https://www.youtube.com/watch?v=$id")
        ex.fetchPage()
        val seed = YtResult("https://www.youtube.com/watch?v=$id", id, ex.name ?: "", cleanChannel(ex.uploaderName ?: ""), ex.length)
        val items = runCatching { ex.relatedItems?.items.orEmpty() }.getOrDefault(emptyList())
        var rank = 0
        return seed to items.mapNotNull { if (it is StreamInfoItem) streamCand(it, Src.RELATED, ++rank) else null }
    }

    /** The songs of the first playlist YouTube Music (else YouTube) finds for [query] (first page, about 100), and how often each upload was seen. */
    private fun playlistSongs(query: String): List<Pair<YtResult, Long>> {
        val list = listOf(YoutubeSearchQueryHandlerFactory.MUSIC_PLAYLISTS, YoutubeSearchQueryHandlerFactory.PLAYLISTS).firstNotNullOfOrNull { f ->
            val ex = ServiceList.YouTube.getSearchExtractor(query, listOf(f), "")
            ex.fetchPage()
            ex.initialPage.items.filterIsInstance<PlaylistInfoItem>().firstOrNull { it.streamCount < 0 || it.streamCount >= 10 }
        } ?: return emptyList()
        val url = list.url.replace("://music.youtube.com/", "://www.youtube.com/")
        val items = PlaylistInfo.getInfo(ServiceList.YouTube, url).relatedItems
        if (isAdvert(items.map { it.uploaderName.orEmpty() })) return emptyList()
        return items.mapIndexedNotNull { i, it -> streamCand(it, Src.ARTIST, i + 1)?.let { c -> c.r to it.viewCount } }
    }

    /** Other songs by the artist, a weak last resort. */
    private fun artistSongs(artist: String): List<Cand> {
        val items = search(artist, YoutubeSearchQueryHandlerFactory.MUSIC_SONGS)
            .ifEmpty { search(artist, YoutubeSearchQueryHandlerFactory.MUSIC_VIDEOS) }
        val a = key(artist)
        return items.mapIndexedNotNull { i, item -> streamCand(item, Src.ARTIST, i + 1) }
            .filter { a.isEmpty() || containsWords(key(it.r.title + " " + it.channel), a) }
    }

    private fun streamCand(item: Any?, src: Src, rank: Int): Cand? {
        if (item !is StreamInfoItem) return null
        val id = YouTube.videoId(item.url ?: "") ?: return null
        val channel = item.uploaderName ?: ""
        val r = YtResult(item.url, id, item.name ?: "", cleanChannel(channel), item.duration)
        return Cand(r, src, rank, channel, short = item.isShortFormContent)
    }

    private fun search(q: String, filter: String): List<StreamInfoItem> {
        val ex = ServiceList.YouTube.getSearchExtractor(q, listOf(filter), "")
        ex.fetchPage()
        return ex.initialPage.items.filterIsInstance<StreamInfoItem>()
    }

    /** Uploads of a song found by search, best match first (YouTube Music songs, then music videos, then all videos). */
    private fun findSong(hint: SongId): List<YtResult> {
        val q = listOf(hint.artist, hint.title).filter { it.isNotBlank() }.joinToString(" ")
        if (q.isBlank()) return emptyList()
        val p = parsedHint(hint)
        for (filter in listOf(YoutubeSearchQueryHandlerFactory.MUSIC_SONGS, YoutubeSearchQueryHandlerFactory.MUSIC_VIDEOS, YoutubeSearchQueryHandlerFactory.VIDEOS)) {
            val items = runCatching { search(q, filter) }.getOrElse { if (filter == YoutubeSearchQueryHandlerFactory.VIDEOS) throw IOException("YouTube search failed", it) else emptyList() }
            val scored = items.mapIndexedNotNull { i, item ->
                val c = streamCand(item, Src.ARTIST, i + 1) ?: return@mapIndexedNotNull null
                if (junkReason(c.r.title, c.r.durationSec, c.short, null) != null) return@mapIndexedNotNull null
                val text = key(c.r.title + " " + c.channel)
                val titleCov = coverage(key(p.song), text)
                val artistCov = if (p.artist.isBlank()) 1.0 else
                    (listOf(p.artist) + p.artist.split(ARTIST_SPLIT)).filter { it.isNotBlank() }.maxOf { coverage(key(it), text) }
                if (titleCov < 0.6 || artistCov < 0.5) return@mapIndexedNotNull null
                val q2 = uploadQuality(c, parse(c.r.title, c.channel, null, emptyMap(), listOf(hint.artist), listOf(p.songKey)))
                val views = if (item.viewCount > 0) Math.log10(item.viewCount.toDouble()) else 3.0
                c.r to (2 * titleCov + artistCov + 0.3 * q2 + 0.1 * views - 0.03 * i)
            }
            if (scored.isNotEmpty()) return scored.sortedByDescending { it.second }.map { it.first }
        }
        return emptyList()
    }

    /** Other uploads of the seed song, most viewed first: their radios work when the seed's doesn't. */
    private fun otherUploads(seed: Parsed, seedId: String): List<YtResult> {
        if (seed.song.isBlank()) return emptyList()
        val q = listOf(seed.artist, seed.song).filter { it.isNotBlank() }.joinToString(" ")
        val items = search(q, YoutubeSearchQueryHandlerFactory.VIDEOS)
        return items.mapIndexedNotNull { i, item ->
            val c = streamCand(item, Src.ARTIST, i + 1) ?: return@mapIndexedNotNull null
            if (c.r.id == seedId || junkReason(c.r.title, c.r.durationSec, c.short, null) != null) return@mapIndexedNotNull null
            val p = parse(c.r.title, c.channel, null, emptyMap(), listOf(seed.artist), listOf(seed.songKey))
            if (!same(seed, p) && coverage(seed.songKey, key(c.r.title)) < 0.99) return@mapIndexedNotNull null
            c.r to item.viewCount
        }.sortedByDescending { it.second }.map { it.first }
    }

    // ---------------------------------------------------------------- merging and ranking

    private class Group(var best: Cand, var bestQ: Double, val parsed: Parsed) {
        var shown = parsed // the parse of [best], for display and the per-artist limit
        val bySrc = HashMap<Src, Double>() // best score per source
        var lyricOnly = true
        var year = 0 // the earliest any upload names: a reissue is always later than the song
        var album = ""
        var views = 0L
    }

    private fun rank(cands: List<Cand>, seedIds: Set<String>, seed: Parsed, limit: Int, similar: List<String> = emptyList()): List<Found> {
        // 1. junk
        val ok = ArrayList<Cand>()
        val dropped = LinkedHashMap<String, Int>()
        for (c in cands) {
            if (c.r.id in seedIds) continue
            val why = junkReason(c.r.title, c.r.durationSec, c.short, c.videoType)
                ?: if (c.src == Src.RELATED && !looksLikeSong(c) && cands.none { it.src != Src.RELATED && it.r.id == c.r.id }) "not a song" else null
            if (why != null) { dropped[why] = (dropped[why] ?: 0) + 1; continue }
            ok += c
        }
        // 2. which title parts are artists: names that recur across many titles
        val freq = partFrequencies(ok.map { it.r.id to it.r.title }.distinctBy { it.first }.map { it.second })
        // The seed's own title is re-read now that we know which names recur (= artists) around it.
        val seedP = if (seed.fromTitle != null) parse(seed.fromTitle, seed.channel, null, freq, emptyList(), emptyList()) else seed
        val hints = listOfNotNull(seedP.artist.ifBlank { null })
        val songHints = listOfNotNull(seedP.songKey.takeIf { it.replace(" ", "").length >= 3 && it != seedP.artistKey })
        val parsedById = HashMap<String, Parsed>()
        for (c in ok) parsedById.getOrPut(c.r.id) { parse(c.r.title, c.channel, c.ytmArtist, freq, hints, songHints) }
        // 3. the seed song and its covers
        var strict = 0
        var loose = 0
        val keep = ok.filter { c ->
            val p = parsedById[c.r.id]!!
            when {
                same(seedP, p) -> { strict++; false }
                seedLooseMatch(seedP, p, freq, seed.artistGiven) -> { loose++; false }
                else -> true
            }
        }
        val afterSeed = if (loose > ok.size * 0.4) ok.filter { !same(seedP, parsedById[it.r.id]!!) } else keep
        // 4. one entry per song, keeping its best upload
        val groups = ArrayList<Group>()
        for (c in afterSeed.sortedBy { (RANK_SOFT + it.rank) / (it.src.weight * it.w) }) {
            val p = parsedById[c.r.id]!!
            val q = uploadQuality(c, p)
            val g = groups.firstOrNull { same(it.parsed, p) }
                ?: Group(c, q, p).also { groups += it }
            val sc = c.src.weight * c.w / (RANK_SOFT + c.rank)
            if (sc > (g.bySrc[c.src] ?: 0.0)) g.bySrc[c.src] = sc
            val y = songYear(c)
            if (y > 0 && (g.year == 0 || y < g.year)) { g.year = y; g.album = c.album }
            if (g.album.isEmpty()) g.album = c.album
            g.views = maxOf(g.views, c.views)
            if (!isLyric(c.r.title)) g.lyricOnly = false
            if (q > g.bestQ) { g.best = c; g.bestQ = q; g.shown = p }
        }
        val scored = groups.map { g ->
            var s = g.bySrc.values.sum()
            if (g.lyricOnly) s *= 0.85
            g to s
        }.sortedByDescending { it.second }
        // 5. variety: few songs by the seed's artist, not too many by any other.
        val idx = varietyPick(scored.map { it.first.shown.artistKey }, seedP.artistKey, limit, maxSeedArtist, maxPerArtist)
        val out = idx.map { scored[it] }.take(limit)
        for ((g, _) in out) { rememberParse(g.best.r.id, g.shown); rememberYear(g.best.r.id, g.year) }
        if (dropped.isNotEmpty() || strict + loose > 0) trace("rank: ${cands.size} candidates, dropped $dropped, seed song x${strict + loose}, ${groups.size} distinct songs")
        val near = similar.map { key(it) }.filter { it.isNotEmpty() }.toSet()
        return out.map { (g, s) -> Found(g.best.r, NextRank.strength(s), g.bySrc.size, g.year, g.album, g.views, g.shown.artistKey in near) }
    }

    private fun seedLooseMatch(seed: Parsed, p: Parsed, freq: Map<String, Int>, trusted: Boolean): Boolean {
        val s = seed.songKey
        if (s.replace(" ", "").length < 5 || s == seed.artistKey) return false
        // An untrusted seed title might have artist and song mixed up: never wipe out everything by an artist.
        if (!trusted && (freq[s] ?: 0) >= 3 && (freq[s] ?: 0) > (freq[seed.artistKey] ?: 0)) return false
        return containsWords(p.fullKey, s)
    }

    /** How good an upload is to download and mix: album audio > official audio > artist's channel > anything > lyric video. */
    private fun uploadQuality(c: Cand, p: Parsed): Double {
        val low = lower(c.r.title)
        var q = 1.0
        if (c.videoType == "ATV") q = 3.0
        if (c.channel.endsWith(" - Topic")) q = maxOf(q, 2.8)
        if (OFFICIAL_AUDIO.containsMatchIn(low)) q = maxOf(q, 2.6)
        val ch = compact(cleanChannel(c.channel))
        val ar = compact(p.artist)
        if (c.videoType == "OMV" || c.channel.lowercase(Locale.ROOT).endsWith("vevo") ||
            (ch.isNotEmpty() && ar.isNotEmpty() && (ch == ar || ch.startsWith(ar) || ar.startsWith(ch)))) q = maxOf(q, 2.2)
        if ("official" in low) q = maxOf(q, 1.8)
        if (isLyric(c.r.title)) q = minOf(q, 0.6)
        if (OTHER_VERSION.containsMatchIn(low)) q = minOf(q, 0.8)
        return q
    }

    private fun looksLikeSong(c: Cand): Boolean {
        val t = c.r.title
        if (c.channel.endsWith(" - Topic") || c.channel.lowercase(Locale.ROOT).endsWith("vevo")) return true
        if (SONGISH_PUNCT.containsMatchIn(t)) return true
        if (splitParts(cleanTitle(t)).size >= 2) return true
        return SONGISH_WORDS.containsMatchIn(lower(t))
    }

    private val OFFICIAL_AUDIO = rx("""official\s+(hd\s+)?audio|audio\s+oficial|official\s+visuali[sz]er""")
    private val OTHER_VERSION = rx("""\b(acoustic|piano\s+version|orchestral|reggae\s+version)\b""")
    private val SONGISH_PUNCT = Regex("""\s[-–—|]\s|["“”«»]""")
    private val SONGISH_WORDS = rx("""\b(official|audio|lyrics?|visuali[sz]er|m/?v|music\s+video|remix)\b""")

    /** A regex whose \\b also works next to Greek and other non-ASCII letters, on the JVM and on Android alike. */
    private fun rx(pattern: String, ignoreCase: Boolean = false): Regex {
        val b = """(?:(?<=[\p{L}\p{N}])(?![\p{L}\p{N}])|(?<![\p{L}\p{N}])(?=[\p{L}\p{N}]))"""
        val p = pattern.replace("""\b""", b)
        return if (ignoreCase) Regex(p, RegexOption.IGNORE_CASE) else Regex(p)
    }

    // ---------------------------------------------------------------- junk

    private val ALTERED = rx("""[(\[]\s*reversed?\s*[)\]]|\breversed\b|\b(nightcore|daycore|slowed|reverb|sped\s*up|speed\s*up|spedup|8d|8\s*d\s*audio|16d|bass\s*boost(ed)?|pitched|chipmunk|tiktok\s+version|chopped|screwed)\b""")
    private val KARAOKE = rx("""\b(karaoke|instrumental|backing\s+track|minus\s+one|acapella|a\s*cappella|type\s+beat|no\s+vocals|vocals\s+only|ringtone)\b""")
    private val COVER = rx("""[(\[【][^)\]】]*\bcover\b|\bcover\s+(by|version|de|από)\b|\b(guitar|piano|acoustic|female|male|violin|sax|cello|ukulele|vocal|band|metal|rock|punk|jazz|lofi|kids?|ai)\s+cover\b|[-|–—:]\s*cover\s*([)\]]|$)|\bcover\s*$|\bcover\s*[|/]|\b(video|music)\s+cover\b|\bcovered\s+by\b""")
    private val NOT_A_SONG = rx("""\b(performs|full\s+performance|reaction|reacts|reacting|first\s+time\s+hearing|review|tutorial|how\s+to\s+(play|sing|dance|make)|chords|tabs|explained|analysis|interview|documentary|behind\s+the\s+scenes|making\s+of|trailer|teaser|snippet|preview|episode|challenge|parody|meme|dance\s+(video|practice|cover|tutorial)|choreograph(y|ed)|choreo|fancam|amv|fmv|fan\s*made|sing\s*-?\s*along|movie\s+clip|scene|anime\s+music\s+video|(special|dance|stage|band|choir)\s+performance|performance\s+video|gameplay|just\s+dance)\b""")
    private val MASHUP_X = Regex("""\s[xX×]\s""")
    /** "Nelly vs Warren G - Hot In Herre vs Regulate", "DJ Hero 2 - Informer vs. ABC": two songs blended. */
    private val MASHUP_VS = rx("""\bvs\b\.?.*\bvs\b|\bdj\s+hero\b""")
    private val COMPILATION = rx("""\b(full\s+album|album\s+completo|full\s+ep|megamix|mash\s*-?\s*up|medley|non\s*-?\s*stop|playlist|compilation|greatest\s+hits|top\s+\d+|\d+\s+hours?|hour\s+loop|mix\s+\d{4}|mixtape)\b""")
    private val KIDS = rx("""\b(nursery\s+rhymes?|kids\s+songs?|songs?\s+for\s+kids|for\s+toddlers|baby\s+songs?|cocomelon|pinkfong|baby\s+shark|bebefinn|minions?|cartoons?|animated\s+music\s+video|chicken\s+banana|peppa|paw\s+patrol|kids\s+version|for\s+children)\b""")
    private val LIVE = rx("""[(\[]\s*live\b|[-–—|:,]\s*live\s*([)\]]|$)|\blive\s+(at|from|performance|session|version|concert|stream|recording)\b|\blive\s*[)\]]|\blive$|\b(en\s+vivo|ao\s+vivo|en\s+directo|in\s+concert|concierto|unplugged|ζωντανα|ζωντανη\s+ηχογραφηση)\b""")
    private val LIVE_CAPS = Regex("""\bLIVE\b""")
    private val SHORTS = rx("""#shorts?\b""")

    private fun junkReason(title: String, durationSec: Long, short: Boolean, videoType: String?): String? {
        val low = lower(title)
        return when {
            short || SHORTS.containsMatchIn(low) -> "short"
            videoType == "PODCAST_EPISODE" -> "podcast"
            durationSec <= 0 -> "no duration (live stream?)"
            durationSec < minSec -> "too short"
            durationSec > maxSec -> "too long (mix/compilation)"
            ALTERED.containsMatchIn(low) -> "slowed/sped up/8D"
            KARAOKE.containsMatchIn(low) -> "karaoke/instrumental"
            COVER.containsMatchIn(low) -> "cover"
            LIVE.containsMatchIn(low) || LIVE_CAPS.containsMatchIn(title) -> "live"
            COMPILATION.containsMatchIn(low) -> "compilation"
            KIDS.containsMatchIn(low) -> "kids"
            MASHUP_X.containsMatchIn(title) && splitParts(cleanTitle(title)).size < 2 -> "mashup"
            MASHUP_VS.containsMatchIn(low) -> "mashup"
            NOT_A_SONG.containsMatchIn(low) -> "not a song"
            else -> null
        }
    }

    private val LYRIC = rx("""\b(lyrics?|lyric\s+video|letra|στιχοι|paroles|testo|legendado|traducida|traduzione|sub\s+espanol|subtitulado)\b""")
    private fun isLyric(title: String) = LYRIC.containsMatchIn(lower(title))

    // ---------------------------------------------------------------- song identity

    /** A parsed title. Keys are for comparing; artist/song are for display. */
    private class Parsed(
        val artist: String, val song: String,
        val artistKey: String, val songKey: String, val fullKey: String, val parts: Set<String>,
        val fromTitle: String? = null, val channel: String = "", val artistGiven: Boolean = false,
    )

    private fun parsed(artist: String, song: String, parts: List<String>, full: String, fromTitle: String? = null, channel: String = "", given: Boolean = false) =
        Parsed(artist.trim(), song.trim(), key(firstArtist(artist)), key(song), key(full), parts.map { key(it) }.filter { it.isNotEmpty() }.toSet(), fromTitle, channel, given)

    private fun parsedHint(h: SongId): Parsed {
        val song = cleanTitle(h.title)
        return parsed(h.artist, song, listOf(h.artist, song), "${h.artist} $song", given = h.artist.isNotBlank())
    }

    /** The seed: the caller's title/artist if given, else the video's title (re-parsed in [rank] once we know the artist names around it). */
    private fun parsedSeed(hint: SongId?, video: YtResult?, cands: List<Cand>): Parsed {
        if (hint != null) return parsedHint(hint)
        if (video == null) return parsed("", "", emptyList(), "")
        val freq = partFrequencies((cands.map { it.r.title } + video.title).distinct())
        val p = parse(video.title, video.artist, null, freq, emptyList(), emptyList())
        return Parsed(p.artist, p.song, p.artistKey, p.songKey, p.fullKey, p.parts, video.title, video.artist, false)
    }

    private val parsedCache = object : LinkedHashMap<String, Parsed>(256, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Parsed>?) = size > 2000
    }
    private fun rememberParse(id: String, p: Parsed) = synchronized(parsedCache) { parsedCache[id] = p }

    private val years = object : LinkedHashMap<String, Int>(256, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Int>?) = size > 2000
    }

    private fun rememberYear(id: String, year: Int) { if (year > 0) synchronized(years) { years[id] = year } }

    /**
     * Splits a video title into artist and song. Uses, in order: YouTube Music's own artist for
     * songs, the seed's song title, the part matching the channel or the seed's artist, the part
     * that recurs in many titles (an artist's name repeats; song names don't), else "Artist - Song".
     */
    private fun parse(title: String, channel: String, ytmArtist: String?, freq: Map<String, Int>, hints: List<String>, songHints: List<String>): Parsed {
        val clean = cleanTitle(title)
        var parts = splitParts(clean)
        val chan = cleanChannel(channel)
        val known = (listOfNotNull(ytmArtist, chan) + hints.flatMap { listOf(it) + it.split(ARTIST_SPLIT) })
            .map { key(it) }.filter { it.replace(" ", "").length >= 2 }.distinct()
        fun isKnown(p: String) = key(p).let { k -> known.any { nameMatch(k, it) } }
        fun isSong(p: String) = key(p).let { k -> songHints.any { h -> k == h || (h.replace(" ", "").length >= 4 && containsWords(k, h)) } }

        if (parts.size <= 1) {
            val one = parts.firstOrNull() ?: clean
            // 'KATSEYE (캣츠아이) "Animal" Official MV'
            (QUOTED_SONG.find(one) ?: QUOTED_SONG_SINGLE.find(one))?.let { m ->
                val after = FEAT.replace(" " + m.groupValues[3], "").trim().trim('-', '–', '—', '|', ':', ',', ' ')
                val a = m.groupValues[1].trim().ifEmpty { after.ifEmpty { ytmArtist ?: chan } }
                return parsed(a, m.groupValues[2], listOf(a, m.groupValues[2]), "$a ${m.groupValues[2]}")
            }
            // "ΖΗΛΕΥΩ ΤΑ ΠΟΥΛΙΑ ΣΤΕΛΙΟΣ ΚΑΖΑΝΤΖΙΔΗΣ", "Nelly   errtime": a known or recurring artist at either end
            val names = (known + freq.filter { (k, n) -> n >= 2 && k.replace(" ", "").length >= 4 }.keys).distinct()
                .filter { n -> songHints.none { it == n } }.sortedByDescending { it.length }
            for (n in names) splitByName(one, n)?.let { (a, song) -> return parsed(a, song, listOf(a, song), "$a $song") }
            val song = unquote(one)
            val artist = ytmArtist ?: chan
            return parsed(artist, song, listOf(artist, song), "$artist $song")
        }
        // A channel name tacked on at the end ("Song | Greek Lyric Videos") is a tag, not the artist.
        if (parts.size >= 3 && nameMatch(key(parts.last()), key(chan)) && hints.none { nameMatch(key(it), key(chan)) }) parts = parts.dropLast(1)
        // "Shakira 'Zoo' | Lyritix": the channel's name after a title that names artist and song itself
        if (parts.size == 2 && nameMatch(key(parts[1]), key(chan)) && (QUOTED_SONG.matches(parts[0]) || QUOTED_SONG_SINGLE.matches(parts[0])) && !QUOTED.matches(parts[0].trim())) {
            return parse(parts[0], "", ytmArtist, freq, hints, songHints)
        }
        val songIdx = parts.indexOfFirst { isSong(it) }
        val quoted = parts.indexOfFirst { QUOTED.matches(it.trim()) }
        var ai = parts.indices.firstOrNull { it != songIdx && it != quoted && isKnown(parts[it]) } ?: -1
        if (ai < 0) {
            // "Artist - Song" is the usual order, so another part must recur clearly more to be the artist
            // (a song covered by many singers recurs too).
            val f = parts.mapIndexed { i, p -> if (i == songIdx || i == quoted) -1 else freq[key(p)] ?: 0 }
            val best = f.indices.maxByOrNull { f[it] } ?: 0
            if (f[best] >= 3 && f.count { it == f[best] } == 1 && (best == 0 || f[best] >= 2 * maxOf(1, f[0]))) ai = best
        }
        if (ai < 0) ai = parts.indices.first { it != songIdx && it != quoted }
        val si = when {
            songIdx >= 0 && songIdx != ai -> songIdx
            quoted >= 0 && quoted != ai -> quoted
            else -> parts.indices.first { it != ai }
        }
        return parsed(parts[ai], unquote(parts[si]), parts, clean)
    }

    /** Whether two name keys name the same artist: "nelly" ~ "nelly", "rose and bruno mars" ~ "rose", "kazadzidis stelios" ~ "stelios kazadzidis". */
    private fun nameMatch(a: String, b: String): Boolean {
        val ac = a.replace(" ", ""); val bc = b.replace(" ", "")
        if (ac.isEmpty() || bc.isEmpty()) return false
        if (ac == bc || (bc.length >= 4 && ac.contains(bc)) || (ac.length >= 4 && bc.contains(ac))) return true
        val aw = a.split(' ').filter { it.length >= 3 }.toSet()
        val bw = b.split(' ').filter { it.length >= 3 }.toSet()
        return aw.isNotEmpty() && bw.isNotEmpty() && (aw.containsAll(bw) || bw.containsAll(aw)) && (aw + bw).any { it.length >= 4 }
    }

    /** If [title] starts or ends with the name whose key is [nameKey], returns (name as written, rest). */
    private fun splitByName(title: String, nameKey: String): Pair<String, String>? {
        val words = title.split(SPACES).filter { it.isNotEmpty() }
        val keys = words.map { key(it) }
        val target = nameKey.replace(" ", "")
        for (fromStart in listOf(true, false)) {
            var acc = ""
            for (n in 1 until words.size) {
                val i = if (fromStart) n - 1 else words.size - n
                acc = if (fromStart) acc + keys[i].replace(" ", "") else keys[i].replace(" ", "") + acc
                if (acc.length > target.length) break
                if (acc == target) {
                    val name = if (fromStart) words.take(n) else words.takeLast(n)
                    val rest = if (fromStart) words.drop(n) else words.dropLast(n)
                    val song = rest.joinToString(" ").replace(DANGLING_FEAT, "").trim().trim('-', '–', '—', '|', ':', ',', '.', ' ')
                    return if (song.count { it.isLetterOrDigit() } >= 2) name.joinToString(" ") to song else null
                }
            }
        }
        return null
    }

    /**
     * For each title part, with how many different other parts it appears. An artist appears next to
     * many different songs; a song (even with many uploads) only next to its own artist.
     */
    private fun partFrequencies(titles: List<String>): Map<String, Int> {
        val partners = HashMap<String, MutableSet<String>>()
        for (t in titles) {
            val ks = splitParts(cleanTitle(t)).map { key(it) }.filter { it.isNotEmpty() }.distinct()
            for (k in ks) { val set = partners.getOrPut(k) { HashSet() }; for (o in ks) if (o != k) set += o }
        }
        return partners.mapValues { it.value.size }
    }

    private fun same(a: Parsed, b: Parsed): Boolean {
        if (a.songKey.isEmpty() || b.songKey.isEmpty()) return false
        // Short titles are often shared by different songs ("Yeah!" by Usher and by 50 Cent): then the artists must agree too.
        if (a.songKey == b.songKey) return a.songKey.split(' ').size >= 3 || a.songKey.length >= 15 || a.artistKey.isEmpty() || b.artistKey.isEmpty() ||
            nameMatch(a.artistKey, b.artistKey) || a.parts.any { p -> b.parts.any { nameMatch(it, p) && it != a.songKey } }
        if (a.parts.size >= 2 && a.parts == b.parts) return true
        // "One More Time" vs "One More Time (Radio Edit)", "Grillz" vs "Nelly Grillz"
        val (s, l) = if (a.songKey.length <= b.songKey.length) a.songKey to b.songKey else b.songKey to a.songKey
        if (s.replace(" ", "").length >= 6 && s.length * 2 >= l.length && containsWords(l, s)) return true
        // Title order swapped ("Grillz - Nelly" vs "Nelly - Grillz"): same song if each one's song is in the other's parts.
        return a.songKey in b.parts && b.songKey in a.parts && a.artistKey.isNotEmpty() && (a.artistKey in b.parts || b.artistKey in a.parts)
    }

    // ---------------------------------------------------------------- text helpers

    private val BRACKETS = Regex("""\s*[(\[【{（]([^()\[\]【】{}（）]*)[)\]】}）]""")
    private val DECOR = rx("""\b(official|video|audio|lyrics?|letra|στιχοι|visuali[sz]er|hd|hq|4k|8k|1080p|720p|remaster(ed)?|explicit|clean|dirty|uncensored|censored|m/?v|color\s+coded|subs?|subtitulado|legendado|traduzione|traducida|prod|produced|ft|feat|featuring|from|full\s+song|clip|videoclip|clipe|oficial|officiel|ufficiale|vinyl|tiktok|song|new|single|release|records|music|premiere|out\s+now|\d{4})\b""")
    private val VERSION = rx("""\b(remix|mix|edit|version|extended|acoustic|live|dub|bootleg|rework|vip|instrumental|cover|slowed|sped|nightcore|karaoke|8d)\b""")
    private val TRAILING_DECOR = rx("""(\s*[-–—|:/]?\s*\b(official\s+(music\s+)?(video|audio)(\s+(clip|release))?|official\s+lyric\s+video|lyric\s+video|(color\s+coded\s+)?lyrics?|(w/?|with)\s+lyrics?|legendado|tradu[cç][aã]o|traducida(\s+al)?(\s+espa[nñ]ol)?|(sub(titulado|titulada|s)?\s+)?(al\s+)?espa[nñ]ol|letra|subtitulado|paroles|color\s+coded|with\s+lyrics?|video\s*clip|visuali[sz]er|official|hd|hq|4k|m/?v|audio|explicit|remastered|uncensored|lyrics?\s+video)\b[!.]*)+\s*$""", true)
    private val FEAT = rx("""\s+[(\[]?\s*(ft|feat|featuring)\b\.?\s.*$""", true)
    private val DECOR_PART = rx("""^(official.*|(with\s+)?(color\s+coded\s+)?lyrics?(\s+video)?|letra|hd|hq|4k|audio|video|m/?v|visuali[sz]er|video\s+clip|explicit|clean|dirty|remaster(ed)?|\d{4}|topic|.*official audio release.*)$""", true)

    /** Removes "(Official Video)", "[HD]", "ft. ...", "| Official Audio Release", hashtags, emoji. Keeps version info like "(Radio Edit)". */
    private fun cleanTitle(title: String): String {
        var t = title.replace(HASHTAG, " ").replace(SYMBOLS, " ").replace(INVISIBLE, "").replace(FILE_EXT, " ")
        // bracketed decoration; twice for nested brackets
        repeat(2) {
            t = BRACKETS.replace(t) { m ->
                val inner = lower(m.groupValues[1])
                if (inner.isBlank() || (DECOR.containsMatchIn(inner) && !VERSION.containsMatchIn(inner))) " " else m.value
            }
        }
        // clean each "Artist - Song | Tag" piece on its own, then put them back together
        val pieces = ArrayList<String>()
        val seps = ArrayList<String>()
        var last = 0
        for (m in SEP_SPACED.findAll(t)) { pieces += t.substring(last, m.range.first); seps += m.value; last = m.range.last + 1 }
        pieces += t.substring(last)
        val sb = StringBuilder()
        for ((i, raw) in pieces.withIndex()) {
            // "Artist ft. X - Song": drop the featured artists. In a title with no separator the
            // words after "ft." may be the song ("Yelawolf Ft. Paul Wall Hustle"), so keep them.
            val p = TRAILING_DECOR.replace(if (pieces.size > 1) FEAT.replace(raw, "") else raw, "").trim()
            if (p.isEmpty()) continue
            if (sb.isNotEmpty()) sb.append(seps[i - 1].let { if (it.isBlank()) " - " else it })
            sb.append(p)
        }
        return sb.toString().replace(SPACES, " ").replace(SPACE_PUNCT, "$1").replace(SPACE_CLOSE_QUOTE, "$1").trim().trim('-', '–', '—', '|', ':', ',', ' ')
    }

    private val SEP_SPACED = Regex("""\s+(?:-{1,2}|[–—‒]|\|{1,2}|//)\s+|\s+[-–—]+(?=\p{L})|(?<=[\p{L}\p{N}.!?)])[-–—]+\s+|\s*~+\s*""")
    private val DANGLING_FEAT = rx("""^(ft|feat|featuring|with|x|and|&)\.?\s+|\s+(ft|feat|featuring|with|x|and|&)\.?$""", true)
    private val SPACE_CLOSE_QUOTE = Regex("""\s+(["”’'»])(?=\s|$)""")
    private val SPACE_PUNCT = Regex("""\s+([.,!?])(?=\s|$)""")
    private val FILE_EXT = rx("""\.(avi|mp4|mpg|mpeg|wmv|flv|mkv|mov|mp3|m4a|wav|flac|3gp)\b""", true)
    private val QUOTED = Regex("""^["“”'‘’«»].+["“”'‘’«»]$""")
    private val QUOTED_SONG = Regex("""^(.*?)(?:^|\s)["“«]([^"“”«»]{1,80})["”»](?=\s|$)(.*)$""")
    private val QUOTED_SONG_SINGLE = Regex("""^(.*?)(?:^|\s)['‘]([^'‘’]{1,80})['’](?=\s|$)(.*)$""")
    private val HASHTAG = Regex("""#\S+""")
    private val SYMBOLS = Regex("""[\p{So}\p{Cn}\p{Co}]""")
    private val INVISIBLE = Regex("""[\uFE0F\u200B-\u200D]""")
    private val SPACES = Regex("""\s+""")
    private val MARKS = Regex("""\p{Mn}+""")
    private val APOSTROPHES = Regex("""['’`´]""")
    private val NON_WORD = Regex("""[^\p{L}\p{N}]+""")
    private val REPEATS = Regex("""([a-z])\1+""")
    private val ARTIST_SPLIT = Regex("""\s*(?:,|&|\+|/|\s(?:x|X|and|και|feat\.?|ft\.?|featuring|with|vs\.?)\s)\s*""")

    /** "Artist - Song | Tag" -> [Artist, Song, Tag], dropping parts that are only decoration. */
    private fun splitParts(clean: String): List<String> {
        var parts = clean.split(SEP_SPACED)
        if (parts.size == 1) {
            // "ΣΥΝΝΕΦΙΑΣΜΕΝΗ ΚΥΡΙΑΚΗ-ΣΤΕΛΙΟΣ ΚΑΖΑΝΤΖΙΔΗΣ": split at a bare hyphen with words of 2+ letters on both
            // sides and a multi-word side; never "Jay-Z", "K-Pop", "Wu-Tang". The last such hyphen wins.
            val letters = { x: String -> x.count { it.isLetter() } }
            for (i in clean.indices.reversed()) {
                if (clean[i] != '-' && clean[i] != '–' && clean[i] != '—') continue
                val l = clean.substring(0, i).trim(); val r = clean.substring(i + 1).trim()
                if (letters(l) >= 4 && letters(r) >= 4 && (l.contains(' ') || r.contains(' ')) &&
                    letters(l.substringAfterLast(' ').substringAfterLast('-')) >= 2 && letters(r.substringBefore(' ').substringBefore('-')) >= 2) {
                    parts = listOf(l, r); break
                }
            }
        }
        return parts.map { it.trim().trim('-', '–', '—', '|', ':', ',', ' ') }.filter { it.isNotEmpty() && !DECOR_PART.matches(it) }
    }

    private fun unquote(s: String) = s.trim().trim('"', '“', '”', '\'', '‘', '’', '«', '»').trim()

    /** "Nelly ft. X", "ROSÉ & Bruno Mars", "A x B", "A, B" -> the first artist. */
    private fun firstArtist(a: String): String =
        a.split(ARTIST_SPLIT).firstOrNull()?.trim()?.ifEmpty { null } ?: a.trim()

    private fun cleanChannel(c: String): String = c.trim().removeSuffix(" - Topic").replace(Regex("""(?i)vevo$"""), "")
        .replace(Regex("""(?i)\s*\b(official|oficial)\b\s*"""), " ").trim()

    private fun lower(s: String): String = Normalizer.normalize(s, Normalizer.Form.NFD)
        .replace(MARKS, "").lowercase(Locale.ROOT).replace('ς', 'σ')

    /** Lower case, no accents, '&' -> "and", punctuation -> spaces. */
    private fun normalize(s: String): String = lower(s).replace("&", " and ").replace(APOSTROPHES, "")
        .replace(NON_WORD, " ").trim()

    private val GREEK = mapOf(
        'α' to "a", 'β' to "v", 'γ' to "g", 'δ' to "d", 'ε' to "e", 'ζ' to "z", 'η' to "i", 'θ' to "th", 'ι' to "i",
        'κ' to "k", 'λ' to "l", 'μ' to "m", 'ν' to "n", 'ξ' to "x", 'ο' to "o", 'π' to "p", 'ρ' to "r", 'σ' to "s",
        'τ' to "t", 'υ' to "y", 'φ' to "f", 'χ' to "ch", 'ψ' to "ps", 'ω' to "o",
    )

    /** Greek to Latin plus a few spelling-insensitive rules, so "Συννεφιασμένη" == "Sinnefiasmeni" and "Νταλάρας" == "Dalaras". */
    private fun skeleton(norm: String): String {
        val sb = StringBuilder(norm.length + 8)
        for (ch in norm) sb.append(GREEK[ch] ?: ch)
        var s = sb.toString()
            .replace("mp", "b").replace("nt", "d").replace("gk", "g").replace("ch", "h").replace("kh", "h")
            .replace('x', 'h').replace('y', 'i').replace("ou", "u").replace("ph", "f")
        s = s.replace(REPEATS, "$1")
        return s
    }

    private fun compact(s: String) = key(s).replace(" ", "")

    private fun containsWords(haystack: String, needle: String): Boolean =
        needle.isNotEmpty() && " $haystack ".contains(" $needle ")

    /** Fraction of the words of [needle] found in [haystack]. */
    private fun coverage(needle: String, haystack: String): Double {
        val w = needle.split(' ').filter { it.isNotEmpty() }
        if (w.isEmpty()) return 0.0
        val h = haystack.split(' ').toSet()
        val hc = haystack.replace(" ", "")
        return w.count { it in h || (it.length >= 4 && hc.contains(it)) }.toDouble() / w.size
    }

    private fun runTexts(o: JSONObject?): List<String> {
        val a = o?.optJSONArray("runs") ?: return listOf(o?.optString("simpleText") ?: "")
        return (0 until a.length()).map { a.optJSONObject(it)?.optString("text") ?: "" }
    }

    private fun runs(o: JSONObject?): String = runTexts(o).joinToString("")

    /** Finds every object stored under [key], depth first, in document order. Uses keys() so it works with Android's org.json. */
    private fun collect(v: Any?, key: String, out: MutableList<JSONObject>) {
        when (v) {
            is JSONObject -> {
                val it = v.keys()
                while (it.hasNext()) {
                    val k = it.next()
                    val x = v.opt(k)
                    if (k == key && x is JSONObject) out += x else collect(x, key, out)
                }
            }
            is JSONArray -> for (i in 0 until v.length()) collect(v.opt(i), key, out)
        }
    }

    private fun parseDuration(s: String): Long {
        if (s.isBlank()) return -1
        var total = 0L
        for (p in s.trim().split(':')) total = total * 60 + (p.trim().toLongOrNull() ?: return -1)
        return total
    }

    @Volatile private var ytmClientVersion: String? = null
    private fun ytmVersion(): String = ytmClientVersion ?: synchronized(this) {
        ytmClientVersion ?: (runCatching { YoutubeParsingHelper.getYoutubeMusicClientVersion() }.getOrNull()
            ?.takeIf { it.isNotBlank() } ?: "1.20251110.01.00").also { ytmClientVersion = it }
    }

    private fun elapsedMs(t0: Long) = (System.nanoTime() - t0) / 1_000_000
    private fun trace(s: String) { log?.invoke(s) }
}
