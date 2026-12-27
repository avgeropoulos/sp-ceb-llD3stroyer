package com.mixdeck

import com.mixdeck.engine.Mixer
import com.mixdeck.engine.NextTrack
import com.mixdeck.engine.NowPlaying
import java.util.concurrent.Executors

/**
 * Follows what the decks really play and tells the user's [Taste]: a song heard for over a minute,
 * a song mixed into another that was then left playing, a song taken off again within half a minute.
 *
 * The app calls [tick] every couple of seconds, not from the audio thread and not during the
 * tutorial (its songs aren't the user's choice). While Auto DJ picks the songs, only the ones the
 * user takes off count. A tick only reads the decks' switches; files are read, and taste is told,
 * by [run].
 */
class SetFollower(
    private val store: TrackStore,
    private val taste: Taste = store.taste,
    private val run: (Runnable) -> Unit = WORKER::execute,
    private val clock: () -> Long = { System.nanoTime() / 1_000_000 },
) {
    /** One deck as it is now: its song, whether the room hears it, and what its tempo and key are set to. */
    data class On(val id: String?, val heard: Boolean, val pitch: Double = 0.0, val keyLock: Boolean = false, val keyShift: Int = 0)

    /** A song's time on a deck. */
    private class Play(val id: String) {
        /** How long the room has heard it, and when last. */
        var heardMs = 0L
        var lastAt = 0L
        /** The song it came in over (or cut in after), and how that one was playing. */
        var from: On? = null
        var played = false
        var mixed = false
        var dropped = false
    }

    private val plays = arrayOfNulls<Play>(2)
    private var before = -1L

    fun tick(mixer: Mixer, auto: Boolean = false, song: (Int) -> String?) {
        val g = mixer.channelGains.toList()
        tick(List(2) { k ->
            val d = mixer.decks[k]
            On(song(k), d.playing && !d.previewing && g[k] * d.volume * d.volume >= HEARD, d.pitch, d.keyLock, d.keyShift)
        }, auto)
    }

    @Synchronized fun tick(decks: List<On>, auto: Boolean = false) {
        val now = clock()
        // The app slept or was paused: that time wasn't necessarily played.
        val step = if (before < 0) 0 else (now - before).coerceIn(0, MAX_STEP_MS)
        before = now
        for (k in 0..1) {
            val p = plays[k]
            if (p?.id == decks[k].id) continue
            if (p != null && !p.played && !p.dropped && p.heardMs in 1..DROPPED_MS) drop(p)
            plays[k] = decks[k].id?.let(::Play)
        }
        for (k in 0..1) {
            val p = plays[k] ?: continue
            val other = plays[1 - k]
            val otherHeard = decks[1 - k].heard
            if (decks[k].heard) {
                if (p.heardMs == 0L && other != null && other.heardMs >= FROM_MS && (otherHeard || now - other.lastAt <= CUT_MS)) p.from = decks[1 - k]
                p.heardMs += step; p.lastAt = now
                if (!p.played && p.heardMs >= PLAYED_MS) { p.played = true; if (!auto) run { track(p.id)?.let { taste.played(Taste.Traits.of(it)) } } }
            } else if (!p.played && !p.dropped && p.heardMs in 1..DROPPED_MS && otherHeard && now - p.lastAt >= QUIET_MS) drop(p)
            val f = p.from
            if (f != null && !p.mixed && p.played && !otherHeard) { p.mixed = true; if (!auto) run { mixed(f, p.id) } }
        }
    }

    private fun drop(p: Play) { p.dropped = true; run { track(p.id)?.let { taste.dropped(Taste.Traits.of(it)) } } }

    private fun mixed(from: On, to: String) {
        val a = track(from.id ?: return) ?: return
        val b = track(to) ?: return
        val s = NextTrack.score(NowPlaying(a.profile(), from.pitch, from.keyLock, from.keyShift), b.profile())
        taste.mixed(Taste.Traits.of(a), Taste.Traits.of(b).mixing(s))
    }

    private fun track(id: String) = store.get(id)

    companion object {
        /** Quieter than this (about −20 dB) isn't playing to the room. */
        const val HEARD = 0.1f

        /** A song heard this long was played for real … */
        const val PLAYED_MS = 60_000L

        /** … and one heard at most this long before it's taken off (or left silent for [QUIET_MS]) didn't work out. */
        const val DROPPED_MS = 30_000L
        const val QUIET_MS = 45_000L

        /** A song has to be heard this long to have been mixed out of … */
        const val FROM_MS = 30_000L

        /** … and the next one to come in while it plays, or at most this long after it stopped. */
        const val CUT_MS = 8_000L

        /** Ticks further apart than this count as this long. */
        private const val MAX_STEP_MS = 5_000L

        private val WORKER = Executors.newSingleThreadExecutor { r -> Thread(r, "set follower").apply { isDaemon = true; priority = Thread.MIN_PRIORITY } }
    }
}
