#!/usr/bin/env python3
"""Renders the Iliad's spoken lines (game/chapters.js LINES) as recorded voice clips.

Same synthesis and mastering as Thermopylae's renderer (spartan/tools/voice/render.py: Kokoro-82M
v1.0, Apache-2.0, int8 ONNX; EQ, saturation, compression, EBU R128 loudness, Opus), but in English:
 - the text is turned into British-English IPA by espeak-ng, clause by clause (so the commas and
   full stops become pauses), and its diphthongs and affricates into the symbols Kokoro's English
   voices were trained on (misaki: eɪ -> A, aɪ -> I, əʊ -> Q, aʊ -> W, ɔɪ -> Y, tʃ -> ʧ, dʒ -> ʤ);
 - each speaker has a recipe in voices_en.json (voice blend, pitch, formant, speed, EQ), each line
   a delivery (speech, command, shout) read off its text or set in DELIVERY below;
 - a long line is synthesized a sentence at a time and joined with a breath of silence.

Setup once: bash spartan/tools/voice/setup.sh ; apt-get install espeak-ng   (README.md: timings, speakers)
Run:  ~/.cache/thermopylae-voice/venv/bin/python -I iliad/tools/voice/render_en.py [--only k1,k2] [--qa]
Writes iliad/src/main/assets/game/audio/voice/<key>.ogg and js/game/voiceclips.js.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import unicodedata
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ILIAD = HERE.parent.parent
REPO = ILIAD.parent
sys.path.insert(0, str(REPO / 'spartan' / 'tools' / 'voice'))
import render as R  # noqa: E402  (Thermopylae's renderer: model, DSP, Opus)

GAME = ILIAD / 'src' / 'main' / 'assets' / 'game'
OUT_DIR = GAME / 'audio' / 'voice'
CLIPS_JS = GAME / 'js' / 'game' / 'voiceclips.js'

# Kokoro's English symbols (misaki) as vowels too: diphthongs are single symbols there.
# (aɪ stays two symbols: Kokoro swallows a lone misaki 'I', the word "I", at the start of a phrase)
MISAKI_DIPH = {'eɪ': 'A', 'əʊ': 'Q', 'aʊ': 'W', 'ɔɪ': 'Y'}
R.VOWELS |= set('AIQWYᵊ')
GAP_S = 0.32  # silence between the sentences of a long line

_parse_ipa = R.parse_ipa


def parse_ipa_en(ipa, vocab):
    """render.parse_ipa, but letting through misaki's capital diphthong symbols (A I O Q W Y),
    which the Greek renderer rejects as never being IPA."""
    caps = {}
    for i, c in enumerate('AIOQWY'):
        caps[c] = chr(0xE000 + i)  # private-use stand-ins while the Greek parser checks the text
    vocab2 = dict(vocab)
    for c, pu in caps.items():
        if c in vocab:
            vocab2[pu] = vocab[c]
    toks, subs = _parse_ipa(''.join(caps.get(ch, ch) for ch in ipa), vocab2)
    back = {pu: c for c, pu in caps.items()}
    for t in toks:
        if t['ch'] in back:
            t['ch'] = back[t['ch']]
            t['vowel'] = True
    return toks, subs


R.parse_ipa = parse_ipa_en

# Lines whose delivery is not plain speech (the rest: '!' -> command).
DELIVERY = {
    'dolonRun': 'shout', 'aloneCall': 'shout', 'raceGo': 'shout', 'atThem': 'shout', 'atThemA': 'shout',
    'holdFast': 'command', 'horses': 'command', 'raceLost': 'command', 'ajaxDung': 'command',
    'scamanderSpeaks': 'command', 'riverFight': 'command', 'racePray': 'command',
    'myrmidonsForm': 'shout', 'achillesOath': 'command', 'achillesHector': 'command', 'dogEscaped': 'command',
    'achillesAnswer': 'command', 'hectorChallenge': 'command',
    'dioPrays': 'command', 'apolloWarns': 'command', 'athenaStrike': 'shout',
}


# Homeric names in their traditional English reading (espeak guesses many of them wrong).
NAMES = {
    'Achaeans': 'əkˈiːənz', 'Achaean': 'əkˈiːən', 'Peleus': 'pˈiːliəs', 'Atreus': 'ˈeɪtɹiəs', 'Scamander': 'skəmˈandə',
    'Hephaestus': 'hɪfˈiːstəs', 'Aeneas': 'ɪnˈiːəs', 'Diomedes': 'dˌaɪəmˈiːdiːz', 'Thersites': 'θɜːsˈaɪtiːz',
    'Priam': 'pɹˈaɪəm', 'Hecuba': 'hˈɛkjʊbə', 'Patroclus': 'pətɹˈɒkləs', 'Antilochus': 'antˈɪləkəs',
    'Asteropaeus': 'ˌastəɹəpˈiːəs', 'Lycaon': 'laɪkˈeɪɒn', 'Iphition': 'ɪfˈɪtiɒn', 'Dolon': 'dˈəʊlɒn',
    'Rhesus': 'ɹˈiːsəs', 'Hippocoon': 'hɪpˈɒkəʊɒn', 'Chryses': 'kɹˈaɪsiːz', 'Calchas': 'kˈalkəs',
    'Briseis': 'bɹaɪsˈiːɪs', 'Myrmidons': 'mˈɜːmɪdənz', 'Tmolus': 'tmˈəʊləs', 'Deiphobus': 'diːˈɪfəbəs',
    'Hippasus': 'hˈɪpəsəs', 'Charops': 'kˈeəɹɒps', 'Phoebus': 'fˈiːbəs', 'Argives': 'ˈɑːɡaɪvz',
    'Danaans': 'dˈaneɪənz', 'Aeacus': 'ˈiːəkəs', 'Oileus': 'əʊˈiːliəs', 'Laertes': 'leɪˈɜːtiːz',
    'Meriones': 'mɛɹˈaɪəniːz', 'Euphorbus': 'juːfˈɔːbəs', 'Thetis': 'θˈiːtɪs', 'Pelion': 'pˈiːliən',
    'Anchises': 'aŋkˈaɪsiːz', 'Agamemnon': 'ˌaɡəmˈɛmnɒn', 'Menelaus': 'mˌɛnɪlˈeɪəs', 'Odysseus': 'əʊdˈɪsiəs',
    'Tenedos': 'tˈɛnɪdɒs', 'Athena': 'əθˈiːnə', 'Ilus': 'ˈaɪləs', 'Simoeis': 'sˈɪməʊɪs', 'Xanthus': 'zˈanθəs',
    'Polydorus': 'pˌɒlɪdˈɔːɹəs', 'Paeonia': 'piːˈəʊniə', 'Axius': 'ˈaksiəs', 'Hector': 'hˈɛktə',
    'Achilles': 'əkˈɪliːz', 'Ajax': 'ˈeɪdʒaks', 'Phoenix': 'fˈiːnɪks', 'Sidonians': 'saɪdˈəʊniənz',
    'Scaean': 'skˈiːən', 'Paris': 'pˈaɹɪs', 'Helen': 'hˈɛlən', 'Andromache': 'andɹˈɒməki', 'Socus': 'sˈəʊkəs',
    # for the later chapters. Aphrodite, Ares and Apollo are left to espeak, which reads them right: a
    # name taken out of a clause is phonemized apart from its neighbours, and a lone 'and' or 'but'
    # before it then gets a full stress, which would change the lines that already name them.
    'Alexandros': 'ˌalɪɡzˈandɹɒs', 'Pandarus': 'pˈandəɹəs', 'Astyanax': 'astˈaɪənaks', 'Idaeus': 'aɪdˈiːəs',
    'Talthybius': 'talθˈɪbiəs', 'Teucer': 'tjˈuːsə', 'Sarpedon': 'sɑːpˈiːdən', 'Glaucus': 'ɡlˈɔːkəs',
    'Hermes': 'hˈɜːmiːz', 'Automedon': 'ɔːtˈɒmɪdən', 'Alcimus': 'ˈalsɪməs', 'Ilios': 'ˈɪliɒs',
    'Pergamos': 'pˈɜːɡəmɒs',
}
_NAME_RE = re.compile(r"\b(" + '|'.join(sorted(NAMES, key=len, reverse=True)) + r")('s|')?(?![A-Za-z])")


def espeak(text: str) -> str:
    ipa = subprocess.run(['espeak-ng', '-q', '--ipa', '-v', 'en-gb', text], capture_output=True, text=True, check=True).stdout
    return ' '.join(ipa.split())


def clause_ipa(text: str) -> str:
    """espeak for the plain words, the NAMES table for the names (and their possessives)."""
    out, i = [], 0
    for m in _NAME_RE.finditer(text):
        if text[i:m.start()].strip():
            out.append(espeak(text[i:m.start()]))
        ipa = NAMES[m.group(1)]
        if m.group(2) == "'s":
            ipa += 'z' if ipa[-1] not in 'szʃʒ' else 'ɪz'
        out.append(ipa)
        i = m.end()
    if text[i:].strip():
        out.append(espeak(text[i:]))
    return ' '.join(out)


def phonemize(text: str) -> str:
    """British-English IPA for a line, keeping its punctuation as pauses."""
    t = text.replace('—', ', ').replace('...', '…')
    parts = re.split(r'([,;:.!?…])', t)
    out = []
    for p in parts:
        if not p.strip():
            continue
        if p in ',;:.!?…':
            if out:
                out[-1] = out[-1].rstrip() + ('.' if p == '…' else p) + ' '
            continue
        out.append(clause_ipa(p.strip()) + ' ')
    s = ''.join(out).strip()
    s = unicodedata.normalize('NFC', s)
    for a, b in (('tʃ', 'ʧ'), ('dʒ', 'ʤ'), ('ɐ', 'ə'), ('ɚ', 'əɹ'), ('ᵻ', 'ɪ'), ('ɡ', 'ɡ'), ('ɬ', 'l')):
        s = s.replace(a, b)
    for a, b in MISAKI_DIPH.items():
        s = s.replace(a, b)
    return s


def sentences(ipa: str):
    """Splits a line's IPA at full stops / ! / ? into chunks short enough for one pass."""
    chunks, cur = [], ''
    for piece in re.split(r'(?<=[.!?])\s+', ipa):
        if len(cur) + len(piece) > 330 and cur:
            chunks.append(cur)
            cur = piece
        else:
            cur = (cur + ' ' + piece).strip()
    if cur:
        chunks.append(cur)
    return chunks


def delivery_of(key: str, text: str) -> str:
    if key in DELIVERY:
        return DELIVERY[key]
    return 'command' if text.rstrip().endswith('!') else 'speech'


def render_line(kok, key, ln, voices, out_dir: Path):
    rec = R.resolve_recipe(voices, ln['speaker'], delivery_of(key, ln['text']))
    ipa = phonemize(ln['text'])
    segs = []
    for ch in sentences(ipa):
        x, _ = R.synth_line(kok, ch, rec)
        segs.append(x.astype(np.float64))
        segs.append(np.zeros(int(GAP_S * R.SR_OUT)))
    x0 = np.concatenate(segs[:-1]) if segs else np.zeros(1)
    path = out_dir / f'{key}.ogg'
    ceiling = float(rec.get('ceiling_db', -2.3))
    target = R.LOUDNESS_TARGET
    x = R.normalize(x0, target, ceiling)
    for _ in range(6):
        R.encode_opus(x.astype(np.float32), path)
        y = R.decode(path)
        tp, lu = R.true_peak_db(y), R.loudness_lufs(y)
        if tp <= R.TRUE_PEAK_MAX and abs(lu - R.LOUDNESS_TARGET) <= 0.15:
            break
        if tp > R.TRUE_PEAK_MAX:
            ceiling -= (tp - R.TRUE_PEAK_MAX) + 0.2
        target += R.LOUDNESS_TARGET - lu
        x = R.normalize(x0, target, ceiling)
    return len(y) / R.SR_OUT, ipa


def write_clips_js(durs: dict):
    body = ',\n'.join(f'  {k}: {durs[k]:.2f}' for k in sorted(durs))
    CLIPS_JS.write_text(
        "// Recorded voice lines: game/chapters.js LINES key -> clip length in seconds.\n"
        "// The clips are audio/voice/<key>.ogg (Opus, mono, 48 kHz), rendered offline by\n"
        "// iliad/tools/voice/render_en.py with the open Kokoro neural voice model (Apache-2.0), one\n"
        "// voice per speaker (voices_en.json). Generated; edit LINES and re-render, not this file.\n\n"
        f"export const CLIP_SECONDS = {{\n{body},\n}};\n\n"
        "/** The clip of line `key` as the 'voice' event carries it, or null when it has none. */\n"
        "export function clipFor(key) {\n"
        "  const dur = Object.prototype.hasOwnProperty.call(CLIP_SECONDS, key) ? CLIP_SECONDS[key] : 0;\n"
        "  return dur > 0 ? { file: 'audio/voice/' + key + '.ogg', dur } : null;\n"
        "}\n", encoding='utf-8')


def existing_durations():
    if not CLIPS_JS.exists():
        return {}
    return {m[0]: float(m[1]) for m in re.findall(r'^\s+(\w+): ([\d.]+),$', CLIPS_JS.read_text(), re.M)}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--only', default='')
    ap.add_argument('--out', default=str(OUT_DIR))
    ap.add_argument('--resume', action='store_true', help='keep clips already rendered (a run that stopped)')
    args = ap.parse_args(argv)
    lines = json.loads(subprocess.run(['node', str(HERE / 'export_lines.mjs')], capture_output=True, text=True, check=True).stdout)
    voices = json.loads((HERE / 'voices_en.json').read_text())
    only = [k for k in args.only.split(',') if k]
    keys = only or list(lines)
    kok = R.Kokoro(R.default_model_dir())
    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    durs = existing_durations() if only else {}
    for k in keys:
        if args.resume and (out_dir / f'{k}.ogg').exists():
            durs[k] = len(R.decode(out_dir / f'{k}.ogg')) / R.SR_OUT
            continue
        dur, ipa = render_line(kok, k, lines[k], voices, out_dir)
        durs[k] = dur
        print(f'{k:22s} {lines[k]["speaker"]:12s} {dur:5.2f}s')
    # only lines that still exist
    durs = {k: v for k, v in durs.items() if k in lines}
    if out_dir == OUT_DIR:
        for f in OUT_DIR.glob('*.ogg'):
            if f.stem not in lines:
                f.unlink()
        write_clips_js(durs)


if __name__ == '__main__':
    main()
