package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.NextRank
import com.mixdeck.engine.NextTrack
import com.mixdeck.engine.NowPlaying
import com.mixdeck.engine.Twists
import java.util.Locale
import java.util.concurrent.CancellationException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.random.Random

/**
 * What the "Suggested" tab shows, the same on the phone and the computer.
 *
 * Mainly songs from YouTube that would fit after [seed]: as soon as it [start]s, it asks YouTube
 * for songs that go with the playing one plus a few "twists" (songs from another style that still
 * mix in, see [Twists]), shows them at once, best first by what's known about them already, then
 * takes a quick look at each ([QuickLook]: a piece of its audio, never saved as a song) a few at a
 * time and re-ranks them as the results arrive. [moreLikeThis] and [findTwists] add more.
 *
 * Below them, the songs already on this device ranked the same way, with the slow job behind
 * them: checking songs that have no key yet (the ones that could fit first). One of them may go
 * above everything: the one the user has mixed after the playing song before. Only one, so that
 * YouTube's songs stay in sight on a phone.
 *
 * Everything is ranked by [NextRank]: how it mixes, whether people play the two together, the songs
 * played before ([SetSoFar], asked about after the first rows show), the years, and the user's
 * [Taste], which learns from [picked] and [notForMe].
 *
 * With [background] it only gets things ready ([ReadyAhead]): the same songs are found and looked at
 * into the same caches, one at a time, and the next visit to the tab starts with them. With [auto]
 * nobody looks at the list: Auto DJ picks from it ([AutoPicker]) once it's [State.settled].
 *
 * Work runs on background threads. [onChange] gets a fresh [State] (on one of them, one call at a
 * time) every time something changes: post it to the UI thread and redraw from it.
 */
class NextSongs(
    private val store: TrackStore,
    private val suggester: Suggester,
    /** The song the suggestions follow (the one playing), or null when both decks are empty. */
    seed: Track?,
    /** That deck's tempo change as a fraction. */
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
    /** That deck's key lock (a tempo change leaves the key alone) and how many semitones it has moved the song's key. */
    private val keyLock: Boolean = false,
    private val keyShift: Int = 0,
    private val taste: Taste = store.taste,
    private val background: Boolean = false,
    /** Asked before each piece of [background] work: false ends it (the music stopped, the phone left Wi-Fi). */
    private val goOn: () -> Boolean = { true },
    private val clock: () -> Long = System::currentTimeMillis,
    /** For Auto DJ: what's shown says nothing about the user's taste, and songs on the device are only checked when YouTube has none. */
    private val auto: Boolean = false,
    /** How many songs to begin with, or null for the usual number. */
    private val batch: Batch? = null,
    private val onChange: (State) -> Unit,
) {
    class Progress(val done: Int, val total: Int, val title: String)

    data class State(
        val direction: Direction,
        /** YouTube songs, best first: looked at, being looked at (their place goes by what's known already) and not looked at. */
        val youtube: List<QuickBoard.Row> = emptyList(),
        /** Songs on this device, best first, without [again]. */
        val list: List<Ranked> = emptyList(),
        /** The song on this device that the user has mixed after the playing one before and let play (the best such): it goes on top. */
        val again: Ranked? = null,
        /** How well the song already on the target deck fits, if there is one. */
        val waiting: Ranked? = null,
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
        /** The song just marked "Not for me": [undoNotForMe] brings it back. */
        val hidden: String? = null,
        /** The first complete list: YouTube has answered (or can't), its songs were listened to, and the ones on the device are in. */
        val settled: Boolean = false,
        /** YouTube couldn't be asked and there are no songs from it: it may well answer the next time. */
        val failed: Boolean = false,
        /** The song the suggestions follow, and its key as you hear it ("8A", "3A↑", "~8A") or null, for the tab's header and rows. */
        val seed: Track? = null,
        val seedKey: String? = null,
    ) {
        val busy get() = checking != null || listening != null || finding != null
    }

    private val lock = Any()
    private fun thread(name: String, r: Runnable) = Thread(r, name).apply { isDaemon = true; if (background) priority = Thread.MIN_PRIORITY }
    private val worker = Executors.newSingleThreadExecutor { r -> thread("next songs", r) }
    /** YouTube searches, one at a time. */
    private val searcher = Executors.newSingleThreadExecutor { r -> thread("next songs search", r) }
    /** Re-ranking for a new direction (quick, but not for the UI thread). */
    private val ranker = Executors.newSingleThreadExecutor { r -> thread("next songs rank", r) }
    private val parallel = if (background) 1 else quick?.parallel ?: 1
    /** Quick looks, [parallel] at once, at low priority (the decks play meanwhile). */
    private val lookers: ExecutorService? = quick?.let {
        Executors.newFixedThreadPool(parallel) { r -> Thread(r, "quick look").apply { isDaemon = true; priority = Thread.MIN_PRIORITY } }
    }
    /** Counts Stop presses: a job stops when this differs from the value it started with. */
    @Volatile private var stops = 0
    @Volatile private var closed = false
    /** The chosen direction. Set at once, so the very next ranking (even mid-check) uses it. */
    @Volatile private var direction: Direction = direction
    @Volatile private var searching = false

    /** The songs on the device, read once (off the UI thread), and the ones played lately. */
    private val library: List<Track> by lazy { store.all() }
    private val recent: Set<String> by lazy { store.recentlyPlayed(now = clock()) }
    /** When the songs were played last, for a set that has to play some again. */
    private val lastPlayed: Map<String, Long> by lazy { store.history().toMap() }

    // Guarded by [lock]:
    private var seed: Track? = seed
    private var waiting: Track? = waiting
    private var tracks: List<Track> = emptyList()
    private val traits = HashMap<String, Taste.Traits>()
    private val board = QuickBoard()
    private var looking = 0
    /** YouTube has answered or failed to (or isn't asked), and the songs on the device have been read. */
    private var youtubeIn = quick == null
    private var read = false
    /** Styles already searched for twists, so the next press tries others. */
    private val triedStyles = HashSet<String>()
    /** Twists found but not tried yet, how many more may be tried, and until how many on the board fit. */
    private val spareTwists = ArrayDeque<QuickBoard.Find>()
    private var twistTries = 0
    private var twistsWanted = 0
    private var lastHidden: Taste.Traits? = null
    private var shownAt = 0L
    /** The user took or refused one of the suggestions: then the others were seen for a reason. */
    private var answered = false
    @Volatile var state = State(direction, youtubeOn = quick != null, seed = seed, seedKey = seed?.let(::keyLabel)); private set

    /** What's known about this point of the set. Reads files: not from the UI thread. */
    private val moment: NextMoment? by lazy {
        seed?.let { sd -> NextMoment(sd, taste, SetSoFar.before(store.history(), sd.id, clock()).take(SetSoFar.ARTISTS_BACK).mapNotNull(store::get)) }
    }

    private val seedTrack: Track? get() = synchronized(lock) { seed }

    private fun now(sd: Track) = NowPlaying(sd.profile(), seedPitch, keyLock, keyShift)

    /** See [State.seedKey]. */
    private fun keyLabel(sd: Track): String? {
        val k = sd.key ?: return null
        if (sd.keyConfidence < 0.15f) return null
        val st = if (keyLock) keyShift.toDouble() else MusicalKey.semitonesForSpeed(1 + seedPitch)
        val n = Math.round(st).toInt()
        return (if (MusicalKey.wholeSemitones(st) == null) "~" else "") + k.transpose(n).camelot +
            when { n > 0 -> "↑"; n < 0 -> "↓"; else -> "" }
    }

    /** Asks YouTube for suggestions, ranks what's on the device, then checks the songs that still need a key. */
    fun start() {
        val b = batch ?: if (background) Batch(LIKE_AHEAD, TWISTS_AHEAD) else Batch(LIKE_FIRST, TWISTS_FIRST)
        if (quick != null && seedTrack != null) search(b.like, b.twists, first = true)
        if (background) return
        worker.execute {
            val all = library
            synchronized(lock) { tracks = all; read = true }
            update { it }
            if (!auto || quick == null) checkLibrary()
        }
    }

    fun setDirection(d: Direction) {
        direction = d
        ranker.execute { update { it } }
    }

    /** "More like this": another batch of YouTube songs that go with the playing one. */
    fun moreLikeThis() = search(LIKE_MORE, null, first = false)

    /** "Find twists": a few songs from other styles (others than last time) that still mix in. */
    fun findTwists() = search(0, TWISTS_MORE, first = false)

    /** Stops checking songs on the device (after the one being checked) and looking at YouTube songs (at once). */
    fun stop() {
        // Together, so no looker can take one more song in between.
        val n = synchronized(lock) { stops++; twistTries = 0; board.stopWaiting() }
        if (n > 0 || state.listening != null) ranker.execute { update { it.copy(note = "Stopped.") } }
    }

    /**
     * Call when the screen closes. Suggestions the user had a look at without taking any count a
     * little less from now on. In the [background] the song being looked at is finished first: the
     * screen that's opening is likely to want it.
     */
    fun close() {
        if (!background && !auto) synchronized(lock) {
            if (!answered && shownAt > 0 && clock() - shownAt >= SEEN_MS) {
                answered = true
                taste.shown(state.youtube.take(SEEN_ROWS).mapNotNull { board.find(it.r.id)?.traits })
            }
        }
        closed = true
        stop()
        worker.shutdown()
        ranker.shutdown()
        if (background) { searcher.shutdown(); lookers?.shutdown() } else { searcher.shutdownNow(); lookers?.shutdownNow() }
    }

    // ------------------------------------------------------------------ what the user thinks

    /** A suggestion was taken ([id]: the video id of a YouTube song, else the song's id): teaches the user's taste. */
    fun picked(id: String) {
        synchronized(lock) {
            answered = true
            val yt = state.youtube.map { it.r.id to it.s }
            val rows = if (yt.any { it.first == id }) yt else (listOfNotNull(state.again) + state.list).map { it.track.id to it.s }
            val i = rows.indexOfFirst { it.first == id }
            fun traits(k: Int) = rows.getOrNull(k)?.let { (x, s) -> traitsOf(x)?.mixing(s) }
            val t = if (i >= 0) traits(i) ?: return else traitsOf(id) ?: return
            taste.picked(t, passedOver = (0 until i).mapNotNull(::traits), nearby = (i + 1..i + 2).filter { i >= 0 }.mapNotNull(::traits))
        }
    }

    /** "Not for me": the song is never suggested again and songs like it count a little less. [undoNotForMe] takes it back. */
    fun notForMe(id: String) {
        val t = synchronized(lock) {
            answered = true
            val s = state.youtube.firstOrNull { it.r.id == id }?.s ?: (listOfNotNull(state.again) + state.list).firstOrNull { it.track.id == id }?.s
            traitsOf(id)?.mixing(s)?.also { lastHidden = it }
        } ?: return
        taste.notForMe(t)
        val title = synchronized(lock) { board.find(id)?.r?.title ?: tracks.firstOrNull { it.id == id }?.title } ?: ""
        ranker.execute { update { it.copy(hidden = NextMoment.short(title, 24)) } }
    }

    fun undoNotForMe() {
        val t = synchronized(lock) { lastHidden.also { lastHidden = null } } ?: return
        taste.undoNotForMe(t)
        ranker.execute { update { it.copy(hidden = null) } }
    }

    /** Call holding [lock]. */
    private fun traitsOf(id: String): Taste.Traits? = board.find(id)?.traits ?: tracks.firstOrNull { it.id == id }?.let(::traits)
    private fun traits(t: Track): Taste.Traits = traits.getOrPut(t.id) { Taste.Traits.of(t) }

    // ------------------------------------------------------------------ state

    /** Changes the state (under the lock, so updates from different threads never undo each other) and reports it. */
    private fun update(f: (State) -> State) {
        if (background) return
        moment // reads files the first time: not under the lock
        recent
        if (auto) lastPlayed
        synchronized(lock) {
            val s = rank(f(state))
            state = s
            if (shownAt == 0L && s.youtube.isNotEmpty()) shownAt = clock()
            if (!closed) onChange(s)
        }
    }

    /** Ranks everything for the current seed and direction. Call holding [lock]. */
    private fun rank(base: State): State {
        val dir = direction
        val sd = seed
        val m = moment
        if (sd == null || m == null) return base.copy(direction = dir, list = emptyList(), again = null, waiting = null, librarySize = tracks.size)
        val now = now(sd)
        val exclude = onDecks + sd.id
        fun rated(t: Track): Ranked {
            val s = NextTrack.score(now, t.profile(), dir)
            val e = m.evidence(traits(t), null, s, dir)
            return Ranked(s, NextRank.rate(s, e, m.title, dir), e.mixedBefore >= NextRank.MIXED)
        }
        val played = played()
        val free = tracks.filter { it.analyzed && it.id !in exclude && !taste.isHidden(traits(it).name) }
        val best = free.filter { it.id !in recent && traits(it).name !in played }
            // Auto DJ, with every song on the device played already: the ones from longest ago come round again.
            .ifEmpty { if (auto) free.sortedBy { lastPlayed[it.id] ?: 0L }.take((free.size + 1) / 2) else emptyList() }
            .map(::rated)
            .sortedWith(compareByDescending<Ranked> { it.score }
                .thenBy { if (it.track.bpm > 0 && sd.bpm > 0) abs(it.s.pitchToSync) else 1.0 }
                .thenBy { it.track.title.lowercase(Locale.ROOT) }.thenBy { it.track.id })
        // The same song saved twice: only the better copy.
        val seen = Names()
        val list = best.asSequence().filter { traits[it.track.id]!!.name.let { n -> (n !in seen).also { new -> if (new) seen += n } } }.take(2 * MAX_SHOWN).toList()
            .let { l -> NextRank.order(l, { it.rated }, { traits[it.track.id]!!.name.artist }, { false }) }
        val again = list.firstOrNull { it.mixedBefore && it.rated.stars >= AGAIN_STARS }
        val yt = board.rows(now, dir, sd.bpm * (1 + seedPitch), m.title, hidden = { taste.isHidden(it.traits.name) }) { f, s, twist ->
            m.evidence(f.traits, f.found, s, dir, twist)
        }
        val listening = if (board.checking) Progress(board.roundDone, board.roundTotal, "") else null
        return base.copy(direction = dir, list = list.filter { it !== again }.take(MAX_SHOWN), again = again, waiting = waiting?.takeIf { it.analyzed }?.let(::rated), youtube = yt, listening = listening,
            librarySize = tracks.count { it.id !in exclude }, settled = youtubeIn && read && listening == null, seed = sd, seedKey = keyLabel(sd))
    }

    /** Songs by name, whatever the upload. */
    private class Names {
        private val byTitle = HashMap<String, MutableList<SongName>>()
        operator fun plusAssign(n: SongName) { byTitle.getOrPut(n.title) { ArrayList(1) } += n }
        operator fun contains(n: SongName) = byTitle[n.title]?.any { it.same(n) } == true
    }

    private var playedNames: Pair<List<Track>, Names>? = null

    /** Names of the songs played lately or on the decks: another upload of one isn't a suggestion. Call holding [lock]. */
    private fun played(): Names {
        playedNames?.let { (from, n) -> if (from === tracks) return n }
        val out = Names()
        for (t in tracks) if (t.id in recent || t.id in onDecks || t.id == seed?.id) out += traits(t).name
        playedNames = tracks to out
        return out
    }

    // ------------------------------------------------------------------ YouTube

    /** Twists to look for: songs are listened to until [fit] of them mix in, or [tries] were heard. */
    class TwistGoal(val fit: Int, val tries: Int)

    /** What to begin with: [like] songs like the playing one and [twists]. */
    class Batch(val like: Int, val twists: TwistGoal?)

    /**
     * Asks YouTube for [like] more songs that go with the seed and for [twists], puts them on the
     * board and starts looking at them. One search at a time; a press while one runs is ignored.
     */
    private fun search(like: Int, twists: TwistGoal?, first: Boolean) {
        val q = quick ?: return
        val sd0 = seedTrack ?: return
        if (closed) return
        val looking = if (like == 0) "Looking for twists…" else "Asking YouTube for songs like ${sd0.title}…"
        synchronized(lock) {
            if (searching) return
            searching = true
            // At once: whatever reports first (the songs on the device may) says that more is coming.
            if (!background) state = state.copy(finding = looking, note = null)
        }
        val asked = stops
        val cancelled = { closed || stops != asked || (background && !goOn()) }
        searcher.execute {
            var note: String? = null
            var failed = false
            try {
                update { it.copy(finding = looking, note = null) }
                val sd = seedTrack ?: sd0 // the check may have given it a key meanwhile
                val m = moment ?: return@execute
                var nLike = 0
                if (like > 0) {
                    // YouTube's answer is kept, so another batch just takes the next best songs from it.
                    val c = finder.companions(sd)
                    val index = NextMoment.Index.of(c)
                    synchronized(lock) { if (index != null) m.with = index }
                    if (cancelled()) return@execute
                    learnEarlier(m, ask = false, cancelled) // what's known already
                    // These show (and start being looked at) before anything else is asked.
                    nLike = addFinds(q, best(m, c.songs, like), cancelled)
                    if (cancelled()) return@execute
                    if (learnEarlier(m, ask = true, cancelled)) update { it }
                }
                // With songs found, a failed twist search just means no twists this time.
                val tw = when {
                    twists == null || cancelled() -> emptyList()
                    nLike > 0 -> runCatching { findTwistsFor(sd, first) }.getOrDefault(emptyList())
                    else -> findTwistsFor(sd, first)
                }
                if (cancelled()) return@execute
                val nTw = if (twists == null) 0 else addTwists(q, sd, tw, twists, cancelled)
                note = when {
                    nLike + nTw > 0 -> null
                    twists != null && like == 0 && !(sd.bpm > 0) -> "Twists match the playing song's tempo, but it has no steady beat."
                    twists != null && like == 0 -> "No more twists to try for this tempo. Try again later."
                    first -> "YouTube had no songs like this one."
                    else -> "No more songs like this one."
                }
            } catch (e: Throwable) {
                if (!cancelled()) { note = "Couldn't ask YouTube: ${Problems.explain(e)}"; failed = true }
            } finally {
                val none = synchronized(lock) { searching = false; youtubeIn = true; board.ids.isEmpty() }
                if (!closed) update { it.copy(finding = null, note = note ?: it.note, failed = failed && none) }
                // Nothing from YouTube: then the songs on the device are worth checking for Auto DJ, too.
                if (auto && none && !closed) runCatching { worker.execute { checkLibrary() } }
            }
        }
    }

    /**
     * The [n] likeliest of [songs] that aren't on the board yet, best first by all that's known before
     * listening. Left out: songs played lately, on the decks or on the device (they're in the list
     * below), and ones the user doesn't want.
     */
    private fun best(m: NextMoment, songs: List<Discovery.Found>, n: Int): List<QuickBoard.Find> {
        val skip = skipIds()
        val saved = savedNames()
        val dir = direction
        return synchronized(lock) {
            val ok = songs.filter { it.r.id !in skip && it.r.id !in board.ids && !store.has("yt_" + it.r.id) }
                .map { QuickBoard.Find(it.r, found = it) }
                .filter { val name = it.traits.name; name !in saved && !taste.isHidden(name) }
            val rated = ok.associateWith { NextRank.rate(null, m.evidence(it.traits, it.found, null, dir), m.title, dir) }
            NextRank.order(ok, { rated[it]!! }, { it.traits.name.artist }, { false }).take(n)
        }
    }

    /** What goes with the songs played before: from what's known already, or asking YouTube. True if there's news. */
    private fun learnEarlier(m: NextMoment, ask: Boolean, cancelled: () -> Boolean): Boolean {
        var news = false
        for (e in m.earlier.take(SetSoFar.LENGTH)) {
            if (e.with != null) continue
            if (cancelled()) break
            val index = NextMoment.Index.of(runCatching { finder.earlier(e.track, ask) }.getOrNull()) ?: continue
            synchronized(lock) { e.with = index }
            news = true
        }
        return news
    }

    /** YouTube videos never suggested: the seed, songs on the decks or played lately. */
    private fun skipIds(): Set<String> {
        val ids = HashSet<String>()
        val sd = seedTrack
        for (id in onDecks + recent + listOfNotNull(sd?.id)) if (id.startsWith("yt_")) ids += id.removePrefix("yt_")
        sd?.let { YouTube.videoId(it.source) }?.let { ids += it }
        return ids
    }

    /** Every song on the device by name. */
    private fun savedNames(): Names {
        val all = library
        return synchronized(lock) { Names().also { n -> for (t in all) n += traits(t).name; seed?.let { n += traits(it).name } } }
    }

    /**
     * Songs from other styles to try. The first ones for a song are remembered for a while, so the
     * tab shows the twists that were looked at in the background (and the same ones when it's opened again).
     */
    private fun findTwistsFor(sd: Track, first: Boolean): List<QuickBoard.Find> {
        if (!(sd.bpm > 0)) return emptyList()
        val memory = store.folder + "|" + sd.id
        if (first) remembered(memory, clock())?.let { l ->
            synchronized(lock) { triedStyles += l.mapNotNull { it.bucket?.id } }
            return l.filter { !taste.isHidden(it.traits.name) }
        }
        val saved = savedNames()
        val playingBpm = sd.bpm * (1 + seedPitch)
        val own = Twists.sceneOf("${sd.title} ${sd.artist}")
        val tried = synchronized(lock) { triedStyles.toSet() }
        var plans = Twists.plan(playingBpm, sd.energy, own + tried, count = 4, random = random)
        if (plans.size < 2) plans = Twists.plan(playingBpm, sd.energy, own, count = 4, random = random)
        if (plans.isEmpty()) return emptyList()
        synchronized(lock) { triedStyles += plans.map { it.bucket.id } }
        val skip = skipIds() + synchronized(lock) { board.ids.toSet() }
        val found = finder.twists(sd, plans, skip, random).map { QuickBoard.Find(it.r, it.bucket) }
            .filter { it.traits.name !in saved && !taste.isHidden(it.traits.name) }
        if (first && found.isNotEmpty()) remember(memory, found, clock())
        return found
    }

    /**
     * Tries [found] twists one after the other (then ones found earlier and not tried yet) until
     * [goal] is met. Ones heard before cost nothing: they go on the board at once. Returns how many
     * twists went on.
     */
    private fun addTwists(q: QuickLook, sd: Track, found: List<QuickBoard.Find>, goal: TwistGoal, cancelled: () -> Boolean): Int {
        val new = found.filter { !store.has("yt_" + it.r.id) }
        val n = synchronized(lock) {
            if (cancelled()) return 0
            twistTries = goal.tries
            twistsWanted = board.twists(now(sd), direction) + goal.fit
            val (heard, rest) = (new + spareTwists).filter { it.r.id !in board.ids }.distinctBy { it.r.id }.partition { q.cached(it.r.id) != null }
            spareTwists.clear()
            spareTwists += rest
            heard.count { f -> q.cached(f.r.id)?.let { board.addDone(f, it) } == true } + nextTwists()
        }
        update { it }
        pump(q)
        return n
    }

    /**
     * Puts the next twists on the board: one for each that turned out not to fit, until enough fit
     * or enough were tried. Returns how many. Call holding [lock].
     */
    private fun nextTwists(): Int {
        val now = now(seed ?: return 0)
        var n = 0
        while (spareTwists.isNotEmpty() && twistTries > 0 && board.twists(now, direction) < twistsWanted) {
            twistTries--
            n += board.add(listOf(spareTwists.removeFirst()))
        }
        return n
    }

    /**
     * Puts songs on the board: those looked at lately straight in (from the cache), the rest as
     * rows being looked at. Starts the lookers. Returns how many were added.
     */
    private fun addFinds(q: QuickLook, batch: List<QuickBoard.Find>, cancelled: () -> Boolean): Int {
        if (cancelled()) return 0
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

    /** Starts lookers until [parallel] are at work or nothing waits. */
    private fun pump(q: QuickLook) {
        val pool = lookers ?: return
        synchronized(lock) {
            while (looking < parallel && !closed) {
                looking++
                try { pool.execute { lookLoop(q) } } catch (e: java.util.concurrent.RejectedExecutionException) { looking--; break }
            }
        }
    }

    /** One looker: takes the next waiting song until none are left. */
    private fun lookLoop(q: QuickLook) {
        while (true) {
            val more = !background || goOn()
            val (r, asked) = synchronized(lock) {
                if (!more) { twistTries = 0; board.stopWaiting() }
                val next = if (closed) null else board.next()
                if (next == null) { looking--; null } else next to stops
            } ?: break
            // In the background a song that was begun is finished: it's most of the way there and stays useful.
            val cancelled = if (background) ({ false }) else ({ closed || stops != asked || Thread.currentThread().isInterrupted })
            val result = runCatching { q.analyse(r, cancelled) }
            if (closed) return
            val doneNow = synchronized(lock) {
                result.fold({ board.done(r.id, it) }, { board.failed(r.id) })
                if (stops == asked) nextTwists()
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
            // Older versions got the tempo of many songs wrong: one that seems too far off may well fit.
            // (Not for Auto DJ, which waits for the list.)
            if (!auto) addAll(rest.filter { it.analyzed && !it.hasGrid && !it.gridFixed && tempoChange(playingBpm, it.bpm) > CHECK_TEMPO })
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
        /** A song mixed before goes on top from so many stars on: what fitted then may need too much tempo now. */
        const val AGAIN_STARS = 3
        /** YouTube songs looked at when the tab opens: "like this" songs … */
        const val LIKE_FIRST = 12
        /** … and twists: about a third of the songs tried fit. */
        val TWISTS_FIRST = TwistGoal(fit = 2, tries = 5)
        /** … and of those, the ones got ready before anybody asks ([ReadyAhead]): the top of the list. */
        const val LIKE_AHEAD = 8
        val TWISTS_AHEAD = TwistGoal(fit = 1, tries = 3)
        /** Songs one "More like this" adds. */
        const val LIKE_MORE = 12
        /** One "Find twists". */
        val TWISTS_MORE = TwistGoal(fit = 3, tries = 8)
        /** Songs needing more tempo change than this (after half/double time) aren't checked. */
        const val CHECK_TEMPO = 0.12

        /** The tab was open this long with songs in it: the user saw the first [SEEN_ROWS]. */
        const val SEEN_MS = 6_000L
        const val SEEN_ROWS = 6

        /** About how much data one batch of quick looks uses, in MB (for the note on the phone). */
        val BATCH_MB get() = ((LIKE_FIRST + TWISTS_FIRST.tries) * QuickPiece.TYPICAL_BYTES / 1_000_000.0).let { Math.round(it / 5.0) * 5 }

        /** The tempo change SYNC would need, after choosing half or double time like Deck.syncTo. */
        fun tempoChange(playingBpm: Double, bpm: Double): Double {
            if (playingBpm <= 0 || bpm <= 0) return 0.0
            var target = playingBpm
            while (target / bpm > 1.5) target /= 2
            while (target / bpm < 0.67) target *= 2
            return abs(target / bpm - 1)
        }

        /** The first twists found for a song, for a while: (when, the songs). */
        private val twistMemory = LinkedHashMap<String, Pair<Long, List<QuickBoard.Find>>>()
        private const val TWIST_MEMORY_MS = 60 * 60_000L

        private fun remembered(k: String, now: Long): List<QuickBoard.Find>? = synchronized(twistMemory) {
            twistMemory[k]?.takeIf { now - it.first < TWIST_MEMORY_MS }?.second
        }

        private fun remember(k: String, l: List<QuickBoard.Find>, now: Long) = synchronized(twistMemory) {
            twistMemory.remove(k); twistMemory[k] = now to l
            while (twistMemory.size > 16) twistMemory.remove(twistMemory.keys.first())
        }
    }
}
