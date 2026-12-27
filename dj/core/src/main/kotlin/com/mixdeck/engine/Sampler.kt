package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random

/**
 * The four sampler pads. Each plays one of [BANK]'s one-shot DJ sounds, all synthesised at
 * start-up so the app ships no audio files; holding a pad lets you pick its sound ([assign]).
 */
class Sampler(private val sr: Int) {
    companion object {
        /** Every sound a pad can play, in the picker's order. The first four are the pads' sounds at first. */
        val BANK = listOf("HORN", "SIREN", "LASER", "DROP", "KICK", "CLAP", "ROLL", "RISER", "IMPACT", "SCRATCH", "REWIND", "COWBELL",
            "SNARE", "HI-HAT", "OPEN HAT", "CRASH", "TOM", "SHAKER", "ORCH HIT", "BRASS", "WHOOSH", "DOWNLIFT", "TAPE STOP", "ZAP", "HEY!", "SUB BOOM", "VINYL", "CHIME")
        val ABOUT = listOf(
            "Reggae air horn", "Police-style siren", "Laser zap", "Sub drop for when the beat comes back",
            "Deep 808 kick", "Hand clap", "Snare roll that builds up", "Noise riser before a drop",
            "Big boom", "Record scratch", "Rewind (spin-back)", "808 cowbell",
            "Snare hit", "Closed hi-hat", "Open hi-hat", "Crash cymbal", "Tom hit", "Shaker", "Orchestra hit", "Brass stab",
            "Whoosh past", "Downlifter after a drop", "Tape stop", "Zap", "Crowd-style \"Hey!\" shout", "Long sub boom", "Vinyl crackle", "Chime",
        )

        /** Reads [encode]'s text: four bank numbers (bad or missing ones get the first four). */
        fun decode(text: String?): IntArray {
            val p = text.orEmpty().split(',').mapNotNull { it.trim().toIntOrNull()?.takeIf { n -> n in BANK.indices } }
            return if (p.size == 4) p.toIntArray() else intArrayOf(0, 1, 2, 3)
        }
    }

    private val sounds: List<FloatArray> = listOf(
        airHorn(), siren(), laser(), drop(), kick(), clap(), roll(), riser(), impact(), scratch(), rewind(), cowbell(),
        snare(), hat(0.06), hat(0.5), crash(), tom(), shaker(), orchHit(), brass(), whoosh(), downlift(), tapeStop(), zap(), hey(), subBoom(), vinyl(), chime(),
    )
    /** Which bank sound each pad plays. */
    private val pads = intArrayOf(0, 1, 2, 3)
    private val pos = IntArray(4) { -1 }
    /** What a pad was playing when it was stopped or pressed again. It fades out over 5 ms, so that it doesn't click. */
    private val oldSound = IntArray(4)
    private val oldPos = IntArray(4)
    private val fade = IntArray(4)
    private val fadeLen = (sr * 0.005).toInt()
    var volume = 0.7f
    /** What the last block ended on, so that the volume glides. */
    private var lastGain = Float.NaN

    /** Pad [i]'s sound name, e.g. "HORN". */
    fun name(i: Int) = BANK[pads[i]]
    fun soundOf(i: Int) = pads[i]

    /** Pad [pad] plays bank sound [sound] from now on (it stops if it was playing). */
    fun assign(pad: Int, sound: Int) { if (sound in BANK.indices) { stop(pad); pads[pad] = sound } }
    fun assignAll(p: IntArray) { for (i in 0..3) assign(i, p[i]) }
    fun encode() = pads.joinToString(",")

    fun trigger(i: Int) { stop(i); pos[i] = 0 }
    fun stop(i: Int) {
        if (pos[i] >= 0) { oldSound[i] = pads[i]; oldPos[i] = pos[i]; fade[i] = fadeLen }
        pos[i] = -1
    }
    fun isPlaying(i: Int) = pos[i] >= 0

    fun render(out: FloatArray, frames: Int, master: Float) {
        val gain = volume * master
        val gain0 = if (lastGain.isNaN()) gain else lastGain
        val gainStep = (gain - gain0) / frames.coerceAtLeast(1)
        lastGain = gain
        for (s in 0..3) {
            if (fade[s] > 0) {
                val old = sounds[oldSound[s]]
                for (i in 0 until frames) {
                    if (fade[s] == 0 || oldPos[s] >= old.size) { fade[s] = 0; break }
                    val v = old[oldPos[s]++] * (gain0 + gainStep * (i + 1)) * fade[s]-- / fadeLen
                    out[i * 2] += v; out[i * 2 + 1] += v
                }
            }
            var p = pos[s]
            if (p < 0) continue
            val snd = sounds[pads[s]]
            for (i in 0 until frames) {
                if (p >= snd.size) { p = -1; break }
                val v = snd[p++] * (gain0 + gainStep * (i + 1))
                out[i * 2] += v; out[i * 2 + 1] += v
            }
            pos[s] = p
        }
    }

    private fun len(sec: Double) = (sec * sr).toInt()

    private fun envelope(i: Int, n: Int, attack: Double, release: Double): Double {
        val t = i.toDouble() / sr
        val left = (n - i).toDouble() / sr
        return minOf(1.0, t / attack, left / release)
    }

    /** Classic reggae air horn: a stack of detuned saws with a pitch drop at the start. */
    private fun airHorn(): FloatArray {
        val n = len(1.6)
        val out = FloatArray(n)
        val freqs = doubleArrayOf(466.0, 470.0, 587.0, 700.0)
        val ph = DoubleArray(freqs.size)
        val lp = Biquad().apply { lowPass(sr, 3200.0, 0.9) }
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            // Three blasts: short, short, long.
            val gate = when {
                t < 0.18 -> 1.0
                t < 0.24 -> 0.0
                t < 0.42 -> 1.0
                t < 0.48 -> 0.0
                else -> 1.0
            }
            val bendUp = 1 - 0.08 * exp(-((t % 0.24) * 30))
            var v = 0.0
            for (k in freqs.indices) {
                ph[k] = (ph[k] + freqs[k] * bendUp / sr) % 1.0
                v += 2 * ph[k] - 1
            }
            out[i] = (lp.process(v * 0.18 * gate * envelope(i, n, 0.005, 0.15), 0)).toFloat()
        }
        return out
    }

    private fun siren(): FloatArray {
        val n = len(2.4)
        val out = FloatArray(n)
        var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val f = 700 + 500 * sin(2 * PI * 1.6 * t)
            ph = (ph + f / sr) % 1.0
            val sq = if (ph < 0.5) 1.0 else -1.0
            out[i] = ((sin(2 * PI * ph) * 0.6 + sq * 0.15) * 0.5 * envelope(i, n, 0.02, 0.3)).toFloat()
        }
        return out
    }

    private fun laser(): FloatArray {
        val n = len(0.45)
        val out = FloatArray(n)
        var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val f = 3000 * exp(-t * 9) + 120
            ph = (ph + f / sr) % 1.0
            out[i] = (sin(2 * PI * ph) * 0.5 * envelope(i, n, 0.002, 0.1)).toFloat()
        }
        return out
    }

    /** A sub-bass drop with a noise sweep, for the moment the beat comes back in. */
    private fun drop(): FloatArray {
        val n = len(2.0)
        val out = FloatArray(n)
        var ph = 0.0
        val rnd = Random(7)
        val hp = Biquad()
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val f = 30 + 90 * exp(-t * 2.5)
            ph = (ph + f / sr) % 1.0
            if (i % 64 == 0) hp.highPass(sr, 200 + 8000 * exp(-t * 3), 0.8)
            val noise = hp.process(rnd.nextDouble() * 2 - 1, 0) * 0.15 * exp(-t * 2)
            val sub = kotlin.math.tanh(sin(2 * PI * ph) * 2.5) * 0.55
            out[i] = ((sub + noise) * envelope(i, n, 0.003, 0.5)).toFloat()
        }
        return out
    }

    /** A deep 808 kick: a low tone that drops fast in pitch. */
    private fun kick(): FloatArray {
        val n = len(0.7)
        val out = FloatArray(n)
        var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            ph = (ph + (48 + 110 * exp(-t * 28)) / sr) % 1.0
            out[i] = (kotlin.math.tanh(sin(2 * PI * ph) * 2.2) * 0.75 * exp(-t * 5.5) * envelope(i, n, 0.001, 0.05)).toFloat()
        }
        return out
    }

    /** A hand clap: three quick bursts of filtered noise and a short tail. */
    private fun clap(): FloatArray {
        val n = len(0.45)
        val out = FloatArray(n)
        val rnd = Random(11)
        val bp = Biquad().apply { peaking(sr, 1200.0, 1.2, 12.0) }
        val hp = Biquad().apply { highPass(sr, 700.0, 0.7) }
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val burst = listOf(0.0, 0.011, 0.023).sumOf { st -> if (t >= st) exp(-(t - st) * 180) else 0.0 }
            val tail = if (t > 0.023) exp(-(t - 0.023) * 14) * 0.5 else 0.0
            val x = hp.process(bp.process(rnd.nextDouble() * 2 - 1, 0), 0)
            out[i] = (x * (burst + tail) * 0.45 * envelope(i, n, 0.0005, 0.05)).toFloat()
        }
        return out
    }

    /** A snare roll: hits that come faster and louder for two seconds. */
    private fun roll(): FloatArray {
        val n = len(2.2)
        val out = FloatArray(n)
        val rnd = Random(5)
        var next = 0.0; var gap = 0.25; var hitAt = -1.0
        var ph = 0.0
        val hp = Biquad().apply { highPass(sr, 1500.0, 0.7) }
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            if (t >= next && t < 2.0) { hitAt = t; next = t + gap; gap = maxOf(0.035, gap * 0.82) }
            val since = t - hitAt
            val loud = 0.25 + 0.75 * minOf(1.0, t / 2.0)
            val e = if (hitAt >= 0) exp(-since * 38) else 0.0
            ph = (ph + 190.0 / sr) % 1.0
            val x = hp.process(rnd.nextDouble() * 2 - 1, 0) * 0.8 + sin(2 * PI * ph) * 0.4
            out[i] = (x * e * loud * 0.45 * envelope(i, n, 0.001, 0.15)).toFloat()
        }
        return out
    }

    /** A riser: noise and a tone sweeping up for four seconds, to build into a drop. */
    private fun riser(): FloatArray {
        val n = len(4.0)
        val out = FloatArray(n)
        val rnd = Random(3)
        val bp = Biquad()
        var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val k = t / 4.0
            if (i % 64 == 0) bp.peaking(sr, 300 + 6000 * k * k, 2.0, 18.0)
            ph = (ph + (200 + 1400 * k * k) / sr) % 1.0
            val x = bp.process(rnd.nextDouble() * 2 - 1, 0) * 0.12 + sin(2 * PI * ph) * 0.15 * k
            out[i] = (kotlin.math.tanh(x * 2) * 0.5 * (0.15 + 0.85 * k) * envelope(i, n, 0.05, 0.02)).toFloat()
        }
        return out
    }

    /** A big boom: a deep hit with a burst of noise and a long rumble. */
    private fun impact(): FloatArray {
        val n = len(2.5)
        val out = FloatArray(n)
        val rnd = Random(9)
        val lp = Biquad().apply { lowPass(sr, 900.0, 0.7) }
        var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            ph = (ph + (38 + 70 * exp(-t * 12)) / sr) % 1.0
            val boom = kotlin.math.tanh(sin(2 * PI * ph) * 3) * exp(-t * 1.6) * 0.7
            val crack = lp.process(rnd.nextDouble() * 2 - 1, 0) * (exp(-t * 25) * 0.9 + exp(-t * 2.2) * 0.12)
            out[i] = ((boom + crack) * 0.75 * envelope(i, n, 0.0008, 0.4)).toFloat()
        }
        return out
    }

    /** A record scratch: a burst of sound pushed forward and pulled back, twice. */
    private fun scratch(): FloatArray {
        val n = len(0.75)
        val out = FloatArray(n)
        val rnd = Random(4)
        // A short "record": a tone with grit, read back at a speed that swings forward and back.
        val rec = DoubleArray(len(0.5)) { i -> val t = i.toDouble() / sr; sin(2 * PI * 220 * t) * 0.6 + (rnd.nextDouble() * 2 - 1) * 0.35 }
        val bp = Biquad().apply { peaking(sr, 1800.0, 0.9, 9.0) }
        var p = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val speed = sin(2 * PI * t / 0.375) * 2.4
            p = (p + speed).coerceIn(0.0, rec.size - 2.0)
            val k = p.toInt(); val fr = p - k
            val x = rec[k] * (1 - fr) + rec[k + 1] * fr
            val loud = minOf(1.0, abs(speed) / 1.2)
            out[i] = (bp.process(x, 0) * loud * 0.55 * envelope(i, n, 0.003, 0.05)).toFloat()
        }
        return out
    }

    /** A rewind: the sound winding backwards, fast then slowing, like a record spun back by hand. */
    private fun rewind(): FloatArray {
        val n = len(1.4)
        val out = FloatArray(n)
        val rnd = Random(8)
        var ph = 0.0; var ph2 = 0.0
        val bp = Biquad()
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val sp = 6 * exp(-t * 1.8)
            if (i % 64 == 0) bp.peaking(sr, 400 + 2500 * sp / 6, 1.5, 12.0)
            ph = (ph + 140 * sp / sr) % 1.0
            ph2 = (ph2 + 9 * sp / sr) % 1.0
            val chop = 0.55 + 0.45 * sin(2 * PI * ph2)
            val x = sin(2 * PI * ph) * 0.4 + bp.process(rnd.nextDouble() * 2 - 1, 0) * 0.25
            out[i] = (x * chop * 0.6 * envelope(i, n, 0.01, 0.3)).toFloat()
        }
        return out
    }

    /** The 808 cowbell: two square tones through a bright filter, short. */
    private fun cowbell(): FloatArray {
        val n = len(0.5)
        val out = FloatArray(n)
        var a = 0.0; var b = 0.0
        val bp = Biquad().apply { peaking(sr, 2600.0, 1.0, 8.0) }
        val hp = Biquad().apply { highPass(sr, 500.0, 0.7) }
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            a = (a + 540.0 / sr) % 1.0; b = (b + 800.0 / sr) % 1.0
            val x = (if (a < 0.5) 1.0 else -1.0) + (if (b < 0.5) 1.0 else -1.0)
            val e = if (t < 0.02) 1.0 else exp(-(t - 0.02) * 9)
            out[i] = (hp.process(bp.process(x, 0), 0) * e * 0.16 * envelope(i, n, 0.0005, 0.05)).toFloat()
        }
        return out
    }

    private fun white(rnd: Random) = rnd.nextDouble() * 2 - 1

    /** A snare: a short tone for the drum skin plus a burst of bright noise for the wires. */
    private fun snare(): FloatArray {
        val n = len(0.35); val out = FloatArray(n); val rnd = Random(21)
        val hp = Biquad().apply { highPass(sr, 1800.0, 0.7) }
        var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            ph = (ph + (180 + 60 * exp(-t * 40)) / sr) % 1.0
            val body = sin(2 * PI * ph) * exp(-t * 30) * 0.5
            val wires = hp.process(white(rnd), 0) * exp(-t * 16) * 0.7
            out[i] = ((body + wires) * 0.6 * envelope(i, n, 0.0005, 0.03)).toFloat()
        }
        return out
    }

    /** A hi-hat: metallic noise, closed ([sec] short) or open. */
    private fun hat(sec: Double): FloatArray {
        val n = len(sec + 0.05); val out = FloatArray(n); val rnd = Random(22)
        val hp = Biquad().apply { highPass(sr, 7000.0, 0.8) }
        val pk = Biquad().apply { peaking(sr, 10000.0, 1.5, 6.0) }
        val k = 4.6 / sec
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            out[i] = (pk.process(hp.process(white(rnd), 0), 0) * exp(-t * k) * 0.5 * envelope(i, n, 0.0003, 0.02)).toFloat()
        }
        return out
    }

    /** A crash cymbal: a bright wash of noise that rings for a couple of seconds. */
    private fun crash(): FloatArray {
        val n = len(2.4); val out = FloatArray(n); val rnd = Random(23)
        val hp = Biquad().apply { highPass(sr, 3500.0, 0.6) }
        val pk = Biquad().apply { peaking(sr, 6500.0, 0.8, 5.0) }
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val e = exp(-t * 1.9) * (if (t < 0.01) 1.4 else 1.0)
            out[i] = (pk.process(hp.process(white(rnd), 0), 0) * e * 0.4 * envelope(i, n, 0.0005, 0.3)).toFloat()
        }
        return out
    }

    /** A floor tom: a deep tone that bends down a little. */
    private fun tom(): FloatArray {
        val n = len(0.7); val out = FloatArray(n); var ph = 0.0; val rnd = Random(24)
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            ph = (ph + (95 + 45 * exp(-t * 12)) / sr) % 1.0
            val x = sin(2 * PI * ph) * exp(-t * 5.5) + white(rnd) * exp(-t * 60) * 0.2
            out[i] = (kotlin.math.tanh(x * 1.6) * 0.6 * envelope(i, n, 0.0008, 0.05)).toFloat()
        }
        return out
    }

    /** A shaker: two quick swishes of filtered noise. */
    private fun shaker(): FloatArray {
        val n = len(0.35); val out = FloatArray(n); val rnd = Random(25)
        val bp = Biquad().apply { peaking(sr, 6000.0, 1.0, 10.0) }
        val hp = Biquad().apply { highPass(sr, 3000.0, 0.7) }
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val e = listOf(0.0, 0.16).sumOf { st -> if (t >= st) { val d = t - st; minOf(1.0, d / 0.02) * exp(-d * 28) } else 0.0 }
            out[i] = (hp.process(bp.process(white(rnd), 0), 0) * e * 0.35 * envelope(i, n, 0.001, 0.03)).toFloat()
        }
        return out
    }

    /** An orchestra hit: strings and brass all at once on a chord, a big short stab. */
    private fun orchHit(): FloatArray {
        val n = len(1.1); val out = FloatArray(n)
        val notes = doubleArrayOf(130.8, 196.0, 261.6, 311.1, 392.0, 523.3) // C minor, low to high
        val ph = DoubleArray(notes.size * 2)
        val lp = Biquad().apply { lowPass(sr, 5000.0, 0.7) }
        val rnd = Random(26)
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            var v = 0.0
            for (k in notes.indices) for (d in 0..1) {
                val j = k * 2 + d
                ph[j] = (ph[j] + notes[k] * (if (d == 0) 0.997 else 1.003) / sr) % 1.0
                v += 2 * ph[j] - 1
            }
            val e = exp(-t * 4.0) * (1 + 0.6 * exp(-t * 25))
            out[i] = (kotlin.math.tanh(lp.process(v * 0.09 + white(rnd) * 0.15 * exp(-t * 40), 0) * 1.5) * e * 0.6 * envelope(i, n, 0.002, 0.15)).toFloat()
        }
        return out
    }

    /** A brass stab: a bright chord that swells in for a moment. */
    private fun brass(): FloatArray {
        val n = len(0.6); val out = FloatArray(n)
        val notes = doubleArrayOf(233.1, 293.7, 349.2, 466.2)
        val ph = DoubleArray(notes.size)
        val lp = Biquad()
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            if (i % 32 == 0) lp.lowPass(sr, 600 + 3600 * minOf(1.0, t / 0.05) * exp(-t * 2.5), 1.2)
            var v = 0.0
            for (k in notes.indices) { ph[k] = (ph[k] + notes[k] * (1 + 0.004 * sin(2 * PI * 5 * t)) / sr) % 1.0; v += 2 * ph[k] - 1 }
            out[i] = (kotlin.math.tanh(lp.process(v * 0.25, 0) * 1.8) * 0.55 * envelope(i, n, 0.01, 0.12)).toFloat()
        }
        return out
    }

    /** A whoosh: noise sweeping up and back down, like something flying past. */
    private fun whoosh(): FloatArray {
        val n = len(1.4); val out = FloatArray(n); val rnd = Random(27)
        val bp = Biquad()
        for (i in 0 until n) {
            val t = i.toDouble() / sr; val k = t / 1.4
            val hump = sin(PI * k)
            if (i % 64 == 0) bp.peaking(sr, 400 + 5000 * hump * hump, 1.4, 16.0)
            out[i] = (bp.process(white(rnd), 0) * 0.12 * hump * hump * envelope(i, n, 0.02, 0.05)).toFloat()
        }
        return out
    }

    /** A downlifter: noise and a tone falling away, for after a drop. */
    private fun downlift(): FloatArray {
        val n = len(2.5); val out = FloatArray(n); val rnd = Random(28)
        val bp = Biquad(); var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr; val k = t / 2.5
            if (i % 64 == 0) bp.peaking(sr, 6000 * (1 - k) * (1 - k) + 200, 2.0, 16.0)
            ph = (ph + (1200 * (1 - k) * (1 - k) + 60) / sr) % 1.0
            val x = bp.process(white(rnd), 0) * 0.1 + sin(2 * PI * ph) * 0.18 * (1 - k)
            out[i] = (x * (1 - k) * 0.8 * envelope(i, n, 0.005, 0.2)).toFloat()
        }
        return out
    }

    /** A tape stop: a short chord that slows down and drops in pitch until it stops. */
    private fun tapeStop(): FloatArray {
        val n = len(1.2); val out = FloatArray(n)
        val notes = doubleArrayOf(110.0, 220.0, 277.2, 329.6)
        val ph = DoubleArray(notes.size)
        val lp = Biquad()
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val speed = maxOf(0.0, 1 - (t / 1.1) * (t / 1.1))
            if (i % 32 == 0) lp.lowPass(sr, 300 + 4000 * speed, 0.8)
            var v = 0.0
            for (k in notes.indices) { ph[k] = (ph[k] + notes[k] * speed / sr) % 1.0; v += 2 * ph[k] - 1 }
            out[i] = (lp.process(v * 0.2, 0) * minOf(1.0, speed * 3) * 0.7 * envelope(i, n, 0.005, 0.05)).toFloat()
        }
        return out
    }

    /** A zap: a quick buzzy sweep down. */
    private fun zap(): FloatArray {
        val n = len(0.3); val out = FloatArray(n); var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            ph = (ph + (1800 * exp(-t * 18) + 80) / sr) % 1.0
            val sq = if (ph < 0.5) 1.0 else -1.0
            out[i] = (sq * 0.25 * exp(-t * 6) * envelope(i, n, 0.001, 0.05)).toFloat()
        }
        return out
    }

    /**
     * "Hey!": a short shout made of a buzzy voice through the mouth shapes of "eh" then "ee"
     * (formant filters), with a breath of "h" at the start and a few voices for a crowd.
     */
    private fun hey(): FloatArray {
        val n = len(0.55); val out = FloatArray(n); val rnd = Random(29)
        val voices = doubleArrayOf(185.0, 196.0, 220.0)
        val ph = DoubleArray(voices.size)
        val f1 = Biquad(); val f2 = Biquad(); val f3 = Biquad()
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            val k = minOf(1.0, maxOf(0.0, (t - 0.12) / 0.25))           // "eh" → "ee"
            if (i % 32 == 0) {
                f1.peaking(sr, 600 - 280 * k, 4.0, 18.0)
                f2.peaking(sr, 1800 + 500 * k, 5.0, 16.0)
                f3.peaking(sr, 2700 + 300 * k, 6.0, 10.0)
            }
            var v = 0.0
            for (j in voices.indices) {
                val bend = 1 + 0.06 * exp(-t * 8) - 0.04 * maxOf(0.0, t - 0.3)
                ph[j] = (ph[j] + voices[j] * bend / sr) % 1.0
                v += 2 * ph[j] - 1
            }
            val breath = white(rnd) * (if (t < 0.06) 0.6 else 0.05)
            val voiced = if (t < 0.04) 0.0 else minOf(1.0, (t - 0.04) / 0.03)
            val x = f3.process(f2.process(f1.process(v * 0.12 * voiced + breath * 0.4, 0), 0), 0)
            out[i] = (kotlin.math.tanh(x * 0.8) * 0.6 * envelope(i, n, 0.005, 0.12)).toFloat()
        }
        return out
    }

    /** A long sub boom: a very deep hit that rumbles for a few seconds. */
    private fun subBoom(): FloatArray {
        val n = len(3.5); val out = FloatArray(n); var ph = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            ph = (ph + (34 + 50 * exp(-t * 8)) / sr) % 1.0
            out[i] = (kotlin.math.tanh(sin(2 * PI * ph) * 2.4) * exp(-t * 0.9) * 0.7 * envelope(i, n, 0.002, 0.6)).toFloat()
        }
        return out
    }

    /** Vinyl crackle: pops and hiss of an old record for a few seconds. */
    private fun vinyl(): FloatArray {
        val n = len(4.0); val out = FloatArray(n); val rnd = Random(30)
        val lp = Biquad().apply { lowPass(sr, 6000.0, 0.7) }
        val hp = Biquad().apply { highPass(sr, 800.0, 0.7) }
        var pop = 0.0
        for (i in 0 until n) {
            if (rnd.nextDouble() < 18.0 / sr) pop = (0.4 + rnd.nextDouble() * 0.6) * (if (rnd.nextBoolean()) 1 else -1)
            val x = hp.process(lp.process(white(rnd) * 0.03 + pop, 0), 0)
            pop *= 0.6
            out[i] = (x * 0.5 * envelope(i, n, 0.2, 0.4)).toFloat()
        }
        return out
    }

    /** A chime: a bell-like ring with inharmonic partials. */
    private fun chime(): FloatArray {
        val n = len(2.5); val out = FloatArray(n)
        val parts = doubleArrayOf(1.0, 2.76, 5.4, 8.93); val amps = doubleArrayOf(1.0, 0.5, 0.3, 0.15)
        val ph = DoubleArray(parts.size)
        for (i in 0 until n) {
            val t = i.toDouble() / sr
            var v = 0.0
            for (k in parts.indices) { ph[k] = (ph[k] + 880.0 * parts[k] / sr) % 1.0; v += sin(2 * PI * ph[k]) * amps[k] * exp(-t * (1.2 + k * 1.5)) }
            out[i] = (v * 0.3 * envelope(i, n, 0.001, 0.3)).toFloat()
        }
        return out
    }
}
