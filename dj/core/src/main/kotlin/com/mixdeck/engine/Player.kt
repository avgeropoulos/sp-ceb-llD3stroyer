package com.mixdeck.engine

/**
 * Plays the [mixer] on the device's sound output, on its own thread, [frames] frames at a time.
 *
 * When the output is lost (the phone's audio service restarted, a sound card was unplugged), the
 * music waits and goes on where it was as soon as one can be opened again. Without that it would
 * race on unheard, and Auto DJ with it, song after song.
 */
class Player(
    private val mixer: Mixer, private val frames: Int, private val retryMs: Long = 300,
    /** How many frames are kept waiting at first while somebody plays an instrument ([Mixer.quick]), and at most. */
    ahead: Int = frames * 3, private val most: Int = frames * 8,
    private val open: () -> Output,
) {
    /** A sound output that's open. It's opened and used on the player's thread. */
    interface Output {
        /** Plays this block, waiting until there's room for it. False: the output is lost. */
        fun write(sound: FloatArray): Boolean

        /**
         * Before the next block is made: no more than [ahead] frames should be waiting to be heard, so
         * that a key that's pressed now sounds at once. 0: as many as there's room for, which is safest.
         */
        fun hold(ahead: Int) {}

        /** How many times it ran out of sound so far. */
        val dry: Int get() = 0

        /** [lost]: there's nothing left to play out. */
        fun close(lost: Boolean)
    }

    /** What this device turned out to need so far: worth keeping for the next time. */
    @Volatile var ahead = ahead; private set

    @Volatile private var thread: Thread? = null

    /** Why no sound output could be opened the last time, or null when it could. */
    @Volatile var problem: Exception? = null; private set

    fun start() {
        if (thread != null) return
        // Known as [thread] before it runs: it stops as soon as it isn't the current one.
        val t = Thread(::run, "MixDeck audio").apply { isDaemon = true; priority = Thread.MAX_PRIORITY }
        thread = t
        t.start()
    }

    fun stop() {
        val t = thread ?: return
        thread = null
        t.join(500)
    }

    private val on get() = thread === Thread.currentThread()

    private fun run() {
        while (on) {
            // Whatever goes wrong here, the music goes on: also when there's no memory left for a moment, as
            // somebody loads a mix of hours. (Then even saying so can fail, and runCatching needs memory itself.)
            try {
                val out = try { open().also { problem = null } } catch (e: Exception) { problem = e; null }
                if (out != null) play(out)
            } catch (e: Throwable) { try { e.printStackTrace() } catch (_: Throwable) { } }
            if (on) Thread.sleep(retryMs)
        }
    }

    /** Until [stop], or until the output is lost. */
    private fun play(out: Output) {
        var lost = false
        try {
            val sound = FloatArray(frames * 2)
            var quick = false; var dry = 0
            while (on && !lost) {
                if (mixer.quick) {
                    // This device can't keep up with so little waiting: a bit more from now on.
                    val d = out.dry
                    if (quick && d > dry) ahead = minOf(ahead + frames, maxOf(most, ahead))
                    dry = d; quick = true
                    out.hold(ahead)
                } else if (quick) { quick = false; out.hold(0) }
                synchronized(mixer.lock) { mixer.render(sound, frames) }
                lost = !out.write(sound)
            }
            if (!lost) { // the app is closed: the last moment fades out
                synchronized(mixer.lock) { mixer.render(sound, frames) }
                for (i in 0 until frames) { val f = 1 - (i + 1f) / frames; sound[i * 2] *= f; sound[i * 2 + 1] *= f }
                out.write(sound)
            }
        } finally { out.close(lost) }
    }
}
