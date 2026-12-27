package com.mixdeck.engine

import com.mixdeck.engine.SongMap.Kind
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Where and how MIX goes from one song to the next. */
class MixPlannerTest {
    /** One part of a made-up song: [bars] of [kind], sung or not. */
    private class Part(val kind: Kind, val bars: Int, val sung: Boolean = false, val loud: Float? = null)

    private fun song(vararg parts: Part, bpm: Double = 120.0, cueFixed: Double? = null): MixPlanner.Song {
        val n = parts.sumOf { it.bars }
        val loud = FloatArray(n); val drums = FloatArray(n); val bass = FloatArray(n); val vox = FloatArray(n)
        val sections = ArrayList<SongMap.Section>()
        var b = 0
        for (p in parts) {
            for (i in b until b + p.bars) {
                loud[i] = p.loud ?: when (p.kind) { Kind.INTRO, Kind.OUTRO -> 0.65f; Kind.BREAK -> 0.4f; Kind.PEAK -> 1f; else -> 0.8f }
                drums[i] = when (p.kind) { Kind.BREAK -> 0.05f; else -> 0.8f }
                bass[i] = when (p.kind) { Kind.BREAK, Kind.INTRO -> 0.1f; else -> 0.8f }
                vox[i] = if (p.sung) 0.9f else 0.05f
            }
            sections += SongMap.Section(p.kind, b, b + p.bars); b += p.bars
        }
        val e = FloatArray(10)
        val a = TrackAnalysis(bpm, 0.0, 150, e, e, e, map = SongMap(0, loud, drums, bass, vox, sections))
        return MixPlanner.Song(a, n * 4.0, cueFixed ?: 0.0, cueFixed != null)
    }

    private val hiphop get() = song(
        Part(Kind.INTRO, 4), Part(Kind.PEAK, 8, sung = true), Part(Kind.VERSE, 16, sung = true), Part(Kind.PEAK, 8, sung = true),
        Part(Kind.VERSE, 16, sung = true), Part(Kind.PEAK, 8, sung = true), Part(Kind.OUTRO, 12))
    private val house get() = song(
        Part(Kind.INTRO, 16), Part(Kind.VERSE, 16), Part(Kind.BREAK, 8), Part(Kind.PEAK, 16), Part(Kind.VERSE, 16), Part(Kind.OUTRO, 16))

    @Test fun autoDjWaitsForTheOutro() {
        val p = assertNotNull(MixPlanner.plan(hiphop, 20.0, house, MixPlanner.Ask(8, maxWait = 1e9, patient = true)))
        assertEquals(60 * 4.0, p.outBeat, "leaves where the outro starts")
        assertEquals(32.0, p.beats)
        assertTrue("as the outro starts" in p.why, "${p.why}")
    }

    @Test fun theNewSongsFirstPartLandsAsTheBlendEnds() {
        val p = assertNotNull(MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(8, maxWait = 1e9, patient = true)))
        // The intro is 16 bars: an 8-bar blend starts it 8 bars in, so the first verse lands at the end.
        assertEquals(8 * 4.0, p.inBeat)
        assertEquals(72 * 4.0, p.outBeat)
    }

    @Test fun nobodySingsOverAnybody() {
        // The new song starts singing after 4 bars; the old one sings until its last 4 bars.
        val old = song(Part(Kind.INTRO, 8), Part(Kind.VERSE, 24, sung = true), Part(Kind.PEAK, 16, sung = true), Part(Kind.OUTRO, 4))
        val new = song(Part(Kind.INTRO, 4), Part(Kind.VERSE, 16, sung = true), Part(Kind.PEAK, 8, sung = true))
        val p = assertNotNull(MixPlanner.plan(old, 40.0, new, MixPlanner.Ask(8, maxWait = 1e9, patient = true)))
        var clash = 0f
        for (i in 0 until (p.beats / 4).toInt()) clash += old.a.map!!.vocalsAt((p.outBeat / 4).toInt() + i) * new.a.map!!.vocalsAt((p.inBeat / 4).toInt() + i)
        assertTrue(clash < 1.0f, "singing over singing for $clash bars: $p")
    }

    @Test fun inAHurryItStartsSoonOnAPhrase() {
        // MIX pressed at bar 19 (beat 77) of the verse that ends at bar 28.
        val p = assertNotNull(MixPlanner.plan(hiphop, 77.0, house, MixPlanner.Ask(8)))
        assertTrue(p.outBeat in 80.0..96.0, "$p")
        assertEquals(0, ((p.outBeat + p.beats).toInt() / 4 - 28) % 8, "ends on the verse's phrase: $p")
    }

    @Test fun clashingKeysOverlapBriefly() {
        fun overlap(fit: Double) = MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(16, maxWait = 1e9, patient = true, keyFit = fit))!!.beats
        assertTrue(overlap(0.03) < overlap(1.0), "${overlap(0.03)} < ${overlap(1.0)}")
    }

    @Test fun aLongEmptyIntroIsSkipped() {
        val quiet = song(Part(Kind.INTRO, 24, loud = 0.1f), Part(Kind.PEAK, 16), Part(Kind.VERSE, 16), Part(Kind.OUTRO, 8))
        val p = assertNotNull(MixPlanner.plan(house, 20.0, quiet, MixPlanner.Ask(8, maxWait = 1e9, patient = true)))
        // The old song fades out, so the drop comes in at once: under the empty bars before it, the room would go quiet.
        assertEquals(24 * 4.0, p.inBeat, "$p")
        assertTrue(p.inBy < 0.5, "$p")
        assertTrue("straight into its best part" in p.why, "${p.why}")
    }

    /** With an intro that's something to listen to, the drop lands as the blend ends. */
    @Test fun theDropLandsAsTheBlendEnds() {
        val big = song(Part(Kind.INTRO, 24, loud = 0.6f), Part(Kind.PEAK, 16), Part(Kind.VERSE, 16), Part(Kind.OUTRO, 8))
        val p = assertNotNull(MixPlanner.plan(house, 20.0, big, MixPlanner.Ask(8, maxWait = 1e9, patient = true)))
        assertEquals(16 * 4.0, p.inBeat, "$p")
        assertTrue("its drop lands as the blend ends" in p.why, "${p.why}")
    }

    /** When the old song has already stopped by itself, the new one is there within a bar or two; otherwise it takes its time. */
    @Test fun theNewSongHurriesIntoSilence() {
        fun inBy(outro: Float) = MixPlanner.plan(
            song(Part(Kind.INTRO, 8), Part(Kind.VERSE, 16), Part(Kind.PEAK, 16), Part(Kind.OUTRO, 16, loud = outro)), 120.0,
            song(Part(Kind.VERSE, 32), Part(Kind.PEAK, 16), Part(Kind.OUTRO, 8)), MixPlanner.Ask(8, AutoMix.Style.SMOOTH, maxWait = 1e9, patient = true))!!.let { assertEquals(160.0, it.outBeat, "$it"); it.inBy }
        assertTrue(inBy(0f) < 0.4, "${inBy(0f)}")
        assertEquals(1.0, inBy(0.8f))
    }

    @Test fun theDjsOwnCueIsKept() {
        val cued = song(Part(Kind.INTRO, 16), Part(Kind.PEAK, 16), Part(Kind.OUTRO, 8), cueFixed = 21.0)
        val p = assertNotNull(MixPlanner.plan(house, 20.0, cued, MixPlanner.Ask(8)))
        assertEquals(21.0, p.inBeat)
    }

    /** A song that has died down leaves a hole: MIX goes before it, or lands the new song's full part in it. */
    @Test fun noHoleBetweenTheSongs() {
        val dies = song(Part(Kind.INTRO, 4), Part(Kind.VERSE, 16, sung = true), Part(Kind.PEAK, 16, sung = true), Part(Kind.VERSE, 16, sung = true), Part(Kind.PEAK, 16, sung = true), Part(Kind.OUTRO, 8, loud = 0.15f))
        val soft = song(Part(Kind.INTRO, 8, loud = 0.2f), Part(Kind.VERSE, 16, sung = true), Part(Kind.PEAK, 16, sung = true), Part(Kind.OUTRO, 8))
        for (style in listOf(AutoMix.Style.AUTO, AutoMix.Style.SMOOTH)) {
            val p = assertNotNull(MixPlanner.plan(dies, 20.0, soft, MixPlanner.Ask(8, style, maxWait = 1e9, patient = true)))
            val a = dies.a.map!!; val b = soft.a.map!!
            for (i in 0 until (p.beats / 4).toInt()) {
                val x = a.loudAt((p.outBeat / 4).toInt() + i) - (if (p.cut) 1f else 0f); val y = b.loudAt((p.inBeat / 4).toInt() + i)
                assertTrue(maxOf(x, y) > 0.5f, "$style: quiet at bar $i of $p")
            }
        }
    }

    /** Tempos too far apart aren't matched, whatever the style; closer ones are, unless an echo out suits the songs better. */
    @Test fun farTemposAreCut() {
        for (style in AutoMix.STYLES) assertTrue(MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(8, style, maxWait = 1e9, patient = true, stretch = 0.2))!!.cut, "$style")
        val p = MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(8, maxWait = 1e9, patient = true, stretch = 0.2))!!
        assertTrue(p.why.any { "tempos are far apart" in it }, "${p.why}")
        assertEquals(72 * 4.0, p.outBeat, "as the outro starts")
        for (x in listOf(0.0, 0.03, 0.06)) assertTrue(!MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(8, maxWait = 1e9, patient = true, stretch = x))!!.cut, "$x")
        assertTrue(!MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(8, AutoMix.Style.SMOOTH, maxWait = 1e9, patient = true, stretch = 0.1))!!.cut, "asked for")
        assertTrue(MixPlanner.plan(house, 20.0, house, MixPlanner.Ask(8, maxWait = 1e9, patient = true, stretch = 0.11))!!.cut, "better than 11% faster")
    }

    @Test fun nothingFitsAtTheVeryEnd() {
        assertNull(MixPlanner.plan(house, 88 * 4 - 5.0, house, MixPlanner.Ask(8, AutoMix.Style.SMOOTH)))
        // Four bars left: a shorter blend, whole before the song ends.
        val p = assertNotNull(MixPlanner.plan(house, 84 * 4 - 1.0, house, MixPlanner.Ask(8, AutoMix.Style.SMOOTH)))
        assertTrue(p.outBeat + p.beats <= 88 * 4 - MixPlanner.END_MARGIN)
    }

    @Test fun theChosenStyleIsKept() {
        for (st in listOf(AutoMix.Style.SMOOTH, AutoMix.Style.ECHO, AutoMix.Style.FILTER, AutoMix.Style.QUICK))
            assertEquals(st, MixPlanner.plan(hiphop, 77.0, house, MixPlanner.Ask(8, st))!!.style)
        assertTrue(MixPlanner.plan(hiphop, 77.0, house, MixPlanner.Ask(8))!!.style != AutoMix.Style.AUTO)
    }
}
