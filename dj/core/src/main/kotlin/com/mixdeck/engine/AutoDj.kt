package com.mixdeck.engine

import kotlin.math.abs

/**
 * Auto DJ: keeps the music going by itself. While it's [on], it has the host put the best next song
 * on the free deck, waits for the right place in the playing song ([MixPlanner], with no hurry) and
 * lets [AutoMix] blend there; then the next one. The DJ can step in at any time: load another song
 * on the free deck, tap MIX to go now, or grab the crossfader; Auto DJ carries on from whatever plays.
 *
 * [tick] does the work, a few times a second on its own thread ([start]); it never holds
 * [Mixer.lock] for long. The host's answers may come from any thread.
 */
class AutoDj(private val mixer: Mixer, private val host: Host) {
    interface Host {
        /**
         * Put the best song to play after the one on deck [after] on deck [onto], downloading it if
         * it has to (null [after]: nothing plays, so any good song to start with). Asked again after
         * a while if none came. Returns false when there's nothing to choose from.
         */
        fun findSong(onto: Int, after: Int?): Boolean

        /** A song is on its way to deck [deck] (being found, downloading or loading). */
        fun coming(deck: Int): Boolean

        /** Deck [deck]'s song hasn't been played yet. */
        fun fresh(deck: Int): Boolean

        /** Something to tell the DJ, about deck [deck] (-1: neither). */
        fun say(text: String, deck: Int)
    }

    /** What Auto DJ is doing. */
    enum class State { OFF, FINDING, WAITING, MIXING }

    @Volatile var state = State.OFF; private set
    val on: Boolean get() = state != State.OFF

    /** Where the next blend starts, once it's planned. */
    @Volatile var plan: MixPlan? = null; private set
    /** The deck the next blend leaves. */
    @Volatile var from = 0; private set

    private var asked: AutoMix.Question? = null
    private var askedAt = Long.MIN_VALUE / 2
    /** The song [findSong][Host.findSong] was last asked to follow (this: none). */
    private var askedAbout: Any? = null
    private var lastFrom: Int? = null
    private var told: Any? = null
    private var thread: Thread? = null

    /** Switches Auto DJ on (it starts by itself with what's playing or loaded) or off (the music plays on). */
    @Synchronized fun toggle() { if (on) stop() else start() }

    @Synchronized fun start() {
        if (on) return
        state = State.FINDING; plan = null; asked = null; askedAt = Long.MIN_VALUE / 2; askedAbout = null; told = null
        thread = Thread({
            while (on && Thread.currentThread() === thread) {
                try { tick(System.nanoTime() / 1_000_000) } catch (e: Exception) { e.printStackTrace() }
                try { Thread.sleep(TICK_MS) } catch (e: InterruptedException) { break }
            }
        }, "Auto DJ").apply { isDaemon = true; start() }
    }

    /** Off: nothing more happens by itself. A blend that's running finishes; one that's only waiting to start is called off. */
    @Synchronized fun stop() {
        if (!on) return
        state = State.OFF; plan = null; asked = null
        thread = null
        synchronized(mixer.lock) { mixer.autoMix.let { if (it.state == AutoMix.State.ARMED && it.plan != null) it.pressed() } }
    }

    /** Real seconds until the next blend starts, or null when it isn't planned yet (or no beat to count by). */
    fun secondsToMix(): Double? {
        val p = plan ?: return null
        val d = mixer.decks[from]
        val bpm = d.effectiveBpm
        return if (bpm > 0) ((p.outBeat - d.beatPosition()) * 60 / bpm).coerceAtLeast(0.0) else null
    }

    /** One look at the decks; does whatever is next. [nowMs] is any steady clock. */
    fun tick(nowMs: Long) {
        if (!on) return
        val am = mixer.autoMix
        if (am.state != AutoMix.State.IDLE) { set(State.MIXING, null); lastFrom = am.from; return }
        val live = synchronized(mixer.lock) { (0..1).filter { k -> mixer.decks[k].let { it.playing && !it.previewing } || mixer.decks[k].pendingStart } }
        when (live.size) {
            2 -> set(State.WAITING, null) // someone is mixing by hand
            1 -> keepGoing(live[0], nowMs)
            else -> startUp(nowMs)
        }
    }

    /** Nothing plays: start the song that's ready, or have one found. */
    private fun startUp(nowMs: Long) {
        set(State.FINDING, null)
        // A song that waits, on the deck that didn't play last if both have one.
        val order = if (lastFrom == 0) listOf(1, 0) else listOf(0, 1)
        val ready = order.firstOrNull { mixer.decks[it].loaded && host.fresh(it) }
        if (ready != null) {
            synchronized(mixer.lock) {
                val d = mixer.decks[ready]
                if (d.loaded && !d.playing) {
                    if (!d.scratching) d.startAt(d.cuePoint)
                    mixer.crossfader = if (ready == 0) -1f else 1f
                }
            }
            return
        }
        find(order.first(), null, nowMs)
    }

    /** Deck [f] plays alone: get the next song ready on the other one, and go when the time comes. */
    private fun keepGoing(f: Int, nowMs: Long) {
        val t = 1 - f
        from = f; lastFrom = f
        if (!mixer.decks[t].loaded || !host.fresh(t)) {
            set(State.FINDING, null)
            find(t, f, nowMs)
            return
        }
        val am = mixer.autoMix
        val q = synchronized(mixer.lock) { am.question(f, t, Double.MAX_VALUE, patient = true) }
        if (q == null) {
            // No bars to plan by: blend just before the song ends.
            set(State.WAITING, null)
            if (am.secondsLeft(f) <= am.mixSeconds(f) + NO_PLAN_MARGIN) synchronized(mixer.lock) { if (am.state == AutoMix.State.IDLE) am.pressed() }
            return
        }
        var p = plan
        val old = asked
        // Planned once per pair of songs; again when something about them changes, or its place has gone by.
        if (p == null || old == null || !q.sameAs(old) || q.now > p.outBeat - 1 || q.now < old.now - 4) { p = q.answer(); asked = q }
        set(State.WAITING, p)
        if (p == null) {
            // Too close to the end for a planned blend: MIX does what still fits.
            synchronized(mixer.lock) { if (am.state == AutoMix.State.IDLE) am.pressed() }
            return
        }
        if (told !== mixer.decks[t].pcm) { told = mixer.decks[t].pcm; announce(p, f, t) }
        if (p.outBeat - q.now <= LEAD_BEATS) synchronized(mixer.lock) { if (on && am.state == AutoMix.State.IDLE) am.follow(p) }
    }

    private fun announce(p: MixPlan, f: Int, t: Int) {
        val s = secondsToMix() ?: return
        if (s < 12) return // MIX's own message follows at once
        val why = p.why.firstOrNull()?.let { ", $it" } ?: ""
        host.say("Auto DJ: ${mixer.decks[t].title} comes in in ${clock(s)}$why", t)
    }

    private fun find(onto: Int, after: Int?, nowMs: Long) {
        if (host.coming(onto)) return
        // Asked once for each song that plays; again after a while if nothing came of it.
        val about = after?.let { mixer.decks[it].pcm } ?: this
        if (about === askedAbout && nowMs - askedAt < ASK_AGAIN_MS) return
        askedAt = nowMs; askedAbout = about
        if (!host.findSong(onto, after)) { host.say("Auto DJ needs a first song: pick one and it takes over from there", -1); stop() }
    }

    private fun set(s: State, p: MixPlan?) { synchronized(this) { if (on) { state = s; plan = p } } }

    companion object {
        /** "1:05" */
        fun clock(sec: Double): String { val s = Math.round(abs(sec)).toInt(); return "%d:%02d".format(s / 60, s % 60) }

        private const val TICK_MS = 150L
        /** MIX takes over this many beats ahead, so its countdown shows. */
        private const val LEAD_BEATS = 8.0
        private const val NO_PLAN_MARGIN = 3.0
        /** If no song came (a failed download), the host is asked again after this long. */
        private const val ASK_AGAIN_MS = 15_000L
    }
}
