package com.mixdeck

import com.mixdeck.engine.AutoMix
import com.mixdeck.engine.Direction
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.NextRank
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.ShortArrayPcm
import com.mixdeck.engine.TrackAnalysis
import com.mixdeck.engine.TwistPlan
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Auto DJ's song finder, with YouTube, the decoder and the app replaced by fakes. */
class AutoPickerTest {
    private val dir: File = Files.createTempDirectory("autopicker").toFile()
    private val store = TrackStore(File(dir, "lib"))
    private val suggester = Suggester(store) { _, _ -> throw IOException("no audio in tests") }
    private val mixer = Mixer(8000)
    private val on = arrayOfNulls<String>(2)
    private val said = CopyOnWriteArrayList<String>()
    private val picks = CopyOnWriteArrayList<Pair<SongPick, Placement>>()
    private var net = AutoPicker.Net.FREE
    private var asked = 0
    private var offline = false
    private var songs = listOf("near", "mid", "far")

    /** Kick drums at each song's tempo, 20 s at 22 kHz. */
    private val tempo = mapOf("near" to 120.5, "mid" to 128.0, "far" to 141.0)
    private fun kicks(bpm: Double): Pcm = object : Pcm {
        override val sampleRate = 22050
        override val frames = 20 * 22050
        override fun left(frame: Int): Float {
            val t = frame / 22050.0; val since = t % (60.0 / bpm)
            return (0.8 * exp(-since * 30) * sin(2 * PI * 60 * since) + 0.05 * sin(2 * PI * 440 * t)).toFloat()
        }
        override fun right(frame: Int) = left(frame)
    }

    private var lookMs = 0L
    private val quick = QuickLook(File(dir, "cache"), decode = { f, _ -> kicks(tempo[f.readText()] ?: 100.0) }, parallel = 2,
        fetch = { r, f, _ -> Thread.sleep(lookMs); f.writeText(r.id); 0.0 }, cache = QuickCache(File(dir, "quick.json")))

    private fun yt(id: String, sec: Long = 200) = YtResult("https://www.youtube.com/watch?v=$id", id, "Song $id", "Artist $id", sec)

    private val finder = object : QuickFinder {
        override fun companions(seed: Track): Discovery.Companions {
            asked++
            if (offline) throw IOException("offline")
            return Discovery.Companions(null, songs.mapIndexed { i, id -> Discovery.Found(yt(id), NextRank.strength(1.0 / (26 + i)), 1) })
        }
        override fun twists(seed: Track, plans: List<TwistPlan>, skipIds: Set<String>, random: Random) = emptyList<TwistSearch.Candidate>()
    }

    private val picker = AutoPicker(store, mixer, { on[it] }, { t, a, changed ->
        NextSongs(store, suggester, t, a.pitch, a.onDecks, null, Direction.KEEP, quick.takeIf { a.net != AutoPicker.Net.NONE }, finder,
            auto = true, batch = if (a.net.careful) AutoPicker.SMALL else null, onChange = changed)
    }, { net }, { text, _ -> said += text }, { q -> if (offline) throw IOException("offline") else listOf(yt("short", 60)) + (1..9).map { yt("hit-$it-$q") } }, Random(1), waitMs = 20_000, restMs = 200) { p, to -> picks += p to to }

    @AfterTest fun end() { picker.stop() }

    private fun save(id: String, bpm: Double = 120.0, sec: Double = 200.0) {
        store.audioFile(id).writeBytes(ByteArray(4))
        store.save(Track(id, "Title $id", "Band $id", "file", sec, bpm, 0.0, -10.0, keyIndex = MusicalKey.fromCamelot("8A")!!.index,
            keyConfidence = 0.8f, energy = 6f, featuresVersion = Track.FEATURES_VERSION, gridVersion = Track.GRID_VERSION))
    }

    /** Song [id], [sec] seconds long, plays on deck [k]. */
    private fun play(k: Int, id: String, sec: Int = 200) {
        save(id)
        val e = FloatArray(150 * sec)
        mixer.decks[k].load(ShortArrayPcm(ShortArray(8000 * sec * 2), 8000), TrackAnalysis(120.0, 0.0, 150, e, e, e), id, "", -14.0)
        mixer.decks[k].play(); on[k] = id
    }

    private fun wait(what: String, ok: () -> Boolean) { for (i in 0 until 1000) { if (ok()) return; Thread.sleep(20) }; error("never: $what · said $said · picks ${picks.map { it.first.title }}") }
    private fun taken() { picker.loading() }

    @Test fun takesTheBestSongFromYouTube() {
        play(0, "seed"); save("own", 121.0)
        assertTrue(picker.find(1, 0))
        assertEquals("Auto DJ is finding the next song…", picker.finding(1)); assertNull(picker.finding(0))
        assertTrue(picker.find(1, 0), "asked again: it's at it already")
        wait("a pick") { picks.isNotEmpty() }
        val (p, to) = picks.single()
        assertEquals("near", (p as SongPick.YouTube).videoId, "what syncs best")
        assertEquals(Placement(1, sync = true), to)
        assertNotNull(picker.finding(1), "until the app loads it")
        taken()
        assertNull(picker.finding(1)); assertEquals(1, asked)
        // It couldn't be downloaded: asked again, the next best comes at once, without asking YouTube again.
        assertTrue(picker.find(1, 0))
        wait("another") { picks.size == 2 }
        assertFalse((picks[1].first as? SongPick.YouTube)?.videoId == "near"); assertEquals(1, asked)
        assertTrue(said.isEmpty(), "$said")
    }

    /** Right after a MIX the new song is still at the old one's tempo: the next song has to fit the tempo it's going back to. */
    @Test fun goesByTheTempoToCome() {
        play(0, "old"); mixer.decks[0].pitchRange = 0.001 // it can't follow, so the new song goes back once the blend is over
        save("seed", 128.0); on[1] = "seed"
        val e = FloatArray(150 * 200)
        mixer.decks[1].load(ShortArrayPcm(ShortArray(8000 * 200 * 2), 8000), TrackAnalysis(128.0, 0.0, 150, e, e, e), "seed", "", -14.0)
        val b = FloatArray(512)
        repeat(8000 * 10 / 256) { mixer.render(b, 256) }
        mixer.mixPressed()
        do mixer.render(b, 256) while (mixer.autoMix.state != AutoMix.State.IDLE)
        assertTrue(mixer.decks[1].playing && mixer.decks[1].pitch < -0.05, "at 120 BPM now, 128 soon")
        on[0] = null
        picker.find(0, 1)
        wait("a pick") { picks.isNotEmpty() }
        assertEquals("mid", (picks.single().first as SongPick.YouTube).videoId, "the one with 128 BPM, not with 120.5")
    }

    @Test fun offlineItPlaysWhatIsSaved() {
        play(0, "seed"); save("own", 121.0); save("fast", 150.0)
        net = AutoPicker.Net.NONE
        picker.find(1, 0)
        wait("a pick") { picks.isNotEmpty() }
        assertEquals("own", (picks.single().first as SongPick.Saved).id); assertEquals(0, asked, "YouTube wasn't asked")
        // Back online the list is made again.
        taken(); net = AutoPicker.Net.FREE; songs = listOf("near")
        picker.find(1, 0)
        wait("another") { picks.size == 2 }
        assertEquals(1, asked); assertEquals("near", (picks[1].first as SongPick.YouTube).videoId)
    }

    /** Asks again and again, as Auto DJ does, until [ok]. */
    private fun keepAsking(what: String, ok: () -> Boolean) = wait(what) { picker.find(1, 0); ok() }

    @Test fun whenYouTubeFailsItIsAskedAgainThenSavedSongsPlay() {
        play(0, "seed"); save("own", 121.0); offline = true
        keepAsking("a pick") { picks.isNotEmpty() }
        assertEquals("own", (picks.single().first as SongPick.Saved).id)
        assertEquals(3, asked, "asked three times"); assertTrue(said.isEmpty(), "$said")
        // Nothing else is saved: it says so once, and goes on asking.
        taken()
        keepAsking("more tries") { asked >= 5 }
        assertEquals(listOf("YouTube doesn't answer. Auto DJ keeps trying, or load a song on deck B"), said.toList())
        // It answers again: a new song after all.
        offline = false
        keepAsking("a new song") { picks.size == 2 }
        assertEquals("near", (picks[1].first as SongPick.YouTube).videoId)
        assertEquals(1, said.size)
    }

    /** A 20-second clip that fits perfectly is no next song, nor is an hour-long mix: only when nothing else is left. */
    @Test fun clipsAndLongMixesComeLast() {
        net = AutoPicker.Net.NONE
        save("clip", 120.0, sec = 20.0); save("hour", 120.0, sec = 3600.0); save("song", 131.0)
        play(0, "seed")
        assertTrue(picker.find(1, 0)); wait("a pick") { picks.size == 1 }; taken()
        assertEquals("song", (picks[0].first as SongPick.Saved).id)
        on[1] = "song"
        assertTrue(picker.find(1, 0)); wait("another") { picks.size == 2 }
        assertTrue((picks[1].first as SongPick.Saved).id in listOf("clip", "hour"), "better than silence")
        // The same when nothing plays yet.
        picker.stop(); on.fill(null); mixer.decks[0].eject()
        val first = AutoPicker(store, mixer, { null }, { _, _, _ -> error("no seed") }, { net }, { _, _ -> }, { emptyList() }, Random(3), restMs = 50) { p, _ -> picks += p to Placement(0, false) }
        assertTrue(first.find(0, null)); wait("a first song") { picks.size == 3 }; first.stop()
        assertTrue((picks[2].first as SongPick.Saved).id in listOf("song", "seed"), "${picks[2].first}")
    }

    /** Every saved song was played already, and there's no internet: the music goes on with the one from longest ago. */
    @Test fun songsComeRoundAgain() {
        play(0, "seed"); net = AutoPicker.Net.NONE
        val now = System.currentTimeMillis()
        for ((i, id) in listOf("first", "second", "third", "fourth").withIndex()) { save(id, 121.0); store.markPlayed(id, now - 3600_000 + i * 240_000L) }
        store.markPlayed("seed", now)
        picker.find(1, 0)
        wait("a pick") { picks.isNotEmpty() }
        assertTrue((picks.single().first as SongPick.Saved).id in setOf("first", "second"), picks.single().first.title)
        assertTrue(said.isEmpty(), "$said")
    }

    /** Without internet and without other songs it says so, and what it needs. */
    @Test fun withoutInternetAndSongsItSaysSo() {
        play(0, "seed"); net = AutoPicker.Net.NONE
        picker.find(1, 0)
        wait("said") { said.isNotEmpty() }
        assertEquals("Auto DJ can't find a next song without internet: load one on deck B", said.single())
    }

    /** The phone leaves Wi-Fi while songs are listened to: only a few more megabytes, and a song still comes. */
    @Test fun offWiFiItListensToFew() {
        play(0, "seed"); songs = (1..12).map { "s$it" }; lookMs = 700
        picker.find(1, 0)
        Thread.sleep(300); net = AutoPicker.Net.METERED
        wait("a pick") { picks.isNotEmpty() }
        assertTrue(quick.cache.size() in 1..6, "listened to ${quick.cache.size()}")
        assertEquals("On mobile data it uses about 9 MB a song", picker.note())
    }

    /** YouTube lets no song go: one of the user's own starts the set. */
    @Test fun firstSongsThatWontDownload() {
        save("own"); picker.startWith(picker.starts().indexOfFirst { it.first == "Greek party" })
        var n = 0
        wait("one of the user's") {
            picker.find(0, null)
            if (picks.size > n) { n = picks.size; taken() } // the app tried, and it failed
            picks.any { it.first is SongPick.Saved }
        }
        assertEquals(4, picks.size, "${picks.map { it.first.title }}")
    }

    /** Close to the end nobody waits: a saved song that fits is on the deck in time. */
    @Test fun nearTheEndItTakesASavedSong() {
        play(0, "seed", sec = 30); save("own", 121.0); lookMs = 60_000
        val t = System.currentTimeMillis()
        picker.find(1, 0)
        wait("a pick") { picks.isNotEmpty() }
        assertEquals("own", (picks.single().first as SongPick.Saved).id)
        assertTrue(System.currentTimeMillis() - t < 8000)
    }

    @Test fun switchedOffOrLoadedByHandItLetsGo() {
        play(0, "seed"); lookMs = 400
        picker.find(1, 0); picker.stop()
        assertNull(picker.finding(1))
        picker.find(1, 0); picker.loading()
        assertNull(picker.finding(1))
        // Another song plays there now: this search is for the wrong one.
        picker.find(1, 0); play(0, "other")
        wait("let go") { picker.finding(1) == null }
        Thread.sleep(600)
        assertTrue(picks.isEmpty(), "${picks.map { it.first.title }}")
    }

    @Test fun startsWithTheKindYouChoose() {
        assertEquals("Dance hits", picker.starts().first().first, "no songs of your own yet")
        assertFalse(picker.find(0, null), "nothing to start with")
        save("own")
        val kinds = picker.starts().map { it.first }
        assertEquals("My songs", kinds.first())
        assertEquals(kinds.size, kinds.toSet().size)
        picker.startWith(kinds.indexOf("Disco"))
        assertTrue(picker.find(0, null))
        assertEquals("Auto DJ is finding a first song…", picker.finding(0))
        wait("a pick") { picks.isNotEmpty() }
        assertTrue((picks[0].first as SongPick.YouTube).videoId.startsWith("hit-"), "not the one of a minute")
        assertEquals(Placement(0, sync = false), picks[0].second)
        taken(); picker.startWith(0)
        picker.find(0, null)
        wait("mine") { picks.size == 2 }
        assertEquals("own", (picks[1].first as SongPick.Saved).id)
        // It wouldn't load, and nothing else is left: it says so, and tries again after a while.
        taken()
        wait("another try") { assertTrue(picker.find(0, null)); picks.size == 3 }
        assertEquals("own", (picks[2].first as SongPick.Saved).id)
        assertEquals(listOf("Auto DJ couldn't get a first song: load one and it takes over from there"), said.toList())
    }

    private fun notForMe(id: String) = store.taste.notForMe(Taste.Traits.of(store.get(id)!!))

    /** "Not for me" means never: not to start with, though every other song was played a while ago … */
    @Test fun itNeverStartsWithARejectedSong() {
        val now = System.currentTimeMillis()
        for (i in 1..4) { save("good$i"); store.markPlayed("good$i", now - i * 20 * 60_000L) }
        save("bad"); notForMe("bad")
        repeat(6) { n ->
            picker.startWith(0); picker.find(0, null)
            wait("song ${n + 1}") { picks.size == n + 1 }
            picker.stop()
        }
        assertTrue(picks.all { (it.first as SongPick.Saved).id.startsWith("good") }, "${picks.map { it.first }}")
    }

    /** … not when it's all that's left … */
    @Test fun itNeverGoesOnWithARejectedSong() {
        play(0, "seed"); save("bad", 120.0); notForMe("bad"); net = AutoPicker.Net.NONE
        picker.find(1, 0)
        wait("said") { said.isNotEmpty() }
        assertTrue(picks.isEmpty(), "${picks.map { it.first }}")
        assertEquals("Auto DJ can't find a next song without internet: load one on deck B", said.single())
    }

    /** … and not when it was rejected after Auto DJ made its list. */
    @Test fun aSongRejectedMeanwhileIsntPicked() {
        play(0, "seed"); save("own", 121.0)
        picker.find(1, 0); wait("a pick") { picks.size == 1 }; taken()
        for (id in listOf("mid", "far")) store.taste.notForMe(Taste.Traits.of(yt(id)))
        picker.find(1, 0); wait("another") { picks.size == 2 }
        assertEquals("own", (picks[1].first as? SongPick.Saved)?.id, "${picks[1].first}")
    }

    /** It talks about megabytes when they count, not because the phone saves its battery. */
    @Test fun whatItSaysAboutTheConnection() {
        save("own")
        val notes = AutoPicker.Net.values().associateWith { net = it; picker.note() }
        assertTrue("mobile data" in notes[AutoPicker.Net.METERED]!!); assertTrue("saved songs" in notes[AutoPicker.Net.NONE]!!)
        assertNull(notes[AutoPicker.Net.FREE]); assertNull(notes[AutoPicker.Net.SAVING])
        assertTrue(AutoPicker.Net.METERED.careful && AutoPicker.Net.SAVING.careful && !AutoPicker.Net.FREE.careful)
    }

    /** What Auto DJ was offered says nothing about the user. */
    @Test fun itTeachesNothingAboutTheUser() {
        play(0, "seed")
        picker.find(1, 0)
        wait("a pick") { picks.isNotEmpty() }
        picker.stop()
        for (id in songs) assertEquals(0.0, store.taste.verdict(Taste.Traits.of(yt(id)), Direction.KEEP).value, 1e-9)
    }
}
