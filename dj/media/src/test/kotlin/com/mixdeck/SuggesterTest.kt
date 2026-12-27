package com.mixdeck

import com.mixdeck.engine.Analyzer
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.OldBeats
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.ShortArrayPcm
import com.mixdeck.engine.TrackAnalysis
import java.io.File
import java.nio.file.Files
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

/** Songs saved by older versions, a full phone, and fixes made by hand: listening to a song again keeps what must be kept. */
class SuggesterTest {
    private val dir = Files.createTempDirectory("mixdeck").toFile()
    private val store = TrackStore(dir)
    private val suggester = Suggester(store) { _, _ -> error("not needed") }

    /** 40 seconds of drums at 120 beats a minute from 0.3 s on, and a bass line. */
    private val song: Pcm = run {
        val sr = 44100; val r = Random(2)
        val x = FloatArray(sr * 40) { i ->
            val t = i.toDouble() / sr - 0.3
            if (t < 0) 0f else {
                val b = (t / 0.5).toInt(); val u = t - b * 0.5; val h = t % 0.25
                (0.6 * sin(2 * PI * (50 + 80 * exp(-u * 40)) * u) * exp(-u * 9) + (if (b % 2 == 1) 0.35 * r.nextDouble(-1.0, 1.0) * exp(-u * 18) else 0.0) +
                    0.1 * r.nextDouble(-1.0, 1.0) * exp(-h * 60) + 0.12 * sin(2 * PI * (if (b / 8 % 2 == 0) 110 else 82) * t)).toFloat()
            }
        }
        ShortArrayPcm.fromFloats(x, x, sr)
    }
    private val old = OldBeats.find(song)

    /** Song [id] as versions before 1.123 saved it, with [bpm] and [first] in its file. */
    private fun savedBefore(id: String, bpm: Double = old.first, first: Double = old.second): Track {
        store.audioFile(id).writeText("x")
        val none = FloatArray(6000) { 0.5f }
        val t = Track(id, id, "Someone", "")
        store.save(t)
        store.saveAnalysis(t, TrackAnalysis(bpm, first, 150, none, none, none), -12.0, 40.0)
        return store.get(id)!!.copy(gridVersion = 0, gridFixed = false).also(store::save)
    }

    /** A mix of hours, too long to listen to: it still plays, as loud as it should, and so does the other deck. */
    @Test fun aSongTooLongToListenTo() {
        for (id in listOf("new", "from before")) {
            val full = java.util.concurrent.atomic.AtomicBoolean(true)
            val long = object : Pcm by song { override fun left(frame: Int): Float { if (full.getAndSet(false)) throw OutOfMemoryError("test"); return song.left(frame) } }
            val saved = if (id == "new") Track(id, id, "", "").also { store.audioFile(id).writeText("x"); store.save(it) } else savedBefore(id)
            val (t, a) = suggester.analyze(saved, long)
            assertEquals(Analyzer.loudnessDb(song), t.loudnessDb, 0.01, id); assertFalse(store.get(id)!!.hasGrid, "listened to again the next time")
            // The Suggested tab doesn't take it for a song without a beat: it hasn't been listened to.
            full.set(true); assertEquals(saved, Suggester(store) { _, _ -> long }.ensureFeatures(saved), id)
            val m = Mixer(44100); m.decks[0].load(song, a, "A", "", -14.0); m.decks[1].load(long, a, "B", "", t.loudnessDb); m.decks.forEach { it.play() }
            val out = FloatArray(512); repeat(200) { m.render(out, 256) }
            assertTrue(out.none { it.isNaN() } && out.any { abs(it) > 0.05f }, "both decks are heard")
            // Even if it couldn't be measured at all.
            m.decks[1].load(song, a, "B", "", Double.NaN); m.decks[1].play(); repeat(200) { m.render(out, 256) }; assertTrue(out.none { it.isNaN() })
        }
    }

    @Test fun whatWasPutRightByHandStays() {
        assertEquals(120.0, old.first, 0.1)
        val (plain, a) = suggester.analyze(savedBefore("plain"), song)
        assertFalse(plain.gridFixed); assertTrue(plain.hasGrid && plain.hasFeatures)
        assertEquals(120.0, a.bpm, 0.1); assertNotNull(a.map)
        assertEquals(plain, store.get("plain")!!.copy(timbre = plain.timbre))

        for ((id, by) in listOf("twice" to 2.0, "half" to 0.5)) {
            val (t, b) = suggester.analyze(savedBefore(id, old.first * by), song)
            assertTrue(t.gridFixed && t.hasGrid, id)
            assertEquals(120 * by, b.bpm, 0.1); assertEquals(120 * by, store.get(id)!!.bpm, 0.1)
            // Today's beats, at the user's tempo: one of them is where the drums start.
            val beat = b.beatAt(0.3)
            assertTrue(abs(beat - Math.round(beat)) * 60 / b.bpm < 0.02 || by < 1, "$beat")
        }

        val (moved, c) = suggester.analyze(savedBefore("moved", first = 5.05), song)
        assertTrue(moved.gridFixed && moved.hasGrid)
        assertEquals(5.05, c.firstBeatSec); assertEquals(5.05, store.get("moved")!!.firstBeatSec); assertEquals(old.first, c.bpm)
        assertNotNull(c.map, "the parts are found around the user's beat 1")
        // And it stays like that when a later version listens again.
        val again = store.get("moved")!!.copy(gridVersion = 1).also(store::save)
        assertEquals(5.05, suggester.analyze(again, song).second.firstBeatSec)
    }

    @Test fun aFixMadeWhileItListensStays() {
        val t = savedBefore("now")
        var done = false
        val (after, a) = suggester.analyze(t, song) { p ->
            if (p > 0.3f && !done) { done = true; store.updateGrid("now", store.loadAnalysis(t)!!.withBpm(240.0, 1.234)) }
        }
        assertTrue(done && after.gridFixed)
        assertEquals(240.0, a.bpm); assertEquals(1.234, a.firstBeatSec); assertEquals(240.0, store.get("now")!!.bpm)
    }

    /** The BPM was put right already, and it's being listened to again for that, when beat 1 is put right too. */
    @Test fun aSecondFixWhileItListensStaysToo() {
        savedBefore("two").let { store.updateGrid("two", store.loadAnalysis(it)!!.withBpm(240.0)) }
        val t = store.get("two")!!
        assertTrue(t.gridFixed && !t.hasGrid)
        var done = false
        val (after, a) = suggester.analyze(t, song) { p ->
            if (p > 0.3f && !done) { done = true; store.updateGrid("two", store.loadAnalysis(t)!!.withBpm(240.0, 1.234)) }
        }
        assertTrue(done && after.gridFixed)
        assertEquals(240.0, a.bpm); assertEquals(1.234, a.firstBeatSec); assertEquals(1.234, store.get("two")!!.firstBeatSec)
    }

    @Test fun aFullPhoneStillPlaysItsSongs() {
        val t = savedBefore("full")
        val before = File(dir, "tracks/full.json").readText()
        // Nothing can be written: something is in the way of every new file.
        for (x in listOf("json", "wave", "grid")) File(dir, "tracks/full.$x.tmp/in the way").mkdirs()
        val (after, a) = suggester.analyze(t, song)
        assertEquals(120.0, a.bpm, 0.1); assertNotNull(a.map); assertNotNull(a.key ?: after.energy)
        assertTrue(after.hasGrid && after.hasFeatures)
        assertEquals(before, File(dir, "tracks/full.json").readText(), "what was saved is still there")
        assertNotNull(store.loadAnalysis(store.get("full")!!))
    }

    @Test fun aSongFileLeftEmptyIsFetchedAgain() {
        val t = savedBefore("empty")
        assertTrue(store.has("empty"))
        File(dir, "tracks/empty.json").writeText("")
        assertFalse(store.has("empty"))
        store.save(t)
        assertTrue(store.has("empty"))
        assertTrue(File(dir, "tracks").list()!!.none { it.endsWith(".tmp") })
    }
}
