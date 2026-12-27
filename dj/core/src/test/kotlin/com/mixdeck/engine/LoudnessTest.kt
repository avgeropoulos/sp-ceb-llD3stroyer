package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class LoudnessTest {
    /** A 1 kHz tone on both sides: how many seconds at which level (dB of full scale), one after the other. */
    private fun tone(sr: Int, vararg parts: Pair<Double, Double>): Pcm {
        val x = FloatArray(parts.sumOf { (it.first * sr).toInt() }); var i = 0
        for ((secs, db) in parts) repeat((secs * sr).toInt()) { x[i] = (10.0.pow(db / 20) * sin(2 * PI * 1000 * i / sr)).toFloat(); i++ }
        return ShortArrayPcm.fromFloats(x, x, sr)
    }

    /** The broadcasters' own test signals for loudness meters (EBU Tech 3341, cases 1 to 5). */
    @Test fun measuresAsBroadcastersDo() {
        for (sr in listOf(44100, 48000)) {
            fun same(want: Double, vararg parts: Pair<Double, Double>) = assertEquals(want, Loudness.lufs(tone(sr, *parts)), 0.1, "$sr Hz, ${parts.toList()}")
            same(-23.0, 20.0 to -23.0)
            same(-33.0, 20.0 to -33.0)
            same(-23.0, 10.0 to -36.0, 60.0 to -23.0, 10.0 to -36.0)
            same(-23.0, 10.0 to -72.0, 10.0 to -36.0, 60.0 to -23.0, 10.0 to -36.0, 10.0 to -72.0)
            same(-23.0, 20.0 to -26.0, 20.1 to -20.0, 20.0 to -26.0)
        }
    }

    @Test fun oddRecordings() {
        assertEquals(Loudness.SILENT, Loudness.lufs(ShortArrayPcm(ShortArray(0), 44100)))
        assertEquals(Loudness.SILENT, Loudness.lufs(ShortArrayPcm(ShortArray(2), 44100)))
        assertEquals(Loudness.SILENT, Loudness.lufs(ShortArrayPcm(ShortArray(44100 * 20), 44100)))
        assertEquals(-20.0, Loudness.lufs(tone(44100, 0.2 to -20.0)), 0.3, "shorter than a block")
        assertEquals(-20.0, Loudness.lufs(tone(8000, 20.0 to -20.0)), 0.5, "a low sample rate")
        assertEquals(-20.0, Loudness.lufs(tone(8000, 1500.0 to -20.0)), 0.5, "a long one")
    }

    /** Whatever the tempo, and wherever the beat falls: 85.7 BPM is a beat every 0.7 s, as often as it listens. */
    @Test fun theBeatDoesNotMatter() {
        val sr = 44100
        for (beat in listOf(0.7, 0.35, 0.5, 1.4, 0.6980, 0.4326)) {
            val all = listOf(0.0, 0.2, 0.4, 0.6, 0.8).map { from ->
                val x = FloatArray(sr * 200) { i -> val t = (i.toDouble() / sr / beat + from) % 1; (0.8 * (1 - t).pow(6.0) * sin(2 * PI * 200 * i / sr)).toFloat() }
                Loudness.lufs(ShortArrayPcm.fromFloats(x, x, sr))
            }
            assertTrue(all.max() - all.min() < 0.3, "a beat every $beat s: $all")
        }
    }

    /** Two songs with the same main part play equally loud, however long and quiet the rest of one is. */
    @Test fun aQuietEndingDoesNotMakeASongLouder() {
        val sr = 44100; val r = Random(4)
        val main = FloatArray(sr * 60) { i -> (0.4 * sin(2 * PI * 70 * i / sr) * (1 - i % (sr / 2) / (sr / 2.0)) + 0.1 * (r.nextFloat() - 0.5)).toFloat() }
        val long = main + FloatArray(sr * 90) { main[it % main.size] * 0.05f }
        val decks = listOf(main, long).map { x -> Mixer(sr).decks[0].apply { val p = ShortArrayPcm.fromFloats(x, x, sr); load(p, Analyzer.waveformOnly(p), "", "", Analyzer.loudnessDb(p)) } }
        assertEquals(decks[0].autoGainDb, decks[1].autoGainDb, 0.2)
        assertTrue(decks[0].autoGainDb in -11.0..11.0)
    }
}
