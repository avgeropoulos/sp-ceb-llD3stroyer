package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.NextRank
import com.mixdeck.engine.TrackProfile
import com.mixdeck.engine.TwistPlan
import com.mixdeck.engine.Twists
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** What the Suggested tab puts first and why: evidence, the set so far, the user's taste, and getting ready in the background. */
class NextSongsRankingTest {
    private val dir: File = Files.createTempDirectory("nextsongs_rank").toFile()
    private val store = TrackStore(File(dir, "lib"))
    private val suggester = Suggester(store) { _, _ -> throw IOException("no audio in tests") }
    private val cache = QuickCache(File(dir, "quick.json"))
    private val min = 60_000L

    private fun yt(id: String, title: String = "Song $id", artist: String = "Artist $id") = YtResult("https://www.youtube.com/watch?v=$id", id, title, artist, 200)
    private fun found(r: YtResult, strength: Double, sources: Int = 1, year: Int = 0) = Discovery.Found(r, strength, sources, year)

    /** A song already listened to, so nothing has to be fetched. */
    private fun heard(r: YtResult, bpm: Double = 120.0, key: String? = "8A", energy: Float = 6f) =
        cache.put(r.id, TrackProfile("yt_" + r.id, r.title, r.artist, bpm, key?.let { MusicalKey.fromCamelot(it) }, if (key == null) 0f else 0.8f, energy, null, 200.0))

    private fun saved(id: String, title: String, artist: String, bpm: Double = 120.0, key: String = "8A", energy: Float = 6f): Track {
        store.audioFile(id).writeBytes(ByteArray(4))
        return Track(id, title, artist, "file", 200.0, bpm, 0.0, -10.0, keyIndex = MusicalKey.fromCamelot(key)!!.index,
            keyConfidence = 0.8f, energy = energy, featuresVersion = Track.FEATURES_VERSION, gridVersion = Track.GRID_VERSION).also(store::save)
    }

    private val seed = saved("seed", "Hot in Herre", "Nelly")

    /** YouTube: [songs] go with the seed, [earlier] with the songs before it (by track id). */
    private inner class Finder(val songs: List<Discovery.Found>, val earlier: Map<String, List<Discovery.Found>> = emptyMap(),
        val tw: List<TwistSearch.Candidate> = emptyList()) : QuickFinder {
        val log = CopyOnWriteArrayList<String>()
        override fun companions(seed: Track): Discovery.Companions { log += "companions"; return Discovery.Companions(null, songs) }
        override fun earlier(t: Track, ask: Boolean): Discovery.Companions? { log += "earlier ${t.id} $ask"; return if (ask) earlier[t.id]?.let { Discovery.Companions(null, it) } else null }
        override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random): List<TwistSearch.Candidate> { log += "twists"; return tw }
    }

    private fun quick(fetch: (YtResult) -> Unit = { throw IOException("nothing to fetch") }) =
        QuickLook(File(dir, "cache"), decode = { _, _ -> throw IOException("no audio") }, parallel = 2, fetch = { r, _, _ -> fetch(r); 0.0 }, cache = cache)

    private val states = CopyOnWriteArrayList<NextSongs.State>()

    private fun songs(finder: QuickFinder, direction: Direction = Direction.KEEP, keyLock: Boolean = false, onDecks: Set<String> = setOf("seed"),
        clock: () -> Long = System::currentTimeMillis, quick: QuickLook = quick()) =
        NextSongs(store, suggester, seed, 0.0, onDecks, null, direction, quick, finder, Random(1), keyLock = keyLock, clock = clock) { states += it }

    private fun NextSongs.settle(): NextSongs.State {
        val until = System.currentTimeMillis() + 15_000
        while (System.currentTimeMillis() < until && !(states.isNotEmpty() && !state.busy && state.librarySize >= 0 && states.any { it.finding == null })) Thread.sleep(10)
        Thread.sleep(60)
        return state
    }

    private fun NextSongs.run(): NextSongs.State { start(); return settle() }
    private fun waitUntil(done: () -> Boolean) { val until = System.currentTimeMillis() + 10_000; while (System.currentTimeMillis() < until && !done()) Thread.sleep(10) }

    @Test fun whatPeoplePlayTogetherBeatsAStrangerThatFits() {
        val strong = yt("strong00001", "Yeah!", "Usher"); val stranger = yt("stranger001", "Whatever", "Nobody")
        heard(strong, 122.0, null); heard(stranger, 120.0, "8A")
        val n = songs(Finder(listOf(found(strong, 0.88, 3, 2004), found(stranger, 0.2))))
        val s = n.run(); n.close()
        assertEquals(listOf("strong00001", "stranger001"), s.youtube.map { it.r.id })
        assertTrue(s.youtube[0].rated.why.startsWith("Often played after Hot in Herre"), s.youtube[0].rated.why)
    }

    @Test fun libraryAndYouTubeAreRankedByTheSameRules() {
        saved("lib_strong", "Ride Wit Me", "Nelly's Friend", 121.0, "9A"); saved("lib_perfect", "Unrelated", "Stranger", 120.0, "8A")
        saved("lib_artist", "Another Hit", "Usher", 121.0, "9A")
        val n = songs(Finder(listOf(found(yt("up000000001", "Nelly's Friend - Ride Wit Me (Official Video)", "FriendVEVO"), 0.9, 3), found(yt("up000000002", "Yeah!", "Usher"), 0.7))))
        val s = n.run(); n.close()
        assertEquals("lib_strong", s.list.first().track.id, "known by name, whatever the upload: ${s.list.map { it.track.id to it.score }}")
        assertTrue(s.list.first().rated.why.startsWith("Often played after"), s.list.first().rated.why)
        assertTrue(s.list.first { it.track.id == "lib_artist" }.score > s.list.first { it.track.id == "lib_perfect" }.score - 6, "the artist goes with it")
        assertEquals(listOf("Yeah!"), s.youtube.map { it.r.title }, "a song on the device isn't a YouTube row, too")
    }

    @Test fun theSetSoFar() {
        val now = System.currentTimeMillis()
        for ((i, t) in listOf(saved("p1", "First", "Ludacris"), saved("p2", "Second", "Chingy"), saved("p3", "Third", "Ciara")).withIndex()) store.markPlayed(t.id, now - (16 - 4 * i) * min)
        store.markPlayed("seed", now)
        val all = yt("fitsall0001", "Fits All", "Some Band"); val one = yt("fitsone0001", "Fits One", "Other Band")
        val again = yt("again000001", "Same Artist", "Ciara"); val fresh = yt("fresh000001", "New Artist", "Newcomer")
        val played = yt("played00001", "Chingy - Second (Official Video)", "ChingyVEVO")
        for (r in listOf(all, one, again, fresh, played)) heard(r)
        val f = Finder(listOf(found(one, 0.6), found(all, 0.6), found(again, 0.6), found(fresh, 0.6), found(played, 0.9)),
            mapOf("p1" to listOf(found(all, 0.6)), "p2" to listOf(found(all, 0.6)), "p3" to listOf(found(all, 0.7), found(again, 0.5))))
        val n = songs(f); val s = n.run(); n.close()
        assertEquals("fitsall0001", s.youtube.first().r.id)
        assertTrue("goes with your last 4 songs" in s.youtube.first().rated.why, s.youtube.first().rated.why)
        assertEquals("again000001", s.youtube.last().r.id, "Ciara was on just before: held back")
        assertTrue(s.youtube.none { it.r.id == "played00001" }, "another upload of a song that was played")
        assertTrue(s.list.none { it.track.id.startsWith("p") }, "played songs stay out")
        // The first rows don't wait for the earlier songs' lists.
        val first = states.first { it.youtube.isNotEmpty() }
        assertTrue(first.youtube.none { "last 4 songs" in it.rated.why })
        assertTrue(f.log.indexOf("companions") < f.log.indexOf("earlier p3 true"))
        assertFalse("earlier seed true" in f.log)
    }

    @Test fun aNewEveningStartsANewSet() {
        val now = System.currentTimeMillis()
        store.markPlayed(saved("p1", "First", "Ludacris").id, now - 100 * min); store.markPlayed("seed", now)
        val r = yt("ludacris001", "Stand Up", "Ludacris"); heard(r)
        val f = Finder(listOf(found(r, 0.6)))
        val s = songs(f).let { n -> n.run().also { n.close() } }
        assertTrue(s.youtube.single().rated.reasons.none { "You played this artist" in it.text })
        assertTrue(f.log.none { it.startsWith("earlier p1") }, "not part of this set")
    }

    @Test fun pickingTeachesWhatWasPassedOver() {
        val a = yt("a0000000001", "One", "Usher"); val b = yt("b0000000001", "Two", "Ludacris"); val c = yt("c0000000001", "Three", "Ciara")
        for (r in listOf(a, b, c)) heard(r)
        val n = songs(Finder(listOf(found(a, 0.8), found(b, 0.7), found(c, 0.6)))); n.run()
        n.picked("b0000000001"); n.close()
        fun v(artist: String) = store.taste.verdict(Taste.Traits(SongName(Discovery.key(artist), "x"), artist)).value
        assertTrue(v("Ludacris") > 0); assertTrue(v("Usher") < 0, "above it and not taken"); assertEquals(0.0, v("Ciara"), "below it: not seen as refused")
    }

    @Test fun notForMeHidesTheSongForGood() {
        val a = yt("a0000000001", "One", "Usher"); val b = yt("b0000000001", "Two", "Ludacris")
        heard(a); heard(b); saved("lib1", "Mine", "Me")
        val f = Finder(listOf(found(a, 0.8), found(b, 0.7)))
        val n = songs(f); n.run()
        n.notForMe("a0000000001"); waitUntil { n.state.hidden != null }
        assertEquals("One", n.state.hidden); assertEquals(listOf("b0000000001"), n.state.youtube.map { it.r.id })
        n.undoNotForMe(); waitUntil { n.state.hidden == null }
        assertEquals(2, n.state.youtube.size, "taken back")
        n.notForMe("a0000000001"); waitUntil { n.state.hidden != null }
        n.notForMe("lib1"); waitUntil { n.state.hidden == "Mine" }
        assertTrue(n.state.list.isEmpty(), "songs on the device, too")
        n.close()
        val m = songs(f); val s = m.run(); m.close()
        assertEquals(listOf("b0000000001"), s.youtube.map { it.r.id }, "the next time as well")
        assertTrue(store.has("lib1"), "it's still in My songs")
    }

    @Test fun lookingWithoutTakingAnythingCountsALittle() {
        val a = yt("a0000000001", "One", "Usher"); heard(a)
        val t0 = System.currentTimeMillis(); var now = t0
        val n = songs(Finder(listOf(found(a, 0.8))), clock = { now }); n.run()
        now += 1000; n.close()
        val traits = Taste.Traits.of(a)
        assertEquals(0.0, store.taste.verdict(traits).value, "closed at once: not even looked at")
        now = t0
        val m = songs(Finder(listOf(found(a, 0.8))), clock = { now }); m.run()
        now += 20_000; m.close()
        assertTrue(store.taste.verdict(traits).value in -0.05..-0.0001)
    }

    @Test fun mixedBeforeComesBackWithAReason() {
        val a = yt("a0000000001", "One", "Usher"); val b = yt("b0000000001", "Two", "Ludacris")
        heard(a, 121.0); heard(b, 121.0)
        store.taste.mixed(Taste.Traits.of(seed), Taste.Traits.of(b))
        val s = songs(Finder(listOf(found(a, 0.8), found(b, 0.55)))).let { n -> n.run().also { n.close() } }
        assertEquals("b0000000001", s.youtube.first().r.id)
        assertTrue(s.youtube.first().rated.why.startsWith("You've mixed these two before"), s.youtube.first().rated.why)
    }

    @Test fun keyLockComparesTheRealKeys() {
        val r = yt("a0000000001", "One", "Usher"); heard(r, 113.2, "8A") // +6%: a semitone higher without key lock
        val f = Finder(listOf(found(r, 0.8)))
        val free = songs(f).let { n -> n.run().also { n.close() } }.youtube.single()
        val lock = songs(f, keyLock = true).let { n -> n.run().also { n.close() } }.youtube.single()
        assertEquals("3A", free.s!!.keyTo!!.camelot); assertEquals("8A", lock.s!!.keyTo!!.camelot)
        assertTrue(lock.rated.score > free.rated.score + 20)
    }

    // ------------------------------------------------------------------ ready before the tab opens

    @Test fun theTwistsForASongStayTheSameForAWhile() {
        val t1 = yt("twist000001", "Le Freak", "Chic"); heard(t1, 121.0, "9A")
        val f = Finder(emptyList(), tw = listOf(TwistSearch.Candidate(t1, Twists.bucket("disco")!!, "Chic")))
        val s = songs(f).let { n -> n.run().also { n.close() } }
        assertEquals("twist000001", s.youtube.single().r.id); assertTrue(s.youtube.single().twist!!.startsWith("Twist: 70s disco"))
        val again = songs(f).let { n -> n.run().also { n.close() } }
        assertEquals("twist000001", again.youtube.single().r.id)
        assertEquals(1, f.log.count { it == "twists" }, "not searched for again")
        // "Find twists" still brings others.
        val n = songs(f); n.run(); n.findTwists(); waitUntil { f.log.count { it == "twists" } == 2 }; n.close()
        assertEquals(2, f.log.count { it == "twists" })
    }

    @Test fun gettingReadyInTheBackgroundFillsTheCaches() {
        val ids = (1..14).map { yt("song%07d".format(it)) }
        val fetched = CopyOnWriteArrayList<String>(); val at = java.util.concurrent.atomic.AtomicInteger(); val most = java.util.concurrent.atomic.AtomicInteger()
        val q = QuickLook(File(dir, "cache"), decode = { _, _ -> kicks }, parallel = 2, fetch = { r, f, _ ->
            most.accumulateAndGet(at.incrementAndGet(), ::maxOf); Thread.sleep(15); f.writeText(r.id); fetched += r.id; at.decrementAndGet(); 0.0
        }, cache = cache)
        val f = Finder(ids.mapIndexed { i, r -> found(r, 0.9 - i * 0.03) })
        val reported = CopyOnWriteArrayList<NextSongs.State>()
        val b = NextSongs(store, suggester, seed, 0.0, setOf("seed"), null, Direction.KEEP, q, f, Random(1), background = true) { reported += it }
        b.start()
        waitUntil { fetched.size >= NextSongs.LIKE_AHEAD }
        Thread.sleep(150); b.close()
        assertEquals(NextSongs.LIKE_AHEAD, fetched.size); assertEquals(1, most.get(), "one at a time")
        assertEquals(ids.take(NextSongs.LIKE_AHEAD).map { it.id }, fetched.toList(), "the likeliest first")
        assertTrue(reported.isEmpty(), "nobody's watching")
        // The tab opens with those ranked, and only downloads the rest.
        val s = songs(f, quick = q).let { n -> n.run().also { n.close() } }
        assertEquals(NextSongs.LIKE_AHEAD, states.first { it.youtube.isNotEmpty() }.youtube.count { it.status == QuickBoard.Status.DONE })
        assertEquals(NextSongs.LIKE_FIRST, fetched.size)
        assertEquals(NextSongs.LIKE_FIRST, s.youtube.size)
    }

    @Test fun gettingReadyStopsWhenItShould() {
        val f = Finder((1..14).map { found(yt("song%07d".format(it)), 0.6) })
        var ok = true
        val fetched = CopyOnWriteArrayList<String>()
        val q = QuickLook(File(dir, "cache"), decode = { _, _ -> kicks }, fetch = { r, file, _ -> file.writeText(r.id); fetched += r.id; if (fetched.size == 3) ok = false; 0.0 }, cache = cache)
        val b = NextSongs(store, suggester, seed, 0.0, setOf("seed"), null, Direction.KEEP, q, f, Random(1), background = true, goOn = { ok }) { }
        b.start(); waitUntil { fetched.size >= 3 }; Thread.sleep(300); b.close()
        assertEquals(3, fetched.size, "the music stopped, or the phone left Wi-Fi")
    }

    @Test fun twoLooksAtOneSongShareTheDownload() {
        val fetched = CopyOnWriteArrayList<String>(); val go = CountDownLatch(1)
        fun look() = QuickLook(File(dir, "cache"), decode = { _, _ -> kicks }, fetch = { r, f, _ -> fetched += r.id; go.await(5, TimeUnit.SECONDS); f.writeText(r.id); 0.0 }, cache = cache)
        val r = yt("shared00001"); val got = CopyOnWriteArrayList<TrackProfile>()
        val ts = (1..3).map { kotlin.concurrent.thread { got += look().analyse(r) { false } } }
        waitUntil { fetched.isNotEmpty() }; Thread.sleep(100); go.countDown(); ts.forEach { it.join() }
        assertEquals(1, fetched.size); assertEquals(3, got.size)
        assertTrue(cache.looking.isEmpty())
        // A look that failed lets the next one try.
        val fail = QuickLook(File(dir, "cache"), decode = { _, _ -> kicks }, fetch = { _, _, _ -> throw IOException("403") }, cache = cache)
        assertTrue(runCatching { fail.analyse(yt("shared00002")) { false } }.isFailure)
        assertNull(cache.get("shared00002")); assertTrue(cache.looking.isEmpty())
        assertEquals("yt_shared00002", look().analyse(yt("shared00002")) { false }.id)
    }

    private val kicks = object : com.mixdeck.engine.Pcm {
        override val sampleRate = 22050
        override val frames = 12 * 22050
        override fun left(frame: Int): Float { val t = frame / 22050.0; val since = t % 0.5; return (0.8 * kotlin.math.exp(-since * 30) * kotlin.math.sin(2 * Math.PI * 60 * since)).toFloat() }
        override fun right(frame: Int) = left(frame)
    }

    @Test fun titlesAreShortInReasons() {
        assertEquals("Hot in Herre", NextMoment.short("Hot in Herre"))
        assertEquals("Everybody", NextMoment.short("Everybody (Backstreet's Back In Town)"))
        assertEquals("(I Can't Get No)…", NextMoment.short("(I Can't Get No) Satisfaction And More"))
        assertTrue(NextMoment.short("A".repeat(60)).length <= 27)
        assertEquals("Hot in Herre", NextMoment(Track("yt_x", "Nelly - Hot in Herre (Official Music Video)", "NellyVEVO", "https://www.youtube.com/watch?v=x"), null).title)
    }

    @Test fun ratesAreSensibleWithoutYouTube() {
        saved("fit", "Fits", "A", 120.0, "8A"); saved("clash", "Clashes", "B", 120.0, "2A")
        val f = object : QuickFinder {
            override fun companions(seed: Track): Discovery.Companions = throw IOException("offline")
            override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random): List<TwistSearch.Candidate> = throw IOException("offline")
        }
        val s = songs(f).let { n -> n.run().also { n.close() } }
        assertEquals(listOf("fit", "clash"), s.list.map { it.track.id })
        assertEquals(5, s.list[0].stars, "nothing is held against a song when YouTube can't be asked: ${s.list[0].score}")
        assertTrue(s.list[1].score <= NextRank.CLASH_CAP + 25)
        assertTrue(s.note!!.startsWith("Couldn't ask YouTube"), s.note)
    }
}
