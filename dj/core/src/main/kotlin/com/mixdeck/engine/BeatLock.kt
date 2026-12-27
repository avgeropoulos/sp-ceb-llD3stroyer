package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.roundToLong

/**
 * Keeps two playing decks on the same beat, the way a DJ's hand on the platter does. A band's
 * tempo wanders, so two songs that start together on the beat drift apart within bars; a tiny
 * change of speed ([Deck.beatNudge], a fraction of a percent, never shown) holds one of them
 * ([deck]) on the other's beat grid all the time.
 *
 * It starts when the beats are lined up: by SYNC with both decks playing, by a ▶ that waited for
 * the beat, or by [AutoMix] (first the new song follows the old one, and from halfway the old one
 * follows the new). It lets go as soon as someone takes over: moves either deck's tempo or jog
 * wheel, jumps somewhere off the beat, stops a deck or loads another song. The nudge then fades
 * away. Two steady songs at matched tempos need no nudge at all, and get none.
 *
 * [step] runs under [Mixer.lock] before each block; the rest must be called under it too.
 */
class BeatLock internal constructor(private val mixer: Mixer) {
    /** The deck that's held on the other one's beat, or -1. */
    var deck = -1; private set
    /** [AutoMix] holds it, and moves the tempo sliders itself. */
    var byMix = false; private set

    private val most get() = if (byMix) MOST_IN_MIX else MOST
    private val pcm = arrayOfNulls<Pcm>(2)
    private val pitch = DoubleArray(2)
    /** Beats of the held deck per beat of the other one: 1, or 2 / 0.5 at double or half time. */
    private var ratio = 1.0
    private var last = 0.0
    private var sum = 0.0

    /**
     * Holds deck [i] on the other one's beat from here on, if the two are playing and on the beat now
     * (at the same tempo, or double or half): beats that someone lined up differently stay that way.
     * [atOnce]: it has only just started or been synced, so its speed can be right from the first moment.
     */
    fun hold(i: Int, byMix: Boolean = false, atOnce: Boolean = false) {
        val f = mixer.decks[i]; val m = mixer.decks[1 - i]
        val going = deck == i && pcm[0] === mixer.decks[0].pcm && pcm[1] === mixer.decks[1].pcm
        deck = -1; this.byMix = false
        if (!f.playing || !m.playing || f.bpm <= 0 || m.bpm <= 0) return
        val r = f.effectiveBpm / m.effectiveBpm
        ratio = listOf(0.5, 1.0, 2.0).firstOrNull { abs(r / it - 1) < 0.08 } ?: return
        last = ahead(f, m)
        if (abs(last) > TOGETHER) return
        deck = i; this.byMix = byMix
        for (k in 0..1) { pcm[k] = mixer.decks[k].pcm; pitch[k] = mixer.decks[k].pitch }
        if (!going) sum = 0.0
        if (atOnce) f.beatNudge = pace(f, m).coerceIn(-most, most)
    }

    /** Lets go: the nudge fades away. */
    fun release() { deck = -1; byMix = false }

    /** How far, in seconds, the held deck [f] is ahead of the nearest beat of [m] (or of the beats between, at half or double time). */
    private fun ahead(f: Deck, m: Deck): Double {
        val x = f.beatPosition() * (if (ratio < 1) 2 else 1) - m.beatPosition() * (if (ratio > 1) 2 else 1)
        val fine = maxOf(f.effectiveBpm, m.effectiveBpm)
        return if (fine > 0) (x - x.roundToLong()) * 60 / fine else 0.0
    }

    /** Someone took over, or there's nothing left to hold. */
    private fun over(): Boolean = mixer.decks.withIndex().any { (k, d) ->
        !d.playing || d.previewing || d.pcm !== pcm[k] || d.bpm <= 0 || d.touched || !byMix && abs(d.pitch - pitch[k]) > 1e-9
    }

    internal fun step(frames: Int) {
        val sec = frames.toDouble() / mixer.sampleRate
        if (deck >= 0 && over()) release()
        for (d in mixer.decks) if (d.index != deck && d.beatNudge != 0.0) {
            d.beatNudge = if (d.playing) toward(d.beatNudge, 0.0, sec) else 0.0
        }
        if (deck < 0) return
        val f = mixer.decks[deck]; val m = mixer.decks[1 - deck]
        // In a loop shorter than a beat there's no telling where the beat is: hold what it has.
        if (f.loopOn && f.loopBeats < 1 || m.loopOn && m.loopBeats < 1) { last = Double.NaN; return }
        val x = ahead(f, m)
        if (!last.isNaN() && abs(x - last) > JUMP || abs(x) > LOST) { release(); return }
        last = x
        if (abs(x) < CLOSE && abs(f.beatNudge) < 2 * CLOSE && !f.moves && !m.moves) { f.beatNudge = 0.0; sum = 0.0; return }
        sum = (sum + x * sec).coerceIn(-0.5 * most / PULL_SLOW, 0.5 * most / PULL_SLOW)
        // Both songs' tempos around here say how fast it should go; how far it's off says the rest.
        f.beatNudge = toward(f.beatNudge, (pace(f, m) - PULL * x - PULL_SLOW * sum).coerceIn(-most, most), sec)
    }

    /** The nudge that makes [f] go as fast as [m] does right here. */
    private fun pace(f: Deck, m: Deck) = ratio * m.effectiveBpm * (1 + m.beatNudge) / f.effectiveBpm - 1

    /** From [from] to [to], no faster than anyone would notice. */
    private fun toward(from: Double, to: Double, sec: Double): Double = from + (to - from).coerceIn(-GENTLE * sec, GENTLE * sec)

    private companion object {
        /** How much slower it goes for every second it's ahead ... */
        const val PULL = 0.8
        /** ... and for every second it has been a second ahead: this finds a lasting difference that the tempos don't show. */
        const val PULL_SLOW = 0.1
        /** The most it changes the speed; [AutoMix] is free to do more, as it moves the tempos anyway. */
        const val MOST = 0.045
        const val MOST_IN_MIX = 0.06
        /** The nudge changes by at most this much a second. */
        const val GENTLE = 0.01
        /** Beats at most this many seconds apart are meant to be together. */
        const val TOGETHER = 0.03
        /** Two steady songs closer than this (in seconds) need nothing. */
        const val CLOSE = 0.001
        /** A sudden change of this many seconds is someone jumping in a song. */
        const val JUMP = 0.02
        /** Further apart than this, it's no longer the same beat. */
        const val LOST = 0.12
    }
}
