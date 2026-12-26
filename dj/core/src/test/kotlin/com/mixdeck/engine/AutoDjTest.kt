package com.mixdeck.engine

import com.mixdeck.engine.SongMap.Kind
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

/** Auto DJ keeps the music going: finds, waits for the right place, blends, and so on. */
class AutoDjTest {
    private val sr = 44100
    private val block = 512
    private val pcm = FloatArray(sr * 48) { (sin(2 * PI * 220 * it / sr) * 0.2).toFloat() }.let { ShortArrayPcm.fromFloats(it, it, sr) }

    /** 48 s at 120 BPM: 24 bars, the outro from bar 16. */
    private fun song(map: Boolean = true): TrackAnalysis {
        val e = FloatArray(48 * 150) { 0.5f }
        val on = FloatArray(24) { 0.8f }
        val m = SongMap(0, on, on, on, FloatArray(24), listOf(SongMap.Section(Kind.INTRO, 0, 4), SongMap.Section(Kind.PEAK, 4, 16), SongMap.Section(Kind.OUTRO, 16, 24)))
        return TrackAnalysis(120.0, 0.0, 150, e, FloatArray(e.size), FloatArray(e.size), map = m.takeIf { map })
    }

    private inner class Rig(val songs: MutableList<TrackAnalysis>) : AutoDj.Host {
        val mixer = Mixer(sr).apply { autoMix.bars = 4 }
        val dj = AutoDj(mixer, this)
        val said = ArrayList<String>()
        val asked = ArrayList<Pair<Int, Int?>>()
        private val heard = arrayOfNulls<Pcm>(2)
        private var n = 0
        private var ms = 0L
        private val buf = FloatArray(block * 2)

        fun load(k: Int, a: TrackAnalysis) {
            n++
            synchronized(mixer.lock) { mixer.decks[k].load(ShortArrayPcm.fromFloats(FloatArray(pcm.frames) { pcm.left(it) }, FloatArray(pcm.frames) { pcm.right(it) }, sr), a, "Song $n", "", -14.0) }
        }
        override fun findSong(onto: Int, after: Int?): Boolean {
            asked += onto to after
            if (songs.isEmpty()) return false
            load(onto, songs.removeAt(0)); return true
        }
        override fun coming(deck: Int) = false
        override fun fresh(deck: Int) = mixer.decks[deck].pcm !== heard[deck]
        override fun say(text: String, deck: Int) { said += text }

        /** Runs the mixer for [sec] seconds with Auto DJ looking ten times a second; [each] after every look. */
        fun run(sec: Double, each: () -> Unit = {}) {
            var next = 0.0; var t = 0.0
            while (t < sec) {
                if (t >= next) { for (k in 0..1) if (mixer.decks[k].playing) heard[k] = mixer.decks[k].pcm; if (dj.on) dj.tick(ms); each(); next += 0.1; ms += 100 }
                mixer.render(buf, block); t += block / sr.toDouble()
            }
        }
        /** On, without its own thread: the test looks for it. */
        fun switchOn() { dj.start(); val f = AutoDj::class.java.getDeclaredField("thread").apply { isAccessible = true }; (f.get(dj) as Thread).let { f.set(dj, null); it.interrupt(); it.join() } }
    }

    @Test fun keepsTheMusicGoing() {
        val r = Rig(MutableList(3) { song() })
        r.load(0, song()); r.mixer.decks[0].play()
        r.switchOn()
        val outs = ArrayList<Double>()
        var wasIdle = true; var quiet = 0
        r.run(48.0 * 3) {
            val am = r.mixer.autoMix
            if (am.state == AutoMix.State.RUNNING && wasIdle) outs += am.plan!!.outBeat
            wasIdle = am.state != AutoMix.State.RUNNING
            if (r.mixer.decks.none { it.playing }) quiet++
        }
        assertTrue(outs.size >= 3, "blends: $outs")
        assertTrue(outs.all { it == 64.0 }, "each at the outro (bar 16): $outs")
        assertEquals(0, quiet, "never silent")
        assertEquals(listOf(1 to 0, 0 to 1, 1 to 0), r.asked.take(3).map { it.first to it.second })
        assertTrue(r.said.first().startsWith("Auto DJ: Song 2 comes in in 0:3"), r.said.toString())
    }

    @Test fun startsFromNothing() {
        val r = Rig(MutableList(2) { song() })
        r.switchOn()
        r.run(3.0)
        assertTrue(r.mixer.decks[0].playing); assertEquals(0 to null, r.asked.first())
        assertEquals(-1f, r.mixer.crossfader)
        assertNotNull(r.dj.secondsToMix()).let { assertTrue(abs(it - 29.5) < 1.5, "in $it s") }
    }

    @Test fun withNothingToChooseFromItSaysSoAndStops() {
        val r = Rig(mutableListOf())
        r.switchOn(); r.run(0.5)
        assertFalse(r.dj.on); assertEquals(1, r.said.size); assertTrue("first song" in r.said[0])
    }

    /** Songs whose parts aren't known still blend before the end. */
    @Test fun withoutPartsItBlendsBeforeTheEnd() {
        val r = Rig(mutableListOf(song(map = false)))
        r.load(0, song(map = false)); r.mixer.decks[0].play()
        r.switchOn()
        r.run(50.0)
        assertTrue(r.mixer.decks[1].playing); assertFalse(r.mixer.decks[0].playing)
    }

    /** The DJ goes early with MIX, and Auto DJ carries on from there; off, nothing more happens. */
    @Test fun theDjCanStepIn() {
        val r = Rig(MutableList(3) { song() })
        r.load(0, song()); r.mixer.decks[0].play()
        r.switchOn()
        r.run(5.0)
        synchronized(r.mixer.lock) { r.mixer.mixPressed() }
        r.run(18.0)
        assertTrue(r.mixer.decks[1].playing); assertFalse(r.mixer.decks[0].playing); assertEquals(AutoDj.State.WAITING, r.dj.state)
        assertTrue(r.mixer.decks[0].loaded && r.asked.size == 2)
        r.dj.stop()
        r.run(60.0)
        assertFalse(r.mixer.decks[0].playing); assertFalse(r.mixer.decks[1].playing); assertEquals(2, r.asked.size)
    }
}
