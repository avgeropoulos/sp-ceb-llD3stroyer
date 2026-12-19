package com.bouzouki.core.song

import com.bouzouki.core.Instrument
import java.io.File
import java.nio.file.Files
import kotlin.math.abs
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class AlphaTexTest {
    private fun song(inst: Instrument, seed: Long, notes: Int = 60, dromos: com.bouzouki.core.Dromos? = null): SongAnalysis {
        val rnd = java.util.Random(seed)
        var t = 0.37
        val list = ArrayList<SongNote>()
        val arts = Articulation.entries
        repeat(notes) {
            val c = rnd.nextInt(inst.courses.size)
            val f = rnd.nextInt(inst.frets + 1)
            val len = listOf(0.125, 0.25, 0.375, 0.5, 1.0, 1.7)[rnd.nextInt(6)]
            val a = if (rnd.nextDouble() < 0.25) arts[rnd.nextInt(arts.size)] else Articulation.PICK
            list += SongNote(t, t + len * 0.9, inst.midiAt(c, f), c, f, a)
            t += len + if (rnd.nextDouble() < 0.1) 0.6 else 0.0
        }
        return SongAnalysis("id", "Song \"$seed\"", inst, list, dromos, 2, beats = (0 until 200).map { 0.37 + it * 0.5 })
    }

    @Test
    fun writesTheTabAsAlphaTexOfFullBars() {
        val tex = AlphaTex.of(song(Instrument.TETRACHORDO, 1))
        assertTrue(tex.startsWith("\\title \"Song \\\"1\\\"\"\n\\tempo 120\n"), tex.take(80))
        assertTrue("\\tuning (D4 A3 F3 C3)" in tex, tex.take(200))
        assertEquals(60, Regex("(?<![-\\d])\\d+\\.\\d").findAll(tex).count(), "notes struck")
    }

    @Test
    fun writesTheMetreTheKeyAndThePickStrokes() {
        val s = song(Instrument.TRICHORDO, 3, dromos = com.bouzouki.core.Dromos.MINORE)
        val tex = AlphaTex.of(s, options = AlphaTex.Options(Meter.NINE_FOUR, notation = true))
        assertTrue("\\staff {score tabs}" in tex && "\\ts 9 4" in tex && "\\ks Dminor" in tex, tex.take(200))
        assertTrue("{sd}" in tex && "{su}" in tex, "pick strokes")
        val plain = AlphaTex.of(s, options = AlphaTex.Options(strokes = false))
        assertTrue("\\staff {tabs}" in plain && "\\ks" !in plain && "{sd}" !in plain && "{su}" !in plain, plain.take(200))
        // An 8th-note metre is counted in eighths: alphaTab's (quarter-note) tempo is half the beats'.
        assertTrue("\\tempo 60\n" in AlphaTex.of(s, options = AlphaTex.Options(Meter.NINE_EIGHT)))
    }

    /** Triplets (eighth-note triplets at 120 bpm: a third of 0.5 s apart) are written as triplets alphaTab reads back whole. */
    @Test
    fun alphaTabReadsTripletsBack() {
        val dir = System.getenv("ALPHATAB_NODE")?.let { File(it) } ?: return
        val inst = Instrument.TRICHORDO
        val notes = ArrayList<SongNote>()
        var t = 0.0
        repeat(6) { k -> // two beats of triplets, a beat of eighths, a quarter
            for (j in 0 until 3) { notes += SongNote(t, t + 0.15, inst.midiAt(2, 3 + j), 2, 3 + j); t += 0.5 / 3 }
            notes += SongNote(t, t + 0.2, inst.midiAt(1, 2), 1, 2); t += 0.25
            notes += SongNote(t, t + 0.2, inst.midiAt(1, 4), 1, 4); t += 0.25
            if (k % 2 == 1) { notes += SongNote(t, t + 0.45, inst.midiAt(0, 0), 0, 0); t += 0.5 } else t += 0.0
            for (j in 0 until 3) { notes += SongNote(t, t + 0.15, inst.midiAt(2, 5 - j), 2, 5 - j); t += 0.5 / 3 }
        }
        val s = SongAnalysis("id", "Triplets", inst, notes, null, 2, beats = (0 until 80).map { it * 0.5 })
        for (meter in Meter.entries) {
            val tex = AlphaTex.of(s, 120.0, AlphaTex.Options(meter, notation = true))
            val f = Files.createTempFile("tex", ".tex").toFile().apply { writeText(tex) }
            val p = ProcessBuilder("node", "check.mjs", f.path).directory(dir).redirectErrorStream(true).start()
            val out = p.inputStream.bufferedReader().readText()
            assertEquals(0, p.waitFor(), out)
            @Suppress("UNCHECKED_CAST")
            val r = MiniJson(out.trim()).parse() as Map<String, Any?>
            for (b in r["bars"] as List<*>) assertTrue(abs((b as Number).toDouble() - meter.num.toDouble() / meter.den) < 1e-9, "${meter.label}: a bar of $b\n$tex")
            assertEquals(notes.size, (r["notes"] as List<*>).size, tex)
            if (meter.den == 4) assertTrue((r["triplets"] as Number).toInt() >= 30, "${meter.label}: triplets ${r["triplets"]}\n$tex")
            f.delete()
        }
    }

    /** With ALPHATAB_NODE (a folder with @coderline/alphatab installed and check.mjs), alphaTab itself reads it back. */
    @Test
    fun alphaTabReadsItBack() {
        val dir = System.getenv("ALPHATAB_NODE")?.let { File(it) } ?: return
        val instruments = listOf(Instrument.TETRACHORDO, Instrument.TRICHORDO, Instrument.parseTuning("C3/C4 G3/G4 D4 A4 E5", 20)!!)
        for ((k, meter) in Meter.entries.withIndex()) {
            val inst = instruments[k % instruments.size]
            val s = song(inst, 10L + k, dromos = com.bouzouki.core.Dromos.entries[k])
            val options = AlphaTex.Options(meter, notation = k % 2 == 0, chords = ChordSource(s, null).takeIf { k % 3 != 2 })
            val f = Files.createTempFile("song", ".tex").toFile().apply { writeText(AlphaTex.of(s, options = options)) }
            val p = ProcessBuilder("node", "check.mjs", f.path).directory(dir).redirectErrorStream(true).start()
            val out = p.inputStream.bufferedReader().readText()
            assertEquals(0, p.waitFor(), out)
            @Suppress("UNCHECKED_CAST")
            val r = MiniJson(out.trim()).parse() as Map<String, Any?>
            assertEquals(inst.courses.reversed().map { it.openMidi }, (r["tuning"] as List<*>).map { (it as Number).toInt() })
            assertEquals(listOf(meter.num, meter.den), (r["ts"] as List<*>).map { (it as Number).toInt() })
            assertEquals(if (options.notation) KeySignature.accidentals(s.dromos!!, s.rootPc) else 0, (r["ks"] as Number).toInt(), "key signature")
            assertEquals(if (options.notation) 1 else 0, (r["std"] as Number).toInt(), "standard notation")
            for (b in r["bars"] as List<*>) assertTrue(abs((b as Number).toDouble() - meter.num.toDouble() / meter.den) < 1e-9, "a bar of ${b}: not ${meter.label}")
            val notes = (r["notes"] as List<*>).map { (it as List<*>).map { v -> (v as Number).toInt() } }
            assertEquals(s.notes.size, notes.size)
            // A chord symbol on each bar where the chord changes.
            val written = (r["bars"] as List<*>).size
            val expected = ArrayList<List<Any>>()
            options.chords?.let { src ->
                val flats = KeySignature.accidentals(s.dromos!!, s.rootPc) < 0
                var last: String? = null
                val names = src.over(ScoreGrid.barSpans(s, s.notes, AlphaTex.bpm(s), meter, written)).map { it?.name(flats) }
                for ((b, name) in names.withIndex()) if (name != null && name != last) { expected += listOf(b, name); last = name }
            }
            val chords: List<List<Any>> = (r["chords"] as List<*>).map { (it as List<*>).let { (b, n) -> listOf((b as Number).toInt(), n as String) } }
            assertEquals<List<List<Any>>>(expected, chords, "chords")
            if (options.chords != null) assertTrue(expected.size >= 2, "some chords")
            val strokes = ScoreGrid.strokes(s, meter)
            for ((i, n) in s.notes.withIndex()) {
                val (string, fret, hammer, slide, tremolo) = notes[i]
                // (alphaTex numbers strings from the top, alphaTab's model from the bottom: string 1 is the lowest course.)
                assertEquals(n.course + 1, string, "note $i's string")
                assertEquals(n.fret, fret, "note $i's fret")
                val next = s.notes.getOrNull(i + 1)?.takeIf { it.course == n.course }?.articulation
                assertEquals(if (next == Articulation.HAMMER || next == Articulation.PULL) 1 else 0, hammer, "note $i hammer/pull")
                assertEquals(next == Articulation.SLIDE, slide != 0, "note $i slide")
                assertEquals(n.articulation == Articulation.TREMOLO, tremolo == 1, "note $i tremolo")
                assertEquals(when (strokes[i]) { Stroke.DOWN -> 2; Stroke.UP -> 1; null -> 0 }, notes[i][5], "note $i pick stroke")
            }
            f.delete()
        }
    }
}
