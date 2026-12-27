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

    /** [bars] bars at [bpm] (24 at 120 BPM: 48 s), the last third its outro. */
    private fun song(map: Boolean = true, bars: Int = 24, bpm: Double = 120.0): TrackAnalysis {
        val e = FloatArray((bars * 240 / (if (bpm > 0) bpm else 120.0)).toInt() * 150) { 0.5f }
        val on = FloatArray(bars) { 0.8f }
        val m = SongMap(0, on, on, on, FloatArray(bars), listOf(SongMap.Section(Kind.INTRO, 0, 4), SongMap.Section(Kind.PEAK, 4, bars * 2 / 3), SongMap.Section(Kind.OUTRO, bars * 2 / 3, bars)))
        return TrackAnalysis(bpm, 0.0, 150, e, FloatArray(e.size), FloatArray(e.size), map = m.takeIf { map })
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
            val frames = a.peak.size / 150 * sr
            val x = FloatArray(frames) { pcm.left(it % pcm.frames) }
            synchronized(mixer.lock) { mixer.decks[k].load(ShortArrayPcm.fromFloats(x, x, sr), a, "Song $n", "", -14.0) }
        }
        override fun findSong(onto: Int, after: Int?): Boolean {
            asked += onto to after
            if (songs.isEmpty()) return false
            load(onto, songs.removeAt(0)); return true
        }
        override fun coming(deck: Int) = deck == onItsWay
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
        fun switchOn() = dj.start(ownThread = false)
        /** A song on its way to a deck, as the host says. */
        var onItsWay = -1
    }

    /** With no beat to go by there's no best place, so it says that the next song comes at the end, once. */
    @Test fun saysWhatComesWithoutABeat() {
        val r = Rig(mutableListOf(song(bpm = 0.0)))
        r.load(0, song()); r.mixer.decks[0].play()
        r.switchOn()
        assertTrue(r.dj.atWork)
        r.run(12.0)
        assertEquals(listOf("Auto DJ: next is Song 2, when this song ends"), r.said)
        r.run(45.0)
        assertTrue(r.mixer.decks[1].playing); assertFalse(r.mixer.decks[0].playing)
        assertEquals(1, r.said.count { "Song 2" in it })
    }

    /** A moment without memory (somebody picked a mix that's far too long) doesn't end it. */
    @Test fun aMomentWithoutMemory() {
        val r = Rig(mutableListOf()); val looks = java.util.concurrent.atomic.AtomicInteger()
        val host = object : AutoDj.Host by r { override fun coming(deck: Int): Boolean { if (looks.incrementAndGet() == 3) throw OutOfMemoryError("test"); return false } }
        val dj = AutoDj(r.mixer, host); dj.start()
        val until = System.nanoTime() + 10_000_000_000; while (looks.get() < 6) { check(System.nanoTime() < until) { "it stopped looking after ${looks.get()} times" }; Thread.sleep(10) }
        dj.stop()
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
        assertTrue(r.said.first().startsWith("Auto DJ: next is Song 2 in 0:3"), r.said.toString())
    }

    @Test fun startsFromNothing() {
        val r = Rig(MutableList(2) { song() })
        r.switchOn()
        r.run(3.0)
        assertTrue(r.mixer.decks[0].playing); assertEquals(0 to null, r.asked.first())
        assertEquals(-1f, r.mixer.crossfader)
        assertNotNull(r.dj.secondsToMix()).let { assertTrue(abs(it - 29.5) < 1.5, "in $it s") }
    }

    /** Nothing to start with: it says so, and takes over from the song the DJ loads. */
    @Test fun withNothingToChooseFromItWaitsForTheDj() {
        val r = Rig(mutableListOf())
        r.switchOn(); r.run(40.0)
        assertTrue(r.dj.on); assertEquals(1, r.said.size, "said once: ${r.said}"); assertTrue("first song" in r.said[0])
        assertTrue(r.asked.size in 2..4, "asked again now and then: ${r.asked.size}")
        r.load(1, song()); r.run(1.0)
        assertTrue(r.mixer.decks[1].playing); assertEquals(1f, r.mixer.crossfader)
    }

    /** With nothing playing, a song the DJ picked is waited for, whichever deck it's for. */
    @Test fun theDjsOwnFirstSongIsWaitedFor() {
        val r = Rig(mutableListOf(song()))
        r.onItsWay = 1
        r.switchOn(); r.run(3.0)
        assertTrue(r.asked.isEmpty(), "${r.asked}")
        r.load(1, song()); r.onItsWay = -1; r.run(0.5)
        assertTrue(r.mixer.decks[1].playing); assertFalse(r.mixer.decks[0].playing)
        assertEquals(listOf(0 to 1), r.asked.map { it.first to it.second }, "and the next one is found for the other deck")
    }

    /** A download that fails is followed by the next song soon, and a moment between two steps of a load isn't one. */
    @Test fun aSongThatNeverCameIsReplacedSoon() {
        val r = Rig(mutableListOf(song()))
        r.load(0, song()); r.mixer.decks[0].play()
        r.onItsWay = 1; r.switchOn(); r.run(2.0)
        r.onItsWay = -1; r.run(0.1); r.onItsWay = 1; r.run(2.0)
        assertTrue(r.asked.isEmpty(), "a moment without it: ${r.asked}")
        r.onItsWay = -1; r.run(2.5)
        assertEquals(listOf(1 to 0), r.asked.map { it.first to it.second })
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

    /** Stopping the music stops Auto DJ's hand too; ▶ goes on. */
    @Test fun stoppingTheMusicIsRespected() {
        val r = Rig(MutableList(3) { song() })
        r.load(0, song()); r.mixer.decks[0].play()
        r.switchOn(); r.run(6.0)
        r.mixer.decks[0].pause(); r.run(10.0)
        assertEquals(AutoDj.State.PAUSED, r.dj.state); assertTrue(r.mixer.decks.none { it.playing })
        assertEquals(1, r.said.count { "waits while the music is stopped" in it }); assertFalse(r.dj.atWork)
        r.mixer.decks[0].play(); r.run(40.0)
        assertTrue(r.mixer.decks[1].playing)
    }

    /** Stopped means stopped: another song on either deck, or none, doesn't start the music. ▶ does, or AUTO. */
    @Test fun loadingWhileStoppedStartsNothing() {
        for (what in listOf<(Rig) -> Unit>({ it.load(0, song()) }, { it.load(1, song()) }, { r -> synchronized(r.mixer.lock) { r.mixer.decks[0].eject() } })) {
            val r = Rig(MutableList(3) { song() })
            r.load(0, song()); r.mixer.decks[0].play()
            r.switchOn(); r.run(6.0)
            r.mixer.decks[0].pause(); r.run(1.0)
            what(r); r.run(5.0)
            assertTrue(r.mixer.decks.none { it.playing }); assertEquals(AutoDj.State.PAUSED, r.dj.state)
            r.dj.stop(); r.switchOn(); r.run(1.0)
            assertTrue(r.mixer.decks.any { it.playing })
        }
    }

    private fun Rig.untilArmed() { while (mixer.autoMix.state != AutoMix.State.ARMED) run(0.1) }

    /** The DJ calls a blend off: it isn't done there after all, but later in the song, or not at all. */
    @Test fun aBlendThatWasCalledOffComesLater() {
        val r = Rig(MutableList(3) { song(bpm = 124.0) })
        r.load(0, song(bars = 48)); r.mixer.decks[0].play() // 96 s, its outro at beat 128
        r.switchOn(); r.untilArmed()
        val places = arrayListOf(r.mixer.autoMix.plan!!.outBeat)
        while (true) {
            r.mixer.mixPressed(); r.run(0.5)
            assertEquals("MIX cancelled", r.mixer.autoMix.message); assertFalse(r.mixer.decks[1].playing)
            val p = r.dj.plan ?: break
            if (places.size == 1) assertTrue(r.said.last().startsWith("Auto DJ: later then, Song 2 in 0:"), r.said.last())
            places += p.outBeat
            r.untilArmed()
            assertEquals(p.outBeat, r.mixer.autoMix.plan!!.outBeat)
        }
        assertEquals(128.0, places[0]); assertTrue(places[1] >= 160, "$places"); assertTrue(places.size <= 4, "$places")
        assertTrue(places.zipWithNext().all { (a, b) -> b >= a + 16 }, "$places")
        // No place is left: the song plays to its end, and the next one starts there, as it was recorded.
        r.run(96 - r.mixer.decks[0].positionSec + 1) { assertEquals(AutoMix.State.IDLE, r.mixer.autoMix.state) }
        assertEquals("Auto DJ: Song 2 starts when this song ends", r.said.last { "Song 2" in it })
        val b = r.mixer.decks[1]
        assertTrue(b.playing); assertFalse(r.mixer.decks[0].playing); assertEquals(0f, b.eqLow); assertEquals(0.0, b.pitch, "MIX had it at 120 BPM")
    }

    /** Called off by hand before AUTO was switched on: that says nothing about where Auto DJ may go. And another song may go there too. */
    @Test fun aBlendCalledOffEarlierDoesntCount() {
        val r = Rig(MutableList(3) { song() })
        r.load(0, song(bars = 48)); r.load(1, song()); r.mixer.decks[0].play(); r.mixer.decks[0].seekFraction(116.0 / 192); r.run(0.2)
        r.mixer.mixPressed(); r.mixer.mixPressed()
        r.switchOn(); r.run(0.2)
        assertEquals(128.0, r.mixer.autoMix.plan?.outBeat ?: r.dj.plan!!.outBeat)
        r.untilArmed(); r.mixer.mixPressed()
        r.load(1, song()); r.run(0.2)
        assertEquals(128.0, r.mixer.autoMix.plan!!.outBeat, "the DJ didn't mind the place for this one")
    }

    /** Switched off: what Auto DJ got ready is called off, planned or not; what the DJ started goes on. */
    @Test fun offCallsOffOnlyItsOwn() {
        for (map in listOf(true, false)) {
            val r = Rig(MutableList(3) { song(map) })
            r.load(0, song(map)); r.mixer.decks[0].play()
            r.switchOn(); r.untilArmed()
            assertEquals(map, r.mixer.autoMix.plan != null)
            r.dj.stop()
            assertEquals(AutoMix.State.IDLE, r.mixer.autoMix.state)
            r.mixer.mixPressed(); r.switchOn(); r.run(0.2); r.dj.stop()
            assertEquals(AutoMix.State.ARMED, r.mixer.autoMix.state)
        }
    }

    /** After a gap the next song plays as it was recorded, whatever tempo and key a blend would have had it in. */
    @Test fun afterAGapSongsHaveTheirOwnTempo() {
        val r = Rig(mutableListOf(song()))
        r.load(0, song()); r.mixer.decks[0].play(); r.switchOn(); r.run(2.0)
        r.mixer.decks[1].apply { keyLock = true; pitch = 0.05; keyShift = 2 }
        r.mixer.decks[0].apply { seekFraction(1.0); pause() }; r.run(1.0) // it has ended
        assertTrue(r.mixer.decks[1].playing); assertEquals(0.0, r.mixer.decks[1].pitch); assertEquals(0, r.mixer.decks[1].keyShift)
    }

    /** Switched on with a song stopped part way: it goes on from there. */
    @Test fun carriesOnWithTheSongThatWasStopped() {
        val r = Rig(MutableList(3) { song() })
        r.load(1, song()); r.mixer.decks[1].play(); r.run(5.0); r.mixer.decks[1].pause()
        r.switchOn(); r.run(1.0)
        assertTrue(r.mixer.decks[1].playing); assertTrue(r.mixer.decks[1].positionSec > 5.0); assertEquals(1f, r.mixer.crossfader)
    }

    /** A song that ran out with nothing ready: the next one starts as soon as it's there. */
    @Test fun aLateSongStartsAsSoonAsItComes() {
        val r = Rig(mutableListOf(song()))
        r.load(0, song()); r.mixer.decks[0].play(); r.run(47.0)
        r.onItsWay = 1
        r.switchOn(); r.run(5.0)
        assertTrue(r.mixer.decks.none { it.playing }); assertTrue(r.asked.isEmpty())
        r.onItsWay = -1; r.load(1, song()); r.run(0.5)
        assertTrue(r.mixer.decks[1].playing); assertEquals(1f, r.mixer.crossfader)
    }

    /** The DJ picks another song: the one that waited doesn't start while the new one is on its way. */
    @Test fun anotherPickIsWaitedFor() {
        val r = Rig(mutableListOf(song()))
        r.load(0, song(bars = 48)); r.mixer.decks[0].play()
        r.switchOn(); r.run(2.0)
        r.mixer.decks[0].seekFraction(60.0 / 96); r.onItsWay = 1
        r.run(5.0) // past the outro at 64 s
        assertFalse(r.mixer.decks[1].playing); assertEquals(AutoMix.State.IDLE, r.mixer.autoMix.state)
        r.onItsWay = -1; r.load(1, song()); r.run(9.0)
        assertTrue(r.mixer.decks[1].playing); assertEquals("Song 3", r.mixer.decks[1].title)
    }

    /** The song is in a loop: when the next one comes depends on when the DJ leaves it, so that's when it says so. */
    @Test fun inALoopItWaitsToSayWhen() {
        val r = Rig(mutableListOf(song()))
        r.load(0, song()); r.mixer.decks[0].play(); r.run(1.0)
        r.mixer.decks[0].autoLoop(4.0, true)
        r.switchOn(); r.run(8.0)
        assertTrue(r.mixer.decks[1].loaded); assertTrue(r.said.isEmpty(), "${r.said}")
        r.mixer.decks[0].loopToggle(); r.run(1.0)
        assertEquals(1, r.said.size, "${r.said}"); assertTrue(Regex("Auto DJ: next is Song 2 in 0:\\d\\d, as the outro starts").matches(r.said[0]), r.said[0])
    }

    /** Off, it still knows the best place, without doing anything. */
    @Test fun advisesWithoutActing() {
        val r = Rig(mutableListOf())
        r.load(0, song()); r.load(1, song()); r.mixer.decks[0].play(); r.run(1.0)
        r.dj.advise()
        assertEquals(64.0, r.dj.plan!!.outBeat); assertEquals(0, r.dj.from); assertFalse(r.dj.on)
        assertTrue(abs(r.dj.secondsToMix()!! - 31.0) < 0.2)
        r.run(40.0) { r.dj.advise() }
        assertFalse(r.mixer.decks[1].playing); assertTrue(r.said.isEmpty())
        r.mixer.decks[0].pause(); r.dj.advise()
        assertEquals(null, r.dj.plan)
    }
}
