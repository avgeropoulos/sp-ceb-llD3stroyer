package com.bouzouki.core.eval

import com.bouzouki.core.BouzoukiSynth
import com.bouzouki.core.song.TabParser
import java.io.File
import kotlin.test.Test

/**
 * Renders TAB_FILE (a tab kept outside the repository) with the app's bouzouki synth into TAB_OUT as an evaluation item
 * (<name>.wav and <name>.ref.csv), TAB_STEP seconds a column: a solo take of the tab, to score the transcription on.
 */
class TabRenderTest {
    @Test
    fun render() {
        val f = System.getenv("TAB_FILE")?.let { File(it) } ?: return
        val out = File(System.getenv("TAB_OUT") ?: return).apply { mkdirs() }
        val step = System.getenv("TAB_STEP")?.toDouble() ?: 0.07
        val tab = TabParser.parse(f.readText(), com.bouzouki.core.Instrument.TETRACHORDO)
        val inst = tab.instrument
        val notes = tab.notes
        val starts = notes.map { 0.5 + it.column * step }
        val rate = 44100
        val audio = FloatArray(((starts.last() + 2) * rate).toInt())
        val synth = BouzoukiSynth(rate)
        var pos = 0
        val ref = ArrayList<RefNote>()
        for ((i, n) in notes.withIndex()) {
            val at = (starts[i] * rate).toInt()
            synth.render(audio, pos, at - pos); pos = at
            val midi = inst.midiAt(n.course, n.fret)
            synth.pluck(n.course, midi, inst.courses[n.course].octavePair, 0.8f)
            val end = if (i + 1 < notes.size) starts[i + 1] else starts[i] + 0.5
            ref += RefNote(starts[i], end, midi, n.course, n.fret, n.articulation)
        }
        synth.render(audio, pos, audio.size - pos)
        val rnd = java.util.Random(1)
        for (i in audio.indices) audio[i] += 0.0015f * rnd.nextGaussian().toFloat()
        val name = f.nameWithoutExtension.substringBefore('.')
        Wav.write16(File(out, "$name.wav"), arrayOf(audio, audio.copyOf()), rate)
        EvalSet.writeRef(File(out, "$name.ref.csv"), ref, mapOf("instrument" to inst.name, "kind" to "solo", "group" to "tab", "cents" to "0.0"))
        println("rendered ${notes.size} notes, ${"%.1f".format(audio.size / rate.toDouble())} s")
    }
}
