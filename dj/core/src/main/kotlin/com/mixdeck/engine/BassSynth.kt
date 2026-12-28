package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.tanh

/**
 * The instrument keyboard's sounds, in three groups. The first six basses are a plucked bass
 * string played different ways; 808 and SUB are the deep electronic ones; the rest are analog
 * basses, plucked strings (bouzouki, guitars) and keys. [string] says which are strings.
 * [register] is the MIDI note the on-screen keys start around for the sound.
 */
enum class BassSound(val label: String, val string: Boolean, val group: Group, val register: Int) {
    FINGER("FINGER", true, Group.BASS, 34), PICK("PICK", true, Group.BASS, 34), SLAP("SLAP", true, Group.BASS, 34),
    MUTED("MUTED", true, Group.BASS, 34), UPRIGHT("UPRIGHT", true, Group.BASS, 34), FRETLESS("FRETLESS", true, Group.BASS, 34),
    B808("808", false, Group.BASS, 34), SUB("SUB", false, Group.BASS, 34),
    SWEET("SWEET", false, Group.BASS, 34), MOOG("MOOG", false, Group.BASS, 34), ACID("ACID", false, Group.BASS, 34),
    REESE("REESE", false, Group.BASS, 34), DEEP_HOUSE("DEEP HOUSE", false, Group.BASS, 34),
    BOUZOUKI("BOUZOUKI", true, Group.STRINGS, 62), BOUZOUKI_3("OLD BOUZOUKI", true, Group.STRINGS, 62),
    BOUZOUKI_TREMOLO("BOUZOUKI TREM", true, Group.STRINGS, 62), TZOURAS("TZOURAS", true, Group.STRINGS, 62),
    BAGLAMAS("BAGLAMAS", true, Group.STRINGS, 74), E_GUITAR_CLEAN("CLEAN GUITAR", true, Group.STRINGS, 52),
    E_GUITAR_DRIVE("DRIVE GUITAR", true, Group.STRINGS, 52), ACOUSTIC("ACOUSTIC", true, Group.STRINGS, 52),
    E_PIANO("E-PIANO", false, Group.KEYS, 52), ORGAN("ORGAN", false, Group.KEYS, 52),
    STRINGS_PAD("STRINGS", false, Group.KEYS, 52), LEAD("LEAD", false, Group.KEYS, 60);

    enum class Group(val label: String) { BASS("Bass"), STRINGS("Strings"), KEYS("Keys & synths") }

    /** One line for the sound picker. */
    val about: String get() = when (this) {
        FINGER -> "Jazz bass played with the fingers: warm and deep"
        PICK -> "Played with a pick: brighter, more attack"
        SLAP -> "Slap and pop: funky, punchy"
        MUTED -> "Palm-muted: short and thumpy"
        UPRIGHT -> "Upright (double) bass: woody, soft attack"
        FRETLESS -> "Fretless: smooth, singing"
        B808 -> "808: deep hip-hop boom"
        SUB -> "Sub: a pure deep tone that holds"
        SWEET -> "Sweet bass: round and singing"
        MOOG -> "Analog bass: fat and punchy"
        ACID -> "Acid bass: squelchy (hit harder or push the mod wheel)"
        REESE -> "Reese: wide and growly"
        DEEP_HOUSE -> "Deep house bass: round, plucky thump"
        BOUZOUKI -> "Modern 4-course bouzouki: bright, full (mod wheel = tremolo)"
        BOUZOUKI_3 -> "3-course bouzouki, the old rebetiko sound: drier, wiry"
        BOUZOUKI_TREMOLO -> "Bouzouki that keeps picking while you hold a key"
        TZOURAS -> "Tzouras: the bouzouki's smaller, nasal brother"
        BAGLAMAS -> "Baglamas: tiny and very high, short and sparkling"
        E_GUITAR_CLEAN -> "Electric guitar, clean"
        E_GUITAR_DRIVE -> "Electric guitar, overdrive"
        ACOUSTIC -> "Acoustic guitar: steel strings, woody body"
        E_PIANO -> "Electric piano: warm, barks when hit hard"
        ORGAN -> "Drawbar organ (mod wheel = rotary speaker)"
        STRINGS_PAD -> "String pad: warm ensemble, slow swell"
        LEAD -> "Synth lead: one note at a time, glides"
    }
}

/**
 * A small instrument you play over the mix (the keys on the console, a computer's keys or a MIDI
 * keyboard). The string sounds are a model of a real string: a pluck goes round and round a delay
 * one wave long, losing a little treble each time, the way a string rings and mellows; bending
 * changes the delay's length smoothly. Under the basses sits a pure tone at the note's own pitch
 * for weight, and a little warm drive adds the overtones that let small speakers carry the bass.
 * The analog sounds are oscillators through a resonant 4-pole ladder filter; the electric piano is
 * FM; the organ is drawbars (sine harmonics) with a rotary speaker. Up to [maxVoices] notes at once.
 * Call everything under the mixer lock; [render] adds to the mix, so it is heard and recorded
 * like the sampler.
 */
class BassSynth(private val sr: Int) {
    var sound = BassSound.FINGER
    var volume = 0.85f
    val maxVoices = 8

    private enum class Model { BASS_STRING, STRING, B808, SUB, ANALOG, EPIANO, ORGAN }

    private fun model(s: BassSound) = when (s) {
        BassSound.FINGER, BassSound.PICK, BassSound.SLAP, BassSound.MUTED, BassSound.UPRIGHT, BassSound.FRETLESS -> Model.BASS_STRING
        BassSound.BOUZOUKI, BassSound.BOUZOUKI_3, BassSound.BOUZOUKI_TREMOLO, BassSound.TZOURAS, BassSound.BAGLAMAS, BassSound.E_GUITAR_CLEAN, BassSound.E_GUITAR_DRIVE, BassSound.ACOUSTIC -> Model.STRING
        BassSound.B808 -> Model.B808
        BassSound.SUB -> Model.SUB
        BassSound.E_PIANO -> Model.EPIANO
        BassSound.ORGAN -> Model.ORGAN
        else -> Model.ANALOG
    }

    /** How each bass string sound is played: pluck, how long it rings, its tone, and how much deep tone is under it. */
    private class Feel(
        val bright: Double, val pickAt: Double, val pickDepth: Double, val damp: Double, val ring: Double,
        val cutoff: Double, val q: Double, val sub: Double, val drive: Double, val attack: Double,
        val pop: Double = 0.0, val body: Double = 0.0, val swell: Double = 0.0,
    )

    private fun feel(s: BassSound) = when (s) {
        BassSound.FINGER -> Feel(0.14, 0.24, 0.45, 0.24, 6.5, 950.0, 0.8, 0.85, 2.2, 0.004)
        BassSound.PICK -> Feel(0.5, 0.12, 0.55, 0.12, 6.0, 2300.0, 0.9, 0.65, 2.4, 0.001)
        BassSound.SLAP -> Feel(0.75, 0.08, 0.35, 0.18, 3.5, 3600.0, 1.1, 0.8, 2.8, 0.0005, pop = 0.9)
        BassSound.MUTED -> Feel(0.2, 0.2, 0.4, 0.5, 0.42, 650.0, 0.75, 1.0, 2.0, 0.003)
        BassSound.UPRIGHT -> Feel(0.08, 0.3, 0.3, 0.32, 2.6, 800.0, 0.7, 0.85, 1.7, 0.012, body = 0.6)
        BassSound.FRETLESS -> Feel(0.12, 0.25, 0.4, 0.1, 8.0, 1300.0, 2.2, 0.75, 2.0, 0.006, swell = 0.12)
        else -> Feel(0.1, 0.2, 0.4, 0.2, 6.0, 900.0, 0.8, 1.0, 2.0, 0.004)
    }

    /** A plucked string (bouzouki, guitars): pluck, loop damping, ring time, pickup place, level. */
    private class StringFeel(
        val bright: Double, val pickAt: Double, val pickDepth: Double, val grit: Double, val damp: Double,
        val ring: Double, val pickup: Double, val attack: Double, val trim: Double,
    )

    private fun stringFeel(s: BassSound) = when (s) {
        BassSound.BOUZOUKI, BassSound.BOUZOUKI_TREMOLO -> StringFeel(0.8, 0.09, 0.55, 3.0, 0.05, 2.8, 0.0, 0.0006, 0.37)
        BassSound.BOUZOUKI_3 -> StringFeel(0.88, 0.07, 0.6, 3.4, 0.05, 2.3, 0.0, 0.0005, 0.4)
        BassSound.TZOURAS -> StringFeel(0.85, 0.075, 0.6, 3.2, 0.055, 2.2, 0.0, 0.0005, 0.38)
        BassSound.BAGLAMAS -> StringFeel(0.92, 0.08, 0.55, 3.2, 0.02, 4.5, 0.0, 0.0004, 0.4)
        BassSound.E_GUITAR_CLEAN -> StringFeel(0.45, 0.16, 0.5, 2.5, 0.11, 4.0, 0.27, 0.001, 0.51)
        BassSound.E_GUITAR_DRIVE -> StringFeel(0.5, 0.13, 0.5, 2.5, 0.09, 5.5, 0.17, 0.001, 0.2)
        else -> StringFeel(0.6, 0.13, 0.5, 2.8, 0.08, 4.5, 0.0, 0.0008, 0.51)   // ACOUSTIC
    }

    /**
     * The bouzouki family's courses, two strings each: notes below [octaveBelow] are played on a course
     * that pairs the string with its octave ([octave] loud), the others on two in unison ([unison]) that
     * are never quite in tune with each other, up to [cents] apart: the shimmer. [click]: the plectrum.
     * The model is the one of our own bouzouki tab app, which made its practice music with it.
     */
    private class Course(val octaveBelow: Int, val octave: Double, val unison: Double, val cents: Double, val click: Double, val tremolo: Double = 0.0)

    private fun course(s: BassSound): Course? = when (s) {
        BassSound.BOUZOUKI -> Course(57, 0.55, 0.9, 4.5, 0.16)                      // C F A D: octaves on C and F
        BassSound.BOUZOUKI_TREMOLO -> Course(57, 0.55, 0.9, 4.5, 0.12, tremolo = 0.75)
        BassSound.BOUZOUKI_3 -> Course(57, 0.7, 0.9, 5.0, 0.2)                      // D A D: an octave on the low D
        BassSound.TZOURAS -> Course(57, 0.65, 0.9, 5.0, 0.18)
        BassSound.BAGLAMAS -> Course(69, 0.7, 0.9, 5.0, 0.2)                        // the same an octave up
        else -> null
    }

    /**
     * An analog patch: oscillator levels (saws, detune in cents, square, triangle, a clean sine at
     * the note for depth), the ladder filter (cutoff Hz at 110 Hz, key tracking, resonance 0..4,
     * envelope in octaves and its decay), the amp envelope, warm drive, glide and vibrato depth.
     */
    private class Patch(
        val saw: Double, val saws: Int, val detune: Double, val sq: Double, val tri: Double, val sine: Double,
        val cutoff: Double, val track: Double, val res: Double, val envAmt: Double, val envDecay: Double, val velCut: Double,
        val attack: Double, val decay: Double, val sustain: Double, val release: Double,
        val drive: Double, val glide: Double, val vib: Double, val trim: Double,
        val lfoCut: Double = 0.0, val preGain: Double = 0.8,
    )

    private fun patch(s: BassSound) = when (s) {
        BassSound.SWEET -> Patch(0.35, 1, 0.0, 0.0, 0.8, 1.0, 260.0, 0.6, 0.3, 1.2, 0.5, 1.0,
            0.012, 1.6, 0.8, 0.07, 1.6, 0.0, 0.35, 1.0)
        BassSound.MOOG -> Patch(0.9, 1, 0.0, 0.7, 0.0, 0.55, 170.0, 0.5, 1.9, 3.2, 0.22, 1.2,
            0.002, 0.5, 0.65, 0.07, 1.9, 0.0, 0.3, 1.0)
        BassSound.ACID -> Patch(1.0, 1, 0.0, 0.0, 0.0, 0.3, 230.0, 0.4, 2.8, 4.2, 0.2, 2.0,
            0.002, 0.35, 0.55, 0.06, 1.5, 0.0, 0.0, 1.25)
        BassSound.REESE -> Patch(0.55, 3, 14.0, 0.0, 0.0, 0.6, 330.0, 0.5, 1.1, 0.8, 0.4, 1.0,
            0.006, 1.0, 1.0, 0.07, 1.8, 0.0, 0.3, 1.0, lfoCut = 0.55)
        BassSound.DEEP_HOUSE -> Patch(0.0, 1, 0.0, 0.55, 0.0, 1.0, 280.0, 0.5, 0.7, 2.6, 0.12, 1.2,
            0.002, 0.35, 0.35, 0.06, 1.5, 0.0, 0.3, 1.0)
        BassSound.STRINGS_PAD -> Patch(0.45, 3, 9.0, 0.0, 0.0, 0.0, 1500.0, 0.35, 0.25, 0.4, 1.5, 1.5,
            0.35, 1.0, 1.0, 0.15, 0.0, 0.0, 0.3, 0.96)
        else -> Patch(0.6, 2, 7.0, 0.35, 0.0, 0.0, 1100.0, 0.5, 1.3, 1.6, 0.3, 1.2,   // LEAD
            0.003, 0.4, 0.8, 0.1, 0.0, 0.035, 0.5, 1.1)
    }

    private val bufSize = sr / 18 + 8

    private inner class Voice {
        var note = -1; var gate = false; var t = 0.0; var rel = 0.0; var born = 0L
        var snd = BassSound.FINGER; var model = Model.BASS_STRING; var vel = 0.8; var amp = 1.0
        var f: Feel = feel(BassSound.FINGER)
        var sf: StringFeel = stringFeel(BassSound.ACOUSTIC)
        var p: Patch = patch(BassSound.LEAD)
        // The strings: up to three (a bouzouki course), each one wave of it going round.
        val bufs = Array(3) { FloatArray(bufSize) }
        var w = 0; var lines = 1; var damp = 0.2; var bright = 0.2
        val period = DoubleArray(3); val lp = DoubleArray(3); val lineGain = DoubleArray(3)
        val tone = Biquad(); val bodyLo = Biquad(); val bodyHi = Biquad()
        var dcX = 0.0; var dcY = 0.0
        // The deep tone under it (and the whole of SUB and 808); oscillator phases.
        var phase = 0.0; var level = 0.0; var subEnv = 0.0
        val ph = DoubleArray(3); val det = DoubleArray(3)
        // Analog filter, envelopes.
        var y1 = 0.0; var y2 = 0.0; var y3 = 0.0; var y4 = 0.0; var g = 0.1; var fe = 0.0; var feK = 1.0
        var env = 0.0; var stage = 0; var atkStep = 1.0; var decK = 0.0; var sus = 1.0; var relK = 0.0
        var cur = 0.0; var glideK = 1.0; var hz = 110.0; var lfoPh = 0.0
        var e1 = 0.0; var e2 = 0.0; var e1K = 1.0; var e2K = 1.0; var click = 0.0; var clickLp = 0.0
        val ow = DoubleArray(ORGAN_H.size)
        var tremT = 0.0; var tremN = 0
        var course: Course? = null; var clickAmp = 0.0; var clickX = 0.0
        // De-click on steal / re-pluck: the old sound's last value glides away over a few ms.
        var lastOut = 0.0; var dcPending = false; var dcOff = 0.0; var dcFade = 0.0
    }

    private val voices = Array(maxVoices) { Voice() }
    private var clock = 0L
    private var seed = 12345

    // Performance controls.
    private var bendTarget = 0.0; private var bendNow = 0.0
    private var modTarget = 0.0; private var modNow = 0.0
    private var sustainOn = false
    private val deferred = BooleanArray(128)
    private val leadStack = IntArray(16); private var leadN = 0
    private var lfoPh = 0.0

    // Per-render scratch.
    private var bendArr = DoubleArray(0); private var vibArr = DoubleArray(0); private var modArr = DoubleArray(0)
    private var bus = FloatArray(0); private var dry = FloatArray(0); private var outL = FloatArray(0); private var outR = FloatArray(0)
    private val raw = DoubleArray(bufSize); private val shaped = DoubleArray(bufSize)

    // The sound's own after-stage (body, amp, cab, chorus, rotary), shared by its voices.
    private var busSound: BassSound? = null
    private val busF = Array(6) { Biquad() }
    private var busPre = 0; private var busPost = 0
    private val dly = FloatArray(4096); private var dw = 0
    private var chPh = 0.0; private var rotPh = 0.0; private var rotSpeed = 0.0
    private var bdcX = 0.0; private var bdcY = 0.0
    private var busTail = 0
    private var compEnv = 0.0
    private val rotUp = coef(0.8); private val rotDown = coef(1.5)

    /** Any note sounding (held or still ringing out). */
    val active: Boolean get() { for (v in voices) if (v.note >= 0) return true; return false }
    fun isHeld(note: Int): Boolean { for (v in voices) if (v.note == note && v.gate) return true; return false }

    private fun freq(note: Double) = 440.0 * 2.0.pow((note - 69) / 12.0)
    private fun freq(note: Int) = freq(note.toDouble())
    private fun noise(): Double { seed = seed * 1103515245 + 12345; return ((seed ushr 9) and 0xFFFF) / 32768.0 - 1.0 }
    private fun velGain(v: Double) = (0.25 + 0.75 * v) / 0.85
    private fun coef(time: Double) = 1 - exp(-1.0 / (maxOf(time, 1e-4) * sr))

    /** Pitch bend in semitones (e.g. ±2 from a MIDI wheel): glides there smoothly, for every note. */
    fun bend(semitones: Float) { bendTarget = semitones.toDouble().coerceIn(-24.0, 24.0) }

    /** Mod wheel 0..1: vibrato; tremolo picking on the bouzouki; rotary speaker on the organ; opens the acid filter. */
    fun mod(amount: Float) { modTarget = amount.toDouble().coerceIn(0.0, 1.0) }

    /** Sustain pedal: while it is down, letting go of keys doesn't stop their notes until it comes up. */
    fun sustain(on: Boolean) {
        sustainOn = on
        if (!on) for (n in 0 until 128) if (deferred[n]) { deferred[n] = false; release(n) }
    }

    private fun pickVoice(note: Int): Voice {
        for (v in voices) if (v.note == note && v.snd == sound) return v
        for (v in voices) if (v.note < 0) return v
        var best: Voice? = null
        for (v in voices) if (!v.gate && (best == null || v.born < best.born)) best = v
        if (best != null) return best
        best = voices[0]
        for (v in voices) if (v.born < best!!.born) best = v
        return best!!
    }

    /**
     * Starts MIDI note [note] (36 = C2) at [velocity] 0..1: harder is louder and brighter. Playing
     * a note that is still ringing plucks it again.
     */
    fun noteOn(note: Int, velocity: Float = 0.8f) {
        if (note !in 0..127) return
        val vel = velocity.toDouble().coerceIn(0.02, 1.0)
        val s = sound
        deferred[note] = false
        val m = model(s)
        if (s == BassSound.LEAD) {
            // One note at a time: a new key glides the sounding note over (legato).
            for (v in voices) if (v.gate && v.snd == BassSound.LEAD) {
                pushLead(note); v.note = note; v.vel = vel; v.amp = velGain(vel) * v.p.trim; return
            }
            leadN = 0; pushLead(note)
        }
        val v = pickVoice(note)
        val sounding = v.note >= 0
        val same = sounding && v.note == note && v.snd == s
        if (sounding && (!same || m == Model.BASS_STRING || m == Model.STRING)) v.dcPending = true
        val fresh = !same
        v.note = note; v.gate = true; v.t = 0.0; v.rel = 0.0; v.born = ++clock; v.snd = s; v.model = m; v.vel = vel
        if (fresh) {
            v.tone.reset(); v.bodyLo.reset(); v.bodyHi.reset(); v.dcX = 0.0; v.dcY = 0.0
            v.phase = 0.0; v.level = 0.0; v.subEnv = 0.0
            v.y1 = 0.0; v.y2 = 0.0; v.y3 = 0.0; v.y4 = 0.0; v.env = 0.0
            v.ph[0] = 0.0; v.ph[1] = (noise() + 1) / 2; v.ph[2] = (noise() + 1) / 2
            for (l in 0..2) v.lp[l] = 0.0
            v.cur = note.toDouble(); v.clickLp = 0.0
        }
        v.amp = velGain(vel)
        when (m) {
            Model.BASS_STRING -> startBassString(v, fresh)
            Model.STRING -> startString(v, fresh)
            Model.ANALOG -> startAnalog(v)
            Model.EPIANO -> startEPiano(v)
            Model.ORGAN -> startOrgan(v)
            else -> {}
        }
    }

    private fun pushLead(note: Int) {
        var j = 0
        for (i in 0 until leadN) if (leadStack[i] != note) leadStack[j++] = leadStack[i]
        leadN = j
        if (leadN == leadStack.size) { System.arraycopy(leadStack, 1, leadStack, 0, leadN - 1); leadN-- }
        leadStack[leadN++] = note
    }

    /** The loop filter's own delay (in samples) at [hz]: taken off the delay so strings play in tune. */
    private fun loopDelay(c: Double, hz: Double): Double {
        val w = 2 * PI * hz / sr; val a = 1 - c
        return atan2(a * sin(w), 1 - a * cos(w)) / w
    }

    private fun startBassString(v: Voice, fresh: Boolean) {
        val f = feel(v.snd); v.f = f
        val vb = 0.55 + 0.5625 * v.vel           // 1 at the default velocity
        v.bright = (f.bright * vb).coerceAtMost(0.95)
        v.damp = (f.damp * (1.3 - 0.375 * v.vel)).coerceIn(0.02, 0.9)
        v.lines = 1; v.lineGain[0] = 1.0
        v.period[0] = sr / freq(v.note)
        if (fresh) v.bufs[0].fill(0f)
        excite(v, 0, v.period[0], v.bright, f.pickAt, f.pickDepth, 2.5, 1.0, if (fresh) 0.0 else 0.25)
        v.tone.lowPass(sr, (f.cutoff * 2.0.pow((v.vel - 0.8) * 1.5)).coerceAtMost(sr * 0.45), f.q)
        v.bodyLo.peaking(sr, 105.0, 1.4, 6.0 * f.body)
        v.bodyHi.peaking(sr, 240.0, 2.0, 4.0 * f.body)
    }

    private fun startString(v: Voice, fresh: Boolean) {
        val f = stringFeel(v.snd); v.sf = f
        val vb = 0.55 + 0.5625 * v.vel
        v.bright = (f.bright * vb).coerceAtMost(0.97)
        v.damp = (f.damp * (1.3 - 0.375 * v.vel)).coerceIn(0.01, 0.9)
        val hz = freq(v.note)
        val course = course(v.snd); v.course = course
        var pickAt = f.pickAt
        if (course != null) {
            // No two strokes are the same: where the plectrum lands, and how the pair is tuned.
            pickAt *= 1 + 0.25 * noise()
            val apart = 2.0.pow(course.cents * (0.65 + 0.35 * noise()) / 1200)
            v.lines = 2; v.lineGain[0] = 1.0
            if (v.note < course.octaveBelow) { v.period[1] = sr / (hz * 2 * apart); v.lineGain[1] = course.octave }
            else { v.period[1] = sr / (hz * apart); v.lineGain[1] = course.unison }
            v.clickAmp = course.click * (0.4 + 0.75 * v.vel)
        } else { v.lines = 1; v.lineGain[0] = 1.0 }
        v.period[0] = sr / hz
        v.amp *= f.trim
        for (l in 0 until v.lines) {
            if (fresh) v.bufs[l].fill(0f)
            excite(v, l, v.period[l], v.bright, pickAt + 0.02 * l, f.pickDepth, f.grit, 1.0, if (fresh) 0.0 else 0.3)
        }
        v.tremT = 1.0 / 14; v.tremN = 0
    }

    private fun startAnalog(v: Voice) {
        val p = patch(v.snd); v.p = p
        // Two saws sit either side of the note; with three, the middle one is on it.
        if (p.saws == 2) { v.det[0] = 2.0.pow(p.detune / 2400); v.det[1] = 2.0.pow(-p.detune / 2400) }
        else { v.det[0] = 1.0; v.det[1] = 2.0.pow(p.detune / 1200) }
        v.det[2] = 2.0.pow(-p.detune / 1200)
        v.amp *= p.trim
        v.stage = 0; v.atkStep = 1.0 / (p.attack * sr); v.decK = coef(p.decay); v.sus = p.sustain; v.relK = coef(p.release)
        v.fe = 1.0; v.feK = exp(-CTL / (p.envDecay * sr))
        v.glideK = if (p.glide > 0) 1 - exp(-CTL / (p.glide * sr)) else 1.0
        v.hz = freq(v.cur)
    }

    private fun startEPiano(v: Voice) {
        v.amp *= 0.9
        v.stage = 0; v.atkStep = 1.0 / (0.0015 * sr)
        // Low tines ring longer than high ones.
        v.decK = coef(2.6 * 2.0.pow(-(v.note - 60) / 24.0)); v.sus = 0.0; v.relK = coef(0.09)
        v.e1 = 1.0; v.e1K = exp(-1.0 / (0.35 * sr)); v.e2 = 1.0; v.e2K = exp(-1.0 / (0.025 * sr))
    }

    private fun startOrgan(v: Voice) {
        v.amp *= 0.26
        v.stage = 0; v.atkStep = 1.0 / (0.004 * sr); v.sus = 1.0; v.decK = 0.0; v.relK = coef(0.035)
        val hz = freq(v.note); val up = 0.6 + 0.5 * v.vel
        for (k in ORGAN_H.indices) v.ow[k] = if (hz * ORGAN_H[k] > sr * 0.45) 0.0 else ORGAN_W[k] * (if (k >= 2) up else 1.0)
        v.click = 0.35 * v.vel; v.e1 = 0.6 * v.vel; v.e1K = exp(-1.0 / (0.28 * sr))
    }

    /**
     * Sets string [l] going: its shape right after the finger or pick lets go. Mostly a smooth
     * shape plucked part-way along (which carries the fundamental and thins some overtones out,
     * as on a real string) with filtered noise for the grit. [keepOld] of what was ringing stays
     * (a re-pluck of a ringing string).
     */
    private fun excite(v: Voice, l: Int, period: Double, bright: Double, pickAt: Double, pickDepth: Double, grit: Double, scale: Double, keepOld: Double) {
        val n = (period.toInt() + 2).coerceIn(4, bufSize - 4)
        var lp = 0.0; var lp2 = 0.0
        for (i in 0 until n) {
            lp += (noise() - lp) * bright; lp2 += (lp - lp2) * bright
            val x = i.toDouble() / n
            val shape = if (x < pickAt) x / pickAt else (1 - x) / (1 - pickAt)
            raw[i] = (shape - 0.5) * 1.6 + lp2 * grit
        }
        val at = (n * pickAt).toInt().coerceAtLeast(1)
        var mean = 0.0
        for (i in 0 until n) { shaped[i] = raw[i] - pickDepth * raw[(i + n - at) % n]; mean += shaped[i] }
        mean /= n
        var peak = 1e-6
        for (i in 0 until n) { shaped[i] -= mean; if (abs(shaped[i]) > peak) peak = abs(shaped[i]) }
        val buf = v.bufs[l]
        var idx = v.w - n; if (idx < 0) idx += bufSize
        val k = scale / peak
        for (i in 0 until n) {
            buf[idx] = (buf[idx] * keepOld + shaped[i] * k).toFloat()
            idx++; if (idx == bufSize) idx = 0
        }
    }

    /** Lets go of [note] (deferred while the sustain pedal is down). */
    fun noteOff(note: Int) {
        if (note !in 0..127) return
        if (sustainOn) { deferred[note] = true; return }
        release(note)
    }

    private fun release(note: Int) {
        // The lead goes back to the key still held, if any.
        var inStack = false
        var j = 0
        for (i in 0 until leadN) if (leadStack[i] == note) inStack = true else leadStack[j++] = leadStack[i]
        leadN = j
        if (inStack) for (v in voices) if (v.gate && v.snd == BassSound.LEAD && v.note == note && leadN > 0) {
            v.note = leadStack[leadN - 1]; return
        }
        for (v in voices) if (v.note == note && v.gate) gateOff(v)
    }

    private fun gateOff(v: Voice) { v.gate = false; if (v.stage < 2) v.stage = 2 }

    fun allOff() {
        for (v in voices) if (v.gate) gateOff(v)
        deferred.fill(false); leadN = 0
    }

    private fun ensure(frames: Int) {
        if (bus.size >= frames) return
        bendArr = DoubleArray(frames); vibArr = DoubleArray(frames); modArr = DoubleArray(frames)
        bus = FloatArray(frames); dry = FloatArray(frames); outL = FloatArray(frames); outR = FloatArray(frames)
    }

    /** What the last block ended on, so that the volume glides. */
    private var lastGain = Double.NaN

    fun render(out: FloatArray, frames: Int, master: Float) {
        val any = active
        if (!any && busTail <= 0) { bendNow = bendTarget; modNow = modTarget; lastGain = Double.NaN; return }
        ensure(frames)
        val dt = 1.0 / sr
        // The wheels, glided per sample so nothing steps.
        val bk = coef(0.008); val mk = coef(0.012)
        for (i in 0 until frames) {
            bendNow += (bendTarget - bendNow) * bk
            if (abs(bendNow - bendTarget) < 1e-7) bendNow = bendTarget
            bendArr[i] = if (bendNow == 0.0) 1.0 else exp(bendNow * LN2 / 12)
            modNow += (modTarget - modNow) * mk
            modArr[i] = modNow
            lfoPh += 5.5 * dt; if (lfoPh >= 1) lfoPh -= 1
            vibArr[i] = modNow * sinT(lfoPh)
        }
        if (busSound != sound) configureBus(sound)
        java.util.Arrays.fill(bus, 0, frames, 0f); java.util.Arrays.fill(dry, 0, frames, 0f)
        for (v in voices) {
            if (v.note < 0) continue
            val dst = if (v.snd == busSound) bus else dry
            when (v.model) {
                Model.BASS_STRING -> renderBassString(v, dst, frames, dt)
                Model.STRING -> renderString(v, dst, frames, dt)
                Model.B808 -> render808(v, dst, frames, dt)
                Model.SUB -> renderSub(v, dst, frames, dt)
                Model.ANALOG -> renderAnalog(v, dst, frames, dt)
                Model.EPIANO -> renderEPiano(v, dst, frames, dt)
                Model.ORGAN -> renderOrgan(v, dst, frames, dt)
            }
        }
        postBus(frames, dt)
        // Level, then a gentle limiter for big chords and a soft ceiling: it never clips on its own.
        val gain = 0.95 * volume * master
        val gain0 = if (lastGain.isNaN()) gain else lastGain
        val gainStep = (gain - gain0) / frames.coerceAtLeast(1)
        lastGain = gain
        val relC = coef(0.15)
        for (i in 0 until frames) {
            val g = gain0 + gainStep * (i + 1)
            var l = (outL[i] + dry[i]) * g; var r = (outR[i] + dry[i]) * g
            val a = maxOf(abs(l), abs(r))
            if (a.isNaN()) { l = 0.0; r = 0.0 } else if (a > compEnv) compEnv = a else compEnv += (a - compEnv) * relC
            if (compEnv > COMP_T) { val k = COMP_T / compEnv; l *= k; r *= k }
            out[i * 2] += soft(l).toFloat(); out[i * 2 + 1] += soft(r).toFloat()
        }
        busTail = if (any) sr / 8 else busTail - frames
    }

    private fun soft(x: Double): Double {
        val a = abs(x)
        if (a <= 0.8) return x
        if (a.isNaN()) return 0.0
        val y = 0.8 + 0.2 * tanh((a - 0.8) / 0.2)
        return if (x < 0) -y else y
    }

    private fun pmul(i: Int, depth: Double) = bendArr[i] * (1 + depth * vibArr[i])

    /** Adds a voice's sample, gliding away any jump left by a steal or a re-pluck. */
    private fun emit(v: Voice, dst: FloatArray, i: Int, x0: Double): Double {
        var x = x0
        if (v.dcPending) { v.dcOff = v.lastOut - x; v.dcPending = false; v.dcFade = 1.0 }
        if (v.dcFade > 0) { x += v.dcOff * v.dcFade; v.dcFade -= DECLICK_HZ / sr }
        v.lastOut = x
        dst[i] += x.toFloat()
        return x
    }

    private fun rd(b: FloatArray, w: Int, d: Double): Double {
        var p = w - d; if (p < 0) p += bufSize
        var i0 = p.toInt(); if (i0 >= bufSize) i0 -= bufSize
        val fr = p - i0
        val i1 = if (i0 + 1 >= bufSize) 0 else i0 + 1
        return b[i0] + (b[i1] - b[i0]) * fr
    }

    /**
     * As [rd], along a curve through four samples: a straight line between two takes treble off a string on every trip
     * round, more or less with where the delay happens to end, so that high notes next to each other rang unequally long.
     */
    private fun rd4(b: FloatArray, w: Int, d: Double): Double {
        var p = w - d; if (p < 0) p += bufSize
        var i1 = p.toInt(); if (i1 >= bufSize) i1 -= bufSize
        val f = p - i1
        val i0 = if (i1 == 0) bufSize - 1 else i1 - 1
        val i2 = if (i1 + 1 >= bufSize) 0 else i1 + 1
        val i3 = if (i2 + 1 >= bufSize) 0 else i2 + 1
        return -f * (f - 1) * (f - 2) / 6 * b[i0] + (f + 1) * (f - 1) * (f - 2) / 2 * b[i1] -
            (f + 1) * f * (f - 2) / 2 * b[i2] + (f + 1) * f * (f - 1) / 6 * b[i3]
    }

    private fun renderBassString(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val f = v.f
        val hz = freq(v.note)
        val ring = if (!v.gate) 0.09 else f.ring
        val keep = exp(-6.9 / (hz * ring))                    // loudness kept each time round
        val c = 1 - (if (!v.gate) 0.75 else v.damp)
        val tau = loopDelay(c, hz)
        val per = v.period[0]; val buf = v.bufs[0]
        val maxD = (bufSize - 4).toDouble()
        val vib = 0.012
        val drive = f.drive * (0.75 + 0.3125 * v.vel)
        // The deep tone fades with the string (fast when let go).
        val subFall = exp(-6.9 * dt / (if (!v.gate) 0.08 else f.ring * 0.8))
        val subRise = 1 - exp(-dt / maxOf(f.attack, 0.002))
        var peak = 0.0
        for (i in 0 until frames) {
            val pm = pmul(i, vib)
            val y = rd(buf, v.w, (per / pm - tau).coerceIn(2.0, maxD))
            v.lp[0] += (y - v.lp[0]) * c
            buf[v.w] = (v.lp[0] * keep).toFloat()
            v.w++; if (v.w == bufSize) v.w = 0
            // A fretless "mwah": the tone opens up just after the note starts.
            if (f.swell > 0 && i % 32 == 0) v.tone.lowPass(sr, f.cutoff * (0.55 + 0.45 * (1 - exp(-v.t / f.swell))), f.q)
            var s = v.tone.process(y, 0)
            if (f.body > 0) s = v.bodyHi.process(v.bodyLo.process(s, 0), 0)
            // Slap: the thumb's snap on top of the first few milliseconds.
            if (f.pop > 0 && v.t < 0.03) s += f.pop * noise() * exp(-v.t / 0.004) * 0.6 * (0.4 + 0.75 * v.vel)
            // Attack, then the deep tone that follows the string down.
            val atk = if (v.t < f.attack) v.t / f.attack else 1.0
            v.subEnv = if (v.t < f.attack * 2) v.subEnv + (1 - v.subEnv) * subRise else v.subEnv * subFall
            v.phase += hz * pm * dt; if (v.phase >= 1) v.phase -= 1
            val sub = sinT(v.phase) * v.subEnv * f.sub
            val x = emit(v, dst, i, warm(v, (s * 0.8 * atk + sub) * drive) * v.amp)
            if (abs(x) > peak) peak = abs(x)
            v.t += dt
            if (!v.gate) v.rel += dt
        }
        if ((peak < 0.0006 && v.t > 0.1) || v.rel > 1.0) { v.note = -1; v.gate = false }
    }

    private fun renderString(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val f = v.sf
        val hz = freq(v.note)
        val c = 1 - (if (!v.gate) 0.6 else v.damp)
        val ring = if (!v.gate) 0.1 else f.ring
        val maxD = (bufSize - 4).toDouble()
        val course = v.course
        val vib = if (course != null) 0.0 else 0.015
        val clickFall = exp(-1.0 / (0.0012 * sr))
        val n = v.lines
        val keep0 = exp(-6.9 * v.period[0] / (sr * ring)); val keep1 = exp(-6.9 * v.period[1] / (sr * ring))
        val tau0 = loopDelay(c, hz); val tau1 = if (n > 1) loopDelay(c, sr / v.period[1]) else 0.0
        val b0 = v.bufs[0]; val b1 = v.bufs[1]
        val g1 = v.lineGain[1]
        var peak = 0.0
        for (i in 0 until frames) {
            val ipm = 1.0 / pmul(i, vib)
            val d0 = (v.period[0] * ipm - tau0).coerceIn(2.0, maxD)
            val y = rd4(b0, v.w, d0)
            v.lp[0] += (y - v.lp[0]) * c
            b0[v.w] = (v.lp[0] * keep0).toFloat()
            var s = y
            if (f.pickup > 0) s -= 0.85 * rd(b0, v.w, d0 * (1 - f.pickup))
            if (n > 1) {
                val y1 = rd4(b1, v.w, (v.period[1] * ipm - tau1).coerceIn(2.0, maxD))
                v.lp[1] += (y1 - v.lp[1]) * c
                b1[v.w] = (v.lp[1] * keep1).toFloat()
                s += g1 * y1
            }
            v.w++; if (v.w == bufSize) v.w = 0
            // The plectrum's own click: a few thousandths of a second of noise without lows.
            if (v.clickAmp > 1e-4) { val x = noise(); s += (x - v.clickX) * v.clickAmp; v.clickX = x; v.clickAmp *= clickFall }
            // Bouzouki tremolo: the pick goes down-up-down on the held course, 12-15 times a second.
            if (course != null && v.gate) {
                val m = maxOf(modArr[i], course.tremolo)
                if (m > 0.05) {
                    v.tremT -= dt
                    if (v.tremT <= 0) {
                        v.tremT += 1.0 / (12 + 3 * m)
                        val k = (0.45 + 0.55 * m) * (if (v.tremN++ % 2 == 0) 0.85 else 1.0)
                        for (l in 0 until n) excite(v, l, v.period[l], v.bright, f.pickAt + 0.02 * l, f.pickDepth, f.grit, k, 0.4)
                        v.clickAmp = course.click * k * (0.4 + 0.75 * v.vel)
                        v.dcPending = true
                    }
                } else v.tremT = 1.0 / 14
            }
            val atk = if (v.t < f.attack) v.t / f.attack else 1.0
            val x = emit(v, dst, i, s * atk * v.amp)
            if (abs(x) > peak) peak = abs(x)
            v.t += dt
            if (!v.gate) v.rel += dt
        }
        if ((peak < 0.0004 && v.t > 0.1) || v.rel > 1.2) { v.note = -1; v.gate = false }
    }

    /**
     * Warm drive: a soft, slightly lopsided clip. The lopsided part adds the octave above the
     * note, so a 41 Hz E still comes through a phone speaker that can't play 41 Hz. Then the
     * offset that leaves is taken out again.
     */
    private fun warm(v: Voice, x: Double): Double {
        val y = tanh(x + 0.4 * x * x) / 1.45
        v.dcY = y - v.dcX + 0.9993 * v.dcY; v.dcX = y
        return v.dcY
    }

    private fun render808(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val hz = freq(v.note)
        val drive = 2.4 * (0.6 + 0.5 * v.vel)
        for (i in 0 until frames) {
            val t = v.t
            val want = if (v.gate) exp(-t / 1.8) else 0.0
            val rate = if (!v.gate) dt / 0.06 else if (t < 0.002) 0.5 else 1.0
            v.level += (want - v.level) * rate.coerceAtMost(1.0)
            v.phase += hz * pmul(i, 0.012) * (1 + 1.3 * exp(-t / 0.03)) * dt
            if (v.phase >= 1) v.phase -= 1
            emit(v, dst, i, warm(v, sinT(v.phase) * v.level * drive) * v.amp)
            v.t += dt
            if (!v.gate) v.rel += dt
        }
        if ((v.level < 0.0008 && v.t > 0.05) || v.rel > 1.0) v.note = -1
    }

    private fun renderSub(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val hz = freq(v.note)
        val drive = 1.8 * (0.6 + 0.5 * v.vel)
        for (i in 0 until frames) {
            val want = if (v.gate) 1.0 else 0.0
            val rate = if (!v.gate) dt / 0.035 else 0.004 * 44100 / sr
            v.level += (want - v.level) * rate.coerceAtMost(1.0)
            v.phase += hz * pmul(i, 0.012) * dt
            if (v.phase >= 1) v.phase -= 1
            emit(v, dst, i, warm(v, sinT(v.phase) * v.level * drive) * v.amp)
            v.t += dt
            if (!v.gate) v.rel += dt
        }
        if (!v.gate && (v.level < 0.0008 || v.rel > 1.0)) v.note = -1
    }

    /** Amp envelope step: attack (linear), decay to sustain, release. */
    private fun envStep(v: Voice) {
        when (v.stage) {
            0 -> { v.env += v.atkStep; if (v.env >= 1) { v.env = 1.0; v.stage = 1 } }
            1 -> v.env += (v.sus - v.env) * v.decK
            else -> v.env -= v.env * v.relK
        }
    }

    private fun envDone(v: Voice) = v.env < 1e-4 && (v.stage == 2 || (v.stage == 1 && v.sus == 0.0))

    private fun renderAnalog(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val p = v.p
        val acid = v.snd == BassSound.ACID
        val vib = 2.0.pow(p.vib / 12) - 1
        var i = 0
        while (i < frames) {
            val n = minOf(CTL, frames - i)
            // Control rate: glide, filter envelope, cutoff.
            v.cur += (v.note - v.cur) * v.glideK
            v.hz = freq(v.cur)
            v.fe *= v.feK
            var oct = p.envAmt * v.fe * (0.4 + 0.75 * v.vel) + p.velCut * (v.vel - 0.8)
            if (acid) oct += modArr[i] * 2.5
            if (p.lfoCut > 0) { v.lfoPh += CTL * dt * 0.23; if (v.lfoPh >= 1) v.lfoPh -= 1; oct += p.lfoCut * sinT(v.lfoPh) }
            val fc = (p.cutoff * (v.hz / 110).pow(p.track) * 2.0.pow(oct)).coerceIn(20.0, sr * 0.4)
            val wc = 2 * PI * fc / sr
            v.g = wc / (1 + wc)
            val k = p.res + (if (acid) modArr[i] * 0.4 else 0.0)
            val comp = 1 + 0.5 * k
            val g = v.g
            for (j in 0 until n) {
                val idx = i + j
                val inc = v.hz * pmul(idx, if (acid) 0.0 else vib) * dt
                val inc0 = inc * v.det[0]
                var ph0 = v.ph[0] + inc0; if (ph0 >= 1) ph0 -= 1; v.ph[0] = ph0
                var s = 0.0
                if (p.saw > 0) {
                    s += 2 * ph0 - 1 - blep(ph0, inc0)
                    for (q in 1 until p.saws) {
                        val dq = inc * v.det[q]
                        var pq = v.ph[q] + dq; if (pq >= 1) pq -= 1; v.ph[q] = pq
                        s += 2 * pq - 1 - blep(pq, dq)
                    }
                    s *= p.saw
                }
                if (p.sq > 0) {
                    var h = ph0 + 0.5; if (h >= 1) h -= 1
                    s += p.sq * ((if (ph0 < 0.5) 1.0 else -1.0) + blep(ph0, inc0) - blep(h, inc0))
                }
                if (p.tri > 0) s += p.tri * (4 * abs(ph0 - 0.5) - 1)
                // The ladder: four soft poles with resonance fed back from the end.
                val xin = fastTanh(s * p.preGain - k * v.y4)
                v.y1 += g * (xin - v.y1); v.y2 += g * (v.y1 - v.y2); v.y3 += g * (v.y2 - v.y3); v.y4 += g * (v.y3 - v.y4)
                var o = v.y4 * comp + p.sine * sinT(ph0)
                envStep(v)
                o *= v.env
                if (p.drive > 0) o = warm(v, o * p.drive * (0.75 + 0.3125 * v.vel))
                emit(v, dst, idx, o * v.amp)
            }
            i += n
        }
        v.t += frames * dt
        if (envDone(v)) { v.note = -1; v.gate = false }
    }

    private fun renderEPiano(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val hz = freq(v.note)
        val idx = 0.5 + 2.8 * v.vel * v.vel             // how hard the tine is struck: the bark
        val tine = 0.9 * v.vel
        val drive = 0.9 + 1.4 * v.vel * v.vel
        for (i in 0 until frames) {
            var ph = v.ph[0] + hz * pmul(i, 0.01) * dt; if (ph >= 1) ph -= 1; v.ph[0] = ph
            v.e1 *= v.e1K; v.e2 *= v.e2K
            val m = idx * (0.25 + 0.75 * v.e1) * sinT(ph) + tine * v.e2 * sinT(frac(14 * ph))
            envStep(v)
            val o = sinT(ph + m / (2 * PI)) * v.env
            emit(v, dst, i, warm(v, o * drive) * v.amp)
        }
        v.t += frames * dt
        if (envDone(v)) { v.note = -1; v.gate = false }
    }

    private fun renderOrgan(v: Voice, dst: FloatArray, frames: Int, dt: Double) {
        val hz = freq(v.note)
        for (i in 0 until frames) {
            var ph = v.ph[0] + hz * pmul(i, 0.0) * dt; if (ph >= 1) ph -= 1; v.ph[0] = ph
            var o = 0.0
            for (k in ORGAN_H.indices) if (v.ow[k] != 0.0) o += v.ow[k] * sinT(frac(ORGAN_H[k] * ph))
            // Percussion (the third harmonic, dying away) and the key click.
            v.e1 *= v.e1K
            o += v.e1 * sinT(frac(3 * ph))
            if (v.click > 1e-4) { v.clickLp += (noise() - v.clickLp) * 0.3; o += v.clickLp * v.click; v.click *= 0.995 }
            envStep(v)
            emit(v, dst, i, o * v.env * v.amp)
        }
        v.t += frames * dt
        if (envDone(v)) { v.note = -1; v.gate = false }
    }

    /** Sets up the after-stage for [s]: a body, an amp and cabinet, or nothing. */
    private fun configureBus(s: BassSound) {
        busSound = s
        for (b in busF) { b.reset(); b.bypass() }
        busPre = 0; busPost = 0; bdcX = 0.0; bdcY = 0.0
        java.util.Arrays.fill(dly, 0f)
        when (s) {
            BassSound.BOUZOUKI, BassSound.BOUZOUKI_TREMOLO -> {
                busF[0].highPass(sr, 140.0, 0.7); busF[1].peaking(sr, 300.0, 1.8, 5.0)   // the bowl
                busF[2].peaking(sr, 1800.0, 1.0, 3.0); busF[3].peaking(sr, 4200.0, 2.0, 4.0) // the metallic ring
                busPre = 4
            }
            BassSound.BOUZOUKI_3 -> {
                busF[0].highPass(sr, 160.0, 0.7); busF[1].peaking(sr, 380.0, 2.0, 5.0)
                busF[2].peaking(sr, 1500.0, 1.2, 4.0); busF[3].peaking(sr, 3400.0, 1.8, 4.0)
                busPre = 4
            }
            BassSound.TZOURAS -> {
                busF[0].highPass(sr, 220.0, 0.7); busF[1].peaking(sr, 560.0, 2.2, 6.0)   // a small bowl: higher, nasal
                busF[2].peaking(sr, 2200.0, 1.3, 4.0); busF[3].peaking(sr, 4600.0, 2.0, 3.0)
                busPre = 4
            }
            BassSound.BAGLAMAS -> {
                busF[0].highPass(sr, 380.0, 0.7); busF[1].peaking(sr, 850.0, 2.0, 6.0)
                busF[2].peaking(sr, 3000.0, 1.2, 4.0); busF[3].peaking(sr, 5600.0, 2.0, 3.0)
                busPre = 4
            }
            BassSound.ACOUSTIC -> {
                busF[0].highPass(sr, 70.0, 0.7); busF[1].peaking(sr, 105.0, 2.2, 6.0)    // air in the body
                busF[2].peaking(sr, 210.0, 1.4, 3.0); busF[3].peaking(sr, 2600.0, 0.8, 3.0) // top, sparkle
                busPre = 4
            }
            BassSound.E_GUITAR_CLEAN -> {
                busF[0].highPass(sr, 80.0, 0.7); busF[1].peaking(sr, 2800.0, 1.4, 4.0); busF[2].lowPass(sr, 6500.0, 0.7)
                busPre = 3
            }
            BassSound.E_GUITAR_DRIVE -> {
                busF[0].highPass(sr, 110.0, 0.7); busF[1].peaking(sr, 850.0, 0.9, 7.0)
                busF[2].lowPass(sr, 4600.0, 0.75); busF[3].lowPass(sr, 4600.0, 0.6); busF[4].peaking(sr, 110.0, 1.0, 3.0)
                busPre = 2; busPost = 3
            }
            else -> {}
        }
    }

    private fun dread(d: Double): Double {
        var p = dw - d; if (p < 0) p += dly.size
        var i0 = p.toInt(); if (i0 >= dly.size) i0 -= dly.size
        val fr = p - i0
        val i1 = if (i0 + 1 >= dly.size) 0 else i0 + 1
        return dly[i0] + (dly[i1] - dly[i0]) * fr
    }

    private fun postBus(frames: Int, dt: Double) {
        val s = busSound
        for (i in 0 until frames) {
            var x = bus[i].toDouble()
            for (b in 0 until busPre) x = busF[b].process(x, 0)
            var l: Double; var r: Double
            when (s) {
                BassSound.E_GUITAR_DRIVE -> {
                    // A tube-ish stage: lopsided soft clip, then the cabinet.
                    var y = fastTanh(x * 7.0 + 0.25) - TANH025
                    bdcY = y - bdcX + 0.9995 * bdcY; bdcX = y; y = bdcY
                    for (b in busPre until busPre + busPost) y = busF[b].process(y, 0)
                    l = y * 0.42; r = l
                }
                BassSound.E_GUITAR_CLEAN, BassSound.STRINGS_PAD -> {
                    dly[dw] = x.toFloat()
                    chPh += 0.5 * dt; if (chPh >= 1) chPh -= 1
                    l = x + 0.35 * dread((0.007 + 0.001 * sinT(chPh)) * sr)
                    var q = chPh + 0.25; if (q >= 1) q -= 1
                    r = x + 0.35 * dread((0.007 + 0.001 * sinT(q)) * sr)
                    dw++; if (dw == dly.size) dw = 0
                }
                BassSound.ORGAN -> {
                    // Rotary speaker: spins up with the mod wheel, slows down when it's back.
                    dly[dw] = x.toFloat()
                    val m = modArr[i]
                    val want = if (m > 0.02) 0.8 + 6.0 * m else 0.0
                    rotSpeed += (want - rotSpeed) * (if (want > rotSpeed) rotUp else rotDown)
                    rotPh += rotSpeed * dt; if (rotPh >= 1) rotPh -= 1
                    val dep = minOf(1.0, rotSpeed / 0.8)
                    val sn = sinT(rotPh); var q = rotPh + 0.25; if (q >= 1) q -= 1; val cs = sinT(q)
                    l = dread((0.002 + 0.0004 * dep * sn) * sr) * (1 + 0.3 * dep * cs)
                    r = dread((0.002 - 0.0004 * dep * sn) * sr) * (1 - 0.3 * dep * cs)
                    dw++; if (dw == dly.size) dw = 0
                }
                else -> { l = x; r = x }
            }
            outL[i] = l.toFloat(); outR[i] = r.toFloat()
        }
    }

    companion object {
        /** Semitone steps of a major and a natural minor scale, with the octave on top: eight keys. */
        private val MAJOR = intArrayOf(0, 2, 4, 5, 7, 9, 11, 12)
        private val MINOR = intArrayOf(0, 2, 3, 5, 7, 8, 10, 12)

        private const val CTL = 16
        private const val DECLICK_HZ = 250.0        // 4 ms
        private const val COMP_T = 0.7
        private val LN2 = ln(2.0)
        private val TANH025 = tanh(0.25)
        /** Drawbars 8', 4', 2 2/3', 2', 1 1/3', 1' (no 16' or 5 1/3', so the note's own pitch is the lowest). */
        private val ORGAN_H = doubleArrayOf(1.0, 2.0, 3.0, 4.0, 6.0, 8.0)
        private val ORGAN_W = doubleArrayOf(1.0, 0.75, 0.55, 0.45, 0.25, 0.3)

        private val SIN = FloatArray(4097) { sin(2 * PI * it / 4096).toFloat() }

        /** sin(2π·x) from a table, x in cycles (any value). */
        private fun sinT(x: Double): Double {
            val p = (x - Math.floor(x)) * 4096
            val i = p.toInt()
            val fr = p - i
            return SIN[i] + (SIN[i + 1] - SIN[i]) * fr
        }

        private fun frac(x: Double) = x - x.toInt()

        private fun fastTanh(x: Double): Double = when {
            x > 3 -> 1.0
            x < -3 -> -1.0
            else -> x * (27 + x * x) / (27 + 9 * x * x)
        }

        /** Smooths a saw's jump so high notes don't alias. */
        private fun blep(t: Double, dt: Double): Double = when {
            t < dt -> { val x = t / dt; x + x - x * x - 1 }
            t > 1 - dt -> { val x = (t - 1) / dt; x * x + x + x + 1 }
            else -> 0.0
        }

        /**
         * The eight notes the keys play for a song in [key] (A minor when the key isn't known):
         * its scale from the root nearest the [sound]'s register up (for the basses: low enough to
         * be a bass line). [octave] 1 is one octave higher.
         */
        fun scale(key: MusicalKey?, octave: Int = 0, sound: BassSound = BassSound.FINGER): IntArray {
            val k = key ?: MusicalKey(9, true)
            val reg = sound.register
            var root = reg - Math.floorMod(reg - k.tonic, 12)
            if (reg - root > 6) root += 12
            root += 12 * octave
            return (if (k.minor) MINOR else MAJOR).map { root + it }.toIntArray()
        }

        fun noteName(note: Int) = MusicalKey.NAMES[Math.floorMod(note, 12)]
    }
}
