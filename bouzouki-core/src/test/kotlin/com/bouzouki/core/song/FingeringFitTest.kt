package com.bouzouki.core.song

import com.bouzouki.core.Instrument
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class FingeringFitTest {
    @Test
    fun learnsAPlayersPositionFromTheirTab() {
        // A player who keeps the hand at the 9th fret, crossing between A and D (a made-up tab in that style).
        val line = """
            d-------------9-10-12-10-9------------------9-10-9---------
            a-5-7-9-10-11-------------11-10-9-7-9-10-11--------11-10-9-
        """.trimIndent()
        val tab = TabParser.parse(line, Instrument.TETRACHORDO)
        val examples = listOf(FingeringFit.example(tab))
        val base = Fingering.weights(Instrument.TETRACHORDO)
        val fit = FingeringFit.fit(examples, base)
        assertEquals(tab.notes.size, fit.notes)
        assertTrue(fit.after > fit.before, "${fit.before} -> ${fit.after}")
        assertTrue(fit.after >= fit.notes * 0.9, "${fit.after} of ${fit.notes}")
        assertEquals(fit.after, FingeringFit.score(examples, fit.weights).first)
        // The weights learnt read back through the settings text.
        assertEquals(fit.weights.toMap(), base.with(Fingering.Weights.parse(fit.weights.text())).toMap())
    }
}
