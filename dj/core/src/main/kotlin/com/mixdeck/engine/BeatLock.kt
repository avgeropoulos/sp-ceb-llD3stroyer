package com.mixdeck.engine

import kotlin.math.abs
import kotlin.math.roundToLong

/**
 * Keeps two playing decks on the same beat, the way a DJ's hand on the platter does. A band's
 * tempo wanders, so two songs that start together on the beat drift apart within bars; a small
 * change of speed ([Deck.beatNudge], mostly around a percent, never shown) holds one of them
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

    private val pcm = arrayOfNulls<Pcm>(2)
    private val pitch = DoubleArray(2)
    /** Beats of the held deck per beat of the other one: 1, or 2 / 0.5 at double or half time. */
    private var ratio = 1.0
    private var last = 0.0

    /**
     * Holds deck [i] on the other one's beat from here on, if the two are playing and on the beat now
     * (at the same tempo, or double or half): beats that someone lined up differently stay that way.
     * [atOnce]: it has only just started or been synced, so its speed can be right from the first moment.
     */
    fun hold(i: Int, byMix: Boolean = false, atOnce: Boolean = false) {
        val f = mixer.decks[i]; val m = mixer.decks[1 - i]
        deck = -1; this.byMix = false
        if (!f.playing || !m.playing || f.bpm <= 0 || m.bpm <= 0) return
        // What's left of a push on a jog wheel would take them apart again.
        f.stopBend(); m.stopBend()
        val r = f.pace / m.pace
        ratio = listOf(0.5, 1.0, 2.0).firstOrNull { abs(r / it - 1) < 0.08 } ?: return
        last = ahead(f, m)
        if (abs(last) > TOGETHER) return
        deck = i; this.byMix = byMix
        for (k in 0..1) { pcm[k] = mixer.decks[k].pcm; pitch[k] = mixer.decks[k].pitch }
        if (atOnce) f.beatNudge = most(f).let { aim(f, m).coerceIn(-it, it) }
    }

    /**
     * It may push [f] as hard as it takes: with key lock on that isn't heard as a change of pitch, and
     * during a MIX the deck it holds is the quieter one.
     */
    private fun firm(f: Deck) = f.keyLock || byMix

    /** The most it changes [f]'s speed. */
    private fun most(f: Deck) = if (firm(f)) MOST_FIRM else MOST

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
            d.beatNudge = if (d.playing) toward(d, 0.0, sec) else 0.0
        }
        if (deck < 0) return
        val f = mixer.decks[deck]; val m = mixer.decks[1 - deck]
        // In a loop shorter than a beat there's no telling where the beat is: hold what it has.
        if (f.loopOn && f.loopBeats < 1 || m.loopOn && m.loopBeats < 1) { last = Double.NaN; return }
        val x = ahead(f, m)
        if (!last.isNaN() && abs(x - last) > JUMP || abs(x) > LOST) { release(); return }
        last = x
        if (abs(x) < CLOSE && abs(f.beatNudge) < 2 * CLOSE && !f.moves && !m.moves) { f.beatNudge = 0.0; return }
        f.beatNudge = toward(f, most(f).let { aim(f, m).coerceIn(-it, it) }, sec)
    }

    /**
     * The nudge that has [f] on [m]'s beat [AHEAD] seconds from now: every beat still to come is
     * known, so it changes along with a band's tempo instead of after it.
     */
    private fun aim(f: Deck, m: Deck): Double {
        val fa = f.analysis; val ma = m.analysis
        // A loop goes round, so what comes next isn't what lies ahead in the song: go by the tempos here.
        if (fa == null || ma == null || f.loopOn || m.loopOn)
            return ratio * m.effectiveBpm * (1 + m.beatNudge) / f.effectiveBpm - 1 - ahead(f, m) / AHEAD
        val perF = if (ratio < 1) 2 else 1; val perM = if (ratio > 1) 2 else 1
        val apart = (f.beatPosition() * perF - m.beatPosition() * perM).roundToLong()
        val then = ma.beatAt(m.positionSec + m.speed * AHEAD) * perM + apart
        return (fa.secOf(then / perF) - f.positionSec) / AHEAD / (f.speed / (1 + f.beatNudge)) - 1
    }

    /** [d]'s nudge on its way to [to], no faster than anyone would notice. */
    private fun toward(d: Deck, to: Double, sec: Double): Double {
        val step = (if (firm(d)) GENTLE_FIRM else GENTLE) * sec
        return d.beatNudge + (to - d.beatNudge).coerceIn(-step, step)
    }

    private companion object {
        /** It aims to be on the beat this many seconds from now. */
        const val AHEAD = 1.0
        /** The most it changes the speed. */
        const val MOST = 0.06
        const val MOST_FIRM = 0.1
        /**
         * The nudge changes by at most this much a second. (On 450 blends between real songs, a third
         * of them by live bands, 1% a second lost the beat in up to half of them; 4% kept them all.)
         */
        const val GENTLE = 0.02
        const val GENTLE_FIRM = 0.04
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
