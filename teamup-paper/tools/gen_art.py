"""Draws the paper-cutout sprites and block textures for Team Up! Paper.

Run:  python3 tools/gen_art.py   (from the teamup-paper folder)
Writes PNGs into art/. Every character is drawn from shapes at 4x size,
scaled down for smooth edges, then given a white "sticker" border.
"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "art")
os.makedirs(OUT, exist_ok=True)

SS = 4            # supersample
W, H = 64, 80     # base canvas (units); final PNG = 4x this = 256x320
INK = (43, 34, 51, 255)
LW = 2.2          # outline width in units


def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Pen:
    def __init__(self, w=W, h=H):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * SS * 4 // 4 * 1, h * SS), (0, 0, 0, 0))
        self.img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def _b(self, x0, y0, x1, y1):
        return [x0 * SS, y0 * SS, x1 * SS, y1 * SS]

    def oval(self, cx, cy, rx, ry, fill, ink=True):
        self.d.ellipse(self._b(cx - rx, cy - ry, cx + rx, cy + ry), fill=fill,
                       outline=INK if ink else None, width=int(LW * SS) if ink else 0)

    def rect(self, x0, y0, x1, y1, fill, r=2, ink=True):
        self.d.rounded_rectangle(self._b(x0, y0, x1, y1), radius=r * SS, fill=fill,
                                 outline=INK if ink else None, width=int(LW * SS) if ink else 0)

    def poly(self, pts, fill, ink=True):
        p = [(x * SS, y * SS) for x, y in pts]
        self.d.polygon(p, fill=fill)
        if ink:
            self.d.line(p + [p[0]], fill=INK, width=int(LW * SS), joint="curve")

    def line(self, pts, color=INK, w=LW):
        self.d.line([(x * SS, y * SS) for x, y in pts], fill=color, width=int(w * SS), joint="curve")

    def limb(self, x0, y0, x1, y1, w, fill):
        """A rounded capsule from (x0,y0) to (x1,y1)."""
        self.line([(x0, y0), (x1, y1)], INK, w + LW * 2)
        self.oval(x0, y0, w / 2 + LW, w / 2 + LW, INK, ink=False)
        self.oval(x1, y1, w / 2 + LW, w / 2 + LW, INK, ink=False)
        self.line([(x0, y0), (x1, y1)], fill, w)
        self.oval(x0, y0, w / 2, w / 2, fill, ink=False)
        self.oval(x1, y1, w / 2, w / 2, fill, ink=False)

    def eye(self, cx, cy, rx=2.6, ry=3.6, look=0.6):
        self.oval(cx, cy, rx, ry, rgb("#ffffff"))
        self.oval(cx + look, cy + 0.4, rx * 0.62, ry * 0.7, rgb("#1e2a44"), ink=False)
        self.oval(cx + look + 0.7, cy - 0.9, rx * 0.25, ry * 0.22, rgb("#ffffff"), ink=False)

    def star(self, cx, cy, r, fill):
        pts = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            rr = r if i % 2 == 0 else r * 0.45
            pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
        self.poly(pts, fill, ink=True)

    def done(self, name, border=3.2, rot=0):
        img = self.img
        if rot:
            img = img.rotate(rot, resample=Image.BICUBIC, center=(img.width / 2, img.height * 0.55))
        img = img.resize((img.width // SS * 4, img.height // SS * 4), Image.LANCZOS)
        # white sticker border
        a = img.getchannel("A").point(lambda v: 255 if v > 40 else 0)
        rad = int(border * 4)
        grown = a.filter(ImageFilter.MaxFilter(rad * 2 + 1)).filter(ImageFilter.GaussianBlur(1.2))
        sticker = Image.new("RGBA", img.size, (255, 255, 255, 0))
        sticker.putalpha(grown)
        out = Image.alpha_composite(sticker, img)
        out.save(os.path.join(OUT, name + ".png"))


# ---------------------------------------------------------------- Rocco
R_RED, R_DRK = rgb("#e8413b"), rgb("#a92a2f")
SKIN, SKIN_S = rgb("#f7c69c"), rgb("#e09d74")
HAIR = rgb("#6b3d1f")
JEAN, JEAN_D = rgb("#3d74db"), rgb("#2c529c")
SHOE = rgb("#ffffff")
GOLD = rgb("#ffcf33")


def rocco(name, legA=0.0, legB=0.0, armA=0.0, armB=0.0, squash=0.0, rot=0, blink=False, mouth="smile"):
    p = Pen()
    cx, hip = 32, 56
    sy = 1 - squash
    # back arm
    ax, ay = cx - 2, 41
    p.limb(ax, ay, ax + math.sin(armB) * 10, ay + math.cos(armB) * 10, 5.5, R_DRK)
    p.oval(ax + math.sin(armB) * 11, ay + math.cos(armB) * 11, 3.2, 3.2, SKIN_S)
    # legs
    for a, col in ((legB, JEAN_D), (legA, JEAN)):
        fx, fy = cx + math.sin(a) * 11, hip + math.cos(a) * 11 * sy
        p.limb(cx, hip - 2, fx, fy, 6.5, col)
        p.oval(fx + 2.2, fy + 3, 5.2, 3.4, SHOE)
        p.rect(fx - 2.6, fy + 3.6, fx + 7.4, fy + 6.0, rgb("#c7ccd6"), r=1)
    # body (red shirt) + shorts
    p.rect(cx - 9, 37, cx + 9, 56 - squash * 4, R_RED, r=6)
    p.rect(cx - 9, 50 - squash * 4, cx + 9, 58 - squash * 4, JEAN, r=3)
    p.star(cx + 2, 45, 3.6, GOLD)
    # head
    hy = 24 + squash * 5
    p.oval(cx + 1, hy, 14, 13, SKIN)
    p.oval(cx - 9, hy + 2, 4.5, 6.5, HAIR)           # hair at back
    p.oval(cx - 3, hy + 3, 3.2, 3.8, SKIN)           # ear
    p.oval(cx - 3, hy + 3, 1.4, 1.8, SKIN_S, ink=False)
    if blink:
        p.line([(cx + 6, hy + 3), (cx + 10, hy + 3)], INK, 1.6)
    else:
        p.eye(cx + 8, hy + 3, 2.6, 3.6)
    p.oval(cx + 14, hy + 6, 2.8, 2.4, SKIN_S)       # nose
    if mouth == "smile":
        p.d.arc(p._b(cx + 5, hy + 6, cx + 12, hy + 11), 20, 150, fill=INK, width=int(1.6 * SS))
    elif mouth == "open":
        p.oval(cx + 9, hy + 9.5, 2.4, 2.0, rgb("#7a1f2b"))
    elif mouth == "ow":
        p.oval(cx + 9, hy + 9.5, 2.0, 2.6, rgb("#7a1f2b"))
    # cap: dome + brim to the right + a little star
    p.d.chord(p._b(cx - 13, hy - 15, cx + 15, hy + 9), 180, 360, fill=R_RED, outline=INK, width=int(LW * SS))
    p.poly([(cx + 6, hy - 6), (cx + 22, hy - 5), (cx + 21, hy - 2), (cx + 4, hy - 1.5)], R_DRK)
    p.star(cx - 1, hy - 8, 3.2, GOLD)
    # front arm
    ax, ay = cx + 3, 41
    hx, hy2 = ax + math.sin(armA) * 10, ay + math.cos(armA) * 10
    p.limb(ax, ay, hx, hy2, 5.5, R_RED)
    p.oval(hx + math.sin(armA) * 1.5, hy2 + math.cos(armA) * 1.5, 3.4, 3.4, SKIN)
    p.done(name, rot=rot)


# ---------------------------------------------------------------- Blocky
VEST, VEST_D = rgb("#ff8a1f"), rgb("#d06a10")
SHIRT = rgb("#3f7fd9")
PANTS, PANTS_D = rgb("#2f4a9c"), rgb("#233a7c")
BOOT = rgb("#4a3424")
HAT = rgb("#ffd23a")
BSKIN, BSKIN_S = rgb("#e2a77c"), rgb("#c4845a")


def pickaxe(p, gx, gy, ang):
    """Pickaxe held at (gx,gy), pointing angle ang (radians, 0 = up)."""
    tx, ty = gx + math.sin(ang) * 20, gy - math.cos(ang) * 20
    p.limb(gx - math.sin(ang) * 4, gy + math.cos(ang) * 4, tx, ty, 3.2, rgb("#a8743f"))
    nx, ny = math.cos(ang), math.sin(ang)
    head = [(tx - nx * 11 + math.sin(ang) * 1, ty - ny * 11 - math.cos(ang) * 1 + 3 * math.cos(ang)),
            (tx + math.sin(ang) * 3.5, ty - math.cos(ang) * 3.5),
            (tx + nx * 11 + math.sin(ang) * 1, ty + ny * 11 - math.cos(ang) * 1 + 3 * math.cos(ang)),
            (tx - math.sin(ang) * 1.5, ty + math.cos(ang) * 1.5)]
    p.poly(head, rgb("#b8c4cf"))



# ---------------------------------------------------------------- friends you unlock (team.gd)
FRIENDS = {
    # shirt, sleeves/dark, pants, pants dark, skin, hair, hat
    "lucky": dict(shirt="#3cb85a", dark="#26874a", pants="#2c4fa8", pants_d="#203b80", skin="#f7c69c", hair="#5a3a22",
                  hat="cap", hatc="#3cb85a", hatd="#26874a", tall=1.18, badge="#ffffff"),
    "alix": dict(shirt="#5bbf6a", dark="#3f9a50", pants="#8a5a35", pants_d="#6e4527", skin="#f0c49a", hair="#ff8a2a",
                 hat="longhair", tall=1.0, square=True),
    "petal": dict(shirt="#ff8fc0", dark="#e2669f", pants="#ff8fc0", pants_d="#e2669f", skin="#ffd9bd", hair="#ffd23a",
                  hat="crown", tall=1.04, dress=True),
    "spotty": dict(shirt="#3f7fd9", dark="#2c5fae", pants="#ffffff", pants_d="#d8dce6", skin="#ffd9bd", hair="#ffffff",
                   hat="mushroom", tall=0.82),
    "brawlo": dict(shirt="#ffd23a", dark="#d9a91e", pants="#8a4fc4", pants_d="#6b3a9c", skin="#f2b48a", hair="#3b2a20",
                  hat="cap", hatc="#ffd23a", hatd="#d9a91e", tall=1.0, wide=1.35, badge="#8a4fc4", stache=True),
    # NINJA KIKO: a dark ninja suit, a red headband with long tails, throws ninja stars
    "kiko": dict(shirt="#2a2e45", dark="#1b1e30", pants="#2a2e45", pants_d="#1b1e30", skin="#f2c49c", hair="#2a2e45",
                 hat="ninja", tall=1.0, band="#e8413b"),
    # ROBO BOLT: a little silver robot with a blue visor, an antenna and a rocket pack
    "bolt": dict(shirt="#c4ccd8", dark="#8e98a8", pants="#6a7486", pants_d="#525b6b", skin="#c4ccd8", hair="#8e98a8",
                 hat="robot", tall=0.95, wide=1.1),
}


def friend(kind, name, legA=0.0, legB=0.0, armA=0.0, armB=0.0, squash=0.0, mouth="smile", act=False):
    c = FRIENDS[kind]
    col = {k: rgb(v) for k, v in c.items() if isinstance(v, str) and v.startswith("#")}
    tall = c.get("tall", 1.0)
    wide = c.get("wide", 1.0)
    p = Pen()
    cx = 32
    hip = 56
    sy = 1 - squash
    leg = 11 * tall
    top = hip - 19 * tall          # shoulders
    # back arm
    ax, ay = cx - 2, top + 4
    p.limb(ax, ay, ax + math.sin(armB) * 10 * tall, ay + math.cos(armB) * 10 * tall, 5.5 * wide, col["dark"])
    p.oval(ax + math.sin(armB) * 11 * tall, ay + math.cos(armB) * 11 * tall, 3.2 * wide, 3.2 * wide, col["skin"])
    # legs
    for a, pc in ((legB, col["pants_d"]), (legA, col["pants"])):
        fx, fy = cx + math.sin(a) * leg, hip + math.cos(a) * leg * sy
        if c.get("dress"):
            pc = col["skin"]
        p.limb(cx, hip - 2, fx, fy, 6.0 * wide, pc)
        shoe = rgb("#7a4a2a") if kind in ("alix",) else (rgb("#ff5c9a") if kind == "petal" else rgb("#4a3424") if kind in ("brawlo", "kiko") else rgb("#ffffff"))
        if kind == "bolt":
            shoe = rgb("#3f8fff")
        if kind == "lucky":
            shoe = rgb("#7a4a2a")
        p.oval(fx + 2.2, fy + 3, 5.2 * wide, 3.4, shoe)
    # body
    bw = 9 * wide
    if c.get("dress"):   # a princess dress: a wide bell shape
        p.poly([(cx - 6, top), (cx + 6, top), (cx + 14, hip + 4 - squash * 4), (cx - 14, hip + 4 - squash * 4)], col["shirt"])
        p.rect(cx - 13, hip - squash * 4, cx + 13, hip + 5 - squash * 4, col["dark"], r=2)
        p.oval(cx, top + 6, 3, 3, rgb("#5ae6e6"))
    else:
        p.rect(cx - bw, top, cx + bw, hip - squash * 4, col["shirt"], r=6 if not c.get("square") else 2)
        p.rect(cx - bw, hip - 6 - squash * 4, cx + bw, hip + 2 - squash * 4, col["pants"], r=3)
        if c.get("badge"):
            p.oval(cx + 2, top + 8, 3.6, 3.6, col["badge"])
    if kind == "bolt":   # a rocket pack on his back and a glowing chest light
        p.rect(cx - bw - 6, top + 2, cx - bw + 1, hip - 6, rgb("#e8413b"), r=3)
        p.oval(cx - bw - 2.5, hip - 4, 2.6, 3.4, rgb("#ffb020"))
        p.oval(cx + 2, top + 8, 3.4, 3.4, rgb("#54c8ff"))
    if kind == "kiko":   # a red belt
        p.rect(cx - bw, hip - 9 - squash * 4, cx + bw, hip - 6 - squash * 4, col["band"], r=1, ink=False)
    # head
    hy = top - 13 + squash * 5
    if c.get("hat") == "robot":   # a square metal head, a blue visor with eyes, an antenna
        p.line([(cx + 1, hy - 12), (cx + 1, hy - 20)], rgb("#525b6b"), 1.6)
        p.oval(cx + 1, hy - 21, 2.6, 2.6, rgb("#ff4f6d"))
        p.rect(cx - 11, hy - 12, cx + 14, hy + 11, col["shirt"], r=4)
        p.rect(cx - 2, hy - 5, cx + 14, hy + 3, rgb("#2a4a8a"), r=3)
        p.oval(cx + 4, hy - 1, 2.0, 2.4, rgb("#9ff2ff"), ink=False)
        p.oval(cx + 10, hy - 1, 2.0, 2.4, rgb("#9ff2ff"), ink=False)
        p.rect(cx + 3, hy + 6, cx + 12, hy + 8, rgb("#525b6b"), r=1, ink=False)
        p.oval(cx - 11, hy, 2.4, 4, rgb("#8e98a8"))
    elif c.get("hat") == "ninja":   # a dark hood, skin only round the eyes, a red headband with tails
        p.oval(cx + 1, hy, 13.5, 13, col["shirt"])
        p.rect(cx - 2, hy - 4, cx + 14, hy + 4, col["skin"], r=3, ink=False)
        p.eye(cx + 6, hy, 2.3, 3.0)
        p.eye(cx + 11, hy, 1.8, 2.8)
        p.line([(cx + 3, hy - 4.5), (cx + 9, hy - 3.8)], INK, 1.4)
        p.rect(cx - 12, hy - 9, cx + 14, hy - 5, col["band"], r=1)
        p.poly([(cx - 12, hy - 8), (cx - 22, hy - 3), (cx - 21, hy + 1), (cx - 11, hy - 5)], col["band"])
        p.poly([(cx - 12, hy - 7), (cx - 19, hy + 6), (cx - 16, hy + 7), (cx - 10, hy - 5)], col["band"])
        if act:   # a ninja star in the hand
            pass
    elif c.get("square"):   # blocky Minecraft-style head with long orange hair
        p.rect(cx - 12, hy - 22, cx + 13, hy + 2, col["hair"], r=3)
        p.rect(cx - 13, hy - 6, cx - 3, hy + 16, col["hair"], r=3)
        p.rect(cx - 9, hy - 11, cx + 13, hy + 12, col["skin"], r=4)
        p.rect(cx - 9, hy - 12, cx + 13, hy - 6, col["hair"], r=2, ink=False)
        p.eye(cx + 6, hy + 1, 2.3, 3.2)
        p.d.arc(p._b(cx + 4, hy + 4, cx + 10, hy + 9), 30, 150, fill=INK, width=int(1.5 * SS))
    else:
        r = 12.5 if kind != "spotty" else 11
        p.oval(cx + 1, hy, r + 1, r, col["skin"])
        if kind not in ("spotty",):
            p.oval(cx - 9, hy + 2, 4.5, 6.5, col["hair"])
        if c.get("hat") == "crown":   # long blonde hair, crown
            p.oval(cx - 8, hy + 6, 6, 11, col["hair"])
            p.oval(cx + 1, hy - 8, 13, 6, col["hair"])
        p.eye(cx + 7, hy + 2, 2.5, 3.6)
        p.oval(cx + 13, hy + 5, 2.4 if kind != "brawlo" else 3.4, 2.1 if kind != "brawlo" else 3.0, rgb("#e09d74"))
        if c.get("stache"):   # a zig-zag moustache
            p.poly([(cx + 6, hy + 8), (cx + 9, hy + 6.5), (cx + 12, hy + 8.5), (cx + 15, hy + 6.5), (cx + 18, hy + 8.5), (cx + 16, hy + 10), (cx + 8, hy + 10)], rgb("#3b2a20"))
        elif kind == "lucky":
            p.rect(cx + 7, hy + 7.5, cx + 16, hy + 9.5, rgb("#3b2a20"), r=1, ink=False)
        if mouth == "open":
            p.oval(cx + 9, hy + 10, 2.2, 1.8, rgb("#7a1f2b"))
        elif mouth == "ow":
            p.oval(cx + 9, hy + 10, 1.8, 2.4, rgb("#7a1f2b"))
        elif not c.get("stache") and kind != "lucky":
            p.d.arc(p._b(cx + 5, hy + 6, cx + 12, hy + 11), 20, 150, fill=INK, width=int(1.6 * SS))
        h = c.get("hat")
        if h == "cap":
            p.d.chord(p._b(cx - 13, hy - 15, cx + 15, hy + 8), 180, 360, fill=col["hatc"], outline=INK, width=int(LW * SS))
            p.poly([(cx + 6, hy - 6), (cx + 22, hy - 5), (cx + 21, hy - 2), (cx + 4, hy - 1.5)], col["hatd"])
            p.oval(cx - 1, hy - 8, 3.4, 3.4, rgb("#ffffff"))
            p.d.text((int((cx - 2.8) * SS), int((hy - 12) * SS)), "L" if kind == "lucky" else "B", fill=col["hatc"],
                     font=None)
        elif h == "crown":
            p.poly([(cx - 6, hy - 10), (cx - 4, hy - 18), (cx, hy - 12), (cx + 4, hy - 20), (cx + 7, hy - 12), (cx + 10, hy - 18), (cx + 11, hy - 10)], rgb("#ffcf33"))
            p.oval(cx + 3, hy - 13, 1.6, 1.6, rgb("#e8413b"), ink=False)
        elif h == "mushroom":   # big white mushroom cap with red spots
            p.d.chord(p._b(cx - 18, hy - 22, cx + 20, hy + 8), 180, 360, fill=rgb("#ffffff"), outline=INK, width=int(LW * SS))
            for (dx, dy, rr) in ((-9, -11, 4.5), (3, -15, 5), (13, -8, 3.6)):
                p.oval(cx + dx, hy + dy, rr, rr * 0.9, rgb("#e8413b"), ink=False)
    # front arm
    ax, ay = cx + 3, top + 4
    hx, hy2 = ax + math.sin(armA) * 10 * tall, ay + math.cos(armA) * 10 * tall
    p.limb(ax, ay, hx, hy2, 5.5 * wide, col["shirt"] if not c.get("dress") else col["dark"])
    if kind == "kiko" and act:   # a silver ninja star
        for a in range(4):
            ang = a * math.pi / 2 + 0.4
            p.poly([(hx, hy2), (hx + math.cos(ang) * 7, hy2 + math.sin(ang) * 7), (hx + math.cos(ang + 0.6) * 3, hy2 + math.sin(ang + 0.6) * 3)], rgb("#d8dce6"))
    if kind == "alix" and act:   # a bow
        p.d.arc(p._b(hx - 4, hy2 - 10, hx + 8, hy2 + 10), 270, 90, fill=rgb("#8a5a35"), width=int(2.4 * SS))
        p.line([(hx + 2, hy2 - 10), (hx + 2, hy2 + 10)], rgb("#e9e4d8"), 0.8)
    p.oval(hx + math.sin(armA) * 1.5, hy2 + math.cos(armA) * 1.5, 3.4 * wide, 3.4 * wide, col["skin"] if kind != "petal" else rgb("#ffffff"))
    p.done(name)


def friends():
    for k in FRIENDS:
        friend(k, k + "_idle", 0.12, -0.12, 0.25, -0.25)
        friend(k, k + "_run1", 0.75, -0.6, -0.9, 0.9, mouth="open")
        friend(k, k + "_run2", -0.6, 0.75, 0.9, -0.9, mouth="open")
        friend(k, k + "_jump", 0.5, -0.9, 2.6, -1.2, mouth="open")
        friend(k, k + "_hurt", 0.4, -0.4, 2.8, -2.6, mouth="ow")
        friend(k, k + "_act", 0.6, -0.5, 1.6, -0.4, mouth="open", act=True)


def hero_critter(kind, name, legA=0.0, legB=0.0, armA=0.0, armB=0.0, squash=0.0, mouth="smile", act=False):
    """TWINKLE (Christmas tree), ROBO POOPY, BOOMER (blue bomb) and REXY (little dino): the
    friends who aren't people. Same poses as friend(): legs, arms, a mouth, and an ACTION look."""
    p = Pen()
    cx = 30
    feet = 72
    sy = 1 - squash

    def legs(c_leg, c_shoe, hip, ln, w=5.5, shoe_w=5.0):
        for a, shade in ((legB, 0.8), (legA, 1.0)):
            fx, fy = cx + math.sin(a) * ln, hip + math.cos(a) * ln * sy
            col = tuple(int(v * shade) for v in c_leg[:3]) + (255,)
            p.limb(cx, hip, fx, fy, w, col)
            p.oval(fx + 2.2, fy + 2.6, shoe_w, 3.2, c_shoe)

    def arm(x, y, a, ln, w, col, hand, hand_r=3.2):
        hx, hy = x + math.sin(a) * ln, y + math.cos(a) * ln
        p.limb(x, y, hx, hy, w, col)
        p.oval(hx, hy, hand_r, hand_r, hand)
        return hx, hy

    def smile(x, y, w=6):
        if mouth == "open" or act:
            p.oval(x, y + 1, 2.4, 2.0, rgb("#7a1f2b"))
        elif mouth == "ow":
            p.oval(x, y + 1, 1.8, 2.4, rgb("#7a1f2b"))
        else:
            p.d.arc(p._b(x - w / 2, y - 2.5, x + w / 2, y + 2.5), 20, 160, fill=INK, width=int(1.6 * SS))

    if kind == "twinkle":   # a happy Christmas tree
        G, D, T = rgb("#2fa84f"), rgb("#1f7f3a"), rgb("#8a5a35")
        legs(T, rgb("#e8413b"), 58, 9, 5.0)
        arm(cx - 17, 53, armB, 8, 3.6, T, G)
        top = 10 + squash * 6
        p.poly([(cx - 22, 60 - squash * 3), (cx + 22, 60 - squash * 3), (cx + 13, 42), (cx - 13, 42)], G)
        p.poly([(cx - 18, 46), (cx + 18, 46), (cx + 10, 28 + squash * 4), (cx - 10, 28 + squash * 4)], G)
        p.poly([(cx - 13, 31 + squash * 4), (cx + 13, 31 + squash * 4), (cx, top + 4)], G)
        for (ox, oy, c) in ((-14, 55, "#ff4f6d"), (-3, 57, "#ffcf33"), (9, 56, "#4fa0ff"), (16, 53, "#c06aff"),
                            (-9, 49, "#4fa0ff"), (-12, 38, "#ffcf33"), (13, 40, "#ff4f6d"), (-5, 26, "#ff4f6d"), (6, 22, "#4fa0ff")):
            p.oval(cx + ox, oy + squash * 3, 2.3, 2.3, rgb(c))
        p.line([(cx - 16, 47), (cx - 6, 50), (cx + 6, 50), (cx + 16, 47)], rgb("#ffe14a"), 1.0)
        p.eye(cx + 2, 37 + squash * 3, 2.4, 3.2)
        p.eye(cx + 9, 37 + squash * 3, 2.0, 3.0)
        smile(cx + 6, 42 + squash * 3)
        p.oval(cx - 1, 41 + squash * 3, 2.0, 1.2, rgb("#ff8fa8"), ink=False)
        p.star(cx, top + 1, 6.5, rgb("#ffcf33"))
        arm(cx + 17, 53, armA, 8, 3.6, T, G)
    elif kind == "poopy":   # a silly robot poop
        B, L, M = rgb("#8a5a35"), rgb("#a8723f"), rgb("#b8c0cc")
        legs(M, rgb("#3f8fff"), 60, 8, 3.0, 5.2)
        arm(cx - 15, 50, armB, 9, 2.8, M, rgb("#6a7486"), 2.6)
        y0 = squash * 6
        p.oval(cx, 56 + y0 * 0.3, 19, 8.5 * sy, B)
        p.line([(cx - 14, 55 + y0 * 0.3), (cx + 14, 55 + y0 * 0.3)], L, 1.4)
        p.oval(cx + 1, 43 + y0 * 0.6, 15, 8 * sy, B)
        p.line([(cx - 10, 42 + y0 * 0.6), (cx + 12, 42 + y0 * 0.6)], L, 1.4)
        p.oval(cx + 1, 31 + y0, 10, 6.5 * sy, B)
        p.poly([(cx - 3, 27 + y0), (cx + 6, 26 + y0), (cx + 9, 18 + y0)], L)
        p.line([(cx - 4, 26 + y0), (cx - 7, 14 + y0)], rgb("#525b6b"), 1.2)
        p.oval(cx - 7, 13 + y0, 2.2, 2.2, rgb("#ff4f6d"))
        p.rect(cx - 1, 38 + y0 * 0.6, cx + 15, 45 + y0 * 0.6, rgb("#2a4a8a"), r=3)
        p.oval(cx + 4, 41.5 + y0 * 0.6, 1.8, 2.0, rgb("#9ff2ff"), ink=False)
        p.oval(cx + 10, 41.5 + y0 * 0.6, 1.8, 2.0, rgb("#9ff2ff"), ink=False)
        smile(cx + 7, 49 + y0 * 0.6)
        arm(cx + 15, 50, armA, 9, 2.8, M, rgb("#6a7486"), 2.6)
        if act:   # TOOT! a green stink cloud behind him
            for (ox, oy, r) in ((-24, 58, 5), (-29, 51, 4), (-22, 48, 3.4)):
                p.oval(cx + ox, oy, r, r, rgb("#9ccf3a"))
    elif kind == "boomer":   # a friendly blue bomb
        legs(rgb("#2b2f3c"), rgb("#ffa21f"), 62, 6, 2.6, 6.0)
        arm(cx - 17, 46, armB, 8, 2.4, rgb("#2b2f3c"), rgb("#ffffff"))
        r = 18
        by = 44 + squash * 4
        p.oval(cx, by, r, r * sy, rgb("#2a6ae8"))
        p.oval(cx - 7, by - 9, 4, 5, rgb("#9cc4ff"), ink=False)
        p.rect(cx - 5, by - r - 4, cx + 5, by - r + 2, rgb("#8e98a8"), r=1)
        p.line([(cx, by - r - 4), (cx + 3, by - r - 10), (cx + 7, by - r - 12)], rgb("#6e4527"), 1.6)
        p.star(cx + 8, by - r - 13, 4.5 if not act else 7, rgb("#ffe14a"))
        p.eye(cx + 4, by - 3, 2.8, 4.0)
        p.eye(cx + 12, by - 3, 2.4, 3.8)
        smile(cx + 9, by + 5, 7)
        arm(cx + 17, 46, armA, 8, 2.4, rgb("#2b2f3c"), rgb("#ffffff"))
        if act:   # KA-BOOM!
            for k in range(8):
                a = k * math.pi / 4
                p.line([(cx + math.cos(a) * (r + 4), by + math.sin(a) * (r + 4)), (cx + math.cos(a) * (r + 10), by + math.sin(a) * (r + 10))], rgb("#7fc0ff"), 2.0)
    elif kind == "rexy":   # a little green dino
        G, Y = rgb("#4fc05a"), rgb("#f4e39a")
        p.poly([(cx - 8, 52), (cx - 27, 62), (cx - 28, 58), (cx - 9, 44)], G)   # tail
        legs(G, G, 58, 9, 7.0, 5.4)
        arm(cx - 4, 44, armB, 6, 3.0, G, G, 2.2)
        p.oval(cx - 1, 50 - squash * 2, 12, 11 * sy, G)
        p.oval(cx + 3, 51 - squash * 2, 7, 8 * sy, Y, ink=False)
        for k in range(4):   # back spikes
            sx_, sy_ = cx - 10 - k * 2, 40 + k * 5
            p.poly([(sx_ - 2, sy_ + 2), (sx_ - 7, sy_ - 2), (sx_ + 1, sy_ - 3)], rgb("#ff8a2a"))
        hy = 30 + squash * 6
        p.oval(cx + 2, hy, 12, 11, G)
        p.oval(cx + 13, hy + 4, 9, 6.5 if not (act or mouth == "open") else 8, G)
        if act or mouth == "open":
            p.rect(cx + 8, hy + 3, cx + 21, hy + 7, rgb("#7a1f2b"), r=2)
            for tx in (10, 14, 18):
                p.poly([(cx + tx, hy + 3), (cx + tx + 2, hy + 3), (cx + tx + 1, hy + 5.5)], rgb("#ffffff"), ink=False)
        else:
            p.line([(cx + 8, hy + 6), (cx + 20, hy + 5)], INK, 1.4)
            p.poly([(cx + 12, hy + 5.6), (cx + 14, hy + 5.4), (cx + 13, hy + 7.6)], rgb("#ffffff"), ink=False)
        p.oval(cx + 19, hy + 1, 1.0, 1.0, rgb("#2a6a30"), ink=False)
        p.eye(cx + 6, hy - 3, 2.8, 3.8)
        p.oval(cx + 8, hy + 6, 2.2, 1.4, rgb("#ff8fa8"), ink=False)
        arm(cx + 6, 44, armA, 6, 3.0, G, G, 2.2)
    elif kind == "snowy":   # a jolly snowman
        W, S_, STICK = rgb("#f4faff"), rgb("#c8dcef"), rgb("#6e4527")
        arm(cx - 14, 44, armB - 0.6, 11, 1.8, STICK, STICK, 1.2)
        p.oval(cx, 60 - squash * 2, 16, 12 * sy, W)          # the big bottom ball
        p.oval(cx - 4, 64, 8, 4, S_, ink=False)
        p.oval(cx, 42, 12, 10, W)                            # the middle ball
        for by in (37, 42, 47):
            p.oval(cx + 3, by, 1.6, 1.6, INK, ink=False)
        p.limb(cx - 10, 34, cx + 10, 34, 4.2, rgb("#e8413b"))  # the scarf
        p.limb(cx - 7, 34, cx - 10, 44, 3.6, rgb("#e8413b"))
        hy = 25 + squash * 4
        p.oval(cx + 1, hy, 10, 9, W)                         # the head
        p.rect(cx - 8, hy - 12, cx + 9, hy - 9, INK, r=1)     # the top hat
        p.rect(cx - 5, hy - 22, cx + 6, hy - 10, rgb("#2b2f3c"), r=1)
        p.rect(cx - 5, hy - 14, cx + 6, hy - 12, rgb("#e8413b"))
        p.eye(cx + 2, hy - 2, 2.0, 2.6)
        p.eye(cx + 8, hy - 2, 1.8, 2.4)
        p.poly([(cx + 6, hy + 1), (cx + 6, hy + 4), (cx + 15, hy + 2.5)], rgb("#ff8a2a"))   # carrot nose
        smile(cx + 5, hy + 5, 5)
        arm(cx + 14, 44, armA + 0.6, 11, 1.8, STICK, STICK, 1.2)
        if act:   # a snowball flying off
            p.oval(cx + 24, 30, 5, 5, W)
    elif kind == "ginger":   # a speedy gingerbread kid
        C, IC = rgb("#c8803f"), rgb("#ffffff")
        legs(C, C, 54, 11, 7.0, 4.6)
        arm(cx - 10, 42, armB, 10, 6.0, C, C, 3.4)
        p.rect(cx - 10, 36, cx + 10, 58, C, r=7)
        for by, bc in ((42, "#e8413b"), (49, "#3fbf5f")):
            p.oval(cx, by, 2.2, 2.2, rgb(bc))
        p.line([(cx - 8, 55), (cx - 4, 57), (cx, 55), (cx + 4, 57), (cx + 8, 55)], IC, 1.4)
        hy = 25 + squash * 4
        p.oval(cx, hy, 12, 11.5, C)
        p.line([(cx - 9, hy - 6), (cx - 4, hy - 9), (cx + 4, hy - 9), (cx + 9, hy - 6)], IC, 1.4)   # icing
        p.eye(cx - 3, hy - 1, 2.2, 3.0)
        p.eye(cx + 5, hy - 1, 2.2, 3.0)
        p.oval(cx - 7, hy + 4, 2.2, 1.4, rgb("#ff8fa8"), ink=False)
        p.oval(cx + 9, hy + 4, 2.2, 1.4, rgb("#ff8fa8"), ink=False)
        smile(cx + 1, hy + 5, 7)
        arm(cx + 10, 42, armA, 10, 6.0, C, C, 3.4)
    elif kind == "rudy":   # a little reindeer with a glowing red nose
        B, L, A = rgb("#9a6236"), rgb("#e8c89a"), rgb("#6e4527")
        legs(B, rgb("#3a2618"), 56, 10, 5.5, 4.4)
        arm(cx - 10, 42, armB, 9, 4.0, B, rgb("#3a2618"), 2.6)
        p.oval(cx - 1, 47 - squash * 2, 11, 11 * sy, B)
        p.oval(cx + 2, 49 - squash * 2, 6, 7 * sy, L, ink=False)
        p.oval(cx - 12, 44, 3, 2.5, L)                       # a fluffy tail
        hy = 28 + squash * 4
        for s_ in (-1, 1):                                   # antlers
            ax = cx + 3 + s_ * 6
            p.line([(ax, hy - 8), (ax + s_ * 4, hy - 17), (ax + s_ * 9, hy - 21)], A, 2.0)
            p.line([(ax + s_ * 4, hy - 15), (ax + s_ * 9, hy - 14)], A, 1.6)
        p.oval(cx - 7, hy - 6, 3, 5, B)                      # ears
        p.oval(cx + 13, hy - 6, 3, 5, B)
        p.oval(cx + 3, hy, 11, 10, B)
        p.oval(cx + 10, hy + 4, 7, 5, L)                     # muzzle
        p.eye(cx + 2, hy - 3, 2.2, 3.0)
        p.eye(cx + 9, hy - 3, 2.0, 2.8)
        smile(cx + 10, hy + 6, 5)
        glow = 5.5 if act else 3.6
        if act:
            p.oval(cx + 17, hy + 2, 8, 8, rgb("#ff9a9a"), ink=False)
        p.oval(cx + 17, hy + 2, glow, glow, rgb("#ff2a2a"))  # the glowing red nose
        p.oval(cx + 16, hy + 1, 1.2, 1.2, rgb("#ffd0d0"), ink=False)
        p.oval(cx + 1, 38, 2.2, 2.2, rgb("#ffcf33"))         # a little jingle bell
        arm(cx + 8, 42, armA, 9, 4.0, B, rgb("#3a2618"), 2.6)
    p.done(name)


def critters():
    for k in ("twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy"):
        hero_critter(k, k + "_idle", 0.12, -0.12, 0.25, -0.25)
        hero_critter(k, k + "_run1", 0.75, -0.6, -0.9, 0.9, mouth="open")
        hero_critter(k, k + "_run2", -0.6, 0.75, 0.9, -0.9, mouth="open")
        hero_critter(k, k + "_jump", 0.5, -0.9, 2.6, -1.2, mouth="open")
        hero_critter(k, k + "_hurt", 0.4, -0.4, 2.8, -2.6, mouth="ow")
        hero_critter(k, k + "_act", 0.6, -0.5, 1.6, -0.4, squash=0.08, mouth="open", act=True)


def rocco_moves():
    """Rocco's Mario-64 moves for the paper look: long jump, dive, belly slide, wall kick and a
    tucked somersault turned 8 ways (the game shows them in order during a flip)."""
    rocco("rocco_long", 1.3, 1.6, 2.9, 2.6, rot=-55, mouth="open")
    rocco("rocco_dive", 1.2, 1.4, 3.0, 2.9, rot=-80, mouth="open")
    rocco("rocco_slide", 1.3, 1.5, 3.0, 2.9, rot=-92, mouth="ow")
    rocco("rocco_kick", 1.5, -0.8, 1.9, -2.2, mouth="open")
    for i in range(8):
        rocco("rocco_tuck%d" % i, 1.4, 1.2, 1.9, 1.7, squash=0.18, rot=-45 * i, mouth="open")


def blocky(name, legA=0.0, legB=0.0, armA=0.0, pick=0.3, squash=0.0, rot=0):
    p = Pen()
    cx, hip = 31, 56
    sy = 1 - squash
    p.limb(cx - 3, 41, cx - 3 - math.sin(armA) * 8, 51, 6, SHIRT)
    for a, col in ((legB, PANTS_D), (legA, PANTS)):
        fx, fy = cx + math.sin(a) * 11, hip + math.cos(a) * 11 * sy
        p.limb(cx, hip - 2, fx, fy, 7.5, col)
        p.rect(fx - 4, fy, fx + 6.5, fy + 5.5, BOOT, r=2)
    # body: square-ish
    p.rect(cx - 10, 36, cx + 10, 57 - squash * 4, SHIRT, r=3)
    p.rect(cx - 10, 51 - squash * 4, cx + 10, 53.5 - squash * 4, rgb("#6a4a2e"), r=0.5, ink=False)   # belt
    p.rect(cx - 10, 53 - squash * 4, cx + 10, 58 - squash * 4, PANTS, r=1.5)
    # head: blocky rounded square
    hy = 24 + squash * 5
    p.rect(cx - 11, hy - 11, cx + 13, hy + 12, BSKIN, r=5)
    p.rect(cx - 11, hy - 4, cx - 4, hy + 6, rgb("#3b2a20"), r=2)         # sideburn/hair
    p.rect(cx + 2, hy + 6.5, cx + 13, hy + 12, rgb("#5a3e2c"), r=3)      # little beard
    p.eye(cx + 6, hy, 2.3, 3.2)
    p.line([(cx + 3, hy - 4.6), (cx + 9, hy - 5.2)], rgb("#3b2a20"), 1.8)  # eyebrow
    p.d.arc(p._b(cx + 5, hy + 2.5, cx + 11, hy + 8), 30, 150, fill=INK, width=int(1.5 * SS))
    # blocky brown hair on top (no hat)
    p.rect(cx - 12, hy - 13, cx + 14, hy - 5, rgb("#3b2a20"), r=3)
    p.rect(cx - 12, hy - 8, cx - 3, hy + 2, rgb("#3b2a20"), r=2)
    # front arm + pickaxe
    hx, hy2 = cx + 5 + math.sin(armA) * 6, 46 - math.cos(armA) * 2
    pickaxe(p, hx, hy2, pick)
    p.limb(cx + 4, 40, hx, hy2, 6, SHIRT)
    p.oval(hx, hy2, 3.6, 3.6, BSKIN)
    p.done(name, rot=rot)


# ---------------------------------------------------------------- Sparky (electric puffball)
SPK, SPK_D = rgb("#ffd83b"), rgb("#e8aa1c")
SPARK = rgb("#54c8ff")


def sparky(name, hop=0.0, feetA=0.0, zap=False, rot=0, stage=0):
    p = Pen()
    cx, cy = 32, 50 - hop
    if stage == 1:
        for i in range(3):   # spiky crest
            x = cx - 6 + i * 6
            p.poly([(x - 4, cy - 13), (x + 1, cy - 25 + abs(i - 1) * 3), (x + 4, cy - 13)], rgb("#f5c518"))
    for a in (-0.5, 0.5):  # antennae
        tx, ty = cx + 4 + math.sin(a) * 12, cy - 22 - math.cos(a) * 6
        p.line([(cx + 3 + a * 5, cy - 14), (tx, ty)], INK, 2.6)
        if stage == 1:
            p.poly([(tx - 2, ty - 6), (tx + 4, ty - 6), (tx, ty), (tx + 4, ty), (tx - 3, ty + 8), (tx - 1, ty + 1), (tx - 5, ty + 1)], SPARK)
        else:
            p.oval(tx, ty, 3.8, 3.8, SPARK)
            p.oval(tx - 1, ty - 1, 1.2, 1.2, rgb("#ffffff"), ink=False)
    for a in (feetA, -feetA):
        p.oval(cx - 2 + a * 6, cy + 15, 4.6, 3, rgb("#ff9a3c"))
    if stage == 1:
        p.oval(cx - 21, cy + 2, 7, 6, rgb("#f5c518"))
        p.oval(cx - 25, cy + 1, 3.2, 3.2, SPARK)
        p.oval(cx, cy, 17, 16, rgb("#f5c518"))
    else:
        p.poly([(cx - 17, cy), (cx - 24, cy - 6), (cx - 21, cy + 1), (cx - 27, cy + 2), (cx - 17, cy + 6)], SPK_D)  # zig tail
        p.oval(cx, cy, 17, 16, SPK)
    p.oval(cx + 3, cy + 6, 9, 7, rgb("#fff1a8"), ink=False)
    # blue zigzag belly stripe
    p.line([(cx - 6, cy + 5), (cx - 2, cy + 1), (cx + 2, cy + 6), (cx + 6, cy + 1), (cx + 10, cy + 5)], SPARK, 2.4)
    p.eye(cx + 5, cy - 5, 3.0, 4.0)
    p.eye(cx + 13, cy - 5, 2.4, 3.6)
    p.d.arc(p._b(cx + 6, cy - 1, cx + 13, cy + 4), 20, 160, fill=INK, width=int(1.5 * SS))
    if zap:
        for i in range(6):
            a = i * math.pi / 3
            x0, y0 = cx + math.cos(a) * 20, cy + math.sin(a) * 20
            p.line([(x0, y0), (x0 + math.cos(a + .5) * 6, y0 + math.sin(a + .5) * 6),
                    (x0 + math.cos(a) * 10, y0 + math.sin(a) * 10)], SPARK, 2.2)
    p.done(name, rot=rot)


# ---------------------------------------------------------------- partner creatures (our own designs)
CRIT = {
    "water": {"body": "#8fd3ff", "dark": "#5aa9df", "belly": "#e6f6ff", "shell": ["#2fb5a8", "#1f8f9c", "#1d5f8a"]},
    "grass": {"body": "#8fdc6a", "dark": "#5cb04a", "belly": "#e6f5b0"},
    "fire":  {"body": "#ff8a4a", "dark": "#e0602e", "belly": "#ffd9a0"},
}
STAGE_BODY = [["#8fd3ff", "#5fb8f5", "#3d7fd9"], ["#8fdc6a", "#5cc05a", "#3a9d5d"], ["#ff8a4a", "#e85a3a", "#b83a3a"]]


def flame(p, x, y, h, w=None):
    w = w or h * 0.55
    p.poly([(x - w, y), (x - w * 0.7, y - h * 0.55), (x - w * 0.15, y - h * 0.35), (x, y - h),
            (x + w * 0.25, y - h * 0.45), (x + w * 0.75, y - h * 0.6), (x + w, y)], rgb("#ffb02e"))
    p.poly([(x - w * 0.45, y), (x, y - h * 0.55), (x + w * 0.45, y)], rgb("#ffe36a"), ink=False)


def leaf(p, x, y, length, ang, col="#4fb35a"):
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    tip = (x + dx * length, y + dy * length)
    mid = (x + dx * length * 0.5, y + dy * length * 0.5)
    p.poly([(x, y), (mid[0] + nx * length * 0.28, mid[1] + ny * length * 0.28), tip,
            (mid[0] - nx * length * 0.28, mid[1] - ny * length * 0.28)], rgb(col))
    p.line([(x, y), tip], rgb("#2f7a3a"), 1.0)


def critter(name, line, stage, pose="idle"):
    """A four-legged partner seen from the side, facing right."""
    p = Pen(84, 80)
    li = ["water", "grass", "fire"].index(line)
    BODY = rgb(STAGE_BODY[li][stage])
    DARK = rgb(CRIT[line]["dark"])
    BELLY = rgb(CRIT[line]["belly"])
    hop = {"jump": 6, "run1": 2, "run2": 0, "act": 1}.get(pose, 0)
    bx, by = 38, 55 - hop          # body centre
    hx, hy = 58, 42 - hop          # head centre
    if pose == "act":
        hx += 3
    # tail
    if line == "fire":
        p.poly([(bx - 14, by - 2), (bx - 26, by - 12 - stage * 2), (bx - 24, by - 8), (bx - 13, by + 4)], BODY)
        if stage >= 1:
            flame(p, bx - 26, by - 10 - stage * 2, 8 + stage * 3)
    elif line == "grass":
        p.poly([(bx - 14, by - 3), (bx - 25, by + 2), (bx - 13, by + 6)], BODY)
    else:
        p.poly([(bx - 15, by + 1), (bx - 21, by + 4), (bx - 14, by + 6)], BODY)
    # legs: far pair first (darker), near pair last
    sw = {"run1": 4, "run2": -4, "jump": 5}.get(pose, 0)
    for (lx, near) in ((bx - 9, False), (bx + 9, False), (bx - 6, True), (bx + 12, True)):
        dx = (sw if (lx < bx) == near else -sw)
        col = BODY if near else DARK
        p.rect(lx - 4 + dx * 0.5, by + 4, lx + 4 + dx, by + 15 - (3 if pose == "jump" and near else 0), col, r=3.5)
    # body
    p.oval(bx, by, 17 + stage, 12 + stage * 0.6, BODY)
    p.oval(bx + 3, by + 5, 11, 5.5, BELLY, ink=False)
    # back features
    if line == "water":
        SH = rgb(CRIT["water"]["shell"][stage])
        p.d.chord(p._b(bx - 18 - stage, by - 16 - stage, bx + 16 + stage, by + 8), 180, 360, fill=SH, outline=INK, width=int(LW * SS))
        for k in range(3):
            p.oval(bx - 9 + k * 9, by - 7 - (2 if k == 1 else 0), 3.4, 2.6, rgb("#7fe0d0"), ink=False)
        if stage == 2:   # two blowholes that spray
            for k in (-6, 6):
                p.rect(bx + k - 2.5, by - 22, bx + k + 2.5, by - 13, rgb("#9aa6b2"), r=1)
                for j in range(3):
                    p.oval(bx + k + (j - 1) * 2.5, by - 26 - j * 2, 2.2, 2.2, rgb("#7fd0ff"), ink=False)
    elif line == "grass":
        n = [0, 3, 5][stage]
        for k in range(n):
            leaf(p, bx - 10 + k * 5, by - 9 - (k % 2), 8 + stage * 2, -math.pi / 2 - 0.4 + k * 0.15)
        for (sx, sy) in ((bx - 6, by - 2), (bx + 4, by - 4), (bx - 1, by + 1)):
            p.oval(sx, sy, 1.8, 1.4, DARK, ink=False)
    elif line == "fire" and stage >= 1:
        for k in range(1 + stage * 2):
            flame(p, bx - 9 + k * (14 / max(1, stage * 2)), by - 10, 6 + stage * 2)
        if stage == 2:   # gliding fins on the side
            p.poly([(bx - 4, by - 2), (bx - 16, by - 14), (bx + 4, by - 6)], rgb("#ff9a3c"))
    # head
    p.oval(hx, hy, 11 + stage * 0.5, 10 + stage * 0.4, BODY)
    p.oval(hx + 6, hy + 4, 5.5, 4, BELLY, ink=False)
    # crest on the head
    if line == "water":
        if stage == 0:
            p.poly([(hx - 1, hy - 9), (hx + 1, hy - 18), (hx + 4, hy - 9)], rgb("#5ac8ff"))
            p.oval(hx + 1.5, hy - 9, 3, 2.4, rgb("#5ac8ff"))
        elif stage == 1:
            p.poly([(hx - 7, hy - 7), (hx - 4, hy - 16), (hx + 2, hy - 17), (hx - 1, hy - 13), (hx + 4, hy - 9)], rgb("#e6f6ff"))
    elif line == "grass":
        if stage == 0:
            p.line([(hx - 1, hy - 9), (hx, hy - 14)], rgb("#2f7a3a"), 1.4)
            leaf(p, hx, hy - 14, 9, -math.pi / 2 + 0.6)
        elif stage == 1:
            leaf(p, hx - 1, hy - 9, 10, -math.pi / 2 - 0.5)
            leaf(p, hx + 1, hy - 9, 10, -math.pi / 2 + 0.5)
            p.oval(hx, hy - 12, 2.6, 3.2, rgb("#ff8fc0"))
        else:
            for k in range(5):
                a = -math.pi / 2 + (k - 2) * 0.55
                p.oval(hx + math.cos(a) * 7, hy - 12 + math.sin(a) * 6, 4.2, 4.2, rgb("#ff7fb5"))
            p.oval(hx, hy - 12, 3.4, 3.4, rgb("#ffd23a"))
    elif line == "fire":
        if stage < 2:
            for k in range(3):
                flame(p, hx - 5 + k * 4, hy - 7, 6 + stage * 3 + (2 if k == 1 else 0))
        else:
            for k in range(7):
                a = math.pi * (0.75 + k * 0.25)
                flame(p, hx + math.cos(a) * 9, hy + math.sin(a) * 9 + 3, 9)
            p.oval(hx, hy, 11.5, 10.4, BODY)
            p.oval(hx + 6, hy + 4, 5.5, 4, BELLY, ink=False)
    # face
    p.eye(hx + 5, hy - 2, 3.0, 3.8, 0.9)
    if pose == "act":
        p.oval(hx + 9, hy + 5, 3, 2.6, rgb("#7a1f2b"))
        if line == "water":
            for j in range(4):
                p.oval(hx + 15 + j * 4, hy + 4 - j * 0.5, 2.4, 2.0, rgb("#7fd0ff"), ink=False)
        elif line == "fire":
            flame(p, hx + 16, hy + 8, 9, 4)
        else:
            p.line([(hx + 10, hy + 5), (hx + 16, hy - 2), (hx + 23, hy + 4), (hx + 30, hy - 3)], rgb("#3a9d3a"), 2.2)
    else:
        p.d.arc(p._b(hx + 5, hy + 2, hx + 11, hy + 7), 20, 160, fill=INK, width=int(1.5 * SS))
    p.done(name)


def partners():
    for line in ("water", "grass", "fire"):
        for st in range(3):
            for pose in ("idle", "run1", "run2", "jump", "act"):
                critter("mon_%s%d_%s" % (line, st, pose), line, st, pose)
    sparky("mon_spark1_idle", 0, 0.3, stage=1)
    sparky("mon_spark1_run1", 3, 0.7, stage=1)
    sparky("mon_spark1_run2", 0, -0.7, stage=1)
    sparky("mon_spark1_jump", 8, 0.4, stage=1)
    sparky("mon_spark1_act", 2, 0.3, zap=True, stage=1)


# ---------------------------------------------------------------- the newer partner lines
BEAST = {   # body colour per stage, belly, accent (same as toys.gd BEAST)
    "rock": (("#b59a74", "#9a7b5a", "#7d6248"), "#e8d8b8", "#6b5a48"),
    "ghost": (("#e8e4ff", "#c8b8f5", "#a890f0"), "#ffffff", "#5a3f9e"),
    "bird": (("#8cc8f0", "#5ab0e8", "#3a7fc8"), "#fff4d6", "#ffb02e"),
    "mind": (("#f7b0d8", "#e88ac4", "#c45fa8"), "#fff0f8", "#7a3fd0"),
    "ice": (("#d6f2fc", "#a8e2f4", "#7fc8e8"), "#ffffff", "#4aa8d8"),
    "bug": (("#a6d65c", "#7cb342", "#4f8a2a"), "#e6f5b0", "#3a3a48"),
    "dragon": (("#8a9cf0", "#5a6fd6", "#3a48b0"), "#ffe0a0", "#ffcf33"),
    "fairy": (("#ffd0e8", "#ffaad6", "#ff8fc8"), "#ffffff", "#ffd23a"),
}
NEW_LINES = ["rock", "ghost", "bird", "mind", "ice", "bug", "dragon", "fairy"]


def _darker(c, k=40):
    return tuple(max(0, v - k) for v in c[:3]) + (255,)


def beast(name, line, stage, pose="idle"):
    """One of the newer partners seen from the side, facing right (like critter())."""
    p = Pen(84, 80)
    cols, belly, acc = BEAST[line]
    BODY, BELLY, ACC = rgb(cols[stage]), rgb(belly), rgb(acc)
    DARK = _darker(BODY)
    hop = {"jump": 6, "run1": 2, "run2": 0, "act": 1}.get(pose, 0)
    if line == "ghost":
        hop += 6 + (2 if pose == "run1" else 0)
    bx, by = 38, 55 - hop
    hx, hy = 58, 42 - hop
    if pose == "act":
        hx += 3
    sw = {"run1": 4, "run2": -4, "jump": 5}.get(pose, 0)
    g = stage   # grows with each stage
    # --- behind the body: tails and far wings
    if line == "rock":
        p.poly([(bx - 15, by + 2), (bx - 26, by + 8), (bx - 14, by + 7)], ACC)
    elif line == "bird":
        for k in range(3):
            p.poly([(bx - 14, by - 2 + k * 2), (bx - 28 - g * 2, by - 8 + k * 5), (bx - 24, by + 2 + k * 3)], [BODY, ACC, BODY][k])
    elif line == "mind":
        for k in range(stage + 1):
            a = -0.9 + k * 0.45
            tx, ty = bx - 22 + k * 2, by - 14 + k * 5
            p.oval(tx, ty, 9, 6, BODY)
            p.oval(tx - 6, ty - 3, 4, 3.4, BELLY, ink=False)
    elif line == "ice":
        p.poly([(bx - 18, by + 3), (bx - 30, by - 3), (bx - 29, by + 9)], BODY)
    elif line == "dragon":
        p.poly([(bx - 14, by - 2), (bx - 30, by - 14 - g * 2), (bx - 26, by - 9), (bx - 13, by + 5)], BODY)
        p.poly([(bx - 30, by - 14 - g * 2), (bx - 36, by - 18 - g * 2), (bx - 31, by - 9 - g * 2)], ACC)
    elif line == "fairy":
        p.oval(bx - 16, by - 2, 5, 5, rgb("#ffffff"))
    elif line == "ghost" and stage >= 1:
        p.poly([(bx - 10, by + 8), (bx - 24, by + 14), (bx - 30, by + 6), (bx - 22, by + 10), (bx - 12, by)], BODY)
        if stage == 2:
            flame(p, bx - 28, by + 4, 8)
    elif line == "bug":
        pass
    # far wing
    wing = line == "bird" or (line == "dragon" and stage >= 1) or (line in ("fairy", "bug") and stage == 2)
    flap = {"jump": -8, "run1": -3, "run2": 3}.get(pose, 0)
    WING = {"fairy": rgb("#ffffff"), "bug": rgb("#cfe8ff"), "dragon": ACC if stage == 2 else rgb("#b8c4ff")}.get(line, DARK)
    if wing:
        ws = 14 + g * 3
        p.poly([(bx - 2, by - 8), (bx - 14, by - 18 - ws * 0.6 + flap), (bx + 8, by - 10)], _darker(WING, 25))
    # --- legs: far pair first (darker), near pair last
    if line == "bird":
        for (lx, near) in ((bx - 2, False), (bx + 4, True)):
            dx = sw * (1 if near else -1) * 0.5
            col = ACC if near else _darker(ACC)
            p.line([(lx, by + 6), (lx + dx, by + 16)], col, 2.2)
            p.line([(lx + dx - 2, by + 16), (lx + dx + 5, by + 16)], col, 2.2)
    elif line == "ice":
        for (lx, near) in ((bx + 8, False), (bx + 12, True), (bx - 10, True)):
            col = BODY if near else DARK
            p.oval(lx + (sw * 0.4 if near else 0), by + 9, 6, 3, col)
    elif line != "ghost":
        LEG = ACC if line == "bug" else BODY
        for (lx, near) in ((bx - 9, False), (bx + 9, False), (bx - 6, True), (bx + 12, True)):
            dx = (sw if (lx < bx) == near else -sw)
            col = LEG if near else _darker(LEG)
            p.rect(lx - 4 + dx * 0.5, by + 4, lx + 4 + dx, by + 15 - (3 if pose == "jump" and near else 0), col, r=3.5)
    # --- body
    if line == "ghost":
        pts = [(bx - 15, by - 10), (bx - 15, by + 8)]
        for k in range(5):
            x = bx - 15 + k * 7.5
            pts.append((x + 3.7, by + 14 - (k % 2) * 2))
            pts.append((x + 7.5, by + 8))
        pts += [(bx + 15, by - 10)]
        p.poly(pts, BODY)
        p.oval(bx, by - 10, 15, 12, BODY)
        p.rect(bx - 13, by - 10, bx + 13, by + 7, BODY, r=0, ink=False)
        p.oval(bx + 13, by - 2, 4, 5, BODY)   # little arm
        if stage == 2:
            for k in (-7, 5):
                p.poly([(bx + k - 4, by - 18), (bx + k, by - 30), (bx + k + 4, by - 18)], ACC)
    elif line == "ice":
        p.oval(bx, by + 1, 21 + g, 10 + g * 0.6, BODY)
        p.oval(bx + 4, by + 5, 14, 4.5, BELLY, ink=False)
        if stage == 2:
            for k in range(4):
                p.poly([(bx - 9 + k * 6, by - 8), (bx - 6 + k * 6, by - 19), (bx - 3 + k * 6, by - 8)], rgb("#bff4ff"))
    elif line == "bug":
        p.oval(bx, by, 17 + g, 11 + g * 0.6, ACC)
        p.d.chord(p._b(bx - 18 - g, by - 14 - g, bx + 17 + g, by + 8), 180, 360, fill=BODY, outline=INK, width=int(LW * SS))
        p.line([(bx - 1, by - 13 - g), (bx - 1, by - 3)], _darker(BODY, 60), 1.4)
        for (sx, sy) in ((bx - 9, by - 7), (bx + 7, by - 8)):
            p.oval(sx, sy, 2.6, 2, BELLY, ink=False)
    elif line == "bird":
        p.oval(bx + 2, by - 2, 14 + g, 12 + g * 0.6, BODY)
        p.oval(bx + 6, by + 2, 9, 7, BELLY, ink=False)
    else:
        p.oval(bx, by, 17 + g, 12 + g * 0.6, BODY)
        p.oval(bx + 3, by + 5, 11, 5.5, BELLY, ink=False)
    # back features
    if line == "rock":
        for k in range(3):
            p.d.chord(p._b(bx - 17 + k * 10, by - 14 - g, bx - 3 + k * 10, by + 6), 180, 360, fill=ACC, outline=INK, width=int(LW * SS))
        if stage >= 1:
            for k in range(1 + stage * 2):
                x = bx - 12 + k * (22 / (stage * 2))
                p.poly([(x - 2.5, by - 12 - g), (x, by - 19 - g * 2), (x + 2.5, by - 12 - g)], BELLY)
    elif line == "dragon":
        for k in range(2 + stage):
            x = bx - 10 + k * (20 / (1 + stage))
            p.poly([(x - 3, by - 10), (x, by - 16 - g), (x + 3, by - 10)], ACC)
    elif line == "mind" and stage >= 1:
        for k in range(4):
            p.oval(bx + 12 + k * 2.5, by - 6 + k * 3, 3.6, 3.6, BELLY)
    elif line == "fairy" and stage >= 1:
        p.oval(bx + 9, by - 9, 4, 3, rgb("#ff4f8a"))
        p.oval(bx + 15, by - 9, 4, 3, rgb("#ff4f8a"))
        p.oval(bx + 12, by - 9, 2, 2, rgb("#ff4f8a"))
    # near wing
    if wing:
        ws = 14 + g * 3
        p.poly([(bx + 2, by - 6), (bx - 10, by - 16 - ws * 0.6 + flap), (bx - 18, by - 10 - ws * 0.3 + flap * 0.5), (bx + 10, by - 4)], WING)
    # --- head
    if line == "ghost":
        hx, hy = bx + 4, by - 12
    elif line == "ice":
        hx, hy = bx + 21, by - 6
    elif line == "bird":
        hx, hy = bx + 16, by - 15
    if line == "fairy":   # ears behind the head
        el = 16 + g * 3
        p.oval(hx - 6, hy - 8 - el * 0.5, 4, el * 0.55, BODY)
        p.oval(hx + 1, hy - 9 - el * 0.5, 4.2, el * 0.58, BODY)
        p.oval(hx + 1, hy - 9 - el * 0.5, 2, el * 0.4, rgb("#ff8fc8"), ink=False)
    if line == "mind":
        es = 8 + g * 1.5
        p.poly([(hx - 8, hy - 6), (hx - 6, hy - 9 - es * 1.4), (hx + 1, hy - 8)], BODY)
        p.poly([(hx - 1, hy - 7), (hx + 3, hy - 10 - es * 1.4), (hx + 8, hy - 7)], BODY)
        p.poly([(hx + 1, hy - 8), (hx + 3, hy - 6 - es), (hx + 6, hy - 8)], BELLY, ink=False)
    if line == "dragon":
        for k in (-4, 2):
            p.poly([(hx + k - 2, hy - 8), (hx + k - 6, hy - 16 - g * 2), (hx + k + 2, hy - 8)], rgb("#fff2d0"))
    if line != "ghost":
        r = 9.5 if line == "bird" else 11 + stage * 0.5
        p.oval(hx, hy, r, r - 1, BODY)
        if line in ("rock", "mind", "dragon", "fairy", "ice"):
            p.oval(hx + 6, hy + 4, 5.5, 4, BELLY, ink=False)
    # head features
    if line == "rock":
        p.oval(hx + 11, hy + 2, 3.5, 3, ACC)
        if stage >= 1:
            p.d.chord(p._b(hx - 11, hy - 12, hx + 7, hy + 2), 180, 360, fill=ACC, outline=INK, width=int(LW * SS))
        if stage == 2:
            p.poly([(hx + 9, hy - 1), (hx + 19, hy - 9), (hx + 13, hy + 2)], BELLY)
    elif line == "ghost":
        if stage >= 1:
            for k in range(3):
                p.poly([(hx - 9 + k * 6, hy - 8), (hx - 7 + k * 6, hy - 17 - (k == 1) * 3), (hx - 4 + k * 6, hy - 8)], BODY)
    elif line == "bird":
        p.poly([(hx + 7, hy - 2), (hx + 16, hy + 1), (hx + 7, hy + 4)], ACC)
        for k in range(1 + stage):
            p.poly([(hx - 3 - k * 3, hy - 7), (hx - 9 - k * 4, hy - 16 - k * 2), (hx - k * 3, hy - 8)], [ACC, rgb("#e8413b"), rgb("#ffd23a")][k % 3])
    elif line == "mind":
        p.oval(hx + 4, hy - 6, 2.2, 2.6, ACC)
    elif line == "ice":
        for k in range(2):
            p.line([(hx + 9, hy + 3 + k * 2), (hx + 17, hy + 1 + k * 4)], rgb("#9aa6b2"), 1.0)
        if stage >= 1:
            p.poly([(hx + 5, hy + 6), (hx + 7, hy + 14), (hx + 9, hy + 6)], rgb("#ffffff"))
        if stage == 2:
            for k in range(3):
                p.poly([(hx - 7 + k * 5, hy - 8), (hx - 5 + k * 5, hy - 17), (hx - 2 + k * 5, hy - 8)], rgb("#bff4ff"))
    elif line == "bug":
        p.line([(hx + 2, hy - 8), (hx + 8, hy - 18)], ACC, 1.4)
        p.oval(hx + 8, hy - 18, 1.8, 1.8, ACC)
        if stage >= 1:
            hl = 8 + stage * 5
            p.poly([(hx + 4, hy - 6), (hx + 12 + hl * 0.4, hy - 8 - hl), (hx + 10, hy - 2)], ACC)
    elif line == "dragon":
        p.oval(hx + 9, hy + 3, 5, 4, BODY)
    elif line == "fairy" and stage == 2:
        p.star(hx + 2, hy - 7, 3.4, ACC)
    # face
    ex, ey = (hx + 6, hy - 3) if line == "ghost" else (hx + 5, hy - 2)
    p.eye(ex, ey, 3.0, 3.8, 0.9)
    if line == "ghost":
        p.eye(ex - 8, ey, 2.6, 3.4, 0.9)
    if pose == "act":
        p.oval(hx + 9, hy + 5, 3, 2.6, rgb("#7a1f2b"))
        fx_ = hx + 17
        if line == "rock":
            p.oval(fx_ + 4, hy + 4, 5, 4.5, rgb("#8a7a6a"))
        elif line == "ghost":
            p.oval(fx_ + 4, hy + 3, 5, 5, rgb("#5a3f9e"))
            p.oval(fx_ + 3, hy + 2, 2, 2, rgb("#b98cff"), ink=False)
        elif line == "bird":
            for j in range(3):
                p.d.arc(p._b(fx_ - 2 + j * 4, hy - 4, fx_ + 6 + j * 4, hy + 10), 300, 60, fill=rgb("#ffffff"), width=int(1.8 * SS))
        elif line == "mind":
            p.oval(fx_ + 4, hy + 2, 5, 5, rgb("#e05fb0"))
            p.oval(fx_ + 3, hy + 1, 2, 2, rgb("#ffffff"), ink=False)
        elif line == "ice":
            p.line([(hx + 10, hy + 5), (fx_ + 12, hy + 5)], rgb("#7fd8f0"), 3.2)
            p.line([(hx + 10, hy + 5), (fx_ + 12, hy + 5)], rgb("#ffffff"), 1.2)
        elif line == "bug":
            p.line([(hx + 10, hy + 5), (fx_ + 4, hy + 1), (fx_ + 12, hy + 6)], rgb("#f4f4f4"), 1.6)
        elif line == "dragon":
            flame(p, fx_, hy + 8, 9, 4)
        elif line == "fairy":
            p.star(fx_ + 3, hy + 2, 4.5, rgb("#ff8fc8"))
    else:
        p.d.arc(p._b(hx + 5, hy + 2, hx + 11, hy + 7), 20, 160, fill=INK, width=int(1.5 * SS))
    p.done(name)


def new_partners():
    for line in NEW_LINES:
        for st in range(3):
            for pose in ("idle", "run1", "run2", "jump", "act"):
                beast("mon_%s%d_%s" % (line, st, pose), line, st, pose)


# ---------------------------------------------------------------- foes
def grumbler(name, step=0.0, squished=False):
    """A grumpy purple rock-blob with one horn."""
    p = Pen()
    cx, cy = 32, 54
    if squished:
        p.oval(cx, 70, 20, 6, rgb("#8a5bc4"))
        p.line([(cx - 6, 68), (cx - 2, 70)], INK, 2)
        p.line([(cx + 6, 68), (cx + 2, 70)], INK, 2)
        p.done(name)
        return
    for s in (-1, 1):
        p.oval(cx + s * 9 + step * s * 3, 72, 6, 4, rgb("#4a2f66"))
    p.poly([(cx - 3, cy - 18), (cx + 2, cy - 31), (cx + 6, cy - 17)], rgb("#f2e7d0"))
    p.oval(cx, cy, 19, 18, rgb("#8a5bc4"))
    p.oval(cx - 6, cy - 7, 5, 3.5, rgb("#a77ddb"), ink=False)
    p.eye(cx + 3, cy - 3, 3, 4, 0.9)
    p.eye(cx + 12, cy - 3, 2.6, 3.6, 0.9)
    p.line([(cx - 1, cy - 10), (cx + 7, cy - 7)], INK, 2.4)
    p.line([(cx + 9, cy - 7), (cx + 16, cy - 10)], INK, 2.4)
    p.d.arc(p._b(cx + 2, cy + 5, cx + 14, cy + 13), 200, 340, fill=INK, width=int(1.8 * SS))
    p.poly([(cx + 4, cy + 7), (cx + 6, cy + 11), (cx + 8, cy + 7)], rgb("#ffffff"), ink=False)
    p.done(name)


def skelly(name, step=0.0, aim=False):
    p = Pen()
    cx = 30
    BONE = rgb("#f1eee4")
    for a in (step, -step):
        p.limb(cx, 52, cx + math.sin(a) * 9, 70, 3.6, BONE)
        p.oval(cx + math.sin(a) * 9 + 2, 72, 4, 2.6, BONE)
    p.rect(cx - 6, 34, cx + 6, 52, BONE, r=3)
    for y in (39, 43, 47):
        p.line([(cx - 4, y), (cx + 4, y)], rgb("#b9b2a2"), 1.6)
    p.oval(cx + 1, 23, 12, 11, BONE)
    p.oval(cx + 5, 22, 3.2, 3.8, INK, ink=False)
    p.oval(cx - 2, 22, 2.6, 3.4, INK, ink=False)
    p.oval(cx + 5, 21, 1, 1, rgb("#ff5a4a"), ink=False)
    for i in range(4):
        p.line([(cx - 2 + i * 3, 30), (cx - 2 + i * 3, 32.5)], INK, 1.2)
    # bow
    bx = cx + (14 if aim else 11)
    p.d.arc(p._b(bx - 10, 28, bx + 6, 58), 270, 90, fill=rgb("#8a5a2b"), width=int(3 * SS))
    p.line([(bx - 2, 29), (bx - (8 if aim else 2), 43), (bx - 2, 57)], rgb("#d8d8d8"), 1.0)
    p.limb(cx + 3, 38, bx - 1, 43, 3.2, BONE)
    if aim:
        p.line([(bx - 8, 43), (bx + 14, 43)], rgb("#7a4a22"), 1.8)
        p.poly([(bx + 14, 40.5), (bx + 19, 43), (bx + 14, 45.5)], rgb("#b8c4cf"))
    p.done(name)


def penguin(name, step=0.0, slide=False, flat=False):
    """A round penguin. It belly-slides at you!"""
    p = Pen()
    BLK, WHT, ORG = rgb("#2b3550"), rgb("#f4f8ff"), rgb("#ff9a2a")
    if flat:
        p.oval(32, 70, 20, 6, BLK)
        p.done(name)
        return
    if slide:   # lying on its belly, flippers back
        p.oval(32, 62, 24, 11, BLK)
        p.oval(36, 66, 18, 6, WHT, ink=False)
        p.oval(52, 58, 9, 8, BLK)
        p.poly([(60, 58), (68, 60), (60, 62)], ORG)
        p.eye(55, 55, 2.0, 2.6, 0.8)
        p.poly([(10, 58), (2, 52), (12, 62)], BLK)
        p.done(name)
        return
    for s_ in (-1, 1):
        p.oval(32 + s_ * 7 + step * s_ * 2, 74, 6, 3, ORG)
    p.oval(32, 54, 16, 19, BLK)
    p.oval(34, 58, 11, 14, WHT, ink=False)
    for s_ in (-1, 1):
        p.oval(32 + s_ * 16, 54 + step * s_ * 2, 4, 10, BLK)
    p.oval(32, 36, 12, 11, BLK)
    p.oval(35, 38, 7, 6, WHT, ink=False)
    p.eye(31, 35, 2.4, 3.2, 0.8)
    p.eye(39, 35, 2.2, 3.0, 0.8)
    p.poly([(36, 41), (46, 43), (36, 45)], ORG)
    p.oval(32, 26, 9, 3.5, rgb("#e8413b"))   # a red winter hat
    p.oval(32, 21, 3.5, 3.5, WHT)
    p.done(name)


def scorpion(name, step=0.0, strike=False, flat=False):
    """A sandy scorpion with a curled tail."""
    p = Pen()
    BODY, DARK = rgb("#d88a3a"), rgb("#a8602a")
    if flat:
        p.oval(32, 70, 22, 5, BODY)
        p.done(name)
        return
    cy = 64
    for i in range(3):   # legs
        for s_ in (-1, 1):
            x = 24 + i * 7
            p.line([(x, cy), (x + s_ * 3 + step * 2, cy + 8)], DARK, 2.2)
    # tail: up over the back; straight forward when it strikes
    pts = [(14, cy - 2), (8, cy - 12), (10, cy - 24), (20, cy - 30)] if not strike else [(14, cy - 2), (10, cy - 14), (22, cy - 26), (36, cy - 28)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        p.line([(x0, y0), (x1, y1)], BODY, 6)
    tx, ty = pts[-1]
    p.poly([(tx - 2, ty - 4), (tx + 8, ty), (tx - 2, ty + 4)], rgb("#5a2a14"))
    p.oval(32, cy, 16, 8, BODY)
    for i in range(3):
        p.line([(22 + i * 8, cy - 7), (24 + i * 8, cy + 7)], DARK, 1.4)
    # claws
    for s_ in (-1, 1):
        cx_ = 50 + (4 if strike else 0)
        p.oval(cx_, cy + s_ * 4, 6, 3.5, BODY)
        p.poly([(cx_ + 5, cy + s_ * 4 - 3), (cx_ + 11, cy + s_ * 4), (cx_ + 5, cy + s_ * 4 + 1)], DARK)
    p.eye(42, cy - 6, 2.2, 2.8, 0.8)
    p.eye(47, cy - 6, 2.0, 2.6, 0.8)
    p.done(name)


def krag_jr(name, bob=0.0, hurt=False, angry=False):
    """Krag Jr.: a little green dragon kid riding a hover-pot with a propeller."""
    p = Pen(80, 90)
    cx, cy = 40, 50 + bob
    DR = rgb("#59c25a") if not hurt else rgb("#ffffff")
    # dragon kid
    p.oval(cx + 3, cy - 18, 13, 12, DR)
    for i in range(4):
        x = cx - 6 + i * 5
        p.poly([(x - 3, cy - 28 + i * 0.5), (x, cy - 38 + abs(i - 1.5) * 2), (x + 3, cy - 28)], rgb("#ff8c2a"))
    p.oval(cx + 13, cy - 14, 6, 4.5, rgb("#8be08a"))
    p.oval(cx + 16, cy - 15, 1, 1, INK, ink=False)
    if angry:
        p.line([(cx + 2, cy - 25), (cx + 10, cy - 21)], INK, 2.4)
    p.eye(cx + 6, cy - 19, 2.8, 3.8, 1.0)
    p.d.arc(p._b(cx + 8, cy - 14, cx + 18, cy - 7), 10, 120, fill=INK, width=int(1.8 * SS))
    p.poly([(cx + 11, cy - 11), (cx + 12.5, cy - 8), (cx + 14, cy - 11)], rgb("#ffffff"), ink=False)
    p.limb(cx - 6, cy - 10, cx - 12, cy - 4, 4.5, DR)
    # hover pot
    p.d.chord(p._b(cx - 24, cy - 22, cx + 24, cy + 20), 0, 180, fill=rgb("#8a5bc4"), outline=INK, width=int(LW * SS))
    p.rect(cx - 24, cy - 4, cx + 24, cy + 1.5, rgb("#ffcf33"), r=1.5)
    for s in (-1, 1):
        p.oval(cx + s * 12, cy + 8, 3, 3, rgb("#ffcf33"))
    p.rect(cx - 2, cy + 18, cx + 2, cy + 25, rgb("#7c8794"), r=1)
    p.oval(cx - 9, cy + 26, 9, 2.6, rgb("#c9d3dc"))
    p.oval(cx + 9, cy + 26, 9, 2.6, rgb("#c9d3dc"))
    p.done(name)


# ---------------------------------------------------------------- items & scenery
def coin():
    p = Pen(40, 40)
    p.oval(20, 20, 14, 16, GOLD)
    p.oval(20, 20, 9, 11, rgb("#ffe27a"), ink=False)
    p.star(20, 20, 6.5, rgb("#ffcf33"))
    p.done("coin", border=2)


def heart(name="heart", col="#ff4f6d"):
    p = Pen(40, 40)
    p.poly([(20, 33), (6, 19), (6, 12), (12, 7), (20, 12), (28, 7), (34, 12), (34, 19)], rgb(col))
    p.oval(12, 13, 3, 2, rgb("#ffffff", 200), ink=False)
    p.done(name, border=2)


def spark_shot():
    p = Pen(40, 40)
    p.oval(20, 20, 9, 9, SPARK)
    p.oval(20, 20, 4.5, 4.5, rgb("#ffffff"), ink=False)
    for i in range(5):
        a = i * math.tau / 5
        p.line([(20 + math.cos(a) * 10, 20 + math.sin(a) * 10), (20 + math.cos(a + .4) * 16, 20 + math.sin(a + .4) * 16)], SPARK, 2.2)
    p.done("spark", border=1.5)


def shot_water():
    p = Pen(40, 40)
    p.poly([(20, 4), (30, 22), (20, 34), (10, 22)], rgb("#5ab4ff"))
    p.oval(20, 24, 10, 10, rgb("#5ab4ff"))
    p.oval(16, 20, 3, 4, rgb("#ffffff"), ink=False)
    p.done("shot_water", border=1.5)


def shot_boomer():
    """A BOOMERANG FLOWER boomerang."""
    p = Pen(40, 40)
    p.limb(8, 28, 20, 12, 4.5, rgb("#3fbf5f"))
    p.limb(20, 12, 32, 28, 4.5, rgb("#3fbf5f"))
    p.oval(8, 28, 4, 4, rgb("#ffe36a"))
    p.oval(32, 28, 4, 4, rgb("#ffe36a"))
    p.done("shot_boomer", border=1.5)


def shot_snow():
    """SNOWY's snowball."""
    p = Pen(40, 40)
    p.oval(20, 21, 12, 12, rgb("#f4faff"))
    p.oval(23, 25, 6, 5, rgb("#d4e6f6"), ink=False)
    p.oval(15, 16, 3, 3.6, rgb("#ffffff"), ink=False)
    p.done("shot_snow", border=1.5)


def shot_gold():
    """A GOLD FLOWER ball."""
    p = Pen(40, 40)
    p.oval(20, 21, 12, 12, rgb("#ffc21a"))
    p.oval(20, 21, 7.5, 7.5, rgb("#ffe36a"), ink=False)
    p.oval(15, 16, 3, 3.6, rgb("#fffbe0"), ink=False)
    p.done("shot_gold", border=1.5)


def shot_fire():
    p = Pen(40, 40)
    p.oval(20, 22, 12, 12, rgb("#ff7a2a"))
    p.oval(20, 22, 7, 7, rgb("#ffd23a"), ink=False)
    for a in (-0.6, 0.0, 0.6):
        p.poly([(20 + a * 14 - 4, 14), (20 + a * 18, 3), (20 + a * 14 + 4, 14)], rgb("#ff9a2a"))
    p.done("shot_fire", border=1.5)



def new_shots():
    """Shots of the newer partners: rock, shadow ball, psy orb, ice shard, sparkle."""
    p = Pen(40, 40)
    p.oval(20, 22, 13, 11, rgb("#8a7a6a"))
    p.oval(15, 18, 3, 2.4, rgb("#b0a090"), ink=False)
    p.oval(25, 26, 2.4, 2, rgb("#6b5a48"), ink=False)
    p.done("shot_rock", border=1.5)
    p = Pen(40, 40)
    p.oval(20, 21, 12, 12, rgb("#5a3f9e"))
    p.oval(20, 21, 7, 7, rgb("#2b1f50"), ink=False)
    p.oval(16, 17, 2.5, 2.5, rgb("#b98cff"), ink=False)
    p.done("shot_shadow", border=1.5)
    p = Pen(40, 40)
    p.oval(20, 21, 12, 12, rgb("#e05fb0"))
    p.oval(20, 21, 7, 7, rgb("#ffc0e8"), ink=False)
    p.oval(17, 18, 2.5, 2.5, rgb("#ffffff"), ink=False)
    p.done("shot_orb", border=1.5)
    p = Pen(40, 40)
    p.poly([(20, 3), (31, 20), (20, 37), (9, 20)], rgb("#9ae6fa"))
    p.poly([(20, 8), (25, 20), (20, 30), (15, 20)], rgb("#e8faff"), ink=False)
    p.done("shot_ice", border=1.5)
    p = Pen(40, 40)
    p.star(20, 21, 15, rgb("#ff8fc8"))
    p.oval(20, 21, 4, 4, rgb("#ffffff"), ink=False)
    p.done("shot_sparkle", border=1.5)


def shot_bomb():
    """A BOOM FLOWER bomb."""
    p = Pen(40, 40)
    p.oval(20, 24, 12, 12, rgb("#2e3f8a"))
    p.oval(15.5, 19.5, 3.2, 3.2, rgb("#9fc4ff"), ink=False)
    p.rect(17, 9, 23, 13, rgb("#8a8e96"), r=1)
    p.line([(20, 9), (22, 4)], rgb("#c49a6a"), 2)
    p.oval(22.5, 3.5, 2.6, 2.6, rgb("#ffd23a"))
    p.done("shot_bomb", border=1.5)


def new_shots_2():
    """Shots of the 4 newest partners: goo ball, steel spike, punch, music note."""
    p = Pen(40, 40)
    p.oval(20, 22, 13, 11, rgb("#a45bd6"))
    p.oval(24, 18, 4, 3.5, rgb("#9cff4a"), ink=False)
    p.oval(14, 26, 2.6, 2.4, rgb("#9cff4a"), ink=False)
    p.done("shot_goo", border=1.5)
    p = Pen(40, 40)
    p.poly([(4, 20), (32, 15), (37, 20), (32, 25)], rgb("#dfe8ff"))
    p.oval(7, 20, 4, 4, rgb("#8f9bb0"))
    p.done("shot_spike", border=1.5)
    p = Pen(40, 40)
    p.oval(23, 20, 13, 12, rgb("#e8413b"))
    p.oval(27, 14, 4, 3, rgb("#ff8a80"), ink=False)
    p.rect(5, 13, 12, 27, rgb("#ffffff"))
    p.done("shot_punch", border=1.5)
    p = Pen(40, 40)
    p.oval(15, 29, 8, 6, rgb("#8a5bc4"))
    p.rect(20, 6, 24, 30, rgb("#8a5bc4"))
    p.poly([(20, 6), (33, 11), (33, 17), (24, 13)], rgb("#8a5bc4"))
    p.done("shot_note", border=1.5)


def arrow():
    p = Pen(48, 16)
    p.line([(4, 8), (38, 8)], rgb("#7a4a22"), 2.4)
    p.poly([(36, 4), (45, 8), (36, 12)], rgb("#b8c4cf"))
    p.poly([(3, 4), (9, 8), (3, 12), (7, 8)], rgb("#ff5a4a"))
    p.done("arrow", border=1.5)


def spikeball():
    p = Pen(48, 48)
    for i in range(10):
        a = i * math.tau / 10
        p.poly([(24 + math.cos(a - .25) * 12, 24 + math.sin(a - .25) * 12), (24 + math.cos(a) * 21, 24 + math.sin(a) * 21),
                (24 + math.cos(a + .25) * 12, 24 + math.sin(a + .25) * 12)], rgb("#e8e8ee"))
    p.oval(24, 24, 13, 13, rgb("#4b4f63"))
    p.oval(20, 20, 4, 3, rgb("#7b8098"), ink=False)
    p.done("spikeball", border=1.5)


def tree(name, crown="#4fb35a", crown2="#7dd36b", h=1.0):
    p = Pen(80, 120)
    p.rect(35, 70, 45, 116, rgb("#8a5a35"), r=3)
    p.oval(40, 50 - 0 * h, 32, 30, rgb(crown))
    p.oval(24, 64, 18, 15, rgb(crown))
    p.oval(57, 62, 18, 16, rgb(crown))
    p.oval(32, 40, 13, 10, rgb(crown2), ink=False)
    p.oval(54, 50, 7, 6, rgb(crown2), ink=False)
    for (x, y) in ((28, 60), (52, 44), (44, 68)):
        p.oval(x, y, 2.4, 2.4, rgb("#ff6a7a"), ink=True)
    p.done(name)


def bush():
    p = Pen(80, 44)
    for x, r in ((22, 15), (40, 19), (58, 15)):
        p.oval(x, 28, r, r * 0.85, rgb("#53b85c"))
    p.oval(36, 20, 7, 4, rgb("#86da74"), ink=False)
    p.done("bush")


def flower(name, petal):
    p = Pen(30, 44)
    p.line([(15, 22), (15, 42)], rgb("#3f9a48"), 2.6)
    p.oval(20, 34, 4, 2.2, rgb("#5cc062"))
    for i in range(5):
        a = i * math.tau / 5
        p.oval(15 + math.cos(a) * 5.5, 16 + math.sin(a) * 5.5, 4.2, 4.2, rgb(petal))
    p.oval(15, 16, 3.4, 3.4, rgb("#ffd23a"))
    p.done(name, border=1.6)


def cloud():
    p = Pen(120, 60)
    for x, y, r in ((30, 36, 18), (55, 26, 24), (82, 32, 20), (100, 40, 13)):
        p.oval(x, y, r, r * 0.9, rgb("#ffffff"), ink=False)
    p.rect(14, 36, 108, 52, rgb("#ffffff"), r=8, ink=False)
    p.oval(60, 48, 46, 5, rgb("#dfeaf7"), ink=False)
    p.done("cloud", border=0.5)


def flag():
    p = Pen(60, 140)
    p.rect(26, 10, 31, 136, rgb("#e6e6ee"), r=2)
    p.oval(28.5, 9, 5, 5, GOLD)
    p.poly([(31, 16), (56, 26), (31, 38)], rgb("#3fc06a"))
    p.star(39, 27, 5, rgb("#ffffff"))
    p.done("flag")


def dennis():
    """Dennis the dog cameo pointing the way."""
    p = Pen(60, 50)
    for x in (16, 24, 36, 44):
        p.limb(x, 34, x, 44, 4, rgb("#c48a4a"))
    p.oval(30, 30, 18, 10, rgb("#d9a05b"))
    p.line([(13, 27), (6, 18)], rgb("#c48a4a"), 3.6)
    p.oval(46, 20, 10, 9, rgb("#d9a05b"))
    p.oval(42, 15, 4, 7, rgb("#8a5a35"))
    p.oval(55, 23, 2.6, 2.2, INK, ink=False)
    p.eye(49, 18, 1.8, 2.4)
    p.done("dennis", border=2)


# ---------------------------------------------------------------- block textures (16x16 pixel, chunky)
import random


def tex(name, base, speck=None, specks=0, top=None, ore=None, seed=1, border=None):
    rnd = random.Random(seed)
    im = Image.new("RGB", (16, 16), base)
    px = im.load()
    for y in range(16):
        for x in range(16):
            r, g, b = base
            v = rnd.randint(-10, 10)
            px[x, y] = (max(0, min(255, r + v)), max(0, min(255, g + v)), max(0, min(255, b + v)))
    if speck:
        for _ in range(specks):
            x, y = rnd.randrange(16), rnd.randrange(16)
            px[x, y] = speck
    if ore:
        for cx, cy in ((4, 4), (11, 6), (6, 11), (12, 12)):
            for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0)):
                x, y = (cx + dx) % 16, (cy + dy) % 16
                px[x, y] = ore if (dx, dy) != (1, 1) else tuple(max(0, c - 50) for c in ore)
            px[cx, cy] = tuple(min(255, c + 60) for c in ore)
    if top:
        for x in range(16):
            depth = 3 + (1 if rnd.random() < 0.4 else 0) + (1 if x % 5 == 0 else 0)
            for y in range(depth):
                c = top if y < depth - 1 else tuple(max(0, v - 30) for v in top)
                px[x, y] = c
    if border:
        for i in range(16):
            for (x, y) in ((i, 0), (i, 15), (0, i), (15, i)):
                px[x, y] = border
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))


def newest_blocks():
    """POOL TILE, RAIL (the top of a plank block with rails), STEEL, CLOCK, STRIPES and TURF."""
    rnd = random.Random(88)

    def save(im, name):
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))

    # pool tile: pale blue square tiles with white lines
    im = Image.new("RGB", (16, 16), (143, 212, 240))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-5, 5)
            c = (143 + v, 212 + v, 240)
            if x % 4 == 0 or y % 4 == 0:
                c = (236, 248, 255)
            elif (x // 4 + y // 4) % 2 == 0:
                c = (112 + v, 190 + v, 232)
            px[x, y] = c
    save(im, "pool_tile")
    # rail: gravel, wooden sleepers and two steel rails
    im = Image.new("RGB", (16, 16), (150, 146, 140))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-16, 16)
            px[x, y] = (150 + v, 146 + v, 140 + v)
    for y0 in (1, 6, 11):
        for y in range(y0, y0 + 3):
            for x in range(16):
                v = rnd.randint(-8, 8)
                px[x, y] = (122 + v, 82 + v, 48 + v)
    for x0 in (3, 11):
        for y in range(16):
            px[x0, y] = (200, 208, 220)
            px[x0 + 1, y] = (120, 128, 142)
    save(im, "rail")
    # steel: grey plates with a bright edge and rivets
    im = Image.new("RGB", (16, 16), (154, 163, 176))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-5, 5)
            c = (154 + v, 163 + v, 176 + v)
            if x % 8 == 0 or y % 8 == 0:
                c = (96, 104, 118)
            elif x % 8 == 1 or y % 8 == 1:
                c = (206, 214, 226)
            px[x, y] = c
    for (x, y) in ((3, 3), (6, 6), (11, 3), (14, 6), (3, 11), (6, 14), (11, 11), (14, 14)):
        px[x, y] = (232, 238, 246)
    save(im, "steel")
    # clock: a cream face in a gold ring, hour marks and two hands
    im = Image.new("RGB", (16, 16), (200, 150, 60))
    px = im.load()
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if d < 6.2:
                px[x, y] = (244, 240, 224)
            elif d < 7.4:
                px[x, y] = (255, 214, 90)
            else:
                px[x, y] = (150, 104, 40)
    for (x, y) in ((7, 2), (8, 2), (7, 13), (8, 13), (2, 7), (2, 8), (13, 7), (13, 8)):
        px[x, y] = (90, 70, 50)
    for y in range(4, 8):
        px[7, y] = (40, 40, 60)
    for x in range(8, 12):
        px[x, 8] = (40, 40, 60)
    px[7, 8] = (232, 65, 59)
    save(im, "clock_block")
    # stripes: red and white big-top stripes
    im = Image.new("RGB", (16, 16), (250, 250, 250))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-5, 5)
            px[x, y] = (232 + v, 65 + v, 59 + v) if (x // 4) % 2 == 0 else (248 + min(v, 0), 246 + min(v, 0), 240 + min(v, 0))
    save(im, "stripes")
    # turf: mown grass in light and dark bands, with a white line
    im = Image.new("RGB", (16, 16), (74, 168, 74))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-7, 7)
            px[x, y] = (74 + v, 168 + v, 74 + v) if (y // 4) % 2 == 0 else (58 + v, 146 + v, 60 + v)
    for x in range(16):
        px[x, 8] = (244, 248, 244)
    save(im, "turf")


def fair_blocks():
    """CASTLE WALL and BANNER (KNIGHTS' FAIR), FELT and STAR (PINBALL PALACE)."""
    rnd = random.Random(99)

    def save(im, name):
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))

    # castle wall: big pale grey stones with dark joints and a little moss
    im = Image.new("RGB", (16, 16), (164, 168, 178))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-9, 9)
            c = (164 + v, 168 + v, 178 + v)
            xx = (x + (4 if (y // 8) % 2 else 0)) % 8
            if y % 8 == 0 or xx == 0:
                c = (98, 102, 114)
            elif y % 8 == 1 or xx == 1:
                c = (196 + v, 200 + v, 210 + v)
            px[x, y] = c
    for x, y in ((3, 6), (4, 7), (12, 14), (13, 14), (10, 3)):
        px[x, y] = (96, 160, 84)
    save(im, "castle_wall")
    # banner: red cloth with a gold band and a gold diamond
    im = Image.new("RGB", (16, 16), (216, 58, 58))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-6, 6)
            c = (216 + v, 58 + v, 58 + v)
            if y in (1, 14):
                c = (255, 210, 58)
            elif abs(x - 7.5) + abs(y - 7.5) < 4:
                c = (255, 214, 70) if abs(x - 7.5) + abs(y - 7.5) > 2 else (250, 240, 200)
            px[x, y] = c
    save(im, "banner_block")
    # felt: smooth deep blue table felt with a few lighter specks
    im = Image.new("RGB", (16, 16), (42, 86, 200))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-5, 5)
            px[x, y] = (42 + v, 86 + v, 200 + v)
    for i in range(10):
        px[rnd.randint(0, 15), rnd.randint(0, 15)] = (86, 130, 232)
    save(im, "felt")
    # star: a red bumper top with a white star and a gold rim
    im = Image.new("RGB", (16, 16), (232, 65, 59))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-5, 5)
            c = (232 + v, 65 + v, 59 + v)
            if x in (0, 15) or y in (0, 15):
                c = (255, 210, 58)
            px[x, y] = c
    for x, y in ((7, 3), (8, 3), (7, 4), (8, 4), (6, 5), (7, 5), (8, 5), (9, 5), (3, 6), (4, 6), (5, 6), (6, 6), (7, 6), (8, 6), (9, 6), (10, 6), (11, 6), (12, 6),
                 (4, 7), (5, 7), (6, 7), (7, 7), (8, 7), (9, 7), (10, 7), (11, 7), (5, 8), (6, 8), (7, 8), (8, 8), (9, 8), (10, 8),
                 (5, 9), (6, 9), (7, 9), (8, 9), (9, 9), (10, 9), (4, 10), (5, 10), (6, 10), (9, 10), (10, 10), (11, 10), (4, 11), (5, 11), (10, 11), (11, 11), (3, 12), (4, 12), (11, 12), (12, 12)):
        px[x, y] = (253, 253, 255)
    save(im, "star_block")


def newer_blocks():
    """Blocks from the newer worlds: HONEY, COPPER, NEON, HAY, BONE and FIREWORK."""
    rnd = random.Random(77)

    def save(im, name):
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))

    # honey: golden honeycomb cells
    im = Image.new("RGB", (16, 16), (255, 184, 30))
    px = im.load()
    for y in range(16):
        for x in range(16):
            xx = (x + (4 if (y // 4) % 2 else 0)) % 8
            if y % 4 == 0 or xx == 0:
                px[x, y] = (214, 132, 18)
            elif xx in (3, 4) and y % 4 == 2:
                px[x, y] = (255, 226, 120)
    save(im, "honey_block")
    # copper: orange metal plates with rivets
    im = Image.new("RGB", (16, 16), (216, 128, 74))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-6, 6)
            c = (216 + v, 128 + v, 74 + v)
            if x % 8 == 0 or y % 8 == 0:
                c = (150, 84, 48)
            elif x % 8 == 1 or y % 8 == 1:
                c = (244, 170, 116)
            px[x, y] = c
    for (x, y) in ((3, 3), (11, 3), (3, 11), (11, 11)):
        px[x, y] = (255, 214, 170)
    save(im, "copper")
    # neon: a dark tile with a bright pink square and a white-hot middle line
    im = Image.new("RGB", (16, 16), (60, 20, 70))
    px = im.load()
    for i in range(2, 14):
        for (x, y) in ((i, 2), (i, 13), (2, i), (13, i)):
            px[x, y] = (255, 90, 208)
        for (x, y) in ((i, 3), (i, 12), (3, i), (12, i)):
            if 3 <= x <= 12 and 3 <= y <= 12:
                px[x, y] = (255, 190, 240)
    for y in range(5, 11):
        for x in range(5, 11):
            px[x, y] = (150, 40, 150) if (x + y) % 2 else (110, 30, 120)
    save(im, "neon")
    # hay: yellow straw with darker strands and two ropes
    im = Image.new("RGB", (16, 16), (230, 200, 90))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-14, 14)
            c = (230 + v, 200 + v, 90 + v // 2)
            if (x * 3 + y) % 7 == 0:
                c = (190, 150, 50)
            px[x, y] = tuple(max(0, min(255, k)) for k in c)
    for y in (4, 11):
        for x in range(16):
            px[x, y] = (150, 100, 56)
    save(im, "hay")
    # bone: pale with cracks and a darker edge
    im = Image.new("RGB", (16, 16), (240, 234, 216))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-6, 6)
            px[x, y] = (240 + min(v, 0), 234 + v, 216 + v)
    for i in range(16):
        for (x, y) in ((i, 0), (i, 15), (0, i), (15, i)):
            px[x, y] = (196, 186, 160)
    for (x, y) in ((4, 4), (5, 5), (6, 5), (7, 6), (10, 9), (11, 10), (11, 11), (5, 11), (6, 12)):
        px[x, y] = (170, 160, 136)
    save(im, "bone")
    # firework: red with a gold band and little stars
    im = Image.new("RGB", (16, 16), (216, 50, 60))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-8, 8)
            px[x, y] = (216 + v, 50 + v // 2, 60 + v // 2)
    for x in range(16):
        px[x, 7] = (255, 210, 60)
        px[x, 8] = (230, 170, 40)
    for (cx, cy) in ((3, 3), (11, 2), (7, 12), (13, 12), (2, 12)):
        px[cx, cy] = (255, 250, 200)
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= cx + dx < 16 and 0 <= cy + dy < 16 and cy + dy not in (7, 8):
                px[cx + dx, cy + dy] = (255, 220, 110)
    save(im, "firework_block")


def textures():
    GRASS = (82, 168, 66)
    DIRT = (150, 102, 64)
    STONE = (138, 142, 150)
    tex("grass_top", GRASS, speck=(130, 215, 100), specks=30, seed=2)
    tex("grass_side", DIRT, speck=(120, 80, 50), specks=20, top=GRASS, seed=3)
    tex("dirt", DIRT, speck=(120, 80, 50), specks=24, seed=4)
    tex("stone", STONE, speck=(112, 116, 124), specks=40, seed=5)
    tex("iron", STONE, speck=(112, 116, 124), specks=30, ore=(222, 186, 160), seed=6)
    tex("gold", STONE, speck=(112, 116, 124), specks=30, ore=(255, 210, 60), seed=7)
    tex("diamond", STONE, speck=(112, 116, 124), specks=30, ore=(90, 230, 230), seed=8)
    tex("emerald", STONE, speck=(112, 116, 124), specks=30, ore=(58, 214, 106), seed=108)
    tex("ruby", STONE, speck=(112, 116, 124), specks=30, ore=(240, 64, 90), seed=109)
    tex("amethyst", STONE, speck=(112, 116, 124), specks=30, ore=(176, 106, 232), seed=110)
    tex("sapphire", STONE, speck=(112, 116, 124), specks=30, ore=(60, 110, 240), seed=111)
    newer_blocks()
    newest_blocks()
    fair_blocks()
    tex("bedrock", (60, 60, 70), speck=(30, 30, 38), specks=60, seed=9)
    # brick
    im = Image.new("RGB", (16, 16), (196, 92, 58))
    px = im.load()
    for y in range(16):
        for x in range(16):
            if y % 4 == 3 or (x + (4 if (y // 4) % 2 else 0)) % 8 == 7:
                px[x, y] = (232, 205, 178)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_brick.png"))
    # mystery block: teal crystal box with a white ?, and the used (empty) version
    for name, base, mark in (("mystery", (44, 190, 200), (255, 255, 255)), ("used", (150, 120, 96), None)):
        im = Image.new("RGB", (16, 16), base)
        px = im.load()
        for i in range(16):
            for (x, y) in ((i, 0), (i, 15), (0, i), (15, i)):
                px[x, y] = tuple(max(0, c - 60) for c in base)
        for (x, y) in ((2, 2), (13, 2), (2, 13), (13, 13)):
            px[x, y] = tuple(min(255, c + 70) for c in base)
        if mark:
            q = ["..####..", ".##..##.", ".....##.", "....##..", "...##...", "...##...", "........", "...##..."]
            for yy, row in enumerate(q):
                for xx, ch in enumerate(row):
                    if ch == "#":
                        px[4 + xx, 4 + yy] = mark
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))


def hill(name, col, col2, w=200, h=110):
    p = Pen(w, h)
    p.d.chord(p._b(4, 8, w - 4, h * 2 - 10), 180, 360, fill=rgb(col), outline=INK, width=int(LW * SS))
    for i in range(3):
        x = w * (0.25 + i * 0.25)
        p.oval(x, h * 0.55 + (i % 2) * 10, 6, 4, rgb(col2), ink=False)
    p.oval(w * 0.35, h * 0.25, w * 0.12, 6, rgb(col2), ink=False)
    p.done(name, border=1)


def star():
    """The star you collect in the open worlds: a puffy yellow star with eyes."""
    p = Pen(64, 64)
    pts = []
    for i in range(10):
        a = -math.pi / 2 + math.tau * i / 10
        r = 29 if i % 2 == 0 else 13
        pts.append((32 + math.cos(a) * r, 34 + math.sin(a) * r))
    p.poly(pts, rgb("#ffd23a"))
    p.oval(32, 30, 9, 7, rgb("#fff3a0"), ink=False)
    p.eye(27, 34, 2.4, 4.2)
    p.eye(37, 34, 2.4, 4.2)
    p.done("star", border=2)


def power_items():
    """Power-ups (pw_<kind>.png): flowers, mushrooms, the rainbow star, caps and the propeller."""
    W_ = rgb("#ffffff")
    for kind, petal, mid in (("fire", "#ff5a3a", "#ffd23a"), ("ice", "#6ec8ff", "#e9f8ff"), ("bomb", "#2e3550", "#5aa8ff"), ("gold", "#ffc21a", "#fff6c0"), ("thunder", "#8a5cff", "#fff27a"), ("boomerang", "#3fbf5f", "#ffe9a8")):
        p = Pen(64, 64)
        p.limb(32, 40, 32, 60, 4, rgb("#3fae4a"))
        p.oval(24, 52, 8, 3.5, rgb("#4cc85a"))
        p.oval(40, 52, 8, 3.5, rgb("#4cc85a"))
        for i in range(6):
            a = math.tau * i / 6
            p.oval(32 + math.cos(a) * 10, 26 + math.sin(a) * 10, 8, 8, rgb(petal))
        p.oval(32, 26, 8.5, 8.5, rgb(mid))
        p.oval(29, 26, 1.4, 2.6, rgb("#1e2a44"), ink=False)
        p.oval(35, 26, 1.4, 2.6, rgb("#1e2a44"), ink=False)
        if kind == "bomb":   # BOOM FLOWER: a fuse and a spark on top
            p.line([(32, 16), (34, 8)], rgb("#c49a6a"), 2.4)
            p.oval(34.5, 6.5, 3.6, 3.6, rgb("#ffd23a"))
        p.done("pw_" + kind, border=2)
    for kind, cap, k in (("mushroom", "#e8413b", 1.0), ("mini", "#3f7fd9", 0.75), ("life", "#3fc06a", 1.0)):
        p = Pen(64, 64)
        cy = 62 - 24 * k
        p.rect(32 - 10 * k, cy, 32 + 10 * k, 60, rgb("#fff3dc"), r=4 * k)
        p.d.chord(p._b(32 - 24 * k, cy - 22 * k, 32 + 24 * k, cy + 18 * k), 180, 360, fill=rgb(cap), outline=INK, width=int(LW * SS))
        for dx, dy, r in ((0, -14, 5), (-13, -6, 4), (13, -6, 4)):
            p.oval(32 + dx * k, cy + dy * k, r * k, r * 0.8 * k, W_, ink=False)
        p.rect(29 - 1 * k, cy + 4 * k, 30 + 0.5 * k, cy + 10 * k, rgb("#1e2a44"), r=1, ink=False)
        p.rect(34 - 0.5 * k, cy + 4 * k, 35 + 1 * k, cy + 10 * k, rgb("#1e2a44"), r=1, ink=False)
        p.done("pw_" + kind, border=2)
    # SUPER STAR: rainbow-edged star
    p = Pen(64, 64)
    for r, col in ((30, "#ff5a8a"), (26, "#ffb020"), (22, "#ffe14a")):
        p.star(32, 34, r, rgb(col))
    p.eye(27, 34, 2.2, 4)
    p.eye(37, 34, 2.2, 4)
    p.done("pw_star", border=2)
    # WING CAP and METAL CAP
    for kind, cap, brim in (("wing", "#e8413b", "#c22f2a"), ("metal", "#c8d0d8", "#98a2ac"), ("vanish", "#3f8fff", "#2a62c8")):
        p = Pen(64, 64)
        if kind == "wing":
            for sx in (-1, 1):
                for i in range(3):
                    p.oval(32 + sx * (20 + i * 6), 30 - i * 4, 8, 4, W_)
        p.d.chord(p._b(14, 18, 50, 56), 180, 360, fill=rgb(cap), outline=INK, width=int(LW * SS))
        p.rect(10, 35, 54, 41, rgb(brim), r=3)
        p.oval(32, 28, 5, 5, W_)
        if kind == "metal":
            p.line([(22, 26), (26, 22)], W_, 2.5)
        p.done("pw_" + kind, border=2)
    # PROPELLER cap
    p = Pen(64, 64)
    p.d.chord(p._b(16, 30, 48, 62), 180, 360, fill=rgb("#ffb020"), outline=INK, width=int(LW * SS))
    p.rect(30, 16, 34, 32, rgb("#8a8e96"), r=1)
    p.poly([(8, 14), (32, 16), (8, 20)], rgb("#3f7fd9"))
    p.poly([(56, 14), (32, 16), (56, 20)], rgb("#3f7fd9"))
    p.oval(32, 16, 3.5, 3.5, rgb("#ffd23a"))
    p.done("pw_propeller", border=2)


def extras_art():
    """The Mario 64-style extras: ZOOMY THE QUICK (a racing turtle in sneakers), MAMA CLUCK and
    her chicks, DASH THE DINO to ride, and the ! cap blocks."""
    W_ = rgb("#ffffff")
    for name, leg in (("zoomy_1", 0.6), ("zoomy_2", -0.6)):
        p = Pen(64, 64)
        for a, col in ((leg, rgb("#e8413b")), (-leg, rgb("#c22f2a"))):   # sneakers
            fx = 30 + math.sin(a) * 9
            p.limb(30, 44, fx, 54, 5, rgb("#ffd96a"))
            p.oval(fx + 2, 56, 6, 3.5, col)
        p.d.chord(p._b(12, 22, 48, 58), 180, 360, fill=rgb("#3fae4a"), outline=INK, width=int(LW * SS))   # shell
        p.rect(12, 38, 48, 44, rgb("#fff3dc"), r=3)
        for cx in (22, 30, 38):
            p.oval(cx, 31, 4, 3, rgb("#2f8a3a"), ink=False)
        p.limb(44, 36, 50, 26, 6, rgb("#ffd96a"))   # neck
        p.oval(52, 20, 9, 8, rgb("#ffd96a"))       # head
        p.rect(44, 13, 61, 17, rgb("#3f7fd9"), r=2)   # headband
        p.eye(55, 19, 1.8, 2.6)
        p.done(name, border=2)
    p = Pen(64, 70)   # MAMA CLUCK: a round orange bird with a bonnet
    p.limb(28, 56, 26, 66, 3, rgb("#ffb020"))
    p.limb(36, 56, 38, 66, 3, rgb("#ffb020"))
    p.oval(32, 42, 20, 17, rgb("#ff9a4a"))
    p.oval(32, 48, 12, 9, rgb("#fff0d8"), ink=False)
    p.oval(32, 20, 13, 12, rgb("#ff9a4a"))
    p.d.chord(p._b(18, 4, 46, 24), 180, 360, fill=rgb("#ff8fc0"), outline=INK, width=int(LW * SS))
    p.poly([(44, 21), (54, 23), (44, 26)], rgb("#ffd23a"))
    p.eye(38, 18, 1.8, 2.6)
    p.done("mama", border=2)
    p = Pen(40, 40)   # a chick
    p.limb(17, 30, 16, 37, 2.4, rgb("#ffb020"))
    p.limb(23, 30, 24, 37, 2.4, rgb("#ffb020"))
    p.oval(20, 22, 12, 11, rgb("#ffe14a"))
    p.oval(14, 22, 5, 3.5, rgb("#ffd23a"), ink=False)
    p.poly([(30, 18), (37, 20), (30, 23)], rgb("#ff9a3c"))
    p.eye(25, 17, 1.6, 2.2)
    p.done("chick", border=1.6)
    for name, leg in (("dash_1", 0.5), ("dash_2", -0.5)):   # DASH: a green dino with a red saddle
        p = Pen(72, 70)
        for a in (leg, -leg):
            fx = 30 + math.sin(a) * 9
            p.limb(30, 46, fx, 58, 6, rgb("#4cc85a"))
            p.oval(fx + 3, 61, 7, 4, rgb("#ff9a3c"))
        p.poly([(10, 34), (2, 24), (16, 38)], rgb("#4cc85a"))   # tail
        p.oval(28, 40, 18, 13, rgb("#4cc85a"))
        p.oval(30, 45, 11, 7, W_, ink=False)
        p.oval(26, 29, 9, 5, rgb("#e8413b"))      # saddle
        p.limb(42, 34, 50, 20, 8, rgb("#4cc85a"))  # neck
        p.oval(56, 16, 13, 10, rgb("#4cc85a"))     # head + big nose
        p.oval(66, 18, 6, 6, rgb("#5ad86a"))
        for i in range(3):
            p.oval(44 - i * 6, 8 + i * 3, 3.2, 3.2, rgb("#e8413b"))   # spikes on the back of the head
        p.eye(56, 11, 2.4, 3.4)
        p.done(name, border=2)


def surf_shell():
    """The SURF SHELL (extras.gd): a big green turtle shell to ride like a surfboard."""
    p = Pen(64, 44)
    p.oval(32, 34, 26, 7, rgb("#fff3dc"))                       # the white rim
    p.d.chord(p._b(8, 4, 56, 60), 180, 360, fill=rgb("#3fae4a"), outline=INK, width=int(LW * SS))
    for cx, cy, r in ((32, 16, 7), (19, 24, 5), (45, 24, 5)):
        p.oval(cx, cy, r, r * 0.8, rgb("#2f8a3a"), ink=False)
    p.oval(24, 11, 5, 2.4, rgb("#8fe39a"), ink=False)            # a shine
    p.done("surfshell", border=2)


def bunny():
    """NIBBLES THE GOLDEN BUNNY (bunny.gd): catch him at home for gems."""
    G, GD = rgb("#ffcf33"), rgb("#e0a800")
    p = Pen(56, 64)
    for ex, tilt in ((22, -3), (33, 3)):   # long ears
        p.poly([(ex - 4, 26), (ex - 3 + tilt, 4), (ex + 3 + tilt, 4), (ex + 4, 26)], G)
        p.poly([(ex - 1.6, 23), (ex - 1 + tilt, 8), (ex + 1 + tilt, 8), (ex + 1.6, 23)], rgb("#ff9ab8"), ink=False)
    p.oval(13, 50, 5, 5, rgb("#ffffff"))      # tail
    p.oval(27, 48, 15, 12, G)                 # body
    p.oval(22, 59, 7, 3.5, GD)                # feet
    p.oval(35, 59, 7, 3.5, GD)
    p.oval(29, 31, 12, 11, G)                 # head
    p.eye(25, 29, 2.2, 3.2)
    p.eye(34, 29, 2.2, 3.2)
    p.oval(30, 35, 1.8, 1.4, rgb("#ff7a9a"), ink=False)
    p.done("bunny", border=2)


def sign():
    p = Pen(70, 70)
    p.rect(32, 30, 38, 68, rgb("#8a5a35"), r=1.5)
    p.rect(4, 6, 66, 38, rgb("#c98d55"), r=4)
    p.line([(10, 16), (60, 16)], rgb("#a8743f"), 1.2)
    p.line([(10, 28), (60, 28)], rgb("#a8743f"), 1.2)
    p.done("sign", border=1.6)


ATLAS = ["grass_top", "grass_side", "dirt", "stone", "iron", "gold", "diamond", "bedrock", "brick", "mystery", "used",
         "planks", "wool_red", "wool_blue", "wool_yellow", "wool_white", "window", "iron_block", "gold_block", "diamond_block", "stone_brick",
         "snow_top", "snow_side", "ice", "sand", "sandstone",
         "log_top", "log_side", "leaves_tint", "wool_green", "wool_black", "road",
         "swamp_top", "swamp_side", "mud", "moon_top", "moon_rock",
         "lava", "basalt", "frosting_top", "frosting_side", "cake", "candy_cane", "water", "cloud",
         "lantern", "emerald", "ruby", "amethyst", "amethyst_block",
         "sapphire", "sapphire_block", "honey_block", "copper", "neon", "hay", "bone", "firework_block",
         "pool_tile", "rail", "steel", "clock_block", "stripes", "turf",
         "castle_wall", "banner_block", "felt", "star_block"]


def world_textures():
    """Ground for the other worlds: snow, ice, sand and sandstone."""
    SNOW = (238, 244, 252)
    DIRT = (150, 102, 64)
    tex("snow_top", SNOW, speck=(214, 226, 242), specks=26, seed=31)
    tex("snow_side", DIRT, speck=(120, 80, 50), specks=20, top=SNOW, seed=32)
    # ice: light blue with white streaks
    rnd = random.Random(33)
    im = Image.new("RGB", (16, 16), (150, 210, 240))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-6, 6)
            px[x, y] = (150 + v, 210 + v, 240)
    for k in range(3):
        for i in range(5):
            x, y = 2 + k * 5 + i, 3 + k * 4 + i // 2
            if x < 16 and y < 16:
                px[x, y] = (235, 248, 255)
    for i in range(16):
        px[i, 0] = (200, 236, 255)
        px[0, i] = (200, 236, 255)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_ice.png"))
    tex("sand", (236, 206, 140), speck=(214, 180, 112), specks=40, seed=34)
    # sandstone: layered bands
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            band = [(222, 186, 120), (210, 170, 106), (228, 196, 132), (204, 162, 98)][(y // 4) % 4]
            v = rnd.randint(-5, 5)
            px[x, y] = tuple(max(0, min(255, c + v)) for c in band)
            if y % 4 == 3:
                px[x, y] = (180, 140, 82)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_sandstone.png"))


def city_textures():
    """More building blocks for the big home: logs, leaves, green/black wool and road."""
    rnd = random.Random(41)
    # log side: brown bark stripes
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            base = (112, 80, 46) if (x * 7 // 16 + (y // 5)) % 3 else (94, 66, 38)
            v = rnd.randint(-8, 8)
            px[x, y] = tuple(max(0, min(255, c + v)) for c in base)
        for x in (2, 7, 12):
            px[x, y] = (78, 54, 30)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_log_side.png"))
    # log top: tree rings
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            d = max(abs(x - 7.5), abs(y - 7.5))
            if d > 6.5:
                c = (100, 72, 42)
            else:
                c = (204, 164, 104) if int(d) % 2 == 0 else (178, 136, 82)
            v = rnd.randint(-5, 5)
            px[x, y] = tuple(max(0, min(255, k + v)) for k in c)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_log_top.png"))
    # leaves: bumpy greens
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            r = rnd.random()
            c = (52, 140, 56) if r < 0.45 else ((74, 170, 70) if r < 0.8 else (36, 108, 44))
            px[x, y] = c
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_leaves.png"))
    # the same leaves in light greys: the game colours them per tree (green, autumn, candy...)
    im = Image.new("RGB", (16, 16))
    px = im.load()
    rnd2 = random.Random(42)
    for y in range(16):
        for x in range(16):
            r = rnd2.random()
            v = 232 if r < 0.45 else (255 if r < 0.8 else 196)
            px[x, y] = (v, v, v)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_leaves_tint.png"))
    for name, col in (("wool_green", (76, 176, 72)), ("wool_black", (52, 52, 62))):
        im = Image.new("RGB", (16, 16), col)
        px = im.load()
        for y in range(16):
            for x in range(16):
                v = rnd.randint(-10, 10) + (8 if (x * 3 + y * 5) % 7 == 0 else 0)
                px[x, y] = tuple(max(0, min(255, c + v)) for c in col)
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))
    # road: dark grey with a yellow dash down the middle
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-7, 7)
            px[x, y] = (72 + v, 74 + v, 80 + v)
    for y in range(2, 14):
        px[7, y] = (250, 206, 60)
        px[8, y] = (250, 206, 60)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_road.png"))


def spooky_moon_textures():
    """Ground for the Spooky Swamp (dark mossy grass, mud) and the Moon Base (grey dust, moon rock)."""
    MOSS = (98, 128, 90)
    MUD = (84, 62, 58)
    tex("swamp_top", MOSS, speck=(120, 92, 150), specks=22, seed=51)
    tex("swamp_side", MUD, speck=(60, 44, 42), specks=20, top=MOSS, seed=52)
    tex("mud", MUD, speck=(60, 44, 42), specks=30, seed=53)
    DUST = (196, 198, 206)
    ROCK = (150, 152, 162)
    tex("moon_top", DUST, speck=(232, 234, 240), specks=24, seed=54)
    # moon rock with little craters
    rnd = random.Random(55)
    im = Image.new("RGB", (16, 16), ROCK)
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-8, 8)
            px[x, y] = tuple(max(0, min(255, c + v)) for c in ROCK)
    for cx, cy, r in ((4, 4, 2), (11, 9, 3), (5, 12, 1)):
        for y in range(16):
            for x in range(16):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d <= r:
                    px[x, y] = (118, 120, 130)
                elif d <= r + 1 and y < cy:
                    px[x, y] = (178, 180, 190)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_moon_rock.png"))


def world2_textures():
    """Ground for the newer worlds: lava + basalt, candy (frosting, cake, candy cane), water and cloud."""
    rnd = random.Random(61)
    # lava: bright orange with yellow swirls and dark crust bits
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            w = math.sin(x * 0.8 + y * 0.45) + math.sin(y * 0.9 - x * 0.3)
            c = (255, 196, 60) if w > 1.1 else ((250, 120, 30) if w > -0.6 else (210, 64, 24))
            v = rnd.randint(-8, 8)
            px[x, y] = tuple(max(0, min(255, k + v)) for k in c)
    for _ in range(5):
        px[rnd.randrange(16), rnd.randrange(16)] = (120, 36, 20)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_lava.png"))
    # basalt: dark grey-purple rock with red glowing cracks
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-8, 8)
            px[x, y] = (70 + v, 62 + v, 72 + v)
    for (x, y) in ((3, 2), (4, 3), (4, 4), (5, 5), (11, 9), (12, 10), (12, 11), (8, 13), (9, 13)):
        px[x, y] = (232, 88, 40)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_basalt.png"))
    # frosting: pink icing with sprinkles; frosting side drips over the cake
    PINK = (250, 168, 206)
    CAKE = (236, 196, 140)
    im = Image.new("RGB", (16, 16), PINK)
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-6, 6)
            px[x, y] = tuple(max(0, min(255, k + v)) for k in PINK)
    for i in range(14):
        px[rnd.randrange(16), rnd.randrange(16)] = [(255, 255, 255), (110, 200, 255), (255, 228, 90), (140, 230, 140)][i % 4]
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_frosting_top.png"))
    im = Image.new("RGB", (16, 16), CAKE)
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-7, 7)
            c = CAKE if (y // 5) % 2 == 0 else (196, 120, 90)   # cake and jam layers
            px[x, y] = tuple(max(0, min(255, k + v)) for k in c)
    for x in range(16):
        d = 3 + (2 if x % 5 == 1 else 0) + (1 if x % 3 == 0 else 0)
        for y in range(d):
            px[x, y] = PINK
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_frosting_side.png"))
    im = Image.new("RGB", (16, 16), CAKE)
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-7, 7)
            c = CAKE if (y // 5) % 2 == 0 else (196, 120, 90)
            px[x, y] = tuple(max(0, min(255, k + v)) for k in c)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_cake.png"))
    # candy cane: red and white diagonal stripes
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            px[x, y] = (232, 52, 64) if ((x + y) // 3) % 2 == 0 else (250, 246, 246)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_candy_cane.png"))
    # water: blue with light ripples
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-5, 5)
            px[x, y] = (58 + v, 150 + v, 222 + v)
    for k in range(4):
        y0 = 2 + k * 4
        for i in range(5):
            x = (k * 5 + i) % 16
            px[x, y0] = (176, 226, 255)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_water.png"))
    # cloud: soft white with pale blue shading
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-4, 4)
            shade = 0 if (x + y) % 7 else -10
            px[x, y] = (246 + v + shade, 248 + v + shade, 255)
    for (x, y) in ((3, 4), (4, 4), (10, 9), (11, 9), (6, 13)):
        px[x, y] = (214, 228, 248)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_cloud.png"))


def banana():
    """A banana peel for a funny cutscene."""
    p = Pen(64, 40)
    p.poly([(6, 30), (20, 22), (32, 20), (44, 22), (58, 30), (52, 34), (40, 28), (32, 27), (24, 28), (12, 34)], rgb("#ffd84a"))
    p.poly([(28, 26), (22, 12), (30, 22), (34, 10), (36, 24)], rgb("#ffe680"))
    p.oval(6, 31, 2.4, 2.4, rgb("#6a4a2e"), ink=False)
    p.done("banana", border=2)


def home_textures():
    """The home caves: a glowing lantern block (wooden frame, warm light)."""
    im = Image.new("RGB", (16, 16), (255, 214, 120))
    px = im.load()
    for y in range(16):
        for x in range(16):
            d = max(abs(x - 7.5), abs(y - 7.5))
            if d > 6.5:
                px[x, y] = (96, 62, 30)                        # wooden frame
            elif d > 5.5:
                px[x, y] = (150, 104, 54)
            else:
                g = int(40 * (1 - d / 5.5))
                px[x, y] = (255, min(255, 200 + g), min(255, 110 + g * 2))   # warm glow, brightest in the middle
    for i in range(2, 14):                                        # little window bars
        px[7, i] = (150, 104, 54)
        px[i, 7] = (150, 104, 54)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_lantern.png"))


def build_textures():
    """Blocks for building at home."""
    rnd = random.Random(11)
    # planks: warm wood boards
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for y in range(16):
        for x in range(16):
            board = y // 4
            base = [(196, 146, 88), (182, 132, 76), (204, 154, 96), (188, 138, 82)][board]
            v = rnd.randint(-8, 8) + (6 if (x + board * 5) % 9 == 0 else 0)
            c = tuple(max(0, min(255, b + v)) for b in base)
            if y % 4 == 3 or (x + board * 7) % 16 == 0:
                c = (120, 82, 44)
            px[x, y] = c
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_planks.png"))
    # wool: soft colored squares with a stitched look
    for name, col in (("wool_red", (222, 66, 60)), ("wool_blue", (62, 110, 220)), ("wool_yellow", (250, 206, 60)), ("wool_white", (236, 236, 240))):
        im = Image.new("RGB", (16, 16), col)
        px = im.load()
        for y in range(16):
            for x in range(16):
                v = rnd.randint(-10, 10) + (8 if (x * 3 + y * 5) % 7 == 0 else 0)
                px[x, y] = tuple(max(0, min(255, c + v)) for c in col)
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))
    # window: wooden frame, light blue glass with a shine
    im = Image.new("RGB", (16, 16), (150, 210, 245))
    px = im.load()
    for i in range(16):
        for (x, y) in ((i, 0), (i, 15), (0, i), (15, i), (i, 7), (i, 8), (7, i), (8, i)):
            px[x, y] = (150, 100, 56)
    for k in range(3):
        px[3 + k, 3 + k - 1 if k else 3] = (235, 248, 255)
        px[10 + k, 10 + k - 1 if k else 10] = (235, 248, 255)
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_window.png"))
    # shiny ore blocks
    for name, col in (("iron_block", (220, 220, 226)), ("gold_block", (255, 206, 58)), ("diamond_block", (96, 232, 230)), ("amethyst_block", (184, 108, 240)), ("sapphire_block", (68, 120, 244))):
        im = Image.new("RGB", (16, 16), col)
        px = im.load()
        for y in range(16):
            for x in range(16):
                v = 18 if (x < 2 or y < 2) else (-26 if (x > 13 or y > 13) else rnd.randint(-6, 6))
                if (x + y) % 6 == 0 and 2 < x < 13:
                    v += 12
                px[x, y] = tuple(max(0, min(255, c + v)) for c in col)
        im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_" + name + ".png"))
    # stone bricks
    im = Image.new("RGB", (16, 16), (150, 152, 158))
    px = im.load()
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-8, 8)
            c = (150 + v, 152 + v, 158 + v)
            if y % 8 == 7 or (x + (4 if (y // 8) % 2 else 0)) % 8 == 7:
                c = (104, 106, 112)
            px[x, y] = c
    im.resize((64, 64), Image.NEAREST).save(os.path.join(OUT, "t_stone_brick.png"))


def atlas():
    """All block textures side by side, 64px each, plus 2px padding copied from each edge."""
    tile, pad = 64, 4
    cols = 16   # (Level.ATLAS_COLS: rows of 16, so the picture never gets wider than a phone can load)
    cell = tile + pad * 2
    im = Image.new("RGB", (cell * cols, cell * ((len(ATLAS) + cols - 1) // cols)))
    for i, n in enumerate(ATLAS):
        t = Image.open(os.path.join(OUT, "t_" + n + ".png")).convert("RGB")
        big = t.resize((cell, cell), Image.NEAREST)
        x, y = (i % cols) * cell, (i // cols) * cell
        im.paste(big, (x, y))
        im.paste(t, (x + pad, y + pad))
    im.save(os.path.join(OUT, "atlas.png"))



# ---------------------------------------------------------------- more bad guys (all face right, feet at y=76)
def buzzer(name, wing=0.0, dive=False):
    """A round striped bee with a stinger."""
    p = Pen()
    cx, cy = 32, 44
    for s_ in (-1, 1):   # wings
        p.oval(cx - 2 + s_ * 3, cy - 15 - wing * 3, 7, 10 - wing * 3, rgb("#dff4ff", 220))
    p.poly([(cx - 20, cy + 1), (cx - 29, cy + 4), (cx - 20, cy + 6)], rgb("#3a2a20"))
    p.oval(cx, cy + 2, 18, 14, rgb("#ffd23a"))
    for x in (-10, -2, 6):
        p.line([(cx + x, cy - 10), (cx + x - 2, cy + 14)], rgb("#3a2a20"), 3.4)
    p.eye(cx + 11, cy - 2, 3.2, 4.2, 1.0)
    if dive:
        p.line([(cx + 8, cy - 8), (cx + 15, cy - 6)], INK, 2.2)
    p.line([(cx + 10, cy - 12), (cx + 14, cy - 20)], INK, 1.6)
    p.oval(cx + 14, cy - 21, 2, 2, INK, ink=False)
    p.d.arc(p._b(cx + 9, cy + 3, cx + 17, cy + 9), 20, 160, fill=INK, width=int(1.5 * SS))
    p.done(name)


def hopper(name, jump=False):
    """A big green frog with a wide grin."""
    p = Pen()
    G, GL = rgb("#4cb048"), rgb("#9be07a")
    cy = 60 if not jump else 52
    if jump:
        p.limb(24, cy + 8, 14, cy + 22, 6, G)
        p.limb(40, cy + 8, 50, cy + 22, 6, G)
    else:
        for s_ in (-1, 1):
            p.oval(32 + s_ * 13, 72, 9, 4, G)
    p.oval(32, cy, 20, 15, G)
    p.oval(34, cy + 5, 12, 8, GL, ink=False)
    for s_ in (-1, 1):
        p.oval(32 + s_ * 9, cy - 14, 7, 7, G)
        p.eye(32 + s_ * 9 + 1, cy - 14, 3.6, 4.2, 0.8)
    p.d.arc(p._b(20, cy - 4, 46, cy + 8), 15, 165, fill=INK, width=int(2 * SS))
    p.oval(18, cy, 2.2, 1.6, rgb("#ff9db0"), ink=False)
    p.oval(46, cy, 2.2, 1.6, rgb("#ff9db0"), ink=False)
    p.done(name)


def boohoo(name, shy=False):
    """A round shy ghost. It covers its face when you look at it."""
    p = Pen()
    cx, cy = 32, 44
    W_ = rgb("#f4f6ff")
    pts = []
    for i in range(25):
        a = math.pi + math.pi * i / 24
        pts.append((cx + math.cos(a) * 19, cy + math.sin(a) * 20))
    for i in range(7):
        pts.append((cx + 19 - i * 6.3, cy + 14 + (4 if i % 2 == 0 else 0)))
    p.poly(pts, W_)
    if shy:
        for s_ in (-1, 1):
            p.oval(cx + s_ * 6, cy - 2, 7, 6, W_)
        p.oval(cx - 12, cy + 4, 3, 2, rgb("#ff9db0"), ink=False)
        p.oval(cx + 12, cy + 4, 3, 2, rgb("#ff9db0"), ink=False)
    else:
        p.eye(cx + 3, cy - 4, 3.2, 4.6, 1.0)
        p.eye(cx + 12, cy - 4, 2.8, 4.2, 1.0)
        p.oval(cx + 8, cy + 7, 6, 5, rgb("#7a1f2b"))
        p.poly([(cx + 4, cy + 3), (cx + 6, cy + 7), (cx + 8, cy + 3)], rgb("#ffffff"), ink=False)
        p.oval(cx - 18, cy + 2, 5, 4, W_)
    p.done(name)


def bomber(name, step=0.0, lit=False):
    """A walking black bomb with a wind-up key."""
    p = Pen()
    cx, cy = 32, 52
    for s_ in (-1, 1):
        p.oval(cx + s_ * 8 + step * s_ * 3, 73, 7, 4, rgb("#ff9a2a"))
    p.rect(cx - 21, cy - 4, cx - 15, cy + 4, rgb("#c4c8d0"), r=1)
    p.oval(cx - 24, cy, 4, 6, rgb("#c4c8d0"))
    p.oval(cx, cy, 18, 18, rgb("#2b2f3c") if not lit else rgb("#6a2f3c"))
    p.oval(cx - 7, cy - 8, 5, 3, rgb("#5a6070"), ink=False)
    p.rect(cx - 3, cy - 23, cx + 3, cy - 16, rgb("#9aa0aa"), r=1)
    p.line([(cx, cy - 23), (cx + 4, cy - 30)], rgb("#c49a6a"), 2)
    if lit:
        p.star(cx + 5, cy - 32, 6, rgb("#ffd23a"))
        p.eye(cx + 6, cy - 2, 3.0, 4.2, 1.2)
        p.eye(cx + 14, cy - 2, 2.6, 3.8, 1.2)
        p.oval(cx + 10, cy + 8, 4, 3, rgb("#7a1f2b"))
    else:
        p.eye(cx + 6, cy - 2, 2.6, 3.6, 0.9)
        p.eye(cx + 14, cy - 2, 2.2, 3.2, 0.9)
    p.done(name)


def king_bombo(name, step=0.0, mood="walk"):
    """KING BOMBO: a big walking bomb with a gold crown, white moustache and little arms."""
    p = Pen()
    cx, cy = 32, 48
    for s_ in (-1, 1):
        p.oval(cx + s_ * 11 + step * s_ * 3, 74, 9, 5, rgb("#ff9a2a"))
    p.rect(cx - 27, cy - 5, cx - 20, cy + 5, rgb("#c4c8d0"), r=1)
    p.oval(cx - 30, cy, 5, 8, rgb("#c4c8d0"))
    p.oval(cx, cy, 24, 24, rgb("#2b2f3c") if mood != "angry" else rgb("#6a2f3c"))
    p.oval(cx - 9, cy - 11, 7, 4, rgb("#5a6070"), ink=False)
    # little arms with white gloves
    for s_ in (-1, 1):
        p.line([(cx + s_ * 22, cy + 2), (cx + s_ * 29, cy - 4 if mood == "angry" else cy + 6)], rgb("#2b2f3c"), 2.5)
        p.oval(cx + s_ * 30, cy - 5 if mood == "angry" else cy + 7, 4, 4, rgb("#f4f4f4"))
    # crown
    p.poly([(cx - 13, cy - 22), (cx - 13, cy - 32), (cx - 7, cy - 26), (cx, cy - 35), (cx + 7, cy - 26),
            (cx + 13, cy - 32), (cx + 13, cy - 22)], rgb("#ffcf33"))
    p.oval(cx, cy - 29, 2.2, 2.2, rgb("#ff4f6d"), ink=False)
    # face
    if mood == "dizzy":
        for ex in (cx + 4, cx + 14):
            p.line([(ex - 3, cy - 6), (ex + 3, cy)], INK, 1.8)
            p.line([(ex + 3, cy - 6), (ex - 3, cy)], INK, 1.8)
        for i in range(3):
            p.star(cx - 10 + i * 10, cy - 40, 3.5, rgb("#ffd23a"))
    else:
        p.eye(cx + 4, cy - 3, 3.0, 4.2, 1.0)
        p.eye(cx + 14, cy - 3, 2.6, 3.8, 1.0)
        if mood == "angry":
            p.line([(cx, cy - 11), (cx + 8, cy - 8)], INK, 2)
            p.line([(cx + 18, cy - 10), (cx + 11, cy - 8)], INK, 2)
    p.oval(cx + 5, cy + 7, 7, 3, rgb("#f4f4f4"))
    p.oval(cx + 14, cy + 7, 6, 3, rgb("#f4f4f4"))
    p.done(name)


def kings():
    king_bombo("kingbombo_1", 1); king_bombo("kingbombo_2", -1)
    king_bombo("kingbombo_angry", 0.5, "angry"); king_bombo("kingbombo_dizzy", 0, "dizzy")


def chompy(name, bite=False):
    """A big iron ball with teeth, on a chain."""
    p = Pen()
    cx, cy = 32, 50
    p.oval(cx, cy, 25, 24, rgb("#2b2f3c"))
    p.oval(cx - 9, cy - 11, 7, 4, rgb("#5a6070"), ink=False)
    if bite:
        p.poly([(cx + 2, cy - 4), (cx + 26, cy - 14), (cx + 26, cy + 16), (cx + 2, cy + 6)], rgb("#a8243a"))
        for i in range(4):
            p.poly([(cx + 6 + i * 5, cy - 6 - i * 2), (cx + 9 + i * 5, cy + 1 - i), (cx + 12 + i * 5, cy - 8 - i * 2)], rgb("#ffffff"), ink=False)
            p.poly([(cx + 6 + i * 5, cy + 7 + i * 2), (cx + 9 + i * 5, cy + 1 + i), (cx + 12 + i * 5, cy + 9 + i * 2)], rgb("#ffffff"), ink=False)
    else:
        p.line([(cx + 4, cy + 6), (cx + 24, cy + 4)], INK, 2.4)
        for i in range(4):
            p.poly([(cx + 6 + i * 5, cy + 5), (cx + 8.5 + i * 5, cy + 10), (cx + 11 + i * 5, cy + 5)], rgb("#ffffff"))
    p.eye(cx + 8, cy - 10, 5, 5.5, 1.6)
    p.done(name)


def spiky(name, step=0.0):
    """A red shell covered in white spikes (don't stomp it!)."""
    p = Pen()
    cx, cy = 32, 60
    for s_ in (-1, 1):
        p.oval(cx + s_ * 10 + step * s_ * 3, 73, 6, 4, rgb("#ffcf8a"))
    p.oval(cx + 16, cy + 4, 7, 7, rgb("#ffcf8a"))
    p.eye(cx + 18, cy + 2, 2.2, 3, 0.8)
    for i in range(5):
        a = math.pi + math.pi * (i + 0.5) / 5
        x, y = cx + math.cos(a) * 17, cy + math.sin(a) * 15
        p.poly([(x - 4, y + 2), (cx + math.cos(a) * 27, cy + math.sin(a) * 25), (x + 4, y + 2)], rgb("#ffffff"))
    p.d.chord(p._b(cx - 18, cy - 16, cx + 18, cy + 16), 180, 360, fill=rgb("#e8413b"), outline=INK, width=int(LW * SS))
    p.rect(cx - 19, cy - 1, cx + 19, cy + 4, rgb("#ffe8c8"), r=2)
    p.done(name)


def bat(name, flap=0.0, hang=False):
    """A little purple bat."""
    p = Pen()
    cx, cy = 32, (40 if not hang else 30)
    if hang:
        p.oval(cx, cy, 10, 14, rgb("#5b3a8a"))
        p.line([(cx - 3, cy - 14), (cx - 3, cy - 20)], INK, 2)
        p.line([(cx + 3, cy - 14), (cx + 3, cy - 20)], INK, 2)
        p.oval(cx - 4, cy + 4, 2, 1.4, INK, ink=False)
        p.oval(cx + 4, cy + 4, 2, 1.4, INK, ink=False)
        p.done(name)
        return
    for s_ in (-1, 1):
        y_ = cy - 6 - flap * 8
        p.poly([(cx + s_ * 6, cy - 2), (cx + s_ * 28, y_), (cx + s_ * 22, cy + 4), (cx + s_ * 14, cy + 2), (cx + s_ * 10, cy + 6)], rgb("#5b3a8a"))
    p.oval(cx, cy, 10, 10, rgb("#7a52b0"))
    for s_ in (-1, 1):
        p.poly([(cx + s_ * 3, cy - 8), (cx + s_ * 8, cy - 18), (cx + s_ * 9, cy - 6)], rgb("#7a52b0"))
    p.eye(cx - 3, cy - 1, 2.4, 3.0, 0.6)
    p.eye(cx + 4, cy - 1, 2.4, 3.0, 0.6)
    p.poly([(cx - 2, cy + 5), (cx - 1, cy + 8), (cx, cy + 5)], rgb("#ffffff"), ink=False)
    p.poly([(cx + 2, cy + 5), (cx + 3, cy + 8), (cx + 4, cy + 5)], rgb("#ffffff"), ink=False)
    p.done(name)


def mummy(name, step=0.0):
    """A wobbly bandaged mummy with an arm out."""
    p = Pen()
    cx = 30
    BAND, LINE = rgb("#ece2c6"), rgb("#bfb08a")
    for a in (step, -step):
        p.limb(cx, 54, cx + math.sin(a) * 8, 72, 7, BAND)
    p.rect(cx - 10, 30, cx + 10, 56, BAND, r=4)
    for y in (35, 41, 47, 52):
        p.line([(cx - 9, y), (cx + 9, y + 2)], LINE, 1.4)
    p.limb(cx + 4, 36, cx + 22, 38 + step * 3, 6, BAND)
    p.oval(cx + 1, 20, 12, 12, BAND)
    p.line([(cx - 10, 16), (cx + 12, 19)], LINE, 1.4)
    p.line([(cx - 10, 26), (cx + 12, 23)], LINE, 1.4)
    p.oval(cx + 3, 20, 3.4, 3.4, rgb("#1e1a14"), ink=False)
    p.oval(cx + 9, 20, 3.0, 3.0, rgb("#1e1a14"), ink=False)
    p.oval(cx + 3.6, 19.6, 1.3, 1.3, rgb("#ffe14a"), ink=False)
    p.oval(cx + 9.4, 19.6, 1.2, 1.2, rgb("#ffe14a"), ink=False)
    p.line([(cx - 8, 54), (cx - 16, 66)], BAND, 2)   # loose bandage
    p.done(name)


def roller(name, spin=0.0):
    """A rolling snowball with an angry face."""
    p = Pen()
    cx, cy = 32, 52
    p.oval(cx, cy, 23, 23, rgb("#f4f8ff"))
    for i in range(5):
        a = spin + i * 1.25
        p.oval(cx + math.cos(a) * 14, cy + math.sin(a) * 14, 3, 2, rgb("#d4e2f2"), ink=False)
    p.eye(cx + 6, cy - 5, 3.2, 4.2, 1.2)
    p.eye(cx + 15, cy - 5, 2.8, 3.8, 1.2)
    p.line([(cx + 2, cy - 12), (cx + 9, cy - 9)], INK, 2.2)
    p.line([(cx + 13, cy - 9), (cx + 19, cy - 12)], INK, 2.2)
    p.d.arc(p._b(cx + 4, cy + 4, cx + 18, cy + 12), 200, 340, fill=INK, width=int(1.8 * SS))
    p.done(name)


def cactusman(name, throw=False):
    """A grumpy cactus with a flower hat that throws needles."""
    p = Pen()
    cx = 32
    G = rgb("#4caa5c")
    p.rect(cx - 10, 24, cx + 10, 76, G, r=9)
    for y in (32, 44, 56, 68):
        for x in (-5, 4):
            p.line([(cx + x, y), (cx + x + 2, y - 2)], rgb("#fff6c0"), 1.2)
    if throw:
        p.limb(cx + 9, 44, cx + 24, 30, 7, G)
        p.limb(cx - 9, 48, cx - 18, 40, 7, G)
    else:
        p.limb(cx + 9, 46, cx + 18, 36, 7, G)
        p.limb(cx - 9, 50, cx - 18, 42, 7, G)
    p.eye(cx - 1, 36, 2.6, 3.4, 0.9)
    p.eye(cx + 6, 36, 2.4, 3.2, 0.9)
    p.line([(cx - 4, 31), (cx + 2, 33)], INK, 2)
    p.line([(cx + 4, 33), (cx + 9, 31)], INK, 2)
    p.d.arc(p._b(cx - 2, 42, cx + 8, 48), 200, 340, fill=INK, width=int(1.6 * SS))
    for i in range(5):
        a = i * math.tau / 5
        p.oval(cx + math.cos(a) * 4, 21 + math.sin(a) * 4, 3.4, 3.4, rgb("#ff7aa8"))
    p.oval(cx, 21, 2.2, 2.2, rgb("#ffd23a"), ink=False)
    p.done(name)


def bumpo(name, step=0.0, angry=False):
    """BUMPO: a round purple ball with gold bull horns and red boots. He shoves!"""
    p = Pen()
    cx, cy = 32, 50
    lean = 3 if angry else 0
    for s_ in (-1, 1):
        p.oval(cx + s_ * 9 + step * s_ * 3, 73, 8, 5, rgb("#e8413b"))
    p.poly([(cx - 12, cy - 12), (cx - 25, cy - 27), (cx - 5, cy - 17)], rgb("#ffd23a"))
    p.poly([(cx + 12 + lean, cy - 12), (cx + 27 + lean, cy - 27), (cx + 5 + lean, cy - 17)], rgb("#ffd23a"))
    p.oval(cx, cy, 20, 20, rgb("#6a4fc0"))
    p.oval(cx - 8, cy - 10, 6, 4, rgb("#9a84e0"), ink=False)
    p.oval(cx + 9 + lean, cy + 7, 8, 6, rgb("#ffb8a0"))
    p.oval(cx + 6 + lean, cy + 7, 1.3, 1.6, INK, ink=False)
    p.oval(cx + 12 + lean, cy + 7, 1.3, 1.6, INK, ink=False)
    p.eye(cx + 3 + lean, cy - 5, 3.4, 4.4, 0.9)
    p.eye(cx + 13 + lean, cy - 5, 3.0, 4.0, 0.9)
    p.line([(cx - 3 + lean, cy - 13), (cx + 7 + lean, cy - 9)], INK, 2.6)
    p.line([(cx + 19 + lean, cy - 12), (cx + 11 + lean, cy - 9)], INK, 2.6)
    if angry:
        p.star(cx - 20, cy - 4, 5, rgb("#ffffff"))
    p.done(name)


def snoozy(name, mode="sleep"):
    """SNOOZY: a big red spotted flower on a stalk. Asleep (eyes shut), awake, or biting."""
    p = Pen()
    cx = 32
    G = rgb("#3fae4a")
    p.limb(cx, 76, cx, 46, 6, G)
    p.poly([(cx, 70), (cx - 20, 62), (cx - 6, 74)], rgb("#4cc85a"))
    p.poly([(cx, 70), (cx + 20, 62), (cx + 6, 74)], rgb("#4cc85a"))
    hy = 34 if mode == "sleep" else 28
    p.oval(cx, hy, 21, 19, rgb("#e8413b"))
    for sx, sy, r in ((-12, -8, 4), (10, -10, 4.5), (-2, -14, 3), (15, 2, 3)):
        p.oval(cx + sx, hy + sy, r, r, rgb("#ffffff"), ink=False)
    if mode == "bite":
        p.oval(cx + 2, hy + 9, 16, 9, rgb("#7a1420"))
        p.oval(cx + 2, hy + 3, 17, 4, rgb("#fff3dc"))
        p.oval(cx + 2, hy + 16, 15, 3.6, rgb("#fff3dc"))
        for tx in (-8, 0, 8):
            p.poly([(cx + tx, hy + 5), (cx + tx + 3, hy + 11), (cx + tx + 6, hy + 5)], rgb("#ffffff"))
    else:
        p.oval(cx + 2, hy + 10, 16, 5, rgb("#fff3dc"))
    if mode == "sleep":
        p.line([(cx - 9, hy - 1), (cx - 2, hy)], INK, 2.2)
        p.line([(cx + 5, hy), (cx + 12, hy - 1)], INK, 2.2)
    else:
        p.eye(cx - 5, hy - 3, 3.0, 4.0, 0.8)
        p.eye(cx + 8, hy - 3, 3.0, 4.0, 0.8)
        p.line([(cx - 10, hy - 9), (cx - 2, hy - 6)], INK, 2.4)
        p.line([(cx + 14, hy - 9), (cx + 6, hy - 6)], INK, 2.4)
    p.done(name)


def peeper(name, dizzy=False):
    """PEEPER: a big eyeball on a short purple stalk. Dizzy: a spiral instead of a pupil."""
    p = Pen()
    cx, cy = 32, 40
    p.poly([(cx - 8, 76), (cx - 5, 60), (cx + 5, 60), (cx + 8, 76)], rgb("#7a4fc0"))
    p.oval(cx, cy - 2, 25, 25, rgb("#9a6fe0"))
    p.oval(cx, cy, 23, 23, rgb("#fdfdff"))
    if dizzy:
        for r, c in ((15, "#3f8fff"), (11, "#fdfdff"), (7, "#3f8fff"), (3, "#fdfdff")):
            p.oval(cx + (15 - r) * 0.3, cy, r, r, rgb(c), ink=(r == 15))
    else:
        p.oval(cx, cy + 1, 13, 13, rgb("#3f8fff"))
        p.oval(cx, cy + 1, 6.5, 6.5, rgb("#14142a"), ink=False)
        p.oval(cx + 4, cy - 4, 2.6, 2.6, rgb("#ffffff"), ink=False)
    p.done(name)


def thumper(name, angry=False):
    """THUMPER: a grumpy stone block with spikes underneath. It slams down on you."""
    S, D = rgb("#8f97a3"), rgb("#6a7280")
    p = Pen(72, 72)
    for sx in (16, 36, 56):
        p.poly([(sx - 7, 58), (sx, 70), (sx + 7, 58)], D)
    p.rect(6, 8, 66, 60, S, r=4)
    p.rect(4, 6, 68, 14, D, r=3)
    p.rect(4, 54, 68, 62, D, r=3)
    p.eye(25, 28, 5.0, 6.0, 0.6)
    p.eye(47, 28, 5.0, 6.0, 0.6)
    p.line([(16, 18), (31, 23 if angry else 21)], INK, 3.4)
    p.line([(56, 18), (41, 23 if angry else 21)], INK, 3.4)
    p.rect(22, 40, 50, 49, rgb("#2a2030"), r=2)
    for tx in (25, 33, 41):
        p.rect(tx, 41, tx + 6, 46, rgb("#ffffff"), r=1, ink=False)
    p.done(name)


def slabby(name, mode="stand"):
    """SLABBY: a grumpy stone slab on two little feet. 'tip' leans, 'down' lies flat on its face."""
    S, D = rgb("#a3a8b0"), rgb("#7c828b")
    if mode == "down":
        p = Pen(96, 40)
        p.rect(6, 18, 90, 34, S, r=3)
        p.rect(4, 16, 16, 36, D, r=2)
        for x in (30, 52, 70):
            p.line([(x, 22), (x + 6, 26)], D, 2)
        p.rect(78, 30, 94, 37, D, r=2)
        for x in (20, 86):   # dust
            p.oval(x, 35, 5, 3, rgb("#e6e0d4"), ink=False)
        p.done(name)
        return
    p = Pen(72, 96)
    cx = 36
    lean = 5 if mode == "tip" else 0
    p.rect(cx - 17, 84, cx - 4, 92, D, r=2)
    p.rect(cx + 4, 84, cx + 17, 92, D, r=2)
    p.poly([(cx - 20 + lean, 14), (cx + 20 + lean, 14), (cx + 20, 86), (cx - 20, 86)], S)
    p.poly([(cx - 22 + lean, 10), (cx + 22 + lean, 10), (cx + 21 + lean, 18), (cx - 21 + lean, 18)], D)
    for x, y in ((-12, 74), (11, 62), (-13, 26), (10, 28)):
        p.line([(cx + x, y), (cx + x + 5, y - 3)], D, 2)
    ex = lean * 0.6
    p.eye(cx - 8 + ex, 42, 4.2, 5.2, 0.6)
    p.eye(cx + 8 + ex, 42, 4.2, 5.2, 0.6)
    p.line([(cx - 14 + ex, 33), (cx - 3 + ex, 37)], INK, 2.4)
    p.line([(cx + 14 + ex, 33), (cx + 3 + ex, 37)], INK, 2.4)
    p.rect(cx - 9 + ex * 0.5, 55, cx + 9 + ex * 0.5, 61, rgb("#2a2030"), r=1.5)
    p.rect(cx - 6 + ex * 0.5, 55, cx - 1 + ex * 0.5, 59, rgb("#ffffff"), r=0.5, ink=False)
    p.rect(cx + 1 + ex * 0.5, 55, cx + 6 + ex * 0.5, 59, rgb("#ffffff"), r=0.5, ink=False)
    p.limb(cx - 20, 52, cx - 29, 46 if mode == "tip" else 56, 6, D)
    p.limb(cx + 20, 52, cx + 29, 46 if mode == "tip" else 56, 6, D)
    p.done(name)


def foes2():
    slabby("slabby_1"); slabby("slabby_tip", "tip"); slabby("slabby_down", "down")
    bumpo("bumpo_1", 1); bumpo("bumpo_2", -1); bumpo("bumpo_angry", 0.5, angry=True)
    snoozy("snoozy_sleep"); snoozy("snoozy_1", "awake"); snoozy("snoozy_bite", "bite")
    thumper("thumper_1"); thumper("thumper_angry", angry=True)
    peeper("peeper_1"); peeper("peeper_dizzy", dizzy=True)
    buzzer("buzzer_1", 0); buzzer("buzzer_2", 1); buzzer("buzzer_dive", 0.5, dive=True)
    hopper("hopper_1"); hopper("hopper_jump", jump=True)
    boohoo("boohoo_1"); boohoo("boohoo_shy", shy=True)
    bomber("bomber_1", 1); bomber("bomber_2", -1); bomber("bomber_lit", 0.5, lit=True)
    kings()
    chompy("chompy_1"); chompy("chompy_bite", bite=True)
    spiky("spiky_1", 1); spiky("spiky_2", -1)
    bat("bat_hang", hang=True); bat("bat_1", 0); bat("bat_2", 1)
    mummy("mummy_1", 0.4); mummy("mummy_2", -0.4)
    roller("roller_1", 0); roller("roller_2", 0.6)
    cactusman("cactusman_1"); cactusman("cactusman_throw", throw=True)

# ---------------------------------------------------------------- bosses: Kraglings, King Krag, Dry Krag (Jr.)
BOSS_LOOK = {
    "zippo": dict(skin="#f2c95a", shell="#3fae4a", hair="mohawk", hc="#3fa0ff", extra=["bandana"]),
    "rocko": dict(skin="#e9b850", shell="#2f8a3c", hair="none", hc="", extra=["spikes", "brows"]),
    "maestro": dict(skin="#f2c95a", shell="#3fae4a", hair="wild", hc="#a9e2ff", extra=["wand"]),
    "glamma": dict(skin="#f6cf6a", shell="#ff6fb0", hair="bow", hc="#ff3d8f", extra=["rings", "lashes"]),
    "bruto": dict(skin="#e0a84a", shell="#4f7f3a", hair="none", hc="", extra=["brows", "jaw"]),
    "specs": dict(skin="#f2c95a", shell="#3fae4a", hair="rainbow", hc="", extra=["glasses", "wand"]),
    "tiny": dict(skin="#f6d26c", shell="#3fae4a", hair="tuft", hc="#ff8c2a", extra=["tooth"]),
    "kingkrag": dict(skin="#efb24a", shell="#2f8a3c", hair="mane", hc="#e8413b", extra=["spikes", "horns", "brows", "cuffs"]),
    "drykrag": dict(skin="#ece6d2", shell="#8a8e96", hair="mane", hc="#9aa3ad", extra=["spikes", "horns", "bone"]),
    "wonderkrag": dict(skin="#efb24a", shell="#8a5bc4", hair="rainbow", hc="", extra=["spikes", "horns", "brows", "cuffs"]),
    "toykrag": dict(skin="#ffcf6a", shell="#e8413b", hair="tuft", hc="#3f8fff", extra=["key", "brows"]),
    "crystalkrag": dict(skin="#b8c8ff", shell="#3fc8e8", hair="mane", hc="#9ff2ff", extra=["crystals", "horns", "brows"]),
    "stonekrag": dict(skin="#c9c2b0", shell="#7a8088", hair="mane", hc="#4fae5a", extra=["spikes", "horns", "brows", "cuffs"]),
    "bullkrag": dict(skin="#c9603a", shell="#3a2c3a", hair="mane", hc="#ffb02e", extra=["spikes", "horns", "brows", "cuffs"]),
    "bouncekrag": dict(skin="#efb24a", shell="#3ab0ff", hair="none", hc="", extra=["bouncecrown", "spikes", "brows", "cuffs"]),
    "popcornkrag": dict(skin="#efb24a", shell="#7a3ac8", hair="none", hc="", extra=["popcornhat", "spikes", "brows", "cuffs"]),
    "tacokrag": dict(skin="#efb24a", shell="#e8642e", hair="none", hc="", extra=["tacohat", "spikes", "brows", "cuffs"]),
    "foghornkrag": dict(skin="#6ab04a", shell="#2f5f8a", hair="none", hc="", extra=["lighthousehat", "spikes", "brows", "cuffs"]),
    "plungerkrag": dict(skin="#efb24a", shell="#4ac0e8", hair="none", hc="", extra=["plungerhat", "spikes", "brows", "cuffs"]),
    "noodlekrag": dict(skin="#efb24a", shell="#d8502a", hair="none", hc="", extra=["noodlehat", "spikes", "brows", "cuffs"]),
    "burgerkrag": dict(skin="#efb24a", shell="#2fb8b0", hair="none", hc="", extra=["burgerhat", "spikes", "brows", "cuffs"]),
    "tikikrag": dict(skin="#efb24a", shell="#26b0a0", hair="none", hc="", extra=["tikimask", "spikes", "brows", "cuffs"]),
    "blossomkrag": dict(skin="#8ad04a", shell="#ff6aa8", hair="none", hc="", extra=["petalhat", "spikes", "brows", "cuffs"]),
    "snowballkrag": dict(skin="#efb24a", shell="#4ab0e0", hair="none", hc="", extra=["bobblehat", "spikes", "brows", "cuffs"]),
    "golferkrag": dict(skin="#efb24a", shell="#f2f2ea", hair="none", hc="", extra=["golfcap", "spikes", "brows", "cuffs"]),
    "stormkrag": dict(skin="#efb24a", shell="#3a6ab8", hair="none", hc="", extra=["umbrellahat", "spikes", "brows", "cuffs"]),
    "sockkrag": dict(skin="#efb24a", shell="#2aa8c8", hair="none", hc="", extra=["sockhat", "spikes", "brows", "cuffs"]),
    "chomperkrag": dict(skin="#efb24a", shell="#2fa84a", hair="none", hc="", extra=["chomphat", "spikes", "brows", "cuffs"]),
    "megabombkrag": dict(skin="#6ab04a", shell="#2a3a8a", hair="none", hc="", extra=["bombhelmet", "spikes", "brows", "cuffs"]),
    "teacherkrag": dict(skin="#6ab04a", shell="#e8413b", hair="none", hc="", extra=["pencilhat", "spikes", "brows", "cuffs"]),
    "shopkrag": dict(skin="#6ab04a", shell="#3a8ae8", hair="none", hc="", extra=["shophat", "spikes", "brows", "cuffs"]),
    "wafflekrag": dict(skin="#6ab04a", shell="#d89a4a", hair="none", hc="", extra=["wafflehat", "spikes", "brows", "cuffs"]),
    "frogkrag": dict(skin="#6ab04a", shell="#4aa83a", hair="none", hc="", extra=["froghat", "spikes", "brows", "cuffs"]),
    "gumballkrag": dict(skin="#6ab04a", shell="#ff6ab4", hair="none", hc="", extra=["gumcap", "spikes", "brows", "cuffs"]),
    "pilotkrag": dict(skin="#6ab04a", shell="#3a6ae8", hair="none", hc="", extra=["pilotcap", "spikes", "brows", "cuffs"]),
    "kittykrag": dict(skin="#6ab04a", shell="#f48ab8", hair="none", hc="", extra=["catears", "spikes", "brows", "cuffs"]),
    "owlkrag": dict(skin="#6ab04a", shell="#3a4a8a", hair="none", hc="", extra=["owlhood", "spikes", "brows", "cuffs"]),
    "rainbowkrag": dict(skin="#6ab04a", shell="#c88aff", hair="none", hc="", extra=["beaniecap", "spikes", "brows", "cuffs"]),
    "chocokrag": dict(skin="#6ab04a", shell="#8a5a3a", hair="none", hc="", extra=["chocohat", "spikes", "brows", "cuffs"]),
    "pixelkrag": dict(skin="#6ab04a", shell="#e8413b", hair="none", hc="", extra=["gamerheadset", "spikes", "brows", "cuffs"]),
    "astrokrag": dict(skin="#6ab04a", shell="#8a5aff", hair="none", hc="", extra=["spacehelmet", "spikes", "brows", "cuffs"]),
    "subkrag": dict(skin="#6ab04a", shell="#3ab8e8", hair="none", hc="", extra=["divehelmet", "spikes", "brows", "cuffs"]),
    "coasterkrag": dict(skin="#efb24a", shell="#ff8ac0", hair="none", hc="", extra=["ridehelmet", "spikes", "brows", "cuffs"]),
    "magickrag": dict(skin="#6ab04a", shell="#a85ae8", hair="none", hc="", extra=["magictop", "spikes", "brows", "cuffs"]),
    "bookkrag": dict(skin="#efb24a", shell="#3a6ae8", hair="none", hc="", extra=["bookcap", "spikes", "brows", "cuffs"]),
    "elfkrag": dict(skin="#efb24a", shell="#4a9a3a", hair="none", hc="", extra=["elfhat", "spikes", "brows", "cuffs"]),
    "bearkrag": dict(skin="#efb24a", shell="#8a5a2a", hair="none", hc="", extra=["bearhat", "spikes", "brows", "cuffs"]),
    "speedkrag": dict(skin="#efb24a", shell="#e8413b", hair="none", hc="", extra=["racehelmet", "spikes", "brows", "cuffs"]),
    "robberkrag": dict(skin="#efb24a", shell="#3a3f4f", hair="none", hc="", extra=["robberhat", "spikes", "brows", "cuffs"]),
    "puppykrag": dict(skin="#efb24a", shell="#c99a5a", hair="none", hc="", extra=["puppyhat", "spikes", "brows", "cuffs"]),
    "unicornkrag": dict(skin="#efb24a", shell="#c88aff", hair="none", hc="", extra=["unicornhat", "spikes", "brows", "cuffs"]),
    "bakerkrag": dict(skin="#efb24a", shell="#d89a50", hair="none", hc="", extra=["bakerhat", "spikes", "brows", "cuffs"]),
    "squirrelkrag": dict(skin="#efb24a", shell="#a8692e", hair="none", hc="", extra=["squirrelhat", "spikes", "brows", "cuffs"]),
    "diggerkrag": dict(skin="#efb24a", shell="#ffb02e", hair="none", hc="", extra=["diggerhat", "spikes", "brows", "cuffs"]),
    "smokykrag": dict(skin="#c9c2b0", shell="#5a5f6a", hair="mane", hc="#8a90a8", extra=["smokyhat", "spikes", "brows", "cuffs"]),
    "moviekrag": dict(skin="#efb24a", shell="#e8413b", hair="mane", hc="#ffd23a", extra=["moviehat", "spikes", "brows", "cuffs"]),
    "goopkrag": dict(skin="#8ad84a", shell="#3ac85a", hair="none", hc="", extra=["goophat", "spikes", "brows", "cuffs"]),
    "truckkrag": dict(skin="#6abf4b", shell="#3a6ae8", hair="none", hc="", extra=["truckhat", "spikes", "brows", "cuffs"]),
    "skaterkrag": dict(skin="#6abf4b", shell="#ff5ab4", hair="none", hc="", extra=["skatecap", "spikes", "brows", "cuffs"]),
    "boltkrag": dict(skin="#6abf4b", shell="#8a90a8", hair="none", hc="", extra=["robohelm", "spikes", "brows", "cuffs"]),
    "capekrag": dict(skin="#6abf4b", shell="#3a6ae8", hair="none", hc="", extra=["herocape", "spikes", "brows", "cuffs"]),
    "dragonkrag": dict(skin="#4ac070", shell="#a83aa8", hair="none", hc="", extra=["dragonwings", "spikes", "brows", "cuffs"]),
    "pharaohkrag": dict(skin="#6abf4b", shell="#3a6ae8", hair="none", hc="", extra=["pharaohhat", "spikes", "brows", "cuffs"]),
    "pizzakrag": dict(skin="#6abf4b", shell="#e8413b", hair="none", hc="", extra=["pizzahat", "spikes", "brows", "cuffs"]),
    "zorpkrag": dict(skin="#8aff8a", shell="#b48cff", hair="none", hc="", extra=["zorpears", "spikes", "brows", "cuffs"]),
    "paintkrag": dict(skin="#ffb070", shell="#5ab8ff", hair="none", hc="", extra=["beret", "spikes", "brows", "cuffs"]),
    "scoopkrag": dict(skin="#c88a50", shell="#ff9fc0", hair="none", hc="", extra=["scoophat", "spikes", "brows", "cuffs"]),
    "shroomkrag": dict(skin="#9acd5a", shell="#e8413b", hair="none", hc="", extra=["mushcap", "spikes", "brows", "cuffs"]),
    "partykrag": dict(skin="#ff9a3a", shell="#ff5aa8", hair="none", hc="", extra=["partyhat", "spikes", "brows", "cuffs"]),
    "pajamakrag": dict(skin="#6ab04a", shell="#4a5ac8", hair="none", hc="", extra=["nightcap", "spikes", "brows", "cuffs"]),
    "octokrag": dict(skin="#e86a9a", shell="#7a3a9a", hair="none", hc="#e86a9a", extra=["bandana", "brows", "cuffs"]),
    "lionkrag": dict(skin="#e8c060", shell="#a06a2a", hair="mane", hc="#e8862a", extra=["spikes", "brows", "cuffs"]),
    "wizkrag": dict(skin="#6ab04a", shell="#5a3aa0", hair="mane", hc="#fdfdf4", extra=["wizhat", "spikes", "brows", "cuffs"]),
    "farmkrag": dict(skin="#c89a5a", shell="#6e4527", hair="none", hc="", extra=["strawhat", "spikes", "brows", "cuffs"]),
    "junkkrag": dict(skin="#b8733a", shell="#8a90a0", hair="none", hc="", extra=["pothat", "spikes", "brows", "cuffs"]),
    "balloonkrag": dict(skin="#6ad0c0", shell="#ff7ab0", hair="none", hc="", extra=["balloon", "spikes", "brows", "cuffs"]),
    "ninjakrag": dict(skin="#3a3f5a", shell="#23233a", hair="none", hc="", extra=["headband", "spikes", "brows", "cuffs"]),
    "gigglekrag": dict(skin="#c86ad0", shell="#ffd23a", hair="none", hc="", extra=["jesterhat", "spikes", "brows", "cuffs"]),
    "muckykrag": dict(skin="#8a6a42", shell="#5a4226", hair="none", hc="", extra=["mudsplat", "spikes", "brows", "cuffs"]),
    "teeterkrag": dict(skin="#ff9a3a", shell="#3f6fd8", hair="none", hc="", extra=["beanie", "spikes", "brows", "cuffs"]),
    "dominokrag": dict(skin="#f4f0e0", shell="#23233a", hair="none", hc="", extra=["dominohat", "spikes", "brows", "cuffs"]),
    "hockeykrag": dict(skin="#5ab8ff", shell="#e8413b", hair="none", hc="", extra=["hockeymask", "spikes", "brows", "cuffs"]),
    "pinballkrag": dict(skin="#ff5aa8", shell="#3f5fe0", hair="none", hc="", extra=["bumpercap", "spikes", "brows", "cuffs"]),
    "knightkrag": dict(skin="#c4cede", shell="#b02a2a", hair="none", hc="", extra=["helmet", "spikes", "brows", "cuffs"]),
    "steamkrag": dict(skin="#7a8494", shell="#2e7fd8", hair="none", hc="", extra=["chimney", "spikes", "brows", "cuffs"]),
    "blazekrag": dict(skin="#ff6a2a", shell="#8a1f1f", hair="none", hc="", extra=["flames", "spikes", "brows", "cuffs"]),
    "rocketkrag": dict(skin="#ff8a4a", shell="#3f5fd0", hair="none", hc="", extra=["rockethat", "spikes", "brows", "cuffs"]),
    "clockkrag": dict(skin="#8f7bd8", shell="#d9a520", hair="none", hc="", extra=["alarm", "spikes", "brows", "cuffs"]),
    "buzzkrag": dict(skin="#ffd23e", shell="#2b2b3a", hair="none", hc="", extra=["bee", "spikes", "brows", "cuffs"]),
    "robokrag": dict(skin="#b9c2d0", shell="#5a6478", hair="none", hc="", extra=["robot", "spikes", "brows", "cuffs"]),
    "banditkrag": dict(skin="#efb24a", shell="#8a5a2e", hair="none", hc="", extra=["cowboy", "spikes", "brows", "cuffs"]),
    "champkrag": dict(skin="#efb24a", shell="#2f6fe0", hair="mohawk", hc="#fdfdff", extra=["spikes", "horns", "brows", "cuffs"]),
    "stiltkrag": dict(skin="#efb24a", shell="#e8413b", hair="tuft", hc="#3f8fff", extra=["spikes", "horns", "brows", "cuffs"]),
    "discokrag": dict(skin="#efb24a", shell="#ff4fb0", hair="rainbow", hc="", extra=["glasses", "rings", "spikes", "cuffs"]),
    "spookkrag": dict(skin="#eef0ff", shell="#8a6fd0", hair="mane", hc="#c9b8ff", extra=["spikes", "horns", "brows", "cuffs"]),
    "rexkrag": dict(skin="#6fbf4a", shell="#c9772e", hair="mohawk", hc="#e8413b", extra=["spikes", "horns", "brows", "cuffs"]),
    "captainkrag": dict(skin="#efb24a", shell="#7a2a2a", hair="mane", hc="#23252e", extra=["pirate", "spikes", "brows", "cuffs"]),
    "shadowkrag": dict(skin="#5a4a9a", shell="#1c1a3a", hair="mane", hc="#b9a8ff", extra=["spikes", "horns", "brows", "cuffs"]),
    "titankrag": dict(skin="#7fc86a", shell="#8a5a2a", hair="mane", hc="#ff7a2a", extra=["spikes", "horns", "brows", "cuffs"]),
    "boomkrag": dict(skin="#efb24a", shell="#2f5fae", hair="mane", hc="#3f8fff", extra=["fuse", "spikes", "brows", "cuffs"]),
}


def _shade(h, k):
    c = rgb(h)
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def turtle_boss(name, kind, frame):
    """A Kragling / King Krag / Dry Krag standing up, facing right (side view)."""
    L = BOSS_LOOK[kind]
    bone = "bone" in L["extra"]
    SKc, SHc = rgb(L["skin"]), rgb(L["shell"])
    DK = _shade(L["skin"], 0.75)
    BELLY = rgb("#f7ecc8") if not bone else rgb("#d8d2bd")
    p = Pen(90, 100)
    cx = 42
    if frame == "spin":   # tucked into the shell
        p.oval(cx, 72, 26, 22, SHc)
        p.oval(cx, 72, 18, 15, _shade(L["shell"], 1.18), ink=False)
        p.oval(cx, 88, 24, 6, rgb("#f7ecc8") if not bone else rgb("#c9c3b0"))
        if "spikes" in L["extra"]:
            for i in range(5):
                x = cx - 16 + i * 8
                p.poly([(x - 3.5, 56 + abs(i - 2) * 3), (x, 44 + abs(i - 2) * 3), (x + 3.5, 56 + abs(i - 2) * 3)], rgb("#ffffff"))
        for i in range(3):   # speed lines
            p.line([(cx - 40, 62 + i * 9), (cx - 30, 62 + i * 9)], rgb("#ffffff"), 2)
        p.done(name)
        return
    sw = {"1": 0.45, "2": -0.45}.get(frame, 0.0)
    # back leg, shell, body, front leg
    for a, col in ((-sw, DK), (sw, SKc)):
        fx, fy = cx + math.sin(a) * 10, 84 + math.cos(a) * 6
        p.limb(cx, 70, fx, fy, 9, col)
        p.oval(fx + 3, fy + 5, 9, 5, col)
        for t in range(3):
            p.oval(fx + 8 + t * 0.5, fy + 2.5 + t * 2.2, 1.4, 1.3, rgb("#ffffff"), ink=False)
        if col == DK:
            if "fuse" in L["extra"]:   # BOOM KRAG: a bomb fuse with a spark on top of his shell
                p.rect(cx - 20, 22, cx - 16, 40, rgb("#c49a6a"), r=1.0)
                p.oval(cx - 18, 20, 6, 6, rgb("#ffd23a"))
                p.oval(cx - 18, 20, 3, 3, rgb("#ffffff"), ink=False)
            if "key" in L["extra"]:   # a gold wind-up key sticking out of the top of the shell
                p.rect(cx - 21, 26, cx - 15, 40, rgb("#ffcf33"), r=1.5)
                p.oval(cx - 26, 24, 7, 4.5, rgb("#ffcf33"))
                p.oval(cx - 10, 24, 7, 4.5, rgb("#ffcf33"))
            p.oval(cx - 18, 60, 20, 24, SHc)   # shell on the back
            p.oval(cx - 18, 60, 14, 18, _shade(L["shell"], 1.15), ink=False)
            p.d.arc(p._b(cx - 38, 36, cx + 2, 84), 270, 90, fill=rgb("#f7ecc8") if not bone else rgb("#c9c3b0"), width=int(3.5 * SS))
            if "crystals" in L["extra"]:   # glowing crystal shards
                for i in range(5):
                    a2 = math.pi * (0.62 + i * 0.17)
                    x, y = cx - 18 + math.cos(a2) * 19, 60 + math.sin(a2) * 22
                    p.poly([(x - 3.5, y + 2), (x + math.cos(a2) * 9, y + math.sin(a2) * 9), (x + 3.5, y - 2)], rgb("#9ff2ff"))
            if "spikes" in L["extra"]:
                for i in range(4):
                    a2 = math.pi * (0.75 + i * 0.17)
                    x, y = cx - 18 + math.cos(a2) * 21, 60 + math.sin(a2) * 24
                    p.poly([(x - 3, y + 2), (x + math.cos(a2) * 9, y + math.sin(a2) * 9), (x + 3, y - 2)], rgb("#ffffff"))
            p.poly([(cx - 22, 76), (cx - 34, 86), (cx - 18, 82)], SKc)   # tail
            p.oval(cx + 2, 60, 15, 20, SKc)   # body
            p.oval(cx + 8, 62, 9, 15, BELLY)
            for i in range(3):
                p.line([(cx + 1, 54 + i * 7), (cx + 15, 54 + i * 7)], _shade("#f7ecc8", 0.75) if not bone else rgb("#8a8170"), 1.4)
    # arm
    up = frame == "attack"
    hx, hy = (cx + 18, 30) if up else (cx + 20, 60)
    p.limb(cx + 6, 48, hx, hy, 7, SKc)
    p.oval(hx, hy, 5, 5, SKc)
    if "cuffs" in L["extra"] or bone:
        p.rect(hx - 6, hy - (8 if up else -3) - 2, hx + 2, hy - (8 if up else -3) + 4, rgb("#2b2b33"), r=1.5)
    if "rings" in L["extra"]:
        p.oval((cx + 6 + hx) / 2, (48 + hy) / 2, 4.5, 4.5, rgb("#ffcf33"))
    if "wand" in L["extra"]:
        p.line([(hx, hy), (hx + 10, hy - 14)], rgb("#ffcf33"), 2.6)
        p.star(hx + 11, hy - 16, 5, rgb("#ff6fd0"))
    # head
    hy0 = 30 + (3 if frame == "hurt" else 0)
    p.oval(cx + 8, hy0, 15, 14, SKc)
    p.oval(cx + 20, hy0 + 4, 10, 8, _shade(L["skin"], 1.1))
    p.oval(cx + 26, hy0 + 1, 1.2, 1.2, INK, ink=False)
    if bone:
        p.oval(cx + 12, hy0 - 3, 4.5, 5, rgb("#1b1b24"))
        p.oval(cx + 12.5, hy0 - 3, 1.8, 1.8, rgb("#7fd8ff"), ink=False)
        for i in range(4):
            p.rect(cx + 15 + i * 3, hy0 + 9, cx + 17.5 + i * 3, hy0 + 12, rgb("#ffffff"), r=0.5)
    elif frame == "hurt":
        p.line([(cx + 9, hy0 - 6), (cx + 15, hy0)], INK, 2)
        p.line([(cx + 15, hy0 - 6), (cx + 9, hy0)], INK, 2)
    else:
        p.eye(cx + 12, hy0 - 3, 3, 4, 1.0)
    if frame == "attack" and not bone:
        p.oval(cx + 22, hy0 + 9, 5, 3.5, rgb("#7a1f2b"))
    else:
        p.d.arc(p._b(cx + 14, hy0 + 4, cx + 28, hy0 + 11), 20, 140, fill=INK, width=int(1.6 * SS))
    if "tooth" in L["extra"]:
        p.rect(cx + 20, hy0 + 9, cx + 23, hy0 + 13, rgb("#ffffff"), r=0.5)
    if "jaw" in L["extra"]:
        p.oval(cx + 16, hy0 + 11, 10, 5, _shade(L["skin"], 0.9))
    if "brows" in L["extra"]:
        p.line([(cx + 7, hy0 - 10), (cx + 17, hy0 - 6)], INK if kind != "kingkrag" else rgb(L["hc"]), 3)
    if "lashes" in L["extra"]:
        p.line([(cx + 14, hy0 - 7), (cx + 17, hy0 - 10)], INK, 1.4)
    if "glasses" in L["extra"]:
        p.oval(cx + 12, hy0 - 3, 5.5, 5.5, (0, 0, 0, 0))
        p.line([(cx + 17, hy0 - 3), (cx + 22, hy0 - 2)], INK, 1.6)
    if "bandana" in L["extra"]:
        p.rect(cx - 7, hy0 - 6, cx + 21, hy0 - 1, rgb("#e8413b"), r=1.5)
    if "bouncecrown" in L["extra"]:   # BOUNCE KRAG: a big puffy blow-up crown: a fat stripy band, puffy points with balls on top (his eyes stay clear)
        PC = [rgb("#e8413b"), rgb("#3a8ae8"), rgb("#4ac05a"), rgb("#ff6aa8"), rgb("#ffd23a")]
        for k in range(5):
            px = cx - 6 + k * 7
            p.oval(px, hy0 - 18, 4.2, 6.2, PC[k])
            p.oval(px, hy0 - 25.5, 2.8, 2.8, PC[(k + 2) % 5])
            p.oval(px - 1.4, hy0 - 19.5, 1.1, 2.2, rgb("#ffffff"), ink=False)
        for k in range(8):
            p.oval(cx - 7 + k * 4.2, hy0 - 12, 2.9, 3.4, rgb("#e8413b") if k % 2 == 0 else rgb("#ffd23a"))
    if "popcornhat" in L["extra"]:   # POPCORN KRAG: a giant red and white striped popcorn tub on his head, overflowing with popcorn
        RED, WH, PC, BU = rgb("#e8413b"), rgb("#fdfdf4"), rgb("#fff6dc"), rgb("#ffe27a")
        bx, by0, by1 = cx + 8, hy0 - 9, hy0 - 17
        p.poly([(bx - 11, by0), (bx + 11, by0), (bx + 14, by1), (bx - 14, by1)], WH)
        for k in range(0, 9, 2):
            t0, t1 = -1 + k * 2 / 9, -1 + (k + 1) * 2 / 9
            p.poly([(bx + 11 * t0, by0), (bx + 11 * t1, by0), (bx + 14 * t1, by1), (bx + 14 * t0, by1)], RED, ink=False)
        p.line([(bx - 11, by0), (bx + 11, by0), (bx + 14, by1), (bx - 14, by1), (bx - 11, by0)], INK, 2.2)
        for dx, dy, r in [(-11, -1, 3.2), (-5.5, -2.5, 3.6), (0, -3, 3.8), (5.5, -2.5, 3.6), (11, -1, 3.2), (-8, -5, 3.2), (-2.5, -6, 3.4), (3, -6, 3.4), (8.5, -4.5, 3), (0.5, -8, 2.8)]:
            p.oval(bx + dx, by1 + dy, r, r * 0.9, BU if dx in (-5.5, 8.5) else PC)
    if "tacohat" in L["extra"]:   # TACO KRAG: a giant crunchy taco on his head like a hat (a golden shell, round side down, with lettuce, tomato and cheese poking out the top)
        SH, SD, LET, LED, TOM, CHS = rgb("#f2c14e"), rgb("#d8962e"), rgb("#6ad04a"), rgb("#3f9a2e"), rgb("#e8413b"), rgb("#ffb02e")
        for k in range(6):
            p.line([(cx - 5 + k * 5, hy0 - 19), (cx - 6 + k * 5 + (k % 3) * 2, hy0 - 27)], CHS, 2)
        p.poly([(cx - 9 + k * 2.15, hy0 - 19 - (3.5 if k % 2 else 1.5)) for k in range(16)] + [(cx + 25, hy0 - 18), (cx - 9, hy0 - 18)], LET)
        p.line([(cx - 9 + k * 2.15, hy0 - 19 - (3.5 if k % 2 else 1.5)) for k in range(16)], LED, 1)
        for k in range(4):
            p.oval(cx - 3 + k * 7, hy0 - 23, 2.4, 2, TOM, ink=False)
        p.poly([(cx + 8 + 17 * math.cos(math.pi * t / 20.0), hy0 - 19 + 11 * math.sin(math.pi * t / 20.0)) for t in range(21)], SH)
        for dx, dy in [(-8, -16), (-2, -12), (4, -15), (10, -11), (14, -16), (-5, -10), (7, -13)]:
            p.oval(cx + 8 + dx, hy0 + dy, 1.3, 0.9, SD, ink=False)
    if "lighthousehat" in L["extra"]:   # FOGHORN KRAG: a red and white striped lighthouse for a tall hat
        RED, WH, ROCK, LAMP, DARK, BEAM = rgb("#e8413b"), rgb("#fdfdf4"), rgb("#8a8e96"), rgb("#fff07a"), rgb("#2a2f3a"), rgb("#ffe98a")
        p.poly([(cx + 10, hy0 - 20), (cx + 21, hy0 - 22.5), (cx + 21, hy0 - 17.5)], BEAM, ink=False)
        p.poly([(cx + 6, hy0 - 20), (cx - 5, hy0 - 22.5), (cx - 5, hy0 - 17.5)], BEAM, ink=False)
        p.poly([(cx + 1.5, hy0 - 8), (cx + 14.5, hy0 - 8), (cx + 12, hy0 - 17), (cx + 4, hy0 - 17)], RED)
        p.poly([(cx + 2.1, hy0 - 11), (cx + 13.9, hy0 - 11), (cx + 13.3, hy0 - 13), (cx + 2.7, hy0 - 13)], WH, ink=False)
        p.poly([(cx + 3.4, hy0 - 15), (cx + 12.6, hy0 - 15), (cx + 12.1, hy0 - 16.6), (cx + 3.9, hy0 - 16.6)], WH, ink=False)
        p.rect(cx + 2, hy0 - 18.5, cx + 14, hy0 - 17, DARK, r=0)
        p.rect(cx + 4.5, hy0 - 22, cx + 11.5, hy0 - 18, DARK, r=0, ink=False)
        p.rect(cx + 5.5, hy0 - 21.3, cx + 10.5, hy0 - 18.6, LAMP, r=0, ink=False)
        p.oval(cx + 8, hy0 - 22, 4.2, 1.6, RED)
    if "plungerhat" in L["extra"]:   # PLUNGER KRAG: a giant red plunger stuck on his head like a hat (red rubber cup, tall wooden handle, red knob), a bit tipped over
        PR, PD, PW, PK = rgb("#e8413b"), rgb("#b8282b"), rgb("#e0a868"), rgb("#c88a4a")
        p.poly([(cx + 5, hy0 - 15), (cx + 9.5, hy0 - 15), (cx - 1.5, hy0 - 26), (cx - 5, hy0 - 23)], PW)
        p.oval(cx - 4, hy0 - 25.5, 3.6, 3.2, PR)
        dome = [(cx + 7 + 14 * math.cos(math.pi + math.pi * t / 20.0), hy0 - 9 + 10 * math.sin(math.pi + math.pi * t / 20.0)) for t in range(21)]
        p.poly(dome, PR)
        p.oval(cx + 7, hy0 - 9, 15.5, 2.6, PD)
        p.oval(cx + 2, hy0 - 14, 2.5, 1.6, rgb("#ffb0b0"), ink=False)
    if "noodlehat" in L["extra"]:   # NOODLE KRAG: a plate heaped with spaghetti, tomato sauce and a meatball on his head, noodles hanging down like hair (his eyes stay clear)
        ND, NDD = rgb("#f2d27a"), rgb("#c8962e")
        wav = [0, 1.4, 1.8, 0.8, -0.6, -1.2, -0.4, 0.9, 1.5, 0.6]
        for k in range(3):
            x0 = cx - 11 + k * 3.6
            pts = [(x0 + wav[(j + k * 3) % 10], hy0 - 12 + j * 2.6) for j in range(7 + k)]
            p.line(pts, INK, 4.4)
            p.line(pts, ND, 2.6)
        p.oval(cx + 8, hy0 - 12.5, 18.5, 3.4, rgb("#3a8ae8"))
        p.oval(cx + 8, hy0 - 13.6, 17, 2.6, rgb("#fdfdf4"), ink=False)
        p.oval(cx + 8, hy0 - 18, 14, 5.5, ND)
        for k in range(4):
            p.line([(cx - 2 + k * 5, hy0 - 15.5 - (k % 2) * 3), (cx + 1 + k * 5, hy0 - 20 + (k % 2)), (cx + 4 + k * 5, hy0 - 16 - (k % 2) * 2)], NDD, 1.3)
        p.oval(cx + 8, hy0 - 22.5, 8, 3, rgb("#e8413b"))
        p.oval(cx + 8, hy0 - 26.5, 5.5, 5, rgb("#8a4a2a"))
        p.oval(cx + 6.5, hy0 - 28, 1.2, 1, rgb("#6a3a20"), ink=False)
        p.oval(cx + 10, hy0 - 25, 1.2, 1, rgb("#6a3a20"), ink=False)
        p.oval(cx + 10, hy0 - 31.5, 3.5, 1.6, rgb("#4aa83a"))
    if "burgerhat" in L["extra"]:   # BURGER KRAG: a giant burger on his head (sesame bun, patty, cheese, lettuce)
        BUN, PAT, CH, LET = rgb("#f0b058"), rgb("#7a4426"), rgb("#ffc82a"), rgb("#5ec04a")
        p.oval(cx + 8, hy0 - 12, 15, 3.2, rgb("#e8a850"))
        p.line([(cx - 8 + k * 4, hy0 - 15.5 + (k % 2) * 1.6) for k in range(9)], LET, 3)
        p.oval(cx + 8, hy0 - 16.5, 16.5, 3, PAT)
        p.poly([(cx - 7, hy0 - 19.5), (cx + 23, hy0 - 19.5), (cx + 20, hy0 - 15), (cx + 12, hy0 - 18), (cx + 6, hy0 - 14), (cx, hy0 - 18), (cx - 5, hy0 - 15.5)], CH)
        p.oval(cx + 8, hy0 - 24, 15, 7.5, BUN)
        for dx, dy in [(-3, -27), (3, -29), (9, -27.5), (15, -29), (19, -25.5), (0, -23.5), (12, -24)]:
            p.oval(cx + 8 + dx - 6, hy0 + dy, 1.4, 0.9, rgb("#fffbe8"), ink=False)
    if "tikimask" in L["extra"]:   # TIKI KRAG: a big smiling carved wooden tiki mask headdress with green leaves on top
        WD, DK, LG, LD = rgb("#c08040"), rgb("#5a2a18"), rgb("#4ec04a"), rgb("#2f9a3a")
        for k in range(5):
            a = -1.1 + k * 0.55
            x0, y0 = cx + 8, hy0 - 23
            x1, y1 = x0 + math.sin(a) * 13, y0 - math.cos(a) * 8
            p.line([(x0, y0), (x1, y1)], INK, 5 + LW * 2)
            p.line([(x0, y0), (x1, y1)], LG if k % 2 == 0 else LD, 5)
        p.rect(cx - 1, hy0 - 25, cx + 17, hy0 - 10, WD, r=2)
        p.rect(cx - 2, hy0 - 13, cx + 18, hy0 - 9, rgb("#26b0a0"), r=1)
        p.rect(cx - 2, hy0 - 26, cx + 18, hy0 - 23, rgb("#ffd23a"), r=1)
        for ex in (cx + 4, cx + 12):
            p.oval(ex, hy0 - 19, 2.8, 2.3, rgb("#fdfdf4"))
            p.oval(ex + 0.4, hy0 - 19, 1.2, 1.2, INK, ink=False)
        p.rect(cx + 7, hy0 - 19, cx + 9, hy0 - 16, rgb("#9a6230"), r=0.5, ink=False)
        p.oval(cx + 8, hy0 - 14.8, 5.5, 1.9, DK)
        p.rect(cx + 4, hy0 - 16, cx + 12, hy0 - 15.2, rgb("#fdfdf4"), r=0, ink=False)
        p.oval(cx + 1.5, hy0 - 15.5, 1.4, 1.0, rgb("#ff8a6a"), ink=False)
        p.oval(cx + 14.5, hy0 - 15.5, 1.4, 1.0, rgb("#ff8a6a"), ink=False)
        p.oval(cx + 19, hy0 - 12, 3, 3, rgb("#ff6ab4"))
        p.oval(cx + 19, hy0 - 12, 1.2, 1.2, rgb("#ffd23a"), ink=False)
    if "petalhat" in L["extra"]:   # BLOSSOM KRAG: a giant sunflower round his face: yellow and orange petals all round (none over his snout or chin)
        hx, hyc = cx + 8, hy0
        for k in range(9):
            a = math.radians(-60 - k * 24)
            for r0, r1, w, col in ((13.5, 26, 4.6, rgb("#ffd23a")), (13.5, 21, 3.4, rgb("#ff9a2a"))):
                ca, sa = math.cos(a), math.sin(a)
                if col == rgb("#ff9a2a"):
                    ca, sa = math.cos(a - math.radians(12)), math.sin(a - math.radians(12))
                tx, ty = -sa, ca
                pts = [(hx + ca * r0 + tx * w * 0.5, hyc + sa * r0 + ty * w * 0.5), (hx + ca * (r0 + r1) / 2 + tx * w, hyc + sa * (r0 + r1) / 2 + ty * w),
                       (hx + ca * r1, hyc + sa * r1), (hx + ca * (r0 + r1) / 2 - tx * w, hyc + sa * (r0 + r1) / 2 - ty * w), (hx + ca * r0 - tx * w * 0.5, hyc + sa * r0 - ty * w * 0.5)]
                p.poly(pts, col)
        p.poly([(cx - 2, hy0 + 11), (cx - 12, hy0 + 15), (cx - 3, hy0 + 16)], rgb("#3aa83a"))
    if "bobblehat" in L["extra"]:   # SNOWBALL KRAG: a big red knitted bobble hat with white stripes, a ribbed white cuff, a giant fluffy pompom and an earflap with a tassel
        HR, HW, HD = rgb("#e8413b"), rgb("#fdfdf4"), rgb("#c8ccd8")
        p.poly([(cx - 6, hy0 - 9), (cx - 7, hy0 + 2), (cx - 1, hy0 + 2), (cx + 0, hy0 - 9)], HR)
        p.line([(cx - 4, hy0 + 2), (cx - 4, hy0 + 8)], HW, 1.6)
        p.oval(cx - 4, hy0 + 9.5, 2.6, 2.6, HW)
        dome = [(cx + 6 + 14 * math.cos(math.pi * t / 20.0), hy0 - 12 - 13 * math.sin(math.pi * t / 20.0)) for t in range(21)]
        p.poly(dome, HR)
        p.rect(cx - 6.5, hy0 - 18, cx + 18.5, hy0 - 15.5, HW, r=0, ink=False)
        p.rect(cx - 3, hy0 - 22.2, cx + 15, hy0 - 19.8, HW, r=0, ink=False)
        p.rect(cx - 10, hy0 - 15, cx + 22, hy0 - 8.5, HW, r=2.5)
        for k in range(8):
            x = cx - 7 + k * 4
            p.line([(x, hy0 - 14), (x, hy0 - 9.5)], HD, 1.0)
        p.oval(cx + 6, hy0 - 28, 6.5, 6, HW)
        for a, b in [(-4.5, -30.5), (4.5, -31), (0.5, -33.5)]:
            p.oval(cx + 6 + a, hy0 + b, 2.6, 2.6, HW, ink=False)
    if "golfcap" in L["extra"]:   # GOLFER KRAG: a blue and white chequered golf cap with a short brim, a red pompom and a tiny golf flag
        GB, GW, GD, GR, GY = rgb("#3a6ae8"), rgb("#fdfdf4"), rgb("#23336a"), rgb("#e8413b"), rgb("#ffd23a")
        p.line([(cx - 5, hy0 - 15), (cx - 9, hy0 - 26)], INK, 2 + LW * 2)
        p.line([(cx - 5, hy0 - 15), (cx - 9, hy0 - 26)], GW, 2)
        p.poly([(cx - 9, hy0 - 26), (cx - 20, hy0 - 23.5), (cx - 8.2, hy0 - 20)], GY)
        p.rect(cx - 8, hy0 - 19, cx + 22, hy0 - 7, GB, r=6)
        for i in range(6):
            for j in range(2):
                if (i + j) % 2 == 0:
                    p.rect(cx - 6 + i * 4.6, hy0 - 18 + j * 5, cx - 6 + (i + 1) * 4.6, hy0 - 13 + j * 5, GW, r=0, ink=False)
        p.rect(cx - 8, hy0 - 9, cx + 22, hy0 - 6, GD, r=1)
        p.oval(cx + 26, hy0 - 7, 7, 2.5, GD)
        p.oval(cx + 7, hy0 - 23, 4.5, 4.5, GR)
    if "umbrellahat" in L["extra"]:   # STORM KRAG: a big red and white striped umbrella on his head as a hat (wavy edge, yellow knob, two raindrops)
        UR, UW, UY, UB = rgb("#e8413b"), rgb("#fdfdf4"), rgb("#ffd23a"), rgb("#6ac8ff")
        ux, uy, urx, ury = cx + 7, hy0 - 11, 23, 12
        p.rect(ux - 1.2, uy - 2, ux + 1.2, hy0 + 1, rgb("#8a5a2a"), r=0)
        dome = [(ux + urx * math.cos(math.pi + math.pi * t / 24.0), uy + ury * math.sin(math.pi + math.pi * t / 24.0)) for t in range(25)]
        p.poly(dome, UR)
        for w in range(1, 6, 2):
            a0, a1 = math.pi + math.pi * w / 6.0, math.pi + math.pi * (w + 1) / 6.0
            wedge = [(ux, uy)] + [(ux + (urx - 1.2) * math.cos(a0 + (a1 - a0) * t / 6.0), uy + (ury - 1.2) * math.sin(a0 + (a1 - a0) * t / 6.0)) for t in range(7)]
            p.poly(wedge, UW, ink=False)
        for k in range(6):
            p.oval(ux - urx + 3.8 + k * (2 * urx - 7.6) / 5.0, uy + 0.5, 3.8, 2.2, UR if k % 2 == 0 else UW)
        p.oval(ux, uy - ury - 0.5, 2.4, 2.4, UY)
        p.oval(ux - urx - 2, uy + 7, 2.2, 3.4, UB, ink=False)
        p.oval(ux + urx + 2, uy + 11, 2.2, 3.4, UB, ink=False)
    if "sockhat" in L["extra"]:   # SOCK KRAG: a giant floppy striped sock on his head (purple cuff, yellow heel and toe) and green stink lines
        SW, SP, SY, SG = rgb("#fdfdf4"), rgb("#8a5bc4"), rgb("#ffd23a"), rgb("#5ab832")
        sock = [(cx + 2, hy0 - 10), (cx - 2, hy0 - 18.5), (cx + 17, hy0 - 19), (cx + 26, hy0 - 14)]
        p.line(sock, INK, 10 + LW * 2)
        p.line(sock, SW, 10)
        for a, b in [((cx + 3.9, hy0 - 16.5), (cx - 4.1, hy0 - 12.7)), ((cx + 5.5, hy0 - 23.1), (cx + 5.5, hy0 - 14.3)),
                     ((cx + 11.5, hy0 - 23.1), (cx + 11.5, hy0 - 14.3)), ((cx + 22.7, hy0 - 20.8), (cx + 18.5, hy0 - 13.1))]:
            p.line([a, b], SP, 2.6)
        p.oval(cx - 3.2, hy0 - 20.4, 4.8, 4.8, SY)
        p.oval(cx + 26.5, hy0 - 13.5, 5.5, 5.5, SY)
        p.poly([(cx + 8, hy0 - 14.9), (cx + 10.6, hy0 - 9.5), (cx - 3, hy0 - 3.1), (cx - 5.6, hy0 - 8.5)], SP)
        for k in (-1.5, -0.5, 0.5, 1.5):
            x, y = cx + 2.5 + k * 3.1, hy0 - 9 - k * 1.45
            p.line([(x + 0.85, y + 1.8), (x - 0.85, y - 1.8)], rgb("#6a3ba4"), 1.2)
        for k in range(2):
            x0, y0 = cx + 34 + k * 5, hy0 - 8 - k * 3
            p.line([(x0, y0), (x0 + 2, y0 - 3), (x0, y0 - 6), (x0 + 2, y0 - 9)], SG, 1.8)
    if "chomphat" in L["extra"]:   # CHOMPER KRAG: a big red spotted biting plant head with a friendly toothy grin and leaves
        p.poly([(cx + 2, hy0 - 15), (cx - 9, hy0 - 19), (cx - 16, hy0 - 13), (cx - 3, hy0 - 11)], rgb("#3aa83a"))
        p.poly([(cx + 9, hy0 - 15), (cx + 17, hy0 - 21), (cx + 24, hy0 - 18), (cx + 14, hy0 - 12.5)], rgb("#3aa83a"))
        hb = p._b(cx - 10, hy0 - 27, cx + 16, hy0 - 11.5)
        p.d.pieslice(hb, 318, 42, fill=rgb("#8a2232"))
        p.d.pieslice(hb, 42, 318, fill=rgb("#e8413b"), outline=INK, width=int(LW * SS))
        for sgn in (-1, 1):   # white teeth along both lips
            dx, dy = math.cos(math.radians(42)) * 13, sgn * math.sin(math.radians(42)) * 7.75
            ln = math.hypot(dx, dy)
            ux, uy = dx / ln, dy / ln
            for t in (0.52, 0.75, 0.96):
                bx, by = cx + 3 + dx * t, hy0 - 19.25 + dy * t
                p.poly([(bx - ux * 1.25, by - uy * 1.25), (bx + ux * 1.25, by + uy * 1.25), (bx + sgn * uy * 2.3, by - sgn * ux * 2.3)], rgb("#fdfdf4"), ink=False)
        for sx, sy, r in ((-6, -4, 2.4), (0, -5.5, 2.0), (-9, 1.5, 1.6), (-3, 2.5, 1.8), (5, -4.5, 1.4)):
            p.oval(cx + 3 + sx, hy0 - 19.25 + sy, r, r * 0.8, rgb("#fdfdf4"), ink=False)
    if "bombhelmet" in L["extra"]:   # MEGA BOMB KRAG: a giant blue bomb on his head with a lit fuse
        p.oval(cx + 7, hy0 - 10, 16, 10, rgb("#2a4ac8"))
        p.oval(cx + 12, hy0 - 14, 3, 2, rgb("#8ab8ff"), ink=False)
        p.rect(cx + 4, hy0 - 22, cx + 10, hy0 - 18, rgb("#6a6a7a"))
        p.rect(cx + 6, hy0 - 26, cx + 8, hy0 - 22, rgb("#a86a3a"), ink=False)
        p.oval(cx + 7, hy0 - 27, 3, 3, rgb("#ffd23a"))
    if "pencilhat" in L["extra"]:   # TEACHER KRAG: a giant yellow pencil lying on his head
        p.rect(cx - 6, hy0 - 12, cx + 20, hy0 - 4, rgb("#ffd23a"), r=1)
        p.rect(cx - 12, hy0 - 12, cx - 6, hy0 - 4, rgb("#ff8ac8"), r=2)
        p.poly([(cx + 20, hy0 - 12), (cx + 29, hy0 - 8), (cx + 20, hy0 - 4)], rgb("#f8d89a"))
        p.rect(cx - 6, hy0 - 9, cx + 20, hy0 - 7, rgb("#e8b020"), ink=False)
    if "shophat" in L["extra"]:   # SHOPPER KRAG: a red shopping basket on his head
        p.rect(cx - 6, hy0 - 18, cx + 20, hy0 - 4, rgb("#e8413b"), r=2)
        p.rect(cx - 6, hy0 - 13, cx + 20, hy0 - 11, rgb("#c8281e"), ink=False)
        p.rect(cx - 6, hy0 - 8, cx + 20, hy0 - 6, rgb("#c8281e"), ink=False)
        p.rect(cx - 2, hy0 - 24, cx + 16, hy0 - 21, rgb("#6a6a7a"), r=1)
        p.rect(cx - 2, hy0 - 22, cx + 1, hy0 - 17, rgb("#6a6a7a"))
        p.rect(cx + 13, hy0 - 22, cx + 16, hy0 - 17, rgb("#6a6a7a"))
    if "wafflehat" in L["extra"]:   # WAFFLE KRAG: a stack of waffles with a pat of butter
        p.rect(cx - 6, hy0 - 10, cx + 20, hy0 - 4, rgb("#d89a4a"), r=2)
        p.rect(cx - 6, hy0 - 16, cx + 20, hy0 - 10, rgb("#e8b060"), r=2)
        p.rect(cx - 6, hy0 - 22, cx + 20, hy0 - 16, rgb("#d89a4a"), r=2)
        p.rect(cx + 3, hy0 - 27, cx + 11, hy0 - 22, rgb("#ffe680"), r=1)
    if "froghat" in L["extra"]:   # FROG KRAG: a green frog hat with big round eyes on top
        p.rect(cx - 8, hy0 - 14, cx + 22, hy0 - 4, rgb("#5ec04a"), r=6)
        p.oval(cx + 1, hy0 - 17, 6, 6, rgb("#5ec04a"))
        p.oval(cx + 14, hy0 - 17, 6, 6, rgb("#5ec04a"))
        p.oval(cx + 1, hy0 - 17, 4, 4, rgb("#fdfdf4"), ink=False)
        p.oval(cx + 14, hy0 - 17, 4, 4, rgb("#fdfdf4"), ink=False)
        p.oval(cx + 2, hy0 - 17, 2, 2, rgb("#23233a"), ink=False)
        p.oval(cx + 15, hy0 - 17, 2, 2, rgb("#23233a"), ink=False)
    if "gumcap" in L["extra"]:   # GUMBALL KRAG: a pink cap with a big gum bubble on top
        p.rect(cx - 8, hy0 - 14, cx + 22, hy0 - 4, rgb("#ff6ab4"), r=6)
        p.oval(cx + 7, hy0 - 22, 10, 9, rgb("#ff8ac8"))
        p.oval(cx + 10, hy0 - 25, 3, 3, rgb("#ffd8ec"), ink=False)
        p.oval(cx - 2, hy0 - 8, 2, 2, rgb("#ffd23a"), ink=False)
        p.oval(cx + 7, hy0 - 8, 2, 2, rgb("#3a8ae8"), ink=False)
        p.oval(cx + 16, hy0 - 8, 2, 2, rgb("#5ec04a"), ink=False)
    if "pilotcap" in L["extra"]:   # PILOT KRAG: a brown pilot cap with yellow goggles
        p.rect(cx - 8, hy0 - 16, cx + 22, hy0 - 4, rgb("#8a5a3a"), r=6)
        p.rect(cx - 8, hy0 - 8, cx + 22, hy0 - 5, rgb("#3a3a4a"), r=1)
        p.oval(cx + 2, hy0 - 8, 5, 5, rgb("#ffd23a"))
        p.oval(cx + 13, hy0 - 8, 5, 5, rgb("#ffd23a"))
        p.oval(cx + 2, hy0 - 8, 3, 3, rgb("#8ad8ff"), ink=False)
        p.oval(cx + 13, hy0 - 8, 3, 3, rgb("#8ad8ff"), ink=False)
    if "catears" in L["extra"]:   # KITTY KRAG: a pink headband with pointy cat ears
        p.rect(cx - 6, hy0 - 15, cx + 20, hy0 - 12, rgb("#f48ab8"), r=1)
        p.poly([(cx - 4, hy0 - 13), (cx, hy0 - 28), (cx + 5, hy0 - 14)], rgb("#f48ab8"))
        p.poly([(cx + 11, hy0 - 14), (cx + 16, hy0 - 28), (cx + 20, hy0 - 13)], rgb("#f48ab8"))
        p.poly([(cx - 1, hy0 - 15), (cx + 1, hy0 - 23), (cx + 3, hy0 - 15)], rgb("#fdfdf4"), ink=False)
        p.poly([(cx + 13, hy0 - 15), (cx + 15, hy0 - 23), (cx + 18, hy0 - 15)], rgb("#fdfdf4"), ink=False)
    if "owlhood" in L["extra"]:   # OWL KRAG: a brown owl hood with ear tufts and a big yellow owl eye
        p.oval(cx + 6, hy0 - 10, 15, 8, rgb("#8a5a3a"))
        p.poly([(cx - 6, hy0 - 14), (cx - 2, hy0 - 28), (cx + 2, hy0 - 16)], rgb("#6a4a2a"))
        p.poly([(cx + 12, hy0 - 16), (cx + 16, hy0 - 29), (cx + 20, hy0 - 14)], rgb("#6a4a2a"))
        p.oval(cx + 10, hy0 - 11, 4, 4, rgb("#ffd23a"))
        p.oval(cx + 10, hy0 - 11, 1.6, 1.6, rgb("#23233a"))
    if "beaniecap" in L["extra"]:   # RAINBOW KRAG: a rainbow striped propeller cap
        p.oval(cx + 7, hy0 - 13, 14, 7, rgb("#e8413b"))
        p.rect(cx - 4, hy0 - 15, cx + 18, hy0 - 12, rgb("#ffd23a"), r=0, ink=False)
        p.rect(cx - 1, hy0 - 18, cx + 15, hy0 - 15, rgb("#5ec04a"), r=0, ink=False)
        p.rect(cx + 3, hy0 - 19, cx + 11, hy0 - 18, rgb("#3a8ae8"), r=0, ink=False)
        p.rect(cx + 6, hy0 - 28, cx + 8, hy0 - 20, rgb("#b8bcc8"), r=0)
        p.oval(cx + 7, hy0 - 28, 9, 2, rgb("#e8413b"))
    if "chocohat" in L["extra"]:   # CHOCO KRAG: a tall chocolate top hat with a pink band
        p.rect(cx - 8, hy0 - 12, cx + 22, hy0 - 9, rgb("#4a2a10"), r=0)
        p.rect(cx - 1, hy0 - 27, cx + 15, hy0 - 11, rgb("#6a3a1a"), r=0)
        p.rect(cx - 1, hy0 - 17, cx + 15, hy0 - 13, rgb("#f48ab8"), r=0)
        p.oval(cx + 7, hy0 - 29, 3, 3, rgb("#e8413b"))
    if "gamerheadset" in L["extra"]:   # PIXEL KRAG: a black gamer headset with a red ear cup and a mic
        p.oval(cx + 4, hy0 - 14, 13, 4, rgb("#23233a"))
        p.oval(cx - 2, hy0 - 2, 5, 7, rgb("#e8413b"))
        p.oval(cx - 2, hy0 - 2, 2, 2, rgb("#3ae86a"))
        p.rect(cx - 1, hy0 + 5, cx + 20, hy0 + 7, rgb("#23233a"), r=0)
        p.oval(cx + 21, hy0 + 6, 3, 3, rgb("#4a4a5a"))
    if "spacehelmet" in L["extra"]:   # ASTRO KRAG: a white space helmet with a blue visor and an antenna
        p.oval(cx + 7, hy0 - 10, 12, 8, rgb("#fdfdf4"))
        p.rect(cx + 12, hy0 - 26, cx + 14, hy0 - 16, rgb("#b8bcc8"), r=0)
        p.oval(cx + 13, hy0 - 27, 3, 3, rgb("#e8413b"))
        p.oval(cx + 15, hy0 - 8, 4, 4, rgb("#8ad8ff"))
    if "divehelmet" in L["extra"]:   # SUB KRAG: a brass diving helmet rim and a top valve
        p.oval(cx + 7, hy0 - 10, 12, 8, rgb("#c8963a"))
        p.rect(cx + 4, hy0 - 22, cx + 10, hy0 - 16, rgb("#c8963a"))
        p.oval(cx + 15, hy0 - 8, 4, 4, rgb("#8ad8ff"))
    if "ridehelmet" in L["extra"]:   # COASTER KRAG: a round red ride helmet with a yellow stripe and goggles
        p.oval(cx + 7, hy0 - 3, 13, 9, rgb("#e8413b"))
        p.rect(cx + 4, hy0 - 12, cx + 9, hy0 + 2, rgb("#ffd23a"), r=0)
        p.rect(cx + 8, hy0 + 2, cx + 22, hy0 + 6, rgb("#8ad8ff"))
    if "magictop" in L["extra"]:   # MAGICIAN KRAG: a tall black top hat with a red band
        p.rect(cx - 6, hy0 - 5, cx + 20, hy0 - 2, rgb("#23233a"))
        p.rect(cx - 1, hy0 - 22, cx + 15, hy0 - 4, rgb("#23233a"))
        p.rect(cx - 1, hy0 - 9, cx + 15, hy0 - 6, rgb("#e8413b"))
    if "bookcap" in L["extra"]:   # BOOKWORM KRAG: a square graduation cap with a gold tassel
        p.rect(cx - 2, hy0 - 10, cx + 16, hy0 - 3, rgb("#23233a"))
        p.poly([(cx - 10, hy0 - 12), (cx + 7, hy0 - 18), (cx + 24, hy0 - 12), (cx + 7, hy0 - 6)], rgb("#23233a"))
        p.rect(cx + 20, hy0 - 12, cx + 22, hy0 - 2, rgb("#ffd23a"), r=0)
    if "elfhat" in L["extra"]:   # ELF KRAG: a pointy green elf hat with a red band and a white pompom
        p.poly([(cx - 5, hy0 - 6), (cx + 19, hy0 - 6), (cx + 2, hy0 - 26)], rgb("#4a9a3a"))
        p.rect(cx - 6, hy0 - 7, cx + 20, hy0 - 3, rgb("#e8413b"))
        p.oval(cx + 2, hy0 - 27, 3, 3, rgb("#fdfdf4"))
    if "bearhat" in L["extra"]:   # BEAR KRAG: a brown bear hood with round ears
        p.oval(cx + 7, hy0 - 9, 12, 7, rgb("#8a5a2a"))
        p.oval(cx - 2, hy0 - 16, 4, 4, rgb("#8a5a2a"))
        p.oval(cx + 16, hy0 - 16, 4, 4, rgb("#8a5a2a"))
    if "racehelmet" in L["extra"]:   # SPEEDY KRAG: a red racing helmet with a white stripe
        p.oval(cx + 7, hy0 - 10, 12, 8, rgb("#e8413b"))
        p.rect(cx + 5, hy0 - 18, cx + 9, hy0 - 3, rgb("#fdfdf4"))
    if "robberhat" in L["extra"]:   # ROBBER KRAG: a striped beanie
        p.oval(cx + 7, hy0 - 10, 11, 6, rgb("#23233a"))
        p.rect(cx - 4, hy0 - 7, cx + 18, hy0 - 4, rgb("#fdfdf4"))
        p.oval(cx + 7, hy0 - 17, 3, 3, rgb("#fdfdf4"))
    if "puppyhat" in L["extra"]:   # PUPPY KRAG: floppy puppy ears
        p.oval(cx - 3, hy0 + 6, 5, 11, rgb("#8a5a2a"))
    if "unicornhat" in L["extra"]:   # UNICORN KRAG: a golden horn and a rainbow mane
        p.poly([(cx + 3, hy0 - 2), (cx + 11, hy0 - 2), (cx + 9, hy0 - 22)], rgb("#ffd23a"))
        for k, c in enumerate(["#ff4a4a", "#ffd23a", "#5ec04a", "#3a8ae8"]):
            p.oval(cx - 4 - k * 2, hy0 + k * 5, 4, 4, rgb(c))
    if "bakerhat" in L["extra"]:   # BAKER KRAG: a tall white chef's hat
        p.rect(cx - 1, hy0 - 14, cx + 15, hy0 - 4, rgb("#fdfdf4"))
        p.oval(cx + 7, hy0 - 16, 11, 6, rgb("#fdfdf4"))
        p.rect(cx - 1, hy0 - 6, cx + 15, hy0 - 4, rgb("#e8413b"))
    if "squirrelhat" in L["extra"]:   # SQUIRREL KRAG: squirrel ears and an acorn cap
        p.oval(cx - 1, hy0 - 13, 4, 7, rgb("#a8692e"))
        p.oval(cx + 15, hy0 - 13, 4, 7, rgb("#a8692e"))
        p.oval(cx + 7, hy0 - 8, 8, 4, rgb("#6a4a2a"))
    if "diggerhat" in L["extra"]:   # DIGGER KRAG: a yellow hard hat
        p.oval(cx + 7, hy0 - 12, 11, 6, rgb("#ffd23a"))
        p.rect(cx - 6, hy0 - 8, cx + 21, hy0 - 5, rgb("#ffd23a"))
    if "smokyhat" in L["extra"]:   # SMOKY KRAG: grey smoke puffs round his head
        p.oval(cx + 2, hy0 + 1, 4, 3, rgb("#9aa3ad"))
        p.oval(cx + 8, hy0 - 1, 5, 3, rgb("#9aa3ad"))
        p.oval(cx + 14, hy0 + 1, 4, 3, rgb("#9aa3ad"))
    if "moviehat" in L["extra"]:   # MOVIE KRAG: big dark sunglasses
        p.oval(cx + 5, hy0 + 6, 3, 2, rgb("#23233a"))
        p.oval(cx + 11, hy0 + 6, 3, 2, rgb("#23233a"))
    if "goophat" in L["extra"]:   # GOOP KRAG: a blob of green goop on his head
        p.oval(cx + 8, hy0 + 1, 9, 4, rgb("#7ef04a"))
        p.oval(cx + 3, hy0 + 4, 2, 3, rgb("#7ef04a"))
        p.oval(cx + 13, hy0 + 4, 2, 3, rgb("#7ef04a"))
    if "truckhat" in L["extra"]:   # TRUCK KRAG: blue racing goggles
        p.oval(cx + 5, hy0 + 6, 3, 3, rgb("#6ad8ff"))
        p.oval(cx + 11, hy0 + 6, 3, 3, rgb("#6ad8ff"))
    if "skatecap" in L["extra"]:   # SKATER KRAG: a blue cap on his head
        p.oval(cx + 7, hy0 + 2, 6, 3, rgb("#6ad8ff"))
    if "robohelm" in L["extra"]:   # BOLT KRAG: a blue light on his robot helmet
        p.oval(cx + 7, hy0 + 3, 4, 4, rgb("#6ad8ff"))
    if "herocape" in L["extra"]:   # CAPE KRAG: a gold star on his forehead
        p.oval(cx + 7, hy0 + 3, 4, 4, rgb("#ffd23a"))
    if "dragonwings" in L["extra"]:   # DRAGON KRAG: two little gold horns
        for dx in (-3, 13):
            p.poly([(cx + dx, hy0 + 1), (cx + dx + 4, hy0 + 1), (cx + dx + 2 + (-2 if dx < 0 else 2), hy0 - 9)], rgb("#ffd23a"))
    if "pharaohhat" in L["extra"]:   # PHARAOH KRAG: a striped gold and blue headdress
        p.poly([(cx - 4, hy0 + 6), (cx + 18, hy0 + 6), (cx + 16, hy0 - 6), (cx - 2, hy0 - 6)], rgb("#ffd23a"))
        for k in range(3):
            p.poly([(cx - 4 + k * 0, hy0 + 2 - k * 4), (cx + 18, hy0 + 2 - k * 4), (cx + 18, hy0 + 1 - k * 4), (cx - 4, hy0 + 1 - k * 4)], rgb("#3a6ae8"))
    if "pizzahat" in L["extra"]:   # PIZZA KRAG: a tall puffy white chef's hat
        p.poly([(cx - 1, hy0 + 2), (cx + 15, hy0 + 2), (cx + 15, hy0 - 8), (cx - 1, hy0 - 8)], rgb("#fdfdf4"))
        p.oval(cx + 7, hy0 - 12, 11, 7, rgb("#fdfdf4"))
    if "zorpears" in L["extra"]:   # ZORP KRAG: two alien antennae with glowing balls
        for dx in (-5, 9):
            p.poly([(cx + 7 + dx * 0.5, hy0), (cx + 8 + dx * 0.5, hy0), (cx + 8 + dx, hy0 - 12), (cx + 7 + dx, hy0 - 12)], rgb("#8aff8a"))
            p.oval(cx + 7.5 + dx, hy0 - 14, 3, 3, rgb("#fff4a8"))
    if "beret" in L["extra"]:   # PAINT KRAG: a floppy red artist's beret
        p.oval(cx + 9, hy0 - 4, 14, 5, rgb("#e8413b"))
        p.oval(cx + 11, hy0 - 10, 1.5, 2.5, rgb("#e8413b"))
    if "scoophat" in L["extra"]:   # SCOOP KRAG: a scoop of ice cream with hot fudge and a cherry
        p.oval(cx + 7, hy0 - 6, 14, 9, rgb("#fff0e0"))
        p.oval(cx + 7, hy0 - 10, 11, 4, rgb("#6a3a1a"), ink=False)
        p.oval(cx + 7, hy0 - 17, 3.5, 3.5, rgb("#e8413b"))
    if "mushcap" in L["extra"]:   # SHROOM KRAG: a big red mushroom cap with white spots
        p.oval(cx + 7, hy0 - 6, 17, 8, rgb("#e8413b"))
        for dx, dy in [(-6, -7), (3, -10), (12, -8), (19, -5), (-1, -3)]:
            p.oval(cx + 7 + dx * 0.8, hy0 - 6 + dy * 0.6, 2.5, 2, rgb("#fdfdf4"), ink=False)
    if "partyhat" in L["extra"]:   # PARTY KRAG: a pointy striped party hat with a fluffy pompom
        p.poly([(cx - 2, hy0 - 8), (cx + 16, hy0 - 8), (cx + 9, hy0 - 24)], rgb("#5ab8ff"))
        p.poly([(cx + 1, hy0 - 12), (cx + 14, hy0 - 12), (cx + 12, hy0 - 16), (cx + 3, hy0 - 16)], rgb("#ffd23a"), ink=False)
        p.oval(cx + 10, hy0 - 25, 4, 4, rgb("#ff5aa8"))
    if "nightcap" in L["extra"]:   # PAJAMA KRAG: a floppy striped nightcap with a white pompom
        p.poly([(cx - 4, hy0 - 9), (cx + 20, hy0 - 9), (cx + 6, hy0 - 22), (cx - 16, hy0 - 16)], rgb("#4a5ac8"))
        p.poly([(cx + 2, hy0 - 12), (cx + 10, hy0 - 13), (cx + 3, hy0 - 19)], rgb("#ffd23a"), ink=False)
        p.rect(cx - 6, hy0 - 11, cx + 22, hy0 - 5, rgb("#fdfdf4"), r=3)
        p.oval(cx - 17, hy0 - 16, 5, 5, rgb("#fdfdf4"))
    if "wizhat" in L["extra"]:   # WIZARD KRAG: a tall pointy purple hat with gold stars
        p.rect(cx - 10, hy0 - 10, cx + 24, hy0 - 4, rgb("#5a3aa0"), r=3)
        p.poly([(cx - 3, hy0 - 9), (cx + 17, hy0 - 9), (cx + 2, hy0 - 40)], rgb("#5a3aa0"))
        p.rect(cx + 2, hy0 - 24, cx + 8, hy0 - 18, rgb("#ffd23a"), r=1, ink=False)
        p.rect(cx + 7, hy0 - 16, cx + 13, hy0 - 10, rgb("#ffd23a"), r=1, ink=False)
    if "strawhat" in L["extra"]:   # FARMER KRAG: a big floppy straw hat with a red band
        p.rect(cx - 1, hy0 - 20, cx + 15, hy0 - 8, rgb("#e8c860"), r=2)
        p.rect(cx - 1, hy0 - 13, cx + 15, hy0 - 9, rgb("#e8413b"), r=0)
        p.rect(cx - 14, hy0 - 11, cx + 28, hy0 - 4, rgb("#e8c860"), r=3)
    if "pothat" in L["extra"]:   # JUNK KRAG: an old tin pot for a helmet, with a bent spring on top
        p.rect(cx - 2, hy0 - 16, cx + 16, hy0 - 7, rgb("#8a90a0"), r=2)
        p.rect(cx + 15, hy0 - 13, cx + 22, hy0 - 11, rgb("#6a7080"), r=1)
        p.rect(cx + 4, hy0 - 22, cx + 9, hy0 - 16, rgb("#c4cede"), r=1)
    if "balloon" in L["extra"]:   # BALLOON KRAG: a big red party balloon on a string, tied to his shell
        p.rect(cx - 21, hy0 - 6, cx - 19, hy0 + 14, rgb("#fdfdf4"), r=0)
        p.oval(cx - 20, hy0 - 18, 10, 12, rgb("#e8413b"))
        p.oval(cx - 23, hy0 - 22, 2, 3, rgb("#ffd0d0"))
    if "headband" in L["extra"]:   # NINJA KRAG: a red headband with two tails flying behind
        p.rect(cx - 2, hy0 - 14, cx + 15, hy0 - 7, rgb("#e8413b"), r=1)
        p.rect(cx - 12, hy0 - 18, cx - 2, hy0 - 11, rgb("#e8413b"), r=1)
        p.rect(cx - 11, hy0 - 10, cx - 2, hy0 - 3, rgb("#e8413b"), r=1)
    if "jesterhat" in L["extra"]:   # GIGGLE KRAG: a two-pointed jester hat with a bell on each point
        p.rect(cx - 2, hy0 - 7, cx + 16, hy0 - 4, rgb("#ffd23a"), r=1)
        p.rect(cx - 4, hy0 - 16, cx + 5, hy0 - 7, rgb("#e8413b"), r=3)
        p.rect(cx + 9, hy0 - 16, cx + 18, hy0 - 7, rgb("#3f6fd8"), r=3)
        p.oval(cx - 4, hy0 - 18, 2, 2, rgb("#ffd23a"))
        p.oval(cx + 18, hy0 - 18, 2, 2, rgb("#ffd23a"))
    if "mudsplat" in L["extra"]:   # MUCKY KRAG: a blob of mud on his head, and a rubber duck stuck in it
        p.oval(cx + 7, hy0 - 7, 10, 4, rgb("#5a4226"))
        p.oval(cx + 15, hy0 - 3, 2, 3, rgb("#5a4226"))
        p.oval(cx - 1, hy0 - 4, 2, 3, rgb("#5a4226"))
        p.oval(cx + 7, hy0 - 13, 4, 3, rgb("#ffd23a"))
        p.oval(cx + 9, hy0 - 17, 3, 3, rgb("#ffd23a"))
        p.rect(cx + 12, hy0 - 17, cx + 14, hy0 - 16, rgb("#ff7a2e"), r=0, ink=False)
    if "beanie" in L["extra"]:   # TEETER KRAG: a striped beanie with a little propeller
        p.oval(cx + 7, hy0 - 8, 9, 5, rgb("#ff5a4a"))
        p.rect(cx - 2, hy0 - 7, cx + 16, hy0 - 5, rgb("#ffd23a"), r=0, ink=False)
        p.rect(cx + 6, hy0 - 17, cx + 7, hy0 - 13, rgb("#23233a"), r=0, ink=False)
        p.rect(cx, hy0 - 19, cx + 14, hy0 - 17, rgb("#3f6fd8"), r=1)
    if "dominohat" in L["extra"]:   # DOMINO KRAG: a domino standing on his head
        p.rect(cx + 1, hy0 - 26, cx + 13, hy0 - 6, rgb("#fdfdf4"), r=2)
        p.rect(cx + 2, hy0 - 17, cx + 12, hy0 - 16, rgb("#23233a"), r=0, ink=False)
        p.oval(cx + 5, hy0 - 22, 1, 1, rgb("#23233a"))
        p.oval(cx + 9, hy0 - 20, 1, 1, rgb("#23233a"))
        p.oval(cx + 7, hy0 - 11, 1, 1, rgb("#23233a"))
    if "hockeymask" in L["extra"]:   # HOCKEY KRAG: a white goalie helmet with a red stripe
        p.rect(cx - 4, hy0 - 13, cx + 18, hy0 - 5, rgb("#fdfdff"), r=4)
        p.rect(cx + 5, hy0 - 15, cx + 9, hy0 - 5, rgb("#e8413b"), r=1)
        p.rect(cx - 4, hy0 - 7, cx + 18, hy0 - 5, rgb("#9aa3b0"), r=0, ink=False)
    if "bumpercap" in L["extra"]:   # PINBALL KRAG: a red bumper for a hat
        p.rect(cx + 1, hy0 - 12, cx + 13, hy0 - 6, rgb("#f4f6ff"), r=2)
        p.rect(cx - 5, hy0 - 19, cx + 19, hy0 - 11, rgb("#e8413b"), r=4)
        p.rect(cx - 5, hy0 - 13, cx + 19, hy0 - 11, rgb("#ffd23a"), r=0, ink=False)
        p.oval(cx + 7, hy0 - 20, 3, 3, rgb("#fdfdff"))
    if "helmet" in L["extra"]:   # KNIGHT KRAG: a helmet with a gold band and a red plume
        p.rect(cx - 4, hy0 - 12, cx + 18, hy0 - 5, rgb("#9aa3b0"), r=3)
        p.rect(cx - 4, hy0 - 7, cx + 18, hy0 - 5, rgb("#ffd23a"), r=0, ink=False)
        p.rect(cx - 2, hy0 - 20, cx + 4, hy0 - 12, rgb("#e8413b"), r=2)
    if "chimney" in L["extra"]:   # STEAM KRAG: a driver's cap and a chimney
        p.rect(cx - 2, hy0 - 10, cx + 16, hy0 - 6, rgb("#2e7fd8"), r=1)
        p.rect(cx + 4, hy0 - 22, cx + 10, hy0 - 10, rgb("#23233a"), r=1)
        p.rect(cx + 3, hy0 - 25, cx + 11, hy0 - 22, rgb("#ffd23a"), r=1)
    if "flames" in L["extra"]:   # BLAZE KRAG: a crown of flames
        for k6, hh6 in enumerate((6, 9, 12, 9, 6)):
            fx6 = cx - 1 + k6 * 4
            p.rect(fx6, hy0 - 8 - hh6, fx6 + 3, hy0 - 6, rgb("#ff8a2a"), r=1)
            p.rect(fx6 + 1, hy0 - 6 - hh6 // 2, fx6 + 2, hy0 - 6, rgb("#ffe14a"), r=0, ink=False)
    if "rockethat" in L["extra"]:   # ROCKET KRAG: a firework rocket for a hat
        p.rect(cx + 2, hy0 - 20, cx + 12, hy0 - 8, rgb("#e8413b"), r=1)
        p.rect(cx + 2, hy0 - 15, cx + 12, hy0 - 12, rgb("#fdfdff"), r=0, ink=False)
        p.oval(cx + 7, hy0 - 23, 5, 4, rgb("#ffd23a"))
    if "alarm" in L["extra"]:   # CLOCK KRAG: two gold alarm bells and a little red hammer
        p.oval(cx + 1, hy0 - 12, 5, 4, rgb("#ffc21e"))
        p.oval(cx + 13, hy0 - 12, 5, 4, rgb("#ffc21e"))
        p.rect(cx + 6, hy0 - 18, cx + 8, hy0 - 8, rgb("#2b2b3a"), r=1)
        p.oval(cx + 7, hy0 - 20, 3, 3, rgb("#ff4a3d"))
    if "bee" in L["extra"]:   # BUZZ KRAG: two feelers with round tips and a black stripe
        p.rect(cx + 2, hy0 - 20, cx + 4, hy0 - 8, rgb("#2b2b3a"), r=1)
        p.rect(cx + 10, hy0 - 20, cx + 12, hy0 - 8, rgb("#2b2b3a"), r=1)
        p.oval(cx + 3, hy0 - 22, 3, 3, rgb("#2b2b3a"))
        p.oval(cx + 11, hy0 - 22, 3, 3, rgb("#2b2b3a"))
        p.rect(cx - 3, hy0 - 6, cx + 17, hy0 - 2, rgb("#2b2b3a"), r=1, ink=False)
    if "robot" in L["extra"]:   # ROBO KRAG: an antenna with a red light, a steel jaw, a bolt
        p.rect(cx + 6, hy0 - 22, cx + 8, hy0 - 8, rgb("#5a6478"), r=1)
        p.oval(cx + 7, hy0 - 24, 3.5, 3.5, rgb("#ff4a3d"))
        p.rect(cx + 2, hy0 + 6, cx + 22, hy0 + 12, rgb("#5a6478"), r=2)
        p.oval(cx - 2, hy0 - 2, 2.5, 2.5, rgb("#ffd23e"))
    if "cowboy" in L["extra"]:   # BANDIT KRAG: a brown cowboy hat and a red mask
        p.oval(cx + 7, hy0 - 7, 22, 4.5, rgb("#6e4526"))
        p.rect(cx - 3, hy0 - 19, cx + 17, hy0 - 8, rgb("#6e4526"), r=3)
        p.rect(cx - 3, hy0 - 11, cx + 17, hy0 - 8, rgb("#e8413b"), r=1, ink=False)
        p.rect(cx + 2, hy0 + 4, cx + 24, hy0 + 11, rgb("#e8413b"), r=2)
    if "pirate" in L["extra"]:   # CAPTAIN KRAG: a black pirate hat with a skull dot, and an eye patch
        p.oval(cx + 7, hy0 - 7, 20, 5, rgb("#23252e"))
        p.oval(cx + 7, hy0 - 13, 12, 9, rgb("#23252e"))
        p.oval(cx + 8, hy0 - 13, 3, 3, rgb("#ffffff"), ink=False)
    if "horns" in L["extra"]:
        for dx in (-4, 4):
            p.poly([(cx + 2 + dx, hy0 - 10), (cx - 2 + dx * 1.5, hy0 - 24), (cx + 6 + dx, hy0 - 12)], rgb("#f7ecc8"))
    hc = rgb(L["hc"]) if L["hc"] else SKc
    hair = L["hair"]
    if hair == "mohawk":
        for i in range(5):
            x = cx - 4 + i * 4
            p.poly([(x - 2.5, hy0 - 11), (x - 1, hy0 - 22 + abs(i - 2)), (x + 2.5, hy0 - 12)], hc)
    elif hair == "wild":
        for i in range(6):
            a = math.pi * (1.0 + i * 0.2)
            p.oval(cx + 6 + math.cos(a) * 13, hy0 - 6 + math.sin(a) * 11, 7, 6, hc)
    elif hair == "bow":
        p.oval(cx - 2, hy0 - 2, 9, 11, rgb("#ffcf33"))
        p.poly([(cx + 6, hy0 - 13), (cx - 4, hy0 - 22), (cx - 4, hy0 - 8)], hc)
        p.poly([(cx + 6, hy0 - 13), (cx + 16, hy0 - 22), (cx + 16, hy0 - 8)], hc)
        p.oval(cx + 6, hy0 - 13, 3, 3, hc)
    elif hair == "rainbow":
        cols = ["#e8413b", "#ff8c2a", "#ffd23a", "#3fbf5a", "#3f7fd9", "#8a5bc4"]
        for i, c in enumerate(cols):
            x = cx - 6 + i * 3.6
            p.poly([(x - 2.2, hy0 - 11), (x - 0.5, hy0 - 24 + abs(i - 2.5)), (x + 2.2, hy0 - 12)], rgb(c))
    elif hair == "tuft":
        for i in range(3):
            x = cx + 3 + i * 3
            p.poly([(x - 1.8, hy0 - 12), (x - 1, hy0 - 19), (x + 1.8, hy0 - 12)], hc)
    elif hair == "mane":
        for i in range(6):
            y = hy0 - 10 + i * 4.5
            p.poly([(cx - 2, y), (cx - 15 - (i % 2) * 3, y - 3), (cx - 4, y + 5)], hc)
    p.done(name, rot=(-8 if frame == "hurt" else 0))


def dry_krag_jr(name, bob=0.0, hurt=False, angry=False):
    """Dry Krag Jr.: a skeleton dragon kid in a dark bony hover-cup."""
    p = Pen(80, 90)
    cx, cy = 40, 50 + bob
    BONE = rgb("#ece6d2") if not hurt else rgb("#ffffff")
    p.oval(cx + 3, cy - 18, 13, 12, BONE)
    for i in range(4):
        x = cx - 6 + i * 5
        p.poly([(x - 3, cy - 28 + i * 0.5), (x, cy - 38 + abs(i - 1.5) * 2), (x + 3, cy - 28)], rgb("#9aa3ad"))
    p.oval(cx + 13, cy - 14, 6, 4.5, rgb("#d8d2bd"))
    p.oval(cx + 6, cy - 19, 4, 4.6, rgb("#1b1b24"))
    p.oval(cx + 6.5, cy - 19, 1.6, 1.6, rgb("#7fd8ff"), ink=False)
    if angry:
        p.line([(cx + 1, cy - 25), (cx + 10, cy - 22)], INK, 2.4)
    for i in range(3):
        p.rect(cx + 9 + i * 3, cy - 10, cx + 11 + i * 3, cy - 7.5, rgb("#ffffff"), r=0.4)
    p.limb(cx - 6, cy - 10, cx - 12, cy - 4, 3.5, BONE)
    p.d.chord(p._b(cx - 24, cy - 22, cx + 24, cy + 20), 0, 180, fill=rgb("#4f535e"), outline=INK, width=int(LW * SS))
    p.rect(cx - 24, cy - 4, cx + 24, cy + 1.5, rgb("#7fd8ff"), r=1.5)
    for s in (-1, 1):
        p.poly([(cx + s * 12 - 3, cy + 6), (cx + s * 12, cy + 12), (cx + s * 12 + 3, cy + 6)], rgb("#ece6d2"))
    p.rect(cx - 2, cy + 18, cx + 2, cy + 25, rgb("#7c8794"), r=1)
    p.oval(cx - 9, cy + 26, 9, 2.6, rgb("#ece6d2"))
    p.oval(cx + 9, cy + 26, 9, 2.6, rgb("#ece6d2"))
    p.done(name)


def bosses():
    for k in BOSS_LOOK:
        for f in ["1", "2", "attack", "hurt", "spin"]:
            turtle_boss("%s_%s" % (k, f), k, f)
    dry_krag_jr("drykragjr_1", 0)
    dry_krag_jr("drykragjr_2", 2)
    dry_krag_jr("drykragjr_angry", 0, angry=True)
    dry_krag_jr("drykragjr_hurt", 0, hurt=True)


def zippy():
    """ZIPPY THE SPEEDY TURTLE (race.gd): race him to the flag at home."""
    S, B = rgb("#f6cf6a"), rgb("#2f7fe0")
    p = Pen(56, 64)
    p.oval(20, 59, 7, 3.5, rgb("#ff5a3d"))    # running shoes
    p.oval(37, 59, 7, 3.5, rgb("#ff5a3d"))
    p.oval(24, 44, 14, 13, B)                 # shell
    p.oval(22, 40, 6, 5, rgb("#6fb0ff"), ink=False)
    p.oval(32, 47, 9, 10, rgb("#fff3dc"))     # tummy
    p.limb(38, 42, 47, 46, 5, S)              # arm
    p.oval(33, 22, 11, 11, S)                 # head
    p.rect(22, 13, 44, 18, rgb("#ff3d3d"), r=1)   # headband
    p.poly([(22, 14), (13, 10), (15, 19)], rgb("#ff3d3d"))
    p.eye(30, 23, 2.2, 3.2)
    p.eye(38, 23, 2.2, 3.2)
    p.line([(31, 29), (35, 30.5), (39, 29)], w=1.2)
    p.done("zippy", border=2)


# ---------------------------------------------------------------- build everything
def main():
    # Rocco
    rocco("rocco_idle", 0.12, -0.12, 0.25, -0.25)
    rocco("rocco_blink", 0.12, -0.12, 0.25, -0.25, blink=True)
    rocco("rocco_run1", 0.75, -0.6, -0.9, 0.9, mouth="open")
    rocco("rocco_run2", -0.6, 0.75, 0.9, -0.9, mouth="open")
    rocco("rocco_jump", 0.5, -0.9, 2.6, -1.2, mouth="open")
    rocco("rocco_fall", -0.3, 0.3, 2.2, 2.0)
    rocco("rocco_slam", 1.4, 1.2, 1.9, 1.7, squash=0.18, mouth="ow")
    rocco("rocco_hurt", 0.4, -0.4, 2.8, -2.6, mouth="ow")
    rocco("rocco_win", 0.15, -0.15, 3.0, -0.3, mouth="open")
    rocco_moves()
    friends()
    critters()
    # Blocky
    blocky("blocky_idle", 0.1, -0.1, 0.0, 1.25)
    blocky("blocky_run1", 0.7, -0.55, 0.4, 1.4)
    blocky("blocky_run2", -0.55, 0.7, -0.4, 1.0)
    blocky("blocky_jump", 0.5, -0.9, 0.2, 1.8)
    blocky("blocky_mine1", 0.2, -0.2, -0.6, -0.9)
    blocky("blocky_mine2", 0.3, -0.3, 0.8, 2.0)
    blocky("blocky_hurt", 0.4, -0.4, 0.4, 2.2)
    # Sparky
    sparky("sparky_idle", 0, 0.3)
    sparky("sparky_run1", 3, 0.7)
    sparky("sparky_run2", 0, -0.7)
    sparky("sparky_jump", 8, 0.4)
    sparky("sparky_zap", 2, 0.3, zap=True)
    # partner pictures (mon_*) are rendered from their 3D models now:
    #   xvfb-run godot --path . --script res://tools/render_mons.gd ; python3 tools/sticker_mons.py
    # (partners() / new_partners() below are the old hand-drawn versions, kept for reference)
    # foes
    grumbler("grumbler_1", 1)
    grumbler("grumbler_2", -1)
    grumbler("grumbler_flat", squished=True)
    skelly("skelly_1", 0.4)
    skelly("skelly_2", -0.4)
    skelly("skelly_aim", 0.1, aim=True)
    penguin("penguin_1", 1); penguin("penguin_2", -1); penguin("penguin_slide", slide=True); penguin("penguin_flat", flat=True)
    foes2()
    scorpion("scorpion_1", 1); scorpion("scorpion_2", -1); scorpion("scorpion_strike", strike=True); scorpion("scorpion_flat", flat=True)
    krag_jr("kragjr_1", 0)
    krag_jr("kragjr_2", 2)
    krag_jr("kragjr_angry", 0, angry=True)
    krag_jr("kragjr_hurt", 0, hurt=True)
    bosses()
    # bits
    shot_water(); shot_fire(); new_shots(); new_shots_2(); shot_bomb(); shot_gold(); shot_snow(); shot_boomer(); coin(); heart(); heart("heart_empty", "#5b4b63"); spark_shot(); arrow(); spikeball()
    tree("tree_a"); tree("tree_b", "#3b9d52", "#62c76a"); tree("tree_c", "#7fbf3f", "#a7dc5c")
    bush(); flower("flower_pink", "#ff8fc0"); flower("flower_blue", "#7fb8ff"); flower("flower_white", "#ffffff")
    cloud(); flag(); dennis()
    hill("hill_snow", "#eef4fc", "#ffffff", 240, 140); hill("hill_sand", "#e8c47e", "#f2d69a", 260, 120); hill("hill_a", "#7cc96a", "#9bde84"); hill("hill_b", "#5fb46a", "#82cc7d", 260, 150); hill("hill_c", "#a4d36f", "#c3e690", 160, 80)
    sign()
    star()
    power_items()
    extras_art()
    surf_shell()
    bunny()
    zippy()
    textures()
    build_textures()
    world_textures()
    city_textures()
    spooky_moon_textures()
    world2_textures()
    home_textures()
    banana()
    atlas()
    print("art written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
