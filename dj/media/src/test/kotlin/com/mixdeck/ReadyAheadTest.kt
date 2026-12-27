package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.TrackAnalysis
import com.mixdeck.engine.TwistPlan
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.random.Random
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Suggestions get ready while a song plays, and only then. */
class ReadyAheadTest {
    private val dir: File = Files.createTempDirectory("ready").toFile()
    private val store = TrackStore(dir)
    private val mixer = Mixer(44100)
    private val on = arrayOfNulls<String>(2)
    private var wifi = true
    private val asked = CopyOnWriteArrayList<String>()
    private val fetched = CopyOnWriteArrayList<String>()
    private var fetchMs = 0L

    private val silence = object : Pcm {
        override val sampleRate = 44100
        override val frames = 44100 * 60
        override fun left(frame: Int) = 0f
        override fun right(frame: Int) = 0f
    }

    private val finder = object : QuickFinder {
        override fun companions(seed: Track): Discovery.Companions {
            asked += seed.id
            return Discovery.Companions(null, (1..20).map { Discovery.Found(YtResult("https://www.youtube.com/watch?v=x", "${seed.id}-$it", "Song $it", "Artist $it", 200), 0.6) })
        }
        override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random) = emptyList<TwistSearch.Candidate>()
    }
    private val quick = QuickLook(File(dir, "cache"), decode = { _, _ -> throw IOException("no audio") }, fetch = { r, _, _ -> Thread.sleep(fetchMs); fetched += r.id; 0.0 })

    private val ahead = ReadyAhead(store, mixer, { on[it] }, waitMs = 40, allowed = { wifi }) { t, s ->
        NextSongs(store, Suggester(store) { _, _ -> throw IOException() }, t, s.pitch, s.onDecks, null, Direction.KEEP, quick, finder, Random(1),
            background = true, goOn = s.goOn) { }
    }

    @AfterTest fun end() = ahead.close()

    private fun load(deck: Int, id: String, play: Boolean = true) {
        store.audioFile(id).writeBytes(ByteArray(4))
        store.save(Track(id, "Song $id", "A", "file", 200.0, 120.0, 0.0, -10.0, keyIndex = MusicalKey.fromCamelot("8A")!!.index, keyConfidence = 0.9f, energy = 6f,
            featuresVersion = Track.FEATURES_VERSION))
        on[deck] = id
        synchronized(mixer.lock) { mixer.decks[deck].load(silence, TrackAnalysis(120.0, 0.0, 10, FloatArray(10), FloatArray(10), FloatArray(10)), "Song $id", "A", -10.0); if (play) mixer.decks[deck].play() }
        if (play) ahead.songStarted(deck)
    }

    private fun waitFor(ms: Long = 5000, done: () -> Boolean) { val until = System.currentTimeMillis() + ms; while (System.currentTimeMillis() < until && !done()) Thread.sleep(5) }

    @Test fun startsAWhileAfterTheSong() {
        load(0, "one")
        assertTrue(asked.isEmpty(), "not at once")
        waitFor { fetched.size >= NextSongs.LIKE_AHEAD }; Thread.sleep(80)
        assertEquals(listOf("one"), asked.toList()); assertEquals(NextSongs.LIKE_AHEAD, fetched.size)
    }

    @Test fun aSongSkippedThroughCostsNothing() {
        load(0, "one"); load(0, "two")
        waitFor { asked.isNotEmpty() }; Thread.sleep(60)
        assertEquals(listOf("two"), asked.toList())
    }

    @Test fun theNextSongTakesOver() {
        fetchMs = 30
        load(0, "one"); waitFor { fetched.size >= 2 }
        load(1, "two"); waitFor { "two" in asked }
        val left = fetched.count { it.startsWith("one") }
        waitFor { fetched.count { it.startsWith("two") } >= 4 }
        assertTrue(fetched.count { it.startsWith("one") } <= left + 1, "the first song's suggestions aren't needed any more")
    }

    @Test fun neverWithoutWifiOrMusic() {
        wifi = false; load(0, "one"); Thread.sleep(120); assertTrue(asked.isEmpty())
        wifi = true; load(1, "two", play = false); synchronized(mixer.lock) { mixer.decks[0].pause() }
        ahead.songStarted(1); Thread.sleep(120); assertTrue(asked.isEmpty(), "nothing plays")
    }

    @Test fun leavingWifiEndsIt() {
        fetchMs = 20
        load(0, "one"); waitFor { fetched.size >= 3 }; wifi = false
        val n = fetched.size; Thread.sleep(200)
        assertTrue(fetched.size <= n + 1)
    }

    @Test fun restsWhenNobodyLooksAtSuggested() {
        val n = ReadyAhead.REST_AFTER
        for (i in 1..n + 3) { load(i % 2, "song$i"); waitFor(400) { "song$i" in asked } }
        assertEquals((1..n).map { "song$it" }, asked.toList(), "after $n songs without a look at the tab it's not worth the data")
        ahead.tabOpens()
        load(0, "later"); waitFor { "later" in asked }
        assertEquals("later", asked.last(), "the tab was opened: it's wanted again")
    }

    @Test fun theTabTakesOver() {
        fetchMs = 20
        load(0, "one"); waitFor { fetched.size >= 3 }; ahead.tabOpens()
        val n = fetched.size; Thread.sleep(200)
        assertTrue(fetched.size <= n + 1, "the song being listened to is finished, no more after it")
    }
}
