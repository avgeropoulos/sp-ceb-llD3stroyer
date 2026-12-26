package com.mixdeck

import com.mixdeck.engine.Pcm
import com.mixdeck.engine.ShortArrayPcm
import java.io.File
import java.nio.file.Files
import java.util.concurrent.CancellationException
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.pow
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue

/** What a quick look makes of a piece cut from the start and the body of a song. */
class QuickLookTest {
    private val dir: File = Files.createTempDirectory("quicklook").toFile()
    private val sr = 22050

    /** Drums at [bpm] under chords in A minor, [sec] seconds; without [drums] only a quiet held note, like an intro. */
    private fun music(sec: Int, bpm: Double, drums: Boolean, root: Int = 57): FloatArray {
        val chords = listOf(intArrayOf(0, 3, 7), intArrayOf(5, 8, 12), intArrayOf(7, 11, 14), intArrayOf(0, 3, 7))
        val beat = 60 / bpm
        return FloatArray(sec * sr) { i ->
            val t = i.toDouble() / sr
            if (!drums) return@FloatArray (0.02 * sin(2 * PI * 220 * t)).toFloat()
            val tb = t % beat
            var s = 0.7 * sin(2 * PI * (50 * tb + 2 * (1 - exp(-tb * 30)))) * exp(-tb * 10)
            for (n in chords[(t / (4 * beat)).toInt() % 4]) s += 0.06 * sin(2 * PI * 440 * 2.0.pow((root + n - 69) / 12.0) * t)
            s.toFloat()
        }
    }

    private fun look(start: FloatArray, body: FloatArray, bodySec: Double = start.size.toDouble() / sr): Pair<com.mixdeck.engine.TrackProfile, QuickLook> {
        val pcm: Pcm = (start + body).let { ShortArrayPcm.fromFloats(it, it, sr) }
        val q = QuickLook(File(dir, "cache"), decode = { _, _ -> pcm }, fetch = { _, f, _ -> f.writeText("piece"); bodySec }, cache = QuickCache(File(dir, "q${dir.list()!!.size}.json")))
        return q.analyse(YtResult("https://www.youtube.com/watch?v=abcdefghijk", "abcdefghijk", "Song", "Artist", 240)) { false } to q
    }

    @Test fun theTempoIsTheBodys() {
        // The start plays at another tempo (or simply not in step with the body: the middle is missing).
        val (p, _) = look(music(20, 97.0, drums = true), music(60, 124.0, drums = true))
        assertEquals(124.0, p.bpm, 0.5)
        assertEquals("yt_abcdefghijk", p.id); assertEquals(240.0, p.durationSec, "the song's length, not the piece's")
    }

    @Test fun aQuietIntroDoesntHideTheSong() {
        val intro = music(20, 124.0, drums = false); val body = music(60, 124.0, drums = true)
        val (p, _) = look(intro, body)
        assertEquals(124.0, p.bpm, 0.5)
        assertEquals(8, p.key?.camelotNumber, "A minor: ${p.key} (${p.keyConfidence})")
        val whole = look(FloatArray(0), body).first
        assertTrue(kotlin.math.abs(whole.energy - p.energy) < 1.0, "${p.energy} of the body's ${whole.energy}")
    }

    @Test fun aShortBodyIsHeardWithTheStart() {
        // A decoder that stopped early: too little of the body for a tempo of its own.
        val (p, _) = look(music(20, 124.0, drums = true), music(8, 124.0, drums = true))
        assertEquals(124.0, p.bpm, 1.0)
    }

    @Test fun thePieceIsGoneAfterwards() {
        val (_, q) = look(FloatArray(0), music(30, 124.0, drums = true))
        assertTrue(File(dir, "cache").listFiles()!!.none { it.name.startsWith("look_") })
        assertTrue(q.cached("abcdefghijk") != null)
        val stop = QuickLook(File(dir, "cache"), decode = { _, _ -> error("not reached") }, fetch = { _, f, c -> f.writeText("x"); if (c()) throw CancellationException(); 0.0 },
            cache = QuickCache(File(dir, "stop.json")))
        assertFailsWith<CancellationException> { stop.analyse(YtResult("u", "stopped0001", "S", "A", 200)) { true } }
        assertTrue(File(dir, "cache").listFiles()!!.none { it.name.startsWith("look_") })
        assertEquals(null, stop.cached("stopped0001"))
    }
}
