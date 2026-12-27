package com.mixdeck

import com.mixdeck.engine.Mixer
import com.mixdeck.engine.Pcm
import com.mixdeck.ui.Console
import com.mixdeck.ui.PickCheck
import java.io.File
import java.util.concurrent.CancellationException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReferenceArray

/**
 * Gets picked songs onto the decks, the same way on the phone and the computer: it downloads them
 * while the music carries on, has them wait as "Up next" while their deck plays, then decodes them,
 * listens to them and loads them.
 *
 * Every deck has at most one song on its way, and the newest pick wins: what was on its way to that
 * deck stops. Only Auto DJ's own picks ([offer]) never take another song's place.
 *
 * Call it on the screen's thread; [loading], [upNext], [busy] and [offer] from any. From a pick until
 * its song is on the deck, [loading] or [upNext] says so all the time: that's how Auto DJ knows that
 * it needn't look for one.
 */
class DeckLoader(
    private val mixer: Mixer,
    private val store: TrackStore,
    private val suggester: Suggester,
    private val host: Host,
    /** Whether it runs on a computer (its messages say so). */
    private val computer: Boolean,
    private val fetch: (SongPick, (SongFetcher.Step) -> Unit) -> String = { p, step -> SongFetcher.fetchSteps(store, p, step) },
    private val decode: (File, (Float) -> Unit) -> Pcm,
) {
    interface Host {
        /** Runs [f] on the screen's thread, [ms] from now. Not when the screen is gone by then. */
        fun later(ms: Long, f: () -> Unit)

        /** Something to tell the DJ, about deck [deck]. */
        fun say(text: String, deck: Int, error: Boolean = false)

        /** A song is on its way to a deck now, whoever picked it: Auto DJ needn't look for one. */
        fun started()

        /** Song [id] is on deck [deck]. Called holding [Mixer.lock]. */
        fun put(deck: Int, id: String)

        /** Auto DJ sees to a song that's loaded now, and says itself what comes of it. */
        fun autoPlays(): Boolean = false

        /** A song was loaded, and the DJ told so. */
        fun loaded() {}

        /** A saved song couldn't be loaded; the DJ was told. */
        fun failed(e: Throwable) {}
    }

    /** A song on its way to [deck], until it's loaded, waits as "Up next", or doesn't come after all. */
    private class Coming(val deck: Int, val title: String, /** Auto DJ picked it. */ val auto: Boolean = false) {
        /** How far it is: on the deck's strip, or after "Up next" while the deck plays. */
        @Volatile var strip: String? = null
        @Volatile var short: String? = null
        /** It's still being downloaded. */
        @Volatile var downloading = false
    }

    private val coming = AtomicReferenceArray<Coming?>(2)
    private val queued = UpNextQueue(mixer)
    private var polling = false

    /** Two downloads at a time; songs are decoded and listened to one after the other. */
    private val downloads = threads(2, "MixDeck download")
    private val loads = threads(1, "MixDeck loader")

    private fun threads(n: Int, name: String): ExecutorService = Executors.newFixedThreadPool(n) { r -> Thread(r, name).apply { isDaemon = true } }

    // ------------------------------------------------------------------ what's on its way

    /** How far the song on its way to deck [deck] is, for the deck's strip, or null. */
    fun loading(deck: Int): String? = coming[deck]?.strip

    /** The song that comes when the one playing on [deck] ends (with its download's progress), or null. */
    fun upNext(deck: Int): String? = queued[deck]?.title ?: coming[deck]?.short

    /** The title of the song waiting for [deck]'s song to end, or null. */
    fun waiting(deck: Int): String? = queued[deck]?.title

    /** The title of the song being downloaded for [deck], or null. */
    fun downloading(deck: Int): String? = coming[deck]?.takeIf { it.downloading }?.title

    /** Songs are downloading or waiting: picks that would be lost. */
    val picksWaiting: Boolean get() = queued.waiting || (0..1).any { downloading(it) != null }

    /** Any song is on its way. */
    val busy: Boolean get() = queued.waiting || (0..1).any { coming[it] != null }

    // ------------------------------------------------------------------ picks

    /**
     * Gets [pick] onto this device, downloading it if it has to, then puts it where [to] says. It
     * never stops a playing deck unless the user chose "Stop A and load".
     */
    fun pick(pick: SongPick, to: Placement) = start(pick, to, auto = false)

    /** Auto DJ's pick: it only comes when nothing else is on its way to that deck and [wanted] still holds. From any thread. */
    fun offer(pick: SongPick, to: Placement, wanted: () -> Boolean) = host.later(0) {
        if (wanted() && coming[to.deck] == null && queued[to.deck] == null) start(pick, to, auto = true)
    }

    /** Loads saved song [id] where [to] says. */
    fun load(id: String, to: Placement) = load(Coming(to.deck, ""), id, to)

    /** Stops the download for [deck], if there is one. */
    fun stopDownload(deck: Int) { coming[deck]?.let { if (it.downloading) coming.compareAndSet(deck, it, null) } }

    /** Forgets the song waiting for [deck]'s song to end. */
    fun cancelNext(deck: Int) = queued.clear(deck)

    /** Nothing is on its way any more, to either deck. */
    fun clear() = synchronized(mixer.lock) { for (k in 0..1) { coming.set(k, null); queued.clear(k) } }

    /** The screen is gone: downloads stop. A song that's being loaded still gets onto its deck, unless [all] ends. */
    fun close(all: Boolean) {
        for (k in 0..1) stopDownload(k)
        downloads.shutdownNow()
        loads.shutdown()
        if (all) clear()
    }

    /** From now on [c] is what's on its way to its deck; anything before it stops. */
    private fun begin(c: Coming) {
        coming.set(c.deck, c)
        queued.clear(c.deck)
        host.started() // last: Auto DJ's own search shows until now
    }

    /** Stops the work for [c] (by an exception) when it isn't wanted any more. */
    private fun check(c: Coming) { if (coming[c.deck] !== c) throw CancellationException("Another song was picked") }

    private fun live(deck: Int) = PickCheck.live(mixer, deck)

    private fun start(pick: SongPick, to: Placement, auto: Boolean) {
        val deck = to.deck
        val c = Coming(deck, pick.title, auto)
        if (pick is SongPick.Saved) return place(c, pick.id, to)
        fun show(s: SongFetcher.Step) { if (live(deck)) { c.short = s.short; c.strip = null } else { c.strip = s.text; c.short = null } }
        c.downloading = true
        show(SongFetcher.Step(pick.title, if (pick is SongPick.Spotify) null else 0f))
        begin(c)
        downloads.execute {
            try {
                val id = fetch(pick) { s -> check(c); show(s) }
                host.later(0) { if (coming[deck] === c) place(c, id, to.afterDownload(otherLive = live(1 - deck)), downloaded = true) }
            } catch (e: Throwable) {
                host.later(0) {
                    if (coming.compareAndSet(deck, c, null) && e !is CancellationException) {
                        if (auto) host.say(Problems.autoDownloadFailed(pick.title), deck) else host.say(Problems.downloadFailed(pick.title, e), deck, error = true)
                    }
                }
            }
        }
    }

    /**
     * Puts a saved song where [to] says. It never stops a playing deck unless the user chose
     * "Stop A and load": otherwise it waits as "Up next" and loads when that deck's song ends.
     */
    private fun place(c: Coming, id: String, to: Placement, downloaded: Boolean = false) {
        if (queued.mustWait(to)) queue(c, id, to.sync) else load(c, id, to, downloaded)
    }

    /** It waits as "Up next" and loads when its deck's song ends. */
    private fun queue(c: Coming, id: String, sync: Boolean) {
        c.downloading = false
        if (coming[c.deck] !== c) { c.short = c.title; begin(c) }
        val t = store.get(id) ?: return gone(c)
        val notice = queued.add(c.deck, UpNextQueue.Entry(id, t.title, sync))
        coming.compareAndSet(c.deck, c, null)
        host.say(notice, c.deck)
        if (!polling) { polling = true; host.later(POLL_MS, ::poll) }
    }

    /** Loads each waiting song once its deck has stopped. */
    private fun poll() {
        for ((k, q) in queued.due()) load(Coming(k, q.title), q.id, Placement(k, q.sync, Placement.When.ENDS), notice = UpNextQueue.readyNotice(k, q))
        polling = queued.waiting
        if (polling) host.later(POLL_MS, ::poll)
    }

    private fun gone(c: Coming) {
        coming.compareAndSet(c.deck, c, null)
        host.say("That song isn't on ${if (computer) "this computer" else "the phone"} any more", c.deck, error = true)
    }

    /**
     * Loads song [id] now; with sync, its tempo is matched to the other deck's. [notice] replaces the
     * usual one once it's loaded. Whether it has to wait is asked again once it's decoded: if the deck
     * went live meanwhile (▶ again after a quick stop, MIX starting it), it waits as "Up next"
     * instead, unless the user chose to stop the deck (REPLACE). [downloaded]: REPLACE only if the
     * other deck still plays then ([Placement.afterDownload]), so the music never stops.
     */
    private fun load(c: Coming, id: String, to: Placement, downloaded: Boolean = false, notice: String? = null) {
        val deck = c.deck
        c.strip = "Loading…"; c.short = null; c.downloading = false
        begin(c)
        val t = store.get(id) ?: return gone(c)
        c.strip = "Loading ${t.title}…"
        loads.execute {
            fun show(what: String, p: Float) { check(c); c.strip = "$what ${(p * 100).toInt()}%" }
            try {
                val pcm = decode(store.audioFile(id)) { p -> show("Decoding", p) }
                // Beat grid, waveform, key and energy (only what this song is still missing).
                val what = if (t.analyzed && !t.hasGrid) "Updating this song…" else "Listening" // (saved by an older version: once)
                val (track, analysis) = suggester.analyze(t, pcm) { p -> show(what, p) }
                val ready = synchronized(mixer.lock) {
                    check(c)
                    val p = if (downloaded) to.afterDownload(otherLive = live(1 - deck)) else to
                    if (queued.mustWait(p)) {
                        host.later(0) { if (coming[deck] === c) queue(c, id, to.sync) }
                        return@execute
                    }
                    val d = mixer.decks[deck]
                    val replacedBpm = if (d.loaded && d.bpm > 0) d.bpm * (1 + d.pitch) else 0.0
                    d.load(pcm, analysis, track.title, track.artist, track.loudnessDb)
                    host.put(deck, id)
                    Console.loadedNotice(mixer, deck, if (to.sync) sync(deck, replacedBpm) else null, computer)
                }
                host.later(0) { if (!host.autoPlays()) host.say(notice ?: ready, deck); host.loaded() }
                coming.compareAndSet(deck, c, null)
            } catch (e: Throwable) {
                // (Not when another song was picked: that one is on its way.)
                host.later(0) { if (coming.compareAndSet(deck, c, null)) { host.say(Problems.loadFailed(t.title, e), deck, error = true); host.failed(e) } }
            }
        }
    }

    /**
     * "SYNC it for me": matches the freshly loaded song to the other deck's, or to the song it replaced
     * when the other deck is empty (the suggestions followed that one). With no beat to match, it plays
     * at normal speed, as the advice assumed. Returns the new tempo change, or null if it couldn't sync.
     */
    private fun sync(deck: Int, replacedBpm: Double): Double? {
        val d = mixer.decks[deck]; val other = mixer.decks[1 - deck]
        val target = if (other.loaded) (if (other.bpm > 0) other.bpm * (1 + other.pitch) else 0.0) else replacedBpm
        if (d.bpm <= 0 || target <= 0) { d.pitch = 0.0; return null }
        if (other.loaded) { mixer.sync(deck); mixer.matchKey(deck) } else d.matchTempo(target)
        return d.pitch
    }

    private companion object {
        /** A waiting song's deck is looked at this often. */
        const val POLL_MS = 250L
    }
}
