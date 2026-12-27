# MixDeck: a DJ app for Android, Mac, Windows and Linux

Two decks, a mixer, a sampler and playable instruments on your phone or computer. Load songs from
**YouTube**, from a **Spotify** playlist link, or from your own **audio files**, then mix, scratch,
loop and record your set. Or let it help: it suggests what fits next, blends songs for you
(**MIX**), or plays a whole set by itself (**AUTO**). The app also **updates itself**.

![MixDeck](docs/mixdeck.png)

## Install

1. On your phone, open
   **https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/download/mixdeck-latest/MixDeck.apk**
2. Open the downloaded file. If Android asks, allow your browser to install unknown apps.

That's the only time you install it by hand. (Until this branch is merged into the main branch,
GitHub doesn't show a "Run workflow" button for MixDeck; any push that changes `dj/` publishes
a new build.) Every push to this repo that changes `dj/`
builds a new version, and the app asks **"Update available"** the next time you open it
(or use ☰ → *Check for updates*). It downloads in the background while you keep mixing;
then choose **Install** (or ☰ → ⬆ Install) when the music stops. The first time, Android asks
you to allow MixDeck to install updates. MixDeck closes while Android installs it; open it again
when it's done (with notifications on, a notification brings you back).

## On your computer (Mac, Windows, Linux)

MixDeck also runs on a computer, with the same decks, mixer, effects, key and Nelly tutorial.
Download yours from the
[MixDeck release page](https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/tag/mixdeck-latest):

| Computer | Download | How to open it |
|---|---|---|
| Mac with Apple Silicon (M1, M2, M3, M4…) | `MixDeck-mac-apple-silicon.dmg` | Open it, drag MixDeck to Applications. The first time, right-click MixDeck → **Open** (or System Settings → Privacy & Security → **Open Anyway**). |
| Mac with Intel | `MixDeck-mac-intel.dmg` | Same as above. |
| Windows | `MixDeck-windows.zip` | Unzip it, then run `MixDeck\MixDeck.exe`. If SmartScreen warns you: **More info → Run anyway**. |
| Linux | `MixDeck-linux.tar.gz` | Extract it, then run `MixDeck/bin/MixDeck`. |

(Not sure which Mac you have? Apple menu → About This Mac: "Chip: Apple M…" means Apple Silicon.)

On a computer you use the mouse instead of touch: drag knobs and faders up/down or use the
scroll wheel over them, drag the jog wheel to scratch, and double-click to reset. There are
keyboard shortcuts too:

| Keys | Deck A | Keys | Deck B |
|---|---|---|---|
| A | Pick a song | B | Pick a song |
| Q / W / E | CUE / Play / SYNC | O / P / I | CUE / Play / SYNC |
| 1 2 3 4 | Hot cues | 7 8 9 0 | Hot cues |
| R / T | 4-beat loop / effect | U / Y | 4-beat loop / effect |
| [ | KEY (key lock) | ] | KEY (key lock) |

| Keys | |
|---|---|
| ← → ↓ | Crossfader left / right, ↓ centres it |
| Z X C V | The four sampler pads (press again to stop) |
| S D F G J K L ; | Play the instrument: eight notes that fit the song |
| N | Suggest the next song |
| M | MIX: blend into the waiting song (press again to take over) |
| 5 | AUTO: Auto DJ on or off |
| Ctrl+R (⌘R on a Mac) | Start / stop recording |
| F1 | Help & guide |
| H | Show / hide the button labels, each with its key |
| Esc | Close the labels, or else the tutorial |

The computer version updates itself too: when ☰ shows a green dot, choose ⬆ Update, keep mixing while it downloads, then Restart now or When I quit.
Songs are kept in MixDeck's own folder and mixes in `Music/MixDeck`.

## Getting songs

Tap **LOAD** on a deck:

* **YouTube**: search YouTube Music for songs, or switch to *Videos* for remixes, live
  sets and mashups. You can also paste a YouTube link. The audio is downloaded to the phone
  once and then loads instantly from *My songs*.
* **Spotify**: paste a Spotify playlist, album or song link (Share → Copy link in Spotify).
  MixDeck reads the song list and finds each song's audio on YouTube Music when you tap it.
  You can also **share** a Spotify or YouTube link straight to MixDeck from those apps.
  (Spotify itself doesn't let any app mix its audio, which is why the audio comes from YouTube.)
* **My songs**: everything you've loaded before, with its BPM.
* **Phone files**: any MP3, M4A, FLAC, WAV, OGG, ... on your phone.

YouTube downloading is for personal use: it's against YouTube's terms of service, so this app
can't go on the Play Store or App Store.

## What to play next, and the mix itself

* **NEXT** suggests songs that fit after the playing one. It asks YouTube what people play together
  with it, listens to a piece of each song (about 1 MB) and ranks them by key, tempo, energy, sound
  and what you like. It learns from what you load, play and mix; that stays on your device. Every row
  says why it's there. The list is got ready while a song plays (on the phone only on Wi-Fi; Settings
  can turn it off). **Find twists** looks for songs from other styles that still mix.
* **MIX** blends the playing song into the waiting one: it picks the bar to leave on, where the new
  song comes in, how long to blend and how, keeps both on the same beat and swaps the basses. If the
  tempos are too far apart, the old song leaves on an echo. Touch the crossfader to take over.
* **AUTO** is the Auto DJ: it finds the next song, loads it, waits for the right place and mixes, again
  and again. With nothing loaded it asks what kind of music to start with.

## DJ tools

| | |
|---|---|
| **Jog wheel** | VINYL on: touch the middle to scratch. Turn the outer ring to nudge the tempo. |
| **Waveforms** | Scrolling, colour-coded (bass / mids / highs) with the beat grid. Drag to scratch or move. Overview above: tap to jump. |
| **BPM & beat grid** | Detected automatically. Tap a deck's title to double/halve the BPM or move the first beat. |
| **Tempo** | ±8 / ±16 / ±50 % (tap the range button). Double-tap the fader to reset. |
| **KEY** | Lit: the tempo leaves the song's key alone (key lock). Off: like vinyl, faster is higher. Hold it to move the song a semitone or two so its key fits the other deck's. |
| **SYNC** | Matches tempo and beat to the other deck (half and double time too) and keeps them together, even when a live band speeds up or slows down. |
| **CUE** | CDJ-style: set when stopped, hold to preview, tap while playing to jump back. |
| **Hot cues 1-4** | Tap to set, tap to jump, hold to delete. Snap to the beat with Quantize on. |
| **Loops** | 1 / 2 / 4 / 8 beat auto loops, ½ and ×2, manual IN / OUT and reloop. |
| **Mixer** | Trim, 3-band kill EQ, filter (left = low-pass, right = high-pass), channel faders, meters, crossfader (smooth or sharp scratch curve). |
| **Effects** | Per deck: Echo, Flanger, Reverb, Bitcrusher, beat-synced, with an amount knob. Echo and reverb ring out after you switch them off. |
| **Sampler** | Four pads, 28 sounds: hold a pad to choose its sound. |
| **KEYS** | Play basses, guitars, a Greek bouzouki and more over the mix. The keys play the notes of the song's key. |
| **MIDI** | Plug in a DJ controller or a MIDI keyboard and link its controls in ☰ → MIDI controller… An Akai MPK mini sets itself up. |
| **Headphones** | Split cue: left ear = mix, right ear = decks with 🎧 lit, so you can pre-listen. 🎧 offers to turn it on. |
| **REC** | Records the master mix. Hold REC to stop: it's saved straight away to My mixes. |
| **Safety** | A master limiter so stacked decks never distort. |

Knobs: drag up/down, double-tap to reset.

## Help inside the app

* When both decks are empty, a **Start card** offers the ways in: a guided mix, loading a song,
  or labels on every control. An empty deck's ▶, jog wheel or waveform opens the library too.
* **?** (top middle) lays labels over the DJ screen, one on every control (on a computer, with its
  keyboard key). Tap the yellow banner for the full guide.
* **☰ → Help & guide** is the full guide, starting with "Your first mix in 8 steps".
* **☰ → Learn to mix** is a hands-on lesson: it loads Nelly's "Air Force Ones" on deck A and
  "Grillz" on deck B, dims the screen except the button you need next, tells you what to do,
  and moves on by itself once you've done it. It covers play, the crossfader, the waveform,
  scratching, hot cues, loops, SYNC, cutting and swapping the bass, echo-out and the sampler.
  Exit, Back and Skip are always there.

## Saving mixes

Tap **REC** and play your set. To stop, **hold REC** (a quick tap just shows how long you've been
recording, so a stray tap can't end your set). The mix is saved straight away as "Mix 14 Nov 2026
21.30"; rename it in ☰ → My mixes. It's saved as an M4A
(AAC, about 1.4 MB a minute) in **Music/MixDeck**, where music players and file apps can see
it, and it stays there if you uninstall the app. **☰ → My mixes** plays your mixes back and
lets you share, rename or delete them.

## iPhone

There's no iPhone version yet (the Mac version above runs on Apple computers). An iPhone app would
need a Mac with Xcode and an Apple developer account ($99/year) to build and install, and Apple
doesn't allow apps to update themselves or download from YouTube.

## Building

You need JDK 17 and the Android SDK.

```sh
cd dj
./gradlew :core:test           # audio engine tests (BPM detection, sync, loops, EQ, effects…)
./gradlew :app:assembleDebug   # APK at app/build/outputs/apk/debug/app-debug.apk
```

* `core/`: the audio engine in plain Kotlin: decks with vinyl-style varispeed, key lock and
  scratching, cue/hot cues/loops, sync, EQ, filter, effects, crossfader, limiter, sampler and
  instruments; how it hears songs (beats, bars, parts, key); what fits next; MIX and Auto DJ;
  MIDI; WAV recording.
* `core/…/ui/`: the DJ console itself (decks, mixer, key, tutorial), drawn through a small
  Canvas/Paint API so the phone and the computer share it.
* `media/`: YouTube search and download, Spotify link import, the song library, finding and
  listening to suggestions, and what the app learns about your taste; shared by both apps.
* `desktop/`: the computer app: a Swing window, Java Sound output, FFmpeg (via JavaCV) to decode
  any audio file and encode mixes, keyboard shortcuts. `./gradlew :desktop:run` starts it and
  `./gradlew :desktop:selftest` checks it works on this computer.
* `app/`: the Android app: low-latency `AudioTrack` output, `MediaCodec` decoding, the
  Canvas-drawn console (`DjView`), the song library (YouTube via
  [NewPipe Extractor](https://github.com/TeamNewPipe/NewPipeExtractor), Spotify link import,
  files), mix recording and the self-updater.

Releases are signed with one fixed key so each update installs over the last one. The key is
kept out of git: CI reads it from the repository secrets `MIXDECK_KEYSTORE` (the keystore,
base64) and `MIXDECK_KEYSTORE_PASSWORD`. Without them CI still builds and tests, but doesn't
publish an update. Keep a copy of the key: if it's lost, the next version has to be installed
by hand after uninstalling the old one.

NewPipe Extractor is GPL-3.0, so the MixDeck APK as distributed is covered by the GPL too.

## How it hears music

When a song is loaded, MixDeck finds its beats and bars, its parts (intro, verse, chorus or drop, break,
outro), where somebody sings, where the drums and the bass play, its key and its mood, all on the phone or
computer itself. Two small neural networks (`core/src/main/resources/mixdeck/*.net`, a quarter of a megabyte
together) and a key finder do that. On recordings they had never heard:

| | Before | Now |
|---|---|---|
| Tempo right (600 dance tracks of GiantSteps+) | 60 % | 90 % |
| Key right (460 of them that have one key) | 47 % | 73 % |
| Key right or mixable | 60 % | 85 % |

## Credits

The networks and the key finder learned from music collections that researchers share openly. Thank you:

* [Beat This! Spectrograms for Beat and Downbeat Tracking](https://zenodo.org/records/13922116),
  Jan Schlüter and Francesco Foscarin, CC BY 4.0
* [Jamendo Corpus for Singing Voice Detection](https://zenodo.org/records/2585988), Mathieu Ramona, CC BY 4.0
* [OpenMIC-2018](https://zenodo.org/records/1432913), Eric J. Humphrey, Simon Durand and Brian McFee, CC BY 4.0
* [BabySlakh](https://zenodo.org/records/4603870), Ethan Manilow, Gordon Wichern, Prem Seetharaman and
  Jonathan Le Roux, CC BY 4.0
* [Beatport EDM Key Dataset](https://zenodo.org/records/1101082), Ángel Faraldo, CC BY-SA 4.0. The learned
  numbers in `KeyFinder.kt` (`MAJOR`, `MINOR`, `PITCHED`, `RIGHT`) are available under the same licence.

The [GiantSteps+ EDM Key Dataset](https://zenodo.org/records/4153506) (Ángel Faraldo, CC BY-SA 4.0) was used for
testing only.
