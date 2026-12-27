package com.mixdeck.engine

import java.util.concurrent.atomic.AtomicInteger
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** The sound output comes and goes; the music waits for it. */
class PlayerTest {
    private class Tone(override val frames: Int) : Pcm {
        override val sampleRate = 44100
        override fun left(frame: Int) = 0.1f
        override fun right(frame: Int) = 0.1f
    }

    private fun mixer() = Mixer(44100).apply { decks[0].load(Tone(44100 * 60), TrackAnalysis(0.0, 0.0, 150, FloatArray(1), FloatArray(1), FloatArray(1)), "A", "", -14.0); decks[0].startAt(0.0) }
    private fun wait(what: String, f: () -> Boolean) {
        val until = System.nanoTime() + 5_000_000_000
        while (!f()) { check(System.nanoTime() < until) { "never: $what" }; Thread.sleep(2) }
    }

    /** Lost after [lasts] blocks; says when it was closed. */
    private class Out(val lasts: Int, val written: AtomicInteger) : Player.Output {
        var blocks = 0
        @Volatile var closed: Boolean? = null
        @Volatile var last = 1f
        override fun write(sound: FloatArray): Boolean {
            check(closed == null); if (++blocks > lasts) return false
            last = sound.last()
            written.incrementAndGet(); Thread.sleep(1); return true
        }
        override fun close(lost: Boolean) { closed = lost }
    }

    /** A sound card in real time: takes a block when there's room, plays on by the clock, can hiccup. */
    private class Card(val sr: Int, val room: Int, val needs: Int) : Player.Output {
        private val t0 = System.nanoTime(); private var written = 0L
        @Volatile var held = -1; @Volatile var most = 0; @Volatile override var dry = 0
        private fun played() = (System.nanoTime() - t0) * sr / 1_000_000_000
        private fun waiting() = maxOf(0L, written - played()).toInt()
        override fun hold(ahead: Int) {
            held = ahead
            if (ahead in 1 until needs) dry++ // this card can't do with less than it [needs]
            if (ahead > 0) while (waiting() > ahead) Thread.sleep(1)
        }
        override fun write(sound: FloatArray): Boolean {
            while (waiting() > room) Thread.sleep(1)
            written = maxOf(written, played()) + sound.size / 2; most = maxOf(most, waiting()); return true
        }
        override fun close(lost: Boolean) {}
    }

    /** With an instrument in use little sound waits; without one, or on a slow device, there's more in store. */
    @Test fun lessSoundWaitsWhileSomebodyPlays() {
        val m = mixer(); val card = Card(44100, 2048, needs = 0)
        val p = Player(m, 256) { card }
        p.start(); wait("it fills up") { card.most > 1700 }
        assertEquals(-1, card.held, "nobody plays: as before")
        m.keysOpen = true; wait("it holds back") { card.held == 768 }
        Thread.sleep(80); card.most = 0; Thread.sleep(150)
        assertTrue(card.most <= 768 + 256, "${card.most} frames wait")
        m.keysOpen = false; wait("in store again") { card.held == 0 && card.most > 1700 }
        p.stop()
        val slow = Card(44100, 2048, needs = 1200)
        m.midiInUse = true
        val q = Player(m, 256) { slow }
        q.start(); wait("a slow one gets more") { slow.held >= 1200 }
        Thread.sleep(60); assertEquals(1280, slow.held, "and no more than it needs")
        q.stop()
    }

    @Test fun theMusicWaitsForALostOutput() {
        val m = mixer(); val written = AtomicInteger(); val outs = ArrayList<Out>(); val tries = AtomicInteger()
        val gone = java.util.concurrent.atomic.AtomicBoolean()
        val p = Player(m, 441, retryMs = 5) {
            tries.incrementAndGet()
            if (gone.get()) throw IllegalStateException("no output")
            Out(if (outs.isEmpty()) 50 else Int.MAX_VALUE, written).also { outs += it; if (outs.size == 1) gone.set(true) }
        }
        p.start()
        wait("the output is lost") { tries.get() > 5 }
        assertEquals(true, outs[0].closed); assertEquals(50, written.get()); assertNotNull(p.problem)
        // Half a second of sound was played, and the song stands there (the block that didn't get out counts too).
        assertEquals(0.51, m.decks[0].positionSec, 0.011); assertTrue(m.decks[0].playing)
        val was = m.decks[0].positionSec; Thread.sleep(60); assertEquals(was, m.decks[0].positionSec)
        gone.set(false)
        wait("it plays on") { written.get() > 80 }
        assertNull(p.problem); assertEquals(2, outs.size)
        p.stop()
        assertEquals(false, outs[1].closed); assertEquals(0f, outs[1].last, "it faded out")
        val end = written.get(); Thread.sleep(20); assertEquals(end, written.get(), "nothing more after stop")
        assertEquals((end + 1) * 0.01, m.decks[0].positionSec, 0.011, "nothing was skipped")
    }

    /** A moment without memory (somebody picked a mix that's far too long) doesn't end the music. */
    @Test fun aMomentWithoutMemory() {
        val m = mixer(); val written = AtomicInteger(); val full = java.util.concurrent.atomic.AtomicBoolean(true)
        m.tap = { _, _ -> if (written.get() == 20 && full.getAndSet(false)) throw OutOfMemoryError("test") }
        val p = Player(m, 441, retryMs = 5) { Out(Int.MAX_VALUE, written) }
        p.start(); wait("the music goes on") { written.get() > 60 }; p.stop()
    }

    /** It can be started again after it was stopped, and starting it twice doesn't play twice. */
    @Test fun startAndStop() {
        val m = mixer(); val written = AtomicInteger(); val opened = AtomicInteger()
        val p = Player(m, 441) { opened.incrementAndGet(); Out(Int.MAX_VALUE, written) }
        p.stop()
        p.start(); p.start(); wait("sound") { written.get() > 5 }; assertEquals(1, opened.get())
        p.stop(); p.start(); val n = written.get(); wait("sound again") { written.get() > n + 5 }; assertEquals(2, opened.get())
        p.stop()
    }
}
