package com.herculesapollo.walk

import com.roccoquest.game.SfxBuilder
import com.roccoquest.game.Song

enum class WalkSound { GAV, ARP, ARP_ARP, SQUEAK, SPLASH, CATCH, TREAT, JUMP, BELL, OUCH, HISS, SKUNK, WHOA, TEAM, HOME, DIG, ZOOM, POOF }

/** DAY is the walk with both dogs; HERC (lively) and APOLLO (calm) are each dog's own tune when you play as them. */
enum class WalkTune { NONE, DAY, NIGHT, HERC, APOLLO }

/** Where the walk sends its sounds; the platform layer plays them. */
fun interface WalkAudio {
    fun play(s: WalkSound)

    /** Switches the looping background track; [WalkTune.NONE] silences it. */
    fun music(t: WalkTune) {}

    /** Speaks a line out loud where the platform supports it. */
    fun say(text: String) {}
}

/** Synthesizes the walk's sound effects as mono float samples at Chiptune.RATE. */
object WalkSynth {
    fun render(s: WalkSound): FloatArray = when (s) {
        // Hercules barks a gruff "GAV GAV!"; Apollo a high, bright "ARP!" (see BarkSynth).
        WalkSound.GAV -> BarkSynth.twice(BarkSynth.gav, gapSeconds = 0.09f, pitch = 0.96f)
        WalkSound.ARP -> BarkSynth.render(BarkSynth.arp)
        WalkSound.ARP_ARP -> BarkSynth.twice(BarkSynth.arp)
        else -> effect(s)
    }

    private fun effect(s: WalkSound): FloatArray = SfxBuilder().apply {
        when (s) {
            WalkSound.GAV, WalkSound.ARP, WalkSound.ARP_ARP -> {}
            WalkSound.SPLASH -> { noise(0.08f, 0.45f, 0.2f); noise(0.35f, 0.3f, 0.7f) }
            // A squeaky toy: two quick rubbery squeaks.
            WalkSound.SQUEAK -> {
                tone(1500f, 2600f, 0.06f, 0.25f, square = false); tone(0f, 0f, 0.03f)
                tone(2200f, 1500f, 0.09f, 0.25f, square = false)
            }
            // Digging: three quick scrabbles of dirt, then the prize.
            WalkSound.DIG -> {
                repeat(3) { noise(0.05f, 0.4f, 0.5f); tone(0f, 0f, 0.03f) }
                tone(880f, 1320f, 0.12f, 0.25f)
            }
            // The zoomies kicking in: a swoop up and a happy trill.
            WalkSound.ZOOM -> {
                tone(300f, 1500f, 0.22f, 0.28f, square = false)
                notes(floatArrayOf(1320f, 1568f, 1760f, 2093f), 0.045f, 0.25f, lastHold = 0.12f)
            }
            // A snowman falling apart: a soft thump of snow.
            WalkSound.POOF -> { noise(0.05f, 0.35f, 0.9f); noise(0.25f, 0.3f, 0.15f); tone(520f, 780f, 0.08f, 0.2f, square = false) }
            WalkSound.CATCH -> notes(floatArrayOf(660f, 880f, 1320f), 0.05f, 0.28f, lastHold = 0.12f)
            WalkSound.TREAT -> { tone(1175f, 1175f, 0.05f, decay = false); tone(1568f, 1568f, 0.18f) }
            WalkSound.JUMP -> tone(300f, 560f, 0.12f, 0.25f)
            WalkSound.BELL -> {
                tone(2093f, 2093f, 0.12f, 0.18f, square = false); tone(2093f, 2093f, 0.2f, 0.18f, square = false)
            }
            WalkSound.OUCH -> { noise(0.06f, 0.45f, 0.3f); tone(500f, 160f, 0.3f, 0.35f) }
            WalkSound.HISS -> noise(0.4f, 0.3f, 0.05f)
            WalkSound.SKUNK -> { noise(0.5f, 0.4f, 0.9f); tone(140f, 70f, 0.35f, 0.3f) }
            WalkSound.WHOA -> tone(620f, 260f, 0.25f, 0.25f, square = false)
            WalkSound.TEAM -> notes(floatArrayOf(784f, 988f, 1175f, 1568f), 0.06f, lastHold = 0.2f)
            WalkSound.HOME -> notes(
                floatArrayOf(523f, 659f, 784f, 659f, 784f, 1047f, 0f, 988f, 1047f), 0.12f, 0.28f, lastHold = 0.7f,
            )
        }
    }.samples.toFloatArray()
}

/** Original looping tunes: a strolling daytime song and a hushed night-time one. */
object WalkSongs {
    private val day = Song(
        bpm = 132,
        lead = """
            C5/2 E5/2 G5/2 E5/2 F5/2 A5/2 G5/4
            E5/2 G5/2 C6/2 G5/2 A5/2 G5/2 E5/4
            F5/2 E5/2 D5/2 E5/2 F5/2 A5/2 G5/2 F5/2
            E5/2 D5/2 C5/2 D5/2 E5/4 C5/4
            A4/2 C5/2 F5/2 C5/2 A4/2 C5/2 F5/4
            G4/2 B4/2 D5/2 G5/2 F5/2 D5/2 B4/4
            C5/2 E5/2 G5/2 C6/2 B5/2 G5/2 A5/2 B5/2
            C6/4 G5/2 E5/2 C5/8
        """,
        harmony = """
            -/2 E4/2 -/2 G4/2 -/2 A4/2 -/2 G4/2
            -/2 E4/2 -/2 G4/2 -/2 C5/2 -/2 G4/2
            -/2 A4/2 -/2 C5/2 -/2 B4/2 -/2 D5/2
            -/2 G4/2 -/2 E4/2 -/2 G4/2 -/2 E4/2
            -/2 A4/2 -/2 C5/2 -/2 A4/2 -/2 C5/2
            -/2 B4/2 -/2 D5/2 -/2 B4/2 -/2 G4/2
            -/2 E4/2 -/2 G4/2 -/2 E4/2 -/2 G4/2
            -/2 E4/2 -/2 G4/2 -/8
        """,
        bass = """
            C3/4 G3/4 C3/4 G3/4
            C3/4 G3/4 A2/4 G2/4
            F2/4 C3/4 G2/4 D3/4
            C3/4 G2/4 C3/4 C3/4
            F2/4 C3/4 F2/4 C3/4
            G2/4 D3/4 G2/4 B2/4
            C3/4 G3/4 E3/4 G3/4
            C3/4 G2/4 C3/8
        """,
        drums = "k.h.s.h.k.k.s.h.",
        leadDuty = 0.5f,
    )

    private val night = Song(
        bpm = 100,
        lead = """
            A4/4 C5/2 E5/2 D5/4 C5/4
            B4/4 D5/2 G5/2 E5/8
            F5/4 E5/2 D5/2 C5/4 B4/4
            A4/4 B4/2 C5/2 A4/8
            E5/4 A5/2 G5/2 E5/4 D5/4
            C5/4 D5/2 E5/2 G4/8
            F4/2 A4/2 C5/2 F5/2 E5/4 D5/4
            C5/4 B4/2 G#4/2 A4/8
        """,
        harmony = "",
        bass = """
            A2/8 E3/8
            G2/8 E2/8
            F2/8 G2/8
            A2/8 E2/4 A2/4
            A2/8 E3/8
            C3/8 G2/8
            F2/8 D3/8
            E2/8 A2/8
        """,
        drums = "k...h...s...h...",
    )

    /** Hercules' run: fast and full of adrenaline, a driving bass and busy drums, in A minor. */
    private val herc = Song(
        bpm = 172,
        lead = """
            A4/1 C5/1 E5/2 A5/2 E5/2 G5/2 E5/2 D5/2 C5/2
            E5/2 E5/1 E5/1 G5/2 A5/2 B5/4 G5/4
            F5/2 E5/2 D5/2 F5/2 A5/2 G5/2 F5/2 D5/2
            E5/2 C5/2 B4/2 C5/2 E5/4 -/4
            A5/2 A5/1 G5/1 E5/2 D5/2 E5/2 G5/2 A5/4
            G5/2 G5/1 F5/1 D5/2 C5/2 D5/2 F5/2 G5/4
            F5/2 E5/2 F5/2 G5/2 A5/2 B5/2 C6/2 B5/2
            A5/4 E5/2 C5/2 A4/8
        """,
        harmony = """
            -/2 C4/2 -/2 E4/2 -/2 C4/2 -/2 E4/2
            -/2 B3/2 -/2 E4/2 -/2 G4/2 -/2 B4/2
            -/2 D4/2 -/2 F4/2 -/2 A4/2 -/2 F4/2
            -/2 G#4/2 -/2 B4/2 -/2 G#4/2 -/2 B4/2
            -/2 C4/2 -/2 E4/2 -/2 C4/2 -/2 E4/2
            -/2 B3/2 -/2 D4/2 -/2 B3/2 -/2 D4/2
            -/2 A3/2 -/2 C4/2 -/2 B3/2 -/2 D4/2
            -/2 C4/2 -/2 E4/2 -/8
        """,
        bass = """
            A2/2 A2/2 A3/2 A2/2 A2/2 A2/2 A3/2 A2/2
            E2/2 E2/2 E3/2 E2/2 G2/2 G2/2 G3/2 G2/2
            D2/2 D2/2 D3/2 D2/2 F2/2 F2/2 F3/2 F2/2
            E2/2 E2/2 E3/2 E2/2 E2/2 E2/2 E3/2 G#2/2
            A2/2 A2/2 A3/2 A2/2 A2/2 A2/2 A3/2 A2/2
            G2/2 G2/2 G3/2 G2/2 G2/2 G2/2 G3/2 G2/2
            F2/2 F2/2 F3/2 F2/2 G2/2 G2/2 G3/2 G2/2
            A2/2 A2/2 A3/2 A2/2 A2/8
        """,
        drums = "k.hhs.hkk.hhs.hs",
        leadDuty = 0.25f,
    )

    /** Apollo's stroll: slow and calm, with long soft notes, in D. */
    private val apollo = Song(
        bpm = 96,
        lead = """
            D5/4 F#5/4 A5/4 F#5/4
            E5/4 G5/4 F#5/8
            B4/4 D5/4 G5/4 F#5/4
            E5/8 A4/8
            D5/4 F#5/4 B5/4 A5/4
            G5/4 F#5/4 E5/8
            G5/4 F#5/4 E5/4 C#5/4
            D5/12 -/4
        """,
        harmony = """
            F#4/8 A4/8
            G4/8 A4/8
            G4/8 B4/8
            G4/8 E4/8
            F#4/8 D4/8
            B3/8 C#4/8
            B3/8 A3/8
            F#4/16
        """,
        bass = """
            D3/8 A2/8
            A2/8 D3/8
            G2/8 B2/8
            A2/8 A2/8
            D3/8 B2/8
            G2/8 A2/8
            E2/8 A2/8
            D3/16
        """,
        drums = "k.......h...h...",
        leadDuty = 0.5f,
    )

    fun of(t: WalkTune): Song? = when (t) {
        WalkTune.NONE -> null
        WalkTune.DAY -> day
        WalkTune.NIGHT -> night
        WalkTune.HERC -> herc
        WalkTune.APOLLO -> apollo
    }
}
