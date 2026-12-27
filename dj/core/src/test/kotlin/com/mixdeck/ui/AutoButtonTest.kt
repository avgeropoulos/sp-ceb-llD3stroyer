package com.mixdeck.ui

import com.mixdeck.engine.AutoDj
import com.mixdeck.engine.AutoMix
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.ShortArrayPcm
import com.mixdeck.engine.SongMap
import com.mixdeck.engine.TrackAnalysis
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The AUTO button, MIX's countdown to the best place, and the parts of the songs on the overviews. */
class AutoButtonTest {
    private object NoText : TextMetrics {
        override fun width(s: CharSequence, start: Int, end: Int, size: Float, face: Typeface) = (end - start) * size * 0.55f
        override fun ascent(size: Float, face: Typeface) = -size * 0.8f
        override fun descent(size: Float, face: Typeface) = size * 0.2f
    }

    private class TextCanvas : Canvas {
        val texts = ArrayList<String>()
        override fun drawColor(color: Int) {}
        override fun drawRect(l: Float, t: Float, r: Float, b: Float, p: Paint) {}
        override fun drawRoundRect(r: RectF, rx: Float, ry: Float, p: Paint) {}
        override fun drawCircle(cx: Float, cy: Float, radius: Float, p: Paint) {}
        override fun drawLine(x0: Float, y0: Float, x1: Float, y1: Float, p: Paint) {}
        override fun drawLines(pts: FloatArray, offset: Int, count: Int, p: Paint) {}
        override fun drawArc(oval: RectF, startAngle: Float, sweepAngle: Float, useCenter: Boolean, p: Paint) {}
        override fun drawText(s: String, x: Float, y: Float, p: Paint) { texts += s }
        override fun drawPath(path: Path, p: Paint) {}
        override fun save() {}
        override fun restore() {}
        override fun clipRect(r: RectF) {}
    }

    private val picks = CopyOnWriteArrayList<Pair<Int, Int?>>()
    private val host = object : Console.Host {
        override fun openLibrary(deck: Int) {}; override fun deckMenu(deck: Int) {}; override fun mainMenu() {}
        override fun toggleRecord() {}; override fun recording() = false; override fun recordSeconds() = 0.0
        override fun loadingText(deck: Int): String? = null; override fun savingText(): String? = null
        override val autoSongs = object : AutoDj.Songs {
            override fun find(onto: Int, after: Int?): Boolean { picks += onto to after; return true }
            override fun starts() = listOf("My songs" to "yours", "Disco" to "Boney M.")
            override fun startWith(i: Int) { kinds += i }
            override fun stop() { stops++ }
        }
        override fun choose(title: String, items: List<Pair<String, String>>, current: Int, pick: (Int) -> Unit) { asked += title; answer?.let(pick) }
    }
    private val kinds = ArrayList<Int>()
    private val asked = ArrayList<String>()
    private var stops = 0
    /** What the user picks from a list (null: Cancel). */
    private var answer: Int? = null
    private val sr = 8000
    private val m = Mixer(sr)
    private val c: Console by lazy { TextMetrics.current = NoText; Console(m, host).apply { layout(1600, 820) } }
    private val buf = FloatArray(512)

    @AfterTest fun off() = c.autoDj.stop()

    /** 120 s at 120 BPM: 60 bars, the outro from bar 48 (96 s). */
    private fun load(i: Int, title: String) {
        val secs = 120
        val on = FloatArray(60) { 0.8f }
        val map = SongMap(0, on, on, on, FloatArray(60), listOf(
            SongMap.Section(SongMap.Kind.INTRO, 0, 8), SongMap.Section(SongMap.Kind.PEAK, 8, 48), SongMap.Section(SongMap.Kind.OUTRO, 48, 60)))
        val a = TrackAnalysis(120.0, 0.0, 150, FloatArray(150 * secs) { 0.5f }, FloatArray(150 * secs), FloatArray(150 * secs), map = map)
        m.decks[i].load(ShortArrayPcm(ShortArray(sr * secs * 2), sr), a, title, "Nelly", -14.0)
    }

    private fun drawn() = TextCanvas().also { c.draw(it) }.texts
    private fun tap(key: String) { val r = c.rectOf(key)!!; c.pointerDown(0, r.centerX(), r.centerY(), first = true); c.pointerUp(0) }
    private fun wait(what: () -> Boolean) { for (k in 0 until 200) { if (what()) return; Thread.sleep(20) }; error("never happened") }
    private fun play(sec: Double) { repeat((sec * sr / 256).toInt()) { m.render(buf, 256) } }

    @Test fun autoFindsASongAndCountsDown() {
        load(0, "Hot in Herre"); m.decks[0].play(); play(1.0)
        drawn()
        tap("auto")
        assertTrue(c.autoDj.on); assertTrue("Auto DJ is on" in c.noticeText!!)
        wait { picks.isNotEmpty() }
        assertEquals(1 to 0, picks.first(), "a song for deck B that goes with deck A's")
        load(1, "Grillz")
        wait { c.autoDj.plan != null }
        val texts = drawn()
        assertTrue(texts.any { it.startsWith("MIX 1:") }, "$texts")
        assertTrue(c.noticeText!!.startsWith("Auto DJ: next is Grillz in 1:"), c.noticeText)
        tap("auto")
        assertFalse(c.autoDj.on); assertTrue(m.decks[0].playing)
        assertEquals(1, stops, "whoever looks for songs is told"); assertEquals(emptyList(), asked, "nothing to ask with a song on")
        assertTrue("MIX ▸ B" in drawn())
    }

    /** On a computer you click instead of tap, but songs keep their names. */
    @Test fun songsKeepTheirNamesOnAComputer() {
        TextMetrics.current = NoText
        val pc = Console(m, host, computer = true).apply { layout(1600, 820) }
        load(0, "Hot in Herre"); load(1, "Mixtape"); m.decks[0].play(); play(1.0)
        pc.autoTapped()
        try { wait { pc.noticeText?.startsWith("Auto DJ: next is Mixtape in 1:") == true } } finally { pc.autoDj.stop() }
    }

    @Test fun withEmptyDecksItAsksWhatToPlay() {
        drawn()
        tap("auto")
        assertEquals(listOf("What should Auto DJ play?"), asked)
        assertFalse(c.autoDj.on, "cancelled")
        answer = 1
        tap("auto")
        assertTrue(c.autoDj.on); assertEquals(listOf(1), kinds)
        wait { picks.isNotEmpty() }
        assertEquals(0 to null, picks.first(), "a first song, on deck A")
    }

    @Test fun theTutorialSwitchesItOff() {
        load(0, "Hot in Herre"); m.decks[0].play()
        c.autoDj.start(ownThread = false)
        c.tutorial = Tutorials.nelly()
        assertFalse(c.autoDj.on)
    }

    /** By hand: the countdown shows once a tap would use the best place, and the tap does. */
    @Test fun mixUsesTheBestPlaceWhenItIsClose() {
        load(0, "Hot in Herre"); load(1, "Grillz"); m.decks[0].play()
        m.autoMix.bars = 4
        play(80.0); drawn()
        wait { c.autoDj.plan != null }
        val best = c.autoDj.plan!!.outBeat
        assertEquals(192.0, best, "the outro")
        assertTrue("MIX ▸ B" in drawn(), "32 beats away: too early")
        play(10.0)
        assertTrue(drawn().any { it == "MIX 0:06" }, "12 beats away: ${drawn()}")
        tap("mix")
        assertEquals(AutoMix.State.ARMED, m.autoMix.state); assertEquals(best, m.autoMix.plan!!.outBeat)
        assertFalse(c.autoDj.on); assertEquals(AutoDj.State.OFF, c.autoDj.state)
    }

    /** The parts' names are on the close-up where they start. */
    @Test fun theCloseUpNamesTheParts() {
        load(0, "Hot in Herre"); m.decks[0].play(); play(15.5)
        assertTrue("Drop / chorus" in drawn())
    }
}
