#!/usr/bin/env python3
"""QA for the Iliad's English voice clips: Whisper-small transcribes each clip (word error rate
against the script) and DNSMOS P.835 scores its quality (1-5). Uses Thermopylae's QA set-up
(spartan/tools/voice/setup.sh --asr).

Run: ~/.cache/thermopylae-voice/venv/bin/python -I iliad/tools/voice/qa_en.py [dir] [--only k1,k2]
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent.parent.parent / 'spartan' / 'tools' / 'voice'))
import render as R  # noqa: E402
import qa as Q  # noqa: E402


def words(s):
    s = s.lower().replace("'", '')
    return re.findall(r"[a-z]+", s)


def wer(ref, hyp):
    r, h = words(ref), words(hyp)
    d = np.arange(len(h) + 1)
    for i, rw in enumerate(r, 1):
        prev, d[0] = d[0], i
        for j, hw in enumerate(h, 1):
            cur = min(d[j] + 1, d[j - 1] + 1, prev + (rw != hw))
            prev, d[j] = d[j], cur
    return d[len(h)] / max(1, len(r))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    only = next((a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--only=')), '')
    d = Path(args[0]) if args else HERE.parent.parent / 'src/main/assets/game/audio/voice'
    lines = json.loads(subprocess.run(['node', str(HERE / 'export_lines.mjs')], capture_output=True, text=True, check=True).stdout)
    files = sorted(d.glob('*.ogg'))
    if only:
        files = [f for f in files if f.stem in only.split(',')]
    items = [(f.stem, R.decode(f)) for f in files]
    paths = Q.asr_paths(R.default_cache() / 'asr')
    from scipy import signal
    with tempfile.TemporaryDirectory() as td:
        lst = []
        for i, (cid, y) in enumerate(items):
            f = Path(td) / f'{i}.f32'
            signal.resample_poly(y, 1, 3).astype('<f4').tofile(f)
            lst.append({'id': cid, 'f32': str(f), 'lang': 'english'})
        (Path(td) / 'list.json').write_text(json.dumps(lst))
        subprocess.run(['node', str(Path(Q.__file__).parent / 'asr.mjs'), str(paths[0]), str(paths[1]), str(Path(td) / 'list.json'),
                        str(Path(td) / 'out.json'), str(Path(td) / 'lid.json')], check=True, capture_output=True)
        out = json.loads((Path(td) / 'out.json').read_text())
    mos = Q.DNSMOS(R.default_cache() / 'asr' / 'dnsmos' / 'sig_bak_ovr.onnx')
    rows = []
    for cid, y in items:
        w = wer(lines[cid]['text'], out.get(cid, ''))
        m = mos(y)
        rows.append((cid, lines[cid]['speaker'], w, m['mos_ovrl'], out.get(cid, '')))
    for cid, sp, w, o, hyp in sorted(rows, key=lambda r: -r[2]):
        print(f'{cid:20s} {sp:11s} WER {w:4.2f} MOS {o:4.2f}  {hyp[:90]}')
    print(f'\nmean WER {np.mean([r[2] for r in rows]):.3f}  mean MOS {np.mean([r[3] for r in rows]):.2f}  ({len(rows)} clips)')


if __name__ == '__main__':
    main()
