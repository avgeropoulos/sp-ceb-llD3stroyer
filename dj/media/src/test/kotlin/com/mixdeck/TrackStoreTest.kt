package com.mixdeck

import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.SongMap
import com.mixdeck.engine.TrackAnalysis
import java.io.File
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class TrackStoreTest {
    private fun tmp(): File = Files.createTempDirectory("mixdeck").toFile()

    @Test fun featuresSurviveSavingAndOldFilesStillLoad() {
        val store = TrackStore(tmp())
        val t = Track("yt_x", "Song", "Artist", "https://www.youtube.com/watch?v=xxxxxxxxxxx", 200.0, 93.0, 0.1, -14.0)
        store.save(t)
        store.audioFile(t.id).writeBytes(ByteArray(10))
        assertFalse(store.get(t.id)!!.hasFeatures, "a song analysed before keys existed needs re-analysis")
        val key = MusicalKey.fromCamelot("8A")
        store.saveFeatures(t, key, 0.8f, -12f, 6.5f, floatArrayOf(0.1f, 0.2f))
        val back = store.get(t.id)!!
        assertTrue(back.hasFeatures)
        assertEquals(key, back.key)
        assertEquals(6.5f, back.energy)
        assertEquals(2, back.timbre!!.size)
        assertEquals(93.0, back.profile().bpm)
        assertEquals("8A", back.profile().key!!.camelot)

        // A file written by the previous app version (no feature fields) still loads.
        val old = org.json.JSONObject("""{"id":"old","title":"Old","artist":"","source":"","durationSec":1,"bpm":120,"firstBeatSec":0,"loudnessDb":-12,"added":1}""")
        val o = Track.fromJson(old)
        assertNull(o.key)
        assertTrue(o.energy.isNaN())
        assertFalse(o.hasFeatures)
    }

    /**
     * A download cut off by quitting (or the phone killing the app) leaves a .part file: the first
     * TrackStore of the next run deletes it. One still being written to stays.
     */
    @Test fun leftoverDownloadsAreClearedAtStart() {
        val base = tmp()
        val tracks = File(base, "tracks").apply { mkdirs() }
        val old = File(tracks, "yt_a.audio.123.part").apply { writeBytes(ByteArray(10)); setLastModified(System.currentTimeMillis() - 2 * TrackStore.LEFTOVER_MS) }
        val fresh = File(tracks, "yt_b.audio.456.part").apply { writeBytes(ByteArray(10)) }
        val song = File(tracks, "yt_c.audio").apply { writeBytes(ByteArray(10)); setLastModified(System.currentTimeMillis() - 2 * TrackStore.LEFTOVER_MS) }
        TrackStore(base)
        assertFalse(old.exists(), "a download nobody wrote to for an hour is gone")
        assertTrue(fresh.exists(), "a download still running stays")
        assertTrue(song.exists(), "saved songs stay")
    }

    @Test fun historyRemembersRecentSongs() {
        val store = TrackStore(tmp())
        store.markPlayed("a", now = 1_000)
        store.markPlayed("b", now = 2_000)
        store.markPlayed("a", now = 3_000)
        assertEquals(listOf("a", "b"), store.history().map { it.first })
        assertEquals(setOf("a", "b"), store.recentlyPlayed(withinMs = 10_000, now = 4_000))
        assertEquals(setOf("a"), store.recentlyPlayed(withinMs = 1_500, now = 4_000))
    }

    /** A deck and Auto DJ listened to the same song and save it at the same moment. */
    @Test fun twoSavesAtOnceKeepTheSong() {
        val store = TrackStore(tmp())
        val t = Track("yt_t", "Song", "Artist", "u")
        repeat(300) {
            val go = java.util.concurrent.CyclicBarrier(2)
            val errors = java.util.concurrent.atomic.AtomicInteger()
            List(2) { kotlin.concurrent.thread { go.await(); try { store.save(t) } catch (e: Exception) { errors.incrementAndGet() } } }.forEach { it.join() }
            assertEquals(t.title, store.get("yt_t")?.title, "round $it"); assertEquals(0, errors.get(), "round $it")
        }
    }

    /** No room left: what was saved before is still there, and the songs played now are remembered while the app runs. */
    @Test fun aFullDiskLosesNothing() {
        val dir = tmp()
        val store = TrackStore(dir)
        fun list(n: Int) = SpotifyList("https://open.spotify.com/playlist/$n", "List $n", List(3) { SpotifyTrack("Song $it", "Band", 200) })
        assertTrue(store.saveSpotifyList(list(1))); store.markPlayed("a", now = 1_000); store.markPlayed("b", now = 2_000)
        // Something is in the way of every new file.
        val inTheWay = listOf("history", "spotify").map { File(dir, "$it.json.tmp/in the way").apply { mkdirs() } }
        assertFalse(store.saveSpotifyList(list(2)), "it says so")
        assertEquals(listOf("List 1"), store.spotifyLists().map { it.name })
        store.markPlayed("c", now = 3_000); TrackStore(dir).markPlayed("d", now = 4_000) // (the phone has a store per screen)
        assertEquals(listOf("d", "c", "b", "a"), store.history().map { it.first })
        assertTrue("\"b\"" in File(dir, "history.json").readText())
        // There's room again.
        inTheWay.forEach { it.parentFile.deleteRecursively() }
        store.markPlayed("e", now = 5_000); assertTrue(store.saveSpotifyList(list(2)))
        val saved = org.json.JSONArray(File(dir, "history.json").readText())
        assertEquals(listOf("e", "d", "c", "b", "a"), (0 until saved.length()).map { saved.getJSONObject(it).getString("id") })
        assertEquals(listOf("List 2", "List 1"), store.spotifyLists().map { it.name })
    }

    @Test fun aMovingGridAndTheSongMapAreSaved() {
        val dir = tmp()
        try {
            val store = TrackStore(dir)
            val t = Track("yt_g", "G", "A", "u")
            store.save(t); store.audioFile(t.id).writeBytes(ByteArray(4))
            val map = SongMap(-1, floatArrayOf(0.2f, 1f, 0.8f), floatArrayOf(0f, 1f, 1f), floatArrayOf(0f, 0.9f, 1f), floatArrayOf(0f, 0f, 0.5f),
                listOf(SongMap.Section(SongMap.Kind.INTRO, -1, 0), SongMap.Section(SongMap.Kind.PEAK, 0, 2)))
            val beats = DoubleArray(9) { 0.1 + it * 0.5 + 0.01 * (it % 3) }
            val a = TrackAnalysis(120.0, beats[4], 10, FloatArray(10), FloatArray(10), FloatArray(10), beats = beats, beatZero = 4, map = map)
            val saved = store.saveAnalysis(t, a, -12.0, 5.0)
            assertTrue(saved.hasGrid)
            val back = store.loadAnalysis(store.get(t.id)!!)!!
            for (i in beats.indices) assertEquals(beats[i], back.beats!![i], 0.0001)
            assertEquals(4, back.beatZero)
            assertEquals(map.sections, back.map!!.sections)
            assertEquals(0.5f, back.map!!.vocalsAt(1), 0.006f)
            assertEquals(0f, back.map!!.loudAt(5))
            // A hand-made fix is remembered and never replaced by a newer analysis.
            store.updateGrid(t.id, back.withBpm(240.0))
            val fixed = store.get(t.id)!!
            assertTrue(fixed.gridFixed); assertEquals(240.0, fixed.bpm)
            assertEquals(17, store.loadAnalysis(fixed)!!.beats!!.size)
            assertFalse(fixed.hasGrid, "the song map is made again for the new bars")
            store.delete(t.id)
            assertTrue(dir.resolve("tracks").listFiles().orEmpty().none { it.name.startsWith("yt_g") })
        } finally { dir.deleteRecursively() }
    }
}
