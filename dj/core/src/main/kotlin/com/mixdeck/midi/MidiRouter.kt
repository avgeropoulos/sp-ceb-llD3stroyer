package com.mixdeck.midi

import com.mixdeck.engine.Mixer
import com.mixdeck.ui.Console

/**
 * Makes a MIDI controller drive the console: every [MidiEvent] is looked up in the [map] and done
 * to the [mixer], exactly as the on-screen control would. While [learning] is set, the next
 * control that suits that action is linked to it instead.
 *
 * Events come in on the controller's own thread; things that open a window ([openLibrary],
 * [next], [record]) are handed to the host, which runs them on its screen thread.
 */
class MidiRouter(
    private val mixer: Mixer,
    private val console: Console,
    private val openLibrary: (deck: Int) -> Unit,
    private val next: () -> Unit,
    private val record: () -> Unit,
) {
    @Volatile var map = MidiMap()

    /** The action waiting for a control to be moved (setup screen), or null. */
    @Volatile var learning: MidiAction? = null

    /** Called (on the controller's thread) when [learning] got its control. */
    @Volatile var onLearned: ((MidiBinding) -> Unit)? = null

    /** When the last message came in, for the "it works" light on the setup screen (System.nanoTime ms). */
    @Volatile var lastEventMs = 0L; private set

    private val held = HashSet<MidiControl>()

    private inline fun act(crossinline f: Mixer.() -> Unit) = synchronized(mixer.lock) { mixer.f() }

    @Synchronized fun handle(e: MidiEvent) {
        lastEventMs = System.nanoTime() / 1_000_000
        mixer.midiInUse = true
        learning?.let { a ->
            val b = learn(a, e) ?: return
            map.bind(b)
            learning = null
            if (e.on) held += e.control      // its release must not fire anything
            onLearned?.invoke(b)
            return
        }
        val b = map[e.control] ?: run {
            // Anything not linked to a console control plays the instrument (KEYS): a MIDI keyboard's
            // keys (with how hard they're hit), its pitch-bend wheel or joystick, mod wheel and sustain pedal.
            when {
                e.control.kind == MidiControl.Kind.NOTE -> playNote(e)
                e.control.kind == MidiControl.Kind.BEND -> act { bass.bend(centered(e) * BEND_RANGE) }
                e.control.kind == MidiControl.Kind.CC && e.control.number == 1 -> act { bass.mod(e.value) }
                e.control.kind == MidiControl.Kind.CC && e.control.number == 64 -> act { bass.sustain(e.raw >= 64) }
            }
            return
        }
        val a = b.action
        if (a.key != null && !console.allows(a.key)) return
        when (a.type) {
            MidiType.BUTTON, MidiType.HOLD -> {
                // A button sends "down" once; a knob used as a button passes the middle once.
                val was = e.control in held
                if (e.on == was) return
                if (e.on) held += e.control else held -= e.control
                if (e.on) press(a) else if (a.type == MidiType.HOLD) release(a)
            }
            MidiType.KNOB -> turn(a, e.value)
            MidiType.CENTER -> turn(a, centered(e))
            MidiType.WHEEL -> {
                val steps = if (b.wheel == WheelMode.CENTERED) e.raw - 64 else if (e.raw < 64) e.raw else e.raw - 128
                if (steps != 0) act { decks[a.deck].jogMove(steps / STEPS_PER_TURN) }
            }
        }
    }

    /** Notes sounding from a MIDI keyboard: control → the note it started. */
    private val playing = HashMap<MidiControl, Int>()

    /** Told (on the controller's thread) when a MIDI keyboard first plays the instrument, to say which sound it is. */
    @Volatile var onFirstNote: (() -> Unit)? = null
    private var firstNoteSaid = false

    /**
     * A MIDI keyboard key: plays the instrument at the pitch it was played, as loud as it was hit.
     * Bass sounds fold very high keys down an octave or two, so a 25-key keyboard always reaches the low end.
     */
    private fun playNote(e: MidiEvent) {
        if (e.on) {
            if (console.tutorial != null) return
            var n = e.control.number
            if (mixer.bass.sound.group == com.mixdeck.engine.BassSound.Group.BASS) { while (n > 60) n -= 12; while (n < 21) n += 12 }
            playing[e.control]?.let { old -> act { bass.noteOff(old) } }
            playing[e.control] = n
            // Velocity 1..127 → 0.15..1: even a soft touch is heard.
            val vel = 0.15f + 0.85f * e.value
            act { bass.noteOn(n, vel) }
            if (!firstNoteSaid) { firstNoteSaid = true; onFirstNote?.invoke() }
        } else playing.remove(e.control)?.let { n -> if (n !in playing.values) act { bass.noteOff(n) } }
    }

    /** The binding [e] makes for [a], or null when that control doesn't suit it (e.g. a pad for a fader). */
    private fun learn(a: MidiAction, e: MidiEvent): MidiBinding? = when (a.type) {
        MidiType.BUTTON, MidiType.HOLD ->
            if (e.control.kind == MidiControl.Kind.NOTE && e.on || e.control.kind == MidiControl.Kind.CC && e.raw == 127) MidiBinding(e.control, a) else null
        MidiType.KNOB, MidiType.CENTER -> if (e.control.kind != MidiControl.Kind.NOTE) MidiBinding(e.control, a) else null
        MidiType.WHEEL ->
            if (e.control.kind == MidiControl.Kind.CC) MidiBinding(e.control, a, if (e.raw in 56..72) WheelMode.CENTERED else WheelMode.TWOS) else null
    }

    /** -1..1 with the control's middle exactly 0. */
    private fun centered(e: MidiEvent): Float =
        if (e.control.kind == MidiControl.Kind.BEND) (e.value * 16383f - 8192f).let { if (it < 0) it / 8192f else it / 8191f }
        else (e.raw - 64).let { if (it < 0) it / 64f else it / 63f }

    private fun press(a: MidiAction) {
        val i = a.deck
        val id = if (i >= 0) a.id.dropLast(1) else a.id
        when (id) {
            "play" -> if (mixer.decks[i].loaded) act { playPressed(i) } else openLibrary(i)
            "cue" -> act { decks[i].cueDown(quantize) }
            "sync" -> act { sync(i) }
            "key" -> console.keyTapped(i)
            "load" -> openLibrary(i)
            "touch" -> act { decks[i].jogTouch(true) }
            "phones" -> act { decks[i].headphone = !decks[i].headphone }
            "hc0_", "hc1_", "hc2_", "hc3_" -> act { decks[i].hotCue(id[2] - '0', quantize) }
            "loop1_", "loop2_", "loop4_", "loop8_" -> act { decks[i].autoLoop((id[4] - '0').toDouble(), quantize) }
            "half" -> act { decks[i].loopResize(0.5) }
            "double" -> act { decks[i].loopResize(2.0) }
            "fx" -> act { decks[i].fx.on = !decks[i].fx.on }
            "mix" -> console.mixTapped()
            "auto" -> console.autoTapped()
            "next" -> next()
            "rec" -> record()
            "keys" -> console.bassOpen = !console.bassOpen
            "soundNext", "soundPrev" -> {
                val all = com.mixdeck.engine.BassSound.values()
                val step = if (id == "soundNext") 1 else all.size - 1
                act { bass.allOff(); bass.sound = all[(bass.sound.ordinal + step) % all.size] }
                soundChanged?.invoke()
            }
            "pad0", "pad1", "pad2", "pad3" -> { val n = id[3] - '0'; act { if (sampler.isPlaying(n)) sampler.stop(n) else sampler.trigger(n) } }
        }
    }

    private fun release(a: MidiAction) {
        val i = a.deck
        when (a.id.dropLast(1)) {
            "cue" -> act { decks[i].cueUp() }
            "touch" -> act { decks[i].jogTouch(false) }
        }
    }

    private fun turn(a: MidiAction, v: Float) {
        val i = a.deck
        when (if (i >= 0) a.id.dropLast(1) else a.id) {
            "vol" -> act { decks[i].volume = v }
            "pitch" -> act { decks[i].pitch = v * decks[i].pitchRange }
            "hi" -> act { decks[i].eqHigh = v }
            "mid" -> act { decks[i].eqMid = v }
            "low" -> act { decks[i].eqLow = v }
            "filter" -> act { decks[i].filter = v }
            "trim" -> act { decks[i].trimDb = v * 12.0 }
            "amt" -> act { decks[i].fx.amount = v }
            "xfader" -> act { crossfader = v }
            "master" -> act { master = v }
            "keysVol" -> act { bass.volume = v }
        }
    }

    /** Told when a MIDI button changed the instrument's sound (to say which, and save it). */
    @Volatile var soundChanged: (() -> Unit)? = null

    /** Told when the links changed without the setup screen (a ready layout was put in), so the host saves them. */
    @Volatile var saveMap: (() -> Unit)? = null

    /**
     * A controller was plugged in: what the notice line says. A controller MixDeck knows (an
     * Akai MPK mini) gets its ready layout when nothing is linked yet.
     */
    fun connected(name: String): String {
        mixer.midiInUse = true
        val preset = MidiPresets.forDevice(name)
        if (preset != null && map.isEmpty) {
            map = preset.map()
            saveMap?.invoke()
            return "${preset.name} connected: ${preset.summary} · see ☰ → MIDI controller"
        }
        if (preset != null) return "${preset.name} connected · its ready layout is in ☰ → MIDI controller"
        return plugged(name, !map.isEmpty)
    }

    /** Lets go of everything held (the controller was unplugged mid-press). */
    @Synchronized fun releaseAll() {
        for (c in held) map[c]?.action?.let { if (it.type == MidiType.HOLD) release(it) }
        held.clear()
        playing.clear()
        mixer.midiInUse = false   // (another one that's still there says so with its next message)
        act { bass.allOff(); bass.sustain(false); bass.bend(0f); bass.mod(0f) }
    }

    companion object {
        /** How far the pitch-bend wheel or joystick bends a note, in semitones. */
        const val BEND_RANGE = 2f

        /** Jog steps for one full turn: a middle value for common controllers. */
        const val STEPS_PER_TURN = 300.0

        // Setup screen texts, shared by the phone and the computer.
        const val MENU = "MIDI controller…"
        const val TITLE = "MIDI controller"
        const val NONE = "No controller found. Plug one in with USB; it shows up here by itself."
        fun connected(names: List<String>) = "Connected: ${names.joinToString(", ")}"
        const val HOW = "Pick something from the list, then move that knob, fader or button on your controller. " +
            "Do it once for each control you want to use. Keys that aren't linked play the instrument (KEYS), " +
            "with pitch bend, mod wheel and sustain pedal."
        const val PRESETS = "Ready layout…"
        const val PRESET_ASK = "Replace your links with this controller's ready layout?"
        fun waiting(a: MidiAction) = "Now move the control for: ${a.label}"
        fun learned(b: MidiBinding) = "${b.action.label} ← ${b.control.label}"
        fun row(a: MidiAction, c: MidiControl?) = if (c == null) a.label else "${a.label}   ←   ${c.label}"
        const val CLEAR_ONE = "Remove"
        const val CLEAR_ALL = "Remove all"
        const val CLEAR_ASK = "Remove every link between your controller and MixDeck?"
        fun plugged(name: String, mapped: Boolean) =
            if (mapped) "MIDI controller connected: $name" else "MIDI controller connected: $name · set it up in ☰ → MIDI controller"
    }
}
