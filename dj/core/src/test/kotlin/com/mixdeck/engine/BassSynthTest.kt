package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.sqrt
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class BassSynthTest {
    private fun peak(b: FloatArray) = b.maxOf { abs(it) }
    private val classic = listOf(BassSound.FINGER, BassSound.PICK, BassSound.SLAP, BassSound.MUTED,
        BassSound.UPRIGHT, BassSound.FRETLESS, BassSound.B808, BassSound.SUB)

    /** Renders [seconds] in blocks of 1024 frames, as the sound card asks for it; returns the left channel. */
    private fun run(s: BassSynth, seconds: Double, sr: Int = 44100): FloatArray {
        val frames = (seconds * sr).toInt()
        val left = FloatArray(frames)
        val block = FloatArray(2048)
        var at = 0
        while (at < frames) {
            val n = minOf(1024, frames - at)
            block.fill(0f); s.render(block, n, 1f)
            for (i in 0 until n) left[at + i] = block[i * 2]
            at += n
        }
        return left
    }

    private fun synth(sound: BassSound) = BassSynth(44100).apply { this.sound = sound }
    private fun hz(note: Int) = 440.0 * 2.0.pow((note - 69) / 12.0)

    /** The pitch of [x] near [expect] Hz: the best repeat length (autocorrelation), to a fraction of a sample. */
    private fun pitch(x: FloatArray, from: Int, expect: Double, sr: Int = 44100): Double {
        val p = sr / expect
        val lo = (p * 0.6).toInt(); val hi = (p * 1.6).toInt() + 1
        val win = minOf(6000, x.size - from - hi - 1)
        // Take a decay out first (it would pull the estimate sharp).
        val half = (win + hi) / 2
        var r1 = 0.0; var r2 = 0.0
        for (i in 0 until half) { r1 += x[from + i] * x[from + i]; r2 += x[from + half + i] * x[from + half + i] }
        val k = if (r1 > 0 && r2 > 0) 0.5 * kotlin.math.ln(r1 / r2) / half else 0.0
        val y = DoubleArray(win + hi + 1) { x[from + it] * kotlin.math.exp(k * it) }
        fun ac(lag: Int): Double { var c = 0.0; for (i in 0 until win) c += y[i] * y[i + lag]; return c }
        val cs = DoubleArray(hi + 2) { if (it in lo - 1..hi + 1) ac(it) else 0.0 }
        val best = (lo..hi).maxByOrNull { cs[it] }!!
        val a = cs[best - 1]; val b = cs[best]; val c = cs[best + 1]
        val d = if (a - 2 * b + c != 0.0) 0.5 * (a - c) / (a - 2 * b + c) else 0.0
        return sr / (best + d)
    }

    private fun maxStep(x: FloatArray, from: Int, to: Int): Float { var m = 0f; for (i in from + 1 until to) m = maxOf(m, abs(x[i] - x[i - 1])); return m }
    private fun rms(x: FloatArray, from: Int, to: Int): Double { var s = 0.0; for (i in from until to) s += x[i] * x[i]; return sqrt(s / (to - from)) }
    /** How bright: the size of the wave's steps against its size. */
    private fun brightness(x: FloatArray, from: Int, to: Int): Double {
        var d = 0.0; for (i in from + 1 until to) d += (x[i] - x[i - 1]).toDouble().pow(2)
        return sqrt(d / (to - from)) / rms(x, from, to)
    }

    @Test fun scalesFollowTheSongsKey() {
        // A minor: A B C D E F G A, from A1 (33).
        assertContentEquals(intArrayOf(33, 35, 36, 38, 40, 41, 43, 45), BassSynth.scale(MusicalKey(9, true)))
        // C major from C2 (36); the high octave is 12 up; no key = A minor.
        assertContentEquals(intArrayOf(36, 38, 40, 41, 43, 45, 47, 48), BassSynth.scale(MusicalKey(0, false)))
        assertEquals(48, BassSynth.scale(MusicalKey(0, false), 1)[0])
        assertContentEquals(BassSynth.scale(MusicalKey(9, true)), BassSynth.scale(null))
        assertEquals("A", BassSynth.noteName(33))
        // Every bass starts where the jazz bass does, for every key.
        for (t in 0..11) for (s in BassSound.values().filter { it.group == BassSound.Group.BASS })
            assertContentEquals(BassSynth.scale(MusicalKey(t, false)), BassSynth.scale(MusicalKey(t, false), 0, s))
        // Other instruments start near their own register: a bouzouki in C from C4, a guitar in A minor from A3.
        assertEquals(60, BassSynth.scale(MusicalKey(0, false), 0, BassSound.BOUZOUKI)[0])
        assertEquals(57, BassSynth.scale(MusicalKey(9, true), 0, BassSound.E_GUITAR_CLEAN)[0])
        assertEquals(69, BassSynth.scale(MusicalKey(9, true), 1, BassSound.E_GUITAR_CLEAN)[0])
    }

    @Test fun soundsHaveGroupsAndRegisters() {
        for (g in BassSound.Group.values()) assertTrue(BassSound.values().count { it.group == g } >= 4, "$g")
        for (s in BassSound.values()) {
            assertTrue(s.about.isNotBlank() && s.label.isNotBlank())
            val ok = when (s.group) { BassSound.Group.BASS -> 28..36; BassSound.Group.STRINGS -> if (s == BassSound.BAGLAMAS) 72..76 else 48..64; BassSound.Group.KEYS -> 48..60 }
            assertTrue(s.register in ok, "$s register ${s.register}")
        }
    }

    @Test fun aNoteSoundsAtItsPitchAndFadesWhenLetGo() {
        for (sound in BassSound.values().filter { it.group == BassSound.Group.BASS }) {
            val s = BassSynth(44100).apply { this.sound = sound }
            val out = FloatArray(44100 * 2)
            // The acid filter is still sweeping at 0.25 s, which shifts the phase a little; it is checked later in everySoundPlaysInTune.
            val tuneTol = if (sound == BassSound.ACID) 1.0 else 0.4
            s.noteOn(33)                         // A1 = 55 Hz
            s.render(out, 22050, 1f)
            assertTrue(peak(out) > 0.1f && peak(out) <= 1f, "$sound peak ${peak(out)}")
            assertTrue(out.all { it.isFinite() })
            // In tune: the wave repeats every 1/55 s. Find the repeat length that fits best.
            val x = FloatArray(8000) { out[(11025 + it) * 2] }
            val best = (600..1000).maxByOrNull { lag -> var c = 0.0; for (i in 0 until 6000) c += x[i] * x[i + lag]; c }!!
            assertTrue(abs(44100.0 / best - 55.0) < tuneTol, "$sound plays ${44100.0 / best} Hz")
            // A held string keeps ringing (except a muted one).
            if (sound == BassSound.FINGER || sound == BassSound.PICK) assertTrue(peak(out.copyOfRange(40000, 44100)) > 0.05f, "$sound died")
            s.noteOff(33)
            val tail = FloatArray(44100 * 2)
            // In blocks, as the sound card asks for it.
            val block = FloatArray(2048)
            for (b in 0 until 43) { block.fill(0f); s.render(block, 1024, 1f); block.copyInto(tail, b * 2048) }
            assertTrue(peak(tail.copyOfRange(44100, 88200)) < 0.001f, "$sound still sounds")
            assertFalse(s.active)
        }
    }

    @Test fun everySoundPlaysInTune() {
        for (sound in BassSound.values()) for (note in listOf(sound.register, sound.register + 7)) {
            val s = synth(sound)
            s.noteOn(note)
            val x = run(s, 1.0)
            // A palm-muted note is over by then: listen to it early.
            val got = pitch(x, if (sound == BassSound.MUTED) 3000 else 26000, hz(note))
            assertTrue(abs(got / hz(note) - 1) < 0.005, "$sound note $note plays $got Hz, wants ${hz(note)}")
        }
    }

    @Test fun bouzoukiLowCoursesHaveTheirOctaveString() {
        // D3 on a bouzouki rings with its octave: much more of 2f than a guitar's single string has.
        fun octaveShare(sound: BassSound): Double {
            val s = synth(sound); s.noteOn(50)
            val x = run(s, 0.5)
            val f = hz(50)
            fun power(fr: Double): Double {
                var re = 0.0; var im = 0.0
                for (i in 8000 until 20000) { val a = 2 * Math.PI * fr * i / 44100; re += x[i] * Math.cos(a); im += x[i] * Math.sin(a) }
                return re * re + im * im
            }
            val main = pitch(x, 8000, f)
            assertTrue(abs(main / f - 1) < 0.005, "$sound main course plays $main Hz")
            return power(2 * f) / power(f)
        }
        for (b in listOf(BassSound.BOUZOUKI_3, BassSound.TZOURAS)) assertTrue(octaveShare(b) > 1.5 * octaveShare(BassSound.ACOUSTIC), "$b")
        assertTrue(octaveShare(BassSound.BOUZOUKI) > 1.5 * octaveShare(BassSound.ACOUSTIC))
    }

    @Test fun everySoundLandsAtASimilarLevel() {
        val report = StringBuilder()
        for (sound in BassSound.values()) {
            val s = synth(sound)
            s.noteOn(sound.register + 5)
            val x = run(s, 1.0)
            val p = peak(x)
            report.append("$sound=${"%.2f".format(p)} ")
            assertTrue(x.all { it.isFinite() }, "$sound NaN")
            assertTrue(p in 0.3f..0.7f, "$sound peak $p")
        }
        println("Peaks at velocity 0.8: $report")
    }

    @Test fun harderIsLouderAndBrighter() {
        for (sound in BassSound.values()) {
            fun hit(vel: Float): FloatArray { val s = synth(sound); s.noteOn(sound.register + 5, vel); return run(s, 0.35) }
            val soft = hit(0.3f); val hard = hit(1f)
            val from = 2000; val to = 14000
            assertTrue(rms(hard, from, to) > 1.25 * rms(soft, from, to), "$sound: ${rms(hard, from, to)} vs ${rms(soft, from, to)}")
            assertTrue(brightness(hard, from, to) > 1.03 * brightness(soft, from, to),
                "$sound brightness ${brightness(hard, from, to)} vs ${brightness(soft, from, to)}")
        }
    }

    @Test fun bendMovesThePitchSmoothly() {
        for (sound in BassSound.values()) {
            val s = synth(sound)
            val note = sound.register + 5
            // A palm-muted note is short: bend it sooner and listen sooner.
            val short = sound == BassSound.MUTED
            s.noteOn(note)
            val before = run(s, if (short) 0.12 else 0.5)
            val steady = maxStep(before, before.size - 4000, before.size)
            s.bend(2f)
            val after = run(s, 0.5)
            val step = maxStep(after, 0, after.size)
            assertTrue(step <= steady * 1.6f + 0.01f, "$sound jumps $step (steady $steady)")
            val want = hz(note) * 2.0.pow(2 / 12.0)
            val got = pitch(after, if (short) 2500 else 8000, want)
            assertTrue(abs(got / want - 1) < 0.005, "$sound bent plays $got, wants $want")
            s.bend(0f)
            if (!short) {
                val back = run(s, 0.3)
                pitch(back, 5000, hz(note)).let { assertTrue(abs(it / hz(note) - 1) < 0.005, "$sound back from bend: $it for ${hz(note)}, loud ${rms(back, 5000, 12000)}") }
            }
        }
    }

    /** High strings next to each other all ring on (apart from the beating of the two strings), whatever the sound card's rate. */
    @Test fun highStringsRingEvenly() {
        for (rate in listOf(44100, 48000)) {
            val falls = (84..100).map { note ->
                val s = BassSynth(rate).apply { sound = BassSound.BAGLAMAS }
                s.noteOn(note)
                val out = FloatArray(rate * 2 * 2); s.render(out, rate * 2, 1f)
                val e = DoubleArray(200) { b -> (0 until rate / 100).sumOf { i -> out[(b * rate / 100 + i) * 2].toDouble().let { it * it } } }
                val top = e.max(); (0 until 200).last { e[it] > top / 100 } * 10
            }
            println("20 dB down after, at $rate: $falls")
            for ((a, b) in falls.zipWithNext()) assertTrue(maxOf(a, b) < 2.2 * minOf(a, b) && minOf(a, b) > 180, "$rate: $falls")
        }
    }

    @Test fun bouzoukiTremoloPicksTwelveToSixteenTimesASecond() {
        /** Picks per second, how regular they are (0..1), and how much the loudness flutters. */
        fun picks(mod: Float, sound: BassSound = BassSound.BOUZOUKI): Triple<Double, Double, Double> {
            val s = synth(sound)
            s.mod(mod); s.noteOn(62)
            val x = run(s, 2.0)
            // Loudness every 2 ms, less its slow trend: what is left is the picking.
            var l1 = 0.0; var l2 = 0.0
            val smooth = FloatArray(x.size) { l1 += (abs(x[it]) - l1) * 0.007; l2 += (l1 - l2) * 0.007; l2.toFloat() }   // ~50 Hz
            val env = DoubleArray(x.size / 88) { b -> smooth[b * 88].toDouble() }
            val e = DoubleArray(env.size - 140) { i -> val c = i + 110; env[c] - (c - 15..c + 15).sumOf { env[it] } / 31 }
            fun ac(lag: Int) = (0 until e.size - 60).sumOf { e[it] * e[it + lag] }
            val zero = ac(0)
            val best = (18..60).maxByOrNull { ac(it) }!!      // 8..28 Hz
            val flutter = sqrt(e.sumOf { it * it } / e.size) / env.average()
            return Triple(500.0 / best, ac(best) / zero, flutter)
        }
        val (rate, regular, flutter) = picks(1f)
        assertTrue(rate in 12.0..16.0 && regular > 0.3, "tremolo at $rate Hz, regularity $regular")
        val (own, steady, _) = picks(0f, BassSound.BOUZOUKI_TREMOLO)
        assertTrue(own in 12.0..16.0 && steady > 0.3, "by itself at $own Hz, regularity $steady")
        val (_, _, still) = picks(0f)
        assertTrue(still < flutter / 4, "no tremolo without the mod wheel ($still vs $flutter)")
    }

    /** Both channels of [seconds] rendered in blocks. */
    private fun stereo(s: BassSynth, seconds: Double): Pair<FloatArray, FloatArray> {
        val frames = (seconds * 44100).toInt(); val l = FloatArray(frames); val r = FloatArray(frames)
        val block = FloatArray(2048); var at = 0
        while (at < frames) {
            val n = minOf(1024, frames - at); block.fill(0f); s.render(block, n, 1f)
            for (i in 0 until n) { l[at + i] = block[i * 2]; r[at + i] = block[i * 2 + 1] }
            at += n
        }
        return l to r
    }

    @Test fun modWheelSpinsTheOrgansRotarySpeaker() {
        fun spread(mod: Float): Double {
            val s = synth(BassSound.ORGAN); s.mod(mod); s.noteOn(60)
            val (l, r) = stereo(s, 2.0)
            var d = 0.0; for (i in 44100 until l.size) d += (l[i] - r[i]).toDouble().pow(2)
            return sqrt(d / (l.size - 44100)) / rms(l, 44100, l.size)
        }
        assertTrue(spread(0f) < 0.01, "organ still: ${spread(0f)}")
        assertTrue(spread(1f) > 0.2, "organ spinning: ${spread(1f)}")
    }

    @Test fun modWheelGivesVibratoAndOpensTheAcidFilter() {
        // Vibrato: the pitch moves around (measured in short windows).
        val s = synth(BassSound.LEAD); s.mod(1f); s.noteOn(60)
        val x = run(s, 1.0)
        val f = hz(60)
        val ps = (0 until 8).map { pitch(x, 11000 + it * 2000, f) }
        assertTrue(ps.maxOrNull()!! / ps.minOrNull()!! > 1.01, "vibrato $ps")
        fun acid(mod: Float): Double { val a = synth(BassSound.ACID); a.mod(mod); a.noteOn(36); val y = run(a, 0.6); return brightness(y, 13000, 26000) }
        assertTrue(acid(1f) > 1.3 * acid(0f), "acid ${acid(1f)} vs ${acid(0f)}")
    }

    @Test fun sustainPedalHoldsNotes() {
        for (sound in listOf(BassSound.E_PIANO, BassSound.ORGAN, BassSound.SUB, BassSound.ACOUSTIC)) {
            val s = synth(sound)
            s.noteOn(55); run(s, 0.1)
            s.sustain(true); s.noteOff(55)
            val held = run(s, 0.4)
            assertTrue(s.isHeld(55) && rms(held, 16000, 17640) > 0.01, "$sound let go under the pedal")
            s.sustain(false)
            run(s, 1.5)
            assertFalse(s.active, "$sound still sounds after the pedal")
        }
    }

    @Test fun bigChordsNeverClipOrBreak() {
        for (sound in BassSound.values()) {
            val s = synth(sound)
            for (i in listOf(0, 4, 7, 12, 16, 19, 24, 28)) s.noteOn(sound.register + i, 1f)
            val x = run(s, 0.6)
            assertTrue(x.all { it.isFinite() && abs(it) <= 1f }, "$sound chord peak ${peak(x)}")
            assertTrue(peak(x) > 0.2f, "$sound chord silent")
            // All stop within 1.5 s.
            s.allOff()
            val tail = run(s, 1.5)
            assertTrue(peak(tail.copyOfRange(tail.size - 4410, tail.size)) < 0.001f, "$sound tail")
            assertFalse(s.active, "$sound still active")
        }
    }

    @Test fun stealingAVoiceDoesNotClick() {
        val s = synth(BassSound.SUB)
        for (n in 0 until 8) s.noteOn(28 + n * 2, 0.5f)
        val a = run(s, 0.5)
        val steady = maxStep(a, 10000, a.size)
        s.noteOn(60, 0.5f)                      // a ninth note steals the oldest
        val b = run(s, 0.2)
        val joined = a.copyOfRange(a.size - 100, a.size) + b
        assertTrue(maxStep(joined, 0, joined.size) < steady * 2 + 0.01f, "steal step ${maxStep(joined, 0, joined.size)} steady $steady")
    }

    @Test fun leadGlidesFromNoteToNote() {
        val s = synth(BassSound.LEAD)
        s.noteOn(60); run(s, 0.2)
        s.noteOn(67)
        val x = run(s, 0.5)
        assertEquals(1, (0..127).count { s.isHeld(it) })
        assertTrue(abs(pitch(x, 11000, hz(67)) / hz(67) - 1) < 0.005, "glides to ${pitch(x, 11000, hz(67))}")
        s.noteOff(67)                           // back to the key still held
        val y = run(s, 0.5)
        assertTrue(abs(pitch(y, 11000, hz(60)) / hz(60) - 1) < 0.005, "back to ${pitch(y, 11000, hz(60))}")
        s.noteOff(60); run(s, 1.5)
        assertFalse(s.active)
    }

    @Test fun eightVoicesRenderFastEnough() {
        val heavy = listOf(BassSound.BOUZOUKI, BassSound.STRINGS_PAD, BassSound.REESE, BassSound.ORGAN, BassSound.E_GUITAR_DRIVE)
        val report = StringBuilder()
        for (sound in heavy) {
            val s = BassSynth(48000).apply { this.sound = sound; mod(1f) }
            for (i in 0 until 8) s.noteOn(sound.register + i * 3, 0.9f)
            run(s, 0.5, 48000)                  // warm up the JIT
            for (i in 0 until 8) s.noteOn(sound.register + i * 3, 0.9f)
            val t0 = System.nanoTime()
            run(s, 1.0, 48000)
            val ms = (System.nanoTime() - t0) / 1e6
            report.append("$sound=${"%.1f".format(ms)}ms ")
            assertTrue(ms < 250, "$sound took $ms ms for 1 s of 8 voices")
        }
        println("8 voices, 1 s at 48 kHz: $report")
    }

    @Test fun mixerAddsTheBassAndRecordsIt() {
        val m = Mixer(44100)
        var tapped = 0f
        m.tap = { buf, frames -> tapped = maxOf(tapped, peak(buf.copyOf(frames * 2))) }
        val out = FloatArray(4096)
        m.bass.noteOn(40); m.render(out, 2048)
        assertTrue(peak(out) > 0.05f); assertTrue(tapped > 0.05f)
    }

    @Test fun moreNotesThanVoicesNeverBreaks() {
        for (sound in listOf(BassSound.FINGER, BassSound.BOUZOUKI, BassSound.MOOG)) {
            val s = synth(sound)
            val out = FloatArray(2048)
            for (n in 30..50) { s.noteOn(n); s.render(out, 1024, 1f) }
            s.allOff()
            repeat(100) { s.render(out, 1024, 1f) }
            assertFalse(s.active)
        }
    }
}
