package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.NextTrack
import com.mixdeck.engine.NowPlaying
import com.mixdeck.engine.Suggestion
import com.mixdeck.engine.Twists
import java.util.concurrent.CancellationException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.random.Random

/**
 * What the "Suggested" tab shows, the same on the phone and the computer.
 *
 * Mainly songs from YouTube that would fit after [seed]: as soon as it [start]s, it asks YouTube
 * for songs like the playing one plus a few "twists" (songs from another style that still mix in,
 * see [Twists]), shows them at once as rows being looked at, then takes a quick look at each
 * ([QuickLook]: the first ~80 s of its audio, never saved as a song) a few at a time and re-ranks
 * them as the results arrive. [moreLikeThis] and [findTwists] add more.
 *
 * Below them, the songs already on this device ranked the same way, with the slow job behind
 * them: checking songs that have no key yet (the ones that could fit first).
 *
 * Work runs on background threads. [onChange] gets a fresh [State] (on one of them, one call at a
 * time) every time something changes: post it to the UI thread and redraw from it.
 */
class NextSongs(
    private val store: TrackStore,
    private val suggester: Suggester,
    /** The song the suggestions follow (the one playing), or null when both decks are empty. */
    seed: Track?,
    /** That deck's tempo change as a fraction (no key lock, so it moves the key too). */
    private val seedPitch: Double,
    /** Songs on the decks now: never suggested. */
    private val onDecks: Set<String>,
    /** A song already waiting, unplayed, on the target deck: rated on its own ("On deck B now"). */
    waiting: Track?,
    direction: Direction,
    /** Quick looks at YouTube songs, or null for songs on the device only. */
    private val quick: QuickLook? = null,
    private val finder: QuickFinder = QuickFinder.YouTube,
    private val random: Random = Random.Default,
    private val onChange: (State) -> Unit,
) {
    class Progress(val done: Int, val total: Int, val title: String)

    data class State(
        val direction: Direction,
        /** YouTube songs: looked at (best first), then being looked at, then not looked at. */
        val youtube: List<QuickBoard.Row> = emptyList(),
        /** Songs on this device, best first. */
        val list: List<Suggestion> = emptyList(),
        /** How well the song already on the target deck fits, if there is one. */
        val waiting: Suggestion? = null,
        /** "Checking your songs… 3 of 12", or null. */
        val checking: Progress? = null,
        /** Looking at YouTube songs: how many of this round are done, or null. */
        val listening: Progress? = null,
        /** What the YouTube search is doing ("Asking YouTube…"), or null. */
        val finding: String? = null,
        /** The last thing that happened, e.g. "Checked 15 songs on YouTube." or an error. */
        val note: String? = null,
        /** How many other songs are on the device at all (for the empty state). */
        val librarySize: Int = 0,
        /** YouTube suggestions are on (a [QuickLook] was given). */
        val youtubeOn: Boolean = false,
    ) {
        val busy get() = checking != null || listening != null || finding != null
    }

    private val lock = Any()
    private val worker = Executors.newSingleThreadExecutor { r -> Thread(r, "next songs").apply { isDaemon = true } }
    /** YouTube searches, one at a time. */
    private val searcher = Executors.newSingleThreadExecutor { r -> Thread(r, "next songs search").apply { isDaemon = true } }
    /** Re-ranking for a new direction (quick, but not for the UI thread). */
    private val ranker = Executors.newSingleThreadExecutor { r -> Thread(r, "next songs rank").apply { isDaemon = true } }
    /** Quick looks, [QuickLook.parallel] at once, at low priority (the decks play meanwhile). */
    private val lookers: ExecutorService? = quick?.let {
        Executors.newFixedThreadPool(it.parallel) { r -> Thread(r, "quick look").apply { isDaemon = true; priority = Thread.MIN_PRIORITY } }
    }
    /** Counts Stop presses: a job stops when this differs from the value it started with. */
    @Volatile private var stops = 0
    @Volatile private var closed = false
    /** The chosen direction. Set at once, so the very next ranking (even mid-check) uses it. */
    @Volatile private var direction: Direction = direction
    @Volatile private var searching = false
    // Guarded by [lock]:
    private var seed: Track? = seed
    private var waiting: Track? = waiting
    private var tracks: List<Track> = emptyList()
    private var recent: Set<String> = emptySet()
    private val board = QuickBoard()
    private var looking = 0
    /** "Like this" songs asked for so far ("More like this" asks for the next ones). */
    private var likeAsked = 0
    /** Styles already searched for twists, so the next press tries others. */
    private val triedStyles = HashSet<String>()
    @Volatile var state = State(direction, youtubeOn = quick != null); private set

    val seedTrack: Track? get() = synchronized(lock) { seed }

    /** The playing song's key as you hear it ("8A", "3A↑", "~8A"), for the tab's header. */
    fun seedKeyLabel(): String? {
        val sd = seedTrack ?: return null
        val k = sd.key ?: return null
        if (sd.keyConfidence < 0.15f) return null
        val st = MusicalKey.semitonesForSpeed(1 + seedPitch)
        val n = Math.round(st).toInt()
        return (if (MusicalKey.wholeSemitones(st) == null) "~" else "") + k.transpose(n).camelot +
            when { n > 0 -> "↑"; n < 0 -> "↓"; else -> "" }
    }

    /** Asks YouTube for suggestions, ranks what's on the device, then checks the songs that still need a key. */
    fun start() {
        if (quick != null && seedTrack != null) search(LIKE_FIRST, TWISTS_FIRST, first = true)
        worker.execute {
            val all = store.all()
            val rec = store.recentlyPlayed()
            synchronized(lock) { tracks = all; recent = rec }
            update { it }
            checkLibrary()
        }
    }

    fun setDirection(d: Direction) {
        direction = d
        ranker.execute { update { it } }
    }

    /** "More like this": another batch of YouTube songs like the playing one. */
    fun moreLikeThis() = search(LIKE_MORE, 0, first = false)

    /** "Find twists": a few songs from other styles (others than last time) that might still mix in. */
    fun findTwists() = search(0, TWISTS_MORE, first = false)

    /** Stops checking songs on the device (after the one being checked) and looking at YouTube songs (at once). */
    fun stop() {
        stops++
        val n = synchronized(lock) { board.stopWaiting() }
        if (n > 0 || state.listening != null) ranker.execute { update { it.copy(note = "Stopped.") } }
    }

    /** Call when the screen closes. */
    fun close() {
        closed = true
        stop()
        worker.shutdown()
        searcher.shutdownNow()
        ranker.shutdown()
        lookers?.shutdownNow()
    }

    // ------------------------------------------------------------------ state

    /** Changes the state (under the lock, so updates from different threads never undo each other) and reports it. */
    private fun update(f: (State) -> State) = synchronized(lock) {
        val s = rank(f(state))
        state = s
        if (!closed) onChange(s)
    }

    /** Ranks everything for the current seed and direction. Call holding [lock]. */
    private fun rank(base: State): State {
        val dir = direction
        val sd = seed ?: return base.copy(direction = dir, list = emptyList(), waiting = null, librarySize = tracks.size)
        val now = NowPlaying(sd.profile(), seedPitch)
        val exclude = onDecks + sd.id
        val list = NextTrack.rank(now, tracks.filter { it.analyzed }.map { it.profile() }, dir, recent + exclude, limit = MAX_SHOWN)
        val w = waiting?.takeIf { it.analyzed }?.let { NextTrack.score(now, it.profile(), dir) }
        val yt = board.rows(now, dir, sd.bpm * (1 + seedPitch))
        val listening = if (board.checking) Progress(board.roundDone, board.roundTotal, "") else null
        return base.copy(direction = dir, list = list, waiting = w, youtube = yt, listening = listening,
            librarySize = tracks.count { it.id !in exclude })
    }

    // ------------------------------------------------------------------ YouTube

    /**
     * Asks YouTube for [like] more songs like the seed and [twists] twists, puts them on the board
     * and starts looking at them. One search at a time; a press while one runs is ignored.
     */
    private fun search(like: Int, twists: Int, first: Boolean) {
        val q = quick ?: return
        if (closed || seedTrack == null) return
        synchronized(lock) { if (searching) return; searching = true }
        val asked = stops
        val cancelled = { closed || stops != asked }
        val sd0 = seedTrack!!
        searcher.execute {
            var note: String? = null
            try {
                update { it.copy(finding = if (like == 0) "Looking for twists…" else "Asking YouTube for songs like ${sd0.title}…", note = null) }
                val sd = seedTrack ?: sd0 // the check may have given it a key meanwhile
                val skip = skipIds(sd)
                val likes = if (like > 0) {
                    // YouTube's list is the same each time, best first: ask for a longer one and take the songs not shown yet.
                    val (shown, want) = synchronized(lock) { board.ids.toSet() to likeAsked + like + LIKE_SPARE }
                    val got = finder.likeThis(sd, want)
                    synchronized(lock) { likeAsked += like }
                    got.filter { it.id !in skip && it.id !in shown && !store.has("yt_" + it.id) }.take(like).map { QuickBoard.Find(it) }
                } else emptyList()
                if (cancelled()) return@execute
                // "Like this" songs show (and start being looked at) before the twist search.
                val nLike = addFinds(q, likes, emptyList(), cancelled)
                // With "like this" songs found, a failed twist search just means no twists this time.
                val tw = if (twists == 0) emptyList()
                    else if (nLike > 0) runCatching { findTwistsFor(sd, skip + likes.map { it.r.id }, twists) }.getOrDefault(emptyList())
                    else findTwistsFor(sd, skip + likes.map { it.r.id }, twists)
                if (cancelled()) return@execute
                val nTw = addFinds(q, emptyList(), tw, cancelled)
                note = when {
                    nLike + nTw > 0 -> null
                    twists > 0 && like == 0 && !(sd.bpm > 0) -> "Twists match the playing song's tempo, but it has no steady beat."
                    twists > 0 && like == 0 -> "No more twists to try for this tempo. Try again later."
                    first -> "YouTube had no songs like this one."
                    else -> "No more songs like this one."
                }
            } catch (e: Throwable) {
                if (!cancelled()) note = "Couldn't ask YouTube: ${Problems.explain(e)}"
            } finally {
                synchronized(lock) { searching = false }
                if (!closed) update { it.copy(finding = null, note = note ?: it.note) }
            }
        }
    }

    /** YouTube videos never suggested: the seed, songs on the decks, played lately or on the device (they're in the list below). */
    private fun skipIds(sd: Track): Set<String> {
        val ids = HashSet<String>()
        for (id in onDecks + sd.id + store.recentlyPlayed()) if (id.startsWith("yt_")) ids += id.removePrefix("yt_")
        YouTube.videoId(sd.source)?.let { ids += it }
        return ids
    }

    private fun findTwistsFor(sd: Track, skip: Set<String>, max: Int): List<QuickBoard.Find> {
        if (!(sd.bpm > 0)) return emptyList()
        val playingBpm = sd.bpm * (1 + seedPitch)
        val own = Twists.sceneOf("${sd.title} ${sd.artist}")
        val tried = synchronized(lock) { triedStyles.toSet() }
        var plans = Twists.plan(playingBpm, sd.energy, own + tried, count = 4, random = random)
        if (plans.size < 2) plans = Twists.plan(playingBpm, sd.energy, own, count = 4, random = random)
        if (plans.isEmpty()) return emptyList()
        synchronized(lock) { triedStyles += plans.map { it.bucket.id } }
        return finder.twists(sd, plans, skip, random).map { QuickBoard.Find(it.r, it.bucket) }.take(max)
    }

    /**
     * Puts songs on the board: those looked at lately straight in (from the cache), the rest as
     * rows being looked at. Starts the lookers. Returns how many were added.
     */
    private fun addFinds(q: QuickLook, like: List<QuickBoard.Find>, twists: List<QuickBoard.Find>, cancelled: () -> Boolean): Int {
        if (cancelled()) return 0
        val batch = QuickBoard.interleave(like, twists)
        val onDevice = batch.filter { store.has("yt_" + it.r.id) }.map { it.r.id }.toSet()
        var n = 0
        synchronized(lock) {
            val fresh = batch.filter { it.r.id !in onDevice && it.r.id !in board.ids }
            val (known, toLook) = fresh.partition { q.cached(it.r.id) != null }
            for (f in known) if (board.addDone(f, q.cached(f.r.id) ?: continue)) n++
            n += board.add(toLook)
        }
        update { it }
        pump(q)
        return n
    }

    /** Starts lookers until [QuickLook.parallel] are at work or nothing waits. */
    private fun pump(q: QuickLook) {
        val pool = lookers ?: return
        synchronized(lock) {
            while (looking < q.parallel && !closed) {
                looking++
                try { pool.execute { lookLoop(q) } } catch (e: java.util.concurrent.RejectedExecutionException) { looking--; break }
            }
        }
    }

    /** One looker: takes the next waiting song until none are left. */
    private fun lookLoop(q: QuickLook) {
        while (true) {
            val (r, asked) = synchronized(lock) {
                val next = if (closed) null else board.next()
                if (next == null) { looking--; null } else next to stops
            } ?: break
            val cancelled = { closed || stops != asked || Thread.currentThread().isInterrupted }
            val result = runCatching { q.analyse(r, cancelled) }
            if (closed) return
            val doneNow = synchronized(lock) {
                result.fold({ board.done(r.id, it) }, { board.failed(r.id) })
                !board.checking
            }
            update { s ->
                if (!doneNow) s
                else s.copy(note = if (stops != asked) "Stopped." else roundNote(result.exceptionOrNull()))
            }
        }
    }

    /** What the round of looks came to, for the status line. Call holding [lock] (via [update]). */
    private fun roundNote(last: Throwable?): String {
        val ok = board.roundDone - board.roundFailed
        return when {
            board.roundTotal > 0 && ok <= 0 -> "Couldn't listen to these songs" + (last?.let { " (${Problems.explain(it)})" } ?: "") +
                ". You can still load them."
            else -> "Listened to $ok song${if (ok == 1) "" else "s"} on YouTube." +
                (if (board.roundFailed > 0) " ${board.roundFailed} couldn't be heard." else "") +
                if (board.misfits > 0) " ${board.misfits} twist${if (board.misfits == 1) "" else "s"} didn't fit." else ""
        }
    }

    // ------------------------------------------------------------------ songs on the device

    /**
     * Gives songs a key and energy, most useful first: the playing song, the waiting song, songs
     * never analysed, then songs whose tempo is close enough to sync, closest first. Songs that
     * would need more than [CHECK_TEMPO] tempo change can't rank well anyway, so they're skipped.
     */
    private fun checkLibrary() {
        val (sd, wt, all) = synchronized(lock) { Triple(seed, waiting, tracks) }
        if (sd == null) return
        val playingBpm = sd.bpm * (1 + seedPitch)
        val queue = buildList {
            if (!sd.hasFeatures) add(sd)
            wt?.let { if (!it.hasFeatures) add(it) }
            val rest = all.filter { !it.hasFeatures && it.id != sd.id && it.id != wt?.id && it.id !in onDecks && it.id !in recent }
            addAll(rest.filter { !it.analyzed })
            addAll(rest.filter { it.analyzed && tempoChange(playingBpm, it.bpm) <= CHECK_TEMPO }
                .sortedBy { tempoChange(playingBpm, it.bpm) })
        }
        if (queue.isEmpty()) return
        val asked = stops
        for ((n, t) in queue.withIndex()) {
            if (stops != asked || closed) break
            update { it.copy(checking = Progress(n, queue.size, t.title)) }
            // Closing the screen (e.g. after picking a song) drops the song being checked at once,
            // so it doesn't decode alongside the deck load. Stop finishes the current song first.
            val updated = runCatching {
                suggester.ensureFeatures(t) { if (closed) throw CancellationException("closed") }
            }.getOrNull() ?: continue
            synchronized(lock) {
                when (t.id) {
                    sd.id -> seed = updated
                    wt?.id -> waiting = updated
                    else -> tracks = tracks.map { if (it.id == t.id) updated else it }
                }
            }
            update { it }
        }
        val stopped = stops != asked
        update { it.copy(checking = null, note = if (stopped) "Stopped. Songs not checked yet show \"key ?\"." else it.note) }
    }

    companion object {
        const val MAX_SHOWN = 30
        /** YouTube songs looked at when the tab opens: "like this" songs … */
        const val LIKE_FIRST = 12
        /** … and twists. */
        const val TWISTS_FIRST = 3
        /** Songs one "More like this" adds. */
        const val LIKE_MORE = 12
        /** Asked for beyond that, for songs left out (on the device, played lately). */
        private const val LIKE_SPARE = 6
        /** Twists one "Find twists" tries. */
        const val TWISTS_MORE = 5
        /** Songs needing more tempo change than this (after half/double time) aren't checked. */
        const val CHECK_TEMPO = 0.12

        /** About how much data one batch of quick looks uses, in MB (for the note on the phone). */
        val BATCH_MB get() = ((LIKE_FIRST + TWISTS_FIRST) * QuickPiece.TYPICAL_BYTES / 1_000_000.0).let { Math.round(it / 5.0) * 5 }

        /** The tempo change SYNC would need, after choosing half or double time like Deck.syncTo. */
        fun tempoChange(playingBpm: Double, bpm: Double): Double {
            if (playingBpm <= 0 || bpm <= 0) return 0.0
            var target = playingBpm
            while (target / bpm > 1.5) target /= 2
            while (target / bpm < 0.67) target *= 2
            return abs(target / bpm - 1)
        }
    }
}
