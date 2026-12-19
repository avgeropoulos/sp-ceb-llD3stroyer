# Iliad voice tools

Every line in `game/chapters.js` LINES is a recorded clip, `audio/voice/<key>.ogg` (Opus, mono,
48 kHz), and its length is in `js/game/voiceclips.js` (CLIP_SECONDS). The unit test
`tests/unit/iliad-story.test.mjs` fails for a line without a clip, or with a clip of an implausible
length (it must be longer than words / 6 seconds and shorter than words / 1.2 + 3). In the game, a line with no clip is
spoken by the phone's text-to-speech.

| File | What it does |
|------|--------------|
| `render_en.py` | Renders the clips with Kokoro-82M (Apache-2.0, int8 ONNX) through Thermopylae's chain (`spartan/tools/voice/render.py`). Rewrites `voiceclips.js` when it writes into the game. |
| `voices_en.json` | One Kokoro recipe per speaker (voice blend, pitch, formant, speed, EQ) and the deliveries (speech, command, shout). |
| `qa_en.py` | Whisper-small word error rate against the script and DNSMOS quality (1-5) per clip. |
| `export_lines.mjs` | Prints LINES as JSON for the Python tools. |
| `render_google_en.py`, `voices_google_en.json` | The alternative studio renderer (Google Gemini-TTS / Chirp 3 HD, needs `GOOGLE_TTS_API_KEY`). The unit test requires every speaker to have a recipe here too. |

## Setup (once per machine)

    bash spartan/tools/voice/setup.sh --asr
    apt-get install -y espeak-ng

`setup.sh` needs npm, node, tar, sha256sum, openssl and ffmpeg with libopus. It downloads the Kokoro
model, Whisper-small, DNSMOS and transformers.js as npm packages (registry.npmjs.org,
integrity-checked) and pip-installs `spartan/tools/voice/requirements.txt` (PyPI) into a venv.
Everything goes to `~/.cache/thermopylae-voice` (or `$THERMOPYLAE_VOICE_CACHE`), nothing into the
repo. No model comes from the Hugging Face hub. Verified on 2026-12-19 in a cloud session (Python
3.13, ffmpeg with libopus, espeak-ng 1.51 from Ubuntu apt): setup took 30 s, espeak-ng 8 s.

## Render

    PY=~/.cache/thermopylae-voice/venv/bin/python
    $PY -I iliad/tools/voice/render_en.py --only key1,key2            # into the game, updates voiceclips.js
    $PY -I iliad/tools/voice/render_en.py --only key1 --out /tmp/try   # a scratch dir: the repo is untouched
    $PY -I iliad/tools/voice/render_en.py                              # every line (deletes clips of lines that are gone)
    $PY -I iliad/tools/voice/render_en.py --resume                     # every line, keeping the clips a stopped run wrote
    $PY -I iliad/tools/voice/qa_en.py [dir] --only=key1,key2           # WER and MOS

Render new or changed lines with `--only`; a full render rewrites every clip. The output is
deterministic: the same text, recipe and toolchain give byte-identical files (checked against the
committed clips for 28 lines on 2026-12-19). Time: about 5 s to load the model, then roughly 4 s per
line on 4 idle cores (3 lines, 16 s of audio, in 17 s); 25-30 s per line on a loaded machine. QA:
about 20 s for 3 lines including Whisper's start-up. Committed clips score WER about 0.03 and MOS
about 3.1.

Then run `node --test iliad/tests/unit/*.test.mjs`.

## Names

espeak-ng reads English text; the Greek names come from the NAMES table in `render_en.py`
(British IPA, stress marks before the vowel, `a` for the vowel of "cat", `ɹ`, `ɡ`). Add a name there
when espeak reads it wrongly (try `espeak-ng -q --ipa -v en-gb Name`). A name in the table is
phonemized apart from the words around it, and a lone "and" or "but" before it then gets a full
stress, so adding a name that LINES already uses changes those lines' IPA on their next render. To
check a change, compare `render_en.phonemize(text)` for every line before and after it.

## Adding a speaker

A new `speaker` in LINES needs an entry in each of:

1. `js/audio/audio.js` SPEAKERS: TTS `pitch` and `rate`, used when the clip is missing or late (the
   unit test requires one).
2. `js/audio/audio.js` VOICE_PLACES: where the voice stands relative to the player (`x`, `z`, `pan`,
   `gain`, `wet`); without one it uses DEFAULT_PLACE.
3. `voices_en.json` `speakers`: the Kokoro recipe; `render_en.py` stops with "voices.json has no
   recipe for speaker" without it. Start from a similar speaker's `timbre` / `prosody` blend and set
   `f0_st`, `formant` and `speed`; listen with `--only` and `--out`.
4. `voices_google_en.json` `speakers`: `voice` and `direction` (the unit test requires both).

A line's delivery is `command` when its text ends in `!`, otherwise `speech`; set `shout` or
`command` for a key in `DELIVERY` in `render_en.py`.
