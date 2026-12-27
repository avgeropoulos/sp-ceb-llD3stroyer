package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.NextRank
import org.json.JSONObject
import java.io.File
import java.nio.file.Files
import kotlin.math.abs
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** What MixDeck learns from simulated users. */
class TasteTest {
    private val day = 24 * 3600_000L
    private var now = 1_700_000_000_000L
    private val dir: File = Files.createTempDirectory("taste").toFile()
    private val file = File(dir, "taste.json")
    private fun taste() = Taste(file) { now }

    private var n = 0
    private fun song(artist: String, title: String = "Song ${n++}", year: Int = 0, tempo: Double = Double.NaN, key: Double = Double.NaN,
        energy: Double = Double.NaN, style: String? = null) = Taste.Traits(SongName(artist.lowercase(), title.lowercase()), artist, year, style, tempo, key, energy)

    /** Points a verdict moves a suggestion by. */
    private fun points(v: Taste.Verdict) = v.value * NextRank.MAX_TASTE

    @Test fun lovesOneArtist() {
        val t = taste()
        val fresh = song("Ludacris")
        assertEquals(0.0, t.verdict(fresh).value); assertNull(t.verdict(fresh).why)
        repeat(6) { t.picked(song("Ludacris"), passedOver = listOf(song("Usher"), song("Ciara"))); t.played(song("Ludacris")); now += 2 * day }
        val v = t.verdict(song("Ludacris"))
        assertTrue(points(v) in 3.0..5.5, "clear, but only a nudge: ${points(v)}")
        assertEquals("you like Ludacris", v.why)
        assertEquals(0.0, t.verdict(song("Outkast")).value, 1e-9, "says nothing about others")
        assertTrue(points(t.verdict(song("Usher"))) in -1.5..-0.3, "passed over a few times: a little less")
    }

    @Test fun hatesOneArtist() {
        val t = taste()
        repeat(5) { t.picked(song("Usher"), passedOver = listOf(song("Pitbull"))) }
        val before = points(t.verdict(song("Pitbull")))
        t.notForMe(song("Pitbull", "Timber"))
        t.dropped(song("Pitbull", "Hotel Room"))
        val v = t.verdict(song("Pitbull"))
        assertTrue(points(v) < -2.5 && points(v) < before, "${points(v)}")
        assertEquals("you often pass over Pitbull", v.why)
        assertTrue(t.isHidden(SongName("pitbull", "timber"))); assertFalse(t.isHidden(SongName("pitbull", "hotel room")))
    }

    @Test fun oneSongIsntEnoughToSayYouLikeSomebody() {
        val t = taste()
        val a = song("Ludacris", "Stand Up", 2003, style = "disco")
        t.picked(a); t.played(a); t.mixed(song("Nelly", "Hot in Herre"), a)
        assertTrue(points(t.verdict(song("Ludacris"))) > 1); assertNull(t.verdict(song("Ludacris")).why, "it counts, but claims nothing yet")
        assertNull(t.verdict(song("Someone", style = "disco")).why)
        assertEquals("you've played it before", t.verdict(a).why)
        val b = song("Ludacris", "Money Maker"); t.picked(b); t.played(b)
        assertEquals("you like Ludacris", t.verdict(song("Ludacris")).why)
        t.notForMe(song("Pitbull", "Timber"))
        assertEquals("you passed over Pitbull before", t.verdict(song("Pitbull")).why, "once isn't often")
        t.notForMe(song("Pitbull", "Hotel Room"))
        assertEquals("you often pass over Pitbull", t.verdict(song("Pitbull")).why)
    }

    @Test fun aFewEventsDontSwingIt() {
        val t = taste()
        t.picked(song("Usher", year = 2004, tempo = 0.08, key = 0.2))
        assertTrue(abs(points(t.verdict(song("Usher", year = 2004)))) < 1.5, "one pick: ${points(t.verdict(song("Usher", year = 2004)))}")
        assertTrue(abs(points(t.verdict(song("Someone", tempo = 0.08)))) < 0.8)
        assertNull(t.verdict(song("Someone", tempo = 0.08)).why, "too little to mention")
    }

    /** Each list offers songs all over; [choose] takes one of them. */
    private fun sets(t: Taste, times: Int, seed: Int = 1, choose: (List<Taste.Traits>, Random) -> Int) {
        val r = Random(seed)
        repeat(times) {
            val list = List(8) { song("Artist ${r.nextInt(1000)}", tempo = listOf(0.004, 0.02, 0.045, 0.08, 0.14)[r.nextInt(5)],
                key = listOf(0.1, 0.45, 0.7, 1.0)[r.nextInt(4)], energy = r.nextDouble(-2.0, 2.0)) }
            val i = choose(list, r)
            t.picked(list[i], list.take(i), list.drop(i + 1).take(2))
            now += day / 4
        }
    }

    @Test fun alwaysPicksSmallTempoChanges() {
        val t = taste()
        sets(t, 25) { l, _ -> l.indices.minBy { l[it].tempo } }
        val small = t.verdict(song("New", tempo = 0.004)); val big = t.verdict(song("New", tempo = 0.08))
        assertTrue(points(small) > 0.8, "small: ${points(small)}"); assertEquals("you like small tempo changes", small.why)
        assertTrue(points(big) < -1.5, "big: ${points(big)}"); assertEquals("you rarely pick this much tempo change", big.why)
    }

    @Test fun likesBigTempoChangesAndFarKeys() {
        val t = taste()
        sets(t, 25) { l, _ -> l.indices.maxBy { l[it].tempo - 0.05 * l[it].key } }
        assertTrue(points(t.verdict(song("New", tempo = 0.08))) > points(t.verdict(song("New", tempo = 0.004))))
    }

    @Test fun someoneWhoTakesWhateverComesHasNoOpinion() {
        for (seed in 1..5) {
            val t = Taste(null) { now }
            sets(t, 60, seed) { l, r -> r.nextInt(l.size) }
            for (x in listOf(0.004, 0.02, 0.045, 0.08)) assertTrue(abs(points(t.verdict(song("New", tempo = x)))) < 1.3, "seed $seed, tempo $x: ${points(t.verdict(song("New", tempo = x)))}")
            for (x in listOf(0.1, 0.45, 0.7, 1.0)) assertTrue(abs(points(t.verdict(song("New", key = x)))) < 1.3, "seed $seed, key $x: ${points(t.verdict(song("New", key = x)))}")
        }
    }

    @Test fun keepsToAnEraAndAStyle() {
        val t = taste()
        repeat(12) { t.picked(song("A$it", year = 2000 + it % 8), passedOver = listOf(song("B$it", year = 1985))); t.played(song("A$it", year = 2003)) }
        assertEquals("you like the 2000s", t.verdict(song("New", year = 2006)).why)
        assertTrue(points(t.verdict(song("New", year = 2006))) in 1.0..3.0)
        assertTrue(points(t.verdict(song("New", year = 1984))) < 0)
        repeat(6) { t.picked(song("D$it", style = "disco")) }
        assertEquals("you like 70s disco", t.verdict(song("New", style = "disco")).why)
    }

    @Test fun energyTasteStaysOutWhenTheDirectionIsChosen() {
        val t = taste()
        sets(t, 30) { l, _ -> l.indices.maxBy { l[it].energy } }
        val up = song("New", energy = 1.8)
        assertTrue(points(t.verdict(up)) > 0.5); assertEquals("you like to build up", t.verdict(up).why)
        assertEquals(0.0, t.verdict(up, Direction.DOWN).value); assertEquals(0.0, t.verdict(up, Direction.UP).value)
    }

    @Test fun oldEventsFade() {
        val t = taste()
        repeat(10) { t.picked(song("Ludacris")) }
        val fresh = points(t.verdict(song("Ludacris")))
        now += 45 * day
        val later = points(t.verdict(song("Ludacris")))
        now += 365 * day
        val gone = points(t.verdict(song("Ludacris")))
        assertTrue(later < 0.8 * fresh && later > 0.4 * fresh, "$fresh → $later after 45 days")
        assertTrue(gone < 0.1, "$gone after a year")
        // New habits win over old ones quickly.
        repeat(5) { t.dropped(song("Ludacris")) }
        assertTrue(points(t.verdict(song("Ludacris"))) < -2)
    }

    @Test fun itNeverMovesASongMoreThanItsPoints() {
        val t = taste()
        val fav = song("Fan", "One", 2003, 0.004, 1.0, 1.0, "disco")
        repeat(500) { t.picked(fav, passedOver = List(8) { song("Other", "Two", 1975, 0.2, 0.0, -2.0, "funk") }); t.played(fav); t.mixed(song("X"), fav) }
        repeat(100) { t.notForMe(song("Other", "Two", 1975, 0.2, 0.0, -2.0, "funk")) }
        assertEquals(1.0, t.verdict(fav).value); assertEquals(-1.0, t.verdict(song("Other", "Two", 1975, 0.2, 0.0, -2.0, "funk")).value)
        val e = NextRank.Evidence(together = 0.5)
        val plain = NextRank.rate(null, e, "X").score
        assertEquals(plain + NextRank.MAX_TASTE.toFloat(), NextRank.rate(null, e.copy(taste = 1.0), "X").score, 0.11f)
        assertEquals(plain - NextRank.MAX_TASTE.toFloat(), NextRank.rate(null, e.copy(taste = -1.0), "X").score, 0.11f)
    }

    @Test fun pairsMixedBeforeAreRemembered() {
        val t = taste()
        val a = song("Nelly", "Hot in Herre"); val b = song("Usher", "Yeah!")
        assertEquals(0.0, t.mixedBefore(a.name, b.name))
        t.mixed(a, b)
        assertEquals(0.8, t.mixedBefore(a.name, b.name), 1e-9)
        assertEquals(0.4, t.mixedBefore(b.name, a.name), 1e-9, "the other way round: half as sure")
        t.mixed(a, b)
        assertEquals(1.0, t.mixedBefore(a.name, b.name))
        now += 120 * day
        assertEquals(0.8, t.mixedBefore(a.name, b.name), 0.01)
        now += 600 * day
        assertTrue(t.mixedBefore(a.name, b.name) < 0.1)
    }

    @Test fun notForMeHidesAndCanBeTakenBack() {
        val t = taste()
        val s = song("Pitbull", "Timber", 2013)
        repeat(3) { t.picked(song("Pitbull", year = 2012)) }
        val before = t.verdict(s).value
        t.notForMe(s)
        assertTrue(t.isHidden(s.name)); assertTrue(t.verdict(s).value < before)
        t.undoNotForMe(s)
        assertFalse(t.isHidden(s.name)); assertEquals(before, t.verdict(s).value, 1e-9)
        t.undoNotForMe(s)
        assertEquals(before, t.verdict(s).value, 1e-9, "taking it back twice changes nothing")
        t.notForMe(s); t.picked(s)
        assertFalse(t.isHidden(s.name), "picked after all")
    }

    @Test fun songsShownAgainAndAgainWithoutBeingTakenSink() {
        val t = taste()
        val s = song("Someone", "Always There")
        t.shown(listOf(s))
        assertTrue(points(t.verdict(s)) in -0.3..-0.01)
        repeat(12) { t.shown(listOf(s)) }
        assertTrue(points(t.verdict(s)) in -2.0..-0.8, "${points(t.verdict(s))}")
        assertEquals(0.0, t.verdict(song("Someone")).value, "the artist isn't to blame")
    }

    // ------------------------------------------------------------------ the file

    @Test fun survivesARestart() {
        val t = taste()
        sets(t, 20) { l, _ -> l.indices.minBy { l[it].tempo } }
        repeat(5) { t.picked(song("Ludacris", year = 2003)); t.mixed(song("Nelly", "Hot in Herre"), song("Usher", "Yeah!")) }
        t.notForMe(song("Pitbull", "Timber"))
        t.flush()
        val u = taste()
        for (s in listOf(song("Ludacris", year = 2005, tempo = 0.004, key = 1.0, energy = 0.0), song("Pitbull"), song("New", tempo = 0.08)))
            assertEquals(t.verdict(s).value, u.verdict(s).value, 0.002, "$s")
        assertEquals("you like Ludacris", u.verdict(song("Ludacris")).why)
        assertEquals(1.0, u.mixedBefore(SongName("nelly", "hot in herre"), SongName("usher", "yeah!")))
        assertTrue(u.isHidden(SongName("pitbull", "timber")))
    }

    @Test fun aBrokenOrOlderFileIsNoProblem() {
        for ((i, bad) in listOf("", "{not json", "[]", "null", "{\"v\":1}", "{\"v\":1,\"artists\":[1,2],\"tempo\":{\"taken\":[1]},\"pairs\":7}").withIndex()) {
            val f = File(dir, "bad$i.json").apply { writeText(bad) }
            val t = Taste(f) { now }
            assertEquals(0.0, t.verdict(song("Ludacris", tempo = 0.01)).value, bad)
            t.picked(song("Ludacris")); t.flush()
            assertTrue(points(Taste(f) { now }.verdict(song("Ludacris"))) > 0, "it goes on from there: $bad")
        }
        // Only what an early version knew, with entries that make no sense, and something from a later version.
        file.writeText("""{"v":1,"artists":{"ludacris":[6,0,$now,"Ludacris"],"broken":["x",-3],"usher":[1e99,0,$now],"nobody":[]},"later":{"x":1}}""")
        val t = taste()
        assertEquals("you like Ludacris", t.verdict(song("Ludacris")).why)
        assertEquals(0.0, t.verdict(song("broken")).value); assertEquals(0.0, t.verdict(song("usher")).value)
    }

    @Test fun theFileStaysSmall() {
        val t = taste()
        val long = "a long artist name with words"
        for (i in 1..3000) {
            val a = song("$long $i", "a fairly long song title number $i", 1950 + i % 70, 0.02, 0.5, 0.0, "disco")
            t.picked(a); t.mixed(song("$long ${i + 7}", "another long title $i"), a)
            if (i % 5 == 0) t.notForMe(song("hidden $i"))
            now += 60_000
        }
        t.flush()
        assertTrue(file.length() < 160_000, "${file.length()} bytes")
        val o = JSONObject(file.readText())
        assertTrue(o.getJSONObject("artists").length() <= Taste.MAX_ARTISTS); assertTrue(o.getJSONObject("songs").length() <= Taste.MAX_SONGS)
        assertTrue(o.getJSONObject("pairs").length() <= Taste.MAX_PAIRS); assertTrue(o.getJSONObject("hidden").length() <= Taste.MAX_HIDDEN)
        assertTrue(points(t.verdict(song("$long 3000"))) > 0, "the newest stays")
        assertTrue(dir.listFiles()!!.none { it.name.endsWith(".tmp") })
    }

    @Test fun favouritesStayWhenItsFull() {
        val t = taste()
        repeat(8) { t.picked(song("Ludacris")) }
        for (i in 1..2000) t.picked(song("Passing $i"))
        assertTrue(points(t.verdict(song("Ludacris"))) > 2, "liked for real: kept over artists picked once")
    }

    @Test fun oneTastePerFileForTheWholeApp() {
        val a = TrackStore(dir); val b = TrackStore(dir)
        assertTrue(a.taste === b.taste)
        a.taste.notForMe(song("Pitbull", "Timber"))
        assertTrue(b.taste.isHidden(SongName("pitbull", "timber")))
    }
}
