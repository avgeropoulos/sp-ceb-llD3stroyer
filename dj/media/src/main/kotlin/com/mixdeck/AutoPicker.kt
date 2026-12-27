package com.mixdeck

import com.mixdeck.engine.AutoDj
import com.mixdeck.engine.Direction
import com.mixdeck.engine.Mixer
import com.mixdeck.ui.Console
import kotlin.math.exp
import kotlin.random.Random

/**
 * Finds the songs Auto DJ plays, the same on the phone and the computer: the best of what the
 * Suggested tab would show for the playing song ([NextSongs]), put on the free deck. With nothing
 * playing it starts with a song of the kind the user chose ([starts]) or one of their own.
 *
 * The playing song gives it time, so it lets the whole list be listened to first, for at most
 * [waitMs]; near the end of the song it takes what's there. Among songs that are about as good, it
 * draws one, so no two sets are the same. When a song can't be downloaded Auto DJ asks again, and
 * gets the next best. When YouTube doesn't answer it's asked again a little later ([restMs]), and
 * with nothing else a song that was played already comes round again: the music never stops for it.
 *
 * The app shows [finding] on the deck's strip, and calls [loading] once any song is on its way to a deck.
 */
class AutoPicker(
    private val store: TrackStore,
    private val mixer: Mixer,
    /** The song on a deck. */
    private val song: (Int) -> String?,
    /** The suggestions for a song, not started yet. */
    private val make: (Track, Ask, (NextSongs.State) -> Unit) -> NextSongs,
    /** What the connection allows now. */
    private val net: () -> Net = { Net.FREE },
    /** Something to tell the DJ, about a deck. */
    private val say: (String, Int) -> Unit,
    private val styleSongs: (String) -> List<YtResult> = Discovery::styleSongs,
    private val random: Random = Random.Default,
    private val waitMs: Long = WAIT_MS,
    private val restMs: Long = REST_MS,
    /** Puts the song on the deck, downloading it first if it has to. */
    private val load: (SongPick, Placement) -> Unit,
) : AutoDj.Songs {
    /** [FREE]: use it as you like; [METERED]: it counts megabytes; [SAVING]: the phone saves its battery; [NONE]: no connection. */
    enum class Net {
        FREE, METERED, SAVING, NONE;

        /** A few songs to choose from are enough. */
        val careful get() = this == METERED || this == SAVING
    }

    /** How the playing song will play when the next one comes ([pitch]: its tempo change), what's on the decks, and the connection. */
    class Ask(val pitch: Double, val keyLock: Boolean, val keyShift: Int, val onDecks: Set<String>, val net: Net)

    /** The usual one: the Suggested tab's own songs, in the tab's [direction]. */
    constructor(
        store: TrackStore, suggester: Suggester, quick: QuickLook, mixer: Mixer, song: (Int) -> String?, ahead: () -> ReadyAhead?,
        direction: () -> Direction, net: () -> Net = { Net.FREE }, say: (String, Int) -> Unit, load: (SongPick, Placement) -> Unit,
    ) : this(store, mixer, song, { t, a, changed ->
        // This list takes over from the one being got ready, as the tab does.
        ahead()?.tabOpens()
        NextSongs(store, suggester, t, a.pitch, a.onDecks, waiting = null, direction = direction(), quick = quick.takeIf { a.net != Net.NONE },
            keyLock = a.keyLock, keyShift = a.keyShift, auto = true, batch = if (a.net.careful) SMALL else null, onChange = changed)
    }, net, say, load = load)

    /** A kind of music to start with. */
    private class Kind(val name: String, val about: String, val searches: List<String>)

    /** Looking for a song for deck [onto] after [seed], the one playing on deck [after] (null: nothing plays). */
    private class Job(val onto: Int, val after: Int?, val seed: String?) {
        var over = false
        /** When its song was handed to the app (nanoTime ms), 0 = not yet. */
        var handedAt = 0L
        /** What to tell the DJ when there's no song. */
        @Volatile var why: String? = null
    }

    /** A song's suggestions, and what they say so far. ([NextSongs] reports holding its own lock, so this one mustn't need [lock].) */
    private class Found(val net: Net) {
        @Volatile var state: NextSongs.State? = null
        var list: NextSongs? = null
    }

    // Everything below is guarded by [lock].
    private val lock = Object()
    private var job: Job? = null
    /** The suggestions for the song [about], kept while it plays: another pick from them takes no time. */
    private var found: Found? = null
    private var about: String? = null
    /** Songs picked for [about] already: asked again, the next best comes. */
    private val tried = HashSet<String>()
    private var toldNone = false
    /** When the last look for a song came to nothing (nanoTime ms), or null: the next one waits a little. */
    private var emptyAt: Long? = null
    /** How often YouTube was asked again for [about]. */
    private var again = 0
    /** What the user chose to start with, or null: their own songs. */
    private var kind: Kind? = null

    // ------------------------------------------------------------------ what Auto DJ asks

    override fun starts(): List<Pair<String, String>> = kinds().map { it.name to it.about }

    override fun startWith(i: Int) { synchronized(lock) { kind = kinds().getOrNull(i)?.takeIf { it.searches.isNotEmpty() } } }

    private fun kinds() = (if (store.isEmpty()) emptyList() else listOf(MINE)) + KINDS

    override fun find(onto: Int, after: Int?): Boolean {
        val seed = after?.let(song)
        synchronized(lock) {
            job?.let { j -> if (!j.over && !dropped(j) && j.onto == onto && j.seed == seed) return true }
            end()
            if ((seed ?: NOTHING) != about) forget(seed ?: NOTHING)
            // Nothing plays, and there's nothing to start with.
            if (seed == null && kind == null && store.isEmpty()) return false
            emptyAt?.let { at ->
                if (nowMs() - at < if (seed == null) 4 * restMs else restMs) return true
                emptyAt = null
                if (seed == null) tried.clear() // a first song is found from the top again
            }
            val j = Job(onto, after, seed)
            job = j
            Thread({ work(j) }, "Auto DJ picks").apply { isDaemon = true }.start()
        }
        return true
    }

    override fun stop() { synchronized(lock) { end(); forget(null); kind = null } }

    override fun note(): String? = when (net()) {
        Net.METERED -> "On mobile data it uses about $SONG_MB MB a song"
        Net.NONE -> if (store.isEmpty()) "It needs the internet to find them" else "There's no internet now, so it plays your saved songs"
        Net.FREE, Net.SAVING -> null
    }

    /** A song is on its way to a deck, whoever picked it, and the app shows so already: what was being looked for isn't needed any more. */
    fun loading() { synchronized(lock) { end() } }

    /** What deck [deck]'s strip says while a song is being found for it, or null. */
    fun finding(deck: Int): String? = synchronized(lock) {
        val j = job?.takeIf { it.onto == deck && !it.over } ?: return null
        if (dropped(j)) return null
        if (j.seed == null) "Auto DJ is finding a first song…" else "Auto DJ is finding the next song…"
    }

    /** The app got the job's song but never loaded it: Auto DJ may ask again. */
    private fun dropped(j: Job) = j.handedAt != 0L && nowMs() - j.handedAt > HANDED_MS

    private fun end() { job?.over = true; job = null; lock.notifyAll() }

    /** Another song plays: its suggestions are new. */
    private fun forget(next: String?) {
        drop(); tried.clear(); toldNone = false; emptyAt = null; again = 0
        about = next
    }

    private fun drop() { found?.list?.close(); found = null }

    private fun nowMs() = System.nanoTime() / 1_000_000

    // ------------------------------------------------------------------ finding one

    private fun work(j: Job) {
        val pick = try { if (j.seed == null) first(j) else next(j) } catch (e: Throwable) { e.printStackTrace(); null }
        val tell = synchronized(lock) {
            if (j.over) return
            if (pick != null) { tried += idOf(pick); j.handedAt = nowMs(); false }
            else { end(); emptyAt = nowMs(); (j.why != null && !toldNone).also { if (it) toldNone = true } }
        }
        if (pick != null) load(pick, Placement(j.onto, sync = j.seed != null))
        else if (tell) say(j.why!!, j.onto)
    }

    private fun idOf(p: SongPick) = when (p) { is SongPick.Saved -> p.id; is SongPick.YouTube -> "yt_" + p.videoId; is SongPick.Spotify -> p.title }

    /** The song to play after the one playing, or null when there's none (yet). */
    private fun next(j: Job): SongPick? {
        val seed = store.get(j.seed!!) ?: return mine(j)
        val net = net()
        val began = nowMs()
        var new: NextSongs? = null
        val f = synchronized(lock) {
            if (j.over) return null
            // Back online, or it didn't answer the last time: YouTube is worth asking (again).
            found?.let { if (net != Net.NONE && (it.net == Net.NONE || it.state?.failed == true)) drop() }
            found ?: Found(net).also { f ->
                val d = mixer.decks[j.after!!]
                new = make(seed, Ask(mixer.autoMix.changeAhead(j.after), mixer.keysLocked, d.keyShift, (0..1).mapNotNull(song).toSet(), net)) { s -> f.state = s }
                f.list = new
                found = f
            }
        }
        new?.start()
        var checked = began
        var none = false
        while (!none) {
            // The phone left Wi-Fi: a few songs are enough now (what was heard already is remembered).
            if (f.net == Net.FREE && nowMs() - checked >= NET_MS) {
                checked = nowMs()
                if (net().careful) { synchronized(lock) { if (found === f) drop() }; return next(j) }
            }
            synchronized(lock) {
                if (j.over) return null
                if (song(j.after!!) != j.seed) { end(); return null } // another song plays there now: Auto DJ asks again
                val s = f.state
                val waited = nowMs() - began
                val left = left(j.after)
                val whole = s != null && s.settled && !s.busy
                if (s != null && (whole || waited >= waitMs || left < HURRY_SEC && waited >= HURRY_MS)) {
                    val failed = whole && s.failed && net != Net.NONE
                    val time = left > HURRY_SEC + 2 * restMs / 1000.0
                    // YouTube may answer the next time, and there is one: no need to settle for less yet.
                    if (failed && time && again < MAX_AGAIN) { again++; j.why = null; return null }
                    choose(s, left, net)?.let { return it }
                    if (whole || waited >= 2 * waitMs) {
                        val deck = Console.deckName(j.onto)
                        j.why = when {
                            net == Net.NONE -> "Auto DJ can't find a next song without internet: load one on deck $deck"
                            failed -> "YouTube doesn't answer. Auto DJ keeps trying, or load a song on deck $deck"
                            else -> "Auto DJ found no next song: load one on deck $deck"
                        }
                        if (failed && time) return null
                        none = true
                    }
                }
                if (!none) lock.wait(LOOK_MS)
            }
        }
        return mine(j)
    }

    /** Seconds until deck [k]'s song ends. */
    private fun left(k: Int): Double {
        val d = mixer.decks[k]
        return (d.durationSec - d.positionSec) / (1 + d.pitch).coerceAtLeast(0.1)
    }

    private class Choice(val pick: SongPick, val score: Double)

    /** The best song of [s] that wasn't tried yet, or one nearly as good. Call holding [lock]. */
    private fun choose(s: NextSongs.State, left: Double, net: Net): SongPick? {
        // Downloading takes a moment, and it doesn't work at all when three in a row failed.
        val slow = left < HURRY_SEC || tried.count { it.startsWith("yt_") && !store.has(it) } >= MAX_FAILED
        // (The list may be older than a "Not for me".)
        val all = ArrayList<Choice>()
        for (r in s.youtube) if ("yt_" + r.r.id !in tried && !store.taste.isHidden(SongName.of(r.r))) all += Choice(SongPick.YouTube(r.r.url, r.r.id, r.r.title, r.r.artist, r.r.durationSec),
            r.rated.score - (if (r.s == null) UNHEARD else 0.0) - (if (slow) SLOW else 0.0))
        for (r in listOfNotNull(s.again) + s.list) if (r.track.id !in tried && !store.taste.isHidden(SongName.of(r.track))) all += Choice(SongPick.Saved(r.track.id, r.track.title),
            // New songs are more fun than what's been on the device for weeks, unless they cost something.
            r.score - (if (net == Net.FREE && r !== s.again) SAVED else 0.0) - (if (r.track.durationSec in SONG_SEC) 0.0 else NO_SONG))
        val best = all.maxOfOrNull { it.score } ?: return null
        val good = all.filter { it.score >= best - NEAR }
        var x = random.nextDouble() * good.sumOf { weight(it.score - best) }
        for (c in good) { x -= weight(c.score - best); if (x <= 0) return c.pick }
        return good.last().pick
    }

    private fun weight(below: Double) = exp(below / (NEAR / 2))

    /** A song to start with: a well-known one of the chosen kind, or one of the user's own. */
    private fun first(j: Job): SongPick? {
        val (k, refused) = synchronized(lock) { kind to tried.count { it.startsWith("yt_") && !store.has(it) } }
        val net = net()
        j.why = (if (net == Net.NONE) "Auto DJ can't find a first song without internet" else "Auto DJ couldn't get a first song") + ": load one and it takes over from there"
        // YouTube lets none of its songs go: rather one that's here.
        if (refused >= MAX_FAILED) return mine(j)
        if (k != null && net != Net.NONE) {
            val recent = store.recentlyPlayed()
            for (q in k.searches.shuffled(random)) {
                val songs = runCatching { styleSongs(q) }.getOrDefault(emptyList()).filter { r ->
                    val id = "yt_" + r.id
                    id !in recent && synchronized(lock) { id !in tried } && Discovery.junkReason(r) == null && r.durationSec in START_SEC && !store.taste.isHidden(SongName.of(r))
                }.take(TOP)
                songs.randomOrNull(random)?.let { r -> return SongPick.YouTube(r.url, r.id, r.title, r.artist, r.durationSec) }
            }
        }
        return mine(j)
    }

    /** One of the user's own songs: with a beat, not played lately (or else a long time ago), rather one they like, none that's "Not for me", and no clip or hour-long mix if there's another. */
    private fun mine(j: Job): SongPick? {
        val on = (0..1).mapNotNull(song) + listOfNotNull(j.seed)
        val all = store.all().filter { t -> t.id !in on && synchronized(lock) { t.id !in tried } && !store.taste.isHidden(SongName.of(t)) }
        val recent = store.recentlyPlayed()
        val t = all.filter { it.id !in recent }.ifEmpty {
            val last = store.history().toMap()
            all.sortedBy { last[it.id] ?: 0L }.take((all.size + 1) / 2)
        }.map { t ->
            t to 2 * store.taste.verdict(Taste.Traits.of(t), Direction.KEEP).value + (if (t.bpm > 0) 1.0 else 0.0) + (if (t.durationSec in SONG_SEC) 0.0 else -5.0) + random.nextDouble()
        }.maxByOrNull { it.second }?.first ?: return null
        return SongPick.Saved(t.id, t.title)
    }

    companion object {
        /** How long the suggestions get to be listened to. */
        const val WAIT_MS = 45_000L

        /** With less than this left of the playing song, there's no time to wait (after [HURRY_MS]) or to download. */
        const val HURRY_SEC = 40.0
        private const val HURRY_MS = 2_500L
        private const val LOOK_MS = 100L

        // Points, on NextRank's scale (0..100).
        /** Songs this much worse than the best may be drawn, too. */
        private const val NEAR = 5.0
        /** What a song nobody listened to counts less than its place says … */
        private const val UNHEARD = 8.0
        /** … a song that's on the device already … */
        private const val SAVED = 6.0
        /** … one that has to be downloaded when that's not likely to work out … */
        private const val SLOW = 40.0
        /** … and something saved that's shorter or longer than a song (a clip, an hour-long mix): only when there's nothing else. */
        private const val NO_SONG = 100.0
        private val SONG_SEC = 60.0..900.0

        /** So many downloads in a row failed: rather songs on the device. */
        private const val MAX_FAILED = 3
        /** The app should have started loading a song this long after it got it. */
        private const val HANDED_MS = 10_000L
        /** With no song found, it's this long until the next try (four times that when nothing plays). */
        private const val REST_MS = 15_000L
        /** YouTube didn't answer: so often it's asked again before a song on the device has to do. */
        private const val MAX_AGAIN = 2
        /** The connection is looked at this often while songs are listened to. */
        private const val NET_MS = 1_000L

        /** On mobile data only a few songs are listened to (some 5 MB; the Suggested tab takes four times that) … */
        val SMALL = NextSongs.Batch(like = 4, twists = null)
        /** … so that's what a song costs, with its own download. */
        private const val SONG_MB = 9

        /** [about] when nothing plays. */
        private const val NOTHING = ""

        /** First songs come from this far down a style's list, and are this long. */
        private const val TOP = 25
        private val START_SEC = 120L..420L

        private val MINE = Kind("My songs", "starts with one of yours", emptyList())

        /** What to start with. The searches were tried on YouTube Music: their first 25 songs are ones people know. */
        private val KINDS = listOf(
            Kind("Dance hits", "today's club songs", listOf("dance hits")),
            Kind("Pop hits", "songs everybody knows", listOf("pop hits")),
            Kind("Hip-hop & R&B", "2000s and newer", listOf("hip hop hits", "2000s r&b hits")),
            Kind("Greek party", "Greek hits to dance to", listOf("greek party hits", "greek hits")),
            Kind("Latin & reggaeton", "Daddy Yankee, Don Omar, Maluma…", listOf("reggaeton hits", "latin hits")),
            Kind("Disco", "Boney M., Bee Gees, Earth, Wind & Fire…", listOf("disco hits", "70s disco classics")),
            Kind("Eurodance", "90s and 2000s party songs", listOf("techno hits")),
            Kind("Afrobeats", "Burna Boy, Davido, Rema…", listOf("afrobeats hits")),
            Kind("Chill house", "easy and warm", listOf("chill house", "deep house classics")),
            Kind("Drum & bass", "fast and heavy", listOf("drum and bass hits")),
            Kind("Rock", "90s and 2000s bands", listOf("2000s rock hits")),
        )
    }
}
