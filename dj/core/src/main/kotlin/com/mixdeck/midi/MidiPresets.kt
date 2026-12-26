package com.mixdeck.midi

import com.mixdeck.midi.MidiControl.Kind

/**
 * Ready layouts for controllers MixDeck knows, so they work the moment they're plugged in. The
 * keys always play the instrument (they aren't linked), the joystick bends and modulates it.
 */
class MidiPreset(
    val name: String,
    /** One line for the notice when it's put in. */
    val summary: String,
    /** What each control does, for the setup screen: control → action id. */
    private val links: List<Pair<MidiControl, String>>,
    /** How the layout reads on the setup screen, one line per row of controls. */
    val sheet: List<String>,
) {
    fun map(): MidiMap = MidiMap().also { m ->
        for ((c, id) in links) MidiAction.of(id)?.let { m.bind(MidiBinding(c, it)) }
    }
}

object MidiPresets {
    private fun note(ch: Int, n: Int) = MidiControl(Kind.NOTE, ch, n)
    private fun cc(ch: Int, n: Int) = MidiControl(Kind.CC, ch, n)

    /**
     * Akai MPK mini (mk3, IV, Play) as it comes out of the box: pads on channel 10 (bank A notes
     * 36–43, bank B 44–51, bottom row first), knobs K1–K8 on CC 70–77, keys and joystick on channel 1.
     * The mk II sends its knobs as CC 1–8 instead ([knobBase] 1).
     */
    private fun mpk(name: String, knobBase: Int): MidiPreset {
        val ch = 9
        val pads = listOf(
            36 to "pad0", 37 to "pad1", 38 to "pad2", 39 to "pad3",   // bank A bottom row: the sampler pads
            40 to "play0", 41 to "play1", 42 to "mix", 43 to "next",  // bank A top row
            44 to "hc0_0", 45 to "hc1_0", 46 to "hc2_0", 47 to "hc3_0", // bank B bottom row: deck A hot cues
            48 to "hc0_1", 49 to "hc1_1", 50 to "hc2_1", 51 to "hc3_1", // bank B top row: deck B hot cues
        ).map { (n, id) -> note(ch, n) to id }
        val knobs = listOf("xfader", "vol0", "vol1", "filter0", "filter1", "low0", "low1", "keysVol")
            .mapIndexed { i, id -> cc(0, knobBase + i) to id }
        return MidiPreset(name, "pads, knobs and keys are ready", pads + knobs, listOf(
            "Keys: play the instrument (KEYS → pick a sound) · joystick: bend and wobble · sustain pedal works",
            "Pads, bank A: bottom = 4 sampler pads · top = ▶ A, ▶ B, MIX, NEXT",
            "Pads, bank B: bottom = hot cues 1–4 of deck A · top = hot cues 1–4 of deck B",
            "Knobs K1–K8: crossfader, volume A, volume B, filter A, filter B, bass A, bass B, instrument volume",
        ))
    }

    val MPK_MINI = mpk("Akai MPK mini", 70)
    val MPK_MINI_MK2 = mpk("Akai MPK mini mk II", 1)

    /** Every ready layout, for the setup screen's list. */
    val ALL = listOf(MPK_MINI, MPK_MINI_MK2)

    /** The ready layout for a controller called [name], or null when MixDeck doesn't know it. */
    fun forDevice(name: String): MidiPreset? {
        val n = name.lowercase().replace(" ", "")
        return when {
            !n.contains("mpk") || !n.contains("mini") -> null
            n.contains("mkii") || n.contains("mk2") || n.contains("mini2") -> MPK_MINI_MK2
            else -> MPK_MINI
        }
    }
}
