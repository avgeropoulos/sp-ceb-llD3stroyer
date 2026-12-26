package com.mixdeck.midi

import com.mixdeck.engine.Mixer
import com.mixdeck.ui.Console
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** An Akai MPK mini works out of the box: its ready layout, and its keys play the instrument. */
class MpkTest {
    private class NoHost : Console.Host {
        override fun openLibrary(deck: Int) {}
        override fun deckMenu(deck: Int) {}
        override fun mainMenu() {}
        override fun toggleRecord() {}
        override fun recording() = false
        override fun recordSeconds() = 0.0
        override fun loadingText(deck: Int): String? = null
        override fun savingText(): String? = null
        override fun suggestNext(next: Console.NextPlan) {}
    }

    private fun note(ch: Int, n: Int, v: Int) = MidiEvent(MidiControl(MidiControl.Kind.NOTE, ch, n), v / 127f, v, v > 0)
    private fun cc(n: Int, v: Int) = MidiEvent(MidiControl(MidiControl.Kind.CC, 0, n), v / 127f, v, v >= 64)

    @Test fun recognisesTheModels() {
        assertEquals(MidiPresets.MPK_MINI, MidiPresets.forDevice("MPK mini 3"))
        assertEquals(MidiPresets.MPK_MINI, MidiPresets.forDevice("MPK Mini IV MIDI 1"))
        assertEquals(MidiPresets.MPK_MINI_MK2, MidiPresets.forDevice("MPKmini2"))
        assertEquals(MidiPresets.MPK_MINI_MK2, MidiPresets.forDevice("MPK Mini Mk II"))
        assertNull(MidiPresets.forDevice("DDJ-400"))
        assertNull(MidiPresets.forDevice("MPK249"))
    }

    @Test fun pluggingItInSetsItUpWhenNothingIsLinked() {
        val mixer = Mixer(44100)
        val r = MidiRouter(mixer, Console(mixer, NoHost()), {}, {}, {})
        var saved = 0
        r.saveMap = { saved++ }
        val msg = r.connected("MPK mini 3")
        assertTrue(msg.startsWith("Akai MPK mini connected"), msg)
        assertEquals(1, saved)
        assertFalse(r.map.isEmpty)
        // The knobs: K1 = crossfader, K2 = volume A.
        r.handle(cc(70, 0)); assertEquals(-1f, mixer.crossfader)
        r.handle(cc(71, 0)); assertEquals(0f, mixer.decks[0].volume)
        r.handle(cc(77, 127)); assertEquals(1f, mixer.bass.volume)
        // Bank A pad 1 (channel 10, note 36) fires sampler pad 1; again stops it.
        r.handle(note(9, 36, 100)); r.handle(note(9, 36, 0)); assertTrue(mixer.sampler.isPlaying(0))
        r.handle(note(9, 36, 100)); r.handle(note(9, 36, 0)); assertFalse(mixer.sampler.isPlaying(0))
        // Plugging in again keeps the user's own links.
        r.map.clear(); r.map.bind(MidiBinding(MidiControl(MidiControl.Kind.CC, 0, 70), MidiAction.of("master")!!))
        assertTrue(r.connected("MPK mini 3").contains("ready layout is in"))
        assertEquals(1, saved)
    }

    @Test fun keysPlayTheInstrumentWithVelocityBendAndSustain() {
        val mixer = Mixer(44100)
        val r = MidiRouter(mixer, Console(mixer, NoHost()), {}, {}, {})
        r.map = MidiPresets.MPK_MINI.map()
        var first = 0
        r.onFirstNote = { first++ }
        r.handle(note(0, 48, 90))
        assertTrue(mixer.bass.active); assertEquals(1, first)
        // Joystick and pedal don't break anything, and a released key stops.
        r.handle(MidiEvent(MidiControl(MidiControl.Kind.BEND, 0, 0), 1f, 127, true))
        r.handle(cc(1, 127)); r.handle(cc(64, 127)); r.handle(cc(64, 0))
        r.handle(note(0, 48, 0))
        val out = FloatArray(2048)
        repeat(200) { mixer.render(out, 1024); assertTrue(out.all { it.isFinite() }) }
        assertFalse(mixer.bass.active)
        r.handle(note(0, 50, 60)); r.handle(note(0, 50, 0))
        assertEquals(1, first)
    }

    @Test fun everyLayoutLinkIsARealAction() {
        for (p in MidiPresets.ALL) {
            val m = p.map()
            assertEquals(24, m.bindings.size, p.name)
        }
    }
}
