#!/usr/bin/env python3
"""Draws both editions' app icons from one set of shapes.

Burnout Guard: a cream shield on a teal gradient. Nurse Burnout Guard: a cream heart on
a berry-to-apricot gradient (the nurse palette in docs/PRODUCT-nurse.md). Both carry the
same line: a short heartbeat that settles into a slow, even wave, "from stressed to
calm". Never a red cross (a protected emblem).

Writes, from the shapes below:
  art/icons/*.svg                                  editable sources (1024 x 1024)
  App/Assets.xcassets/AppIcon*.appiconset/         iOS light, dark and tinted PNGs
  android/app/src/{main,nurse}/res/drawable/       adaptive icon layers (vectors)
  store/play-icon-512.png, store/nurse-play-icon-512.png
PNGs are rasterised with the pre-installed Chromium (tools/render_icons.js).

Run from burnout-guard/:  python3 tools/make_icons.py
"""
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE = 1024

# ---------------------------------------------------------------- shapes (1024 grid)

HEART = ("M512,812 C436,750 230,622 230,446 C230,342 306,262 402,262 "
         "C454,262 494,290 512,330 C530,290 570,262 622,262 "
         "C718,262 794,342 794,446 C794,622 588,750 512,812 Z")

SHIELD = ("M512,196 C600,236 690,256 774,260 C784,260 790,268 790,278 L790,488 "
          "C790,646 672,762 512,832 C352,762 234,646 234,488 L234,278 "
          "C234,268 240,260 250,260 C334,256 424,236 512,196 Z")

# A heartbeat that settles into a slow wave: left to right, stressed to calm.
PULSE = ("M300,536 L384,536 L420,444 L462,628 L500,536 "
         "C548,536 566,486 618,486 C670,486 684,536 728,536")

SPARKLE = ("M772,214 C778,244 790,256 820,262 C790,268 778,280 772,310 "
           "C766,280 754,268 724,262 C754,256 766,244 772,214 Z")
DOT = "M836,330 m-14,0 a14,14 0 1,0 28,0 a14,14 0 1,0 -28,0"


def lin(x1, y1, x2, y2, *stops):
    return {"x1": x1, "y1": y1, "x2": x2, "y2": y2, "stops": list(stops)}


EDITIONS = {
    "general": {
        "body": SHIELD, "sparkle": False,
        "bg": lin(0, 0, 1024, 1024, (0, "#1E6A62"), (1, "#3FA08F")),
        "body_fill": lin(512, 196, 512, 832, (0, "#FFFDF8"), (1, "#EEF4EF")),
        "line": "#24706A",
        "dark_bg": lin(0, 0, 1024, 1024, (0, "#0F2422"), (1, "#173430")),
        "dark_body": lin(512, 196, 512, 832, (0, "#8FD3C6"), (1, "#5FB3A4")),
        "dark_line": "#0F2422",
    },
    "nurse": {
        "body": HEART, "sparkle": True,
        "bg": lin(0, 0, 1024, 1024, (0, "#7E2F5A"), (0.55, "#B04E6E"), (1, "#E69A6E")),
        "body_fill": lin(512, 262, 512, 812, (0, "#FFFBF8"), (1, "#FBE9E4")),
        "line": "#8E3B66",
        "sparkle_fill": "#FFE3CF",
        "dark_bg": lin(0, 0, 1024, 1024, (0, "#1E121C"), (1, "#2E1A28")),
        "dark_body": lin(512, 262, 512, 812, (0, "#F6B8D3"), (1, "#E58FB4")),
        "dark_line": "#2A1724",
        "dark_sparkle": "#F2B38C",
    },
}

LINE_WIDTH = 40
SHADOW_DY = 20

# ------------------------------------------------------------------------ SVG output


def svg_grad(gid, g):
    stops = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in g["stops"])
    return (f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{g["x1"]}" '
            f'y1="{g["y1"]}" x2="{g["x2"]}" y2="{g["y2"]}">{stops}</linearGradient>')


def svg_icon(e, variant):
    """variant: light | dark | tinted | mono (transparent, black shapes)."""
    defs, parts = [], []
    if variant == "light":
        defs += [svg_grad("bg", e["bg"]), svg_grad("body", e["body_fill"])]
        bg, body, line, spark = "url(#bg)", "url(#body)", e["line"], e.get("sparkle_fill")
    elif variant == "dark":
        defs += [svg_grad("bg", e["dark_bg"]), svg_grad("body", e["dark_body"])]
        bg, body, line, spark = "url(#bg)", "url(#body)", e["dark_line"], e.get("dark_sparkle")
    elif variant == "tinted":
        defs += [svg_grad("body", lin(512, 196, 512, 832, (0, "#FFFFFF"), (1, "#C8C8C8")))]
        bg, body, line, spark = "#000000", "url(#body)", "#000000", "#B0B0B0"
    else:
        bg = None
    if bg:
        parts.append(f'<rect width="{SIZE}" height="{SIZE}" fill="{bg}"/>')
    if variant == "mono":
        parts.append(f'<path d="{e["body"]}" fill="none" stroke="#000" stroke-width="44" '
                     'stroke-linejoin="round"/>')
        parts.append(f'<path d="{PULSE}" fill="none" stroke="#000" stroke-width="{LINE_WIDTH}" '
                     'stroke-linecap="round" stroke-linejoin="round"/>')
    else:
        if variant != "tinted":
            parts.append(f'<path d="{e["body"]}" transform="translate(0,{SHADOW_DY})" '
                         'fill="#000000" fill-opacity="0.16"/>')
        parts.append(f'<path d="{e["body"]}" fill="{body}"/>')
        parts.append(f'<path d="{PULSE}" fill="none" stroke="{line}" stroke-width="{LINE_WIDTH}" '
                     'stroke-linecap="round" stroke-linejoin="round"/>')
        if e["sparkle"]:
            parts.append(f'<path d="{SPARKLE}" fill="{spark}"/>')
            parts.append(f'<path d="{DOT}" fill="{spark}" fill-opacity="0.8"/>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" '
            f'viewBox="0 0 {SIZE} {SIZE}"><defs>{"".join(defs)}</defs>{"".join(parts)}</svg>\n')


# -------------------------------------------------------------- Android vector output
# Adaptive icons are 108dp with the visible 72dp in the middle: a 1536 viewport with the
# 1024 artwork offset by 256 maps the iOS canvas exactly onto the visible area.

def a_color(c, alpha="FF"):
    return "#" + alpha + c.lstrip("#").upper()


def a_grad(g, dx=0, dy=0):
    items = "".join(f'\n                <item android:offset="{o}" android:color="{a_color(c)}" />'
                    for o, c in g["stops"])
    return (f'\n        <aapt:attr name="android:fillColor">'
            f'\n            <gradient android:type="linear"'
            f' android:startX="{g["x1"] + dx}" android:startY="{g["y1"] + dy}"'
            f' android:endX="{g["x2"] + dx}" android:endY="{g["y2"] + dy}">{items}'
            f'\n            </gradient>\n        </aapt:attr>')


VEC_HEAD = ('<?xml version="1.0" encoding="utf-8"?>\n'
            '<!-- Generated by tools/make_icons.py; edit the shapes there, not here. -->\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            '    xmlns:aapt="http://schemas.android.com/aapt"\n'
            '    android:width="108dp"\n    android:height="108dp"\n'
            '    android:viewportWidth="1536"\n    android:viewportHeight="1536">\n')


def android_background(e):
    return (VEC_HEAD + '    <path android:pathData="M0,0L1536,0L1536,1536L0,1536Z">'
            + a_grad(e["bg"], 256, 256) + '\n    </path>\n</vector>\n')


def android_foreground(e):
    out = [VEC_HEAD, '    <group android:translateX="256" android:translateY="256">\n']
    out.append(f'        <group android:translateY="{SHADOW_DY}">\n'
               f'            <path android:fillColor="#29000000" android:pathData="{e["body"]}" />\n'
               '        </group>\n')
    out.append(f'        <path android:pathData="{e["body"]}">' + a_grad(e["body_fill"]).replace(
        "\n", "\n    ") + '\n        </path>\n')
    out.append(f'        <path android:pathData="{PULSE}" android:fillColor="#00000000"\n'
               f'            android:strokeColor="{a_color(e["line"])}" android:strokeWidth="{LINE_WIDTH}"\n'
               '            android:strokeLineCap="round" android:strokeLineJoin="round" />\n')
    if e["sparkle"]:
        out.append(f'        <path android:fillColor="{a_color(e["sparkle_fill"])}" '
                   f'android:pathData="{SPARKLE}" />\n')
        out.append(f'        <path android:fillColor="{a_color(e["sparkle_fill"], "CC")}" '
                   f'android:pathData="{DOT}" />\n')
    out.append('    </group>\n</vector>\n')
    return "".join(out)


def android_monochrome(e):
    return (VEC_HEAD + '    <group android:translateX="256" android:translateY="256">\n'
            f'        <path android:pathData="{e["body"]}" android:fillColor="#00000000"\n'
            '            android:strokeColor="#FF000000" android:strokeWidth="44"\n'
            '            android:strokeLineJoin="round" />\n'
            f'        <path android:pathData="{PULSE}" android:fillColor="#00000000"\n'
            f'            android:strokeColor="#FF000000" android:strokeWidth="{LINE_WIDTH}"\n'
            '            android:strokeLineCap="round" android:strokeLineJoin="round" />\n'
            '    </group>\n</vector>\n')


# ---------------------------------------------------------- Play feature graphics

FEATURE = {
    "general": ("Burnout Guard", ["A one-minute morning check-in", "for people with demanding jobs"],
                "Inter", "700", "500"),
    "nurse": ("Nurse Burnout Guard", ["A one-minute check-in made for", "nurses, built around any shift"],
              "Nunito", "800", "600"),
}


def svg_feature(ed, e):
    title, lines, family, wt, wb = FEATURE[ed]
    w, h, scale = 1024, 500, 0.46
    ex, ey = -30, (h - SIZE * scale) / 2 + 4
    bg = dict(e["bg"], x2=w, y2=h)
    tsize = 64 if len(title) < 16 else 54
    text = (f'<text x="392" y="222" font-family="{family}" font-weight="{wt}" font-size="{tsize}" '
            f'fill="#FFFDF8">{title}</text>')
    for i, line in enumerate(lines):
        text += (f'<text x="394" y="{290 + i * 44}" font-family="{family}" font-weight="{wb}" '
                 f'font-size="31" fill="#FFFDF8" fill-opacity="0.88">{line}</text>')
    emblem = svg_icon(e, "light").split("</defs>", 1)[1].rsplit("</svg>", 1)[0]
    emblem = emblem.split("/>", 1)[1]  # drop the square background; the banner has its own
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{svg_grad("bg", bg)}{svg_grad("body", e["body_fill"])}</defs>'
            f'<rect width="{w}" height="{h}" fill="url(#bg)"/>'
            f'<g transform="translate({ex},{ey}) scale({scale})">{emblem}</g>{text}</svg>\n')


# ------------------------------------------------------------------------------ main

def write(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(text)


def appiconset(name):
    return {
        "images": [
            {"filename": "icon-1024.png", "idiom": "universal", "platform": "ios",
             "size": "1024x1024"},
            {"appearances": [{"appearance": "luminosity", "value": "dark"}],
             "filename": "icon-1024-dark.png", "idiom": "universal", "platform": "ios",
             "size": "1024x1024"},
            {"appearances": [{"appearance": "luminosity", "value": "tinted"}],
             "filename": "icon-1024-tinted.png", "idiom": "universal", "platform": "ios",
             "size": "1024x1024"},
        ],
        "info": {"author": "xcode", "version": 1},
    }


def main():
    jobs = []  # (svg path, png path, size)
    for ed, e in EDITIONS.items():
        stem = "icon" if ed == "general" else "icon-nurse"
        iconset = "AppIcon" if ed == "general" else "AppIconNurse"
        for variant in ("light", "dark", "tinted", "mono"):
            write(f"art/icons/{stem}-{variant}.svg", svg_icon(e, variant))
        for variant, suffix in (("light", ""), ("dark", "-dark"), ("tinted", "-tinted")):
            jobs.append((f"art/icons/{stem}-{variant}.svg",
                         f"App/Assets.xcassets/{iconset}.appiconset/icon-1024{suffix}.png", 1024))
        write(f"App/Assets.xcassets/{iconset}.appiconset/Contents.json",
              json.dumps(appiconset(iconset), indent=2) + "\n")
        jobs.append((f"art/icons/{stem}-light.svg",
                     "store/play-icon-512.png" if ed == "general" else "store/nurse-play-icon-512.png",
                     512))
        feature = "play-feature-graphic" if ed == "general" else "nurse-play-feature-graphic"
        write(f"art/icons/{feature}.svg", svg_feature(ed, e))
        jobs.append((f"art/icons/{feature}.svg", f"store/{feature}-1024x500.png", None))
        res = "android/app/src/main/res" if ed == "general" else "android/app/src/nurse/res"
        write(f"{res}/drawable/ic_launcher_background.xml", android_background(e))
        write(f"{res}/drawable/ic_launcher_foreground.xml", android_foreground(e))
        write(f"{res}/drawable/ic_launcher_monochrome.xml", android_monochrome(e))
    spec = os.path.join(ROOT, "art", "icons", ".render-jobs.json")
    with open(spec, "w") as f:
        json.dump([[os.path.join(ROOT, a), os.path.join(ROOT, b), s] for a, b, s in jobs], f)
    try:
        subprocess.run(["node", os.path.join(ROOT, "tools", "render_icons.js"), spec], check=True)
    finally:
        os.remove(spec)
    from PIL import Image  # App Store icons must not carry an alpha channel
    for _, png, _ in jobs:
        full = os.path.join(ROOT, png)
        Image.open(full).convert("RGB").save(full, optimize=True)
    print(f"wrote {len(jobs)} PNGs and the Android and SVG sources")


if __name__ == "__main__":
    sys.exit(main())
