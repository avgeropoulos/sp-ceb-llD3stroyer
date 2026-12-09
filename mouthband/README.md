# Mouth Band

Beatbox and hum your song, and Mouth Band plays it back on real-sounding instruments.

* **Drums**: say "boom" (kick), "ka" or "psh" (snare), "ts" (hi-hat). Kits: Studio, 808, Lo-fi.
  "Teach my sounds" records four of each of your own sounds, so it recognises your style.
* **Bass**: hum the line. It is moved down to bass range. Sounds: Finger, Synth, 808 sub.
* **Guitar**: sing the riff. Sounds: Clean, Crunch, Power chords, Nylon.

Each take records one loop (1–8 bars) after a one-bar count-in, while the other tracks play.
Timing snaps to 16th notes (Free / Loose / Tight), and notes snap to the key (detected for you, or picked by hand).
Tap the lanes to fix things, and use **Save WAV** to export the mix.

## How it works

Everything runs in the browser, with no server and no samples:

* `engine.js` does the listening. It finds drum hits with spectral-flux onset detection and sorts them
  by brightness and low-end energy, or by your taught sounds. For hummed parts, YIN pitch tracking is
  segmented into notes.
* `synth.js` holds the instruments: synthesised drums, Karplus-Strong plucked strings for bass and
  guitar, and a distortion/cabinet chain for the crunchy guitars.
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
