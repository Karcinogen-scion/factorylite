"""Tiny pixel-art toolkit for FactoryLite concept art.

Everything is drawn at native game resolution with a fixed, GBA-style
15-bit palette (each channel is a multiple of 8), then upscaled with
nearest-neighbour so the output looks exactly like it would on device.
"""
import numpy as np
from PIL import Image


def q5(v):
    """Quantise an 8-bit channel value to GBA 15-bit colour (5 bits/channel)."""
    return int(max(0, min(255, v))) & 0xF8


def hexc(h):
    h = h.lstrip("#")
    return tuple(q5(int(h[i:i + 2], 16)) for i in (0, 2, 4))


# ---------------------------------------------------------------------------
# Palette: named ramps, darkest -> lightest.
# ---------------------------------------------------------------------------
RAMPS = {
    "ink":    ["#101828", "#202838", "#384050"],
    "leaf":   ["#183820", "#286830", "#409838", "#70C048", "#A8E068", "#D8F8A0"],
    "earth":  ["#382018", "#603820", "#906040", "#C09060", "#E8C890"],
    "water":  ["#102850", "#1850A0", "#2880D0", "#58B8F0", "#A8E8F8"],
    "stone":  ["#303840", "#586068", "#8890A0", "#B8C0C8", "#E8F0F0"],
    "sun":    ["#784010", "#B87018", "#F0B030", "#F8E070", "#F8F8C0"],
    "copper": ["#702810", "#B85828", "#E89058", "#F8C898"],
    "teal":   ["#104850", "#208078", "#40B8A8", "#90F0D8"],
    "cream":  ["#A89070", "#D0B890", "#F0E0B8", "#F8F8E8"],
    "blight": ["#200820", "#401840", "#682860", "#A04088", "#E870C8"],
    "rust":   ["#602010", "#984020", "#C86828"],
    "bloom":  ["#B03058", "#E86088", "#F8A0B8"],
    "red":    ["#801820", "#D03838", "#F87868"],
    "night":  ["#081028", "#102040", "#203868"],
    "iron":   ["#303858", "#506898", "#88A0D0", "#C8D8F8"],
}
# "bright" style: high-key, cute & cartoony. Softer slate outlines instead of
# near-black, lighter grass/water/stone, warmer sand. Select with FL_STYLE=bright.
import os
STYLE = os.environ.get("FL_STYLE", "classic")
if STYLE == "bright":
    RAMPS.update({
        "ink":    ["#303850", "#485070", "#687090"],
        "leaf":   ["#308040", "#58B840", "#78D050", "#A0E868", "#C8F890", "#E8F8C0"],
        "earth":  ["#804828", "#C07040", "#E8A058", "#F8C878", "#F8E8B0"],
        "water":  ["#2858B0", "#3890E8", "#58B8F8", "#90E0F8", "#D0F8F8"],
        "stone":  ["#505870", "#7080A0", "#98A8C0", "#C0D0E0", "#F0F8F8"],
        "sun":    ["#B85818", "#E89028", "#F8B838", "#F8E070", "#F8F8D0"],
        "copper": ["#A04020", "#E07040", "#F8A060", "#F8D0A8"],
        "teal":   ["#208878", "#38B0A0", "#60D8C8", "#A8F8E8"],
        "cream":  ["#C8B090", "#E8D0A8", "#F8F0D8", "#F8F8F8"],
        "blight": ["#401840", "#602860", "#884080", "#C058A8", "#F880D8"],
        "iron":   ["#485888", "#6888C8", "#A0C0F0", "#D8E8F8"],
    })
RAMPS = {k: [hexc(c) for c in v] for k, v in RAMPS.items()}

# Global brightness lift (default 0.25 per D19; FL_BRIGHTEN=0 for the old look) -> every colour 25% brighter
# (HSV value x1.25). Colours that would clip past white give up a little
# saturation instead, so light tones still get lighter. Re-quantised to 15-bit.
BRIGHTEN = float(os.environ.get("FL_BRIGHTEN", "0.25"))  # D19: official look = classic +25%
if BRIGHTEN:
    import colorsys

    def _lift(c):
        h, s, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
        want = v * (1 + BRIGHTEN)
        if want > 1:
            s = max(0.0, s - (want - 1) * 0.8)
            want = 1.0
        return tuple(q5(round(x * 255)) for x in colorsys.hsv_to_rgb(h, s, want))
    RAMPS = {k: [_lift(c) for c in v] for k, v in RAMPS.items()}

def C(name, i):
    return RAMPS[name][i]

INK = C("ink", 0)
WHITE = (248, 248, 240)

# Darken map: each palette colour -> one step down its ramp.
DARK = {}
for _n, _r in RAMPS.items():
    for _i, _c in enumerate(_r):
        DARK[_c] = _r[_i - 1] if _i > 0 else C("ink", 0)
LIGHT = {}
for _n, _r in RAMPS.items():
    for _i, _c in enumerate(_r):
        LIGHT[_c] = _r[min(_i + 1, len(_r) - 1)]


def darker(c):
    c = tuple(c[:3])
    if c in DARK:
        return DARK[c]
    return tuple(q5(v * 0.7) for v in c)


def lighter(c):
    c = tuple(c[:3])
    if c in LIGHT:
        return LIGHT[c]
    return tuple(q5(v + (255 - v) * 0.3) for v in c)


def mix(a, b, t):
    return tuple(q5(a[i] * (1 - t) + b[i] * t) for i in range(3))


# Character map used by string-grid sprites.
CH = {
    "k": C("ink", 0), "K": C("ink", 2),
    "w": WHITE, "c": C("cream", 2), "C": C("cream", 1), "v": C("cream", 0),
    "g": C("leaf", 1), "G": C("leaf", 2), "h": C("leaf", 3), "H": C("leaf", 4),
    "t": C("teal", 0), "T": C("teal", 1), "q": C("teal", 2), "Q": C("teal", 3),
    "y": C("sun", 1), "Y": C("sun", 2), "l": C("sun", 3), "L": C("sun", 4),
    "b": C("blight", 1), "B": C("blight", 2), "m": C("blight", 3), "M": C("blight", 4),
    "r": C("rust", 1), "R": C("rust", 2),
    "o": C("copper", 2), "O": C("copper", 1),
    "s": C("stone", 1), "S": C("stone", 2), "z": C("stone", 3), "Z": C("stone", 4),
    "e": C("earth", 1), "E": C("earth", 2), "f": C("earth", 3),
    "u": C("water", 2), "U": C("water", 3), "n": C("water", 0),
    "p": C("bloom", 1), "P": C("bloom", 2),
    "x": C("red", 1), "X": C("red", 2),
    "i": C("iron", 1), "I": C("iron", 2), "j": C("iron", 3),
}


def sprite(rows, cmap=CH):
    """Build an RGBA sprite from a list of strings ('.' = transparent)."""
    h, w = len(rows), max(len(r) for r in rows)
    a = np.zeros((h, w, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in cmap:
                a[y, x, :3] = cmap[ch]
                a[y, x, 3] = 255
    return a


class Canvas:
    def __init__(self, w, h, fill=None):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        if fill is not None:
            self.a[:, :, :3] = fill
            self.a[:, :, 3] = 255

    # -- primitives ---------------------------------------------------------
    def px(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x, :3] = c[:3]
            self.a[y, x, 3] = 255

    def get(self, x, y):
        return tuple(int(v) for v in self.a[y, x, :3])

    def rect(self, x, y, w, h, c):
        x0, y0 = max(0, int(x)), max(0, int(y))
        x1, y1 = min(self.w, int(x + w)), min(self.h, int(y + h))
        if x1 > x0 and y1 > y0:
            self.a[y0:y1, x0:x1, :3] = c[:3]
            self.a[y0:y1, x0:x1, 3] = 255

    def frame(self, x, y, w, h, c):
        self.rect(x, y, w, 1, c)
        self.rect(x, y + h - 1, w, 1, c)
        self.rect(x, y, 1, h, c)
        self.rect(x + w - 1, y, 1, h, c)

    def rrect(self, x, y, w, h, fill, outline=None, r=1):
        """Rounded rectangle (corner radius 1 or 2 in pixels)."""
        self.rect(x + r, y, w - 2 * r, h, fill)
        self.rect(x, y + r, w, h - 2 * r, fill)
        if r == 2:
            self.rect(x + 1, y + 1, w - 2, h - 2, fill)
        if outline:
            self.rect(x + r, y, w - 2 * r, 1, outline)
            self.rect(x + r, y + h - 1, w - 2 * r, 1, outline)
            self.rect(x, y + r, 1, h - 2 * r, outline)
            self.rect(x + w - 1, y + r, 1, h - 2 * r, outline)
            if r == 2:
                for (cx, cy) in ((x + 1, y + 1), (x + w - 2, y + 1),
                                 (x + 1, y + h - 2), (x + w - 2, y + h - 2)):
                    self.px(cx, cy, outline)

    def line(self, x0, y0, x1, y1, c):
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.px(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def disc(self, cx, cy, r, c):
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    self.px(x, y, c)

    def ring(self, cx, cy, r, c, w=1.0):
        for y in range(int(cy - r - 2), int(cy + r + 3)):
            for x in range(int(cx - r - 2), int(cx + r + 3)):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if r - w < d <= r:
                    self.px(x, y, c)

    # -- compositing --------------------------------------------------------
    def blit(self, spr, x, y, flip=False):
        if isinstance(spr, Canvas):
            spr = spr.a
        if flip:
            spr = spr[:, ::-1]
        h, w = spr.shape[:2]
        x, y = int(x), int(y)
        sx0, sy0 = max(0, -x), max(0, -y)
        dx0, dy0 = max(0, x), max(0, y)
        dx1, dy1 = min(self.w, x + w), min(self.h, y + h)
        if dx1 <= dx0 or dy1 <= dy0:
            return
        src = spr[sy0:sy0 + (dy1 - dy0), sx0:sx0 + (dx1 - dx0)]
        m = src[:, :, 3] > 0
        dst = self.a[dy0:dy1, dx0:dx1]
        dst[m] = src[m]

    def shadow(self, spr, x, y, dx=2, dy=2):
        """Darken what's under the sprite's silhouette, offset (dx, dy)."""
        if isinstance(spr, Canvas):
            spr = spr.a
        h, w = spr.shape[:2]
        for j in range(h):
            for i in range(w):
                if spr[j, i, 3]:
                    tx, ty = int(x + i + dx), int(y + j + dy)
                    if 0 <= tx < self.w and 0 <= ty < self.h:
                        self.a[ty, tx, :3] = darker(self.get(tx, ty))

    def darken_rect(self, x, y, w, h, steps=1):
        for j in range(max(0, y), min(self.h, y + h)):
            for i in range(max(0, x), min(self.w, x + w)):
                c = self.get(i, j)
                for _ in range(steps):
                    c = darker(c)
                self.a[j, i, :3] = c

    def blend_rect(self, x, y, w, h, c, t):
        """GBA-style alpha blend (results re-quantised to 15-bit)."""
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(self.w, x + w), min(self.h, y + h)
        reg = self.a[y0:y1, x0:x1, :3].astype(np.float32)
        reg = reg * (1 - t) + np.array(c[:3], np.float32) * t
        self.a[y0:y1, x0:x1, :3] = (reg.astype(np.int32) & 0xF8).astype(np.uint8)

    def crop(self, x, y, w, h):
        out = Canvas(w, h)
        out.a = self.a[y:y + h, x:x + w].copy()
        return out

    def rot(self, k):
        out = Canvas(self.w, self.h)
        out.a = np.ascontiguousarray(np.rot90(self.a, k))
        out.h, out.w = out.a.shape[:2]
        return out

    # -- text ---------------------------------------------------------------
    def text(self, x, y, s, c, font=None, shadow=None, spacing=1):
        font = font or FONT
        cx = x
        for ch in s.upper() if font is FONT else s:
            g = font.get(ch)
            if g is None:
                cx += 4
                continue
            gw = len(g[0])
            for j, row in enumerate(g):
                for i, b in enumerate(row):
                    if b == "#":
                        if shadow:
                            self.px(cx + i + 1, y + j + 1, shadow)
                        self.px(cx + i, y + j, c)
            cx += gw + spacing
        return cx

    def save(self, path, scale=3, bg=None):
        img = Image.fromarray(self.a, "RGBA")
        if bg is not None:
            base = Image.new("RGBA", img.size, bg + (255,))
            base.alpha_composite(img)
            img = base
        img = img.resize((self.w * scale, self.h * scale), Image.NEAREST)
        img.save(path)


def text_width(s, font=None, spacing=1):
    font = font or FONT
    w = 0
    for ch in s.upper() if font is FONT else s:
        g = font.get(ch)
        w += (len(g[0]) + spacing) if g else 4
    return w - spacing


# ---------------------------------------------------------------------------
# 5x7 GBA-ish font (auto-trimmed to variable width) and a 3x5 number font.
# ---------------------------------------------------------------------------
_F57 = {
    "A": ".###. #...# #...# ##### #...# #...# #...#",
    "B": "####. #...# #...# ####. #...# #...# ####.",
    "C": ".###. #...# #.... #.... #.... #...# .###.",
    "D": "####. #...# #...# #...# #...# #...# ####.",
    "E": "##### #.... #.... ####. #.... #.... #####",
    "F": "##### #.... #.... ####. #.... #.... #....",
    "G": ".###. #...# #.... #.### #...# #...# .####",
    "H": "#...# #...# #...# ##### #...# #...# #...#",
    "I": "###.. .#... .#... .#... .#... .#... ###..",
    "J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
    "K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
    "L": "#.... #.... #.... #.... #.... #.... #####",
    "M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
    "N": "#...# #...# ##..# #.#.# #..## #...# #...#",
    "O": ".###. #...# #...# #...# #...# #...# .###.",
    "P": "####. #...# #...# ####. #.... #.... #....",
    "Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
    "R": "####. #...# #...# ####. #.#.. #..#. #...#",
    "S": ".#### #.... #.... .###. ....# ....# ####.",
    "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
    "U": "#...# #...# #...# #...# #...# #...# .###.",
    "V": "#...# #...# #...# #...# #...# .#.#. ..#..",
    "W": "#...# #...# #...# #.#.# #.#.# #.#.# .#.#.",
    "X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
    "Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
    "Z": "##### ....# ...#. ..#.. .#... #.... #####",
    "0": ".###. #...# #..## #.#.# ##..# #...# .###.",
    "1": ".#... ##... .#... .#... .#... .#... ###..",
    "2": ".###. #...# ....# ...#. ..#.. .#... #####",
    "3": "####. ....# ....# .###. ....# ....# ####.",
    "4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
    "5": "##### #.... ####. ....# ....# #...# .###.",
    "6": "..##. .#... #.... ####. #...# #...# .###.",
    "7": "##### ....# ...#. ..#.. .#... .#... .#...",
    "8": ".###. #...# #...# .###. #...# #...# .###.",
    "9": ".###. #...# #...# .#### ....# ...#. .##..",
    ".": "... ... ... ... ... ##. ##.",
    ",": "... ... ... ... ##. .#. #..",
    ":": "... ##. ##. ... ##. ##. ...",
    "-": "..... ..... ..... .###. ..... ..... .....",
    "+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
    "/": "....# ...#. ...#. ..#.. .#... .#... #....",
    "!": "#. #. #. #. #. .. #.",
    "?": ".###. #...# ....# ...#. ..#.. ..... ..#..",
    "%": "##..# ##.#. ...#. ..#.. .#... .#.## #..##",
    "'": "#. #. .. .. .. .. ..",
    "(": "..# .#. #.. #.. #.. .#. ..#",
    ")": "#.. .#. ..# ..# ..# .#. #..",
    "&": ".##.. #..#. #.#.. .#... #.#.# #..#. .##.#",
    ">": "#... .#.. ..#. ...# ..#. .#.. #...",
    "<": "...# ..#. .#.. #... .#.. ..#. ...#",
    "*": "..... #.#.# .###. ##### .###. #.#.# .....",
    "→": "..... ..#.. ...#. ##### ...#. ..#.. .....",   # arrow (recipe lines, D63)
    "·": ". . . # . . .",                               # middle dot
}


def _trim(rows):
    cols = [i for i in range(len(rows[0])) if any(r[i] == "#" for r in rows)]
    if not cols:
        return rows
    a, b = min(cols), max(cols)
    return [r[a:b + 1] for r in rows]


FONT = {k: _trim(v.split()) for k, v in _F57.items()}

# Lower case (playtest: normal capitalization). 7 rows like the capitals, plus two
# descender rows below the line for g, j, p, q, y; the exported font is 9 rows tall.
_F57_LOWER = {
    "a": ".....|.....|.###.|....#|.####|#...#|.####",
    "b": "#....|#....|####.|#...#|#...#|#...#|####.",
    "c": "....|....|.###|#...|#...|#...|.###",
    "d": "....#|....#|.####|#...#|#...#|#...#|.####",
    "e": ".....|.....|.###.|#...#|#####|#....|.###.",
    "f": "..##|.#..|###.|.#..|.#..|.#..|.#..",
    "g": ".....|.....|.####|#...#|#...#|#...#|.####|....#|.###.",
    "h": "#....|#....|####.|#...#|#...#|#...#|#...#",
    "i": ".#.|...|##.|.#.|.#.|.#.|###",
    "j": "..#|...|.##|..#|..#|..#|..#|#.#|.#.",
    "k": "#...|#...|#..#|#.#.|##..|#.#.|#..#",
    "l": "##.|.#.|.#.|.#.|.#.|.#.|###",
    "m": ".....|.....|##.#.|#.#.#|#.#.#|#.#.#|#.#.#",
    "n": ".....|.....|####.|#...#|#...#|#...#|#...#",
    "o": ".....|.....|.###.|#...#|#...#|#...#|.###.",
    "p": ".....|.....|####.|#...#|#...#|#...#|####.|#....|#....",
    "q": ".....|.....|.####|#...#|#...#|#...#|.####|....#|....#",
    "r": "....|....|#.##|##..|#...|#...|#...",
    "s": ".....|.....|.####|#....|.###.|....#|####.",
    "t": ".#..|.#..|###.|.#..|.#..|.#..|..##",
    "u": ".....|.....|#...#|#...#|#...#|#...#|.####",
    "v": ".....|.....|#...#|#...#|#...#|.#.#.|..#..",
    "w": ".....|.....|#...#|#...#|#.#.#|#.#.#|.#.#.",
    "x": ".....|.....|#...#|.#.#.|..#..|.#.#.|#...#",
    "y": ".....|.....|#...#|#...#|#...#|#...#|.####|....#|.###.",
    "z": ".....|.....|#####|...#.|..#..|.#...|#####",
}
FONT.update({k: _trim(v.split("|")) for k, v in _F57_LOWER.items()})

_F35 = {
    "0": "### #.# #.# #.# ###", "1": ".#. ##. .#. .#. ###",
    "2": "### ..# ### #.. ###", "3": "### ..# .## ..# ###",
    "4": "#.# #.# ### ..# ..#", "5": "### #.. ### ..# ###",
    "6": "### #.. ### #.# ###", "7": "### ..# ..# .#. .#.",
    "8": "### #.# ### #.# ###", "9": "### #.# ### ..# ###",
    "k": "#.. #.# ##. #.# #.#", ".": ". . . . #",
    ":": ". # . # .", "%": "#.# ..# .#. #.. #.#",
    "x": "... #.# .#. #.# ...", "/": "..# ..# .#. #.. #..",
    "-": "... ... ### ... ...", "+": "... .#. ### .#. ...",
}
MINI = {k: v.split() for k, v in _F35.items()}


# ---------------------------------------------------------------------------
# Noise + dithering helpers
# ---------------------------------------------------------------------------
BAYER4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6],
                   [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def value_noise(w, h, cell, seed):
    rng = np.random.default_rng(seed)
    gw, gh = w // cell + 2, h // cell + 2
    g = rng.random((gh, gw))
    ys, xs = np.mgrid[0:h, 0:w] / cell
    x0, y0 = xs.astype(int), ys.astype(int)
    fx, fy = xs - x0, ys - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = g[y0, x0] * (1 - fx) + g[y0, x0 + 1] * fx
    b = g[y0 + 1, x0] * (1 - fx) + g[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def fbm(w, h, seed, cells=(32, 16, 8)):
    out = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for i, c in enumerate(cells):
        out += value_noise(w, h, c, seed + i * 101) * amp
        tot += amp
        amp *= 0.5
    return out / tot
