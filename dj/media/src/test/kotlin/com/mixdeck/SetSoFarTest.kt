package com.mixdeck

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class SetSoFarTest {
    private val min = 60_000L
    private val now = 1_000_000_000L
    private fun ago(minutes: Int) = now - minutes * min

    @Test fun theSetIsWhatWasPlayedWithoutALongPause() {
        val h = listOf("d" to ago(1), "c" to ago(5), "b" to ago(9), "a" to ago(13), "yesterday" to ago(60 * 20))
        assertEquals(listOf("c", "b", "a"), SetSoFar.before(h, "d", now), "the playing song isn't one of the earlier ones")
        assertEquals(listOf("d", "c", "b", "a"), SetSoFar.before(h, "new", now), "a song not in the history yet")
        // 50 minutes of silence: a new set starts.
        assertEquals(listOf("c"), SetSoFar.before(listOf("d" to ago(1), "c" to ago(5), "b" to ago(56), "a" to ago(60)), "d", now))
        assertEquals(emptyList(), SetSoFar.before(listOf("d" to ago(90)), "e", now), "MixDeck was opened after a long break")
        assertEquals(emptyList(), SetSoFar.before(emptyList(), null, now))
    }

    @Test fun aLongSetLooksBackThreeHours() {
        val h = (1..80).map { "s$it" to ago(it * 4) }
        assertEquals(45, SetSoFar.before(h, null, now).size)
    }

    @Test fun songsThatGoWithSeveralOfTheLastOnesFitBest() {
        val all = SetSoFar.fit(listOf(0.7, 0.7, 0.7))
        val last = SetSoFar.fit(listOf(0.7, 0.0, 0.0))
        val oldest = SetSoFar.fit(listOf(0.0, 0.0, 0.7))
        assertEquals(0.7, all, 1e-9)
        assertTrue(all > last && last > oldest && oldest > 0, "$all $last $oldest")
        assertEquals(0.0, SetSoFar.fit(emptyList()))
        assertEquals(0.0, SetSoFar.fit(listOf(Double.NaN, Double.NaN)), "nothing asked yet: no effect")
        assertEquals(0.6, SetSoFar.fit(listOf(Double.NaN, 0.6)), 1e-9, "only what's known counts")
        assertEquals(SetSoFar.fit(listOf(0.5, 0.5, 0.5)), SetSoFar.fit(listOf(0.5, 0.5, 0.5, 0.9)), 1e-9, "three songs back at most")
    }

    private fun yt(title: String, artist: String) = YtResult("https://www.youtube.com/watch?v=x", "id" + (title + artist).hashCode(), title, artist, 200)

    @Test fun aSongHasOneNameWhateverTheUpload() {
        val a = SongName.of(yt("Nelly - Hot In Herre (Official Music Video)", "NellyVEVO"))
        val b = SongName.of(yt("Hot in Herre", "Nelly"))
        assertTrue(a.same(b), "$a $b"); assertEquals(a.key, b.key)
        assertTrue(SongName.of(yt("One More Time (Radio Edit)", "Daft Punk")).same(SongName.of(yt("Daft Punk - One More Time (Official Video)", "Daft Punk"))))
        assertTrue(SongName.of(yt("Dreams (2004 Remaster)", "Fleetwood Mac")).same(SongName.of(yt("Dreams", "Fleetwood Mac"))))
        assertFalse(SongName.of(yt("Infinity (Klaas Remix)", "Guru Josh Project")).same(SongName.of(yt("Infinity", "Guru Josh Project"))), "a remix is another song")
        assertFalse(SongName.of(yt("Yeah!", "Usher")).same(SongName.of(yt("Yeah!", "50 Cent"))))
        assertEquals(a.artist, SongName.of(yt("Dilemma", "Nelly & Kelly Rowland")).artist, "whose song it is, not who's on it")
        val t = Track("yt_abc", "Nelly - Hot in Herre", "NellyVEVO", "https://www.youtube.com/watch?v=abc", 200.0)
        assertTrue(SongName.of(t).same(b))
    }
}
