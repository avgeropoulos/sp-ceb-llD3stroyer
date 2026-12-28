package com.mixdeck.ui

/** The help guide's content, shared by the phone and desktop apps. */
object Guide {
    val blue = 0xFF29B6F6.toInt()
    val orange = 0xFFFF7043.toInt()
    val green = 0xFF00E676.toInt()
    val amber = 0xFFFFA000.toInt()
    val loopGreen = 0xFF32CD32.toInt()
    val purple = 0xFFB388FF.toInt()
    val pink = 0xFFFF4081.toInt()
    val red = 0xFFFF1744.toInt()
    val grey = 0xFF8A8A96.toInt()
    val yellow = 0xFFFFEB3B.toInt()
    val teal = 0xFF1DE9B6.toInt()

    /**
     * One row of the guide. [computerText] (and [computerChip]) replace the phone's words on a
     * computer; without them the computer gets the phone's text with "tap" said as "click".
     * [phoneOnly] rows (e.g. Share) aren't shown on a computer.
     */
    class Item(
        val chip: String, val color: Int, val text: String,
        val computerText: String? = null, val phoneOnly: Boolean = false, val computerChip: String? = null,
    )
    class Section(val title: String, val color: Int, val items: List<Item>)

    /** The guide written for the device it's read on: a [computer] (mouse, keyboard) or a phone. */
    fun sections(computer: Boolean): List<Section> = if (!computer) all else all.map { s ->
        Section(s.title, s.color, s.items.filter { !it.phoneOnly }.map {
            Item(it.computerChip ?: it.chip, it.color, it.computerText ?: clickify(it.text))
        })
    }

    /** "Your first mix" steps, written for a [computer] or a phone. */
    fun firstMix(computer: Boolean): List<String> = if (computer) firstMixPhone.map(::clickify) else firstMixPhone

    /** Says the phone's "tap" as "click", for a computer. */
    internal fun clickify(s: String) = s
        .replace(Regex("\\bDouble-tap\\b"), "Double-click").replace(Regex("\\bdouble-tap\\b"), "double-click")
        .replace(Regex("\\bTap\\b"), "Click").replace(Regex("\\btap\\b"), "click")
        .replace(Regex("\\btaps\\b"), "clicks").replace(Regex("\\btapping\\b"), "clicking")

    private val all = listOf(
        Section("Getting songs", blue, listOf(
            Item("LOAD", blue, "Pick a song for that deck. Left LOAD is deck A (blue), right LOAD is deck B (orange).",
                computerText = "Pick a song for that deck. Left LOAD is deck A (blue), right LOAD is deck B (orange). The A and B keys do the same."),
            Item("Suggested", teal, "Songs that fit after the one on the other deck, best first: from YouTube, then the ones on your phone. NEXT opens this list for the free deck.",
                computerText = "Songs that fit after the one on the other deck, best first: from YouTube, then the ones on this computer. NEXT opens this list for the free deck."),
            Item("YouTube", blue, "Search for songs. \"Songs\" searches YouTube Music; switch to \"Videos\" for remixes, live sets and mashups. You can paste a YouTube link too."),
            Item("Spotify", blue, "Paste a Spotify playlist, album or song link (in Spotify: Share → Copy link). Tap a song and MixDeck finds its audio on YouTube Music."),
            Item("Share", blue, "In the YouTube or Spotify app, tap Share → MixDeck to send a song straight here.", phoneOnly = true),
            Item("My songs", blue, "Everything you've loaded before. These load instantly and work offline. Hold one to delete it.",
                computerText = "Everything you've loaded before. These load instantly and work offline. Select one and click Delete to remove it."),
            Item("Phone files", blue, "Load an MP3, M4A, FLAC, WAV or other audio file from your phone.",
                computerChip = "Files", computerText = "Load an MP3, M4A, FLAC, WAV, OGG or other audio file from this computer."),
        )),
        Section("The screen, top to bottom", grey, listOf(
            Item("Title", grey, "Song, artist, time left (flashes red in the last 30 seconds), BPM, key and tempo change. Tap it for BPM fixes and Eject."),
            Item("Overview", grey, "The whole song as a strip. The white line is where you are. Tap anywhere to jump there. The coloured line under it shows the song's parts: blue = verse, pink = chorus or drop, orange = build-up, purple = break, grey = intro and outro. The light stretch with a green edge is the best place to MIX."),
            Item("Waveform", grey, "A close-up that scrolls past the white centre line. Tall coloured parts are bass (kick drums), white is mids, light blue is treble. The tick marks are beats; long ticks are every 4th beat. When two songs are in time, their ticks line up."),
            Item("Markers", amber, "Orange C = your cue point. Coloured 1-4 = hot cues. A green band = the active loop."),
        )),
        Section("What to play next", teal, listOf(
            Item("NEXT", teal, "Suggests songs that fit after the one that's playing, best first, and loads your pick onto the free deck, already synced. Then tap MIX, or press ▶ when the moment's right. It blinks when a song is near its end (about a minute plus the MIX time) if nothing new is waiting."),
            Item("MIX", teal, "Blends the playing song into the one waiting on the other deck, like a DJ. It picks the bar to start on, where the new song comes in, how long to blend and how: nobody sings over anybody, drops land right, and a song whose key clashes is moved a semitone or two to fit, or overlaps only briefly. The two stay on the same beat, the basses swap, and the tempo glides to the new song's own. When their tempos are too far apart to match, the old song leaves on an echo and the new one starts right on the beat. When MIX blinks with a countdown, tap it and the blend goes to the best place in the song. Touch the crossfader or a knob MIX is turning to take over. Hold MIX to change the longest blend (4, 8, 16 or 32 bars); in ☰ → Settings you can always use Smooth, Echo out, Filter or Quick instead of Auto.",
                computerText = "Blends the playing song into the one waiting on the other deck, like a DJ. It picks the bar to start on, where the new song comes in, how long to blend and how: nobody sings over anybody, drops land right, and a song whose key clashes is moved a semitone or two to fit, or overlaps only briefly. The two stay on the same beat, the basses swap, and the tempo glides to the new song's own. When their tempos are too far apart to match, the old song leaves on an echo and the new one starts right on the beat. When MIX blinks with a countdown, click it and the blend goes to the best place in the song. Move the crossfader or a knob MIX is turning to take over. Hold MIX to change the longest blend (4, 8, 16 or 32 bars); in ☰ → Settings you can always use Smooth, Echo out, Filter or Quick instead of Auto."),
            Item("AUTO", green, "Auto DJ: keeps the music going by itself. With nothing loaded it asks what kind of music to start with. Then it finds the best next song on YouTube or among yours, loads it, waits for the right place in the playing song (MIX counts down to it) and blends, again and again. You can step in any time: load another song on the free deck, tap MIX to go now (tap it again and that blend comes later in the song), or stop the music. Tap AUTO again to switch it off; the music plays on. On mobile data it listens to fewer songs before it picks one.",
                computerText = "Auto DJ: keeps the music going by itself. With nothing loaded it asks what kind of music to start with. Then it finds the best next song on YouTube or among yours, loads it, waits for the right place in the playing song (MIX counts down to it) and blends, again and again. You can step in any time: load another song on the free deck, click MIX to go now (click it again and that blend comes later in the song), or stop the music. Click AUTO again to switch it off; the music plays on."),
            Item("8A", teal, "A song's key on the key wheel (DJs call it the Camelot wheel). Keys mix smoothly when they have the same number, a number next door (8A → 9A), or the same number with the other letter (8A → 8B). Next-door keys also get similar colours."),
            Item("↑ ↓ ~", teal, "The key shown is the one you hear. ↑ or ↓ means the song has been moved up or down: by a semitone or two to fit the other deck, or by the tempo slider when the deck's KEY button is off (6% faster is a semitone higher). ~ means it's between two keys."),
            Item("★★★★★", yellow, "How good a song is to play next: how it mixes (key, tempo, energy, sound), whether people often play the two together, and what you like. Tap it to see the reasons. Big tempo changes cost stars: a song pulled too far from its own speed sounds rushed or dragging."),
            Item("Direction", teal, "Keep the vibe (same energy), Build up (a bit more) or Cool down (a bit less). Energy goes from 1 (chilled) to 10 (peak time)."),
            Item("YouTube", teal, "Suggested finds songs on YouTube that go with the playing one, listens to a bit of each (about 1 MB) and ranks them as it goes. Nothing is saved until you load one. \"More like this\" asks for another batch. Songs already on your phone are listed below them. On Wi-Fi MixDeck gets them ready while a song plays, so they're there when you tap NEXT; ☰ → Settings can turn that off.",
                computerText = "Suggested finds songs on YouTube that go with the playing one, listens to a bit of each and ranks them as it goes. Nothing is saved until you load one. \"More like this\" asks for another batch. Songs already on this computer are listed below them. MixDeck gets them ready while a song plays, so they're there when you click NEXT; ☰ → Settings can turn that off."),
            Item("Not for me", teal, "Hold a suggestion and pick Not for me: MixDeck never suggests it again, and suggests fewer songs like it. It also learns from the songs you load, play and mix. What it learns stays on your phone.",
                computerText = "Right-click a suggestion and pick Not for me: MixDeck never suggests it again, and suggests fewer songs like it. It also learns from the songs you load, play and mix. What it learns stays on this computer."),
            Item("TWIST", pink, "\"Find twists\" looks for songs from another style or era that still mix with the playing one: the same tempo (or half or double), a key next door and similar energy, like a 2000s hip-hop song into a funk or Afrobeats record. The ones that fit are marked TWIST, with why."),
        )),
        Section("Each deck", blue, listOf(
            Item("▶ / ❚❚", green, "Play and pause. While the other deck plays in time (after SYNC), ▶ waits for its next beat so the two start together (Quantize, in Settings)."),
            Item("CUE", amber, "Your starting point. Stopped: tap to set it here. Hold to listen from it, let go to jump back. Playing: tap to jump back and stop."),
            Item("Jog wheel", blue, "With VINYL on, touch the middle and move your finger to scratch like a record. Turn the outer edge to speed up or slow down for a moment and line up the beats by ear. The middle shows the BPM and key, and the four dots count the beats.",
                computerText = "With VINYL on, drag the middle to scratch like a record. Drag round the outer edge, or scroll over the wheel, to speed up or slow down for a moment and line up the beats by ear. The middle shows the BPM and key, and the four dots count the beats."),
            Item("VINYL", blue, "On: the middle of the jog wheel scratches. Off: the whole wheel nudges the tempo."),
            Item("SYNC", blue, "Matches this deck's tempo and beat to the other deck in one tap, and keeps them together, even when a live band speeds up or slows down. It lights up while the two are in time. Move the tempo slider or the jog wheel and you're in charge again; if it blinks, the beats have come apart: tap it to line them up."),
            Item("KEY", blue, "Lit: changing the tempo (with the slider, SYNC or MIX) leaves the song's key alone, so voices keep sounding natural. Off: the deck works like vinyl, faster is higher and slower is lower. Hold it to move the song a semitone or two (a semitone is one piano key) so its key fits the other deck's, and hold it again to put it back. When keys clash, MIX and SYNCed suggestions do that by themselves."),
            Item("Tempo", blue, "The slider next to the jog wheel. Down = faster, up = slower (like club decks). ±8 changes the range to ±16 or ±50%. Double-tap the slider to go back to 0%."),
        )),
        Section("Hot cues", red, listOf(
            Item("1 2 3 4", red, "Tap an empty pad to save a spot in the song. Tap it again any time to jump straight there. Hold a lit pad to clear it. Great for jumping to the drop or the chorus."),
        )),
        Section("Loops", loopGreen, listOf(
            Item("1 2 4 8", loopGreen, "Loop that many beats, starting on the beat. Tap again to leave the loop. Use it to make an intro longer while you get the next song ready."),
            Item("½  ×2", loopGreen, "Make the loop half or twice as long. Halving a few times builds up tension."),
            Item("IN  OUT", loopGreen, "Make your own loop: IN marks the start, OUT marks the end. Tap OUT again to leave the loop, and once more to go back into it."),
        )),
        Section("Effects", purple, listOf(
            Item("ECHO…", purple, "Tap to choose the effect: ECHO, FLANGER (jet sweep), REVERB (big room), CRUSH (lo-fi)."),
            Item("FX", purple, "Turns the effect on and off. Echo and reverb fade out naturally when you turn them off, which is a classic way to end a song."),
            Item("AMT", purple, "How strong the effect is. Effects follow the beat. Change the echo timing from the deck menu (tap the song title)."),
        )),
        Section("Mixer (middle)", orange, listOf(
            Item("TRIM", orange, "Loudness of the song. Songs are evened out automatically; use this to fine-tune."),
            Item("HI MID LOW", orange, "Treble, mids and bass. All the way left cuts that part completely. Tip: cut the bass of the incoming song, then swap the basses on a downbeat."),
            Item("FILTER", purple, "Left = muffled (low-pass), right = thin (high-pass), middle = off. Sweep it for build-ups."),
            Item("Fader", orange, "The tall sliders are each deck's volume. The bars next to them show its level; keep them out of the red."),
            Item("🎧", amber, "Pre-listen. With headphones in, tap 🎧 and say yes to split cue: your right ear hears the decks marked 🎧, your left ear hears the mix."),
            Item("Crossfader", grey, "The bottom slider blends from deck A (left) to deck B (right). In ☰ → Settings choose Sharp for scratching."),
            Item("Sampler", pink, "Four pads: tap to fire a sound effect over the mix, tap again to stop it. Hold a pad to pick its sound from 28: effects (horn, siren, laser, zap, riser, downlifter, whoosh, rewind, scratch, tape stop, vinyl crackle), drums (kick, snare, clap, hi-hats, crash, tom, shaker, snare roll, cowbell), hits (drop, impact, sub boom, orchestra hit, brass stab, chime) and a \"Hey!\" shout."),
        )),
        Section("Recording & mixes", red, listOf(
            Item("REC", red, "Starts recording everything you hear. Hold REC to stop: the mix is saved straight away in My mixes, where you can rename it."),
            Item("My mixes", red, "☰ → My mixes: play your mixes back, share them, rename or delete them. They're saved in Music/MixDeck as M4A files.",
                computerText = "☰ → My mixes: play your mixes back, show them in their folder, rename or delete them. They're saved in Music/MixDeck as M4A files."),
        )),
        Section("Menu & help", yellow, listOf(
            Item("?", yellow, "Labels every control on the DJ screen. Tap anywhere to close the labels.",
                computerText = "Labels every control and shows its keyboard key. Press H or Esc, or click anywhere, to close."),
            Item("☰", grey, "My mixes, Settings (volumes, crossfader curve, Quantize, MIX length and style, split cue), MIDI controller setup, this guide, the tutorial, and updates."),
            Item("KEYS", 0xFF7C4DFF.toInt(), "Opens eight keys over the song strips that play an instrument in the key of the song you hear, so whatever you tap fits. " +
                "The sound button picks the instrument: basses (finger, pick, slap, upright, fretless, sweet, analog, acid, 808…), Greek strings (bouzouki, old 3-course bouzouki, tzouras, baglamas), electric and acoustic guitar, " +
                "electric piano, organ, strings and a synth lead. LOW / HIGH changes the octave; Settings has its volume. It's recorded with your mix.",
                computerText = "Opens eight keys over the song strips that play an instrument in the key of the song you hear: play them with S D F G J K L ; or click them. " +
                    "The sound button picks the instrument: basses (finger, pick, slap, upright, fretless, sweet, analog, acid, 808…), Greek strings (bouzouki, old 3-course bouzouki, tzouras, baglamas), electric and acoustic guitar, " +
                    "electric piano, organ, strings and a synth lead. LOW / HIGH changes the octave; Settings has its volume. It's recorded with your mix."),
            Item("MIDI keyboard", 0xFF7C4DFF.toInt(), "A MIDI keyboard (like an Akai MPK mini) plays the instrument chosen in KEYS: as loud as you hit the keys, " +
                "with the pitch-bend wheel or joystick, the mod wheel (vibrato; tremolo picking on the bouzouki) and a sustain pedal. " +
                "An MPK mini is set up by itself: bank A pads = 4 sampler pads, ▶ A, ▶ B, MIX, NEXT; bank B pads = hot cues; knobs = crossfader, volumes, filters, bass, instrument volume."),
            Item("MIDI controller", grey, "Plug a DJ controller or MIDI keyboard into the phone with USB (most phones need a USB-C adapter). " +
                "In ☰ → MIDI controller, tap a row, then move that knob, fader or button on the controller. After that it drives MixDeck.",
                computerText = "Plug a DJ controller or MIDI keyboard into the computer. In ☰ → MIDI controller, click a row, then move that knob, " +
                    "fader or button on the controller. After that it drives MixDeck."),
            Item("⬆ Update", yellow, "A green dot on ☰ means a new MixDeck is out. ☰ → ⬆ Update downloads it while you keep mixing; then tap Install. " +
                "MixDeck closes while Android installs it; open it again when it's done (with notifications on, a notification brings you back).",
                computerText = "A green dot on ☰ means a new MixDeck is out. ☰ → ⬆ Update downloads it while you keep mixing; then choose " +
                    "Restart now or When I quit. Restart now opens MixDeck again by itself; When I quit puts the update in as MixDeck closes."),
            Item("Title tap", grey, "If the BPM looks wrong (half or double), fix it from the deck menu. \"Put the first beat here\" re-aligns the beat ticks.",
                computerChip = "Title click"),
            Item("Knobs", grey, "Drag up or down. Double-tap any knob or slider to reset it.",
                computerText = "Drag up or down, or scroll the mouse wheel over them. Double-click to reset."),
            Item("Credits", grey, "MixDeck learned to hear beats, song parts, singing and keys from music collections that researchers share openly: " +
                "Beat This! (Jan Schlüter, Francesco Foscarin), the Jamendo Corpus for Singing Voice Detection (Mathieu Ramona), " +
                "OpenMIC-2018 (Eric Humphrey, Simon Durand, Brian McFee) and BabySlakh (Ethan Manilow and others), all CC BY 4.0, " +
                "and the Beatport EDM Key Dataset (Ángel Faraldo), CC BY-SA 4.0. Songs from YouTube come in through NewPipe Extractor (GPL 3.0)."),
        )),
    )

    private val firstMixPhone = listOf(
        "Tap the left LOAD and pick a song for deck A. Press ▶. Push the crossfader all the way left.",
        "Tap the right LOAD and pick a song for deck B, or tap NEXT for songs that fit after deck A's. Don't play it yet.",
        "On deck B, tap SYNC so it matches deck A's tempo.",
        "Turn deck B's LOW knob all the way left (no bass), so the two kick drums don't clash.",
        "Wait for a new section to start on deck A (the long beat ticks help), then press ▶ on deck B: it starts exactly on the beat, and SYNC keeps it there.",
        "Slowly slide the crossfader to the middle. Now both songs are playing together.",
        "On a strong beat, turn deck A's LOW all the way left and deck B's LOW back to the middle: the bass has switched songs.",
        "Slide the crossfader all the way right. Deck B is now playing on its own: you've done your first mix!",
        "Tip: tap REC before you start, and the whole set is saved to My mixes.",
    )

}
