# Rocco's Quest, Μπουζούκι and Sitar Sitara

This repository has three Android apps:

* **[Μπουζούκι](#μπουζούκι-the-greek-bouzouki-app)**: a playable Greek bouzouki that prepares the
  bouzouki tab of YouTube songs on the phone, with the **Bouzouki Hero** game inside.
* **[Sitar Sitara](#sitar-sitara-सितार-सितारा)**: the same for the sitar. It writes any song's sitar line as
  sargam on the taal, with the **Sitar Superstar** game inside.
* **[Rocco's Quest](#roccos-quest)**: a retro side-scrolling platformer.

## Sitar Sitara (सितार सितारा)

<img src="docs/sitar-superstar.png" width="300" alt="Sitar Superstar gameplay">

*Sitara* is Hindi for star. Search YouTube (or share a video from the YouTube app, or pick an audio file), and
the app prepares the song on the phone: it downloads the audio, removes the singer, listens for the sitar, and
writes the line the way a sitar player reads it:

* **Sargam, not fret numbers**: S R G m P D N, komal as small letters (r g d n), tivra Ma as M, a dot above or
  below for the upper or lower octave. One tap switches to Devanagari (सा रे ग म प ध नि, komal with a line
  below, tivra Ma with a stroke above).
* **Sa is worked out from the notes**, or you set it (most sitars are tuned to C# or D).
* **The scale**: the thaat it fits (Kalyan, Bhairavi, Kafi...) and ragas that use it, or a five-note raga
  (Bhupali, Malkauns...). A best guess: ragas sharing a scale differ in their phrases, which the app doesn't judge.
* **On the taal**: Teentaal, Keherwa, Dadra, Rupak, Jhaptaal, Ektaal or Deepchandi, one box per matra, with
  vibhags marked X, 2, 0, 3. The beat tracker can't hear where sam is, so the count starts at the first note.
* **Meend**: a note reached by pulling the string, without a new stroke, is marked ~, and the pitches the glide
  passes through aren't written as notes. Fast repeated strokes (diri) are marked *.
* The video plays above the notation, the matra being played lit; tap a matra to play from there. Share the
  sargam as text.

**Sitar Superstar** is Bouzouki Hero played on a song's sitar line: the notes come down a teak neck named as
sargam, lower swaras on the left, and the boost meter shouts *Wah!* instead of *Opa!*

**Install**: download **SitarSitara.apk** from the
[Sitar Sitara release](https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/tag/sitar-sitara) on your
phone. After that the app updates itself: **⬆ Update** on its first screen installs the newest build. It is its
own app (`com.sitarsitara`, its own signing key and update channel), so it installs next to Μπουζούκι and
never touches its updates.

**How the notes are found**: Μπουζούκι's song analysis (the voice-removal model, Spotify's Basic Pitch, and
Μπουζούκι's line following), asked for a line in a sitar's range. `sitar-core` then folds a meend's passing
pitches into one note and reads the line as sargam. Its tests run the real pitch model on a synthesised sitar
(a Yaman run, and meends between strokes). **It has not been tried on real sitar recordings yet**: a real
sitar's sympathetic strings and chikari will be harder than the synthesiser, so treat the sargam as a first
draft to correct by ear.

| Module | Does |
|---|---|
| `sitar-core` | Sargam (both scripts), Sa and thaat detection, the taal grid, meend folding. Plain Kotlin, tested on the JVM |
| `sitar` | The Android app: song screen, Sitar Superstar, background song preparation, in-app updates |
| `sitar-web` | The first version: a Python web app that does the same on a computer (see its README) |

## Bouzouki Hero (in Μπουζούκι)

<img src="docs/hero.png" width="300" alt="Bouzouki Hero gameplay">

A rhythm game like Guitar Hero, for bouzouki. Open it from **🎮 Bouzouki Hero** on Μπουζούκι's first
screen, or tap **🎮** on the song screen to play the song you're looking at.

**Songs come from Μπουζούκι's own analysis.** Prepare a song in **🎵 Play along with a YouTube song**
(search or paste a link). Μπουζούκι reads its audio, removes the singer, transcribes it with Basic Pitch
and fingers the bouzouki line. Every prepared YouTube song then appears in Bouzouki Hero, and its notes
are that tab, fingered for the bouzouki you chose (trichordo or tetrachordo). The video plays at the top
while you play. Four original built-in songs are there too.

**The buttons follow the tab.** Each note shows its course and fret (`D7` is the D course, fret 7;
trichordo courses are `d A D`). The buttons are your fingers: the left one is the open string, then
fingers 1 to 4 at the hand's current position, and each button shows which fret it is right now
(e.g. `0 5 6 7 8`). When the tab moves up or down the neck, the numbers move with it.

| | Buttons | Notes |
|---|---|---|
| Easy | 3 (some cover two frets) | Only the main notes, falling slowly, with a wide timing window |
| Medium | 4 | More of the line |
| Hard | 5 | Fast runs included |
| Expert | 5 | Every note, falling fast, with tight timing |

In a prepared song the analysis says how sure it is of each note. The easier the level, the surer a note
must be to become a button, so that Easy and Medium rarely ask for a note the bouzouki doesn't play;
Expert leaves out only the most doubtful ones.

Long notes and tremolo are hold notes. Hitting notes in a row raises a multiplier up to x4, and the
**OPA!** meter, once half full, gives double points for a while. Each song and difficulty keeps a best
score and a 1 to 5 star rating.

# Rocco's Quest

A retro side-scrolling platformer for Android.

Rocco, a plumber in a red cap, has to rescue **Princess Rosalie** (she wears pink) from
**King Krag**, a giant spiky-shelled turtle dragon. Grab the **Blaze Blossom** to
throw bouncing fireballs and take Krag down.

![Title screen](docs/title.png)

## The game

There are three worlds with four levels each:

| Level | Name | What's there |
|---|---|---|
| 1-1 | Meadow Hills | ? blocks, pipes, Grumblers and Shellbacks. Ends at a flagpole and castle. |
| 1-2 | Crystal Caverns | Underground, with blue bricks, coin runs and an exit door. |
| 1-3 | Cloudtop Heights | Clouds and floating islands over bottomless pits, plus winged Grumblers. |
| 1-4 | Krag's Fortress | Lava pits, then the first fight with King Krag. Pip has bad news... |
| 2-1 | Sunset Dunes | A desert at sunset, with pyramids and cacti in the background. |
| 2-2 | Deep Caverns | A longer, harder underground level. |
| 2-3 | Starlight Skyway | A night-time sky level with lots of flyers. |
| 2-3 | | ...and Krag Jr. attacks in his flying clown car! |
| 2-4 | Krag's Volcano | A long lava castle and a tougher fight with King Krag. |
| 3-1 | Frosty Peaks | Slippery snow and ice. Bring the Ice Flower! |
| 3-2 | Glacier Grotto | More snow, a Skip-a-Doo Toilet and Boomadaboom. |
| 3-3 | Blizzard Pass | Icy ledges and two Boomadabooms. |
| 3-4 | Pipe Gorge | Pipes, flyers and a Krag Jr. ambush. |
| 3-5 | Sky Armada | A sky level that ends in a Krag Jr. battle. |
| 3-6 | Krag's Last Stand | Krag Jr. in the great hall, then the final battle. Zoom the Hedgehog smashes the wall and you rescue Princess Rosalie! |
| ★-1 | Wonder Meadow | **Bonus**, unlocked by rescuing the princess. Harder, with a Wonder Flower. |
| ★-2 | Wonder Skies | **Bonus** sky level with Wonder mode, and a last showdown with Krag Jr. |

Power-ups come out of `?` blocks:

* **Super Mushroom**: Rocco grows big and can smash bricks.
* **Blaze Blossom**: Rocco turns white and red and throws bouncing fireballs.
* **Ice Flower**: Rocco turns light blue and throws iceballs that freeze enemies into ice
  blocks. You can stand on the blocks.
* **Boomerang Flower**: Rocco gets an orange and green outfit and throws a boomerang that comes
  back to him and grabs coins on the way.
* **Super Star**: 10 seconds of invincibility. Touching enemies bowls them over, and there's
  special music.
* **Mini Mushroom**: Rocco shrinks to tiny size and can float high into the sky. One hit and
  he's out, though!
* **Blue Shell**: Rocco wears a blue shell. FIRE launches a winged blue shell that hunts down
  the nearest enemy and explodes. Run, and he tucks into his shell and spins along, smashing
  enemies and bricks.
* **Bullet Blaster**: a cannon outfit. FIRE shoots big bullets that fly straight through walls
  and bowl over every enemy in their path (2 damage to bosses).

* **Builder Hammer**: a yellow hard hat. SMASH breaks bricks *and* silver blocks, and bonks bad guys.
* **1-Up Mushroom** (green): an extra life.

If you get hit with a flower power, you drop back to big Rocco. Big Rocco shrinks to small Rocco.

Moves:

* **Run**: double-tap a direction and keep holding it.
* **Crouch**: swipe down on the ground.
* **Butt slam**: swipe down in mid-air. It smashes straight through bricks, opens `?` blocks
  from above, knocks out enemies and sends a shockwave along the ground.
* **Grumblers**: stomp them or burn them. **Winged Grumblers** hop around. Stomp one once to clip its wings.
* **Shellbacks**: stomp one to hide it in its shell, then kick the shell into other enemies.
* **Clouds**: you can jump up through them from below and land on top.
* **King Krag**: breathes fire and jumps. Hit him with fireballs, iceballs or the boomerang
  (6 hits in the fortress, 10 in the volcano, 14 at the last stand), or get past him and touch
  the **axe** to drop the bridge into the lava.
* **Krag Jr.**: flies a clown car, drops spiked balls and swoops at Rocco. He shakes and shows a
  red **!** before each dive. The screen locks until you beat him (4 damage). Stomp the car
  (2 damage), butt slam it (3), or use a power-up. Each of his arenas has a Super Mushroom block.
* **Grab Krag's tail**: Krag is slow to turn around. Jump over him, and while his back is turned
  a **GRAB** button appears. Rocco spins him around and throws him into the sky!
* **Boomadaboom**: Krag's big cousin. He leaps at Rocco and lands with a smash that breaks bricks
  and hurts Rocco if he's standing nearby. Takes 3 stomps.
* **Friends**: Zoom the Hedgehog smashes the wall in front of the princess, Captain Zap (a space
  ranger) jets in now and then to zap a bad guy, and Ring-Ding Frog scoots by every couple of levels
  singing his crazy song. A bouncing **Puzzle Cube** is friendly: bounce on it for a super jump and a coin.
* **Skip-a-Doo Toilet**: crouch on it to flush yourself ahead to the next one.
* **Snack break**: between worlds, Rocco eats a donut and says "That's-a great!" out loud, using
  the phone's own text-to-speech with an Italian voice.
* **Save slots**: three save slots on the title screen. Progress is saved at the start of each level.
* **Wonder mode** (bonus levels): touch the Wonder Flower and the level goes wild. The sky turns
  rainbow, the ground wobbles, Rocco floats, and spike balls, coins and flyers rain down. Grab
  the **Wonder Seed** to end it and get 5000 points.
* You start with 3 lives, and 100 coins gives you an extra one. After a Game Over you continue
  from the start of the current world.

### Music

Every area has its own looping 8-bit tune. They are all original songs written for this game:
a bouncy meadow theme, a spooky cavern bass line, an airy sky waltz-pop, a tense castle march
and a fast boss battle theme. The music is synthesized on the phone, NES-style, with two square
waves, a triangle bass and noise drums, so there are no audio files. Tap the **♪** button
(top right) to turn the music on or off.

### Controls

* **Left half of the screen**: move left and right (you can slide your thumb between the arrows).
  Double-tap and hold to run.
* **Swipe down** anywhere: crouch, or butt slam while in the air.
* **JUMP** (hold it to jump higher) and **FIRE** on the right.
* **II** in the top-right corner pauses the game, and **♪** turns the music on or off.
* Keyboards and game controllers also work: arrow keys or WASD, Shift to run,
  Down or S to crouch/slam, Space to jump, X to fire, M for music.

## Installing on your phone

Every push builds an APK with GitHub Actions (see `.github/workflows/android.yml`):

1. On your phone, open one of these links in Chrome. Both APKs are also in the latest release
   on the repository page.
   * **https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/latest/download/Bouzouki.apk** (Μπουζούκι, with Bouzouki Hero)
   * **https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/latest/download/RoccosQuest.apk**
2. Download the APK and open it. If Android asks, allow your browser to install unknown apps.
3. To update, download the newest APK and open it. It installs over the old version and keeps
   your songs, recordings and scores. Every build is signed with the same key
   (`keystore/debug.keystore`) and has a higher version number. Builds made before this change
   used a random key, so if you have one of those installed, uninstall it once first.

## Building it yourself

You need JDK 17 and the Android SDK (Android Studio installs both).

```sh
./gradlew :app:assembleDebug       # Rocco's Quest: app/build/outputs/apk/debug/app-debug.apk
./gradlew :bouzouki:assembleDebug  # Μπουζούκι with Bouzouki Hero: bouzouki/build/outputs/apk/debug/bouzouki-debug.apk
./gradlew :core:test               # game-logic tests; also renders screenshots to core/build/screens
                                   # and the music to core/build/music/*.wav
./gradlew :hero-core:test          # the same for Bouzouki Hero (hero-core/build/screens and /music)
```

You can also open the folder in Android Studio and press Run.

## Code layout

* `core/`: the whole game in plain Kotlin with no Android dependencies. It covers physics, levels,
  enemies, the boss and rendering through a small `Gfx` interface. All art is pixel art defined
  in code (`Sprites.kt`), so the game has no image files.
  The music lives in `Songs.kt`, written in a tiny note notation, and `Chiptune.kt` turns it into audio.
* `app/`: the Android layer. A `SurfaceView` game loop, multitouch controls, a `Canvas`
  renderer, sound effects that are synthesized at startup, and a streaming music player.

Levels are built in `core/.../Level.kt` with a small builder, so adding a new one is a few lines.

The Bouzouki Hero game lives in `hero-core/`, in plain Kotlin: `Chart.kt` turns a bouzouki line into notes
and buttons for each difficulty, `Session.kt` is the gameplay and drawing, `Tunes.kt` holds the built-in
songs, and `Synth.kt` plays them. The Μπουζούκι app (below) hosts it.

## Μπουζούκι: the Greek bouzouki app

The repository also builds a second app, **Bouzouki.apk**, a playable Greek bouzouki:

**https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/latest/download/Bouzouki.apk**

To update, tap the **⬆ Update** button at the bottom of the first screen. The app downloads the new
version from GitHub itself and Android asks you to confirm, so you don't need the browser. The first time,
Android asks you to allow Bouzouki to install apps. Updates install over the old version and keep your settings.
Every build is signed with the same key (`bouzouki/signing/`) and gets a higher version number. The version is shown under the title.

* **Τρίχορδο / Τετράχορδο**: switch between the three-course trichordo (D A D, 26 frets) and the
  four-course tetrachordo (C F A D, 27 frets). The bass courses are octave pairs, like the real instruments.
* **Zoom**: pinch the neck with two fingers to fit more or fewer frets on screen. **⤢ Whole neck** fits
  every fret at once (the song screen starts that way). **⤡ Bigger** goes back to normal size.
* **Two screens**: on the first, pick the bouzouki, the dromos and the root note. It also spells out the
  scale and its arpeggio. **Παίξε ▶ Play the bouzouki** opens the neck on its own screen.
* **The whole neck**: the neck runs top to bottom with the nut at the top. Scroll down to reach the
  high frets by dragging the fret numbers on either side. Touch a course anywhere to pluck it,
  slide along it to glide between frets, and use several fingers for chords.
* **Δρόμοι (scales)**: the scale's notes are marked on the neck (root in red) for any root note. The Greek name
  comes first and the Western equivalent follows in parentheses:

  | Dromos | | Dromos | |
  |---|---|---|---|
  | Matzore (Major) | Ματζόρε | Sabah (Minor with flat 4th) | Σαμπάχ |
  | Minore (Natural Minor) | Μινόρε | Houzam (Major with sharp 2nd) | Χουζάμ |
  | Nihavent (Harmonic Minor) | Νιαβέντ | Segiah (Harmonic Major with sharp 2nd) | Σεγκιά |
  | Hitzaz (Phrygian Dominant) | Χιτζάζ | Pireotikos (Double Harmonic with sharp 4th) | Πειραιώτικος |
  | Hitzazkiar (Double Harmonic) | Χιτζαζκιάρ | Nikriz (Ukrainian Dorian) | Νικρίζ |
  | Ousak (Phrygian) | Ουσάκ | Tsinganikos (Hungarian Minor) | Τσιγγάνικος |
  | Kiourdi (Phrygian) | Κιουρντί | Kartsigar (Dorian with flat 5th) | Καρσιγάρ |
  | Rast (Mixolydian) | Ραστ | | |

* **The scale player** on the neck screen plays the dromos up and back down:
  * **⇣ Down the neck**: all the way up one string, from its first root to its highest root (two
    octaves). Choose the string with the buttons under it. The string is shaded on the neck.
  * **⇄ Across the neck**: across all the strings in one hand position, root to root. Move the
    position with ◀ ▶. The frets are shaded on the neck.
  * **Scale / Arpeggio**: play the whole dromos, or just its 1st, 3rd, 5th and 7th. The neck marks
    only the arpeggio notes when it's selected.
  * **Tremolo** re-picks held notes fast, bouzouki style. **✋ Mute** stops everything ringing.
* **🎵 Play along with a YouTube song** (like Chordify): paste a YouTube link, or tap **Share → Μπουζούκι**
  in the YouTube app. The first time, the app prepares the song in the background (a few minutes, with a
  progress notification):
  1. it reads the song's audio from YouTube,
  2. removes the singer's voice with an AI vocal remover (UVR MDX-Net, downloaded once, 67 MB),
  3. transcribes what's left into notes with Spotify's Basic Pitch (an old record tuned off A = 440 Hz is
     put back in tune for it first, or it would miss many of the notes),
  4. keeps the bouzouki line (the top melodic line in the bouzouki's range) and chooses frets that keep
     the hand moving as little as possible.

  Then the video plays with that line on the neck: a gold ring on the note playing now, a hollow ring
  on the next one, and a moving tab strip of the upcoming notes (tap it to jump). **0.5× / 0.75×** slow
  the song down to learn it, and **🔊 Bouzouki** plays the line on the app's bouzouki too. Prepared songs
  are kept on the phone (**🕘 My songs**) and open instantly; the song's audio itself is deleted once the
  notes are worked out. **📁 Audio file** does the same with a song file on the phone.
* **Ντο Ρε Μι / C D E** switches note names, and **All notes** shows the notes outside the scale too.
* **The sound** is synthesized (no recordings). Each course is a pair of plucked steel strings,
  slightly detuned or an octave apart, picked near the bridge with a plectrum click, and shaped
  by a bowl-body EQ and a small room. Listen to `docs/bouzouki-demo.wav`.

Code: `bouzouki-core/` holds the scales, tunings and synthesizer in plain Kotlin (tested with
`./gradlew :bouzouki-core:test`). `bouzouki/` is the Android app (`./gradlew :bouzouki:assembleDebug`).

## Μπουζούκι Lab: transcribe what you play and hear

A second version of the bouzouki app, **BouzoukiLab.apk** (`com.bouzouki.lab`, installs beside Μπουζούκι), from the
`latest-bouzouki-lab` release: https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/download/latest-bouzouki-lab/BouzoukiLab.apk

**Privacy and content.** Everything happens on the phone, for you, when you ask. Audio is never uploaded or kept: a
clip heard with 🎧 Listen stays in memory only until its tab is made. Tabs and songs are kept only in the app's own
storage, and are left out of backups. There is no public library, no search across users and no sharing. You accept
Terms of Use on first start: the app is for personal practice and study, and you are responsible for what you analyse.
The app goes online only for its own updates and models (from this repository's releases). There is no YouTube link
input and nothing is downloaded from YouTube.

**What it does**
- **🎧 Listen** to a song playing on the phone (Android 10+ playback capture, with Android's consent), or with the
  microphone if capture is blocked, a band nearby, or your bouzouki alone. 📁 opens audio files of yours.
- **Separation** of a band's recording on the phone: Demucs v4 htdemucs_6s (guitar and "other" stems), on full,
  3.9 s or 2 s segments by the phone's memory, or a light DSP separation (🔧 Lab tools → 🧩 Separation).
- **Transcription** with Spotify's Basic Pitch (ONNX Runtime or LiteRT, whichever is faster on the phone). The
  recording is put in tune first (cents from A = 440 Hz), and pitches are checked against Basic Pitch's fine contours.
- **Bouzouki post-processing**: an octave-paired course's pluck becomes one note, and fast repeated picks one tremolo
  note (all settings in `PostConfig`).
- **Fingering** on courses, for any tuning (tetrachordo C3/C4 F3/F4 A3 D4 by default, trichordo D3/D4 A3 D4, or your
  own, up to 30 frets). Two engines: the bouzouki HMM, or a port of tuttut. Every weight can be edited (🔧 → 🎚 Fingering).
- **Tab**: the neck, a tab strip and the whole tablature in sync with the recording; 🎼 Score draws and plays it with
  alphaTab, as standard notation over the tab (key signature from the dromos: D minore one ♭, D hitzaz two), in the
  song's metre (4/4, 2/4, 3/4, 9/4 zeibekiko, 9/8, 7/8; chosen per song); both mark the pick's direction (⊓ down,
  V up: down on the beat, up between, legato notes unpicked) and colour each course, with the tuning's legend;
  ✏️ Edit notes changes any note (place, pitch, articulation, add, delete, undo).
- **🎯 Calibrate**: pluck each open course to measure your tuning, the octave strings' loudness and the room's noise.

**For developers**
- `./gradlew :bouzouki-core:evalSet -PevalSet=<folder|synth>`: scores note accuracy and time. See
  [docs/eval-recordings.md](docs/eval-recordings.md) for recording your own set; reports are in `docs/eval/`.
- [docs/listen-testing.md](docs/listen-testing.md): testing capture with the YouTube app, solo vs mix, separation cost.
- `training/`: a Basic Pitch fine-tuning pipeline, prepared but not run. It needs licensed data, signed off in
  `training/DATA_LICENSES.yaml`.
- `tools/demucs/` and `.github/workflows/models.yml`: the Demucs ONNX exports, published to `bouzouki-models-v1`.
