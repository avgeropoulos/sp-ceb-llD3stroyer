package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sin

enum class XfadeCurve { SMOOTH, SCRATCH }

/**
 * Two decks, a crossfader, a master limiter and a sampler. The audio thread calls [render];
 * the UI changes settings inside `synchronized(mixer.lock) { ... }`.
 */
class Mixer(val sampleRate: Int) {
    val lock = Any()

    /** A MIDI controller is in use; the instrument's keys are open. */
    @Volatile var midiInUse = false
    @Volatile var keysOpen = false

    /** Somebody plays by hand: what they do should be heard at once ([Player] keeps less sound waiting). */
    val quick get() = quickKeys && (midiInUse || keysOpen)

    /** Setting: answer at once while an instrument or controller is played. Off for a device whose sound crackles with it. */
    @Volatile var quickKeys = true
    val decks = arrayOf(Deck(0, sampleRate), Deck(1, sampleRate))
    val sampler = Sampler(sampleRate)
    /** The bass keyboard: played over the mix, heard and recorded like the sampler. */
    val bass = BassSynth(sampleRate)

    /** -1 = all deck A, +1 = all deck B. */
    var crossfader = 0f
    var curve = XfadeCurve.SMOOTH
    var master = 0.85f
    var quantize = true

    /**
     * Split cue for a single pair of headphones: the left ear gets the mix and the right ear
     * gets the decks marked [Deck.headphone], so you can line up the next track.
     */
    var splitCue = false

    /** Called with the finished master mix (interleaved stereo) on the audio thread, e.g. to record. */
    var tap: ((FloatArray, Int) -> Unit)? = null

    var masterLevel = 0f; private set

    private val limiter = Limiter(sampleRate)
    /** Keeps the headphone side of the split cue level with the mix, which comes out of the [limiter] a little later. */
    private val cueLine = DelayLine(limiter.delay)
    private var bufA = FloatArray(0)
    private var bufB = FloatArray(0)
    private var bufCue = FloatArray(0)
    private var smoothXa = 1f
    private var smoothXb = 1f
    // Where the last block's channel gains and faders ended, to glide from there across the next block.
    private var lastXa = 1f
    private var lastXb = 1f
    private var lastVa = Float.NaN
    private var lastVb = Float.NaN
    private var lastMaster = Float.NaN
    /** For each deck after its faders, the headphone side of the split cue, and all of it when the split cue goes on or off. */
    private val seams = Array(4) { Seam((sampleRate * 0.003).toInt()) }
    /** What the last block was made with: the split cue, and which decks were in the headphones. */
    private var wasSplit = false; private var cuedA = false; private var cuedB = false

    /** The channel gains (crossfader and MIX, before the volume faders) the last block ended on, for deck A and B. */
    val channelGains: Pair<Float, Float> get() = lastXa to lastXb

    /** Gains for decks A and B for a crossfader position. */
    fun crossfaderGains(x: Float = crossfader, c: XfadeCurve = curve): Pair<Float, Float> {
        val t = ((x + 1) / 2).coerceIn(0f, 1f)
        return when (c) {
            // Constant power, with both decks at full volume in the middle.
            XfadeCurve.SMOOTH -> (cos(t * PI / 2) * SQRT2).toFloat().coerceAtMost(1f) to
                (sin(t * PI / 2) * SQRT2).toFloat().coerceAtMost(1f)
            // A fast cut near each end, full volume for both everywhere else.
            XfadeCurve.SCRATCH -> ((1 - t) / 0.06f).coerceIn(0f, 1f) to (t / 0.06f).coerceIn(0f, 1f)
        }
    }

    /** MIX: the one-tap blend into the song waiting on the other deck. */
    val autoMix = AutoMix(this)

    /** MIX was tapped: start a blend, or take over the one that's running. Don't hold [lock] ([AutoMix.pressed]). */
    fun mixPressed() = autoMix.pressed()

    /** Keeps the two songs on the same beat once they are. */
    val beatLock = BeatLock(this)

    /** Matches deck [i]'s tempo and phase to the other deck, and keeps it on its beat while both play. */
    fun sync(i: Int) {
        val o = decks[1 - i]
        if (!live(0) || !live(1)) return decks[i].syncTo(o, change = changeToCome(1 - i))
        if (beatLock.byMix) return // MIX keeps them together, and sees to the tempos
        decks[i].syncTo(o)
        if (!autoMix.synced(i)) beatLock.hold(i, atOnce = true)
    }

    /** How much deck [k]'s tempo is changed, or will be when it's still on its way back to its own after a MIX. */
    private fun changeToCome(k: Int) = if (live(k)) autoMix.changeToCome(k) else decks[k].pitch

    /**
     * Moves the song on deck [i] to a key that fits next to the other deck's, when it has key lock on
     * and the DJ hasn't picked a key for it ([Deck.keyPicked]). Used when a suggestion is loaded.
     */
    fun matchKey(i: Int) {
        val d = decks[i]; val o = decks[1 - i]
        if (d.keyLock && !d.keyPicked && o.loaded) d.keyShift = NextTrack.shiftToFit(o, d, change = changeToCome(1 - i)) ?: 0
    }

    /** Both decks have key lock on: a tempo change moves nobody's key, so suggestions compare the songs' own keys. */
    val keysLocked get() = decks.all { it.keyLock }

    /** Deck [k] is really playing (holding CUE to pre-listen doesn't count). */
    private fun live(k: Int) = decks[k].let { it.playing && !it.previewing }

    /** The other deck's beat when a waiting ▶ was pressed (it starts when this changes). */
    private val pendingBeat = LongArray(2)
    /**
     * The other deck's place in its beat at the last check: in a loop of a beat or less the beat
     * never changes, so a waiting ▶ also starts when this wraps round (as MIX does).
     */
    private val pendingPhase = DoubleArray(2)

    /**
     * ▶ on deck [i] (the console's button and the keyboard). Plays or pauses, except when the
     * other deck plays in time with this one (or twice or half as fast) and quantize is on: then the
     * deck starts exactly on the other deck's beat, now if that beat has only just gone by, else on
     * the next one ([Deck.pendingStart]; a second press cancels the wait). Does nothing on an empty deck.
     */
    fun playPressed(i: Int) {
        val d = decks[i]; val o = decks[1 - i]
        if (!d.loaded) return
        if (d.pendingStart) { d.pendingStart = false; return }
        if (live(1 - i) && !live(i)) autoMix.joins(i)
        if (d.previewing || d.playing) { d.playPause(); return }
        val bp = d.beatPosition()
        val r = d.pace / o.pace
        val inTime = quantize && live(1 - i) && d.bpm > 0 && o.bpm > 0 &&
            abs(r / beatsPer(r) - 1) < (if (d.moves || o.moves) 0.03 else 0.005) && abs(bp - Math.round(bp)) < 0.02
        if (!inTime) { d.playPause(); return }
        val phase = o.beatPhase()
        if (phase <= 0.2) { d.startAt(d.beatsAfter(d.position, phase * beatsPer(r))); beatLock.hold(i, atOnce = true) }
        else { d.pendingStart = true; pendingBeat[i] = floor(o.beatPosition()).toLong(); pendingPhase[i] = phase }
    }

    /** Starts a waiting ▶ when the other deck reaches its next beat (or stops playing). */
    private fun startPending() {
        for (k in 0..1) {
            val d = decks[k]
            if (!d.pendingStart) continue
            val o = decks[1 - k]
            when {
                d.playing || !d.loaded -> d.pendingStart = false
                !live(1 - k) -> d.startAt(d.position)
                // Checked before this block is rendered, so both decks move on together from here.
                // Starting from the beat the deck sits on (within 2% of one) puts the two exactly in phase.
                else -> {
                    val ph = o.beatPhase()
                    if (floor(o.beatPosition()).toLong() != pendingBeat[k] || ph < pendingPhase[k]) {
                        d.startAt(d.beatsAfter(d.position, ph * beatsPer(d.pace / o.pace))); beatLock.hold(k, atOnce = true)
                    } else pendingPhase[k] = ph
                }
            }
        }
    }

    fun render(out: FloatArray, frames: Int) {
        if (bufA.size < frames * 2) {
            bufA = FloatArray(frames * 2); bufB = FloatArray(frames * 2); bufCue = FloatArray(frames * 2)
        }
        startPending()
        autoMix.step(frames)
        beatLock.step(frames)
        val a = decks[0]; val b = decks[1]
        a.render(bufA, frames)
        b.render(bufB, frames)
        // The crossfader's curve, with MIX's own gains on top while it blends (and for a moment after it hands over).
        val (xa, xb) = autoMix.channelGains(crossfaderGains())
        val va = a.volume * a.volume; val vb = b.volume * b.volume
        val va0 = if (lastVa.isNaN()) va else lastVa
        val vb0 = if (lastVb.isNaN()) vb else lastVb
        // Small moves (MIX, a fader) glide in a straight line across the block; a big jump (a scratch cut)
        // goes straight to the new gain and only the 1 ms smoothing below softens it.
        val xa0 = if (abs(xa - lastXa) < 0.05f) lastXa else xa
        val xb0 = if (abs(xb - lastXb) < 0.05f) lastXb else xb
        lastXa = xa; lastXb = xb; lastVa = va; lastVb = vb
        val inv = 1f / frames.coerceAtLeast(1)
        val anyCue = a.headphone || b.headphone
        val m1 = master
        val m0 = if (lastMaster.isNaN()) m1 else lastMaster
        lastMaster = m1
        var peak = 0f
        for (i in 0 until frames) {
            val f = (i + 1) * inv
            // De-zipper the crossfader so fast cuts don't click.
            smoothXa += (xa0 + (xa - xa0) * f - smoothXa) * 0.02f
            smoothXb += (xb0 + (xb - xb0) * f - smoothXb) * 0.02f
            val ga = (va0 + (va - va0) * f) * smoothXa
            val gb = (vb0 + (vb - vb0) * f) * smoothXb
            for (k in i * 2..i * 2 + 1) {
                if (splitCue) bufCue[k] = (if (a.headphone) bufA[k] else 0f) + (if (b.headphone) bufB[k] else 0f)
                bufA[k] *= ga; bufB[k] *= gb
            }
        }
        val cutA = a.takeCut(); val cutB = b.takeCut()
        seams[0].process(bufA, frames, cutA); seams[1].process(bufB, frames, cutB)
        for (i in 0 until frames) {
            val m = m0 + (m1 - m0) * (i + 1) * inv
            for (k in i * 2..i * 2 + 1) {
                out[k] = (bufA[k] + bufB[k]) * m
                if (splitCue && !anyCue) bufCue[k] = out[k]
            }
        }
        sampler.render(out, frames, m1)
        bass.render(out, frames, m1)
        limiter.process(out, frames)
        for (i in 0 until frames * 2) { val v = abs(out[i]); if (v > peak) peak = v }
        masterLevel = maxOf(peak, masterLevel * 0.85f)
        tap?.invoke(out, frames)
        if (!splitCue) { cueLine.clear(); seams[2].clear() } else {
            seams[2].process(bufCue, frames, !wasSplit || cutA && a.headphone || cutB && b.headphone || cuedA != a.headphone || cuedB != b.headphone)
            cueLine.process(bufCue, frames)
            for (i in 0 until frames) {
                val mono = (out[i * 2] + out[i * 2 + 1]) * 0.5f
                val cue = ((bufCue[i * 2] + bufCue[i * 2 + 1]) * 0.5f).coerceIn(-1f, 1f)
                out[i * 2] = mono
                out[i * 2 + 1] = cue
            }
        }
        seams[3].process(out, frames, wasSplit != splitCue)
        if (wasSplit != splitCue) for (i in 0 until frames * 2) out[i] = out[i].coerceIn(-1f, 1f)
        wasSplit = splitCue; cuedA = a.headphone; cuedB = b.headphone
    }

    companion object {
        /** Whether both decks have key lock on until the DJ says otherwise. */
        const val KEY_LOCK = true
    }
}

private const val SQRT2 = 1.4142135623730951
