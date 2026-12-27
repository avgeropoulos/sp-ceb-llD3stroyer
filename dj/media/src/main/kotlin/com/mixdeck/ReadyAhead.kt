package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.Mixer
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.ScheduledThreadPoolExecutor
import java.util.concurrent.TimeUnit

/**
 * Gets suggestions ready while a song plays, so NEXT opens with songs already ranked. A few seconds
 * after a song starts ([songStarted]) it finds the songs the Suggested tab would show first and
 * listens to the likeliest of them, one at a time at the lowest priority, into the caches the tab uses.
 *
 * It ends when another song starts (that one's suggestions are what's needed then), when the music
 * stops, when [allowed] says no (on the phone: not on Wi-Fi), and when the tab opens ([tabOpens]:
 * it goes on with the same songs, faster). Somebody who doesn't use Suggested doesn't pay for it:
 * after [REST_AFTER] songs in a row without a look at the tab it rests until the tab opens again.
 */
class ReadyAhead(
    private val store: TrackStore,
    private val mixer: Mixer,
    /** The song on a deck. */
    private val song: (Int) -> String?,
    private val waitMs: Long = WAIT_MS,
    /** Asked before every download: may it use the network now? */
    private val allowed: () -> Boolean = { true },
    private val make: (Track, Setting) -> NextSongs,
) {
    /** How the song will play when the next one comes ([pitch]: its tempo change), and what to ask before each piece of work. */
    class Setting(val pitch: Double, val keyLock: Boolean, val keyShift: Int, val onDecks: Set<String>, val goOn: () -> Boolean)

    /** The usual one: the Suggested tab's own songs, in the background. */
    constructor(store: TrackStore, suggester: Suggester, quick: QuickLook, mixer: Mixer, song: (Int) -> String?, allowed: () -> Boolean = { true }) :
        this(store, mixer, song, WAIT_MS, allowed, { t, s ->
            NextSongs(store, suggester, t, s.pitch, s.onDecks, waiting = null, direction = Direction.KEEP, quick = quick,
                keyLock = s.keyLock, keyShift = s.keyShift, background = true, goOn = s.goOn) { }
        })

    private val timer = ScheduledThreadPoolExecutor(1) { r -> Thread(r, "ready ahead").apply { isDaemon = true; priority = Thread.MIN_PRIORITY } }
        .apply { removeOnCancelPolicy = true }
    private var pending: ScheduledFuture<*>? = null
    private var working: NextSongs? = null
    /** The song it's working for. */
    private var id: String? = null
    /** Songs it worked for since the tab was last open. */
    private var unseen = 0

    /** The song on [deck] has started to play to the room. */
    @Synchronized fun songStarted(deck: Int) {
        val started = song(deck) ?: return
        if (started == id) return
        end()
        id = started
        pending = timer.schedule({ begin(started, deck) }, waitMs, TimeUnit.MILLISECONDS)
    }

    private fun begin(started: String, deck: Int) {
        val t = store.get(started) ?: return
        synchronized(this) {
            if (id != started || song(deck) != started || unseen >= REST_AFTER || !goOn()) return
            unseen++
            val d = mixer.decks[deck]
            working = make(t, Setting(mixer.autoMix.changeAhead(deck), mixer.keysLocked, d.keyShift, (0..1).mapNotNull(song).toSet(), ::goOn)).also { it.start() }
        }
    }

    private fun goOn() = mixer.decks.any { it.playing } && allowed()

    /** The Suggested tab opens: it takes over (the song being listened to is finished for it). */
    @Synchronized fun tabOpens() { unseen = 0; end() }

    /** Everything stops, for good. */
    @Synchronized fun close() { end(); timer.shutdownNow() }

    private fun end() {
        pending?.cancel(false); pending = null
        working?.close(); working = null
        id = null
    }

    companion object {
        /** Songs skipped through quickly aren't worth the data. */
        const val WAIT_MS = 5_000L

        /** This many songs without anybody opening Suggested: no more, for now. */
        const val REST_AFTER = 6
    }
}
