package com.mixdeck

import com.mixdeck.engine.Mixer
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.ShortArrayPcm
import com.mixdeck.engine.TrackAnalysis
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.random.Random
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Getting songs onto the decks: the newest pick wins, a song you picked is never replaced by Auto DJ, and the music never stops for one. */
class DeckLoaderTest {
    private val store = TrackStore(Files.createTempDirectory("loader").toFile())
    private val mixer = Mixer(8000)
    private val screen = Executors.newSingleThreadScheduledExecutor { r -> Thread(r, "screen").apply { isDaemon = true } }
    private val said = CopyOnWriteArrayList<String>()
    private val on = arrayOfNulls<String>(2)
    @Volatile private var started = 0
    @Volatile private var loaded = 0
    @Volatile private var auto = false
    private val failed = CopyOnWriteArrayList<Throwable>()

    private val host = object : DeckLoader.Host {
        override fun later(ms: Long, f: () -> Unit) { screen.schedule({ try { f() } catch (e: Throwable) { e.printStackTrace(); failed += e } }, ms, TimeUnit.MILLISECONDS) }
        override fun say(text: String, deck: Int, error: Boolean) { said += (if (error) "! " else "") + "AB"[deck] + ": " + text }
        override fun started() { started++ }
        override fun put(deck: Int, id: String) { on[deck] = id }
        override fun autoPlays() = auto
        override fun loaded() { loaded++ }
        override fun failed(e: Throwable) { failed += e }
    }

    /** Downloads that wait for the test: by title. */
    private val held = ConcurrentHashMap<String, CountDownLatch>()
    private val refused = ConcurrentHashMap.newKeySet<String>()
    /** Every download that was begun, and those that were stopped. */
    private val begun = CopyOnWriteArrayList<String>()
    private val stopped = CopyOnWriteArrayList<String>()
    private fun fetch(p: SongPick, step: (SongFetcher.Step) -> Unit): String {
        begun += p.title
        try {
            val end = held[p.title]
            var pct = 0f
            do { step(SongFetcher.Step(p.title, pct)); pct = (pct + 0.1f).coerceAtMost(0.9f) } while (end != null && !end.await(2, TimeUnit.MILLISECONDS))
        } catch (e: Exception) { stopped += p.title; throw e }
        if (p.title in refused) throw IOException("HTTP 403")
        return save(p.title)
    }
    /** Decoding waits while this is set. */
    @Volatile private var decoding: CountDownLatch? = null

    private val sound: Pcm = ShortArrayPcm(ShortArray(8000 * 2 * 30), 8000)
    private val songs = DeckLoader(mixer, store, Suggester(store) { _, _ -> error("not needed") }, host, computer = false, fetch = ::fetch) { f, p ->
        if (f.length() == 0L) throw IOException("no audio")
        do { p(0.5f) } while (decoding?.await(2, TimeUnit.MILLISECONDS) == false)
        sound
    }

    @AfterTest fun end() { songs.close(all = true); screen.shutdownNow(); assertEquals(emptyList(), failed.filter { it !is IOException }) }

    /** Saves a song that needs no listening any more. */
    private fun save(id: String, title: String = id): String {
        store.audioFile(id).writeText("x")
        val none = FloatArray(150 * 30) { 0.3f }
        val t = Track(id, title, "Band", "")
        store.save(t); store.saveAnalysis(t, TrackAnalysis(120.0, 0.0, 150, none, none, none), -12.0, 30.0)
        store.save(store.get(id)!!.copy(featuresVersion = Track.FEATURES_VERSION, gridVersion = Track.GRID_VERSION))
        return id
    }

    private fun yt(id: String) = SongPick.YouTube("https://www.youtube.com/watch?v=$id", id, id, "Band", 200)
    private fun <T> ui(f: () -> T): T = screen.submit<T> { f() }.get(20, TimeUnit.SECONDS)
    private fun pick(p: SongPick, deck: Int, w: Placement.When = Placement.When.NOW, sync: Boolean = false) = ui { songs.pick(p, Placement(deck, sync, w)) }
    private fun offer(p: SongPick, deck: Int, wanted: () -> Boolean = { true }) { songs.offer(p, Placement(deck, sync = true), wanted); ui { } }
    private fun wait(what: String, ok: () -> Boolean) { for (i in 0 until 2000) { if (ok()) return; Thread.sleep(5) }; error("never: $what · said $said") }
    private fun quiet() { wait("nothing on its way") { !songs.busy }; ui { } }
    private fun play(deck: Int) = synchronized(mixer.lock) { mixer.decks[deck].play() }

    @Test fun downloadsAndLoads() {
        val go = CountDownLatch(1); held["one"] = go
        pick(yt("one"), 0)
        wait("its progress") { songs.loading(0)?.endsWith("%") == true && songs.loading(0) != "Downloading one… 0%" }
        assertTrue(songs.loading(0)!!.startsWith("Downloading one… ")); assertEquals("one", songs.downloading(0)); assertTrue(songs.picksWaiting && songs.busy)
        assertNull(songs.upNext(0)); assertNull(songs.loading(1)); assertEquals(1, started)
        go.countDown()
        wait("the song") { mixer.decks[0].loaded && loaded == 1 }
        assertEquals("one", on[0]); assertEquals("one", mixer.decks[0].title); assertFalse(songs.busy)
        assertEquals(listOf("A: \"one\" is ready on deck A. Press ▶ to play."), said.toList())
        // A saved one, synced to the other deck, needs no download.
        play(0); save("two")
        pick(SongPick.Saved("two", "two"), 1, sync = true)
        wait("the second") { loaded == 2 }
        assertEquals("two", on[1]); assertTrue("synced" in said.last(), said.last()); assertEquals(listOf("one"), begun.toList())
    }

    @Test fun theNewestPickWins() {
        for (t in listOf("slow", "slower")) held[t] = CountDownLatch(1)
        pick(yt("slow"), 0); wait("the first") { "slow" in begun }
        pick(yt("slower"), 0)
        wait("the first to stop") { "slow" in stopped }
        // While one is being decoded, too.
        save("saved")
        val decode = CountDownLatch(1); decoding = decode
        pick(SongPick.Saved("saved"), 0)
        wait("decoding") { songs.loading(0) == "Decoding 50%" }
        save("last"); pick(SongPick.Saved("last"), 0)
        wait("the older one to make room") { songs.loading(0) == "Decoding 50%" }
        decoding = null; decode.countDown()
        quiet()
        assertEquals("last", on[0]); assertEquals(1, loaded); assertEquals(setOf("slow", "slower"), stopped.toSet())
        assertTrue(said.none { it.startsWith("!") }, "$said")
    }

    @Test fun autoDjNeverReplacesASongYouPicked() {
        val go = CountDownLatch(1); held["mine"] = go
        pick(yt("mine"), 1)
        offer(yt("auto"), 1)
        assertEquals("mine", songs.downloading(1))
        go.countDown(); quiet()
        assertEquals("mine", on[1]); assertFalse("auto" in begun)
        // Nor one that waits for the deck's song to end.
        play(1); save("next")
        pick(SongPick.Saved("next"), 1, Placement.When.ENDS)
        offer(yt("auto"), 1)
        assertEquals("next", songs.waiting(1)); assertFalse("auto" in begun)
        // But yours takes the place of one it picked.
        held["auto"] = CountDownLatch(1)
        offer(yt("auto"), 0); assertEquals("auto", songs.downloading(0))
        save("yours"); pick(SongPick.Saved("yours"), 0)
        wait("yours") { on[0] == "yours" }
        wait("its own to stop") { "auto" in stopped }
        // And nothing comes when it was switched off meanwhile.
        offer(yt("late"), 0) { false }
        assertFalse("late" in begun)
    }

    /** "Tap MIX when the moment's right" would be wrong: Auto DJ mixes it in, and says when. */
    @Test fun underAutoDjTheLoadersAdviceIsLeftOut() {
        play(0); save("next"); auto = true
        offer(SongPick.Saved("next"), 1); wait("the song") { loaded == 1 }
        assertEquals("next", on[1]); assertEquals(emptyList(), said.toList())
        auto = false; save("mine")
        pick(SongPick.Saved("mine"), 1); wait("the other song") { loaded == 2 }
        assertTrue("deck B" in said.single(), "$said")
    }

    @Test fun aSongForAPlayingDeckWaitsForItsEnd() {
        save("first"); pick(SongPick.Saved("first"), 0); quiet(); play(0)
        val go = CountDownLatch(1); held["second"] = go
        pick(yt("second"), 0, Placement.When.ENDS)
        wait("progress") { songs.upNext(0) == "second · downloading 90%" }
        assertNull(songs.loading(0), "the strip keeps the playing song's title")
        go.countDown()
        wait("it to wait") { songs.waiting(0) == "second" }; ui { }
        assertTrue(said.last().startsWith("A: Up next: \"second\" loads on deck A when \"first\" ends"), said.last())
        Thread.sleep(400); assertEquals("first", on[0])
        synchronized(mixer.lock) { mixer.decks[0].pause() }
        wait("the second") { on[0] == "second" }; quiet()
        assertEquals("A: Up next is ready: \"second\" on deck A", said.last())
        // It can be called off.
        play(0); save("third"); pick(SongPick.Saved("third"), 0, Placement.When.ENDS)
        assertEquals("third", songs.waiting(0)); ui { songs.cancelNext(0) }
        assertFalse(songs.busy)
    }

    @Test fun aDeckThatStartsMeanwhileKeepsPlaying() {
        save("one"); pick(SongPick.Saved("one"), 0); quiet()
        val decode = CountDownLatch(1); decoding = decode
        save("two"); pick(SongPick.Saved("two"), 0)
        wait("decoding") { songs.loading(0) == "Decoding 50%" }
        play(0)
        decoding = null; decode.countDown()
        wait("it to wait") { songs.waiting(0) == "two" }
        assertEquals("one", on[0]); assertTrue(mixer.decks[0].playing)
        // "Stop A and load" does stop it, when the other deck plays on.
        save("other"); pick(SongPick.Saved("other"), 1); wait("the other") { on[1] == "other" }; play(1)
        pick(SongPick.Saved("two"), 0, Placement.When.REPLACE)
        wait("two") { on[0] == "two" }
    }

    @Test fun whatCantBeHadIsSaid() {
        refused += listOf("gone", "auto")
        pick(yt("gone"), 0); quiet()
        assertEquals("! A: " + Problems.downloadFailed("gone", IOException("HTTP 403")), said.last())
        // Auto DJ's own: nothing for the user to do.
        offer(yt("auto"), 0); quiet()
        assertEquals("A: Auto DJ picks another song (YouTube didn't give it \"auto\")", said.last())
        save("broken"); store.audioFile("broken").writeText("")
        pick(SongPick.Saved("broken"), 1); quiet()
        assertTrue(said.last().startsWith("! B: ") && "couldn't load \"broken\"" in said.last(), said.last()); assertEquals(1, failed.size)
        pick(SongPick.Saved("nowhere"), 1); quiet()
        assertEquals("! B: That song isn't on the phone any more", said.last())
        assertNull(on[0]); assertNull(on[1])
    }

    @Test fun stoppingAndClosing() {
        for (t in listOf("a", "b", "c")) held[t] = CountDownLatch(1)
        pick(yt("a"), 0); wait("a") { "a" in begun }
        ui { songs.stopDownload(0) }
        wait("it to stop") { "a" in stopped }; assertFalse(songs.busy)
        pick(yt("b"), 0); save("x"); save("y"); decoding = CountDownLatch(1); pick(SongPick.Saved("x"), 1)
        wait("decoding") { songs.loading(1) == "Decoding 50%" }
        ui { songs.stopDownload(1) }
        assertTrue(songs.busy, "that one isn't a download")
        ui { songs.clear() }
        assertFalse(songs.busy)
        decoding = null
        wait("b to stop") { "b" in stopped }
        pick(SongPick.Saved("y"), 1); wait("y") { on[1] == "y" }; quiet()
        assertNull(on[0]); assertEquals(1, loaded)
        assertTrue(said.none { it.startsWith("!") }, "$said")
        decoding = CountDownLatch(1); pick(SongPick.Saved("x"), 0); wait("decoding") { songs.loading(0) == "Decoding 50%" }
        pick(yt("c"), 1); wait("c") { "c" in begun }
        ui { songs.close(all = false) }
        wait("c to stop") { "c" in stopped }
        assertTrue(songs.busy, "the other one still gets onto its deck")
        ui { songs.close(all = true) }
        Thread.sleep(50); assertNull(on[0], "MixDeck was closed while it loaded")
    }

    @Test fun oldSongsAreUpdatedOnce() {
        save("old"); store.save(store.get("old")!!.copy(gridVersion = 0, featuresVersion = 0))
        val seen = CopyOnWriteArrayList<String>()
        val watch = Thread { while (!Thread.interrupted()) songs.loading(0)?.let { if (seen.lastOrNull() != it) seen += it } }.apply { isDaemon = true; start() }
        pick(SongPick.Saved("old"), 0); quiet(); watch.interrupt()
        assertTrue(seen.any { Regex("Updating this song… \\d+%").matches(it) }, "$seen")
    }

    /** From a pick until its song is on the deck there's always something to show, so Auto DJ never looks for another. */
    @Test fun itAlwaysShowsThatASongIsComing() {
        val r = Random(4)
        repeat(12) { n ->
            val before = loaded
            val t = "s$n"
            if (r.nextInt(3) == 0) save(t) else if (r.nextBoolean()) held[t] = CountDownLatch(1).also { l -> screen.schedule({ l.countDown() }, r.nextLong(20), TimeUnit.MILLISECONDS) }
            pick(if (held.containsKey(t) || store.get(t) == null) yt(t) else SongPick.Saved(t), 0)
            var none = 0; var worst = 0
            while (loaded == before) {
                if (songs.loading(0) == null && songs.upNext(0) == null && on[0] != t) none++ else none = 0
                worst = maxOf(worst, none)
            }
            assertTrue(worst <= 1, "$t: $worst looks in a row showed nothing")
        }
    }

    /** Picks of all kinds at random moments: at the end every deck has the last song picked for it, and never one of Auto DJ's instead. */
    @Test fun anyOrderOfPicks() {
        for (seed in 0 until 25) {
            val r = Random(seed)
            val last = arrayOfNulls<String>(2)
            for (k in 0 until 14) {
                val deck = r.nextInt(2); val t = "p$seed-$k"
                when (r.nextInt(5)) {
                    0 -> { save(t); pick(SongPick.Saved(t), deck); last[deck] = t }
                    1, 2 -> { if (r.nextBoolean()) held[t] = CountDownLatch(1).also { l -> screen.schedule({ l.countDown() }, r.nextLong(30), TimeUnit.MILLISECONDS) }; pick(yt(t), deck); last[deck] = t }
                    3 -> songs.offer(yt("auto-$t"), Placement(deck, false)) { true }
                    else -> Thread.sleep(r.nextLong(12))
                }
            }
            ui { }
            val mine = last.toList()
            quiet()
            for (d in 0..1) if (mine[d] != null) {
                // Auto DJ's may come after yours is on the deck, but not in its place.
                assertTrue(on[d] == mine[d] || on[d]!!.startsWith("auto-") && said.any { "\"${mine[d]}\"" in it && it[0] == "AB"[d] }, "seed $seed deck $d: ${on[d]} instead of ${mine[d]} · $said")
            }
            assertTrue(said.none { it.startsWith("!") }, "$said"); said.clear()
        }
    }
}
