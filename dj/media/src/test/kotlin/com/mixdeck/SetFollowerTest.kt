package com.mixdeck

import com.mixdeck.SetFollower.On
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.MusicalKey
import java.io.File
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** What the decks play teaches the user's taste. */
class SetFollowerTest {
    private val dir: File = Files.createTempDirectory("follower").toFile()
    private val store = TrackStore(dir)
    private var now = 0L
    private val f = SetFollower(store, run = { it.run() }, clock = { now })

    private fun saved(id: String, artist: String, bpm: Double = 120.0) = Track(id, "Song $id", artist, "file", 200.0, bpm, 0.0, -10.0,
        keyIndex = MusicalKey.fromCamelot("8A")!!.index, keyConfidence = 0.9f, energy = 6f, featuresVersion = Track.FEATURES_VERSION).also {
        store.audioFile(id).writeBytes(ByteArray(4)); store.save(it)
    }
    private val a = saved("a", "Nelly"); private val b = saved("b", "Usher", 114.0); private val c = saved("c", "Ciara")

    /** Plays for [sec] seconds, a tick every 2 s. */
    private fun play(sec: Int, x: On, y: On) { repeat(sec / 2) { now += 2000; f.tick(listOf(x, y)) } }
    private fun on(t: Track, pitch: Double = 0.0) = On(t.id, true, pitch)
    private fun quiet(t: Track) = On(t.id, false)
    private val none = On(null, false)

    private fun liked(t: Track) = store.taste.verdict(Taste.Traits.of(t)).value
    private fun pair(x: Track, y: Track) = store.taste.mixedBefore(SongName.of(x), SongName.of(y))

    @Test fun aSongPlayedForAMinuteIsLiked() {
        play(56, on(a), none); assertEquals(0.0, liked(a))
        play(8, on(a), none); val once = liked(a); assertTrue(once > 0)
        play(120, on(a), none); assertEquals(once, liked(a), 1e-3, "told once per play")
    }

    @Test fun aMixCountsWhenTheNewSongIsLeftPlaying() {
        play(90, on(a), quiet(b))
        play(20, on(a), on(b, 0.05))        // both in the blend
        play(20, quiet(a), on(b, 0.05)); assertEquals(0.0, pair(a, b), "not yet")
        play(24, quiet(a), on(b, 0.05)); assertEquals(0.8, pair(a, b), 1e-3); assertEquals(0.4, pair(b, a), 1e-3)
        assertTrue(liked(b) > liked(a), "mixed and played")
        play(200, quiet(a), on(b, 0.05)); assertEquals(0.8, pair(a, b), 1e-3, "once")
    }

    @Test fun aQuickCutIsAMixTooButALongGapIsNot() {
        play(60, on(a), quiet(b)); play(4, quiet(a), quiet(b)); play(64, quiet(a), on(b))
        assertEquals(0.8, pair(a, b), 1e-3)
        play(20, quiet(a), quiet(b)); play(70, On("c", true), quiet(b))
        assertEquals(0.0, pair(b, c), "20 s of silence in between")
    }

    @Test fun aSongThatIsOnlyTeasedIsntMixedOutOf() {
        play(20, on(a), quiet(b)); play(70, quiet(a), on(b))
        assertEquals(0.0, pair(a, b), "20 s of the first isn't a song mixed out of")
    }

    @Test fun takenOffWithinHalfAMinuteCountsAgainstIt() {
        play(90, on(a), quiet(b)); play(16, on(a), on(b))
        play(30, on(a), quiet(b)); assertEquals(0.0, liked(b), "maybe just getting it in time")
        play(20, on(a), quiet(b)); assertTrue(liked(b) < 0, "it didn't come back")
        val once = liked(b)
        play(60, on(a), quiet(b)); play(2, on(a), quiet(c)); assertEquals(once, liked(b), 1e-3, "told once")
    }

    @Test fun replacedRightAwayCountsAgainstItToo() {
        play(12, on(a), none); play(2, On("c", true), none)
        assertTrue(liked(a) < 0)
        play(40, On("c", true), none); play(2, On("b", true), none)
        assertEquals(0.0, liked(c), "40 s is neither played nor dropped")
    }

    @Test fun gettingItInTimeAtTheSecondTryIsFine() {
        play(90, on(a), quiet(b)); play(10, on(a), on(b)); play(20, on(a), quiet(b)); play(10, on(a), on(b)); play(70, quiet(a), on(b))
        assertTrue(liked(b) > 0); assertEquals(0.8, pair(a, b), 1e-3)
    }

    @Test fun nothingIsLearnedFromASongNobodyHears() {
        play(300, On("a", false), On("b", false))
        assertEquals(0.0, liked(a)); assertEquals(0.0, liked(b))
        // The computer slept for an hour with a song on: that isn't an hour of playing.
        play(4, on(a), none); now += 3600_000; f.tick(listOf(on(a), none))
        assertEquals(0.0, liked(a))
    }

    @Test fun itReadsTheRealDecks() {
        val m = Mixer(44100)
        val buf = FloatArray(512)
        m.render(buf, 256)
        repeat(5) { now += 2000; f.tick(m) { k -> if (k == 0) "a" else null } }
        assertEquals(0.0, liked(a), "loaded but not playing")
    }
}
