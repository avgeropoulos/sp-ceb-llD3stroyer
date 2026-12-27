package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertTrue
import kotlin.test.fail

/**
 * Buttons, sliders and songs in any order, on both decks, with everything that works by itself
 * (key lock, the beat lock, MIX and Auto DJ) running: nothing may crash, and the sound stays a sound.
 */
class AnyButtonsTest {
    private class Synth(override val frames: Int, override val sampleRate: Int, seed: Int) : Pcm {
        private val r = Random(seed)
        private val table = FloatArray(8192) { i -> ((sin(2 * PI * i * 5 / 8192) * 0.4 + r.nextDouble(-0.3, 0.3))).toFloat() }
        private val beat = sampleRate / 2
        override fun left(frame: Int): Float { check(frame in 0 until frames) { "$frame of $frames" }; val b = frame % beat; return table[frame and 8191] * (1 - b.toFloat() / beat) }
        override fun right(frame: Int) = -left(frame) * 0.7f
    }

    private fun song(r: Random): Pair<Pcm, TrackAnalysis> {
        val sr = listOf(22050, 44100, 44100, 48000, 96000).random(r)
        val frames = when (r.nextInt(12)) { 0 -> r.nextInt(1, 40); 1 -> r.nextInt(1, 5000); 2 -> r.nextInt(5000, sr * 3); else -> r.nextInt(sr * 8, sr * 90) }
        val sec = frames.toDouble() / sr
        val bpm = if (r.nextInt(6) == 0) 0.0 else r.nextDouble(55.0, 190.0)
        val n = (sec * bpm / 60).toInt()
        val beats = if (bpm > 0 && n >= 4 && r.nextInt(3) == 0) {
            var t = r.nextDouble(0.0, 0.5); val by = r.nextDouble(0.0, 0.12)
            DoubleArray(n) { i -> t.also { t += 60 / (bpm * (1 + by * sin(i / 7.0))) } }
        } else null
        val first = beats?.get(0) ?: r.nextDouble(0.0, 0.6)
        val bins = maxOf(1, (sec * 150).toInt()); val wave = FloatArray(bins) { r.nextFloat() }
        val plain = TrackAnalysis(bpm, first, 150, wave, wave, wave, MusicalKey(r.nextInt(12), r.nextBoolean()).takeIf { r.nextInt(5) > 0 }, r.nextFloat(), beats)
        if (bpm <= 0 || n < 16 || r.nextInt(3) == 0) return Synth(frames, sr, r.nextInt()) to plain
        val from = floor(plain.beatAt(0.0) / 4).toInt(); val bars = n / 4 + 2
        val kinds = SongMap.Kind.entries; val sections = ArrayList<SongMap.Section>(); var b = 0
        while (b < bars) { val e = minOf(bars, b + r.nextInt(4, 17)); sections += SongMap.Section(kinds.random(r), from + b, from + e); b = e }
        fun some() = FloatArray(bars) { r.nextFloat() }
        val map = SongMap(from, some(), some(), some(), some(), sections)
        return Synth(frames, sr, r.nextInt()) to TrackAnalysis(bpm, first, 150, wave, wave, wave, plain.key, plain.keyConfidence, beats, 0, map)
    }

    /** Presses things for [sec] seconds of music; what happened last is told when something breaks. */
    private fun play(seed: Int, sec: Double) {
        val r = Random(seed); val m = Mixer(listOf(44100, 48000).random(r)); val did = ArrayDeque<String>()
        val fresh = booleanArrayOf(true, true)
        fun load(k: Int) { val (p, a) = song(r); did += "load $k ${p.frames}@${p.sampleRate} bpm ${a.bpm}"; synchronized(m.lock) { m.decks[k].load(p, a, "$k", "", r.nextDouble(-30.0, -5.0)) }; fresh[k] = true }
        val dj = AutoDj(m, object : AutoDj.Host {
            override fun findSong(onto: Int, after: Int?): Boolean { if (r.nextInt(4) > 0) load(onto); return true }
            override fun coming(deck: Int) = false
            override fun fresh(deck: Int) = m.decks[deck].loaded && fresh[deck]
            override fun say(text: String, deck: Int) {}
        })
        val out = FloatArray(2 * 2048); var t = 0.0; var last = 0L
        load(0); load(1)
        try {
            while (t < sec) {
                repeat(r.nextInt(3)) {
                    val k = r.nextInt(2); val d = m.decks[k]; val q = r.nextBoolean(); val what = r.nextInt(44)
                    did += "$what on $k"; if (did.size > 14) did.removeFirst()
                    synchronized(m.lock) {
                        when (what) {
                            0, 1, 2 -> m.playPressed(k)
                            3 -> d.play()
                            4 -> d.pause()
                            5 -> d.cueDown(q)
                            6, 7 -> d.cueUp()
                            8, 9 -> d.hotCue(r.nextInt(4), q)
                            10 -> d.clearHotCue(r.nextInt(4))
                            11 -> d.seekFraction(r.nextDouble(-0.1, 1.1))
                            12 -> d.beatJump(listOf(-32.0, -4.0, -1.0, -0.25, 0.25, 1.0, 4.0, 32.0).random(r))
                            13, 14 -> d.autoLoop(listOf(0.03125, 0.125, 0.5, 1.0, 4.0, 16.0).random(r), q)
                            15 -> d.loopInHere(q)
                            16 -> d.loopOutHere(q)
                            17 -> d.loopToggle()
                            18 -> d.loopResize(listOf(0.5, 2.0).random(r))
                            19 -> d.jogTouch(true, r.nextBoolean())
                            20, 21 -> d.jogTouch(false)
                            22, 23 -> d.jogMove(r.nextDouble(-0.3, 0.3))
                            24, 25 -> { d.pitchRange = 0.5; d.pitch = r.nextDouble(-0.5, 0.5) }
                            26 -> d.pitch = r.nextDouble(-0.08, 0.08)
                            27 -> d.pitch = 0.0
                            28, 29 -> d.keyLock = !d.keyLock
                            30 -> { d.keyShift = r.nextInt(-3, 4); d.keyPicked = q }
                            31, 32 -> { m.sync(k); if (q) m.matchKey(k) }
                            33 -> { d.fx.type = FxType.entries.random(r); d.fx.on = q; d.fx.beats = r.nextDouble(0.1, 4.0); d.fx.amount = r.nextFloat() }
                            34 -> { d.eqLow = r.nextFloat() * 2 - 1; d.eqMid = r.nextFloat() * 2 - 1; d.eqHigh = r.nextFloat() * 2 - 1; d.filter = r.nextFloat() * 2 - 1 }
                            35 -> { d.volume = r.nextFloat(); d.trimDb = r.nextDouble(-12.0, 12.0) }
                            36 -> m.crossfader = r.nextFloat() * 2 - 1
                            37, 38 -> { m.autoMix.bars = listOf(2, 4, 8, 16, 32).random(r); m.autoMix.style = AutoMix.STYLES.random(r); m.mixPressed() }
                            39 -> d.vinylMode = q
                            40 -> { m.quantize = q; d.headphone = r.nextBoolean(); m.splitCue = r.nextInt(5) == 0 }
                            41 -> if (r.nextInt(6) == 0) d.eject()
                            42 -> if (dj.on) dj.stop() else dj.start(false)
                            else -> {}
                        }
                    }
                    if (r.nextInt(90) == 0) load(k)
                }
                val n = if (r.nextInt(4) == 0) r.nextInt(1, 2049) else 512
                m.render(out, n); t += n.toDouble() / m.sampleRate
                for (k in 0..1) if (m.decks[k].let { it.playing && !it.previewing }) fresh[k] = false
                for (i in 0 until 2 * n) if (!(abs(out[i]) <= 1.01f)) fail("sample ${out[i]}")
                for (d in m.decks) check(d.position.isFinite() && d.pitch.isFinite() && d.beatNudge.isFinite()) { "deck ${d.index} at ${d.position}, pitch ${d.pitch}, nudge ${d.beatNudge}" }
                if (t * 1000 - last > 150) { last = (t * 1000).toLong(); dj.tick(last); dj.advise() }
            }
        } catch (e: Throwable) {
            throw AssertionError("seed $seed after ${"%.2f".format(t)} s, last: $did", e)
        }
    }

    @Test fun nothingBreaks() {
        val seeds = Integer.getInteger("buttons.seeds", 12); val from = Integer.getInteger("buttons.from", 1)
        var bad = 0; var first: Throwable? = null
        for (s in from until from + seeds) try { play(s, 40.0) } catch (e: Throwable) { bad++; if (first == null) first = e }
        first?.let { throw AssertionError("$bad of $seeds broke", it) }
        assertTrue(bad == 0)
    }
}
