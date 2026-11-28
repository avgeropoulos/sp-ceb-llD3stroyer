package com.bouzouki.core.eval

import com.bouzouki.core.song.AnalysisData
import com.bouzouki.core.song.Attacks
import com.bouzouki.core.song.BasicPitch
import com.bouzouki.core.song.SongAnalyzer
import com.bouzouki.core.song.resample
import java.io.File
import java.util.Locale
import kotlin.test.Test

/** Prints the line's candidate notes around DUMP_AT seconds of DUMP_WAV: the evidence the tracker weighs. */
class CandidatesDumpTest {
    @Test
    fun dump() {
        val wav = System.getenv("DUMP_WAV")?.let { File(it) } ?: return
        val at = System.getenv("DUMP_AT")!!.split(",").map { it.toDouble() }
        val audio = resample(Wav.read(wav).channels[0], 44100, BasicPitch.SAMPLE_RATE)
        AppPipeline.withBasicPitch { bp ->
            val data = AnalysisData.of(bp.activations(audio), Attacks.of(audio))
            val c = SongAnalyzer.candidates(data.act)
            for (t in at) {
                println("around $t:")
                for (n in c.filter { it.start in t - 0.3..t + 0.15 }) {
                    val k = n.midi - BasicPitch.MIDI_OFFSET
                    val before = (maxOf(0, n.frame - 4) until n.frame).maxOfOrNull { data.act.frames[it][k] } ?: 0f
                    println(String.format(Locale.US, "  %.3f-%.3f midi %d onset %.2f salience %.2f rise %.1f energy %.4f frameBefore %.2f",
                        n.start, n.end, n.midi, n.onset, n.salience, data.attacks!!.rise(n.start), data.attacks!!.energy(n.start), before))
                }
            }
        }
    }
}
