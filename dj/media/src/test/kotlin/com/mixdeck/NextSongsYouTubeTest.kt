package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.NextRank
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.TwistPlan
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** The Suggested tab's YouTube part, with YouTube and the decoder replaced by fakes. */
class NextSongsYouTubeTest {
    private val dir: File = Files.createTempDirectory("nextsongs_yt").toFile()
    private val store = TrackStore(File(dir, "lib"))
    private val suggester = Suggester(store) { _, _ -> throw IOException("no audio in tests") }
    private val fetched = CopyOnWriteArrayList<String>()

    /** Kick drums at each song's tempo, 20 s at 22 kHz. */
    private val tempo = mapOf("near" to 121.0, "far" to 141.0, "mid" to 128.0)
    private fun kicks(bpm: Double): Pcm = object : Pcm {
        override val sampleRate = 22050
        override val frames = 20 * 22050
        override fun left(frame: Int): Float {
            val t = frame / 22050.0
            val since = t % (60.0 / bpm)
            return (0.8 * exp(-since * 30) * sin(2 * PI * 60 * since) + 0.05 * sin(2 * PI * 440 * t)).toFloat()
        }
        override fun right(frame: Int) = left(frame)
    }

    private fun quick(fetchMs: Long = 0, cacheFile: File = File(dir, "quick.json")) = QuickLook(File(dir, "cache"),
        decode = { f, _ -> kicks(tempo[f.readText()] ?: 100.0) }, parallel = 2,
        fetch = { r, f, cancelled ->
            fetched += r.id
            val until = System.currentTimeMillis() + fetchMs
            while (System.currentTimeMillis() < until) { if (cancelled()) throw java.util.concurrent.CancellationException(); Thread.sleep(5) }
            f.writeText(r.id)
            0.0
        },
        cache = QuickCache(cacheFile))

    private fun yt(id: String) = YtResult("https://www.youtube.com/watch?v=$id", id, "Song $id", "Artist $id", 200)

    /** YouTube with these songs, the first ones the strongest companions. */
    private fun companions(ids: List<String>) = Discovery.Companions(null, ids.mapIndexed { i, id -> Discovery.Found(yt(id), NextRank.strength(1.0 / (26 + i)), 1) })

    private val finder = object : QuickFinder {
        override fun companions(seed: Track) = companions(listOf("far", "onphone", "near", "mid", "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k"))
        override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random) = emptyList<TwistSearch.Candidate>()
    }

    private fun seed(): Track {
        val t = Track("seed", "Seed", "Seed Artist", "file", 200.0, 120.0, 0.0, -10.0, keyIndex = MusicalKey.fromCamelot("8A")!!.index,
            keyConfidence = 0.8f, energy = 6f, featuresVersion = Track.FEATURES_VERSION)
        store.audioFile("seed").writeBytes(ByteArray(4)); store.save(t)
        // A song from YouTube that's already on the phone: it's in the list below, not a YouTube row.
        store.audioFile("yt_onphone").writeBytes(ByteArray(4))
        store.save(Track("yt_onphone", "On phone", "Someone", "https://www.youtube.com/watch?v=onphone", 200.0, 120.0, 0.0, -10.0,
            keyIndex = MusicalKey.fromCamelot("8A")!!.index, keyConfidence = 0.8f, energy = 6f, featuresVersion = Track.FEATURES_VERSION))
        return t
    }

    private fun waitUntil(ms: Long = 20_000, done: () -> Boolean) {
        val until = System.currentTimeMillis() + ms
        while (System.currentTimeMillis() < until && !done()) Thread.sleep(20)
    }

    @Test fun showsYouTubeSongsAtOnceThenRanksThemAsTheyreHeard() {
        val sd = seed()
        val states = CopyOnWriteArrayList<NextSongs.State>()
        val n = NextSongs(store, suggester, sd, 0.0, onDecks = setOf("seed"), waiting = null, direction = Direction.KEEP,
            quick = quick(), finder = finder) { states += it }
        n.start()
        waitUntil { states.lastOrNull()?.let { it.youtube.isNotEmpty() && it.listening == null && it.finding == null } == true }
        n.close()
        val first = states.first { it.youtube.isNotEmpty() }
        assertEquals(NextSongs.LIKE_FIRST, first.youtube.size, "a batch of ${NextSongs.LIKE_FIRST}")
        assertTrue(first.youtube.take(3).any { it.status == QuickBoard.Status.CHECKING }, "rows show while they're being listened to")
        assertTrue(states.any { s -> s.youtube.any { it.status == QuickBoard.Status.DONE } && s.youtube.any { it.status == QuickBoard.Status.CHECKING } },
            "the list re-ranks while results come in")
        val last = states.last()
        assertTrue(last.youtube.all { it.status == QuickBoard.Status.DONE })
        assertEquals("near", last.youtube.first().r.id, "121 BPM fits a 120 BPM song best")
        assertTrue(last.youtube.indexOfFirst { it.r.id == "mid" } < last.youtube.indexOfFirst { it.r.id == "far" })
        assertTrue(last.youtube.none { it.r.id == "onphone" }, "songs on the phone aren't YouTube rows")
        assertEquals(listOf("yt_onphone"), last.list.map { it.track.id }, "…they're in the list below")
        assertTrue(last.note!!.startsWith("Listened to ${NextSongs.LIKE_FIRST} songs"), last.note)
        assertTrue(File(dir, "cache").listFiles().orEmpty().none { it.name.endsWith(".part") }, "pieces are deleted")
        assertTrue(store.all().none { it.id == "yt_near" }, "nothing is saved as a song")
    }

    @Test fun reopeningIsInstantFromTheCache() {
        val sd = seed()
        val one = CopyOnWriteArrayList<NextSongs.State>()
        val n1 = NextSongs(store, suggester, sd, 0.0, setOf("seed"), null, Direction.KEEP, quick(), finder) { one += it }
        n1.start()
        waitUntil { one.lastOrNull()?.let { it.youtube.isNotEmpty() && it.listening == null && it.finding == null } == true }
        n1.close()
        val before = fetched.size
        val two = CopyOnWriteArrayList<NextSongs.State>()
        val n2 = NextSongs(store, suggester, sd, 0.0, setOf("seed"), null, Direction.KEEP, quick(), finder) { two += it }
        n2.start()
        waitUntil { two.any { it.youtube.isNotEmpty() } && two.last().finding == null }
        n2.close()
        assertEquals(before, fetched.size, "nothing is fetched again")
        val firstRows = two.first { it.youtube.isNotEmpty() }.youtube
        assertTrue(firstRows.all { it.status == QuickBoard.Status.DONE }, "the rows come ranked straight away")
        assertEquals("near", firstRows.first().r.id)
    }

    @Test fun moreLikeThisAddsTheNextSongs() {
        val sd = seed()
        val states = CopyOnWriteArrayList<NextSongs.State>()
        val n = NextSongs(store, suggester, sd, 0.0, setOf("seed"), null, Direction.KEEP, quick(), finder) { states += it }
        n.start()
        waitUntil { states.lastOrNull()?.let { it.youtube.isNotEmpty() && it.listening == null && it.finding == null } == true }
        n.moreLikeThis()
        waitUntil { states.last().youtube.size > NextSongs.LIKE_FIRST && states.last().listening == null && states.last().finding == null }
        n.close()
        val ids = states.last().youtube.map { it.r.id }
        assertEquals(14, ids.size, "the 14 songs the fake YouTube has (not the one on the phone)")
        assertEquals(ids.size, ids.toSet().size, "no song twice")
    }

    @Test fun closingStopsTheWork() {
        val sd = seed()
        val states = CopyOnWriteArrayList<NextSongs.State>()
        val n = NextSongs(store, suggester, sd, 0.0, setOf("seed"), null, Direction.KEEP, quick(fetchMs = 300), finder) { states += it }
        n.start()
        waitUntil { fetched.isNotEmpty() }
        n.close()
        Thread.sleep(800)
        assertTrue(fetched.size <= 2, "only the songs already being fetched (${fetched.size})")
        assertTrue(File(dir, "cache").listFiles().orEmpty().none { it.name.endsWith(".part") }, "their pieces are deleted")
    }

    @Test fun stopLeavesTheRestNotChecked() {
        val sd = seed()
        val states = CopyOnWriteArrayList<NextSongs.State>()
        val n = NextSongs(store, suggester, sd, 0.0, setOf("seed"), null, Direction.KEEP, quick(fetchMs = 300), finder) { states += it }
        n.start()
        waitUntil { fetched.isNotEmpty() }
        n.stop()
        waitUntil { states.last().listening == null && states.last().finding == null }
        n.close()
        val last = states.last()
        assertTrue(last.youtube.count { it.status == QuickBoard.Status.NOT_CHECKED } >= NextSongs.LIKE_FIRST - 2)
        assertEquals("Stopped.", last.note)
    }
}
