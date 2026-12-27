package com.mixdeck

import com.mixdeck.engine.NextRank
import org.json.JSONArray
import org.json.JSONObject
import org.schabi.newpipe.extractor.NewPipe
import org.schabi.newpipe.extractor.downloader.Downloader
import org.schabi.newpipe.extractor.downloader.Request
import org.schabi.newpipe.extractor.downloader.Response
import org.schabi.newpipe.extractor.exceptions.ContentNotAvailableException
import org.schabi.newpipe.extractor.localization.Localization
import java.io.IOException
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.concurrent.thread
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** What speaks for each song, with YouTube Music played by a fake that answers in its format. */
class DiscoveryEvidenceTest {
    /** One line of a radio: a song ([album], [year]) or a video ([views]). */
    private class Line(val id: String, val title: String, val artist: String, val album: String = "", val year: Int = 0, val views: String = "", val length: String = "3:40")

    private val radios = HashMap<String, List<Line>>()
    private val tabs = HashMap<String, Pair<List<Line>, List<String>>>()
    private val asked = CopyOnWriteArrayList<String>()
    /** The videos can't be played here: YouTube's own pages say so. */
    private var blocked = false
    private var tabFails = false
    private var slowMs = 0L

    private fun runs(vararg s: String) = JSONObject().put("runs", JSONArray().apply { s.forEach { put(JSONObject().put("text", it)) } })
    private fun byline(l: Line) = if (l.views.isNotEmpty()) runs(l.artist, " • ", l.views, " • ", "3M likes")
        else runs(*listOfNotNull(l.artist, " • ", l.album, if (l.year > 0) " • " else null, if (l.year > 0) "${l.year}" else null).toTypedArray())

    private fun radio(id: String): JSONObject {
        val lines = radios[id].orEmpty()
        return JSONObject().put("tabs", JSONArray()
            .put(JSONObject().put("tabRenderer", JSONObject().put("content", JSONObject().put("playlistPanelRenderer", JSONObject().put("contents",
                JSONArray().apply {
                    for (l in lines) put(JSONObject().put("playlistPanelVideoRenderer", JSONObject().put("videoId", l.id).put("title", runs(l.title))
                        .put("longBylineText", byline(l)).put("lengthText", runs(l.length))
                        .put("navigationEndpoint", JSONObject().put("watchEndpoint", JSONObject().put("watchEndpointMusicSupportedConfigs", JSONObject()
                            .put("watchEndpointMusicConfig", JSONObject().put("musicVideoType", if (l.views.isEmpty()) "MUSIC_VIDEO_TYPE_ATV" else "MUSIC_VIDEO_TYPE_OMV")))))))
                })))))
            .put(JSONObject().put("tabRenderer", JSONObject().put("title", "Related").put("endpoint", JSONObject().put("browseEndpoint", JSONObject().put("browseId", "MPTR$id"))))))
    }

    private fun tab(id: String): JSONObject {
        val (songs, artists) = tabs[id] ?: (emptyList<Line>() to emptyList())
        fun shelf(title: String, contents: JSONArray) = JSONObject().put("musicCarouselShelfRenderer", JSONObject()
            .put("header", JSONObject().put("musicCarouselShelfBasicHeaderRenderer", JSONObject().put("title", runs(title)))).put("contents", contents))
        fun song(l: Line) = JSONObject().put("musicResponsiveListItemRenderer", JSONObject().put("playlistItemData", JSONObject().put("videoId", l.id))
            .put("flexColumns", JSONArray().apply { for (t in listOf(l.title, l.artist, l.album)) put(JSONObject().put("musicResponsiveListItemFlexColumnRenderer", JSONObject().put("text", runs(t)))) }))
        return JSONObject().put("shelves", JSONArray()
            .put(shelf("You might also like", JSONArray().apply { songs.forEach { put(song(it)) } }))
            .put(shelf("Other performances", JSONArray().put(song(Line("perf0000001", "Playing Now (Live)", "Seed Band")))))
            .put(shelf("Similar artists", JSONArray().apply { artists.forEach { put(JSONObject().put("musicTwoRowItemRenderer", JSONObject().put("title", runs(it)))) } })))
    }

    private val fake = object : Downloader() {
        override fun execute(request: Request): Response {
            val body = request.dataToSend()?.toString(Charsets.UTF_8).orEmpty()
            val url = request.url()
            fun ok(o: JSONObject) = Response(200, "OK", emptyMap(), o.toString(), url)
            val o = if (body.startsWith("{")) JSONObject(body) else JSONObject()
            if (url.startsWith("https://music.youtube.com/youtubei/v1/next")) {
                val id = o.getString("videoId")
                asked += "radio $id"
                if (slowMs > 0) Thread.sleep(slowMs)
                return ok(radio(id))
            }
            if (url.startsWith("https://music.youtube.com/youtubei/v1/browse")) {
                val id = o.getString("browseId").removePrefix("MPTR")
                asked += "tab $id"
                if (tabFails) throw IOException("cut off")
                return ok(tab(id))
            }
            if (url.startsWith("https://music.youtube.com/youtubei/v1/search") && o.optString("query") in found) {
                asked += "search ${o.getString("query")}"
                assertTrue(o.getString("params").isNotEmpty(), "songs only")
                return ok(songs(found[o.getString("query")]!!))
            }
            // The mix, the watch page and other searches: nothing, or "not available here".
            if (blocked) throw ContentNotAvailableException("not in your country")
            throw IOException("offline")
        }
    }

    /** YouTube Music's answers to a search for songs, as rows of title, "artist • album • length", plays. */
    private val found = HashMap<String, List<List<String>>>()
    private fun songs(rows: List<List<String>>) = JSONObject().put("musicShelfRenderer", JSONObject().put("contents", JSONArray().apply {
        for ((i, r) in rows.withIndex()) put(JSONObject().put("musicResponsiveListItemRenderer", JSONObject().put("playlistItemData", JSONObject().put("videoId", id("s", i)))
            .put("flexColumns", JSONArray().apply { for (t in r) put(JSONObject().put("musicResponsiveListItemFlexColumnRenderer", JSONObject().put("text", runs(t)))) })))
    }))

    private var hops = 0
    @BeforeTest fun play() {
        YouTube.init()
        NewPipe.init(fake, Localization("en", "US"))
        hops = Discovery.hops; Discovery.hops = 0
        Discovery.clearCache()
    }

    @AfterTest fun restore() {
        NewPipe.init(NewPipeDownloader, Localization("en", "US"))
        Discovery.hops = hops
        Discovery.clearCache()
    }

    private fun id(p: String, n: Int) = p + n.toString().padStart(11 - p.length, '0')
    private val words = listOf("Amber", "Birch", "Cedar", "Delta", "Ember", "Flint", "Grove", "Harbor", "Indigo", "Juniper", "Kestrel", "Lagoon",
        "Meadow", "Nectar", "Opal", "Pebble", "Quartz", "River", "Saffron", "Timber", "Umber", "Velvet", "Willow", "Yarrow", "Zephyr")

    /** A radio of [n] different songs by different artists, and the seed first. */
    private fun plain(seed: String, n: Int = 24, p: String = "r") = listOf(Line(seed, "Playing Now", "Seed Band", "First Album", 2002)) +
        (1..n).map { Line(id(p, it), "${words[(it - 1) % words.size]} Song", "${words[(it + 6) % words.size]} Trio $p", "Album $it", 2000 + it % 5) }

    private fun url(id: String) = "https://www.youtube.com/watch?v=$id"

    @Test fun theBylineSaysAlbumYearAndViews() {
        fun by(vararg s: String) = Discovery.Byline.of(s.toList())
        by("Nelly", " • ", "Nellyville", " • ", "2002").let { assertEquals(listOf<Any>("Nelly", "Nellyville", 2002, 0L), listOf(it.artist, it.album, it.year, it.views)) }
        by("Farruko", " • ", "346M views", " • ", "3M likes").let { assertEquals(listOf<Any>("Farruko", "", 0, 346_000_000L), listOf(it.artist, it.album, it.year, it.views)) }
        by("Usher", " & ", "Lil Jon", " • ", "1.2B views").let { assertEquals(1_200_000_000L, it.views); assertEquals("Usher & Lil Jon", it.artist) }
        by("Taylor Swift", " • ", "1989", " • ", "2014").let { assertEquals(2014, it.year, "the last year named is the year, an album can be called 1989") }
        by("Somebody").let { assertEquals("Somebody", it.artist); assertEquals(0, it.year) }
    }

    @Test fun playsAndViewsAreNumbers() {
        val nb = "\u00a0"
        assertEquals(258_000_000L, Discovery.count("258m${nb}plays")); assertEquals(1_900_000_000L, Discovery.count("1.9bn${nb}plays"))
        assertEquals(1_900_000_000L, Discovery.count("1.9B plays")); assertEquals(14_000L, Discovery.count("14K plays")); assertEquals(255L, Discovery.count("255 plays"))
        assertEquals(1_234_567L, Discovery.count("1,234,567 views")); assertEquals(346_000_000L, Discovery.count("346M views"))
        for (s in listOf("", "3:49", "Nellyville", "2002", "3M likes", "plays", "m plays")) assertNull(Discovery.count(s), s)
    }

    @Test fun aStyleIsItsWellKnownSongsInOrder() {
        val known = (1..18).map { listOf("Hit $it", "Band $it • Album $it • 3:${10 + it}", "${20 * it}M plays") }
        found["70s disco classics"] = listOf(listOf("70s Disco Classics", "DJ Nobody • Disco • 3:30", "14K plays"), listOf("Disco Megamix", "DJ Mix • Megamix • 1:10:59", "90M plays")) + known
        val l = Discovery.styleSongs("70s disco classics")
        assertEquals((1..15).map { "Hit $it" }, l.map { it.title }, "songs nobody knows and long mixes are out, and so is the end of the list")
        assertEquals("Band 1", l[0].artist); assertEquals(191L, l[0].durationSec); assertEquals(11, l[0].id.length)
        Discovery.styleSongs("70s disco classics")
        assertEquals(listOf("search 70s disco classics"), asked.toList(), "asked once")
        // Hardly any well-known song and no playlist to be had: better those found than nothing.
        found["polka"] = listOf(listOf("Polka", "Somebody • Polka • 2:50", "900 plays"), listOf("Beer Barrel Polka", "Band • Best Of • 2:40", "8M plays"))
        assertEquals(listOf("Beer Barrel Polka"), Discovery.styleSongs("polka").map { it.title })
        found["yodel"] = listOf(listOf("Yodel", "Somebody • Yodel • 2:50", "900 plays"))
        assertEquals(listOf("Yodel"), Discovery.styleSongs("yodel").map { it.title })
    }

    @Test fun aPlaylistHelpsOutWhereTheSearchKnowsLittle() {
        fun song(id: String, title: String) = YtResult("https://www.youtube.com/watch?v=$id", id, title, "Band $title", 200)
        val known = (1..8).map { song(id("k", it), "Known $it") }
        assertEquals(known, Discovery.styleOrder(known) { error("not asked: the search found enough") })
        val few = known.take(2)
        val listed = listOf(song("p0000000001", "Hardly Seen") to 80_000L, song("p0000000002", "Flowers") to 5_000_000L, few[1] to 4_000_000L,
            song("p0000000003", "Garage Megamix") to 9_000_000L, song("p0000000004", "Unsaid") to -1L, song("p0000000005", "Rewind") to 1_200_000L)
        assertEquals(listOf("Flowers", "Known 2", "Rewind", "Known 1", "Hardly Seen", "Unsaid"), Discovery.styleOrder(few) { listed }.map { it.title },
            "the list's known songs, the search's, then the rest; nothing twice, no long mixes")
        assertEquals(few, Discovery.styleOrder(few) { emptyList() })
    }

    @Test fun aChannelsOwnUploadsAreNoStyle() {
        assertTrue(Discovery.isAdvert(List(54) { "Euro Vibes ${it % 10}" }), "54 songs, 10 channels")
        assertTrue(Discovery.isAdvert(List(20) { "Dance Hits 2026" }))
        assertFalse(Discovery.isAdvert(List(47) { "Garage Act ${it % 43}" })); assertFalse(Discovery.isAdvert(List(127) { "Star ${it % 67}" }))
        assertFalse(Discovery.isAdvert(emptyList()))
    }

    @Test fun aGreatestHitsYearIsNotTheSongsYear() {
        for (a in listOf("Greatest Hits", "The Very Best of Fleetwood Mac", "Ta Kalitera", "Οι Μεγαλύτερες Επιτυχίες", "Now 80s Hits", "Vacances & tubes 2022", "Classics Vol. 2"))
            assertTrue(Discovery.isCollection(a), a)
        for (a in listOf("Nellyville", "Rumours", "Discovery", "Un Verano Sin Ti", "Confessions (Expanded Edition)", "Whitney", "")) assertFalse(Discovery.isCollection(a), a)
    }

    @Test fun strengthYearAndAlbumComeWithEachSong() {
        radios["seed0000001"] = plain("seed0000001").toMutableList().also {
            it[3] = Line("r0000000003", "Cedar Song", "Juniper Trio r", "Greatest Hits", 2015)
            it += Line("clip0000009", "Popular Clip", "Clip Band", views = "12M views")
        }
        tabs["seed0000001"] = listOf(Line("r0000000005", "Ember Song", "Lagoon Trio r"), Line("t0000000001", "Only In The Tab", "Tab Band", "Tab Album")) to listOf("Lagoon Trio r", "Somebody Else")
        val c = Discovery.companions(url("seed0000001"))
        assertEquals(2002, c.year); assertEquals("First Album", c.seed!!.album)
        assertEquals(listOf("Lagoon Trio r", "Somebody Else"), c.similarArtists)
        assertTrue(c.songs.none { it.r.id == "seed0000001" })
        val first = c.songs.first { it.r.id == "r0000000001" }
        assertEquals(NextRank.strength(1 / 26.0), first.strength, 1e-9, "first in the radio, nowhere else")
        assertEquals(1, first.sources); assertEquals(2001, first.year); assertEquals("Album 1", first.album)
        val both = c.songs.first { it.r.id == "r0000000005" }
        assertEquals(2, both.sources, "the radio and the Related tab agree")
        assertTrue(both.similarArtist); assertFalse(first.similarArtist)
        assertTrue(both.strength > c.songs.first { it.r.id == "r0000000004" }.strength, "agreement moves a song up")
        assertEquals(0, c.songs.first { it.r.id == "r0000000003" }.year, "a compilation's year isn't the song's")
        assertEquals(12_000_000L, c.songs.first { it.r.id == "clip0000009" }.views)
        assertTrue(c.songs.first { it.r.id == "t0000000001" }.strength < 0.4, "only in the tab: weak")
        assertEquals(c.songs.map { it.strength }.sortedDescending(), c.songs.map { it.strength }, "best first")
        assertTrue(c.songs.all { it.strength > 0 && it.strength < 1 })
        assertEquals(2001, Discovery.yearOf("r0000000001")); assertEquals(2002, Discovery.yearOf("seed0000001")); assertEquals(0, Discovery.yearOf("nobody00000"))
        // The simple call still gives the plain list.
        assertEquals(c.songs.take(10).map { it.r }, Discovery.related(url("seed0000001"), 10))
    }

    @Test fun theEarliestYearOfTheUploadsCounts() {
        radios["seed0000002"] = plain("seed0000002") + Line("w0000000001", "Amber Song", "Harbor Trio r", "Album 1 (Deluxe)", 2016) + Line("w0000000002", "Birch Song", "Indigo Trio r", "Early Album", 1999)
        val c = Discovery.companions(url("seed0000002"))
        assertEquals(2001, c.songs.first { it.r.title == "Amber Song" }.year, "a reissue is always later")
        assertEquals(1999, c.songs.first { it.r.title == "Birch Song" }.year)
    }

    @Test fun usualYearNeedsMostSongsFromOneTime() {
        fun f(y: Int) = Discovery.Found(YtResult("", "x$y", "", "", 0), year = y)
        assertEquals(2002, Discovery.usualYear(listOf(2001, 2002, 2002, 2003, 2004, 1985).map(::f)))
        assertEquals(0, Discovery.usualYear(listOf(1965, 1980, 1995, 2005, 2020).map(::f)), "from all over: no year")
        assertEquals(0, Discovery.usualYear(listOf(2001, 2002, 0, 0).map(::f)), "too few to say")
    }

    @Test fun twoCallersShareOneRequestAndTheRadioComesFromTheFullAnswer() {
        radios["seed0000003"] = plain("seed0000003")
        slowMs = 150
        val got = CopyOnWriteArrayList<Int>()
        (1..4).map { thread { got += Discovery.companions(url("seed0000003")).songs.size } }.forEach { it.join() }
        assertEquals(1, asked.count { it == "radio seed0000003" }, "asked once: $asked")
        assertEquals(1, got.toSet().size)
        Discovery.radio(url("seed0000003"))
        assertEquals(1, asked.count { it == "radio seed0000003" }, "a song played earlier needs no new request")
    }

    @Test fun aSongPlayedEarlierCostsOneRequest() {
        radios["seed0000004"] = plain("seed0000004")
        assertNull(Discovery.radio(url("seed0000004"), ask = false), "not known yet")
        assertTrue(asked.isEmpty())
        val r = Discovery.radio(url("seed0000004"))!!
        assertTrue(r.songs.size >= 20); assertEquals(2002, r.year)
        assertEquals(listOf("radio seed0000004"), asked.toList())
        assertTrue(Discovery.radio(url("seed0000004"), ask = false) === r)
        Discovery.radio(url("seed0000004"))
        assertEquals(1, asked.size, "and only once")
    }

    @Test fun halfAnAnswerIsAskedForAgainSooner() {
        radios["seed0000005"] = plain("seed0000005")
        tabFails = true
        val part = Discovery.cachePartMs
        try {
            Discovery.cachePartMs = 0
            assertFalse(Discovery.companions(url("seed0000005")).complete)
            Discovery.companions(url("seed0000005"))
            assertEquals(2, asked.count { it == "radio seed0000005" })
        } finally { Discovery.cachePartMs = part }
    }

    /** YouTube Music answers for a blocked video, too: with a real radio, or with whatever is popular here. */
    @Test fun aBlockedVideosRadioIsKeptOnlyWhenItsAboutTheSong() {
        blocked = true
        radios["seed0000006"] = plain("seed0000006", p = "p")                                         // whatever is popular here
        radios["seed0000007"] = plain("seed0000007", p = "q") + Line("own00000001", "Another One", "Seed Band", "First Album", 2002)
        radios["seed0000007"] = radios["seed0000007"]!!.toMutableList().also { it.add(4, it.removeAt(it.size - 1)) }
        runCatching { Discovery.companions(url("seed0000006")) }.onSuccess { assertTrue(it.songs.isEmpty(), "songs that are only popular here aren't companions: ${it.songs.take(3)}") }
        val c = Discovery.companions(url("seed0000007"))
        assertTrue(c.songs.size >= 20, "the artist is in it: a real radio")
        assertTrue(c.songs.first().strength > 0.6)
    }

    @Test fun offlineIsAnErrorNotAnEmptyList() {
        NewPipe.init(object : Downloader() { override fun execute(request: Request): Response = throw IOException("offline") }, Localization("en", "US"))
        val e = runCatching { Discovery.companions(url("seed0000008")) }.exceptionOrNull()
        assertTrue(e is IOException, "$e")
        assertTrue(asked.isEmpty())
    }
}
