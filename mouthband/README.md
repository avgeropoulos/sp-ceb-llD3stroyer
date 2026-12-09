# Mouth Band

Beatbox and hum your song, and Mouth Band plays it back on real-sounding instruments.

* **About 75 instruments in 10 groups, 47 of them real recordings** (piano, guitars, basses, strings, brass, choirs and more): drum kits (Studio, Rock, 808, Trap, House, Lo-fi, Jazz brushes,
  Hand drums, 8-bit, Beatbox boost), basses, guitars, keys, synths, strings, brass & wind, mallets & world,
  choirs, and **your own voice** kept as audio with an effect (hall, radio, telephone, robot, echo, megaphone).
* **Drums**: say "boom" (kick), "ka" or "psh" (snare), "ts" (hi-hat). "Teach my sounds" learns your own.
* **Everything else**: hum or sing. Each note becomes the instrument, moved to its range. Choose
  Notes, Chords (a triad in the song's key on every note you hum) or Octaves.
* **Songs, like GarageBand**: make parts (Intro, Verse, Chorus, Bridge...), each with its own loop length
  and takes, then arrange them in a song order with repeats. "Loop part" loops one part while you build it,
  "Whole song" plays the arrangement.
* **Looping and layering**: each take records one pass of the part after a count-in, while the other
  tracks play. "Add more" records on top. Mute, solo, volume, left/right and reverb for every track.

Timing snaps to 16th notes (Free / Loose / Tight), and notes snap to the key (detected for you, or picked by hand).
Tap the lanes to fix things, and use **Save WAV** to export the part or the whole song.

## How it works

Everything runs in the browser, with no server:

* `engine.js` does the listening. It finds drum hits with spectral-flux onset detection (with the room's
  background noise subtracted, and low, middle and high sounds weighted equally so a soft "boom" still
  counts) and sorts them by where their energy sits, or by your taught sounds ("Teach my sounds" keeps
  every example and picks the closest ones). For hummed parts, YIN pitch tracking is segmented into
  notes, with octave slips corrected.
* `synth.js` holds the instruments: synthesised drums, a sampler for the recorded instruments, and
  Web Audio fallbacks (Karplus-Strong strings, subtractive and FM synths) that play while a recording
  loads or when it can't.
* `sounds/<instrument>.json` are the recordings: notes every 4 semitones from the FluidR3 GM soundfont
  by Frank Wen (CC BY 3.0), shrunk to mono MP3. `tools/build-sounds.py` rebuilds them.
* `index.html` holds the studio UI, the recording (AudioWorklet with latency compensation), the
  looping scheduler and the WAV export.

## Running it

The microphone only works on a secure (HTTPS) page or on `localhost`:

```sh
cd mouthband && python3 -m http.server 8000   # then open http://localhost:8000
```

To use it on a phone, host the folder anywhere with HTTPS, for example GitHub Pages.
Then use "Add to Home Screen". Wear wired headphones while recording.

## Android app

`mouthbandapp/` wraps this folder in an Android app (a full-screen WebView that serves these
files from the APK at a private https address, so the microphone works).

* **Install**: on your phone, open the `mouth-band` release on GitHub and download **MouthBand.apk**.
* **Updates**: the app checks for a new build when it opens and shows an **Update** banner.
  You can also go to *Settings and tips → Check for updates*. It downloads the new APK
  and Android asks you to confirm. CI publishes every push to this branch to the `mouth-band` release.
* **Latency**: *Settings and tips → Measure it for me* plays clicks and listens for them to set the
  recording delay for your phone.
* **Save WAV** goes to the phone's Downloads folder.

The APK is signed with the fixed key in `mouthbandapp/signing/`, so each build installs over the last.

## Computer app (Windows, Mac, Linux)

`desktop/` is an Electron app that shows this folder in its own window at `app://mouthband/`.

* **Install**: download it from the `mouth-band` release: `MouthBand-windows-setup.exe`,
  `MouthBand-mac-arm64.dmg` (Apple Silicon), `MouthBand-mac-x64.dmg` (Intel) or `MouthBand-linux.AppImage`.
* **Updates**: the app checks the release's `mouthband-desktop.json` when it opens.
  * When only the studio changed (the usual case), **Update** downloads `mouthband-web.json`, checks each file's
    SHA-256, keeps it in the app's data folder and reloads. This takes a second, and songs are kept.
  * When the app itself changed (`mouthband.shell` in `desktop/package.json` was raised), **Update app**
    downloads the new installer. On Windows it runs it, and on Linux it replaces the AppImage and restarts.
    On a Mac it opens the new disk image so you can drag the app into Applications.
* CI (`.github/workflows/mouthband-desktop.yml`) builds all three and publishes them on every push to this branch.
  Raise `mouthband.shell` whenever `main.js`, `preload.js` or `updater.js` change.

Run it locally with `cd desktop && npm install && npm start`. Tests: `node desktop/test/updater.test.js`.
