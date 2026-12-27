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
        clock: () -> Long = System::currentTimeMillis, quick: QuickLook = quick(), seed: Track = this.seed) =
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
        val unlisted = "YouTube doesn't list it among the songs to play after Hot in Herre."
        assertEquals(listOf("lib_perfect", "lib_artist").sorted(), s.list.filter { r -> r.rated.reasons.any { it.text == unlisted } }.map { it.track.id }.sorted(), "what they lack is said")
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

    @Test fun theSongMixedAfterItBeforeGoesOnTop() {
        val worked = saved("worked", "Work It", "Missy Elliott", 120.6, "9A"); val also = saved("also", "Also Good", "Someone", 122.0, "9A", energy = 4.5f)
        saved("other", "Perfect", "Stranger", 120.0, "8A")
        val from = Taste.Traits.of(seed)
        store.taste.played(Taste.Traits.of(worked)); store.taste.picked(Taste.Traits.of(worked)); store.taste.mixed(from, Taste.Traits.of(worked))
        store.taste.mixed(from, Taste.Traits.of(also))
        val n = songs(Finder(listOf(found(yt("up000000001"), 0.8)))); val s = n.run()
        assertEquals("worked", s.again?.track?.id, "of the two, the one that fits best")
        assertTrue(s.again!!.rated.why.startsWith("You've mixed these two before"), s.again!!.rated.why)
        assertFalse("played it before" in s.again!!.rated.why || s.again!!.rated.reasons.any { "played it before" in it.text }, "said once: ${s.again!!.rated.why}")
        assertFalse("you like" in s.again!!.rated.why, "one song isn't enough to say that: ${s.again!!.rated.why}")
        assertEquals(setOf("also", "other"), s.list.map { it.track.id }.toSet(), "the others stay in the list")
        // "Not for me" works there, too: the other one takes its place.
        n.notForMe("worked"); waitUntil { n.state.again?.track?.id == "also" }
        assertEquals("also", n.state.again?.track?.id); assertEquals("Work It", n.state.hidden)
        n.undoNotForMe(); waitUntil { n.state.again?.track?.id == "worked" }
        assertEquals("worked", n.state.again?.track?.id)
        n.close()
    }

    @Test fun theListNeverLooksFinishedWhileYouTubeIsBeingAsked() {
        saved("fit", "Fits", "Somebody", 120.0, "8A")
        val asked = CountDownLatch(1); val go = CountDownLatch(1); val r = yt("a0000000001"); heard(r)
        val slow = object : QuickFinder {
            override fun companions(seed: Track): Discovery.Companions { asked.countDown(); go.await(10, TimeUnit.SECONDS); return Discovery.Companions(null, listOf(found(r, 0.8))) }
            override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random) = emptyList<TwistSearch.Candidate>()
        }
        val n = songs(slow); n.start()
        assertTrue(n.state.busy, "from the very start")
        asked.await(10, TimeUnit.SECONDS); waitUntil { n.state.list.isNotEmpty() }
        assertTrue(states.isNotEmpty() && states.all { it.busy }, "the songs on the device are there, YouTube's are still to come")
        go.countDown(); waitUntil { n.state.youtube.isNotEmpty() && !n.state.busy }; n.close()
        assertEquals("a0000000001", n.state.youtube.single().r.id)
    }

    @Test fun whatWorkedOnceStillHasToFit() {
        // Mixed before, but by now the playing song's key and this one's are known to clash.
        val clash = saved("clash", "Work It", "Missy Elliott", 120.0, "2A"); saved("other", "Perfect", "Stranger", 120.0, "8A")
        store.taste.mixed(Taste.Traits.of(seed), Taste.Traits.of(clash))
        val n = songs(Finder(emptyList())); val s = n.run(); n.close()
        assertNull(s.again); assertEquals("clash", s.list.last().track.id)
        assertTrue(s.list.last().rated.why.startsWith("You've mixed these two before, but the keys clash"), s.list.last().rated.why)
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

    /** What was listened to; ids that start with "fit" mix with [steady], the others are 20% slower. */
    private val listened = CopyOnWriteArrayList<String>()
    private val beats by lazy {
        QuickLook(File(dir, "cache"), decode = { f, _ -> if (f.readText().startsWith("fit")) kicks else kicks(100.0) }, parallel = 1,
            fetch = { r, f, _ -> f.writeText(r.id); listened += r.id; 0.0 }, cache = cache)
    }
    private val steady by lazy { beats.analyse(yt("fit-probe")) { false }.let { saved("steady", "Steady", "Somebody", it.bpm, energy = it.energy) }.also { listened.clear() } }
    private fun disco(vararg ids: String) = ids.map { TwistSearch.Candidate(yt(it), Twists.bucket("disco")!!, "Artist $it") }

    @Test fun twistsAreTriedUntilEnoughFit() {
        val sd = steady
        val f = Finder(emptyList(), tw = disco("off1", "off2", "fit3", "off4", "fit5", "fit6", "off7"))
        val n = songs(f, seed = sd, quick = beats); var s = n.run()
        assertEquals(listOf("off1", "off2", "fit3", "off4", "fit5"), listened.toList(), "one after the other, until two fit")
        assertEquals(setOf("fit3", "fit5"), s.youtube.map { it.r.id }.toSet())
        assertTrue(s.youtube.all { it.twist!!.startsWith("Twist: 70s disco at the same 120 BPM") && it.rated.stars >= 3 }, "${s.youtube.map { it.rated }}")
        assertTrue("3 twists didn't fit" in s.note!!, s.note)
        // "Find twists" goes on with the ones not tried yet.
        n.findTwists(); waitUntil { listened.size == 7 && !n.state.busy }; s = n.state
        assertEquals(listOf("fit6", "off7"), listened.drop(5)); assertEquals(setOf("fit3", "fit5", "fit6"), s.youtube.map { it.r.id }.toSet())
        n.findTwists(); waitUntil { n.state.note?.startsWith("No more twists") == true }; n.close()
        assertTrue(n.state.note!!.startsWith("No more twists"), n.state.note)
        // Next time nothing has to be heard again: all that fit are there at once.
        listened.clear(); states.clear()
        val again = songs(f, seed = sd, quick = beats); s = again.run(); again.close()
        assertEquals(emptyList(), listened.toList())
        assertEquals(setOf("fit3", "fit5", "fit6"), states.first { it.youtube.isNotEmpty() }.youtube.map { it.r.id }.toSet())
    }

    @Test fun twistsThatNeverFitDontCostTheEarth() {
        val sd = steady
        val f = Finder(listOf(found(yt("fit-like"), 0.8)), tw = disco(*Array(12) { "off$it" }))
        val n = songs(f, seed = sd, quick = beats); val s = n.run()
        assertEquals(NextSongs.TWISTS_FIRST.tries, listened.count { it.startsWith("off") }); assertEquals(listOf("fit-like"), s.youtube.map { it.r.id })
        n.close(); listened.clear()
        val b = NextSongs(store, suggester, sd, 0.0, setOf(sd.id), null, Direction.KEEP, beats, f, Random(1), background = true) { }
        b.start(); waitUntil { listened.size >= NextSongs.TWISTS_AHEAD.tries }; Thread.sleep(200); b.close()
        assertEquals(NextSongs.TWISTS_AHEAD.tries, listened.size, "in the background even fewer: ${listened.toList()}")
    }

    @Test fun stopAlsoStopsTryingTwists() {
        val sd = steady; val go = CountDownLatch(1)
        val slow = QuickLook(File(dir, "cache"), decode = { _, _ -> kicks(100.0) }, parallel = 1, fetch = { r, f, _ -> listened += r.id; go.await(5, TimeUnit.SECONDS); f.writeText(r.id); 0.0 }, cache = cache)
        val n = songs(Finder(emptyList(), tw = disco(*Array(6) { "off$it" })), seed = sd, quick = slow)
        n.start(); waitUntil { listened.isNotEmpty() }
        n.stop(); go.countDown(); waitUntil { !n.state.busy }; Thread.sleep(100)
        assertEquals(1, listened.size); n.close()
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
        waitUntil { ids.take(NextSongs.LIKE_AHEAD).all { cache.get(it.id) != null } }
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

    private val kicks = kicks(120.0)

    /** A steady beat without a key. */
    private fun kicks(bpm: Double) = object : com.mixdeck.engine.Pcm {
        override val sampleRate = 22050
        override val frames = 12 * 22050
        override fun left(frame: Int): Float { val t = frame / 22050.0; val since = t % (60 / bpm); return (0.8 * kotlin.math.exp(-since * 30) * kotlin.math.sin(2 * Math.PI * 60 * since)).toFloat() }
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
