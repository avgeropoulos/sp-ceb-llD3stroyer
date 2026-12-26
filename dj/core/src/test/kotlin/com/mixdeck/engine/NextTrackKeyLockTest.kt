package com.mixdeck.engine

import kotlin.math.abs
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotEquals
import kotlin.test.assertTrue

/** "What next?" with key lock on: tempo and key are two separate things, and MIX can move a song a semitone. */
class NextTrackKeyLockTest {
    private fun key(c: String) = MusicalKey.fromCamelot(c)!!

    private fun track(id: String, bpm: Double, camelot: String?, energy: Float = 6f, conf: Float = 0.9f, cents: Float = 0f) =
        TrackProfile(id, "Song $id", "Artist $id", bpm, camelot?.let(::key), conf, energy, null, 200.0, cents)

    /** The BPM a song needs so that SYNC to 124 is exactly [pitch] (0.02 = +2%). */
    private fun bpmFor(pitch: Double) = 124.0 / (1 + pitch)

    private val now = track("now", 124.0, "8A")
    private val vinyl = NowPlaying(now, 0.0)
    private val locked = NowPlaying(now, 0.0, keyLock = true)

    private fun Suggestion.says(text: String) = reasons.any { text in it.text }

    @Test fun theTempoNoLongerMovesTheKeys() {
        // +6% lifts a song a semitone on vinyl-style decks: 1A turns into 8A, and 8A into 3A.
        val low = track("low", bpmFor(0.0595), "1A"); val same = track("same", bpmFor(0.0595), "8A")
        assertEquals("same key", NextTrack.score(vinyl, low).camelotMove)
        assertNotEquals("same key", NextTrack.score(vinyl, same).camelotMove)
        val s = NextTrack.score(locked, same)
        assertEquals("same key", s.camelotMove)
        assertEquals(key("8A"), s.keyFrom); assertEquals(key("8A"), s.keyTo); assertEquals(key("8A"), s.keyAfterSync)
        assertTrue(s.keyInTune)
        assertNotEquals("same key", NextTrack.score(locked, low).takeIf { it.keyShift == 0 }?.camelotMove)
        // +3% would leave it between two keys without key lock; with it, it's still in tune.
        val three = track("three", bpmFor(0.03), "8A")
        assertFalse(NextTrack.score(vinyl, three).keyInTune)
        assertTrue(NextTrack.score(locked, three).keyInTune)
        // The playing deck's own tempo doesn't move its key either.
        val fast = NextTrack.score(NowPlaying(now, 0.06, keyLock = true), track("f", 124 * 1.06, "8A"))
        assertEquals("same key", fast.camelotMove); assertEquals(key("8A"), fast.keyFrom)
    }

    @Test fun biggerTempoChangesAreFineBecauseVoicesStayNatural() {
        fun at(p: Double, np: NowPlaying) = NextTrack.score(np, track("x", bpmFor(p), "8A"))
        assertTrue(at(0.06, locked).stars >= 4, "6% is fine: ${at(0.06, locked).score}")
        assertTrue(at(-0.06, locked).stars >= 4, "and −6% too: ${at(-0.06, locked).score}")
        assertTrue(at(0.10, locked).stars in 3..4, "10% is acceptable: ${at(0.10, locked).score}")
        assertTrue(at(0.16, locked).stars <= 2, "16% is poor: ${at(0.16, locked).score}")
        assertTrue(at(0.25, locked).stars == 1, "25% is out: ${at(0.25, locked).score}")
        for (p in listOf(0.06, 0.08, 0.10)) assertTrue(at(p, locked).score > at(p, vinyl).score, "key lock allows $p")
        val steps = listOf(0.0, 0.02, 0.04, 0.06, 0.08, 0.10, 0.13, 0.16, 0.20, 0.25).map { at(it, locked).score }
        assertEquals(steps.sortedDescending(), steps, "the more it's stretched, the lower it goes")
    }

    @Test fun theReasonsDontSayVoicesGoHigher() {
        for (p in listOf(0.05, 0.08, 0.12, -0.05, -0.08, -0.12, 0.2)) {
            val s = NextTrack.score(locked, track("x", bpmFor(p), "8A"))
            for (w in listOf(" higher", " lower", "chipmunk", "semitone", "raises", "vinyl")) assertFalse(s.says(w), "$p: ${s.reasons}")
            assertTrue(s.says("key lock"), "$p: ${s.reasons}")
        }
        assertTrue(NextTrack.score(locked, track("x", bpmFor(0.05), "8A")).says("the voices stay natural"))
        assertTrue(NextTrack.score(vinyl, track("x", bpmFor(0.05), "8A")).says("voices will sound slightly higher"))
        assertTrue(NextTrack.score(locked, track("x", bpmFor(0.08), "8A")).says("the groove feels faster"))
        assertTrue(NextTrack.score(locked, track("x", bpmFor(-0.08), "8A")).says("the groove feels slower"))
    }

    @Test fun aSemitoneApartIsOfferedAsAKeyMatch() {
        val up = NextTrack.score(locked, track("up", 124.0, "3A")) // B♭ minor, a semitone above A minor
        assertEquals(-1, up.keyShift)
        assertEquals(key("8A"), up.keyTo); assertEquals(key("8A"), up.keyAfterSync)
        assertTrue(up.keyInTune)
        assertTrue(up.says("fits when shifted 1 semitone"), "${up.reasons}")
        assertTrue(up.says("down") && up.says("MIX does it for you"), "${up.reasons}")
        assertTrue(up.summary.startsWith("Key fits shifted 1 semitone down"), up.summary)
        val down = NextTrack.score(locked, track("down", 124.0, "1A"))
        assertEquals(1, down.keyShift)
        // It costs something: a song in the same key stays ahead, and one that clashes for good far behind.
        val same = NextTrack.score(locked, track("same", 124.0, "8A"))
        assertEquals(0, same.keyShift)
        assertTrue(same.score > up.score + 3, "${same.score} vs ${up.score}")
        assertTrue(up.score > NextTrack.score(vinyl, track("up", 124.0, "3A")).score + 15)
        assertTrue(up.stars >= 4, "a key match is a good mix: ${up.score}")
    }

    @Test fun twoSemitonesOnlyForARealClash() {
        // 8A → 10A is an "energy boost" (a whole tone up): left alone, though two semitones down would make it 8A.
        assertEquals(0, NextTrack.score(locked, track("boost", 124.0, "10A")).keyShift)
        for (code in (1..12).flatMap { listOf("${it}A", "${it}B") }) {
            val s = NextTrack.score(locked, track(code, 124.0, code))
            val plain = NextTrack.relation(key("8A"), key(code)).fit
            assertTrue(abs(s.keyShift) <= 2)
            if (abs(s.keyShift) == 2) assertTrue(plain < 0.3, "$code only clashes at $plain")
            if (plain >= 0.5) assertEquals(0, s.keyShift, "$code already fits")
            if (s.keyShift != 0) assertTrue(NextTrack.relation(key("8A"), key(code).transpose(s.keyShift)).fit >= 0.7, "$code moved ${s.keyShift}")
        }
        // Two semitones cost more than one.
        val one = NextTrack.score(locked, track("one", 124.0, "3A"))
        val two = (1..12).flatMap { listOf("${it}A", "${it}B") }.map { NextTrack.score(locked, track(it, 124.0, it)) }.filter { abs(it.keyShift) == 2 }
        assertTrue(two.all { it.score < one.score }, "${two.map { it.score }} vs ${one.score}")
    }

    @Test fun noKeyMatchWithoutKeyLockOrWithAGuessedKey() {
        assertEquals(0, NextTrack.score(vinyl, track("up", 124.0, "3A")).keyShift)
        assertEquals(0, NextTrack.score(locked, track("guess", 124.0, "3A", conf = 0.3f)).keyShift, "moving a song because of a guess could spoil it")
        assertEquals(0, NextTrack.score(locked, track("none", 124.0, null)).keyShift)
        val unknown = NextTrack.score(locked, track("none", 124.0, null))
        assertEquals("Key unknown", unknown.summary.substringBefore(" ·"))
    }

    @Test fun aShiftedPlayingSongIsHeardInItsNewKey() {
        // The playing song was moved a semitone up to fit the one before it: it sounds in 3A.
        val moved = NowPlaying(now, 0.0, keyLock = true, keyShift = 1)
        val s = NextTrack.score(moved, track("x", 124.0, "3A"))
        assertEquals("same key", s.camelotMove); assertEquals(0, s.keyShift)
        assertEquals(key("3A"), s.keyFrom); assertEquals(key("3A"), s.keyTo)
        assertTrue(s.says("shifted 1 semitone") && s.says("it sounds in 3A, not 8A"), "${s.reasons}")
        // … and its own twin needs the same move.
        val twin = NextTrack.score(moved, track("y", 124.0, "8A"))
        assertEquals(1, twin.keyShift); assertEquals(key("3A"), twin.keyTo); assertEquals(key("3A"), twin.keyAfterSync)
        // Without key lock keyShift means nothing.
        assertEquals("same key", NextTrack.score(NowPlaying(now, 0.0, keyShift = 1), track("z", 124.0, "8A")).camelotMove)
    }

    @Test fun recordingsTunedApartAreStillHeard() {
        val sour = NextTrack.score(locked, track("s", 124.0, "8A", cents = 45f))
        assertFalse(sour.keyInTune)
        assertTrue(sour.says("tuned about half a semitone"), "${sour.reasons}")
        assertTrue(sour.score < NextTrack.score(locked, track("c", 124.0, "8A")).score - 5)
    }

    @Test fun messyDataStaysSaneWithKeyLock() {
        val rnd = Random(11)
        repeat(4000) { i ->
            fun t(id: String) = TrackProfile(
                id, "S$id", "A$id", listOf(0.0, Double.NaN, 60 + rnd.nextDouble() * 120)[minOf(2, rnd.nextInt(12))],
                if (rnd.nextInt(8) == 0) null else MusicalKey.fromIndex(rnd.nextInt(24)), if (rnd.nextInt(9) == 0) Float.NaN else rnd.nextFloat(),
                if (rnd.nextInt(7) == 0) Float.NaN else 1 + 9 * rnd.nextFloat(), null, 200.0, rnd.nextInt(-50, 51).toFloat(),
            )
            val np = NowPlaying(t("n$i"), rnd.nextDouble() * 0.3 - 0.15, keyLock = true, keyShift = rnd.nextInt(-3, 4))
            for (d in Direction.entries) {
                val s = NextTrack.score(np, t("c$i"), d)
                assertTrue(s.score in 0f..100f && s.stars in 1..5 && s.keyShift in -2..2, "$s")
                assertTrue(s.fit.key in 0.0..1.0 && s.fit.keyTrust in 0.0..1.0 && s.fit.tempo in 0.0..1.0 && s.fit.cap in 0.0..100.0, "${s.fit}")
                assertTrue(s.reasons.isNotEmpty() && s.summary.isNotBlank())
                assertFalse(s.reasons.any { "voices go" in it.text || "chipmunk" in it.text })
            }
        }
    }

    @Test fun twistsMayStretchFurtherWithKeyLock() {
        val eight = track("t", bpmFor(0.08), "8A")
        assertEquals("tempo", Twists.misfit(NextTrack.score(vinyl, eight), now))
        assertEquals(null, Twists.misfit(NextTrack.score(locked, eight), now, keyLock = true))
        assertEquals("tempo", Twists.misfit(NextTrack.score(locked, track("t", bpmFor(0.12), "8A")), now, keyLock = true))
        val shifted = NextTrack.score(locked, track("t", 124.0, "3A"))
        assertTrue(Twists.fits(shifted, now, keyLock = true))
        assertEquals("Twist: 70s disco at the same 124 BPM, same key 8A when shifted 1 semitone down",
            Twists.reason(Twists.bucket("disco")!!, shifted, 124.0))
    }
}
