package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.roundToLong
import kotlin.math.sin

/**
 * MIX: blends the playing song into the one waiting on the other deck, the way a DJ would. When
 * both songs' parts are known ([TrackAnalysis.map]), [MixPlanner] chooses the bar to start on,
 * where in the new song to come in, how long to blend and (with [Style.AUTO]) how. Otherwise the
 * new song starts from its cue (the first downbeat) on one of the old song's bars, chosen so the
 * old song's phrase ends as the blend does when there's room. It comes in on the beat
 * ([Deck.startAt]) and at the same loudness (the new deck's trim). Then it blends over up to
 * [bars] bars in the chosen [style]:
 *
 * - [Style.SMOOTH]: an equal-power crossfade on an S-curve; the new song's bass held back, then
 *   swapped with the old one's over about a bar around the middle (never both basses full); the
 *   new song's mids and highs open up in the first half and the old one's ease down in the second.
 * - [Style.ECHO]: the new song comes in under the old one, the basses swap over two beats, then
 *   at the end of the old song's phrase it leaves on an echo that rings out over the new one.
 * - [Style.FILTER]: the new song comes in during the first half, the basses swap in the middle,
 *   and the old song sweeps out through a rising high-pass filter in the second half.
 * - [Style.QUICK]: a smooth swap over 4 beats, starting on the next bar.
 *
 * When the tempos are too far apart to match, or nothing else sounds good ([MixPlan.cut]), the songs
 * aren't blended: the old one leaves on an echo at the end of a part and the new one starts right
 * there, at its own tempo.
 *
 * When the tempos differ, the new song starts matched to the old one and glides back to its own
 * tempo during the second half (the old deck follows, so the beats stay together) or after the
 * blend, at most 1% per bar. Every gain, knob and tempo change glides (here per block, and per
 * sample or 16 samples in [Deck] and [Mixer]), so nothing clicks or steps.
 *
 * Touching a control MIX is moving (the crossfader, a volume fader, an EQ knob it turns, the
 * filter or echo it uses, either tempo), or starting / stopping a deck, hands control back
 * at once and leaves every control where it is ("take-over"); the channel gains glide from MIX's
 * curve to the crossfader's own over [HAND_BACK_SEC], so nothing jumps. Before the new song has
 * started, nothing was heard yet: cancelling then puts back what MIX set up. When a deck stops,
 * ends or changes mid-blend while nobody holds the controls, MIX finishes onto the song still
 * playing (or goes back to the old one), never leaving it bassless and half faded.
 *
 * [Mixer.render] steps it under [Mixer.lock] before each block, so it keeps going while the
 * screen shows something else. [pressed] and [follow] take the lock themselves, and not while they
 * look for the best place. The console reads the public fields without the lock (a stale value lasts
 * one frame) and shows [lastMessage] whenever its [Message.seq] changes.
 */
class AutoMix internal constructor(private val mixer: Mixer) {
    enum class State { IDLE, ARMED, RUNNING }

    /** How the blend is measured: whole bars, beats (a short mix) or seconds (no beat to follow). */
    enum class Kind { BARS, BEATS, TIMED }

    /** How MIX hands over (Settings → MIX style). Near a song's end or without a beat it blends [SMOOTH]ly. */
    enum class Style {
        /** The best of the others for each pair of songs ([MixPlanner]); [SMOOTH] when their parts aren't known. */
        AUTO,
        SMOOTH, ECHO, FILTER, QUICK;

        companion object {
            /** The style saved under [name] (as hosts store it), or [AUTO]. */
            fun of(name: String?) = values().firstOrNull { it.name == name } ?: AUTO
        }
    }

    /**
     * A message for the console's notice line, edged in [deck]'s colour (-1: neutral).
     * [withUpNext] is shown instead when a song already waits to load on the deck MIX stopped
     * ([from]): the finish message then leaves out its "tap NEXT" advice.
     */
    class Message(val text: String, val deck: Int, val seq: Int, val withUpNext: String = text)

    var state = State.IDLE; private set
    var kind = Kind.BARS; private set
    /** The deck being mixed out ([from]) and the one being mixed in ([to]). */
    var from = 0; private set
    var to = 1; private set

    /** MIX length in bars: 4, 8, 16 or 32 (the console's hold on MIX cycles them). [Style.QUICK] always takes 4 beats. */
    var bars = 8
        set(v) { field = if (v in LENGTHS) v else 8 }

    /** How MIX blends (a setting, saved by the host). */
    var style = Style.AUTO
    /** [style] when nothing is planned: [Style.AUTO] then means [Style.SMOOTH]. */
    private val plainStyle get() = if (style == Style.AUTO) Style.SMOOTH else style

    /** What the current (or last) blend follows, or null when it went by the bars alone (a song's parts aren't known). */
    var plan: MixPlan? = null; private set

    /** The style the current (or last) blend uses: [style], or [Style.SMOOTH] for a short or timed fade. */
    var runStyle = Style.SMOOTH; private set

    /** The running blend's length in bars ([Kind.BARS] only; shorter than [bars] near a song's end). */
    var runBars = 0; private set
    /** The blend's length: beats, or seconds for [Kind.TIMED]. */
    var length = 0.0; private set
    /**
     * How far the blend has got, in the units of [length]. It counts elapsed time at the outgoing
     * deck's tempo (not its beat index), so it never jumps back when that deck loops or is scratched.
     */
    var done = 0.0; private set
    /** 0..1 through the blend. */
    val progress: Double get() = if (length > 0) (done / length).coerceIn(0.0, 1.0) else 0.0

    @Volatile var lastMessage: Message? = null; private set
    val message: String? get() = lastMessage?.text
    val messageSeq: Int get() = lastMessage?.seq ?: 0

    /** How many blends were begun so far: it tells one from the next. */
    var runs = 0; private set
    /** Auto DJ began the current (or last) one. */
    internal var byAuto = false; private set
    /** Where the last blend would have started, when it was called off before that and the old song played on; else NaN. */
    private var refused = Double.NaN

    // Where the new song starts: [from]'s beat position (bar lines are multiples of 4) ...
    internal var target = 0.0; private set
    /** ... and that as it's counted ([Deck.counted]): in a loop, the old song may never get to [target]. */
    private var due = 0.0
    /** Where the count was at the last look. */
    private var lastCount = 0.0
    /** ... and the beat of its own it comes in at (NaN: its cue, without a beat). */
    private var inBeat = Double.NaN
    /** What that was worked out from: its cue and its beats. */
    private var cueThen = 0.0; private var beatsThen: TrackAnalysis? = null

    // The blend's shape, in the units of [length].
    private var swapMid = 0.0
    private var swapWidth = 0.0
    private var swapped = false
    /** [Style.SMOOTH]: the part of the blend after which the new song is all in ([MixPlan.inBy]). */
    private var inBy = 1.0
    /** [Style.ECHO]: the echo tail at the end; the old song's own sound stops at [length] - [tail]. */
    private var tail = 0.0
    /** The new song starts as the old one leaves on an echo ([MixPlan.cut]), not at the start of the blend. */
    var cut = false; private set
    private var echoOn = false
    private var dryCut = false
    private var xStart = 0f
    private var xEnd = 0f
    // Where things were when the blend began (the curves start from them, so nothing jumps).
    private var gOut0 = 1f
    private var gIn0 = 0f
    private var outLow0 = 0f; private var outMid0 = 0f; private var outHigh0 = 0f; private var outFilter0 = 0f
    private var inLow0 = 0f; private var inMid0 = 0f; private var inHigh0 = 0f

    /** One control MIX moves or watches: what it last wrote or found, so any other change is noticed as a take-over. */
    private inner class Ctl(val tol: Float, val read: () -> Float, val write: (Float) -> Unit) {
        var set = 0f
        var owned = false
        fun own() { set = read(); owned = true }
        fun put(v: Float) { write(v); set = read() }
        val moved: Boolean get() = owned && abs(read() - set) > tol
    }

    private val xf = Ctl(0.02f, { mixer.crossfader }, { mixer.crossfader = it })
    private val volFrom = Ctl(0.001f, { deck(from).volume }, { deck(from).volume = it })
    private val volTo = Ctl(0.001f, { deck(to).volume }, { deck(to).volume = it })
    private val lowFrom = Ctl(0.02f, { deck(from).eqLow }, { deck(from).eqLow = it })
    private val lowTo = Ctl(0.02f, { deck(to).eqLow }, { deck(to).eqLow = it })
    private val midFrom = Ctl(0.02f, { deck(from).eqMid }, { deck(from).eqMid = it })
    private val midTo = Ctl(0.02f, { deck(to).eqMid }, { deck(to).eqMid = it })
    private val highFrom = Ctl(0.02f, { deck(from).eqHigh }, { deck(from).eqHigh = it })
    private val highTo = Ctl(0.02f, { deck(to).eqHigh }, { deck(to).eqHigh = it })
    private val filterFrom = Ctl(0.02f, { deck(from).filter }, { deck(from).filter = it })
    private val ctls = listOf(xf, volFrom, volTo, lowFrom, lowTo, midFrom, midTo, highFrom, highTo, filterFrom)
    private val fromCtls = listOf(volFrom, lowFrom, midFrom, highFrom, filterFrom)
    private val toCtls = listOf(volTo, lowTo, midTo, highTo)

    private var expectFrom = true
    private var expectTo = false
    /** The tempos the two decks were set to when MIX last looked, or moved them ([tempoMoved]). */
    private var pitchFrom = 0.0
    private var pitchTo = 0.0
    private var fromPcm: Pcm? = null
    private var toPcm: Pcm? = null
    // How things were before MIX changed them, to put back when it stops early.
    private var cfBefore = 0f
    private var lowFromBefore = 0f; private var midFromBefore = 0f; private var highFromBefore = 0f; private var filterFromBefore = 0f
    private var lowToBefore = 0f; private var midToBefore = 0f; private var highToBefore = 0f
    private var trimToBefore = 0.0
    private var trimToSet = 0.0
    private var pitchToBefore = 0.0
    private var pitchToSet = 0.0
    private var keyToBefore = 0
    private var keyToSet = 0
    private var toTitle = ""
    // The old deck's effect before an echo out, put back once it has rung out.
    private var fxType = FxType.ECHO
    private var fxAmount = 0f
    private var fxBeats = 0.0
    /** Frames rendered since the last [step] (audio time only moves while the mixer renders). */
    private var lastFrames = 0

    // The channel gains MIX wants (by deck), and the hand-back: what's added to the crossfader's own
    // gains, with a weight that is 1 while MIX blends and glides to 0 after it stops.
    private val want = FloatArray(2)
    private val handOffset = FloatArray(2)
    private val handWeight = FloatArray(2); private val handSec = DoubleArray(2) { HAND_BACK_SEC }

    // The tempo glide of [glideDeck] (-1: none) from pitch [glideP0] to 0 over [glideSec] seconds.
    private var glideDeck = -1
    private var glidePcm: Pcm? = null
    private var glideP0 = 0.0
    private var glideSec = 0.0
    private var glideT = 0.0
    private var glidePitchSet = 0.0
    /** The old deck follows the glide while the blend runs: at [followBase] times the new deck's speed. */
    private var glideFollow = false
    private var followBase = 1.0
    private var glideChecked = false
    /** The glide waits for the end of the blend (the old deck can't follow it within its tempo range). */
    private var glideAtFinish = false
    /** After a take-over during an echo out: seconds until the paused old deck's sound is put back on. */
    private var dryRestore = -1.0

    private fun deck(i: Int) = mixer.decks[i]
    private fun live(i: Int) = deck(i).let { it.playing && !it.previewing }
    /** The crossfader position that plays only deck [i]. */
    private fun end(i: Int) = if (i == 0) -1f else 1f

    /** Real seconds left on deck [i] at its current tempo. */
    fun secondsLeft(i: Int): Double {
        val d = deck(i)
        return (d.durationSec - d.positionSec).coerceAtLeast(0.0) / (1 + d.pitch)
    }

    /** How long a MIX out of deck [i] takes, in seconds: [bars] (or 4 beats when quick) at its tempo, or the 10 s fade without a beat. */
    fun mixSeconds(i: Int): Double {
        val bpm = deck(i).effectiveBpm
        val beats = if (style == Style.QUICK) QUICK_BEATS else bars * 4.0
        return if (bpm > 0) beats * 60.0 / bpm else NO_BEAT_FADE
    }

    /**
     * The deck MIX would mix out of and the one it would mix into, or null when nothing plays.
     * One deck playing: out of it, into the other. Both playing: out of the deck the crossfader
     * favours, or at the centre the one that ends first.
     */
    fun pick(): Pair<Int, Int>? {
        val a = live(0); val b = live(1)
        val f = when {
            a && b -> when {
                mixer.crossfader < -0.05f -> 0
                mixer.crossfader > 0.05f -> 1
                secondsLeft(0) <= secondsLeft(1) -> 0
                else -> 1
            }
            a -> 0
            b -> 1
            else -> return null
        }
        return f to 1 - f
    }

    /**
     * Real seconds until MIX stops [from] (it is waiting to start or blending), or null when it is
     * idle. The library's countdown and "Load when A ends" use it: during a MIX, the old song ends
     * when MIX finishes, not at its own end.
     */
    fun secondsToFinish(): Double? {
        val bpm = deck(from).effectiveBpm
        val beats = when (state) {
            State.IDLE -> return null
            State.ARMED -> (due - deck(from).counted).coerceAtLeast(0.0) + length // (a cut's echo included)
            State.RUNNING -> if (kind == Kind.TIMED) return (length - done).coerceAtLeast(0.0) else (length - done) / hurry(deck(from))
        }
        return if (bpm > 0) beats.coerceAtLeast(0.0) * 60 / bpm else null
    }

    /** Beats until the new song starts, while [State.ARMED] (at least 1). */
    fun beatsToStart(): Int {
        if (state != State.ARMED) return 0
        return ceil(due + (if (cut) MixPlanner.CUT_LEAD else 0.0) - deck(from).counted - 1e-6).toInt().coerceAtLeast(1)
    }

    /** The bar (1-based) or beat the blend is in now. */
    fun current(): Int = when (kind) {
        Kind.BARS -> (floor(done / 4).toInt() + 1).coerceIn(1, maxOf(1, runBars))
        else -> (floor(done).toInt() + 1).coerceIn(1, maxOf(1, length.toInt()))
    }

    /**
     * The channel gains for decks A and B, given the crossfader curve's [curve] gains: MIX's own
     * while it blends, then gliding back to the crossfader's over [HAND_BACK_SEC]. Called by
     * [Mixer.render] under the lock.
     */
    internal fun channelGains(curve: Pair<Float, Float>): Pair<Float, Float> {
        if (handWeight[0] <= 0f && handWeight[1] <= 0f) return curve
        return (curve.first + handOffset[0] * handWeight[0]).coerceIn(0f, 1f) to
            (curve.second + handOffset[1] * handWeight[1]).coerceIn(0f, 1f)
    }

    /**
     * MIX was tapped (or M pressed): starts a blend at the best place near here, or takes the
     * controls back from the one that's on. Don't hold [Mixer.lock]: finding that place takes a
     * moment, and the music would wait for it.
     */
    fun pressed() {
        synchronized(mixer.lock) { if (state != State.IDLE) return takeOver() }
        follow(null)
    }

    /**
     * Starts the blend [planned] ([MixPlanner.plan]) out of the playing deck, a few beats ahead of its
     * place; or the best one near here, when that place has gone by or something about the songs has
     * changed since. Does nothing while MIX is busy. Don't hold [Mixer.lock].
     *
     * [auto]: this one is Auto DJ's, if it still says so when the moment comes (asked under the lock).
     */
    fun follow(planned: MixPlan?, auto: (() -> Boolean)? = null) {
        var best = planned
        var asked: Question? = null
        for (look in 0..LOOKS) {
            val q = synchronized(mixer.lock) {
                if (state != State.IDLE || auto?.invoke() == false) return
                fun go(p: MixPlan?) { byAuto = auto != null; begin(p) }
                val q = pick()?.takeIf { (_, t) -> !live(t) }?.let { (f, t) -> question(f, t) }
                // Nothing to plan by, or nothing that fits: it goes by the bars alone.
                if (q == null || best == null && asked?.sameAs(q) == true || look == LOOKS) return go(null)
                best?.let { if (it.asked?.sameAs(q) == true && it.outBeat - (if (it.cut) MixPlanner.CUT_LEAD else 0.0) > q.now) return go(it) }
                q
            }
            best = q.answer()
            asked = q
        }
    }

    /**
     * The beat of deck [f]'s song where MIX would have started its blend into the song that waits on
     * the other deck, when the DJ called that off before anything was heard; null when nobody did.
     */
    internal fun refusedAt(f: Int): Double? =
        refused.takeIf { !it.isNaN() && state == State.IDLE && from == f && deck(f).pcm === fromPcm && deck(1 - f).pcm === toPcm }

    /**
     * The best way to MIX deck [f] into deck [t] as they are, or null when a song's parts aren't
     * known, it has no beat, or it's looping. [maxWait] beats from now at the latest;
     * [patient]: wherever in the song it fits best (Auto DJ).
     */
    fun planFor(f: Int, t: Int, maxWait: Double = PRESS_WAIT, patient: Boolean = false): MixPlan? = question(f, t, maxWait, patient)?.answer()

    /**
     * Everything [planFor] goes by, as it is now. Taking it is quick and needs [Mixer.lock]; finding
     * the best place in a whole song ([Question.answer]) takes a while and needs no lock.
     * [refused]: the DJ called off a blend at that beat of [f]'s song, so not there but later ([LATER]).
     */
    fun question(f: Int, t: Int, maxWait: Double = PRESS_WAIT, patient: Boolean = false, refused: Double? = null): Question? {
        val fd = deck(f); val td = deck(t)
        val fa = fd.analysis ?: return null; val ta = td.analysis ?: return null
        if (fa.map == null || ta.map == null || fd.bpm <= 0 || td.bpm <= 0 || fd.loopOn) return null
        val ratio = beatsPer(td.bpm / (fd.localBpm * (1 + fd.pitch)))
        val fb = fd.beatPosition()
        val cueFixed = cueSet(td, ta)
        val cue = if (cueFixed) entry(td, ta) else Math.round(ta.beatAt(td.cuePoint / td.trackRate)).toDouble()
        return Question(
            MixPlanner.Song(fa, fb + fd.beatsLeft), fb,
            MixPlanner.Song(ta, ta.beatAt(td.durationSec), cue, cueFixed),
            MixPlanner.Ask(bars, style, maxWait, keyFit(fd, td), ratio, patient, stretch(fd, td)), refused,
        )
    }

    /** The DJ put [td]'s cue where it is, so that's where the song starts. (The one it was loaded with can move to a better bar.) */
    private fun cueSet(td: Deck, a: TrackAnalysis) = abs(td.cuePoint / td.trackRate - a.startCueSec()) > 0.002

    /**
     * The beat of its own that [td]'s song starts on when there's no better place: the DJ's cue, or the first bar line
     * from the one it was loaded with, so that its bars meet the old song's. A cue within a beat of the very start
     * means from the top, where a song needn't be on the beat yet: from its first bar line, too.
     */
    private fun entry(td: Deck, a: TrackAnalysis): Double {
        val at = a.beatAt(td.cuePoint / td.trackRate)
        return if (cueSet(td, a) && at >= a.beatAt(0.0) + 1) Math.round(at).toDouble() else 4 * ceil(at / 4 - 0.1)
    }

    /**
     * How much [td]'s song has to be sped up or slowed down to match [fd]'s beat, or its double or
     * half (0.05 = 5%). With key lock voices stay natural, so the same change sounds smaller.
     */
    private fun stretch(fd: Deck, td: Deck): Double {
        if (fd.bpm <= 0 || td.bpm <= 0) return 0.0
        var x = fd.bpm * (1 + fd.pitch) / td.bpm
        while (x > 1.5) x /= 2
        while (x < 0.67) x *= 2
        return abs(x - 1) * (if (td.keyLock) LOCKED_STRETCH else 1.0)
    }

    /** With key lock: how many semitones the new song is moved for the blend, so its key fits. */
    private fun shiftFor(fd: Deck, td: Deck): Int =
        if (!td.keyLock || td.keyPicked || td.playing && !td.previewing) td.keyShift else NextTrack.shiftToFit(fd, td) ?: 0

    /** What to plan ([question]): out of [from], at beat [now], into [to]. */
    class Question internal constructor(
        private val from: MixPlanner.Song, val now: Double, private val to: MixPlanner.Song, private val ask: MixPlanner.Ask, internal val refused: Double?,
    ) {
        fun answer(): MixPlan? = (if (refused == null) listOf(0.0) else LATER.map { refused + it })
            .firstNotNullOfOrNull { MixPlanner.plan(from, now, to, ask, it) }?.also { it.asked = this }

        /** The same songs, cue, tempo and settings as [o]: its answer still holds while its place lies ahead. */
        fun sameAs(o: Question) = from.a === o.from.a && to.a === o.to.a && to.cueBeat == o.to.cueBeat && to.cueFixed == o.to.cueFixed &&
            ask.bars == o.ask.bars && ask.style == o.ask.style && ask.ratio == o.ask.ratio && abs(ask.keyFit - o.ask.keyFit) < 0.01 &&
            abs(ask.stretch - o.ask.stretch) < 0.004
    }

    /** How well the two songs' keys will go together during the blend, 0..1 (0.5: not known). */
    private fun keyFit(fd: Deck, td: Deck): Double {
        val a = fd.soundingKey ?: return 0.5
        // The new song will play at the old one's tempo: without key lock that moves its key too.
        val k = td.key ?: return 0.5
        val rate = if (td.keyLock) shiftFor(fd, td).toDouble() else {
            var r = fd.localBpm * (1 + fd.pitch) / td.bpm
            while (r > 1.5) r /= 2
            while (r < 0.67) r *= 2
            MusicalKey.semitonesForSpeed(r)
        }
        val shift = MusicalKey.wholeSemitones(rate, 0.35) ?: return 0.35
        val trust = minOf(fd.analysis?.keyConfidence ?: 0f, td.analysis?.keyConfidence ?: 0f).coerceIn(0f, 1f)
        return 0.5 + (blendFit(a, k.transpose(shift)) - 0.5) * minOf(1.0, 0.3 + trust * 1.4)
    }

    /** Gets the blend ready, at the place [planned] (made for the decks as they are now), or going by the bars alone. */
    private fun begin(planned: MixPlan?) {
        val (f, t) = pick() ?: return say("Start a song first: press ▶ on deck A or B", -1)
        val fd = deck(f); val td = deck(t)
        if (!td.loaded) return say("Load the next song first: tap NEXT", t)
        runs++; refused = Double.NaN
        stopGlide()
        restoreDry()
        from = f; to = t
        val bothLive = live(t)
        val best = if (bothLive) null else planned
        cut = !bothLive && (best?.cut ?: (stretch(fd, td) > MixPlanner.TOO_FAR))
        plan = null; inBeat = if (bothLive || td.bpm <= 0) Double.NaN else entry(td, td.analysis!!); inBy = best?.inBy ?: 1.0
        cueThen = td.cuePoint; beatsThen = td.analysis
        cfBefore = mixer.crossfader; toTitle = td.title
        lowFromBefore = fd.eqLow; midFromBefore = fd.eqMid; highFromBefore = fd.eqHigh; filterFromBefore = fd.filter
        lowToBefore = td.eqLow; midToBefore = td.eqMid; highToBefore = td.eqHigh; trimToBefore = td.trimDb
        pitchToBefore = td.pitch; keyToBefore = td.keyShift
        if (!bothLive) {
            if (td.previewing) td.cueUp()
            td.pendingStart = false
            if (cut) td.pitch = 0.0 else if (fd.bpm > 0 && td.bpm > 0) td.syncTo(fd)
            // Its key fits the old song's for as long as they play together. An echo out hardly has them
            // meet: there it plays in its own key, whatever it was loaded with to fit.
            if (td.keyLock) td.keyShift = if (cut && !td.keyPicked) 0 else shiftFor(fd, td)
            td.volume = 1f; td.filter = 0f; td.fx.on = false
            // Bass held back, mids and highs a little low: they open up as it comes in.
            td.eqLow = if (cut) 0f else -1f; td.eqMid = if (cut) 0f else IN_MID; td.eqHigh = if (cut) 0f else IN_HIGH
            td.trimDb = matchedTrim(fd, td)
            if (td.loopOn) td.loopToggle()
            // On the outgoing deck's half (or the centre): all the way to its end. That's silent,
            // as both curves keep a deck at full volume on its own half.
            if (mixer.crossfader * end(f) > -0.05f) mixer.crossfader = end(f)
        }
        trimToSet = td.trimDb; pitchToSet = td.pitch; keyToSet = td.keyShift
        xStart = mixer.crossfader; xEnd = end(t)
        ctls.forEach { it.owned = false }
        listOf(xf, volFrom, volTo, lowFrom, lowTo, midTo, highTo).forEach { it.own() }
        fromPcm = fd.pcm; toPcm = td.pcm
        swapped = false; echoOn = false; dryCut = false; glideChecked = false; glideAtFinish = false
        done = 0.0; lastFrames = 0; runBars = 0; tail = 0.0

        if (fd.bpm <= 0 || td.bpm <= 0) {
            timed(NO_BEAT_FADE, bothLive)
            return say("No beat to follow: fading over 10 seconds")
        }
        val fb = fd.counted // (in a loop, the bars go on as someone counts them)
        val beatsLeft = if (fd.loopOn) ENDLESS else fd.beatsLeft // (it goes round until MIX stops it)
        if (best != null) {
            plan = best; inBeat = best.inBeat
            if (cut) { cutAt(best.outBeat); return say(startsIn()) }
            length = best.beats
            kind = if (best.style == Style.QUICK) Kind.BEATS else Kind.BARS
            if (kind == Kind.BARS) runBars = (length / 4).toInt()
            shapeFor(best.style)
            arm(best.outBeat)
            return say(startsIn())
        }
        val bar = if (bothLive) fb else 4 * floor(fb / 4) + 4
        if (cut) {
            val at = if (bar - fb > MixPlanner.CUT_LEAD) bar else bar + 4
            if (at - fb <= beatsLeft) {
                length = 0.0; tail = 0.0 // the old song's phrase ends where the new one starts
                cutAt((if (fd.loopOn) null else phraseStart(fd, fb, at, beatsLeft)) ?: at)
                return say(startsIn())
            }
            cut = false
            timed((secondsLeft(f) - 0.2).coerceIn(0.5, 3.0), false)
            return say("Short mix: ${fd.title} is ending")
        }
        if (style == Style.QUICK && beatsLeft - (bar - fb) - END_MARGIN >= QUICK_BEATS) {
            kind = Kind.BEATS; length = QUICK_BEATS
            shapeFor(Style.QUICK)
            if (bothLive) { run(0.0); return say(mixingInto()) }
            arm(bar)
            return say(startsIn())
        }
        // The blend ends a moment before the old song does, so MIX (not the song's end) stops it.
        val rb = minOf(bars, floor((beatsLeft - (bar - fb) - END_MARGIN) / 4).toInt())
        if (style != Style.QUICK && rb >= 2) {
            kind = Kind.BARS; runBars = rb; length = 4.0 * rb
            shapeFor(plainStyle)
            if (bothLive) { run(0.0); return say(mixingInto()) }
            val start = if (fd.loopOn) null else phraseStart(fd, fb, bar, beatsLeft)
            arm(start ?: bar)
            return say(startsIn())
        }
        // Not enough left for 2 bars (or 4 beats): start on the next beat and blend over the beats that are left.
        val n = floor(beatsLeft).toInt()
        val short = if (n >= 1) "Short mix: $n beat${if (n == 1) "" else "s"} left in ${fd.title}"
            else "Short mix: ${fd.title} is ending"
        if (beatsLeft < 2) { timed(1.0, bothLive); return say(short) }
        val beat = if (bothLive) fb else floor(fb) + 1
        kind = Kind.BEATS
        length = maxOf(2.0, floor(beatsLeft - (beat - fb) - END_MARGIN))
        shapeFor(Style.SMOOTH)
        if (bothLive) run(0.0) else arm(beat)
        say(short)
    }

    /**
     * The trim that brings [td] in at the loudness [fd] plays at: its measured loudness after
     * auto gain and trim, and its volume fader (MIX puts the new deck's fader up).
     */
    private fun matchedTrim(fd: Deck, td: Deck): Double {
        val fader = if (fd.volume >= 0.3f) 40 * log10(fd.volume.toDouble()) else 0.0
        val out = fd.loudnessDb + fd.autoGainDb + fd.trimDb + fader
        val trim = (out - (td.loudnessDb + td.autoGainDb)).coerceIn(-9.0, 6.0)
        return Math.round(trim * 10) / 10.0
    }

    /**
     * Where on [fd]'s beat grid the new song should start so the old song's phrase (32 beats for a
     * blend of 8 bars or more, else 16, counted from its first downbeat) ends as the blend does (as
     * the echo starts, for an echo out): the first such bar line from [bar] on, at most 3 bars
     * later, with enough song left. Null when there isn't one (MIX then starts on the next bar).
     */
    private fun phraseStart(fd: Deck, fb: Double, bar: Double, beatsLeft: Double): Double? {
        val a = fd.analysis ?: return null
        if (a.bpm <= 0) return null
        val anchor = a.beatAt(a.startCueSec()).roundToLong()
        val endAt = (length - tail).roundToLong()
        val phrases = if (length >= 32) listOf(32L, 16L) else listOf(16L)
        for (p in phrases) for (extra in 0..12 step 4) {
            val s = bar + extra
            if (s - fb + length + END_MARGIN > beatsLeft) break
            if (Math.floorMod(s.roundToLong() + endAt - anchor, p) == 0L) return s
        }
        return null
    }

    /** The old song leaves on an echo at its beat [beat], and the new one starts there. */
    private fun cutAt(beat: Double) {
        kind = Kind.BEATS; length = MixPlanner.CUT_LEAD + MixPlanner.CUT_TAIL
        shapeFor(Style.ECHO)
        arm(beat - MixPlanner.CUT_LEAD)
    }

    /** Sets the swap window and the echo tail for a blend of [length] in style [s]. */
    private fun shapeFor(s: Style) {
        runStyle = s
        tail = if (cut) MixPlanner.CUT_TAIL else if (s == Style.ECHO) minOf(4.0, length / 4) else 0.0
        val beat = if (kind == Kind.TIMED) 0.5 else 1.0 // a "beat" of a timed fade: half a second
        when (s) {
            // The old bass is gone before the echo goes on, a beat before its sound stops: the echoes carry no bass.
            Style.ECHO -> { swapWidth = minOf(2 * beat, (length - tail - 1) / 2); swapMid = length - tail - 1 - swapWidth / 2 }
            Style.QUICK -> { swapWidth = 2 * beat; swapMid = length / 2 }
            else -> { swapWidth = minOf(4 * beat, length / 2); swapMid = if (kind == Kind.BARS) MixPlan.swapAt(length, inBy) else length / 2 }
        }
    }

    private fun startsIn(): String {
        val n = beatsToStart()
        val why = plan?.why?.firstOrNull()?.let { ", $it" } ?: ""
        return "${deck(to).title} starts on deck ${name(to)} in $n beat${if (n == 1) "" else "s"}$why · tap MIX to cancel"
    }

    /** Takes the controls back from MIX (a second tap, or the user moved something). */
    private fun takeOver() {
        val unheard = state == State.ARMED || cut && !expectTo
        val text = when {
            unheard -> "MIX cancelled"
            kind == Kind.BARS -> "You've got it: MIX stopped at bar ${current()} of $runBars"
            kind == Kind.BEATS -> "You've got it: MIX stopped at beat ${current()} of ${length.toInt()}"
            else -> "You've got it: MIX stopped"
        }
        if (unheard) {
            // Nothing was heard yet: put back what MIX set up, wherever the user hasn't moved it since.
            val td = deck(to)
            if (live(from)) refused = target
            if (state == State.RUNNING) {
                // A cut's last beats before the new song: the old one gets its bass and its sound back.
                val fd = deck(from)
                release()
                if (fd.pcm === fromPcm) {
                    if (!lowFrom.moved) fd.eqLow = lowFromBefore
                    if (echoOn && fd.fx.on) fd.fx.on = false
                    if (echoOn) restoreFx(fd)
                    fd.dryLevel = 1f
                }
            }
            if (!xf.moved) mixer.crossfader = cfBefore
            if (td.pcm === toPcm) {
                if (!lowTo.moved) td.eqLow = lowToBefore
                if (!midTo.moved) td.eqMid = midToBefore
                if (!highTo.moved) td.eqHigh = highToBefore
                if (td.trimDb == trimToSet) td.trimDb = trimToBefore
                // (▶ on the new song called it off: it plays along now, at the tempo and in the key that fit. Before a cut they don't.)
                if (cut || !td.playing && !td.pendingStart) {
                    if (td.pitch == pitchToSet) td.pitch = pitchToBefore
                    if (td.keyShift == keyToSet && !td.keyPicked) td.keyShift = keyToBefore
                }
            }
        } else {
            release()
            if (dryCut) {
                // The old song's own sound was going: it stays gone (stopped), its sound back on once it's still.
                val fd = deck(from)
                if (fd.pcm === fromPcm && fd.playing) fd.pause()
                dryRestore = DRY_RESTORE_SEC
            }
        }
        stopGlide()
        // Both songs may well play on: they stay together until someone changes that too (or just did).
        mixer.beatLock.let { if (it.byMix) { if (tempoMoved()) it.release() else it.hold(it.deck) } }
        state = State.IDLE
        say(text)
    }

    /**
     * Mid-blend, a deck stopped, ended or changed while the crossfader and the other deck's
     * controls are still where MIX put them (nobody holds them). Old song gone: finish, so the new
     * one plays alone with its bass. New song gone: back to the old one as it was before MIX.
     * Returns true when it handled it; anything else is a take-over.
     */
    private fun deckLeft(): Boolean {
        if (state != State.RUNNING || xf.moved || cut && !expectTo) return false // (before a cut nothing has changed hands)
        val fd = deck(from); val td = deck(to)
        val fromGone = fd.pcm !== fromPcm || !fd.playing
        val toGone = td.pcm !== toPcm || (!td.playing && !td.pendingStart)
        val fromHeld = fd.pcm === fromPcm && live(from) && fromCtls.none { it.moved } && !fxMoved()
        val toHeld = td.pcm === toPcm && live(to) && !td.pendingStart && toCtls.none { it.moved }
        when {
            fromGone && toHeld -> finish(replaced = true)
            toGone && fromHeld -> {
                mixer.crossfader = xStart
                release()
                fd.eqLow = lowFromBefore; fd.eqMid = midFromBefore; fd.eqHigh = highFromBefore; fd.filter = filterFromBefore
                if (echoOn) { fd.fx.on = false; restoreFx(fd) }
                fd.dryLevel = 1f
                if (td.pcm === toPcm && !lowTo.moved) td.eqLow = lowToBefore
                stopGlide()
                mixer.beatLock.release()
                state = State.IDLE
                say("MIX stopped: $toTitle isn't playing", from)
            }
            else -> return false
        }
        return true
    }

    private fun arm(beat: Double) {
        aim(beat)
        state = State.ARMED; expectFrom = true; expectTo = false
    }

    /** The new song starts when the old one has got to [beat], as it's counted. */
    private fun aim(beat: Double) {
        val fd = deck(from)
        due = beat; lastCount = fd.counted; target = beat - (lastCount - fd.beatPosition())
    }

    /**
     * While MIX waits: how many beats ago the old song [fd], which had time for [went] beats since the last look,
     * got to where the new one starts; null when it hasn't yet. If someone jumps, holds the record or lets go of a
     * loop meanwhile, the new song comes in on a bar line all the same.
     */
    private fun arrived(fd: Deck, went: Double): Double? {
        val now = fd.counted
        val by = now - lastCount; lastCount = now
        if (fd.scratching || abs(by - went) > went * 0.1 + 0.05) {
            // At the same place if that's just ahead, or else on the next bar (or beat, when there's only time for that).
            val lead = if (cut) MixPlanner.CUT_LEAD else 0.0
            val next = if (cut || kind == Kind.BARS || runStyle == Style.QUICK) 4 * floor((now + lead) / 4) + 4 - lead else floor(now) + 1
            aim(if (!fd.loopOn && target > now && target <= now + PRESS_WAIT && (target - next) % 4 == 0.0) target else next)
            // The song ends before that: on its next beat then. (If it ends before that, too, or for a cut, when it does.)
            if (!cut && !fd.loopOn && due - now > fd.beatsLeft - END_MARGIN) aim(floor(now) + 1)
            if (plan?.let { abs(it.outBeat - lead - target) > 0.01 } == true) plan = null // (it isn't at the planned place any more)
            return null
        }
        if (now < due) return null
        // On the beat that's heard: a loop that isn't whole beats long moves it.
        val past = now - due; val beat = fd.beatPosition() - past
        return past + (beat - Math.round(beat))
    }

    /** A fade timed in seconds, starting now (no beat to follow, or under 2 beats left). */
    private fun timed(seconds: Double, bothLive: Boolean) {
        kind = Kind.TIMED; length = seconds
        shapeFor(Style.SMOOTH)
        if (!bothLive) deck(to).startAt(deck(to).cuePoint)
        run(0.0)
    }

    /** The blend starts [already] units in: the curves start from where everything is now. */
    private fun run(already: Double, started: Boolean = false) {
        done = already
        state = State.RUNNING; expectFrom = true; expectTo = !cut
        val fd = deck(from); val td = deck(to)
        val g = mixer.crossfaderGains()
        gOut0 = if (from == 0) g.first else g.second
        gIn0 = if (to == 0) g.first else g.second
        outLow0 = fd.eqLow; outMid0 = fd.eqMid; outHigh0 = fd.eqHigh; outFilter0 = fd.filter
        inLow0 = td.eqLow; inMid0 = td.eqMid; inHigh0 = td.eqHigh
        midFrom.owned = false; highFrom.owned = false; filterFrom.owned = false
        when (runStyle) {
            Style.FILTER -> filterFrom.own()
            Style.ECHO -> {}
            else -> { midFrom.own(); highFrom.own() }
        }
        fxType = fd.fx.type; fxAmount = fd.fx.amount; fxBeats = fd.fx.beats
        want[from] = gOut0; want[to] = gIn0
        if (byBeat) mixer.beatLock.hold(to, byMix = true, atOnce = started)
        tempoSet()
    }

    /** The two songs run on the same beat, and MIX sees to their tempos. */
    private val byBeat get() = kind != Kind.TIMED && !cut

    private fun tempoSet() { pitchFrom = deck(from).pitch; pitchTo = deck(to).pitch }

    /** Someone else moved one of the tempos while MIX sees to them. */
    private fun tempoMoved() = state == State.RUNNING && byBeat && (abs(deck(from).pitch - pitchFrom) > 1e-9 || abs(deck(to).pitch - pitchTo) > 1e-9)

    /** SYNC was pressed on deck [i] while MIX blends the two: it carries on from there. False when MIX isn't at it. */
    internal fun synced(i: Int): Boolean {
        if (state != State.RUNNING || !byBeat) return false
        mixer.beatLock.hold(i, byMix = true, atOnce = true)
        if (glideChecked) { stopGlide(); planGlide(deck(to), deck(from)) }
        tempoSet()
        return true
    }

    /** Called by [Mixer.render] before each block of [frames] frames, under the lock. */
    internal fun step(frames: Int) {
        val elapsedSec = lastFrames.toDouble() / mixer.sampleRate
        lastFrames = frames
        if (state != State.RUNNING) for (k in 0..1) if (handWeight[k] > 0f) handWeight[k] = maxOf(0f, handWeight[k] - (elapsedSec / handSec[k]).toFloat())
        if (dryRestore >= 0) {
            dryRestore -= elapsedSec
            val fd = deck(from)
            if (dryRestore < 0 || fd.playing) { fd.dryLevel = 1f; dryRestore = -1.0 }
        }
        if (state == State.IDLE) { stepGlide(elapsedSec); return }
        val fd = deck(from)
        // The old song ran out during the blend: that's the end of the mix, not a take-over. And if it does while MIX
        // waits (someone skipped to its last beats, or let it out of a loop there), the new one starts at once.
        val p = fd.pcm
        if (p != null && p === fromPcm && expectFrom && !fd.playing && fd.position >= p.frames && (state == State.RUNNING || !deck(to).playing && deck(to).pcm === toPcm)) {
            if (state == State.ARMED) start(0.0)
            if (!expectTo) { done = maxOf(done, length - tail); enter() } // (from its first beat: there's nothing left to wait for)
            if (!echoOn) { finish(); stepGlide(elapsedSec); return }
            ringOut(fd) // its echo sounds by now, and goes on as planned
        }
        if (tookOver()) { if (!deckLeft()) takeOver(); stepGlide(elapsedSec); return }
        when (state) {
            State.ARMED -> { recue(deck(to)); arrived(fd, elapsedSec * fd.effectiveBpm / 60)?.let { start(it) } }
            State.RUNNING -> {
                done += if (kind == Kind.TIMED) elapsedSec else elapsedSec * fd.effectiveBpm / 60 * hurry(fd)
                // Within this block: a moment early, so its first beat is whole and on time.
                if (!expectTo && done + frames * fd.effectiveBpm / 60 / mixer.sampleRate >= length - tail) enter()
                shape()
                if (state == State.RUNNING && progress >= 1.0) finish()
            }
            State.IDLE -> {}
        }
        stepGlide(elapsedSec)
    }

    /**
     * How many times as fast as planned the blend has to go: the old song [fd] can have less left than that takes, once
     * someone skips ahead in it or lets it out of a loop near its end. (Of an echo out it only has to be there for the first part.)
     */
    private fun hurry(fd: Deck): Double {
        if (!byBeat || fd.loopOn || !fd.playing) return 1.0
        val need = (if (tail > 0) length - tail + 0.25 else length) - done
        return (need / (fd.beatsLeft - END_MARGIN).coerceAtLeast(0.1)).coerceAtLeast(1.0)
    }

    /** Where the new song comes in (and what's drawn of that), if its cue or its beats have been changed since MIX was pressed. */
    private fun recue(td: Deck) {
        if (inBeat.isNaN() || td.cuePoint == cueThen && td.analysis === beatsThen) return
        cueThen = td.cuePoint; beatsThen = td.analysis
        inBeat = if (td.bpm > 0) entry(td, td.analysis!!) else Double.NaN
        plan = if (inBeat.isNaN()) null else plan?.copy(inBeat = inBeat)
    }

    /** A cut's new song starts: as far from its first beat as the old one is from the place it leaves. */
    private fun enter() {
        val td = deck(to)
        recue(td)
        val late = (done - (length - tail)) * (if (td.bpm > 0 && deck(from).bpm > 0) td.effectiveBpm / deck(from).effectiveBpm else 1.0)
        td.startAt(if (inBeat.isNaN()) td.cuePoint else td.frameAtBeat(inBeat + late))
        expectTo = true
    }

    /** Starts the new song [offset] beats past the beat it comes in at, as [from] is that far past the start line. */
    private fun start(offset: Double) {
        val fd = deck(from); val td = deck(to)
        if (cut) { run(offset); return say(mixingInto()) }
        recue(td)
        var late = offset
        if (fd.bpm > 0 && td.bpm > 0) {
            td.syncTo(fd, if (inBeat.isNaN()) td.cuePoint else td.frameAtBeat(inBeat)) // tempo only: it's stopped
            late *= beatsPer(td.pace / fd.pace)
        }
        td.startAt(if (inBeat.isNaN()) td.cuePoint else td.frameAtBeat(inBeat + late))
        run(offset, started = true)
        say(mixingInto())
    }

    private fun mixingInto(): String {
        val title = deck(to).title
        val how = when {
            cut -> "Echo out into $title"
            runStyle == Style.QUICK -> "Quick mix into $title"
            kind != Kind.BARS -> "Mixing into $title"
            runStyle == Style.ECHO -> "Mixing into $title over $runBars bars with an echo out"
            runStyle == Style.FILTER -> "Mixing into $title over $runBars bars with a filter sweep"
            else -> "Mixing into $title over $runBars bars"
        }
        return "$how · touch the crossfader to take over"
    }

    /** Puts every control MIX moves where the blend is now ([done] of [length]). */
    private fun shape() {
        val fd = deck(from); val td = deck(to)
        val len = length
        val u = done.coerceIn(0.0, len)
        val p = u / len
        val dryAt = len - tail
        // How far the old song has gone out and the new one has come in, 0..1 (an S-curve in time).
        val eOut: Double; val eIn: Double
        when {
            cut -> { eIn = 1.0; eOut = ease((u - dryAt) / tail) } // (it hasn't started before)
            runStyle == Style.FILTER -> { eIn = ease(p / 0.55); eOut = ease((p - 0.6) / 0.4) }
            runStyle == Style.ECHO -> {
                // Under the old song (to -3 dB) until the last two beats before its sound stops, then all the way.
                val pre = dryAt - minOf(2.0, dryAt / 2)
                eIn = if (u < pre) 0.5 * ease(u / pre) else 0.5 + 0.5 * ease((u - pre) / (dryAt - pre))
                eOut = ease((u - dryAt) / tail)
            }
            else -> { eIn = ease(p / inBy); eOut = ease(p) }
        }
        // Equal power: as one goes down the other comes up, so the loudness holds.
        val gOut = (gOut0 * cos(eOut * PI / 2)).toFloat().coerceIn(0f, 1f)
        val gIn = (gIn0 + (1 - gIn0) * sin(eIn * PI / 2)).toFloat().coerceIn(0f, 1f)
        want[from] = gOut; want[to] = gIn
        xf.put(if (p >= 1) xEnd else xStart + (xEnd - xStart) * ease(p).toFloat())
        val user = mixer.crossfaderGains()
        handOffset[0] = want[0] - user.first; handOffset[1] = want[1] - user.second; handWeight.fill(1f)

        // The basses swap over [swapWidth] around [swapMid], equal power, so they're never both full.
        val w = ease((u - (swapMid - swapWidth / 2)) / swapWidth)
        lowFrom.put(if (w >= 1) -1f else gainToKnob(knobToGain(outLow0) * cos(w * PI / 2)))
        lowTo.put(if (w >= 1) 0f else gainToKnob(maxOf(knobToGain(inLow0), sin(w * PI / 2))))
        if (!swapped && w >= 1) { swapped = true; if (!cut) say("Bass swapped") }

        // The new song's mids and highs open up in the first half (by the echo for an echo out).
        val opens = if (runStyle == Style.ECHO) ease(u / dryAt) else ease((p / inBy - 0.1) / 0.45)
        midTo.put(if (opens >= 1) 0f else (inMid0 * (1 - opens)).toFloat())
        highTo.put(if (opens >= 1) 0f else (inHigh0 * (1 - opens)).toFloat())
        when (runStyle) {
            Style.FILTER -> {
                // The old song thins out through a rising high-pass, once its bass is out (the filter's
                // resonance would lift the bass as it went by).
                val sweep = ease((p - 0.55) / 0.45)
                filterFrom.put((outFilter0 + (maxOf(outFilter0, FILTER_END) - outFilter0) * sweep).toFloat())
            }
            Style.ECHO -> echoOut(fd, u, dryAt)
            else -> {
                // The old song's mids and highs ease down a little in the second half.
                val down = ease((p - 0.5) / 0.5)
                midFrom.put((outMid0 + ((outMid0 + OUT_MID).coerceAtLeast(-1f) - outMid0) * down).toFloat())
                highFrom.put((outHigh0 + ((outHigh0 + OUT_HIGH).coerceAtLeast(-1f) - outHigh0) * down).toFloat())
            }
        }
        // The tempo glide starts halfway (or waits for the end when the old deck can't follow it).
        if (!glideChecked && u >= len / 2) {
            glideChecked = true
            if (mixer.beatLock.byMix) td.keepNudge()
            planGlide(td, fd)
            // From here the new song leads and the old one is kept on its beat.
            if (mixer.beatLock.byMix && !glideAtFinish) mixer.beatLock.hold(from, byMix = true)
            tempoSet()
        }
    }

    /**
     * [Style.ECHO]: a beat before [dryAt] the old deck's echo goes on (3/4 beat, long feedback);
     * at [dryAt] its own sound fades out over a quarter beat, leaving the echoes, and the deck stops.
     */
    private fun echoOut(fd: Deck, u: Double, dryAt: Double) {
        if (!echoOn && u >= dryAt - 1) {
            echoOn = true
            fd.fx.type = FxType.ECHO; fd.fx.beats = 0.75; fd.fx.amount = 0.6f; fd.fx.on = true
        }
        // Gone within a quarter beat; for a cut, just before the new song's first beat.
        val going = if (cut) (u - dryAt + 0.125) / 0.125 else (u - dryAt) / 0.25
        if (going >= 0) {
            dryCut = true
            val dry = 1 - ease(going)
            fd.dryLevel = dry.toFloat()
            if (dry <= 0 && fd.playing) { fd.pause(); ringOut(fd) }
        }
    }

    /** The old song [fd] is over, but for its echoes: no more input, they ring out. */
    private fun ringOut(fd: Deck) { fd.fx.on = false; fd.dryLevel = 0f; dryCut = true; expectFrom = false }

    private fun fxMoved() = echoOn && expectFrom && !deck(from).fx.on

    private fun restoreFx(fd: Deck) { fd.fx.type = fxType; fd.fx.amount = fxAmount; fd.fx.beats = fxBeats }

    /** MIX stops: the channel gains glide from MIX's last ones to the crossfader's own. The new song's does so soon once it plays [alone]. */
    private fun release(alone: Boolean = false) {
        handSec.fill(HAND_BACK_SEC); if (alone) handSec[to] = ALONE_SEC
        val user = mixer.crossfaderGains()
        handOffset[0] = want[0] - user.first; handOffset[1] = want[1] - user.second
        handWeight.fill(1f)
    }

    private fun restoreDry() {
        if (dryRestore >= 0) { deck(from).dryLevel = 1f; dryRestore = -1.0 }
    }

    /**
     * Halfway: plans the new deck's glide from the old song's tempo back to its own, at most 1% per
     * bar and over at least the second half. The old deck follows while the blend runs, when its
     * tempo range allows; otherwise the glide waits for the blend to end.
     */
    private fun planGlide(td: Deck, fd: Deck) {
        if (kind == Kind.TIMED || td.bpm <= 0 || fd.bpm <= 0 || abs(td.pitch) < 0.0005 || !td.playing) return
        val k0 = td.effectiveBpm / fd.effectiveBpm
        val k = listOf(0.5, 1.0, 2.0).minByOrNull { abs(k0 / it - 1) }!!
        val inTime = mixer.beatLock.deck == to || abs(k0 / k - 1) < 0.002
        val secondHalf = (length - done) * 60 / fd.effectiveBpm
        val p0 = td.pitch
        glideSec = maxOf(secondHalf, abs(p0) / MAX_GLIDE_PER_BAR * 4 * 60 / td.bpm)
        glideDeck = to; glidePcm = td.pcm; glideP0 = p0; glideT = 0.0; glidePitchSet = td.pitch
        // The old deck's tempo when the blend ends, if it follows.
        val pEnd = p0 * (1 - ease(secondHalf / glideSec))
        followBase = (1 + fd.pitch) / (1 + p0)
        val needed = followBase * (1 + pEnd) - 1
        glideFollow = inTime && abs(needed) <= fd.pitchRange
        glideAtFinish = !glideFollow
        if (glideAtFinish) glideDeck = -1
    }

    private fun stepGlide(sec: Double) {
        if (glideDeck < 0) return
        val d = deck(glideDeck)
        // (Once another song plays along with it, it stays at the tempo it has.)
        val along = state == State.IDLE && live(1 - glideDeck)
        if (d.pcm !== glidePcm || !d.playing || abs(d.pitch - glidePitchSet) > 1e-9 || along) { stopGlide(); return }
        glideT += sec
        val s = ease(glideT / glideSec)
        d.pitch = if (s >= 1) 0.0 else glideP0 * (1 - s)
        glidePitchSet = d.pitch
        if (glideFollow && state == State.RUNNING && glideDeck == to) {
            deck(from).pitch = followBase * (1 + d.pitch) - 1
        }
        if (state == State.RUNNING) tempoSet()
        if (s >= 1) glideDeck = -1
    }

    private fun stopGlide() { glideDeck = -1; glideFollow = false }

    /**
     * How much deck [k]'s tempo will be changed once MIX is through with it: a song that came in at
     * the old one's tempo goes back to its own. Any other deck stays as it is.
     */
    internal fun changeToCome(k: Int): Double =
        if (glideDeck == k || glideAtFinish && state == State.RUNNING && k == to) 0.0 else deck(k).pitch

    /**
     * How much deck [k]'s tempo will be changed when its song makes way for the next one, for finding
     * that: as [changeToCome], but a song that MIX is only just bringing in will be at its own tempo by then, too.
     */
    fun changeAhead(k: Int): Double = if (state != State.IDLE && k == to && byBeat) 0.0 else changeToCome(k)

    /**
     * ▶ on deck [i], which stands ready at the tempo the other song is still on its way back to after
     * a MIX ([changeToCome]): that song stays at the tempo it has now, and [i] joins it there.
     */
    internal fun joins(i: Int) {
        val d = deck(i); val o = deck(1 - i)
        if (state != State.IDLE || glideDeck != 1 - i || d.bpm <= 0 || o.bpm <= 0) return
        val r = d.pace / (o.pace / (1 + o.pitch))
        if (listOf(0.5, 1.0, 2.0).none { abs(r / it - 1) < (if (d.moves || o.moves) 0.03 else 0.005) }) return
        stopGlide(); d.syncTo(o)
    }

    /** The blend is done: the new song plays alone and the old deck is stopped on a clean channel. */
    private fun finish(replaced: Boolean = false) {
        val fd = deck(from); val td = deck(to)
        // From MIX's last gains (all the new song at the end of a full blend) to the crossfader's.
        mixer.crossfader = xEnd
        release(alone = true)
        td.eqLow = 0f; td.eqMid = 0f; td.eqHigh = 0f
        fd.pause()
        fd.eqHigh = 0f; fd.eqMid = 0f; fd.eqLow = 0f; fd.filter = 0f; fd.trimDb = 0.0; fd.fx.on = false
        if (echoOn) restoreFx(fd)
        fd.dryLevel = 1f
        if (fd.loopOn) fd.loopToggle()
        glideFollow = false
        // (It can be over before the way back to the new song's own tempo was planned. When another song was
        // [replaced] into the old deck it stays as it is: that one may have been synced to it already.)
        if (!replaced && !cut && fd.bpm > 0 && glideDeck != to) glideAtFinish = true
        if (glideAtFinish && td.playing && td.bpm > 0 && abs(td.pitch) >= 0.0005) {
            glideDeck = to; glidePcm = td.pcm; glideP0 = td.pitch; glideT = 0.0; glidePitchSet = td.pitch
            glideSec = abs(td.pitch) / MAX_GLIDE_PER_BAR * 4 * 60 / td.bpm
        }
        glideAtFinish = false
        mixer.beatLock.release()
        state = State.IDLE
        say("Now playing ${td.title} · tap NEXT for what fits after it", withUpNext = "Now playing ${td.title}")
    }

    /** Something other than MIX changed what MIX controls. */
    private fun tookOver(): Boolean {
        val fd = deck(from); val td = deck(to)
        return !fd.loaded || !td.loaded || fd.pcm !== fromPcm || td.pcm !== toPcm ||
            ctls.any { it.moved } || fxMoved() ||
            fd.playing != expectFrom || td.playing != expectTo || td.pendingStart ||
            fd.previewing || td.previewing || tempoMoved()
    }

    private fun say(text: String, deck: Int = to, withUpNext: String = text) {
        lastMessage = Message(text, deck, messageSeq + 1, withUpNext)
    }

    private fun name(i: Int) = if (i == 0) "A" else "B"

    companion object {
        val LENGTHS = listOf(4, 8, 16, 32)
        val STYLES = Style.values().toList()
        const val NO_BEAT_FADE = 10.0
        /** [Style.QUICK]'s length in beats. */
        const val QUICK_BEATS = 4.0
        /** After a tap on MIX, the new song starts within this many beats. */
        const val PRESS_WAIT = 16.0
        /** A blend that was called off is done this many beats later in the song, or if it's too long for that, this many. */
        private val LATER = listOf(32.0, 16.0)
        /** Something may change while it looks for the best place: it looks again, so many times at most. */
        private const val LOOKS = 3
        /** Beats of the old song left over when a blend that's as long as the song allows ends. */
        private const val END_MARGIN = 0.25
        /** Beats left of a song in a loop. */
        private const val ENDLESS = 1e6
        /** Seconds over which the channel gains glide back to the crossfader's own after MIX stops. */
        const val HAND_BACK_SEC = 1.5
        /** ... or once the old song is over, or stopped, before the new one is all in. */
        private const val ALONE_SEC = 0.2
        /** The fastest tempo glide: 1% per bar. */
        private const val MAX_GLIDE_PER_BAR = 0.01
        private const val DRY_RESTORE_SEC = 0.15
        // Where the new song's mids and highs start (-4 dB, -6 dB), and how far the old one's ease down.
        private const val IN_MID = -0.1f
        private const val IN_HIGH = -0.15f
        /** With key lock a tempo change counts for this much of itself: 17% is as far as 12% without. */
        private const val LOCKED_STRETCH = 0.7
        private const val OUT_MID = -0.1f
        private const val OUT_HIGH = -0.15f
        /** [Style.FILTER]: where the old song's high-pass ends (about 3 kHz). */
        private const val FILTER_END = 0.8f

        /** How well two songs in these keys sound on top of each other, 0..1, by their places on the Camelot wheel. */
        internal fun blendFit(a: MusicalKey, b: MusicalKey): Double {
            val d = Math.floorMod(a.camelotNumber - b.camelotNumber, 12).let { minOf(it, 12 - it) }
            return if (a.minor == b.minor) when (d) { 0 -> 1.0; 1 -> 0.85; 2 -> 0.4; 5 -> 0.15; else -> 0.1 }
            else when (d) { 0 -> 0.9; 1 -> 0.55; 3 -> 0.35; else -> 0.1 }
        }

        /** Smoothstep: 0 below 0, 1 above 1, an S-curve between (no sudden start or stop). */
        fun ease(x: Double): Double {
            val t = x.coerceIn(0.0, 1.0)
            return t * t * (3 - 2 * t)
        }

        /** An EQ knob (-1..+1) as a linear gain, the way [ThreeBandEq] hears it. */
        fun knobToGain(k: Float): Double = dbToGain(ThreeBandEq.knobToDb(k))

        /** The EQ knob position for a linear gain (0 → the kill at -1). */
        fun gainToKnob(g: Double): Float {
            if (g <= 0.0) return -1f
            val db = gainToDb(g)
            return (if (db >= 0) db / 6 else db / 40).toFloat().coerceIn(-1f, 1f)
        }
    }
}
