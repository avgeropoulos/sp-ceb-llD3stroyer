package com.mixdeck.engine

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** Two songs that play together stay on the same beat, even when a band's tempo wanders. */
class BeatLockTest {
    private val sr = 44100
    private val buf = FloatArray(1024)

    private class Silence(override val frames: Int) : Pcm {
        override val sampleRate = 44100
        override fun left(frame: Int) = 0f
        override fun right(frame: Int) = 0f
    }

    private fun steady(bpm: Double) = TrackAnalysis(bpm, 0.0, 150, FloatArray(1), FloatArray(1), FloatArray(1))

    /** A band at about [bpm] that speeds up and slows down by [by] every [every] beats. */
    private fun band(bpm: Double, by: Double = 0.02, every: Double = 48.0): TrackAnalysis {
        val t = DoubleArray(600)
        for (i in 1 until t.size) t[i] = t[i - 1] + 60 / (bpm * (1 + by * sin(2 * PI * i / every)))
        return TrackAnalysis(60 * (t.size - 1) / t.last(), 0.0, 150, FloatArray(1), FloatArray(1), FloatArray(1), beats = t)
    }

    /** A band that gets [by] BPM faster within two bars from beat [at], as real bands do going into a chorus, and back again 48 beats later. */
    private fun rush(bpm: Double, by: Double, at: Int): TrackAnalysis {
        val t = DoubleArray(400)
        for (i in 1 until t.size) t[i] = t[i - 1] + 60 / (bpm + by * ((i - at) / 8.0).coerceIn(0.0, 1.0) - by * ((i - at - 48) / 8.0).coerceIn(0.0, 1.0))
        return TrackAnalysis(60 * (t.size - 1) / t.last(), 0.0, 150, FloatArray(1), FloatArray(1), FloatArray(1), beats = t)
    }

    private fun mixer(a: TrackAnalysis, b: TrackAnalysis): Mixer {
        val m = Mixer(sr)
        m.decks[0].load(Silence(240 * sr), a, "A", "", -14.0)
        m.decks[1].load(Silence(240 * sr), b, "B", "", -14.0)
        return m
    }

    /** Plays [sec] seconds; returns the furthest B got from A's beat, in seconds. */
    private fun Mixer.play(sec: Double, each: () -> Unit = {}): Double {
        var worst = 0.0
        repeat((sec * sr / 512).toInt()) { render(buf, 512); worst = maxOf(worst, apart()); each() }
        return worst
    }

    private fun Mixer.apart(): Double {
        val d = decks[1].beatPosition() - decks[0].beatPosition()
        return abs(d - Math.round(d)) * 60 / decks[0].effectiveBpm
    }

    private fun Mixer.together(i: Int = 1) { decks[0].play(); play(2.0); decks[1].play(); play(0.5); sync(i) }

    @Test fun aWanderingBandStaysOnTheBeat() {
        for ((a, b) in listOf(steady(120.0) to band(118.0), band(118.0) to steady(120.0), band(100.0) to band(104.0, every = 70.0))) for (i in 0..1) {
            val m = mixer(a, b)
            m.together(i)
            assertEquals(i, m.beatLock.deck)
            var most = 0.0
            val worst = m.play(60.0) { most = maxOf(most, abs(m.decks[i].beatNudge)) }
            assertTrue(worst < 0.015, "at most ${worst * 1000} ms apart")
            assertTrue(most in 0.001..0.05, "$most")
            // Without it they drift apart.
            val free = mixer(a, b)
            free.together(i); free.beatLock.release()
            assertTrue(free.play(60.0) > 0.05)
        }
    }

    @Test fun aBandThatSpeedsUpStaysOnTheBeat() {
        val band = rush(108.4, 5.3, at = 24)
        for ((a, b) in listOf(steady(110.0) to band, band to steady(110.0), band to steady(55.0))) for (lock in listOf(true, false)) for (i in 0..1) {
            val m = mixer(a, b)
            m.decks.forEach { it.keyLock = lock }
            m.together(i)
            assertEquals(i, m.beatLock.deck)
            var worst = 0.0
            repeat((50.0 * sr / 512).toInt()) {
                m.render(buf, 512)
                val twice = if (b.bpm < 80) 2 else 1
                val d = m.decks[1].beatPosition() * twice - m.decks[0].beatPosition()
                worst = maxOf(worst, abs(d - Math.round(d)) * 60 / m.decks[0].effectiveBpm)
            }
            assertEquals(i, m.beatLock.deck, "still held")
            assertTrue(worst < (if (lock) 0.015 else 0.03), "at most ${worst * 1000} ms apart (lock $lock, deck $i)")
        }
    }

    @Test fun steadySongsNeedNoNudge() {
        val m = mixer(steady(120.0), steady(124.0))
        m.together()
        assertEquals(1, m.beatLock.deck)
        val worst = m.play(120.0) { assertEquals(0.0, m.decks[1].beatNudge); assertEquals(0.0, m.decks[0].beatNudge) }
        assertTrue(worst < 0.001, "${worst * 1000} ms")
    }

    @Test fun atHalfTimeToo() {
        for ((a, b) in listOf(band(85.0) to steady(172.0), steady(172.0) to band(85.0))) {
            val m = mixer(a, b)
            m.together()
            assertEquals(1, m.beatLock.deck)
            m.play(5.0)
            var worst = 0.0
            m.play(40.0) {
                val slow = if (a.bpm < 100) 0 else 1
                val x = m.decks[slow].beatPosition() * 2 - m.decks[1 - slow].beatPosition()
                worst = maxOf(worst, abs(x - Math.round(x)) * 60 / 172)
            }
            assertTrue(worst < 0.015, "${worst * 1000} ms")
        }
    }

    /** Whatever the DJ does with either deck counts: the lock lets go and the nudge fades. */
    @Test fun itLetsGoWhenSomeoneTakesOver() {
        val touches = listOf<Pair<String, (Mixer) -> Unit>>(
            "its tempo" to { m -> m.decks[1].pitch += 0.01 },
            "the other tempo" to { m -> m.decks[0].pitch -= 0.01 },
            "a nudge" to { m -> m.decks[1].jogMove(0.05) },
            "a scratch" to { m -> m.decks[0].jogTouch(true) },
            "a pause" to { m -> m.decks[0].pause() },
            "a jump" to { m -> m.decks[1].seekFraction(0.4013) },
            "another song" to { m -> m.decks[0].load(Silence(100 * sr), steady(120.0), "C", "", -14.0); m.decks[0].play() },
        )
        for ((what, touch) in touches) {
            val m = mixer(steady(120.0), band(118.0))
            m.together()
            while (abs(m.decks[1].beatNudge) < 0.004) m.play(0.02)
            touch(m)
            m.play(0.05)
            assertEquals(-1, m.beatLock.deck, what)
            m.play(3.5)
            assertEquals(0.0, m.decks[1].beatNudge, what)
        }
    }

    @Test fun loopsAndQuantizedJumpsKeepIt() {
        val m = mixer(steady(120.0), band(118.0))
        m.together()
        m.play(3.0)
        m.decks[1].autoLoop(4.0, true); m.play(6.0)
        assertEquals(1, m.beatLock.deck)
        m.decks[1].autoLoop(1.0, true); m.play(2.0); m.decks[1].loopToggle()
        assertEquals(1, m.beatLock.deck)
        m.decks[1].hotCue(0, true); m.play(8.0); m.decks[1].hotCue(0, true); m.play(1.0)
        assertEquals(1, m.beatLock.deck)
        m.decks[0].beatJump(16.0); m.play(10.0)
        assertEquals(1, m.beatLock.deck)
        assertTrue(m.apart() < 0.015)
    }

    /** Beats that were lined up another way on purpose (or a grid that's a little off) are left alone. */
    @Test fun beatsLinedUpByEarAreLeftAlone() {
        val m = mixer(steady(120.0), steady(120.0))
        m.decks[0].play(); m.decks[1].play(); m.play(1.0)
        m.decks[1].jogMove(0.4); m.play(2.0)
        val apart = m.apart()
        assertTrue(apart > 0.031, "$apart")
        m.beatLock.hold(1)
        assertEquals(-1, m.beatLock.deck)
        m.play(5.0)
        assertEquals(apart, m.apart(), 1e-6)
    }

    /** SYNC or MIX while a push on a jog wheel is still dying away: that must not take the beats apart again. */
    @Test fun aPushOnTheWheelJustBeforeDoesntMatter() {
        for ((a, b) in listOf(steady(120.0) to steady(123.0), band(118.0) to band(121.0, every = 70.0))) for (pushed in 0..1) for (turn in listOf(0.2, -0.3)) {
            val m = mixer(a, b)
            m.decks[0].play(); m.play(2.0); m.decks[1].play(); m.play(1.0)
            m.decks[pushed].jogMove(turn); m.play(0.01)
            m.sync(1)
            assertEquals(1, m.beatLock.deck)
            assertTrue(m.play(20.0) < 0.012, "SYNC, deck $pushed pushed")
            assertEquals(1, m.beatLock.deck)

            val x = mixer(a, b)
            x.autoMix.style = AutoMix.Style.SMOOTH
            x.decks[0].play(); x.play(20.0); x.mixPressed()
            while (x.autoMix.beatsToStart() > 1) x.render(buf, 512)
            while (x.autoMix.state == AutoMix.State.ARMED) { if (abs(x.decks[0].effectiveBpm / x.decks[0].pace - 1) < 0.02) x.decks[0].jogMove(turn / 4); x.render(buf, 512) }
            var worst = 0.0
            while (x.autoMix.state == AutoMix.State.RUNNING) { worst = maxOf(worst, x.apart()); x.render(buf, 512) }
            assertTrue(worst < 0.02, "MIX: ${worst * 1000} ms")
        }
    }

    /** SYNC while MIX blends two songs: they're together already, and MIX carries on. */
    @Test fun syncDuringAMix() {
        for (at in listOf(0.2, 0.45, 0.6, 0.9)) for (deck in 0..1) for (lost in listOf(false, true)) {
            val m = mixer(band(118.0), band(121.0, every = 70.0))
            m.autoMix.style = AutoMix.Style.SMOOTH; m.autoMix.bars = 16
            m.decks[0].play(); m.play(20.0); m.mixPressed()
            while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.progress < at) m.render(buf, 512)
            if (lost) { m.decks[deck].jogMove(0.05); m.play(0.5); assertEquals(-1, m.beatLock.deck) }
            val was = m.decks[deck].position
            m.sync(deck)
            assertTrue(m.beatLock.byMix); if (!lost) assertEquals(was, m.decks[deck].position, "nothing to move")
            var worst = 0.0
            while (m.autoMix.state == AutoMix.State.RUNNING) { worst = maxOf(worst, m.apart()); m.render(buf, 512) }
            assertEquals("Now playing B", m.autoMix.lastMessage!!.withUpNext)
            assertTrue(worst < 0.02, "SYNC on deck $deck at $at: ${worst * 1000} ms")
            m.play(30.0); assertEquals(0.0, m.decks[1].pitch, 1e-9, "back at its own tempo")
        }
    }

    /** A song loaded with SYNC while MIX still blends, or while the new song goes back to its own tempo after it, fits that one. */
    @Test fun aSongLoadedDuringAMixIsSynced() {
        for ((a, b, c) in listOf(Triple(steady(120.0), steady(125.0), steady(118.0)), Triple(band(118.0), band(121.0, every = 70.0), steady(120.0))))
            for (at in listOf(0.1, 0.4, 0.75, 1.05)) for (k in 0..1) for (far in listOf(false, true)) for (now in listOf(false, true)) {
                if (at > 1 && k == 1) continue // (that one plays then)
                val case = "$at of the way, deck $k, far $far, ▶ at once $now"
                val m = mixer(a, b)
                m.autoMix.style = AutoMix.Style.SMOOTH; m.autoMix.bars = 8
                if (far) m.decks[0].pitchRange = 0.001 // the old song can't follow: the new one goes back to its tempo after the blend
                m.decks[0].play(); m.play(20.0); m.mixPressed()
                while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.state == AutoMix.State.RUNNING && m.autoMix.progress < minOf(at, 0.999)) m.render(buf, 512)
                if (at > 1) { while (m.autoMix.state == AutoMix.State.RUNNING) m.render(buf, 512); m.play(1.0) }
                val d = m.decks[k]; val o = m.decks[1 - k]
                d.load(Silence(240 * sr), c, "C", "", -14.0)
                m.sync(k); m.play(0.05)
                assertTrue(d.pitch != 0.0, case); assertFalse(d.playing); assertTrue(o.playing); assertEquals(AutoMix.State.IDLE, m.autoMix.state)
                if (!now) {
                    val was = d.pitch; m.play(30.0)
                    assertEquals(was, d.pitch); assertEquals(1.0, d.pace / o.pace, if (o.moves) 0.03 else 0.0005, "$case: they'd run at the same tempo")
                }
                m.playPressed(k); m.play(1.0)
                assertTrue(d.playing, case); assertEquals(k, m.beatLock.deck, case)
                val stays = o.pitch
                assertTrue(m.play(20.0) < 0.012, "$case: together"); assertEquals(stays, o.pitch, "$case: the other song keeps its tempo")
            }
    }

    /** ▶ on the new song while MIX counts down: the DJ starts it, and it plays in time as MIX had it ready. */
    @Test fun playWhileMixCountsDown() {
        for (b in listOf(steady(124.0), band(121.0, every = 70.0))) for (phase in listOf(0.05, 0.5, 0.9)) {
            val m = mixer(steady(120.0), b)
            m.autoMix.style = AutoMix.Style.SMOOTH
            m.decks[0].play(); m.play(20.3); m.mixPressed()
            assertEquals(AutoMix.State.ARMED, m.autoMix.state)
            val ready = m.decks[1].pitch; assertTrue(ready != 0.0)
            while (abs(m.decks[0].beatPhase() - phase) > 0.02) m.render(buf, 512)
            m.playPressed(1); m.play(1.0)
            assertEquals("MIX cancelled", m.autoMix.message); assertTrue(m.decks[1].playing)
            assertEquals(ready, m.decks[1].pitch, "still at the tempo that fits"); assertEquals(1, m.beatLock.deck)
            assertTrue(m.play(20.0) < 0.012, "together, ▶ at $phase of a beat")
        }
    }

    /** How far B's beats are from A's, in seconds, when one song has two beats for each of the other's. */
    private fun Mixer.apartAtHalf(): Double {
        val r = beatsPer(decks[1].pace / decks[0].pace)
        val x = decks[1].beatPosition() * (if (r < 1) 2 else 1) - decks[0].beatPosition() * (if (r > 1) 2 else 1)
        return abs(x - Math.round(x)) * 60 / maxOf(decks[0].effectiveBpm, decks[1].effectiveBpm)
    }

    /** A song that SYNC set to half or double the other's tempo starts on the beat, whenever ▶ is pressed. */
    @Test fun playAtHalfAndDoubleTime() {
        for ((a, b) in listOf(steady(126.0) to steady(63.5), steady(64.0) to steady(127.0), band(118.0) to steady(60.0), steady(62.0) to band(121.0), steady(126.0) to steady(124.0)))
            for (at in listOf(0.0, 0.13, 0.26, 0.39, 0.52, 0.8)) {
                val case = "${a.bpm} and ${b.bpm}, ▶ after 5 + $at s"
                val m = mixer(a, b)
                m.decks[0].play(); m.play(5.0 + at); m.sync(1); m.playPressed(1); m.play(1.5)
                assertTrue(m.decks[1].playing, case); assertEquals(1, m.beatLock.deck, case)
                var worst = 0.0
                m.play(20.0) { worst = maxOf(worst, m.apartAtHalf()) }
                assertTrue(worst < 0.012, "$case: ${worst * 1000} ms apart")
            }
    }

    /** While the new song is still on its way back to its own tempo after a MIX, ▶ fits the next one in however it's pressed: with quantize off, or after listening to it with CUE held. */
    @Test fun playRightAfterAMix() {
        for (cue in listOf(false, true)) for (wait in listOf(0.5, 1.5, 3.0)) {
            val case = "CUE held $cue, $wait s after the MIX"
            val m = mixer(steady(120.0), steady(132.0)); m.quantize = cue
            m.autoMix.style = AutoMix.Style.SMOOTH; m.autoMix.bars = 8
            val d = m.decks[0]; val o = m.decks[1]
            d.play(); m.play(20.0); m.mixPressed()
            while (m.autoMix.state != AutoMix.State.IDLE) {
                m.render(buf, 512)
                assertEquals(0.0, m.autoMix.changeAhead(1), "what comes next has to fit the new song's own tempo")
                assertEquals(d.pitch, m.autoMix.changeAhead(0))
            }
            m.play(wait)
            assertTrue(o.pitch < -0.01, "$case: still on its way back"); assertEquals(0.0, m.autoMix.changeAhead(1))
            d.load(Silence(240 * sr), steady(126.0), "C", "", -14.0); m.sync(0); m.play(0.5)
            if (cue) { d.cueDown(true); m.play(1.0); assertTrue(d.previewing) }
            m.playPressed(0); m.play(1.0)
            assertTrue(d.playing && !d.previewing, case); assertEquals(1.0, d.pace / o.pace, 1e-6, "$case: the same tempo")
            val stays = o.pitch; assertEquals(stays, m.autoMix.changeAhead(1))
            val worst = m.play(10.0)
            assertEquals(stays, o.pitch, case); assertEquals(1.0, d.pace / o.pace, 1e-6, case)
            if (cue) assertTrue(worst < 0.012, "$case: on the beat")
        }
    }

    /** Without key lock on the playing song its key moves with its tempo: the next one fits the key it'll have at its own tempo. */
    @Test fun theKeyFitsTheTempoToCome() {
        fun TrackAnalysis.inKey(k: String) = withKey(MusicalKey.fromCamelot(k)!!, 1f)
        val m = mixer(steady(120.0).inKey("8A"), steady(132.0).inKey("3A"))
        m.decks[0].keyLock = true; m.decks[1].keyLock = false
        m.autoMix.style = AutoMix.Style.SMOOTH; m.autoMix.bars = 8
        val d = m.decks[0]; val o = m.decks[1]
        d.play(); m.play(20.0); m.mixPressed()
        while (m.autoMix.state != AutoMix.State.IDLE) m.render(buf, 512)
        assertTrue(o.pitch < -0.03)
        d.load(Silence(240 * sr), steady(127.0).inKey("10A"), "C", "", -14.0); m.sync(0); m.matchKey(0)
        val now = NextTrack.shiftToFit(o, d); m.play(30.0)
        assertEquals(0.0, o.pitch); assertEquals(NextTrack.shiftToFit(o, d), d.keyShift); assertTrue(now != d.keyShift, "(it matters here)")
    }

    /** ▶ that waits for the beat works with a band too, and holds on from there. */
    @Test fun aQuantizedStartHolds() {
        val m = mixer(band(118.0), steady(120.0))
        m.decks[0].play(); m.play(3.0)
        m.sync(1) // stopped: its tempo only
        assertEquals(-1, m.beatLock.deck)
        m.play(1.3)
        m.playPressed(1); m.play(1.0)
        assertTrue(m.decks[1].playing); assertEquals(1, m.beatLock.deck)
        assertTrue(m.play(60.0) < 0.015)
    }

    /** MIX keeps them together all the way, while the new song glides back to its own tempo. */
    @Test fun aWholeMixStaysTogether() {
        for ((a, b) in listOf(band(118.0) to steady(122.0), steady(122.0) to band(118.0), band(118.0) to band(121.0, every = 70.0))) for (bars in listOf(8, 16)) {
            val m = mixer(a, b)
            m.autoMix.bars = bars; m.autoMix.style = AutoMix.Style.SMOOTH
            m.decks[0].play(); m.play(20.0)
            m.mixPressed()
            var worst = 0.0; var ran = 0
            val steps = ArrayList<Double>()
            var last = Double.NaN
            while (m.autoMix.state != AutoMix.State.IDLE) {
                m.render(buf, 512)
                if (m.autoMix.state != AutoMix.State.RUNNING) continue
                ran++
                worst = maxOf(worst, m.apart())
                val speed = (1 + m.decks[1].pitch) * (1 + m.decks[1].beatNudge)
                if (!last.isNaN()) steps += abs(speed - last)
                last = speed
            }
            assertTrue(ran > 100)
            assertTrue(worst < 0.02, "$bars bars: at most ${worst * 1000} ms apart")
            assertTrue(steps.max() < 0.001, "no sudden change of speed: ${steps.max()}")
            assertEquals(-1, m.beatLock.deck)
            m.play(25.0)
            assertEquals(0.0, m.decks[1].pitch, 1e-9); assertEquals(0.0, m.decks[1].beatNudge); assertFalse(m.decks[0].playing)
        }
    }

    /** A band that speeds up during a MIX is followed as firmly with KEY off: what's pushed is the quieter song. */
    @Test fun aBandThatSpeedsUpDuringAMix() {
        for (lock in listOf(true, false)) for (at in 40..56 step 4) for ((a, b) in listOf(rush(108.4, 7.0, at) to steady(110.0), band(118.0) to rush(116.0, 7.0, at - 36))) {
            val m = mixer(a, b)
            m.decks.forEach { it.keyLock = lock }
            m.autoMix.bars = 8; m.autoMix.style = AutoMix.Style.SMOOTH
            m.decks[0].play(); m.play(20.0)
            m.mixPressed()
            var worst = 0.0
            while (m.autoMix.state != AutoMix.State.IDLE) {
                m.render(buf, 512)
                if (m.autoMix.state == AutoMix.State.RUNNING) worst = maxOf(worst, m.apart())
            }
            assertTrue(worst < 0.015, "KEY ${if (lock) "on" else "off"}, faster at $at: at most ${worst * 1000} ms apart")
        }
    }

    /** Grabbing the crossfader mid-blend stops MIX, not the beat. */
    @Test fun takingOverAMixKeepsTheBeat() {
        val m = mixer(band(118.0), steady(122.0))
        m.autoMix.bars = 16; m.autoMix.style = AutoMix.Style.SMOOTH
        m.decks[0].play(); m.play(20.0)
        m.mixPressed()
        while (m.autoMix.state != AutoMix.State.RUNNING || m.autoMix.progress < 0.3) m.play(0.02)
        m.crossfader = 0.2f; m.play(0.05)
        assertEquals(AutoMix.State.IDLE, m.autoMix.state)
        assertEquals(1, m.beatLock.deck); assertFalse(m.beatLock.byMix)
        assertTrue(m.play(40.0) < 0.02)
    }
}
