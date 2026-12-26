package com.mixdeck.engine

import java.io.ByteArrayOutputStream
import java.io.DataOutputStream
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.log10
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

private fun pcm(seconds: Double, sr: Int, f: (Double) -> Double): ShortArrayPcm {
    val x = FloatArray((seconds * sr).toInt()) { f(it.toDouble() / sr).toFloat() }
    return ShortArrayPcm.fromFloats(x, x, sr)
}

class MelTest {
    @Test fun aToneShowsInItsBandAtItsLoudness() {
        for (f in doubleArrayOf(110.0, 440.0, 3000.0)) {
            val m = Mel(44100).of(pcm(2.0, 44100) { 0.5 * sin(2 * PI * f * it) })
            val loudest = m.indices.maxByOrNull { m[it][50] }!!
            // Every band's middle, from the tones that peak in it.
            val lower = Mel(44100).of(pcm(1.0, 44100) { 0.5 * sin(2 * PI * f * 0.8 * it) }).let { q -> q.indices.maxByOrNull { q[it][25] }!! }
            assertTrue(loudest > lower, "$f Hz is above ${f * 0.8} Hz")
            assertTrue(m[loudest][50] > m[(loudest + 20) % Mel.BANDS][50] + 2, "$f Hz stands out")
        }
        // Twice as loud: 6 dB more.
        val a = Mel(44100).of(pcm(1.0, 44100) { 0.2 * sin(2 * PI * 440 * it) }); val b = Mel(44100).of(pcm(1.0, 44100) { 0.4 * sin(2 * PI * 440 * it) })
        val k = a.indices.maxByOrNull { a[it][25] }!!
        assertEquals(6.0, 20 * log10(Mel.amplitude(b[k][25]) / Mel.amplitude(a[k][25])), 0.2)
    }

    @Test fun otherSampleRatesLookTheSame() {
        fun song(sr: Int) = Mel(sr).of(pcm(3.0, sr) { t -> 0.3 * sin(2 * PI * 220 * t) + 0.2 * sin(2 * PI * 1500 * t) * exp(-(t % 0.5) * 8) })
        val a = song(44100)
        for (sr in intArrayOf(48000, 22050, 32000)) {
            val b = song(sr)
            var d = 0.0; var n = 0
            for (band in 0 until 100) for (t in 10 until 140) if (a[band][t] > 1f) { d += abs(a[band][t] - b[band][t]); n++ }
            assertTrue(n > 1000 && d / n < 0.25, "$sr Hz differs by ${d / n}")
        }
    }

    @Test fun framesAreFiftyASecond() {
        val m = Mel(44100).of(pcm(4.0, 44100) { t -> if (t in 2.0..2.01) 0.8 * sin(2 * PI * 1000 * t) else 0.0 })
        assertEquals(201, m[0].size)
        val loudest = m[0].indices.maxByOrNull { t -> m.sumOf { it[t].toDouble() } }!!
        assertEquals(100.0, loudest.toDouble(), 1.0)
    }
}

class SoundNetTest {
    /** A network file: per layer (inputs, outputs, taps, dilation) with weights by output, input, tap. */
    private fun file(bands: Int, vararg layers: Triple<IntArray, FloatArray, FloatArray>) = ByteArrayOutputStream().also { o ->
        DataOutputStream(o).run {
            writeInt(0x4D584E32); writeInt(bands); writeInt(0); writeInt(layers.size)
            for ((s, w, b) in layers) {
                for (x in s) writeInt(x)
                val each = s[0] * s[2]
                for (c in 0 until s[1]) {
                    val top = (0 until each).maxOf { abs(w[c * each + it]) }.coerceAtLeast(1e-9f)
                    writeFloat(top)
                    for (j in 0 until each) writeShort(Math.round(w[c * each + j] / top * 32767))
                }
                for (x in b) writeFloat(x)
            }
        }
    }.toByteArray()

    private fun logit(p: Float) = Math.log(p / (1.0 - p))

    @Test fun readsAFileAndDoesItsSums() {
        val net = SoundNet.load(file(2,
            Triple(intArrayOf(2, 1, 1, 1), floatArrayOf(1f, 0.5f), floatArrayOf(-1f)), // relu(a + b/2 - 1)
            Triple(intArrayOf(1, 1, 3, 2), floatArrayOf(1f, 0f, -0.5f), floatArrayOf(0f)), // h + relu(h[t-2] - h[t+2]/2)
            Triple(intArrayOf(1, 1, 1, 1), floatArrayOf(1f), floatArrayOf(0.25f)),
        ).inputStream())
        val a = floatArrayOf(0f, 3f, 0f, 1f, 5f, 2f, 0f); val b = floatArrayOf(0f, 2f, 4f, 0f, 0f, 2f, 1f)
        val h = FloatArray(7) { maxOf(0f, a[it] + b[it] / 2 - 1) }
        val out = net.run(arrayOf(a, b))[0]
        for (t in 0 until 7) {
            val r = (if (t >= 2) h[t - 2] else 0f) - 0.5f * (if (t + 2 < 7) h[t + 2] else 0f)
            assertEquals(h[t] + maxOf(0f, r) + 0.25, logit(out[t]), 0.002, "moment $t")
        }
    }

    @Test fun refusesAnythingElse() {
        assertTrue(runCatching { SoundNet.load(byteArrayOf(1, 2, 3, 4, 5, 6, 7, 8).inputStream()) }.isFailure)
    }

    @Test fun longSongsGoThroughInPiecesWithoutASeam() {
        val net = SoundNet.resource("beats.net")
        val rnd = Random(4)
        // Something with a pulse, longer than one piece (4 minutes).
        val n = 14_000
        val x = Array(Mel.BANDS) { b -> FloatArray(n) { t -> (if (t % 25 < 2) 4f else 1f) * (0.5f + 0.5f * b / Mel.BANDS) + rnd.nextFloat() * 0.3f } }
        val whole = net.run(x)
        // The same music around the seam at 12,000, with the seam somewhere else.
        val from = 8_500
        val part = net.run(Array(Mel.BANDS) { b -> x[b].copyOfRange(from, n) })
        for (o in 0 until net.outputs) for (t in 11_000 until 13_000) assertEquals(whole[o][t], part[o][t - from], 2e-3f, "output $o at $t")
    }

    @Test fun shippedNetworksAreThere() {
        assertEquals(2, SoundNet.resource("beats.net").outputs)
        val parts = SoundNet.resource("parts.net")
        assertTrue(parts.outputs >= 2 && parts.rate in 5.0..50.0)
    }
}

class BeatFinderTest {
    /** The beats in [beat], with hits in the music at [music] (at every beat found when left out). */
    private fun track(beat: FloatArray, music: FloatArray = beat) = BeatFinder.track(beat, Array(Mel.BANDS) { music })

    /** What the network would answer for beats at [times]: sharp hits, with [weak] of them hardly heard. */
    private fun heard(times: List<Double>, seconds: Double, level: (Int) -> Float = { 0.9f }): FloatArray {
        val a = FloatArray((seconds * Mel.FPS).toInt()) { 0.01f }
        for ((i, t) in times.withIndex()) {
            val c = t * Mel.FPS
            for (f in (c - 2).toInt()..(c + 2).toInt()) if (f in a.indices) a[f] = maxOf(a[f], (level(i) * exp(-(f - c) * (f - c) / 0.8)).toFloat())
        }
        return a
    }

    private fun even(bpm: Double, seconds: Double, first: Double = 0.4) = generateSequence(first) { it + 60 / bpm }.takeWhile { it < seconds }.toList()

    @Test fun keepsCountingThroughABreak() {
        val t = even(128.0, 90.0)
        val got = track(heard(t, 90.0) { if (it in 60..90) 0.02f else 0.9f })
        assertEquals(t.size.toDouble(), got.size.toDouble(), 1.0)
        for (x in t) assertTrue(got.any { abs(it - x) < 0.03 }, "a beat at $x")
    }

    @Test fun followsABandThatSpeedsUp() {
        val t = ArrayList<Double>(); var now = 0.5
        while (now < 80) { t += now; now += 60 / (110 + now * 0.15) }
        val got = track(heard(t, 80.0))
        for (x in t) assertTrue(got.any { abs(it - x) < 0.03 }, "a beat at $x")
    }

    @Test fun slowBeatsAreEveryOtherOne() {
        val got = track(heard(even(56.0, 60.0), 60.0))
        assertEquals(112.0, 60 * (got.size - 1) / (got.last() - got.first()), 0.5)
    }

    @Test fun countsBarsAndSurvivesALostBeat() {
        val t = even(120.0, 100.0)
        val beat = heard(t, 100.0)
        val bar = heard(t.filterIndexed { i, _ -> i % 4 == 2 }, 100.0) { if (it % 5 == 0) 0.1f else 0.7f }
        val b = BeatFinder.bars(t.toDoubleArray(), beat, bar)
        assertEquals(4, b.beatsPerBar)
        for (i in t.indices) assertEquals(Math.floorMod(i - 2, 4), b.place[i], "beat $i")
        assertEquals(2, BeatFinder.phaseOf(b))
        // One beat too many in the middle: the count starts again after it.
        val odd = t.take(100) + t.drop(100).map { it + 0.25 } // (a stumble: from here on everything is half a beat late)
        val bars = odd.indices.filter { if (it < 101) it % 4 == 0 else it % 4 == 1 }.map { odd[it] }
        val c = BeatFinder.bars(odd.toDoubleArray(), heard(odd, 101.0), heard(bars, 101.0))
        assertEquals(0, c.place[96]); assertEquals(0, c.place[105])
    }

    @Test fun hearsAWaltz() {
        val t = even(150.0, 60.0)
        val b = BeatFinder.bars(t.toDoubleArray(), heard(t, 60.0), heard(t.filterIndexed { i, _ -> i % 3 == 0 }, 60.0))
        assertEquals(3, b.beatsPerBar)
    }

    @Test fun noiseIsNoBeat() {
        val rnd = Random(9)
        val flat = FloatArray(60 * Mel.FPS) { 0.2f + 0.25f * rnd.nextFloat() }
        val t = track(flat)
        assertFalse(BeatFinder.bars(t, flat, flat).real)
        assertFalse(BeatFinder.bars(DoubleArray(0), FloatArray(0), FloatArray(0)).real)
        val beats = heard(even(124.0, 60.0), 60.0)
        assertTrue(BeatFinder.bars(track(beats), beats, beats).real)
    }

    @Test fun steadySongsGetOneTempoOnTheAttacks() {
        val pcm = synthBeat(124.0, 60.0, offsetSec = 0.313)
        // The tracker is a little off and jittery, as it is in life.
        val rnd = Random(2)
        val t = even(124.0, 60.0, 0.313).map { it + 0.012 + rnd.nextDouble(-0.01, 0.01) }.toDoubleArray()
        val g = assertNotNull(BeatFinder.settle(BeatFinder.Tracked(t, IntArray(t.size) { (it + 1) % 4 }, 4, 0.9, 8.0), Attacks(pcm), 60.0))
        assertEquals(124.0, g.bpm, 0.0); assertNull(g.beats)
        // Beat 0 starts a bar, on the kick to a few ms.
        val beats = (g.firstBeatSec - 0.313) * 124 / 60
        assertEquals(3.0, beats, 0.012)
    }

    @Test fun aMovingTempoKeepsEveryBeat() {
        val t = ArrayList<Double>(); var now = 0.5
        while (now < 60) { t += now; now += 60 / (100 + 6 * sin(now / 6)) }
        val x = FloatArray(60 * 44100)
        for (b in t) for (i in 0 until 2000) { val k = (b * 44100).toInt() + i; if (k < x.size) x[k] = (sin(i * 0.05) * exp(-i / 500.0)).toFloat() * 0.8f }
        val g = assertNotNull(BeatFinder.settle(BeatFinder.Tracked(t.toDoubleArray(), IntArray(t.size) { it % 4 }, 4, 0.9, 8.0), Attacks(ShortArrayPcm.fromFloats(x, x, 44100)), 60.0))
        val beats = assertNotNull(g.beats)
        for (b in t) assertTrue(beats.any { abs(it - b) < 0.02 }, "a beat at $b")
        assertEquals(t[0], beats[g.beatZero], 0.02)
    }
}

class SongMapperTest {
    private class Part(val bars: Int, val level: Float, val voice: Float, val drums: Float, val low: Float)

    /** A made-up song at 120 BPM, starting at 0: its spectrogram, what was heard in it, and its grid. */
    private fun map(vararg parts: Part): SongMap {
        val bar = 2 * Mel.FPS
        val n = parts.sumOf { it.bars } * bar
        val rnd = Random(5)
        val mel = Array(Mel.BANDS) { FloatArray(n) }; val heard = Array(3) { FloatArray(n) }
        var t = 0
        for ((k, p) in parts.withIndex()) repeat(p.bars * bar) {
            for (b in 0 until Mel.BANDS) {
                val on = if (b < 5) p.low else p.level
                mel[b][t] = maxOf(0f, on * (1 + 0.1f * sin(b * 0.2 + k).toFloat()) + (if (p.drums > 0.5f && t % 25 < 2) 0.8f else 0f) + rnd.nextFloat() * 0.1f)
            }
            heard[0][t] = p.voice * (0.8f + 0.2f * rnd.nextFloat()); heard[1][t] = p.drums * (0.8f + 0.2f * rnd.nextFloat())
            t++
        }
        val e = FloatArray(0)
        return SongMapper.map(mel, heard, Mel.FPS.toDouble(), TrackAnalysis(120.0, 0.0, 150, e, e, e), n / Mel.FPS.toDouble())!!
    }

    @Test fun findsThePartsOfASong() {
        val m = map(
            Part(8, 3.0f, 0f, 0.05f, 1f), // intro: no drums, no bass
            Part(16, 4.2f, 0.7f, 0.8f, 4f), // verse
            Part(16, 5.4f, 0.8f, 0.8f, 5f), // chorus
            Part(8, 3.2f, 0.1f, 0.05f, 1f), // break
            Part(16, 5.4f, 0.8f, 0.8f, 5f), // chorus
            Part(8, 4.0f, 0f, 0.8f, 4f), // outro
        )
        assertEquals(listOf("INTRO 0-8", "VERSE 8-24", "PEAK 24-40", "BREAK 40-48", "PEAK 48-64", "OUTRO 64-72"),
            m.sections.map { "${it.kind} ${it.start}-${it.end}" })
        assertTrue(m.vocalsAt(30) > 0.8f && m.vocalsAt(4) < 0.2f && m.vocalsAt(68) < 0.2f)
        assertTrue(m.drumsAt(12) > 0.8f && m.drumsAt(43) < 0.2f)
        assertTrue(m.bassAt(30) > 0.8f && m.bassAt(43) < 0.2f)
        assertTrue(m.loudAt(30) > m.loudAt(12) && m.loudAt(12) > m.loudAt(43))
    }

    @Test fun silenceAroundTheSongIsNotAPart() {
        val m = map(Part(3, 0f, 0f, 0f, 0f), Part(16, 5f, 0f, 0.8f, 5f), Part(16, 4f, 0f, 0.8f, 4f), Part(16, 5f, 0f, 0.8f, 5f), Part(5, 0f, 0f, 0f, 0f))
        assertEquals(SongMap.Kind.INTRO, m.sections.first().kind); assertEquals(3, m.sections.first().end)
        assertEquals(SongMap.Kind.OUTRO, m.sections.last().kind); assertEquals(51, m.sections.last().start)
        assertTrue(m.sections.zipWithNext().all { (a, b) -> a.end == b.start }, "no gaps")
    }

    @Test fun nothingToSayWithoutABeat() {
        val e = FloatArray(0)
        assertNull(SongMapper.map(Array(Mel.BANDS) { FloatArray(100) }, Array(3) { FloatArray(100) }, 50.0, TrackAnalysis(0.0, 0.0, 150, e, e, e), 2.0))
    }
}
