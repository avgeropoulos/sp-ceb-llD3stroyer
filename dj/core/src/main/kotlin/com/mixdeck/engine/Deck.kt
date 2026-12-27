package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.pow
import kotlin.math.roundToLong

/** Beats of a song in one beat of another that has [r] times fewer a minute: 2 at double time, ½ at half time, else 1. */
internal fun beatsPer(r: Double) = if (r > 1.5) 2.0 else if (r < 0.67) 0.5 else 1.0

/**
 * One turntable. It plays a decoded track at a variable speed (like vinyl, so tempo and pitch
 * move together, unless [keyLock] is on), can be scratched, and has a cue point, four hot cues,
 * beat loops, a trim, a three-band EQ, a filter and an effect.
 *
 * All methods must be called while holding [Mixer.lock]; the mixer's audio thread holds it while
 * it renders.
 */
class Deck(val index: Int, private val sr: Int) {
    var pcm: Pcm? = null; private set
    var analysis: TrackAnalysis? = null; private set
    var title: String = ""; private set
    var artist: String = ""; private set

    /**
     * Play head, in frames of the track's own sample rate. It can be a little before the song: put there to keep
     * the beat (by a jump, SYNC or MIX), the deck is silent until the song begins, right on time.
     */
    var position = 0.0; private set
    var playing = false; private set
    /** Tempo adjustment as a fraction (0.05 = +5%). */
    var pitch = 0.0
        set(v) { field = v.coerceIn(-pitchRange, pitchRange) }
    var pitchRange = 0.08
        set(v) { field = v; pitch = pitch }

    /** Vinyl mode: touching the top of the jog wheel scratches. Off: it bends the tempo. */
    var vinylMode = true
    var scratching = false; private set
    private var scratchTarget = 0.0
    private var bend = 0.0
    /** What [BeatLock] adds to the speed (0.01 = 1% faster) to keep this deck on the other one's beat. Not a control, and not shown. */
    internal var beatNudge = 0.0
    /** Someone's hand is on the jog wheel, or has only just let go. */
    internal val touched: Boolean get() = scratching || abs(bend) > 0.001
    private var step = 0.0

    var cuePoint = 0.0; private set
    private var cuePreview = false
    /**
     * ▶ was pressed with quantize on: the deck waits for the other deck's next beat and then
     * starts in phase with it ([Mixer.playPressed]). Cleared by load, eject, CUE and pause.
     */
    var pendingStart = false; internal set
    /** Set by [startAt]: the next render starts at full speed instead of spinning up. */
    private var jumpStart = false
    /** Samples left in the short fade-in after [startAt] (no click at a hard start). */
    private var fadeIn = 0

    // At the song's own tempo a jump would click, and so would every round of a loop. (Key lock fades its own.)
    private val fadeLen = (sr * 0.003).toInt()
    /** What was playing before a jump, how fast, and the samples left in which it fades out under the new place. */
    private var tailAt = 0.0; private var tailStep = 0.0; private var tail = 0
    /**
     * How much of the sound comes through, 0..1. It goes with the last bit of the record's speed, but no
     * faster than in 3 ms: a record that turns round under your hand stands still for less than that.
     */
    private var heard = 0.0; private var tailHeard = 0.0
    /** How much of it the recording's own start and end leave ([edgeAt]), 0..1, and how fast that changes at the most. */
    private var edge = 1.0; private val edgeBy = 2.0 / fadeLen
    /** How far the start of the loop has faded in before its end, 0..1, and how long that loop is. */
    private var lead = 0.0; private var leadBy = 0.0
    /** For what those two don't get to finish. */
    private val seam = Seam(fadeLen)
    /** Samples in which the EQ and the filter still ring out after the deck fell silent. */
    private var ring = 0
    /** The deck's sound was cut off (another song, eject): the mixer smooths that over. */
    private var cut = false
    /** Playing only while CUE is held (a pre-listen, not a real start). */
    val previewing: Boolean get() = cuePreview
    val hotCues = DoubleArray(4) { Double.NaN }

    var loopIn = -1.0; private set
    var loopOut = -1.0; private set
    var loopOn = false; private set(v) { if (v != field) rounds = 0.0; field = v }
    /** Beats that the loop has taken the play head back by, going round. */
    private var rounds = 0.0
    /** Length of the current loop in beats, or 0 for a manual loop. */
    var loopBeats = 0.0; private set

    /** Trim in dB, on top of the automatic gain that evens out loud and quiet tracks. */
    var trimDb = 0.0
    var autoGainDb = 0.0; private set
    /** The song's measured loudness in dB (as given to [load]): MIX uses it to bring the next song in at the same level. */
    var loudnessDb = -14.0; private set
    /**
     * How much of the deck's own sound is heard, 0..1, before the effect. MIX's echo out lowers
     * it so only the echoes ring on; it isn't a control on screen and every load puts it back to 1.
     */
    internal var dryLevel = 1f
    /** Channel fader, 0..1. */
    var volume = 1f
    var eqLow = 0f; var eqMid = 0f; var eqHigh = 0f
    var filter = 0f
    /** Send this deck to the headphones (split-cue mode). */
    var headphone = false

    val eq = ThreeBandEq(sr)
    private val djFilter = DjFilter(sr)
    val fx = EffectUnit(sr)

    /** Recent peak level after the EQ, 0..1, for the meters. */
    var level = 0f; private set

    /** Key lock's reader, which plays instead of the vinyl one while it's needed ([lockWanted]). */
    internal val lock = KeyLock(sr)
    private var lockTick = 0
    /** For how many ticks the deck has been at the song's own tempo while key lock was playing. */
    private var steady = 0
    /** Where the last block left the play head (anywhere else, someone moved it), and how fast it went. */
    private var lastPosition = 0.0
    private var lastStep = 0.0

    // What the last block ended on, so gain, EQ and filter glide from there instead of stepping.
    private var lastGain = Double.NaN
    private var lastLow = 0f; private var lastMid = 0f; private var lastHigh = 0f; private var lastFilter = 0f
    private var knobTick = 0

    val loaded get() = pcm != null
    val bpm get() = analysis?.bpm ?: 0.0
    val trackRate get() = pcm?.sampleRate ?: sr
    val durationSec get() = (pcm?.frames ?: 0) / trackRate.toDouble()
    val positionSec get() = position / trackRate
    /** The song's own tempo where the play head is ([bpm], unless the band speeds up and slows down). */
    val localBpm get() = analysis?.bpmAt(positionSec) ?: 0.0
    /** The band's tempo wanders: its beats are known one by one. */
    val moves get() = analysis?.beats != null
    /** The tempo its slider is set to, where the play head is. */
    internal val pace get() = localBpm * (1 + pitch)
    /** The tempo the deck is playing at right now. */
    val effectiveBpm get() = localBpm * (1 + pitch) * (1 + bend)
    /** How fast it plays, or would (1 = as recorded). */
    internal val speed get() = (1 + pitch) * (1 + bend) * (1 + beatNudge)
    /** The length of a beat where the play head is, in frames. */
    val framesPerBeat get() = localBpm.let { if (it > 0) trackRate * 60.0 / it else 0.0 }

    /** The song's key at normal speed, if known. */
    val key: MusicalKey? get() = analysis?.key

    /**
     * Key lock (master tempo): changing the tempo keeps the song's key. Off, the deck is like
     * vinyl: faster is higher. Scratching, braking and spinning up always sound like vinyl.
     */
    var keyLock = false

    /** With [keyLock]: the song's key moved by this many semitones (0 = as recorded), to fit the other deck. Every load puts it back to 0. */
    var keyShift = 0
        set(v) { field = v.coerceIn(-MAX_KEY_SHIFT, MAX_KEY_SHIFT) }

    /** The DJ chose [keyShift] for this song (0 too), so MIX leaves it. */
    var keyPicked = false

    /** How far the song sounds from its own pitch, in semitones: [keyShift] with key lock, else what the tempo slider does to it. */
    val pitchSemitones: Double get() = semitonesAt(pitch)

    /** [pitchSemitones] with the tempo changed by [change]. */
    internal fun semitonesAt(change: Double) = if (keyLock) keyShift.toDouble() else MusicalKey.semitonesForSpeed(1 + change)

    /**
     * The key you hear right now: the song's key moved by [pitchSemitones]. Null when unknown, or
     * when the pitch sits between two keys (then it's out of tune with songs at standard pitch).
     */
    val soundingKey: MusicalKey? get() {
        val k = key ?: return null
        val shift = MusicalKey.wholeSemitones(pitchSemitones) ?: return null
        return k.transpose(shift)
    }

    /** The grid position (beats from beat 0) of frame [frame], and back. Only with a beat ([bpm] > 0). */
    private fun beatOf(frame: Double) = analysis!!.beatAt(frame / trackRate)
    private fun frameOf(beat: Double) = analysis!!.secOf(beat) * trackRate

    /**
     * Puts a new song on the deck, stopped, on a clean channel: tempo 0%, EQ and filter flat,
     * trim 0 dB, volume up and the effect off (its type, amount and timing stay), so nothing the
     * last song needed (like a cut bass) carries over. The headphone button and tempo range stay.
     */
    fun load(track: Pcm, info: TrackAnalysis, title: String, artist: String, loudnessDb: Double) {
        pcm = track; analysis = info; this.title = title; this.artist = artist
        playing = false; cuePreview = false; scratching = false; step = 0.0; bend = 0.0; beatNudge = 0.0
        pendingStart = false; jumpStart = false; fadeIn = 0
        lock.reset()
        cutOff()
        loopOn = false; loopIn = -1.0; loopOut = -1.0; loopBeats = 0.0
        hotCues.fill(Double.NaN)
        pitch = 0.0; keyShift = 0; keyPicked = false
        eqLow = 0f; eqMid = 0f; eqHigh = 0f; lastLow = 0f; lastMid = 0f; lastHigh = 0f
        filter = 0f; lastFilter = 0f
        eq.set(0f, 0f, 0f); djFilter.set(0f); eq.reset(); djFilter.reset()
        trimDb = 0.0
        volume = 1f
        fx.on = false
        // Cue on the bar where the music starts, so the first press of PLAY lands on a downbeat.
        cuePoint = info.startCueSec() * trackRate
        position = cuePoint
        this.loudnessDb = if (loudnessDb.isNaN()) -14.0 else loudnessDb // (it couldn't be measured)
        autoGainDb = (-14.0 - this.loudnessDb).coerceIn(-12.0, 12.0)
        dryLevel = 1f
        lastGain = Double.NaN
        fx.clear()
    }

    fun eject() {
        pcm = null; analysis = null; title = ""; artist = ""; playing = false; position = 0.0
        pendingStart = false
        lock.reset()
        cutOff()
    }

    /** The song that was playing is gone. */
    private fun cutOff() {
        cut = true
        tail = 0; lead = 0.0; ring = 0; lastStep = 0.0; heard = 0.0; edge = 1.0; seam.clear()
        eq.reset(); djFilter.reset()
    }

    /** Replaces the beat grid, e.g. after the user doubles or halves a detected tempo. */
    fun setAnalysis(a: TrackAnalysis) { analysis = a }

    fun playPause() {
        if (!loaded) return
        pendingStart = false
        if (cuePreview) { cuePreview = false; return } // keep playing from the cue preview
        playing = !playing
    }

    fun play() { if (loaded) { playing = true; cuePreview = false; pendingStart = false } }
    fun pause() { playing = false; cuePreview = false; pendingStart = false }

    /** Puts the play head at frame [to]. When there's a hand on the record, that's the place it holds now. */
    private fun moveTo(to: Double) {
        if (scratching) scratchTarget += to - position
        position = to; rounds = 0.0
    }

    /** The same as the loop goes round: there the beats are counted on. */
    private fun turnTo(to: Double) { val at = counted; moveTo(to); rounds = at - beatPosition() }

    /**
     * Starts playing from [frame] at full speed straight away, with no spin-up, so a start timed
     * to the other deck's beat lands exactly on it. (From before the song, it's silent until that begins.)
     */
    fun startAt(frame: Double) {
        val p = pcm ?: return
        moveTo(frame.coerceIn(-2.0 * p.sampleRate, p.frames.toDouble()))
        playing = true; cuePreview = false; pendingStart = false
        jumpStart = true
        fadeIn = (sr * 0.002).toInt()
    }

    /** The classic CDJ cue button, pressed. */
    fun cueDown(quantize: Boolean) {
        if (!loaded) return
        pendingStart = false
        if (playing) {
            stopAtCue()
        } else if (abs(position - cuePoint) < 1) {
            playing = true; cuePreview = true
        } else {
            val inLoop = loopOn && position >= loopIn && position < loopOut
            cuePoint = if (quantize) nearestBeat(position) else here
            if (inLoop && cuePoint > loopOut - 1) cuePoint = loopIn // the end of a loop is its first beat again
            stopAtCue()
        }
    }

    /** The cue button, released: ends a cue preview. */
    fun cueUp() {
        if (cuePreview) { cuePreview = false; stopAtCue() }
    }

    /** To the cue point, silent at once: spinning down there, the deck would play its first hit again. */
    private fun stopAtCue() {
        playing = false; step = 0.0
        if (cuePoint > loopOut - 1) loopOn = false // from after a loop, it doesn't go back into it
        moveTo(cuePoint)
    }

    /** Sets an empty hot cue, or jumps to a set one. */
    fun hotCue(i: Int, quantize: Boolean) {
        if (!loaded) return
        if (hotCues[i].isNaN()) {
            hotCues[i] = if (quantize) nearestBeat(position) else here
        } else {
            jumpTo(hotCues[i], quantize)
            if (!playing) cuePoint = hotCues[i]
        }
    }

    fun clearHotCue(i: Int) { hotCues[i] = Double.NaN }

    /** The play head's place in the song. */
    private val here get() = position.coerceAtLeast(0.0)

    /** Jumps keeping the beat phase if quantize is on and the deck is playing (a held record has no beat to keep). */
    private fun jumpTo(target: Double, quantize: Boolean) {
        if (target < loopIn - 1 || target > loopOut - 1) loopOn = false // out of the loop, or right to its end
        if (quantize && playing && !scratching && bpm > 0) {
            // To the place nearest the target that's as far into its beat as the deck is now. For the first beat of
            // a song that can be before the song: a beat later instead, that first beat would be skipped.
            val t = beatOf(target)
            val d = beatPosition() - t
            moveTo(frameOf(t + d - d.roundToLong()))
        } else {
            moveTo(target)
        }
    }

    fun seekFraction(f: Double) {
        val p = pcm ?: return
        jumpTo(f.coerceIn(0.0, 1.0) * p.frames, false)
    }

    /** Moves the play head by a number of beats (beat jump). */
    fun beatJump(beats: Double) {
        if (!loaded) return
        val d = if (bpm > 0) frameOf(beatOf(position) + beats) - position else beats * trackRate * 0.5
        moveTo((position + d).coerceAtLeast(0.0))
        if (loopOn) setLoop(loopIn + d, loopOut + d)
    }

    /**
     * Puts the loop from frame [start] to [out]. If it sticks out of the song it's moved: only as long as it is, in
     * beats, does it stay on the beat. (One that's longer than the song is all of it.)
     */
    private fun setLoop(start: Double, out: Double) {
        val end = (pcm?.frames ?: 0).toDouble()
        fun loopLengths(n: Int, from: Double) = if (bpm > 0) frameOf(beatOf(from) + n * (beatOf(out) - beatOf(start))) else from + n * (out - start)
        loopIn = start; loopOut = out
        if (loopOut > end) { loopIn = loopLengths(-1, end); loopOut = end }
        if (loopIn < 0) { loopIn = 0.0; loopOut = minOf(loopLengths(1, 0.0), end) }
        if (loopOn && bpm > 0) {
            // One of whole bars plays the song's own bars, and one of 2 (or 6) beats its strong and weak beats in turn:
            // the odd beats that a shorter one before it went round for don't count any more.
            val n = beatOf(loopOut) - beatOf(loopIn)
            val per = if (n < 1.5) null else listOf(4.0, 2.0).firstOrNull { abs(n / it - (n / it).roundToLong()) < 0.01 }
            if (per != null) rounds = per * (rounds / per).roundToLong()
        }
        // The play head past the end of it goes on in it, on the same beat (a live band's aren't all the same length).
        if (loopOn && position >= loopOut && loopOut > loopIn) {
            if (bpm > 0) {
                val from = beatOf(loopIn); val every = beatOf(loopOut) - from; val at = beatOf(position)
                turnTo(frameOf(maxOf(from, at - floor((at - from) / every + ON_IT) * every)))
            } else turnTo(loopIn + floorMod(position - loopIn, loopOut - loopIn))
        }
    }

    /** Starts a loop of [beats] beats from the nearest beat, or turns the active loop off. */
    fun autoLoop(beats: Double, quantize: Boolean) {
        if (!loaded) return
        if (loopOn && loopBeats == beats) { loopOn = false; return }
        val start = when {
            loopOn -> loopIn
            quantize && bpm > 0 -> beatAtOrBefore(position)
            else -> position
        }
        val end = if (bpm > 0) frameOf(beatOf(start) + beats) else start + beats * trackRate * 0.5
        loopBeats = beats; loopOn = true
        setLoop(start, end)
    }

    fun loopInHere(quantize: Boolean) {
        if (!loaded) return
        loopIn = if (quantize && bpm > 0) nearestBeat(position) else here
        loopOn = false; loopOut = -1.0; loopBeats = 0.0
    }

    fun loopOutHere(quantize: Boolean) {
        if (!loaded || loopIn < 0) return
        // A whole number of beats from where it starts, even if that isn't on one (at the very start of a song), so it goes round in time.
        val out = if (quantize && bpm > 0) beatOf(loopIn).let { frameOf(it + (beatOf(position) - it).roundToLong()) } else position
        if (out <= loopIn + trackRate * 0.01) return
        loopBeats = if (bpm > 0) beatOf(out) - beatOf(loopIn) else 0.0
        setLoop(loopIn, out)
        loopOn = true
    }

    /** Out of the loop, or back into it: from after its end the deck jumps to its start, on the beat with [quantize]. */
    fun loopToggle(quantize: Boolean = false) {
        if (loopOut <= loopIn || loopIn < 0) return
        loopOn = !loopOn
        if (loopOn && position >= loopOut) jumpTo(loopIn, quantize)
    }

    /** Halves (0.5) or doubles (2.0) the loop length. */
    fun loopResize(factor: Double) {
        if (loopOut <= loopIn) return
        // By the beats, which aren't all the same length when the tempo moves (a live band).
        val len = if (bpm > 0 && loopBeats > 0) frameOf(beatOf(loopIn) + loopBeats * factor) - loopIn else (loopOut - loopIn) * factor
        if (len < trackRate * 0.005) return
        if (loopBeats > 0) loopBeats *= factor
        setLoop(loopIn, loopIn + len)
    }

    /** Jog wheel touched: scratches in vinyl mode (or always, with [forceScratch], for the waveform). */
    fun jogTouch(down: Boolean, forceScratch: Boolean = false) {
        if (!loaded) return
        if (down && (vinylMode || forceScratch)) {
            // Held while it's silent before the song, it stands still at the start of that (and nothing of the song gets out).
            if (position < 0) { moveTo(0.0); step = 0.0; if (edge == 0.0) lock.reset() }
            scratching = true; scratchTarget = position
        }
        if (!down) scratching = false
    }

    /**
     * The jog wheel turned by [revolutions] (positive = clockwise). One turn is 1.8 seconds of
     * audio, the same as a record at 33⅓ RPM.
     */
    fun jogMove(revolutions: Double) {
        val p = pcm ?: return
        if (scratching) {
            // (Turned back past the start of the song, it doesn't have to be turned as far again before that's heard.)
            scratchTarget = (scratchTarget + revolutions * 1.8 * trackRate).coerceIn(0.0, p.frames.toDouble())
        } else {
            // Nudge: speed up or slow down briefly to line the beats up by ear.
            bend = (bend + revolutions * 0.6).coerceIn(-0.3, 0.3)
            if (!playing) moveTo((position + revolutions * 1.8 * trackRate).coerceAtLeast(0.0))
        }
    }

    /** Whatever a push on the jog wheel still does stops. */
    internal fun stopBend() { bend = 0.0 }

    fun beatAtOrBefore(pos: Double): Double = if (bpm <= 0) pos else frameOf(floor(beatOf(pos) + ON_IT))

    fun nearestBeat(pos: Double): Double =
        if (bpm <= 0) pos else frameOf(beatOf(pos).roundToLong().toDouble()).coerceAtLeast(0.0)

    /** The frame [beats] beats after the beat nearest [pos] (as [pos] is off the beat by a hair): it can be just before the song. */
    fun beatsAfter(pos: Double, beats: Double): Double =
        if (bpm <= 0) pos else frameOf(beatOf(pos).roundToLong() + beats)

    /** The frame of [beat] on the song's own grid, which goes on before the song (the play head's place when there's no beat). */
    fun frameAtBeat(beat: Double): Double = if (bpm <= 0) position else frameOf(beat)

    /** Beats left until the song ends, or 0 without a beat. */
    val beatsLeft: Double get() = if (bpm <= 0) 0.0 else (beatOf((pcm?.frames ?: 0).toDouble()) - beatOf(position)).coerceAtLeast(0.0)

    /** Where in the current beat the play head is, 0..1. */
    fun beatPhase(): Double = beatPosition().let { it - floor(it) }

    /**
     * Where the play head is on the beat grid, in beats from the grid anchor (2.5 = halfway
     * through beat 2; bars start at multiples of 4). 0 without a beat.
     */
    fun beatPosition(): Double = if (bpm <= 0) 0.0 else beatOf(position)

    /** The beat that someone who counts along is at: as [beatPosition], but a loop going round doesn't take them back. */
    val counted: Double get() = beatPosition() + rounds

    /** Index of the beat under the play head (beat 0 is the grid anchor). */
    fun beatIndex(): Long = floor(beatPosition() + ON_IT).toLong()

    /**
     * Sets the tempo slider so this deck plays at [targetBpm] (or half/double it if that's closer,
     * e.g. 87 against 174), widening the slider's range if needed. Does nothing without a BPM.
     */
    fun matchTempo(targetBpm: Double) = matchTempo(targetBpm, localBpm)

    private fun matchTempo(targetBpm: Double, own: Double) {
        if (own <= 0 || !(targetBpm > 0) || targetBpm.isInfinite()) return
        var target = targetBpm
        while (target / own > 1.5) target /= 2
        while (target / own < 0.67) target *= 2
        val needed = target / own - 1
        if (abs(needed) > pitchRange) pitchRange = if (abs(needed) <= 0.16) 0.16 else 0.5
        pitch = needed
    }

    /** The song's average tempo over the four bars from frame [frame] on (the song's own, unless the band's tempo wanders). */
    private fun tempoFrom(frame: Double): Double {
        val a = analysis ?: return 0.0
        if (a.beats == null) return a.bpm
        val at = frame / trackRate
        return 60 * SYNC_BEATS / (a.secOf(a.beatAt(at) + SYNC_BEATS) - at)
    }

    /**
     * Matches this deck's tempo and beat phase to [master], or to how [master] will play with its tempo
     * changed by [change]. Its own tempo is taken from frame [from] on, where it is or will start.
     */
    fun syncTo(master: Deck, from: Double = position, change: Double = master.pitch) {
        if (bpm <= 0 || master.bpm <= 0) return
        matchTempo(master.tempoFrom(master.position) * (1 + change), tempoFrom(from))
        if (playing && master.playing) {
            // At double time every other beat meets one of the master's; at half time, each meets every other one.
            val per = beatsPer(pace / master.pace)
            val every = minOf(1.0, per)
            var d = (master.beatPosition() * per - beatPosition()) % every
            if (d > every / 2) d -= every else if (d < -every / 2) d += every
            moveTo(frameOf(beatOf(position) + d))
        }
    }

    /** Makes the speed [BeatLock] gave this deck its own: nothing changes in the sound, but the tempo slider now says it. */
    internal fun keepNudge() {
        val p = (1 + pitch) * (1 + beatNudge) - 1
        if (abs(p) > pitchRange) pitchRange = if (abs(p) <= 0.16) 0.16 else 0.5
        pitch = p; beatNudge = 0.0
    }

    /**
     * Renders [frames] frames of this deck, after trim, EQ, filter and effect but before the
     * channel fader, into [out] (interleaved stereo, overwritten).
     */
    fun render(out: FloatArray, frames: Int) {
        val p = pcm
        if (p == null) { out.fill(0f, 0, frames * 2); level *= 0.9f; return }
        val ratio = p.sampleRate.toDouble() / sr
        val follow = 1 - exp(-1.0 / (0.012 * sr))
        val glide = 1 - exp(-1.0 / (0.02 * sr))
        val bendDecay = exp(-1.0 / (0.15 * sr))
        // Trim, auto gain and MIX's dry level glide sample by sample from where the last block ended;
        // the EQ and filter knobs move in 16-sample steps, 20 ms (the filter 50) for half a turn at the
        // fastest. Turning a knob fast never clicks.
        val gain = dbToGain(autoGainDb + trimDb) * dryLevel
        val gain0 = if (lastGain.isNaN()) gain else lastGain
        val gainStep = (gain - gain0) / frames.coerceAtLeast(1)
        lastGain = gain
        // Across the whole block when that's slow enough.
        val knobSteps = (frames / KNOB_STEP).coerceAtLeast(1)
        val eqMost = KNOB_STEP / (0.02f * sr); val filterMost = KNOB_STEP / (0.05f * sr)
        val lowBy = minOf(abs(eqLow - lastLow) / knobSteps, eqMost); val midBy = minOf(abs(eqMid - lastMid) / knobSteps, eqMost)
        val highBy = minOf(abs(eqHigh - lastHigh) / knobSteps, eqMost); val filterBy = minOf(abs(filter - lastFilter) / knobSteps, filterMost)
        val bpmNow = effectiveBpm
        fx.beatSeconds = if (bpmNow > 0) 60.0 / bpmNow else 0.5
        var peak = 0f
        val started = jumpStart && playing && !scratching
        val jumped = abs(position - lastPosition)
        if (lock.active) {
            if (jumped > 0.002 * p.sampleRate) lock.moved()
            if (jumped > 0.5 && lock.vinyl > 0 || started && lock.jumping) seam.cut()
        } else if (heard > 0 && (jumpStart || step == 0.0 || jumped > 0.5)) {
            if (tail > 0 || lead > 0) seam.cut()
            tailAt = lastPosition; tailStep = lastStep; tailHeard = heard * edge; tail = fadeLen
            lead = 0.0; fadeIn = 0
            if (step == 0.0) heard = 0.0
        }
        if (jumpStart) {
            jumpStart = false
            if (playing && !scratching) { step = speed * ratio; heard = 1.0 }
        }
        if (jumped > 0.5 && !lock.active) edge = edgeAt(p) // a new place (what was playing keeps its own)
        val startLen = (sr * 0.002).toInt().coerceAtLeast(1)
        if (started) {
            if (lock.active) fadeIn = 0 // key lock fades from the old sound to the new one itself
            controlLock(p, ratio, true)
        }

        for (i in 0 until frames) {
            if (lockTick-- == 0) { lockTick = KeyLock.TICK - 1; controlLock(p, ratio, false) }
            if (knobTick-- == 0) {
                knobTick = KNOB_STEP - 1
                lastLow = towards(lastLow, eqLow, lowBy); lastMid = towards(lastMid, eqMid, midBy); lastHigh = towards(lastHigh, eqHigh, highBy)
                lastFilter = towards(lastFilter, filter, filterBy)
                eq.set(lastLow, lastMid, lastHigh); djFilter.set(lastFilter)
                if (ring == 0) djFilter.reset() // nothing sounds: the next sound is filtered from its first moment
            }
            val g = gain0 + gainStep * (i + 1)
            val target = when {
                scratching -> ((scratchTarget - position) / (0.015 * sr)).coerceIn(-8 * ratio, 8 * ratio)
                playing -> speed * ratio
                else -> 0.0
            }
            step += (target - step) * if (scratching) follow else glide
            bend *= bendDecay

            val now = abs(step) / ratio
            val let = if (now > 1e-4) (now * 25).coerceAtMost(1.0) else 0.0
            heard = if (let > heard) minOf(let, heard + 1.0 / fadeLen) else maxOf(let, heard - 1.0 / fadeLen)
            var l = 0.0; var r = 0.0
            if (lock.active) {
                lock.next(p, position)
                l = lock.left; r = lock.right
                if (fadeIn > 0) { val f = 1 - fadeIn.toDouble() / startLen; l *= f; r *= f; fadeIn-- }
                val v = lock.vinyl
                if (v > 0) {
                    val amp = heard * v
                    l = l * (1 - v) + cubic(p, position, 0) * amp
                    r = r * (1 - v) + cubic(p, position, 1) * amp
                }
                lead = 0.0
            } else if (heard > 0) {
                var amp = heard
                if (fadeIn > 0) { amp *= 1 - fadeIn.toDouble() / startLen; fadeIn-- }
                l = cubic(p, position, 0) * amp
                r = cubic(p, position, 1) * amp
                // The start of the loop fades in just before the end of it, so that its first hit is whole.
                // (With what comes before it, so not at the very start of the song.)
                val left = if (loopOn && step > 0 && loopIn >= fadeLen * step) (loopOut - position) / step else Double.MAX_VALUE
                if (left < fadeLen) { lead = minOf(lead + 1.0 / fadeLen, 1 - left / fadeLen); leadBy = loopOut - loopIn }
                else if (lead > 0) lead = maxOf(0.0, lead - 1.0 / fadeLen)
                if (lead > 0) {
                    l = l * (1 - lead) + cubic(p, position - leadBy, 0) * amp * lead
                    r = r * (1 - lead) + cubic(p, position - leadBy, 1) * amp * lead
                }
            }
            val most = edgeAt(p)
            edge = if (most < edge) maxOf(most, edge - edgeBy) else minOf(most, edge + edgeBy)
            l *= edge; r *= edge
            if (tail > 0) {
                val f = tail.toDouble() / fadeLen
                val amp = tailHeard * f
                l = l * (1 - f) + cubic(p, tailAt, 0) * amp
                r = r * (1 - f) + cubic(p, tailAt, 1) * amp
                tailAt += tailStep; tail--
            }
            seam.next(l, r)
            l = seam.left; r = seam.right
            if (lock.active || heard > 0 || tail > 0) ring = sr / 20
            if (ring > 0) {
                ring--
                l = djFilter.process(eq.process(l * g, 0), 0)
                r = djFilter.process(eq.process(r * g, 1), 1)
            }
            out[i * 2] = l.toFloat(); out[i * 2 + 1] = r.toFloat()
            val al = abs(l).toFloat(); if (al > peak) peak = al

            position += step
            if (loopOn && step > 0 && position >= loopOut) {
                val len = loopOut - loopIn
                // Key lock fades by itself, unless it's just handing over to vinyl. Vinyl has faded already. Whatever
                // hasn't does so now (the loop was only just set, right here), if there isn't another fade under way.
                if (if (lock.active) lock.vinyl > 0 else tail > 0 || loopIn < fadeLen * step) seam.cut((len / step / 2).toInt())
                // (Started right at the end of the loop, it was only just coming in itself.)
                else if (!lock.active && lead < 1 - 2.0 / fadeLen) { tailAt = position; tailStep = step; tailHeard = heard * edge * (1 - fadeIn.toDouble() / startLen); tail = ((1 - lead) * fadeLen).toInt() }
                lead = 0.0
                turnTo(position - len); lock.looped()
            }
            if (position < 0 && (scratching || step <= 1e-4 * ratio)) position = 0.0 // nothing brings it to the song by itself
            if (position >= p.frames) {
                position = p.frames.toDouble(); playing = false; cuePreview = false
            }
        }
        lastPosition = position; lastStep = step
        fx.process(out, frames)
        level = maxOf(peak.coerceAtMost(1f), level * 0.85f)
    }

    /**
     * How much of the recording is heard where the play head is, 0..1. Before it begins there's silence, and one that
     * ends in the middle of a sound fades out over its last 3 ms, unless a loop turns round there.
     */
    private fun edgeAt(p: Pcm): Double {
        val fade = 0.003 * p.sampleRate
        val end = if (loopOn && step > 0) 1.0 else (p.frames - position) / fade
        return minOf(end, 1 + position / fade).coerceIn(0.0, 1.0)
    }

    /** [from], moved to [to] by [most] at the most. */
    private fun towards(from: Float, to: Float, most: Float) = if (abs(to - from) <= most * 1.001f) to else if (to > from) from + most else from - most

    /** Whether what the last block played was cut off before this one: a song, or an effect that was still ringing. */
    internal fun takeCut(): Boolean = (cut || fx.cut).also { cut = false; fx.cut = false }

    /**
     * What the sound should come from: key lock, or the vinyl reader when it's off, not needed, or the
     * deck is stopped, scratched, still spinning up or far from normal speed.
     *
     * At the song's own tempo and key vinyl sounds the same. A deck that's kept on the other one's
     * beat is always a little faster or slower than that, so key lock comes in when the difference
     * can be heard, and then stays until the deck has kept the song's own tempo for a while.
     */
    private fun lockWanted(ratio: Double): KeyLock.Want {
        val tempo = speed
        if (!keyLock || !playing || scratching || tempo < KeyLock.MIN_TEMPO || tempo > KeyLock.MAX_TEMPO) return KeyLock.Want.VINYL
        if (!lock.active && lead > 0) return KeyLock.Want.VINYL // the start of a loop is fading in: once that's done
        if (keyShift == 0) {
            val off = abs(tempo - 1)
            steady = if (lock.active && off < 1e-4) steady + 1 else 0
            if (!lock.active && off < UNHEARD) return KeyLock.Want.VINYL
            if (steady * KeyLock.TICK > 0.3 * sr) return KeyLock.Want.HOME
        }
        // Spinning up, it takes over as the record passes the pitch that it should have.
        val key = SHIFT_SPEED[keyShift + MAX_KEY_SHIFT]
        return if (lock.active || step / ratio in minOf(key, tempo) * 0.98..maxOf(key, tempo) * 1.02) KeyLock.Want.KEY else KeyLock.Want.VINYL
    }

    private fun controlLock(p: Pcm, ratio: Double, started: Boolean) {
        if (!keyLock && !lock.active) return
        lock.control(lockWanted(ratio), p, position, step, SHIFT_SPEED[keyShift + MAX_KEY_SHIFT] * ratio, started,
            if (loopOn) loopIn else 0.0, if (loopOn) loopOut else 0.0)
    }

    private fun cubic(p: Pcm, pos: Double, ch: Int): Double {
        val i = floor(pos).toInt()
        val t = pos - i
        val y0 = sample(p, i - 1, ch); val y1 = sample(p, i, ch)
        val y2 = sample(p, i + 1, ch); val y3 = sample(p, i + 2, ch)
        val c1 = 0.5 * (y2 - y0)
        val c2 = y0 - 2.5 * y1 + 2 * y2 - 0.5 * y3
        val c3 = 0.5 * (y3 - y0) + 1.5 * (y1 - y2)
        return ((c3 * t + c2) * t + c1) * t + y1
    }

    private fun sample(p: Pcm, i: Int, ch: Int) = (if (ch == 0) p.leftAt(i) else p.rightAt(i)).toDouble()

    companion object {
        /** The furthest [keyShift] goes: further, voices sound unnatural. */
        const val MAX_KEY_SHIFT = 3

        /** A place this close to the next beat (in beats) is on it: the sums are off by a hair. */
        private const val ON_IT = 1e-6

        /** A wandering tempo is matched over this many beats ([syncTo]); [BeatLock] sees to the rest. */
        private const val SYNC_BEATS = 16.0

        /** EQ and filter knobs move in steps of this many samples. */
        private const val KNOB_STEP = 16

        /** A tempo change that's too small to hear in the pitch: 5 cents, a twentieth of a semitone. */
        private const val UNHEARD = 0.003

        /** How fast the song is played for each [keyShift], -[MAX_KEY_SHIFT]..[MAX_KEY_SHIFT]. */
        private val SHIFT_SPEED = DoubleArray(2 * MAX_KEY_SHIFT + 1) { 2.0.pow((it - MAX_KEY_SHIFT) / 12.0) }

        /**
         * Plays three seconds of a made-up song with key lock, unheard. Code that has never run is slow at
         * first, too slow for the audio thread of a phone, so the apps call this once when they start (on a
         * thread of its own: it takes a fraction of a second).
         */
        fun warmUp() {
            val x = FloatArray(2 * 44100) { i -> ((i % 11025) / 11025f).let { t -> (1 - t) * (1 - t) * 0.5f * (if (i / 50 % 2 == 0) 1 else -1) } }
            val none = FloatArray(0)
            val d = Deck(0, 48000)
            d.load(ShortArrayPcm.fromFloats(x, x, 44100), TrackAnalysis(0.0, 0.0, 150, none, none, none), "", "", 0.0)
            d.keyLock = true
            val out = FloatArray(1024)
            for (tempo in doubleArrayOf(0.94, 1.06)) {
                d.pitch = tempo - 1; d.startAt(0.0)
                repeat(140) { d.render(out, 512) }
            }
        }
    }

    private fun floorMod(a: Double, m: Double): Double {
        val r = a % m
        return if (r < 0) r + m else r
    }
}
