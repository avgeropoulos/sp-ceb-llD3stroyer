#!/usr/bin/env python3
"""Builds mouthband/sounds/<instrument>.json from the FluidR3 GM soundfont (CC BY 3.0, by Frank Wen,
via github.com/gleitz/midi-js-soundfonts): a few real recorded notes per instrument, a major third
apart, shortened, faded and re-encoded small. Mouth Band pitch-shifts between them.

    python3 mouthband/tools/build-sounds.py            # every sampled instrument in synth.js
    python3 mouthband/tools/build-sounds.py key-piano   # just one
"""
import base64, json, os, re, subprocess, sys, tempfile, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = 'https://raw.githubusercontent.com/gleitz/midi-js-soundfonts/gh-pages/FluidR3_GM/{}-mp3.js'
NAMES = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B']

def instruments():
    """The sampled instruments, read from synth.js so the list lives in one place."""
    js = "const S=require(%r);console.log(JSON.stringify(Object.values(S.INST).filter(i=>i.smp).map(i=>({id:i.id,smp:i.smp,centre:i.centre,sus:!!i.sus,len:i.len||0}))))" % os.path.join(ROOT, 'synth.js')
    return json.loads(subprocess.check_output(['node', '-e', js]))

def note_midi(name):
    m = re.match(r'^([A-G]b?)(-?\d)$', name)
    return (int(m.group(2)) + 1) * 12 + NAMES.index(m.group(1))

def fetch(smp):
    text = urllib.request.urlopen(SRC.format(smp), timeout=120).read().decode()
    return {note_midi(n): base64.b64decode(b) for n, b in re.findall(r'"([A-G]b?-?\d)":\s*"data:audio/mp3;base64,([^"]+)"', text)}

def shrink(mp3, seconds):
    with tempfile.TemporaryDirectory() as d:
        a, b = os.path.join(d, 'in.mp3'), os.path.join(d, 'out.mp3')
        open(a, 'wb').write(mp3)
        fade = 0.35
        subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-i', a, '-af',
            f'silenceremove=start_periods=1:start_threshold=-60dB,atrim=0:{seconds},afade=t=out:st={seconds - fade}:d={fade}',
            '-ac', '1', '-ar', '32000', '-c:a', 'libmp3lame', '-b:a', '56k', b])
        return open(b, 'rb').read()

def build(ins):
    notes = fetch(ins['smp'])
    c = round(ins['centre'])
    lo, hi = max(min(notes), c - 20), min(max(notes), c + 20)
    seconds = ins['len'] or (4.0 if ins['sus'] else 3.0)
    out = {}
    for m in range(lo, hi + 1, 4):
        if m in notes:
            out[str(m)] = base64.b64encode(shrink(notes[m], seconds)).decode()
    path = os.path.join(ROOT, 'sounds', ins['id'] + '.json')
    json.dump({'id': ins['id'], 'source': 'FluidR3_GM ' + ins['smp'], 'notes': out}, open(path, 'w'), separators=(',', ':'))
    print(f"{ins['id']:16} {ins['smp']:26} {len(out):2} notes {os.path.getsize(path) // 1024:5} KB")

if __name__ == '__main__':
    want = sys.argv[1:]
    for ins in instruments():
        if not want or ins['id'] in want:
            build(ins)
