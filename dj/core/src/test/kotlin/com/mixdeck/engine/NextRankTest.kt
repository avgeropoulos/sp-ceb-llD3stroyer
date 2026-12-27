package com.mixdeck.engine

import com.mixdeck.engine.NextRank.Evidence
import kotlin.math.abs
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class NextRankTest {
    private fun key(c: String) = MusicalKey.fromCamelot(c)!!

    private fun track(id: String, bpm: Double, camelot: String?, energy: Float = 6f, conf: Float = 0.9f, timbre: FloatArray? = null) =
        TrackProfile(id, "Song $id", "Artist $id", bpm, camelot?.let(::key), conf, energy, timbre, 200.0)

    private val seed = track("now", 107.0, "8A")
    private fun heard(bpm: Double, camelot: String?, energy: Float = 6f, conf: Float = 0.9f) =
        NextTrack.score(NowPlaying(seed, 0.0), track("x", bpm, camelot, energy, conf))
    private fun rate(s: Suggestion?, e: Evidence) = NextRank.rate(s, e, "Hot in Herre")

    // ------------------------------------------------------------------ what counts

    @Test fun aSongEverybodyPlaysNextBeatsAStrangerInTheRightKey() {
        val perfect = heard(107.0, "8A")
        val good = heard(105.0, "9A", 7f)
        val companion = rate(good, Evidence(together = 0.9, sources = 3))
        val stranger = rate(perfect, Evidence(together = 0.0))
        assertTrue(NextTrack.score(NowPlaying(seed, 0.0), good.track).score < perfect.score, "by music alone the stranger wins")
        assertTrue(companion.score > stranger.score + 8, "${companion.score} vs ${stranger.score}")
        assertTrue(companion.stars >= 4)
    }

    /** Three ticks and two stars would leave you wondering: it gets three, and what's missing is said. */
    @Test fun aGoodMixYouTubeNeverListsSaysSo() {
        val missing = "YouTube doesn't list it among the songs to play after Hot in Herre."
        val good = heard(107.9, "9A", 5.4f)
        for (little in listOf(0.0, 0.15)) {
            val r = rate(good, Evidence(together = little))
            assertEquals(3, r.stars, "${r.score}")
            assertEquals(Reason(missing, false), r.reasons.last())
        }
        for (e in listOf(Evidence(), Evidence(together = 0.3, sources = 1), Evidence(together = 0.9, sources = 3), Evidence(together = 0.0, twist = "Twist: 70s disco")))
            assertTrue(rate(good, e).reasons.none { it.text == missing }, "$e")
    }

    @Test fun amongCompanionsTheOneThatMixesBestWins() {
        val mixes = rate(heard(107.0, "8A"), Evidence(together = 0.6))
        val rough = rate(heard(112.0, "10A", 8f), Evidence(together = 0.85))
        assertTrue(mixes.score > rough.score + 5, "${mixes.score} vs ${rough.score}")
    }

    @Test fun aSongNobodyListenedToYetHasASensiblePlace() {
        val strong = rate(null, Evidence(together = 0.95))
        val weak = rate(null, Evidence(together = 0.1))
        val bad = rate(heard(107.0, "2A"), Evidence(together = 0.1))
        val great = rate(heard(107.0, "8A"), Evidence(together = 0.8))
        assertFalse(strong.heard); assertTrue(great.heard)
        assertTrue(great.score > strong.score, "a companion that mixes well is ahead of one not heard yet")
        assertTrue(strong.score > weak.score + 15)
        assertTrue(strong.score > bad.score + 15, "and a strong one not heard yet ahead of a weak one that clashes")
        assertTrue(strong.stars == 3)
    }

    @Test fun anUnknownKeyDoesntSinkAGreatCompanion() {
        val unknown = rate(heard(107.0, null), Evidence(together = 0.9))
        val unsure = rate(heard(107.0, "2A", conf = 0.2f), Evidence(together = 0.9))
        val sure = rate(heard(107.0, "2A"), Evidence(together = 0.9))
        assertTrue(unknown.stars >= 4, "${unknown.score}")
        assertTrue(unsure.stars >= 4, "a clash that's only a guess: ${unsure.score}")
        assertTrue(sure.stars <= 2, "a clash for sure: ${sure.score}")
    }

    @Test fun whatCantBeMixedStaysDownHoweverPopular() {
        val best = Evidence(together = 1.0, sources = 5, similarArtist = true, year = 2002, nowYear = 2002, set = 1.0, setSongs = 3, taste = 1.0, tasteWhy = "you like Ludacris", mixedBefore = 1.0)
        for ((what, s) in listOf("clash" to heard(107.0, "2A"), "stretch" to heard(107.0 / 1.17, "8A"), "slow" to heard(107.0 / 0.83, "8A"))) {
            val r = rate(s, best)
            assertTrue(r.stars <= 2, "$what: ${r.score}")
        }
        assertTrue(rate(heard(0.0, "8A"), best).stars <= 3, "no beat to sync")
    }

    @Test fun missingPartsAreLeftOutNotPunished() {
        val s = heard(107.0, "8A")
        val nothing = rate(s, Evidence())
        val noYear = rate(s, Evidence(together = 0.8))
        val year = rate(s, Evidence(together = 0.8, year = 2002, nowYear = 2002))
        val far = rate(s, Evidence(together = 0.8, year = 1965, nowYear = 2002))
        assertTrue(nothing.stars == 5, "offline the music decides alone: ${nothing.score}")
        assertTrue(year.score > noYear.score && noYear.score > far.score, "${year.score} > ${noYear.score} > ${far.score}")
        assertTrue(NextRank.eraFit(2002, 0).isNaN() && NextRank.eraFit(0, 0).isNaN())
        assertEquals(1.0, NextRank.eraFit(2002, 2004)); assertTrue(NextRank.eraFit(1975, 2002) < 0.25)
        assertTrue(NextRank.eraFit(2002, 1975) > 0.5, "a later year is often just a reissue")
    }

    @Test fun nudgesAreBounded() {
        val s = heard(107.0, "9A", 7f)
        val plain = rate(s, Evidence(together = 0.4)).score
        fun d(e: Evidence) = rate(s, e).score - plain
        assertEquals(8f, d(Evidence(together = 0.4, taste = 5.0)), 0.11f, "taste can only nudge")
        assertEquals(-8f, d(Evidence(together = 0.4, taste = -5.0)), 0.11f)
        assertEquals(NextRank.MAX_SET.toFloat(), d(Evidence(together = 0.4, set = 9.0)), 0.11f)
        assertEquals(15f, d(Evidence(together = 0.4, mixedBefore = 3.0)), 0.11f)
        assertTrue(d(Evidence(together = 0.4, artistAgo = 1)) in -10.1f..-9.9f)
        assertTrue(d(Evidence(together = 0.4, artistAgo = 1)) < d(Evidence(together = 0.4, artistAgo = 3)))
        assertEquals(0f, d(Evidence(together = 0.4, artistAgo = 1, mixedBefore = 1.0)) - d(Evidence(together = 0.4, mixedBefore = 1.0)), 0.01f,
            "two they've mixed before are welcome whoever sings them")
        for (a in 6..50) assertTrue(d(Evidence(together = 0.4, artistAgo = a)) <= 0f)
    }

    @Test fun strengthFollowsThePlaceInTheLists() {
        fun radio(rank: Int) = 1.0 / (25 + rank)
        assertEquals(0.0, NextRank.strength(0.0))
        assertTrue(NextRank.strength(radio(1)) in 0.7..0.8)
        assertTrue(NextRank.strength(radio(1) + 0.6 / 26) > 0.85, "first in the radio and the mix")
        assertTrue(NextRank.strength(radio(10)) in NextRank.OFTEN..0.7)
        assertTrue(NextRank.strength(radio(49)) in NextRank.SOMETIMES..NextRank.OFTEN, "the end of the radio still goes with it")
        assertTrue(NextRank.strength(0.25 / 26) < NextRank.SOMETIMES, "only in a neighbour's radio says little")
        assertTrue(NextRank.strength(9.0) <= 1.0)
    }

    @Test fun moreInItsFavourNeverMeansLess() {
        val rnd = Random(4)
        repeat(3000) {
            val s = if (rnd.nextInt(4) == 0) null else heard(80 + rnd.nextDouble() * 60, if (rnd.nextInt(5) == 0) null else MusicalKey.fromIndex(rnd.nextInt(24)).camelot, 1 + 9 * rnd.nextFloat(), rnd.nextFloat())
            val e = Evidence(rnd.nextDouble(), rnd.nextInt(6), false, 1960 + rnd.nextInt(65), 1960 + rnd.nextInt(65), rnd.nextDouble(), rnd.nextInt(4), rnd.nextInt(6),
                rnd.nextDouble() * 2 - 1, "you like it", rnd.nextDouble())
            val r = rate(s, e)
            assertTrue(r.score in 0f..100f && r.stars in 1..5 && r.why.isNotBlank(), "$r")
            assertTrue(r.score <= NextRank.veto(s) + 0.06)
            assertEquals(r.stars, NextRank.stars(r.score.toDouble()))
            fun more(e2: Evidence, what: String) = assertTrue(rate(s, e2).score >= r.score, "$what: $e -> $e2")
            more(e.copy(together = minOf(1.0, e.together + 0.2)), "together")
            more(e.copy(set = minOf(1.0, e.set + 0.2)), "set")
            more(e.copy(taste = minOf(1.0, e.taste + 0.2)), "taste")
            more(e.copy(similarArtist = true), "similar artist")
            more(e.copy(mixedBefore = minOf(1.0, e.mixedBefore + 0.2)), "mixed before")
            more(e.copy(artistAgo = 0), "other artist")
            more(e.copy(year = e.nowYear), "same year")
        }
    }

    // ------------------------------------------------------------------ the line under the title

    @Test fun theLineNamesTheBestPoints() {
        assertEquals("Often played after Hot in Herre · same tempo · 8A → 9A",
            rate(heard(107.0, "9A"), Evidence(together = 0.9, year = 2002, nowYear = 2002)).why)
        assertEquals("You've mixed these two before · same tempo · same key 8A",
            rate(heard(107.0, "8A"), Evidence(together = 0.9, mixedBefore = 0.8)).why)
        assertEquals("Same era (2002) · a little more energy",
            rate(heard(113.0, null, 7f), Evidence(together = 0.1, year = 2002, nowYear = 2003)).why)
        assertEquals("Often played after Hot in Herre · same era (2002) · a little calmer",
            rate(heard(113.0, null, 5f), Evidence(together = 0.7, year = 2002, nowYear = 2003)).why)
        assertEquals("Goes with Hot in Herre · −2.0% tempo · 8A → 8B",
            rate(heard(107.0 / 0.98, "8B", conf = 0.8f).copy(keyInTune = true), Evidence(together = 0.45)).why)
        assertEquals("Often played after Hot in Herre", rate(null, Evidence(together = 0.8)).why)
        assertEquals("Not listened to yet", rate(null, Evidence()).why)
    }

    @Test fun theLineSaysWhatStandsInTheWay() {
        assertEquals("Often played after Hot in Herre, but the keys clash (8A → 2A)", rate(heard(107.0, "2A"), Evidence(together = 0.9)).why)
        assertEquals("Often played after Hot in Herre, but it needs +17.0% tempo", rate(heard(107.0 / 1.17, "8A"), Evidence(together = 0.9)).why)
        assertEquals("Often played after Hot in Herre, but it has no steady beat to sync", rate(heard(0.0, "8A"), Evidence(together = 0.9)).why)
        assertTrue(rate(heard(107.0, "2A"), Evidence(together = 0.0)).why.endsWith("but the keys clash (8A → 2A)"))
    }

    @Test fun theLineNamesTheSetAndTheUsersTaste() {
        val r = rate(heard(107.0, "8A"), Evidence(together = 0.7, setSongs = 2, set = 0.8, taste = 0.6, tasteWhy = "you like Ludacris"))
        assertTrue(r.why.startsWith("Often played after Hot in Herre"), r.why)
        assertTrue("same key 8A" in r.why || "goes with your last 3 songs" in r.why, r.why)
        val liked = rate(heard(112.0, "10B", 8f), Evidence(together = 0.2, taste = 0.8, tasteWhy = "you like Ludacris"))
        assertTrue("you like Ludacris" in liked.why.lowercase().replace("ludacris", "Ludacris"), liked.why)
        assertTrue(r.reasons.any { it.good && "songs you played before this one" in it.text }, "${r.reasons}")
        assertTrue(r.reasons.any { it.good && it.text == "You like Ludacris." }, "${r.reasons}")
        val not = rate(heard(107.0, "8A"), Evidence(together = 0.7, taste = -0.6, tasteWhy = "you often skip Ludacris"))
        assertFalse("skip" in not.why, "the line gives reasons to play it: ${not.why}")
        assertTrue(not.reasons.any { !it.good && "You often skip Ludacris" in it.text })
    }

    @Test fun namesThatEndASentence() {
        val e = Evidence(together = 0.9, taste = 0.5, tasteWhy = "you like The Notorious B.I.G.")
        val r = NextRank.rate(heard(107.0, "8A"), e, "Where Is the Love?")
        assertTrue(r.reasons.any { it.text == "You like The Notorious B.I.G." } && r.reasons.any { it.text == "On YouTube, people often play it after Where Is the Love?" }, "${r.reasons}")
        assertTrue(r.reasons.none { ".." in it.text || "?." in it.text })
    }

    @Test fun theLineIsShortAndPlain() {
        val rnd = Random(9)
        repeat(2000) {
            val s = if (rnd.nextInt(5) == 0) null else heard(70 + rnd.nextDouble() * 90, MusicalKey.fromIndex(rnd.nextInt(24)).camelot, 1 + 9 * rnd.nextFloat(), rnd.nextFloat())
            val r = rate(s, Evidence(rnd.nextDouble(), rnd.nextInt(6), rnd.nextBoolean(), 2000 + rnd.nextInt(6), 2002, rnd.nextDouble(), rnd.nextInt(4), rnd.nextInt(4),
                rnd.nextDouble() * 2 - 1, "you like Ludacris", if (rnd.nextInt(4) == 0) 1.0 else 0.0))
            assertTrue(r.why.length <= 100, "${r.why.length}: ${r.why}")
            assertTrue(r.why.count { it == '·' } <= 2, r.why)
            assertTrue(r.why[0].isUpperCase() || r.why[0].isDigit() || r.why[0] in "+−±", r.why)
            assertFalse("NaN" in r.why || "null" in r.why, r.why)
        }
    }

    @Test fun keyMatchShowsInTheLine() {
        val s = NextTrack.score(NowPlaying(seed, 0.0, keyLock = true), track("x", 107.0, "3A"))
        assertEquals("Often played after Hot in Herre · same tempo · fits shifted 1 semitone down", rate(s, Evidence(together = 0.9)).why)
        assertTrue(rate(s, Evidence(together = 0.9)).stars >= 4)
    }

    // ------------------------------------------------------------------ the list

    private class Item(val id: String, val rated: NextRank.Rated, val artist: String = id, val twist: Boolean = false)
    private fun item(id: String, score: Float, artist: String = id, twist: Boolean = false, heard: Boolean = true) =
        Item(id, NextRank.Rated(score, NextRank.stars(score.toDouble()), "", emptyList(), heard), artist, twist)
    private fun order(vararg x: Item) = NextRank.order(x.toList(), { it.rated }, { it.artist }, { it.twist }).map { it.id }

    @Test fun theSameArtistDoesntFillTheList() {
        assertEquals(listOf("n1", "x", "n2", "y", "n3"),
            order(item("n1", 90f, "nelly"), item("n2", 88f, "nelly"), item("n3", 86f, "nelly"), item("x", 85f), item("y", 80f)))
        // A much better song still wins, whoever sings it.
        assertEquals(listOf("n1", "n2", "x"), order(item("n1", 90f, "nelly"), item("n2", 88f, "nelly"), item("x", 60f)))
        assertEquals(listOf("a", "b"), order(item("a", 70f, ""), item("b", 69f, "")), "unknown artists aren't one artist")
    }

    @Test fun theBestTwistStaysInView() {
        val many = (1..8).map { item("s$it", 95f - it) }
        val out = order(*many.toTypedArray(), item("t1", 70f, twist = true), item("t2", 66f, twist = true))
        assertEquals("t1", out[NextRank.TWIST_SLOT])
        assertEquals("t2", out.last())
        // A twist that mixes badly, or hasn't been listened to, earns no place at the top.
        assertEquals("t1", order(*many.toTypedArray(), item("t1", 50f, twist = true)).last())
        assertEquals("t1", order(*many.toTypedArray(), item("t1", 70f, twist = true, heard = false)).last())
        // One that's better than that keeps its own place.
        assertEquals("t1", order(*many.toTypedArray(), item("t1", 99f, twist = true)).first())
    }

    @Test fun twistsAreRankedOnTheSameScale() {
        val line = "Twist: 70s disco at the same 107 BPM, 8A → 9A"
        val great = rate(heard(107.0, "8A"), Evidence(twist = line))
        val soSo = rate(heard(112.0, "9B", 8f), Evidence(twist = line))
        assertEquals(line, great.why)
        assertTrue(great.stars >= 3 && great.score > soSo.score + 5, "${great.score} vs ${soSo.score}")
        assertTrue(great.score > rate(heard(112.0, "9B", 8f), Evidence(together = 0.5)).score, "a twist that really fits beats a so-so companion")
        assertTrue(great.score < rate(heard(107.0, "8A"), Evidence(together = 0.9)).score, "but not a companion that fits as well")
    }

    @Test fun orderIsStableAndKeepsEverything() {
        val rnd = Random(2)
        repeat(200) {
            val items = (0 until 40).map { item("i$it", rnd.nextInt(0, 101).toFloat(), "a${rnd.nextInt(12)}", rnd.nextInt(6) == 0, rnd.nextInt(4) != 0) }
            val out = NextRank.order(items, { it.rated }, { it.artist }, { it.twist })
            assertEquals(items.map { it.id }.toSet(), out.map { it.id }.toSet()); assertEquals(items.size, out.size)
        }
        assertEquals(listOf("a", "b", "c"), order(item("a", 70f), item("b", 70f), item("c", 70f)))
        assertTrue(order().isEmpty())
        assertTrue(abs(NextRank.W_MIX + NextRank.W_TOGETHER + NextRank.W_ERA - 100) < 1e-9)
    }
}
