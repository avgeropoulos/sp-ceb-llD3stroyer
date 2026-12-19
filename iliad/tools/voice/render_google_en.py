#!/usr/bin/env python3
"""Renders the Iliad's spoken lines with Google's studio-grade neural voices (Leonidas quality).

Thermopylae's Leonidas was rendered this way (spartan/tools/voice/render_google.py, el-GR Chirp 3 HD
"Charon"), not with the open Kokoro model render_en.py uses. This does the same for the Iliad in
English, with two engines per speaker (voices_google_en.json):
 - "gemini": Gemini-TTS (gemini-2.5-pro-tts) with the speaker's voice name and a direction prompt
   (character + the line's delivery: speech, command, shout, cry) - acted, not just read;
 - "chirp":  Chirp 3 HD (en-GB-Chirp3-HD-<Voice>), the engine Leonidas used; the fallback when
   Gemini-TTS refuses a request.
Each clip then goes through Thermopylae's own chain (pitch, EQ, vocal effort, saturation,
compression, trim, -16 LUFS, Ogg Opus) and voiceclips.js is rewritten, so the game needs no change.

Needs GOOGLE_TTS_API_KEY (a Google Cloud key with the Cloud Text-to-Speech API enabled). The key is
sent in a header and never printed or written. Every response is cached by its request, so
re-renders and EQ tweaks cost nothing. All 144 lines are ~17,000 characters: inside Chirp 3 HD's
free monthly million, and well under a dollar on Gemini-TTS.

  python3 -I iliad/tools/voice/render_google_en.py --audition Achilles --voices-try Algenib,Orus,Charon
  python3 -I iliad/tools/voice/render_google_en.py                 # every line into the game
  python3 -I iliad/tools/voice/render_google_en.py --only menin,achillesOath --out /tmp/x
  python3 -I iliad/tools/voice/render_google_en.py --engine chirp  # force Chirp 3 HD for all
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import io
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent.parent
sys.path.insert(0, str(REPO / 'spartan' / 'tools' / 'voice'))
sys.path.insert(0, str(HERE))
import render as R  # noqa: E402
import render_google as G  # noqa: E402  (API call, key, Thermopylae's post-chain)
import render_en as E  # noqa: E402  (OUT_DIR, delivery map, voiceclips.js writer)

SR = R.SR_OUT
GEMINI_MODEL = 'gemini-2.5-pro-tts'


def cache_dir() -> Path:
    return R.default_cache() / 'google-tts-en'


def _request(body: dict) -> np.ndarray:
    key = hashlib.sha256(json.dumps(body, sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:24]
    f = cache_dir() / f'{key}.wav'
    if not f.is_file():
        res = G._call('POST', '/text:synthesize', body)
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_bytes(base64.b64decode(res['audioContent']))
    import soundfile as sf
    x, sr = sf.read(io.BytesIO(f.read_bytes()), dtype='float32', always_2d=True)
    x = x.mean(axis=1)
    if sr != SR:
        import librosa
        x = librosa.resample(x, orig_sr=sr, target_sr=SR).astype(np.float32)
    return x


def synth_gemini(text: str, voice: str, prompt: str, lang: str) -> np.ndarray:
    return _request({'input': {'text': text, 'prompt': prompt},
                     'voice': {'languageCode': lang, 'name': voice, 'modelName': GEMINI_MODEL},
                     'audioConfig': {'audioEncoding': 'LINEAR16', 'sampleRateHertz': SR}})


def synth_chirp(text: str, voice: str, lang: str, rate: float) -> np.ndarray:
    body = {'input': {'text': text}, 'voice': {'languageCode': lang, 'name': f'{lang}-Chirp3-HD-{voice}'},
            'audioConfig': {'audioEncoding': 'LINEAR16', 'sampleRateHertz': SR}}
    if abs(rate - 1.0) > 1e-3:
        body['audioConfig']['speakingRate'] = round(rate, 3)
    return _request(body)


# Lines acted in grief (Gemini direction + Thermopylae's 'cry' effort chain); the rest as render_en.py.
CRY = {'achillesWeeps', 'hecuba', 'priamBegs', 'priamKiss', 'hectorAlone', 'thetisRises'}


def delivery(key: str, text: str) -> str:
    return 'cry' if key in CRY else E.delivery_of(key, text)


def direction(voices: dict, speaker: str, kind: str) -> str:
    d, s = voices['defaults'], voices['speakers'][speaker]
    parts = [d['scene'], s['direction'], d['direction_by_delivery'][kind]]
    return ' '.join(p for p in parts if p)


def render_line(voices: dict, key: str, ln: dict, path: Path, engine: str | None, voice_override: str | None = None) -> dict:
    kind = delivery(key, ln['text'])
    spk = voices['speakers'][ln['speaker']]
    r = G.resolve(voices, ln['speaker'], kind)
    voice = voice_override or spk['voice']
    lang = spk.get('lang', voices['defaults']['lang'])
    eng = engine or spk.get('engine', voices['defaults']['engine'])
    text = ln.get('spoken') or ln['text']
    if eng == 'gemini':
        try:
            x = synth_gemini(text, voice, direction(voices, ln['speaker'], kind), lang)
        except RuntimeError as e:
            print(f'note: Gemini-TTS refused {key} ({str(e)[:120]}); using Chirp 3 HD', file=sys.stderr)
            eng = 'chirp'
    if eng == 'chirp':
        x = synth_chirp(text, voice, lang, float(r.get('rate', 1.0)) * float(r.get('rate_mul', 1.0)))
    info = G.finish(G.process(x, r), path)
    info.update(voice=voice, engine=eng, kind=kind)
    return info


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--only', default='', help='comma-separated line keys')
    ap.add_argument('--out', default=None, help='folder for the clips (default: the game; voiceclips.js only then)')
    ap.add_argument('--engine', choices=['gemini', 'chirp'], default=None, help='override every speaker\'s engine')
    ap.add_argument('--audition', metavar='SPEAKER', help='render that speaker\'s lines with each voice in --voices-try into --out')
    ap.add_argument('--voices-try', default='')
    ap.add_argument('--resume', action='store_true')
    args = ap.parse_args(argv)
    lines = json.loads(subprocess.run(['node', str(HERE / 'export_lines.mjs')], capture_output=True, text=True, check=True).stdout)
    voices = json.loads((HERE / 'voices_google_en.json').read_text())
    missing = sorted({ln['speaker'] for ln in lines.values()} - set(voices['speakers']))
    if missing:
        raise SystemExit(f'no recipe in voices_google_en.json for: {", ".join(missing)}')

    if args.audition:
        out = Path(args.out or '/tmp/iliad-audition')
        out.mkdir(parents=True, exist_ok=True)
        keys = [k for k, ln in lines.items() if ln['speaker'] == args.audition][:8]
        for v in [s for s in args.voices_try.split(',') if s] or [voices['speakers'][args.audition]['voice']]:
            for k in keys:
                info = render_line(voices, k, lines[k], out / f'{k}-{v}.ogg', args.engine, v)
                print(f'{k}-{v}: {info["dur"]:.2f}s [{info["engine"]}]')
        return

    only = [k for k in args.only.split(',') if k]
    out_dir = Path(args.out) if args.out else E.OUT_DIR
    out_dir.mkdir(parents=True, exist_ok=True)
    durs = E.existing_durations() if only else {}
    for k in only or list(lines):
        p = out_dir / f'{k}.ogg'
        if args.resume and p.exists():
            durs[k] = len(R.decode(p)) / SR
            continue
        info = render_line(voices, k, lines[k], p, args.engine)
        durs[k] = info['dur']
        print(f'{k:22s} {lines[k]["speaker"]:12s} {info["dur"]:5.2f}s {info["lufs"]:6.2f} LUFS [{info["engine"]} {info["voice"]}]')
    if out_dir == E.OUT_DIR:
        durs = {k: v for k, v in durs.items() if k in lines}
        E.write_clips_js(durs)
        js = E.CLIPS_JS.read_text().replace(
            'with the open Kokoro neural voice model (Apache-2.0), one\n// voice per speaker (voices_en.json)',
            'with Google Cloud TTS (Gemini-TTS / Chirp 3 HD), one\n// voice per speaker (voices_google_en.json; render_google_en.py)')
        E.CLIPS_JS.write_text(js)


if __name__ == '__main__':
    main()
