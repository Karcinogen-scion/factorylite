"""Export the terrain tile atlas used by the game's terrain baker.

Outputs:
  assets/tiles/grass_base.png   128x128 seamless grass texture (drawn tiled under everything)
  assets/tiles/terrain.png      atlas of 16x16 tiles + decorations
  assets/tiles/terrain.lua      name -> {x, y, w, h} quads

Tile families (16-mask = which orthogonal neighbours are "other": N=1 E=2 S=4 W=8):
  water_<mask>_<v>    opaque water with banks/foam toward land, transparent rounded corners
  blight_<mask>_<v>   blighted ground, dithered transparent edges toward healthy land
  wither_<mask>       overlay for healthy tiles that border the Blight
  withered_<mask>_<v> withered ground (D68): drained, grey-brown and cracked
  sand_<v>, tuft_<v>, tall_<v>, ore_<kind>_<v>, tree_<v>, bush_<v>

Run from the repo root:  python3 tools/export_tiles.py
"""
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "concept_art"))

import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
from pix import Canvas, C, WHITE, BAYER4, mix  # noqa: E402
import sprites as S  # noqa: E402

T = 16
N, E, SO, W = 1, 2, 4, 8


def periodic_noise(size, cell, seed):
    """Value noise that wraps seamlessly at `size`."""
    rng = np.random.default_rng(seed)
    g = size // cell
    grid = rng.random((g, g))
    ys, xs = np.mgrid[0:size, 0:size] / cell
    x0, y0 = xs.astype(int), ys.astype(int)
    fx, fy = xs - x0, ys - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    x1, y1 = (x0 + 1) % g, (y0 + 1) % g
    x0, y0 = x0 % g, y0 % g
    a = grid[y0, x0] * (1 - fx) + grid[y0, x1] * fx
    b = grid[y1, x0] * (1 - fx) + grid[y1, x1] * fx
    return a * (1 - fy) + b * fy


def grass_base(size=128):
    n = (periodic_noise(size, 32, 1) * 0.6 + periodic_noise(size, 16, 2) * 0.3 +
         periodic_noise(size, 8, 3) * 0.1)
    cv = Canvas(size, size)
    g0, g1, g2 = C("leaf", 0), C("leaf", 1), C("leaf", 2)
    for y in range(size):
        for x in range(size):
            v = n[y, x] + (BAYER4[y % 4, x % 4] - 0.5) * 0.18
            c = g2 if v > 0.58 else g0 if v < 0.24 else g1
            cv.px(x, y, c)
    return cv


def tuft(seed, tall=False):
    rng = np.random.default_rng(seed)
    cv = Canvas(T, T)
    n = (rng.integers(3, 6) if tall else rng.integers(1, 4))
    for _ in range(n):
        x, y = rng.integers(1, 13), rng.integers(3, 15)
        dark, light = C("leaf", 0), C("leaf", 3)
        cv.px(x, y, dark); cv.px(x + 2, y, dark); cv.px(x + 1, y + 1, dark)
        cv.px(x, y - 1, light); cv.px(x + 2, y - 1, light)
        if tall:
            cv.px(x + 1, y - 1, C("leaf", 4)); cv.px(x + 1, y - 2, light)
    if not tall and rng.random() < 0.5:
        x, y = rng.integers(3, 12), rng.integers(3, 12)
        petal = [WHITE, C("bloom", 2), C("sun", 3), C("bloom", 1)][rng.integers(0, 4)]
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            cv.px(x + dx, y + dy, petal)
        cv.px(x, y, C("sun", 2))
        cv.px(x, y + 2, C("leaf", 0))
    return cv


def sand(seed):
    rng = np.random.default_rng(seed)
    cv = Canvas(T, T, C("earth", 3))
    for y in range(T):
        for x in range(T):
            if (BAYER4[y % 4, x % 4] + rng.random() * 0.5) > 1.05:
                cv.px(x, y, C("earth", 4))
    for _ in range(3):
        x, y = rng.integers(1, 14), rng.integers(1, 14)
        cv.px(x, y, C("earth", 2))
    return cv


def water(mask, seed):
    rng = np.random.default_rng(seed)
    cv = Canvas(T, T, C("water", 2))
    for y in range(T):
        for x in range(T):
            if (BAYER4[y % 4, x % 4] + rng.random() * 0.4) > 1.15:
                cv.px(x, y, C("water", 1))
    for _ in range(rng.integers(1, 3)):
        x, y, l = rng.integers(1, 9), rng.integers(4, 13), rng.integers(3, 6)
        cv.rect(x, y, l, 1, C("water", 3)); cv.rect(x + 1, y + 1, l - 2, 1, C("water", 1))
    if rng.random() < 0.5:
        cv.px(rng.integers(2, 14), rng.integers(4, 14), C("water", 4))
    # banks & foam toward land
    if mask & N:
        cv.rect(0, 0, T, 2, C("earth", 2)); cv.rect(0, 2, T, 1, C("earth", 1)); cv.rect(0, 3, T, 1, C("water", 4))
    if mask & SO:
        cv.rect(0, T - 1, T, 1, C("leaf", 0)); cv.rect(0, T - 2, T, 1, C("water", 4))
    if mask & W:
        cv.rect(0, 0, 1, T, C("leaf", 0)); cv.rect(1, 1, 1, T - 2, C("water", 4))
    if mask & E:
        cv.rect(T - 1, 0, 1, T, C("leaf", 0)); cv.rect(T - 2, 1, 1, T - 2, C("water", 4))
    # rounded convex corners: transparent outside the curve, bank/foam on it
    for (sx, sy, need) in ((0, 0, N | W), (1, 0, N | E), (0, 1, SO | W), (1, 1, SO | E)):
        if mask & need == need:
            for j in range(6):
                for i in range(6):
                    d2 = (5 - i) ** 2 + (5 - j) ** 2
                    px = i if sx == 0 else T - 1 - i
                    py = j if sy == 0 else T - 1 - j
                    if d2 > 25:
                        cv.a[py, px, 3] = 0
                    elif d2 > 16:
                        cv.px(px, py, C("earth", 2) if sy == 0 else C("water", 4))
    return cv


def edge_distance(mask):
    """Per-pixel distance (px) to the nearest side whose neighbour is 'other'."""
    d = np.full((T, T), 99.0)
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    if mask & N: d = np.minimum(d, ys)
    if mask & SO: d = np.minimum(d, T - ys)
    if mask & W: d = np.minimum(d, xs)
    if mask & E: d = np.minimum(d, T - xs)
    return d


def blight(mask, seed):
    rng = np.random.default_rng(seed)
    b1, b2, b3, b4 = (C("blight", i) for i in (1, 2, 3, 4))
    cv = Canvas(T, T, b1)
    for y in range(T):
        for x in range(T):
            if (BAYER4[y % 4, x % 4] + rng.random() * 0.6) > 1.2:
                cv.px(x, y, b2)
    if rng.random() < 0.7:   # glowing crack
        x, y = rng.integers(3, 12), rng.integers(3, 10)
        for k in range(rng.integers(3, 6)):
            cv.px(x, y, b3 if k % 2 else b4)
            x += rng.integers(-1, 2); y += 1
    if rng.random() < 0.5:   # dead tuft
        x, y = rng.integers(2, 12), rng.integers(4, 14)
        for (dx, dy) in ((0, 0), (2, 0), (1, 1)):
            cv.px(x + dx, y + dy, C("stone", 1))
    d = edge_distance(mask)
    for y in range(T):
        for x in range(T):
            t = d[y, x] / 4.0             # 0 at the edge, 1 four pixels in
            if t < 1 and BAYER4[y % 4, x % 4] > t:
                cv.a[y, x, 3] = 0
    return cv


def wither(mask):
    """Overlay for healthy ground next to the Blight: a dithered grey-violet fringe."""
    cv = Canvas(T, T)
    col = mix(C("leaf", 1), C("blight", 2), 0.45)
    d = edge_distance(mask)
    for y in range(T):
        for x in range(T):
            t = d[y, x] / 4.0
            if t < 1 and BAYER4[y % 4, x % 4] >= t:
                cv.px(x, y, col)
    return cv


def withered(mask, seed):
    """Withered ground (D68): what the Blight leaves when it dies back. Drained,
    grey-brown, cracked, with dead stalks; dithered edges toward healthy land."""
    rng = np.random.default_rng(seed)
    base = mix(C("earth", 1), C("stone", 1), 0.55)
    mid = mix(C("earth", 2), C("stone", 2), 0.6)
    dark = mix(C("earth", 0), C("stone", 0), 0.5)
    cv = Canvas(T, T, base)
    for y in range(T):
        for x in range(T):
            if (BAYER4[y % 4, x % 4] + rng.random() * 0.7) > 1.3:
                cv.px(x, y, mid)
    for _ in range(int(rng.integers(1, 3))):        # dry cracks
        x, y = int(rng.integers(2, 13)), int(rng.integers(2, 13))
        for k in range(int(rng.integers(3, 6))):
            if 0 <= x < T and 0 <= y < T:
                cv.px(x, y, dark)
            x += int(rng.integers(-1, 2)); y += int(rng.integers(0, 2)) if k % 2 else 0
            x += 1 if k % 2 == 0 else 0
    if rng.random() < 0.6:                            # a dead stalk
        x, y = int(rng.integers(2, 12)), int(rng.integers(5, 13))
        cv.px(x, y, C("stone", 2)); cv.px(x, y - 1, C("stone", 2)); cv.px(x + 1, y - 2, C("stone", 3))
    if rng.random() < 0.4:                            # a pale pebble
        x, y = int(rng.integers(2, 13)), int(rng.integers(2, 13))
        cv.px(x, y, C("stone", 3))
    d = edge_distance(mask)
    for y in range(T):
        for x in range(T):
            t = d[y, x] / 3.0
            if t < 1 and BAYER4[y % 4, x % 4] > t:
                cv.a[y, x, 3] = 0
    return cv


def boulder(seed):
    """Stone: one chunky tan boulder (plus a pebble), clearly not an ore fleck."""
    rng = np.random.default_rng(seed)
    cv = Canvas(T, T)
    ink = C("earth", 0)
    x, y = 1 + int(rng.integers(0, 3)), 3 + int(rng.integers(0, 2))
    w, h = 11 + int(rng.integers(0, 2)), 9
    cv.rect(x + 1, y + h, w - 1, 1, C("leaf", 0))                        # contact shadow
    cv.rrect(x, y, w, h, C("earth", 2), ink, r=2)
    cv.rect(x + 1, y + h - 3, w - 2, 2, C("earth", 1))                   # shaded underside
    cv.rect(x + 2, y + 1, w - 5, 2, C("earth", 3))                       # sunlit top
    cv.px(x + 2, y + 1, C("earth", 4)); cv.px(x + 3, y + 1, C("earth", 4))
    cv.px(x + w // 2, y + 4, ink); cv.px(x + w // 2 + 1, y + 5, ink)        # a crack
    px, py = (x + w - 2, y + h - 3) if rng.integers(0, 2) else (x - 1, y + h - 2)
    if 0 <= px < T - 4:
        cv.rrect(px, py, 4, 3, C("earth", 2), ink, r=1)
        cv.px(px + 1, py + 1, C("earth", 3))
    return cv


def ore(kind, seed):
    rng = np.random.default_rng(seed)
    cv = Canvas(T, T)
    S.ore(cv, 0, 0, kind, rng)
    return cv


class Atlas:
    def __init__(self, width=256):
        self.width = width
        self.items = []   # (name, canvas)

    def add(self, name, cv):
        self.items.append((name, cv))

    def build(self):
        # shelf packing, sorted by height
        items = sorted(self.items, key=lambda it: -it[1].h)
        x = y = shelf = 0
        placed = {}
        for name, cv in items:
            if x + cv.w > self.width:
                x, y, shelf = 0, y + shelf, 0
            placed[name] = (x, y, cv.w, cv.h)
            x += cv.w
            shelf = max(shelf, cv.h)
        height = y + shelf
        img = Canvas(self.width, height)
        for name, cv in items:
            px, py, _, _ = placed[name]
            img.blit(cv.a, px, py)
        return img, placed


def main():
    out = os.path.join(ROOT, "assets", "tiles")
    os.makedirs(out, exist_ok=True)
    gb = grass_base()
    Image.fromarray(gb.a, "RGBA").save(os.path.join(out, "grass_base.png"))

    at = Atlas()
    for v in range(10):
        at.add("tuft_%d" % v, tuft(100 + v))
    for v in range(4):
        at.add("tall_%d" % v, tuft(200 + v, tall=True))
        at.add("sand_%d" % v, sand(300 + v))
    for mask in range(16):
        for v in range(2):
            at.add("water_%d_%d" % (mask, v), water(mask, 400 + mask * 7 + v))
            at.add("blight_%d_%d" % (mask, v), blight(mask, 600 + mask * 7 + v))
            at.add("withered_%d_%d" % (mask, v), withered(mask, 1200 + mask * 7 + v))
        at.add("wither_%d" % mask, wither(mask))
    for kind, code in (("iron", "i"), ("coal", "o"), ("stone", "r"), ("copper", "c"), ("salt", "s")):
        for v in range(4):
            cv = boulder(900 + v * 17) if kind == "stone" else ore(code, 800 + v * 13 + ord(code))
            at.add("ore_%s_%d" % (kind, v), cv)
    for v in range(3):
        at.add("tree_%d" % v, S.tree(v, "fruit" if v == 2 else "round"))
    for v in range(2):
        at.add("bush_%d" % v, S.bush(v * 5))

    img, placed = at.build()
    Image.fromarray(img.a, "RGBA").save(os.path.join(out, "terrain.png"))
    with open(os.path.join(out, "terrain.lua"), "w") as f:
        f.write("-- GENERATED by tools/export_tiles.py. name = {x, y, w, h}\nreturn {\n")
        for name in sorted(placed):
            f.write('  ["%s"] = {%d, %d, %d, %d},\n' % ((name,) + placed[name]))
        f.write("}\n")
    print("atlas %dx%d, %d entries -> assets/tiles/" % (img.w, img.h, len(placed)))


if __name__ == "__main__":
    main()
