package com.mixdeck.engine

import kotlin.math.abs

/**
 * Auto DJ: keeps the music going by itself. While it's [on], it has the host put the best next song
 * on the free deck, waits for the right place in the playing song ([MixPlanner], with no hurry) and
 * lets [AutoMix] blend there; then the next one. The DJ can step in at any time: load another song
 * on the free deck, tap MIX to go now (or to call off a blend: then it's done later in the song),
 * stop the music, or grab the crossfader; Auto DJ carries on from whatever plays.
 *
 * While it's off it can still work out where the best place to MIX is ([advise]), for the console
 * to show.
 *
 * [tick] does the work, a few times a second on its own thread ([start]); it never holds
 * [Mixer.lock] for long. The host is called from that thread, and may answer from any.
 */
class AutoDj(private val mixer: Mixer, private val host: Host) {
    interface Host {
        /**
         * Put the best song to play after the one on deck [after] on deck [onto], downloading it if
         * it has to (null [after]: nothing plays, so any good song to start with). Asked again after
         * a while if none came. Returns false when nothing plays and there's nothing to start with.
         */
        fun findSong(onto: Int, after: Int?): Boolean

        /** A song is on its way to deck [deck] (being found, downloading or loading). */
        fun coming(deck: Int): Boolean

        /** Deck [deck]'s song hasn't been played yet. */
        fun fresh(deck: Int): Boolean

        /** Something to tell the DJ, about deck [deck] (-1: neither). */
        fun say(text: String, deck: Int)

        /** Auto DJ was switched off: a song it's still looking for isn't needed any more. */
        fun off() {}
    }

    /** Where Auto DJ's songs come from (the media module's AutoPicker, in both apps). */
    interface Songs {
        /** See [Host.findSong]. */
        fun find(onto: Int, after: Int?): Boolean

        /** What to start with when both decks are empty: kinds of music (a name and what it is). Quick: called when AUTO is tapped. */
        fun starts(): List<Pair<String, String>>

        /** The next first song is of kind [i] of [starts]. */
        fun startWith(i: Int)

        /** What the DJ should know when it's switched on (what it costs on mobile data), or null. */
        fun note(): String? = null

        /** Auto DJ was switched off. */
        fun stop()
    }

    /** What Auto DJ is doing. [PAUSED]: the DJ stopped the music, so it waits for the DJ. */
    enum class State { OFF, FINDING, WAITING, MIXING, PAUSED }

    @Volatile var state = State.OFF; private set
    val on: Boolean get() = state != State.OFF
    /** On, and the music is its business: not while it waits for the DJ, who stopped it. */
    val atWork: Boolean get() = state.let { it != State.OFF && it != State.PAUSED }

    /** The best place to go from deck [from]'s song to the new one waiting on the other deck, or null when that's not known. */
    @Volatile var plan: MixPlan? = null; private set
    @Volatile var from = 0; private set

    /** The last question about where to go, and its answer. */
    private var asked: AutoMix.Question? = null
    private var best: MixPlan? = null
    /** The song [findSong][Host.findSong] was last asked to follow (this: none), and when. */
    private var askedAbout: Any? = null
    private var askedAt = 0L
    /** The deck (and its song) that played last while Auto DJ was on. */
    private var lastDeck: Int? = null
    private var lastPcm: Pcm? = null
    private var told: Any? = null
    /** It said that it needs a first song. */
    private var toldFirst = false
    /** Looks in a row at a free deck with no song on its way. */
    private var free = 0
    /** How many blends MIX had begun when Auto DJ was switched on. */
    private var since = 0
    @Volatile private var thread: Thread? = null

    /** On: it carries on from what plays, or starts what's loaded, or finds a first song. */
    @Synchronized fun start() = start(ownThread = true)

    /** [ownThread] false: the caller calls [tick] (tests). */
    @Synchronized internal fun start(ownThread: Boolean) {
        if (on) return
        plan = null; asked = null; askedAbout = null; lastDeck = null; lastPcm = null; told = null; toldFirst = false; free = 0; since = mixer.autoMix.runs
        state = State.FINDING
        if (!ownThread) return
        // Known as [thread] before it runs: it stops as soon as it isn't the current one.
        val t = Thread({
            while (on && Thread.currentThread() === thread) {
                // (Out of memory for a moment, even saying so can fail.)
                try { tick(System.nanoTime() / 1_000_000) } catch (e: Throwable) { try { e.printStackTrace() } catch (_: Throwable) { } }
                try { Thread.sleep(TICK_MS) } catch (e: InterruptedException) { break }
            }
        }, "Auto DJ").apply { isDaemon = true }
        thread = t
        t.start()
    }

    /** Off: nothing more happens by itself. A blend that's running finishes; one it only got ready is called off. */
    @Synchronized fun stop() {
        if (!on) return
        state = State.OFF; plan = null; asked = null
        thread = null
        host.off()
        synchronized(mixer.lock) { mixer.autoMix.let { if (it.state == AutoMix.State.ARMED && it.byAuto) it.pressed() } }
    }

    /** Real seconds until the [plan]ned place, or null without one. */
    fun secondsToMix(): Double? {
        val p = plan ?: return null
        val d = mixer.decks[from]
        val bpm = d.effectiveBpm
        return if (bpm > 0) ((p.outBeat - d.beatPosition()) * 60 / bpm).coerceAtLeast(0.0) else null
    }

    private fun live(): List<Int> = synchronized(mixer.lock) {
        (0..1).filter { k -> mixer.decks[k].let { it.playing && !it.previewing || it.pendingStart } }
    }

    private fun waiting(k: Int) = mixer.decks[k].loaded && host.fresh(k)

    /** The answer to [q], worked out again when something about the songs changed or its place has gone by. */
    private fun answer(q: AutoMix.Question): MixPlan? {
        val old = asked; val p = best
        if (old != null && q.sameAs(old) && q.refused == old.refused && q.now >= old.now - 4 && (p == null || q.now <= p.outBeat - 1)) return p
        best = q.answer(); asked = q
        return best
    }

    /**
     * While Auto DJ is off: works out the best place to MIX the new song that waits, if one does.
     * It changes nothing but [plan]. Call it now and then, always on the same background thread.
     */
    fun advise() {
        if (on) return
        val live = live()
        val f = live.singleOrNull()?.takeIf { mixer.autoMix.state == AutoMix.State.IDLE && waiting(1 - it) }
        val q = f?.let { synchronized(mixer.lock) { mixer.autoMix.question(it, 1 - it, Double.MAX_VALUE, patient = true) } }
        val p = if (q == null) null else { if (f != from) asked = null; answer(q) }
        synchronized(this) { if (!on) { if (f != null) from = f; plan = p } }
    }

    /** One look at the decks; does whatever is next. [nowMs] is any steady clock. */
    fun tick(nowMs: Long) {
        if (!on) return
        if (mixer.autoMix.state != AutoMix.State.IDLE) return set(State.MIXING, null)
        val live = live()
        when (live.size) {
            0 -> silence(nowMs)
            1 -> keepGoing(live[0], nowMs)
            else -> set(State.WAITING, null) // someone is mixing by hand
        }
    }

    /** Nothing plays: start the song that's ready, or have one found. Unless the DJ stopped it. */
    private fun silence(nowMs: Long) {
        // Stopped, it stays stopped, whatever is loaded meanwhile: until something plays, or AUTO is tapped.
        if (state == State.PAUSED) return
        val d = mixer.decks
        val last = lastDeck
        if (last != null && d[last].pcm != null && d[last].pcm === lastPcm && left(last) > ENDED_SEC) {
            if (state != State.PAUSED) host.say("Auto DJ waits while the music is stopped: ▶ to go on", last)
            return set(State.PAUSED, null)
        }
        val order = if (last == 0 || last == null && mixer.crossfader > 0.05f) listOf(1, 0) else listOf(0, 1)
        // Just switched on, with a song stopped part way: that one goes on.
        val ready = order.firstOrNull { waiting(it) } ?: if (last == null) order.firstOrNull { d[it].loaded && left(it) > RESUME_SEC } else null
        if (ready == null) {
            set(State.FINDING, null)
            // A song the DJ picked is on its way, to either deck: that's the one to start with.
            val onto = if (last != null && d[last].loaded) 1 - last else order.first()
            if (host.coming(1 - onto)) return
            return find(onto, last?.takeIf { d[it].loaded }, nowMs)
        }
        val fresh = host.fresh(ready)
        synchronized(mixer.lock) {
            val x = d[ready]
            if (!on || x.playing || x.scratching || !x.loaded) return
            if (fresh) {
                // As it was recorded: a blend that never came may have set it to the last song's tempo and key.
                x.pitch = 0.0
                if (!x.keyPicked) x.keyShift = 0
                x.startAt(x.cuePoint)
            } else x.play()
            mixer.crossfader = if (ready == 0) -1f else 1f
        }
    }

    private fun left(k: Int) = mixer.decks[k].let { it.durationSec - it.positionSec }

    /** Deck [f] plays alone: get the next song ready on the other one, and go when the time comes. */
    private fun keepGoing(f: Int, nowMs: Long) {
        val t = 1 - f
        if (f != from) { from = f; asked = null }
        lastDeck = f; lastPcm = mixer.decks[f].pcm
        if (!waiting(t)) {
            set(State.FINDING, null)
            return find(t, f, nowMs)
        }
        val am = mixer.autoMix
        // The DJ picked another song for that deck and it's still on its way: hold on while there's time.
        val hold = host.coming(t) && am.secondsLeft(f) > am.mixSeconds(f) + SWAP_SEC
        // The DJ called this blend off: not there then, but later in the song.
        var no: Double? = null
        val q = synchronized(mixer.lock) {
            if (am.runs > since) no = am.refusedAt(f)
            am.question(f, t, Double.MAX_VALUE, patient = true, refused = no)
        }
        val p = q?.let { answer(it) }
        set(State.WAITING, p)
        when {
            // Called off, and there's no place later on: this song plays to its end, and the new one starts there.
            no != null && p == null -> if (news(am.runs)) host.say("Auto DJ: ${mixer.decks[t].title} starts when this song ends", t)
            // Nothing to plan by (no beat, or its parts aren't known): blend just before the song ends.
            // (In a loop there's no telling yet: that comes once the DJ leaves it.)
            q == null -> {
                if (!mixer.decks[f].loopOn && news(mixer.decks[t].pcm)) host.say("Auto DJ: next is ${mixer.decks[t].title}, when this song ends", t)
                if (!hold && am.secondsLeft(f) <= am.mixSeconds(f) + NO_PLAN_MARGIN) go(f, null)
            }
            p == null -> go(f, null) // too close to the end for a planned blend: MIX does what still fits
            else -> {
                if (news(if (no == null) mixer.decks[t].pcm else am.runs)) announce(p, t, later = no != null)
                if (!hold && p.outBeat - q.now <= LEAD_BEATS) go(f, p)
            }
        }
    }

    /** MIX, out of deck [f], unless the DJ has just switched Auto DJ off or started the other deck. */
    private fun go(f: Int, p: MixPlan?) = mixer.autoMix.follow(p) { on && live() == listOf(f) }

    /** The DJ hasn't been told about [what] yet. */
    private fun news(what: Any?): Boolean = (what != told).also { told = what }

    private fun announce(p: MixPlan, t: Int, later: Boolean) {
        val s = secondsToMix() ?: return
        if (s < 12) return // MIX's own message follows at once
        val why = p.why.firstOrNull()?.let { ", $it" } ?: ""
        host.say("Auto DJ: ${if (later) "later then," else "next is"} ${mixer.decks[t].title} in ${clock(s)}$why", t)
    }

    private fun find(onto: Int, after: Int?, nowMs: Long) {
        // A song that was on its way and never came (its download failed): the next one soon.
        if (host.coming(onto)) { free = 0; askedAt = nowMs - ASK_AGAIN_MS + FAILED_MS; return }
        // Two looks: between a download and its loading there's a moment when nothing seems to be coming.
        if (++free < 2) return
        // Asked once for each song that plays; again after a while if nothing came of it.
        val about = after?.let { mixer.decks[it].pcm } ?: this
        if (about === askedAbout && nowMs - askedAt < ASK_AGAIN_MS) return
        askedAt = nowMs; askedAbout = about
        if (!host.findSong(onto, after) && !toldFirst) { toldFirst = true; host.say("Auto DJ needs a first song: load one and it takes over from there", -1) }
    }

    private fun set(s: State, p: MixPlan?) {
        if (s != State.FINDING) free = 0
        synchronized(this) { if (on) { state = s; plan = p } }
    }

    companion object {
        /** "1:05" */
        fun clock(sec: Double): String { val s = Math.round(abs(sec)).toInt(); return "%d:%02d".format(s / 60, s % 60) }

        private const val TICK_MS = 150L
        /** MIX takes over this many beats ahead, so its countdown shows. */
        private const val LEAD_BEATS = 8.0
        private const val NO_PLAN_MARGIN = 3.0
        /** A song this close to its end has ended (nobody stopped it). */
        private const val ENDED_SEC = 0.1
        private const val RESUME_SEC = 20.0
        /** Another song on its way is waited for until this long before the blend has to start. */
        private const val SWAP_SEC = 20.0
        /** If no song came, the host is asked again after this long … */
        private const val ASK_AGAIN_MS = 15_000L
        /** … or after this, when one was on its way. */
        private const val FAILED_MS = 1_500L
    }
}
