#!/usr/bin/env python3
"""Captioned store screenshots for Shiftbloom (docs/STORE-LISTING.md).

Each frame is a headline and a short line over the section color, with a real app
screenshot (from the Robolectric store screenshots) in a phone frame. Rendered with the
pre-installed Chromium through tools/render_icons.js's approach.

    python3 tools/make_store_frames.py

writes store/shiftbloom/play/NN-name.png (1080 x 1920, Google Play phone) and
store/shiftbloom/ios/NN-name.png (1290 x 2796, App Store 6.9-inch display).
"""
import base64
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "android", "store", "screenshots", "nurse")
OUT = os.path.join(ROOT, "store", "shiftbloom")
FONT = os.path.join(ROOT, "android", "app", "src", "nurse", "res", "font")

TONES = {  # tint, ink (docs/NURSE-NAV.md)
    "today": ("#FDEBDD", "#A3461F"),
    "plan": ("#F7E3EC", "#8E3B66"),
    "sleep": ("#E8E5F6", "#54458F"),
    "insights": ("#DDF0EC", "#22695F"),
    "learn": ("#FBF0D5", "#7A5C0E"),
}

# order, file name, screenshot, tone, headline, line
FRAMES = [
    ("01-snapshot", "19-snapshot.png", "plan", "Know where you stand.", "A free burnout snapshot in about a minute, next to 41,000+ US nurses."),
    ("02-sleep", "21-my-shifts.png", "sleep", "Sleep around every shift.", "Your roster in, a sleep plan out, with reminders."),
    ("03-plan", "2-my-plan.png", "plan", "A plan made for you.", "12 weeks of steps that get stronger as you need them."),
    ("04-grow", "30-today-progress.png", "today", "Watch your care grow.", "Care points, streaks and a plant that grows with you."),
    ("05-pick-up", "25-should-i-pick-up.png", "insights", "Should I pick up this shift?", "The extra pay, next to what it does to your work load."),
    ("06-license", "26-license-and-certifications.png", "learn", "License and CE, sorted.", "RN license, BLS, ACLS and CE hours, with reminders."),
    ("07-hard-shift", "27-after-a-hard-shift.png", "today", "After a hard shift.", "A calm pause and next steps. Free for everyone."),
    ("08-research", "15-good-news.png", "learn", "Research you can check.", "Every number links to a published source."),
]

SIZES = {"play": (1080, 1920), "ios": (1290, 2796)}


def data_url(path, mime):
    return "data:%s;base64,%s" % (mime, base64.b64encode(open(path, "rb").read()).decode())


def frame_html(w, h, shot, tone, headline, line):
    tint, ink = TONES[tone]
    s = w / 1080.0
    # The phone starts under the caption and runs off the bottom edge; the screenshot keeps
    # its 9:16 ratio. Taller frames (App Store) get a wider phone, up to 82% of the width.
    top = int(450 * s)
    phone_w = int(min(0.82 * w, (h - top + 140 * s) / (1920 / 1080)))
    faces = "".join(
        '@font-face{font-family:N;font-weight:%d;src:url(%s)}' % (wt, data_url(os.path.join(FONT, f), "font/ttf"))
        for wt, f in [(600, "nunito_semibold.ttf"), (800, "nunito_extrabold.ttf")])
    return f"""<html><head><style>{faces}
body{{margin:0}}
.f{{width:{w}px;height:{h}px;overflow:hidden;position:relative;font-family:N;
  background:linear-gradient(180deg,{tint} 0%,{tint} 60%,#FBF5F3 100%);}}
.t{{position:absolute;left:{int(80*s)}px;right:{int(80*s)}px;top:{int(110*s)}px;text-align:center}}
.h{{font-weight:800;color:#2B1F27;font-size:{int(84*s)}px;line-height:1.08;letter-spacing:-0.01em;margin:0}}
.l{{font-weight:600;color:{ink};font-size:{int(42*s)}px;line-height:1.3;margin:{int(26*s)}px 0 0}}
.p{{position:absolute;left:50%;transform:translateX(-50%);top:{top}px;width:{phone_w}px;
  border-radius:{int(70*s)}px;background:#1F171D;padding:{int(64*s)}px {int(18*s)}px {int(18*s)}px;
  box-shadow:0 {int(40*s)}px {int(90*s)}px rgba(60,20,40,.25)}}
.p img{{display:block;width:100%;border-radius:{int(54*s)}px}}
.b{{position:absolute;top:{int(18*s)}px;left:50%;transform:translateX(-50%);width:{int(160*s)}px;height:{int(30*s)}px;
  border-radius:{int(20*s)}px;background:#1F171D;z-index:2}}
</style></head><body><div class="f">
<div class="t"><p class="h">{headline}</p><p class="l">{line}</p></div>
<div class="p"><div class="b"></div><img src="{data_url(shot, 'image/png')}"></div>
</div></body></html>"""


RENDER_JS = r"""
const fs = require('fs');
const { chromium } = require('playwright');
(async () => {
  const jobs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const b = await chromium.launch();
  const p = await b.newPage({ deviceScaleFactor: 1 });
  for (const [html, out, w, h] of jobs) {
    await p.setViewportSize({ width: w, height: h });
    await p.setContent(fs.readFileSync(html, 'utf8'));
    await p.evaluate(() => document.fonts.ready);
    await p.locator('.f').screenshot({ path: out });
  }
  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
"""


def main():
    tmp = tempfile.mkdtemp()
    jobs = []
    for kind, (w, h) in SIZES.items():
        os.makedirs(os.path.join(OUT, kind), exist_ok=True)
        for name, shot, tone, headline, line in FRAMES:
            html = os.path.join(tmp, "%s-%s.html" % (kind, name))
            open(html, "w").write(frame_html(w, h, os.path.join(SHOTS, shot), tone, headline, line))
            jobs.append([html, os.path.join(OUT, kind, name + ".png"), w, h])
    spec = os.path.join(tmp, "jobs.json")
    json.dump(jobs, open(spec, "w"))
    js = os.path.join(tmp, "render.js")
    open(js, "w").write(RENDER_JS)
    env = dict(os.environ, NODE_PATH=subprocess.run(["npm", "root", "-g"], capture_output=True, text=True).stdout.strip())
    subprocess.run(["node", js, spec], check=True, env=env)
    from PIL import Image
    for _, out, _, _ in jobs:                      # stores reject alpha in screenshots
        Image.open(out).convert("RGB").save(out, optimize=True)
    print("wrote %d frames in %s" % (len(jobs), OUT))


if __name__ == "__main__":
    sys.exit(main())
