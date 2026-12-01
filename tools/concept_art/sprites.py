"""Concept sprites for FactoryLite: terrain, buildings, units, items.

Style rules (see docs/ART.md):
  * 16x16 tiles. Buildings are 1x1, 2x2 or 3x3 tiles.
  * Advance Wars clarity for anything you build: dark ink outline, flat
    readable colour blocks, one highlight edge, a 2-3 px "front lip".
  * Golden Sun lushness for nature: dithered grass, soft shading, flowers.
  * Solarpunk signature: cream bodies, gold trim, teal glass, a moss tuft
    or vine on every building.  The Blight is violet/magenta + rust, the
    only place those hues appear, so it reads instantly.
"""
import math
import numpy as np
from pix import Canvas, C, CH, INK, WHITE, sprite, darker, lighter, mix, BAYER4, STYLE
BRIGHT = STYLE == "bright"

T = 16
OUT = C("ink", 0)


def outline(spr, c=OUT):
    """Add a 1px outline around a sprite's silhouette (grows canvas by 1)."""
    a = spr.a if isinstance(spr, Canvas) else spr
    h, w = a.shape[:2]
    o = Canvas(w + 2, h + 2)
    m = np.zeros((h + 2, w + 2), bool)
    m[1:-1, 1:-1] = a[:, :, 3] > 0
    grow = m.copy()
    grow[1:, :] |= m[:-1, :]
    grow[:-1, :] |= m[1:, :]
    grow[:, 1:] |= m[:, :-1]
    grow[:, :-1] |= m[:, 1:]
    edge = grow & ~m
    o.a[edge, :3] = c
    o.a[edge, 3] = 255
    o.blit(a, 1, 1)
    return o


def moss(cv, x, y, flip=False):
    """Little moss/leaf tuft - every building gets one."""
    pts = [(0, 1, "g"), (1, 0, "h"), (1, 1, "G"), (2, 1, "h"), (2, 0, "H"),
           (3, 1, "G"), (1, 2, "g"), (2, 2, "g"), (0, 2, "g")]
    for dx, dy, ch in pts:
        cv.px(x + (-dx if flip else dx), y + dy, CH[ch])


def body(cv, x, y, w, h, top, lip=3, r=2):
    """Generic building body: outline, top face, highlight, darker front lip."""
    cv.rrect(x, y, w, h, top, OUT, r=r)
    front = darker(top)
    cv.rect(x + 1, y + h - 1 - lip, w - 2, lip, front)
    cv.rect(x + 2, y + h - 1 - lip, w - 4, 1, darker(front))  # crease
    cv.rect(x + 2, y + 1, w - 4, 1, lighter(top))            # top highlight
    cv.rect(x + 1, y + 2, 1, h - 4 - lip, lighter(top))
    # re-stamp the rounded corners of the lip
    cv.px(x + 1, y + h - 2, OUT)
    cv.px(x + w - 2, y + h - 2, OUT)


# ---------------------------------------------------------------------------
# Terrain
# ---------------------------------------------------------------------------
class Terrain:
    """Renders a tile map (list of strings) into a Canvas.

    Tile codes: '.' grass, ',' tall grass, 'w' water, 's' sand, 'd' soil path,
    'X' blight ground.  Ore overlays come from a separate map:
    'i' iron, 'c' copper, 'o' coal, 'r' stone, 'y' sunstone, 'z' scrap.
    """

    def __init__(self, tiles, ores=None, blight_field=None, seed=7):
        self.tiles = tiles
        self.ores = ores
        self.H, self.W = len(tiles), len(tiles[0])
        self.rng = np.random.default_rng(seed)
        self.cv = Canvas(self.W * T, self.H * T)
        self.blight = blight_field  # per-pixel 0..1, >0.5 = blighted
        self.seed = seed

    def t(self, x, y):
        if 0 <= x < self.W and 0 <= y < self.H:
            return self.tiles[y][x]
        return "."

    def render(self):
        from pix import fbm
        cv = self.cv
        n = fbm(cv.w, cv.h, self.seed, (24, 12, 6))
        g0, g1, g2, g3 = C("leaf", 1), C("leaf", 2), C("leaf", 3), C("leaf", 4)
        for py in range(cv.h):
            for px in range(cv.w):
                tile = self.t(px // T, py // T)
                v = n[py, px] + (BAYER4[py % 4, px % 4] - 0.5) * 0.18
                if tile in ".," and BRIGHT:
                    v = n[py, px] + (BAYER4[py % 4, px % 4] - 0.5) * 0.06
                    c = g2 if v > 0.6 else g1
                    cv.a[py, px, :3] = c
                elif tile in ".,":
                    c = g2 if v > 0.58 else g1 if v > 0.30 else g0 if v < 0.22 else g1
                    cv.a[py, px, :3] = c
                elif tile == "w":
                    c = C("water", 2) if v > 0.45 else C("water", 1)
                    cv.a[py, px, :3] = c
                elif tile == "s":
                    cv.a[py, px, :3] = C("earth", 4) if v > 0.4 else C("earth", 3)
                elif tile == "d":
                    cv.a[py, px, :3] = C("earth", 3) if v > 0.45 else C("earth", 2)
                else:
                    cv.a[py, px, :3] = g1
                cv.a[py, px, 3] = 255
        for ty in range(self.H):
            for tx in range(self.W):
                tile = self.t(tx, ty)
                if tile in ".,":
                    self.grass_detail(tx, ty, tall=(tile == ","))
                elif tile == "w":
                    self.water_detail(tx, ty)
                elif tile == "d":
                    self.soil_detail(tx, ty)
        self.shores()
        if self.blight is not None:
            self.apply_blight()
        if self.ores:
            for ty in range(self.H):
                for tx in range(self.W):
                    o = self.ores[ty][tx]
                    if o != ".":
                        ore(cv, tx * T, ty * T, o, self.rng)
        return cv

    def grass_detail(self, tx, ty, tall=False):
        cv, r = self.cv, self.rng
        x0, y0 = tx * T, ty * T
        n_tufts = r.integers(0, 2) + (3 if tall else 0) if BRIGHT else r.integers(2, 5) + (4 if tall else 0)
        for _ in range(n_tufts):
            x, y = x0 + r.integers(1, 14), y0 + r.integers(2, 15)
            dark, light = C("leaf", 0), C("leaf", 3)
            cv.px(x, y, dark); cv.px(x + 2, y, dark); cv.px(x + 1, y + 1, dark)
            cv.px(x, y - 1, light); cv.px(x + 2, y - 1, light)
            if tall:
                cv.px(x + 1, y - 1, C("leaf", 4)); cv.px(x + 1, y - 2, light)
        if r.random() < 0.22:
            x, y = x0 + r.integers(3, 12), y0 + r.integers(3, 12)
            petal = [WHITE, C("bloom", 2), C("sun", 3), C("bloom", 1)][r.integers(0, 4)]
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                cv.px(x + dx, y + dy, petal)
            cv.px(x, y, C("sun", 2))
            cv.px(x, y + 2, C("leaf", 0))

    def water_detail(self, tx, ty):
        cv, r = self.cv, self.rng
        x0, y0 = tx * T, ty * T
        for _ in range(r.integers(1, 3)):
            x, y, l = x0 + r.integers(1, 10), y0 + r.integers(2, 14), r.integers(3, 6)
            cv.rect(x, y, l, 1, C("water", 3))
            cv.rect(x + 1, y + 1, l - 2, 1, C("water", 1))
        if r.random() < 0.4:
            cv.px(x0 + r.integers(2, 14), y0 + r.integers(2, 14), C("water", 4))

    def soil_detail(self, tx, ty):
        cv, r = self.cv, self.rng
        for _ in range(3):
            x, y = tx * T + r.integers(1, 14), ty * T + r.integers(1, 14)
            cv.px(x, y, C("earth", 1)); cv.px(x + 1, y, C("earth", 4))

    def shores(self):
        cv = self.cv
        for ty in range(self.H):
            for tx in range(self.W):
                if self.t(tx, ty) != "w":
                    continue
                x0, y0 = tx * T, ty * T
                if self.t(tx, ty - 1) != "w":   # bank seen from above: cliff face
                    cv.rect(x0, y0, T, 2, C("earth", 2))
                    cv.rect(x0, y0 + 2, T, 1, C("earth", 1))
                    cv.rect(x0, y0 + 3, T, 1, C("water", 4))
                if self.t(tx, ty + 1) != "w":
                    cv.rect(x0, y0 + T - 1, T, 1, C("leaf", 0))
                    cv.rect(x0, y0 + T - 2, T, 1, C("water", 4))
                if self.t(tx - 1, ty) != "w":
                    cv.rect(x0, y0, 1, T, C("leaf", 0))
                    cv.rect(x0 + 1, y0 + 1, 1, T - 2, C("water", 4))
                if self.t(tx + 1, ty) != "w":
                    cv.rect(x0 + T - 1, y0, 1, T, C("leaf", 0))
                    cv.rect(x0 + T - 2, y0 + 1, 1, T - 2, C("water", 4))

        # round off convex water corners so shores read as organic
        for ty in range(self.H):
            for tx in range(self.W):
                if self.t(tx, ty) != "w":
                    continue
                x0, y0 = tx * T, ty * T
                for (sx, sy, nx, ny) in ((0, 0, -1, -1), (1, 0, 1, -1), (0, 1, -1, 1), (1, 1, 1, 1)):
                    if self.t(tx + nx, ty) != "w" and self.t(tx, ty + ny) != "w":
                        land = self.t(tx + nx, ty)
                        base = C("earth", 3) if land == "s" else C("leaf", 1)
                        cxp = x0 + (0 if sx == 0 else T - 1)
                        cyp = y0 + (0 if sy == 0 else T - 1)
                        for j in range(6):
                            for i in range(6):
                                if (5 - i) ** 2 + (5 - j) ** 2 > 25:
                                    px = cxp + (i if sx == 0 else -i)
                                    py = cyp + (j if sy == 0 else -j)
                                    cv.px(px, py, base)
                                elif (5 - i) ** 2 + (5 - j) ** 2 > 16:
                                    px = cxp + (i if sx == 0 else -i)
                                    py = cyp + (j if sy == 0 else -j)
                                    cv.px(px, py, C("earth", 2) if sy == 0 else C("water", 4))

    def apply_blight(self):
        cv, f, r = self.cv, self.blight, self.rng
        b0, b1, b2, b3, b4 = (C("blight", i) for i in range(5))
        for py in range(cv.h):
            for px in range(cv.w):
                v = f[py, px] + (BAYER4[py % 4, px % 4] - 0.5) * 0.12
                if v > 0.5:
                    if self.t(px // T, py // T) == "w":
                        cv.a[py, px, :3] = b2 if v > 0.6 else C("water", 1)
                    else:
                        cv.a[py, px, :3] = b1 if (v > 0.62 or (px * 7 + py * 3) % 11) else b2
                elif v > 0.44:   # withered fringe: dead, grey-violet grass
                    c = tuple(int(k) for k in cv.a[py, px, :3])
                    cv.a[py, px, :3] = mix(c, b2, 0.45)
        # glowing cracks and dead tufts inside blight
        for _ in range(int(f.size / 900)):
            x, y = r.integers(0, cv.w), r.integers(0, cv.h)
            if f[y, x] > 0.62:
                for k in range(r.integers(3, 7)):
                    cv.px(x, y, b3 if k % 2 else b4)
                    x += r.integers(-1, 2); y += r.integers(0, 2)
            elif f[y, x] > 0.52:
                cv.px(x, y, C("stone", 1)); cv.px(x + 2, y, C("stone", 1))
                cv.px(x + 1, y + 1, C("stone", 1)); cv.px(x, y - 1, b3)


ORE_COLORS = {
    "i": ("iron", (1, 2, 3)), "c": ("copper", (1, 2, 3)),
    "o": ("ink", (0, 1, 2)), "r": ("stone", (1, 2, 3)),
    "y": ("sun", (1, 3, 4)), "z": ("rust", (0, 1, 2)),
}


def ore(cv, x0, y0, kind, rng):
    if kind == "y":
        for _ in range(3):
            x, y = x0 + rng.integers(2, 12), y0 + rng.integers(3, 12)
            h = rng.integers(3, 6)
            for k in range(h):
                cv.px(x, y - k, C("sun", 3) if k < h - 1 else C("sun", 4))
                cv.px(x + 1, y - k, C("sun", 2))
            cv.px(x - 1, y, C("sun", 0)); cv.px(x + 2, y, C("sun", 0))
            cv.px(x, y + 1, C("sun", 0)); cv.px(x + 1, y + 1, C("sun", 0))
        return
    if kind == "s":                       # salt (D70): white crystal clusters on pale rock
        for _ in range(rng.integers(2, 4)):
            x, y = x0 + rng.integers(2, 11), y0 + rng.integers(4, 12)
            cv.rect(x - 1, y + 1, 5, 1, C("leaf", 0))                 # contact shadow
            cv.rrect(x - 1, y - 1, 5, 3, C("stone", 3), C("stone", 1), r=1)
            h = int(rng.integers(3, 6))
            for k in range(h):
                cv.px(x, y - 1 - k, C("cream", 3) if k < h - 1 else WHITE)
                cv.px(x + 1, y - 1 - k, C("cream", 2))
            cv.px(x + 2, y - 2, C("cream", 3)); cv.px(x + 2, y - 3, WHITE)
            cv.px(x - 1, y - 1, C("bloom", 2))
        return
    ramp, (d, m, l) = ORE_COLORS[kind]
    for _ in range(rng.integers(2, 4)):
        x, y = x0 + rng.integers(1, 10), y0 + rng.integers(2, 11)
        w, h = rng.integers(4, 7), rng.integers(3, 5)
        cv.rect(x, y + h, w, 1, C("leaf", 0))                    # contact shadow
        cv.rrect(x, y, w, h, C("stone", 2), C("stone", 0), r=1)
        cv.rect(x + 1, y + 1, w - 2, 1, C("stone", 3))
        for _ in range(2):
            sx, sy = x + rng.integers(1, max(2, w - 1)), y + rng.integers(1, max(2, h - 1))
            cv.px(sx, sy, C(ramp, m)); cv.px(sx + 1, sy, C(ramp, l))
            cv.px(sx, sy + 1, C(ramp, d))


def tree(seed=0, kind="round"):
    """A 2x2-tile tree (canopy overlaps tiles above)."""
    rng = np.random.default_rng(seed)
    cv = Canvas(32, 36)
    cv.rect(14, 24, 4, 8, C("earth", 1))
    cv.rect(15, 24, 1, 7, C("earth", 2))
    blobs = [(16, 14, 11), (9, 17, 7), (23, 17, 7), (16, 8, 7), (11, 10, 6), (21, 10, 6)]
    for (bx, by, br) in blobs:
        cv.disc(bx, by + 1, br, C("leaf", 0))
    for (bx, by, br) in blobs:
        cv.disc(bx, by, br - 1, C("leaf", 1))
    for (bx, by, br) in blobs:
        cv.disc(bx - 1, by - 1, br - 3, C("leaf", 2))
    for (bx, by, br) in blobs:
        cv.disc(bx - 2, by - 2, max(1, br - 5), C("leaf", 3))
    for _ in range(8):
        x, y = rng.integers(6, 26), rng.integers(4, 20)
        cv.px(x, y, C("leaf", 4))
    if kind == "fruit":
        for _ in range(5):
            x, y = rng.integers(7, 25), rng.integers(6, 20)
            cv.px(x, y, C("bloom", 1)); cv.px(x + 1, y, C("bloom", 2))
    return outline(cv, C("leaf", 0))


def bush(seed=0):
    cv = Canvas(14, 11)
    cv.disc(7, 6, 5, C("leaf", 1))
    cv.disc(4, 7, 3, C("leaf", 1))
    cv.disc(10, 7, 3, C("leaf", 1))
    cv.disc(6, 5, 3, C("leaf", 2))
    cv.disc(5, 4, 1, C("leaf", 3))
    cv.px(9, 6, C("bloom", 2)); cv.px(4, 8, C("bloom", 2))
    return outline(cv, C("leaf", 0))


# ---------------------------------------------------------------------------
# Logistics
# ---------------------------------------------------------------------------
BELT_RAILS = {1: ("stone", 1 if BRIGHT else 2), 2: ("teal", 2), 3: ("sun", 2)}


def conveyor(frame=0, tier=1, ins=("W",), out="E", step=2):
    """Conveyor tile. Drawn facing east, then rotated. Corners via `ins`."""
    cv = Canvas(T, T)
    rail = C(*BELT_RAILS[tier])
    surf, chev = (C("stone", 2), C("sun", 2)) if BRIGHT else (C("ink", 1), C("ink", 2))
    cv.rect(0, 0, T, T, surf)
    # chevrons scroll toward the exit
    for k in range(-1, 3):
        cx = (k * 8 + frame * step) % 16
        for d in range(4):
            cv.px(cx + d, 4 + d, chev); cv.px(cx + d, 11 - d, chev)
            cv.px(cx + d + 1, 4 + d, chev); cv.px(cx + d + 1, 11 - d, chev)
    # rails on the sides that are not connected
    sides = {"N", "S", "E", "W"} - set(ins) - {out}
    rot = {"E": 0, "N": 1, "W": 2, "S": 3}[out]
    # map world sides into the east-facing frame
    inv = {0: {"N": "N", "S": "S", "E": "E", "W": "W"},
           1: {"N": "E", "E": "S", "S": "W", "W": "N"},
           2: {"N": "S", "S": "N", "E": "W", "W": "E"},
           3: {"N": "W", "W": "S", "S": "E", "E": "N"}}[rot]
    local = {inv[s] for s in sides}
    for s in local:
        if s == "N":
            cv.rect(0, 0, T, 3, rail); cv.rect(0, 0, T, 1, OUT); cv.rect(0, 3, T, 1, OUT)
            cv.rect(0, 1, T, 1, lighter(rail))
        if s == "S":
            cv.rect(0, 13, T, 3, rail); cv.rect(0, 15, T, 1, OUT); cv.rect(0, 12, T, 1, OUT)
            cv.rect(0, 13, T, 1, lighter(rail))
        if s == "W":
            cv.rect(0, 0, 3, T, rail); cv.rect(0, 0, 1, T, OUT); cv.rect(3, 0, 1, T, OUT)
        if s == "E":
            cv.rect(13, 0, 3, T, rail); cv.rect(15, 0, 1, T, OUT); cv.rect(12, 0, 1, T, OUT)
    # rivets
    for s in local:
        if s in "NS":
            yy = 1 if s == "N" else 14
            for xx in (3, 11):
                cv.px(xx, yy, C("stone", 4))
    return cv.rot(rot)


def pipe(conn, fluid="water"):
    """Pipe tile connecting to the set of sides in `conn`."""
    cv = Canvas(T, T)
    body_c = C("teal", 1)
    def arm(x, y, w, h, horiz):
        cv.rect(x, y, w, h, body_c)
        if horiz:
            cv.rect(x, y, w, 1, OUT); cv.rect(x, y + h - 1, w, 1, OUT)
            cv.rect(x, y + 1, w, 1, C("teal", 3)); cv.rect(x, y + h - 2, w, 1, C("teal", 0))
        else:
            cv.rect(x, y, 1, h, OUT); cv.rect(x + w - 1, y, 1, h, OUT)
            cv.rect(x + 1, y, 1, h, C("teal", 3)); cv.rect(x + w - 2, y, 1, h, C("teal", 0))
    if "E" in conn: arm(8, 4, 8, 8, True)
    if "W" in conn: arm(0, 4, 8, 8, True)
    if "N" in conn: arm(4, 0, 8, 8, False)
    if "S" in conn: arm(4, 8, 8, 8, False)
    cv.rrect(3, 3, 10, 10, C("teal", 1), OUT, r=2)
    cv.rect(5, 5, 6, 4, C("water", 2) if fluid == "water" else C("leaf", 3))
    cv.rect(5, 5, 6, 1, C("water", 4) if fluid == "water" else C("leaf", 5))
    cv.px(4, 4, C("teal", 3))
    return cv


def junction():
    cv = Canvas(T, T)
    body(cv, 0, 0, 16, 16, C("stone", 2), lip=2)
    cv.rect(3, 6, 10, 3, C("ink", 1)); cv.rect(6, 3, 3, 10, C("ink", 1))
    cv.px(7, 7, C("sun", 3))
    return cv


def bridge_end():
    cv = Canvas(T, T)
    body(cv, 1, 1, 14, 14, C("stone", 2), lip=2)
    cv.rrect(4, 4, 8, 7, C("ink", 1), OUT, r=1)
    cv.rect(6, 6, 4, 3, C("sun", 2))
    moss(cv, 2, 1)
    return cv


def sorter(item_c):
    cv = Canvas(T, T)
    body(cv, 0, 0, 16, 16, C("cream", 2), lip=2)
    cv.rrect(4, 3, 8, 8, item_c, OUT, r=1)
    cv.px(5, 4, lighter(item_c))
    return cv


def chest():
    cv = Canvas(T, T)
    body(cv, 1, 2, 14, 13, C("earth", 3), lip=3)
    cv.rect(2, 6, 12, 1, C("earth", 1))
    cv.rect(7, 5, 2, 3, C("sun", 2)); cv.px(7, 5, C("sun", 4))
    return cv


def lamp(lit=False):
    """Coal lamp: a brass post with a lantern that glows at night."""
    cv = Canvas(T, T)
    cv.rect(4, 13, 8, 2, OUT); cv.rect(5, 13, 6, 1, C("stone", 2))          # base
    cv.rect(7, 6, 2, 8, OUT); cv.px(7, 7, C("sun", 1)); cv.rect(7, 8, 1, 5, C("sun", 1))
    cv.rrect(4, 1, 8, 7, C("sun", 1), OUT, r=1)                               # lantern frame
    glass = C("sun", 4) if lit else C("teal", 1)
    cv.rect(5, 2, 6, 4, glass)
    if lit:
        cv.rect(6, 3, 4, 2, WHITE)
        cv.px(7, 4, C("sun", 3)); cv.px(8, 4, C("sun", 3))
    else:
        cv.px(5, 2, C("teal", 3))
    cv.rect(6, 0, 4, 1, OUT); cv.px(7, 0, C("sun", 2))                        # cap
    moss(cv, 10, 12)
    return cv


# ---------------------------------------------------------------------------
# Agriculture (D63)
# ---------------------------------------------------------------------------
def seed_greenhouse(frame=0):
    """2x2 glasshouse with Pip plants inside (Level 1's Greenhouse, D63)."""
    cv = Canvas(32, 32)
    body(cv, 1, 14, 30, 17, C("cream", 2), lip=3)
    cv.rrect(3, 2, 26, 20, C("teal", 2), OUT, r=6)                    # glass dome
    cv.rect(5, 4, 22, 1, C("teal", 3))
    for x in (9, 16, 23):
        cv.rect(x, 3, 1, 18, C("sun", 2))                              # brass ribs
    cv.rect(4, 11, 24, 1, C("sun", 2))
    for (px, py) in ((7, 16), (13, 15), (19, 16), (25, 15)):           # plants in rows
        cv.rect(px, py, 1, 4, C("leaf", 1))
        cv.px(px - 1, py, C("leaf", 3)); cv.px(px + 1, py - 1, C("leaf", 4)); cv.px(px, py - 1, C("leaf", 3))
    cv.rect(5, 6, 3, 2, WHITE if frame == 0 else C("teal", 3))         # glint
    cv.px(22 + frame, 6, WHITE)
    moss(cv, 26, 27)
    return cv


def greenhouse_big(frame=0):
    """Greenhouse, 3x3 (D98): a long glasshouse with three rows of Pip plants."""
    cv = Canvas(48, 48)
    body(cv, 1, 20, 46, 27, C("cream", 2), lip=4)
    cv.rrect(3, 2, 42, 30, C("teal", 2), OUT, r=8)                      # glass dome
    cv.rect(6, 5, 36, 1, C("teal", 3))
    for x in (11, 18, 24, 30, 37):
        cv.rect(x, 3, 1, 28, C("sun", 2))                               # brass ribs
    cv.rect(4, 15, 40, 1, C("sun", 2))
    for row, py in enumerate((22, 28, 34)):                              # three rows of plants
        for k, px in enumerate(range(7, 44, 6)):
            y = py - (k + row) % 2
            cv.rect(px, y, 1, 4, C("leaf", 1))
            cv.px(px - 1, y, C("leaf", 3)); cv.px(px + 1, y - 1, C("leaf", 4)); cv.px(px, y - 1, C("leaf", 3))
    cv.rect(7, 8, 4, 3, WHITE if frame == 0 else C("teal", 3))           # glint
    cv.px(34 + frame, 8, WHITE)
    moss(cv, 41, 43)
    return cv


def electric_drill_big(frame=0):
    """Electric Drill, 3x3 (D98): a clean cream drill with a big bit, copper coils, a bolt."""
    cv = Canvas(48, 48)
    body(cv, 0, 1, 48, 47, C("cream", 2), lip=5)
    cv.disc(24, 21, 14, OUT); cv.disc(24, 21, 13, C("stone", 0)); cv.disc(24, 22, 10, C("ink", 1))
    a = frame * math.pi / 8
    for k in range(3):
        ang = a + k * 2 * math.pi / 3
        ex, ey = 24 + math.cos(ang) * 11, 21 + math.sin(ang) * 11
        cv.line(24, 21, ex, ey, C("sun", 2)); cv.line(24, 22, ex, ey + 1, C("sun", 1))
    cv.disc(24, 21, 3, C("sun", 3)); cv.px(23, 20, C("sun", 4))
    for y in (5, 9, 13):
        cv.rect(3, y, 6, 2, C("copper", 2)); cv.rect(3, y, 6, 1, C("copper", 3))
        cv.rect(39, y, 6, 2, C("copper", 2)); cv.rect(39, y, 6, 1, C("copper", 3))
    for x, y in ((41, 33), (40, 34), (39, 35), (40, 35), (41, 35), (40, 36), (39, 37)):
        cv.px(x, y, C("sun", 3))
    cv.rect(40, 4, 3, 3, C("teal", 2))
    moss(cv, 4, 38)
    return cv


def crusher_oblong(frame=0, vertical=True):
    """Stone Crusher, 2x3 (D98): the hopper and two grinding wheels laid out along the
    long side. vertical: 32x48 (2 wide, 3 deep); else 48x32."""
    W, H = (32, 48) if vertical else (48, 32)
    cv = Canvas(W, H)
    body(cv, 0, 2, W, H - 2, C("stone", 1), lip=4)
    cv.rect(2, 6, W - 4, 1, C("stone", 0))
    hx, hy = (7, 0) if vertical else (4, 0)
    cv.rrect(hx, hy, 18, 9, C("stone", 2), OUT, r=1)
    cv.rect(hx + 2, hy + 2, 14, 5, C("ink", 1))
    for (x, y) in ((2, 4), (5, 3), (8, 5), (11, 3)):
        cv.px(hx + x, y, C("earth", 3)); cv.px(hx + x + 1, y, C("earth", 2))
    wheels = ((16, 18), (16, 32)) if vertical else ((28, 15), (40, 15))
    for i, (cx, cy) in enumerate(wheels):
        cv.disc(cx, cy, 6, OUT); cv.disc(cx, cy, 5, C("stone", 3)); cv.disc(cx, cy, 2, C("stone", 1))
        turn = (frame * 0.4) * (1 if i == 0 else -1)
        for k in range(6):
            ang = turn + k * math.pi / 3
            cv.px(int(round(cx + math.cos(ang) * 5)), int(round(cy + math.sin(ang) * 5)), OUT)
        cv.px(cx, cy, C("sun", 3))
    bits = ((15, 42), (17, 43), (16, 44)) if vertical else ((33, 26), (35, 27), (34, 28))
    for (x, y) in bits:
        cv.px(x, y, C("leaf", 3))
    return cv


def battery_oblong(level=0, vertical=True):
    """Battery bank, 2x3 (D98): four cells; `level` 0..4 of them lit. vertical: 32x48."""
    W, H = (32, 48) if vertical else (48, 32)
    cv = Canvas(W, H)
    body(cv, 1, 1, W - 2, H - 1, C("cream", 2), lip=4)
    if vertical:
        cells = [(5, 5 + k * 9, 22, 7) for k in range(4)]                 # bars stacked
    else:
        cells = [(5 + k * 10, 5, 7, 20) for k in range(4)]                # cells side by side
    for k, (x, y, w, h) in enumerate(cells):
        cv.rrect(x, y, w, h, OUT, OUT, r=1)
        cv.rect(x + 1, y + 1, w - 2, h - 2, C("ink", 1))
        if k < level:
            cv.rect(x + 1, y + 1, w - 2, h - 2, C("leaf", 3))
            if vertical: cv.rect(x + 1, y + 1, w - 2, 1, C("leaf", 4))
            else: cv.rect(x + 1, y + 1, 1, h - 2, C("leaf", 4))
    cv.rect(4, H - 7, W - 8, 2, C("cream", 3))                         # a band of salt
    moss(cv, W - 5, 2, flip=True)
    return cv


def water_pump(frame=0):
    cv = Canvas(T, T)
    body(cv, 1, 6, 14, 9, C("stone", 2), lip=2)
    cv.rect(6, 1, 4, 8, C("teal", 1)); cv.rect(6, 1, 1, 8, OUT); cv.rect(9, 1, 1, 8, OUT)
    cv.rect(5, 0, 6, 2, C("teal", 2)); cv.rect(5, 0, 6, 1, OUT)
    hx = 11 if frame == 0 else 12
    cv.rect(hx, 3 - frame, 4, 1, C("red", 1)); cv.px(hx + 3, 2 - frame, C("red", 2))   # handle
    cv.rect(3, 9, 4, 3, C("water", 2)); cv.px(3, 9, C("water", 4))
    return cv


def pipe_ug(rot=1):
    """Underground pipe: a pipe arm at the back, a capped hole facing `rot`."""
    cv = Canvas(T, T)
    # draw facing east (rot 1): arm comes in from the west, cap on the east
    cv.rect(0, 4, 8, 8, C("teal", 1))
    cv.rect(0, 4, 8, 1, OUT); cv.rect(0, 11, 8, 1, OUT); cv.rect(0, 5, 8, 1, C("teal", 3))
    cv.rrect(5, 2, 10, 12, C("stone", 2), OUT, r=2)
    cv.rect(8, 4, 5, 8, C("ink", 0)); cv.rect(9, 5, 3, 6, C("ink", 1))
    cv.px(13, 7, C("sun", 3)); cv.px(13, 8, C("sun", 3))
    k = {0: 1, 1: 0, 2: 3, 3: 2}[rot]           # np.rot90 turns counter-clockwise
    return cv.rot(k) if k else cv


def bloom_sprinkler(frame=0):
    """Bloom Sprinkler (Level 2): the Irrigator's next tier, waters AND fertilizes;
    a hopper of green Minerals, a brass head and flowers round its base."""
    cv = irrigator(frame)
    cv.rrect(5, 9, 6, 4, C("earth", 2), OUT, r=1)             # the Minerals hopper
    cv.px(6, 10, C("leaf", 3)); cv.px(8, 11, C("leaf", 4)); cv.px(9, 10, C("leaf", 3))
    for (x, y, c) in ((1, 13, "bloom"), (13, 12, "bloom"), (2, 3, "sun"), (13, 2, "bloom")):
        cv.px(x, y, C(c, 2)); cv.px(x + 1, y, C(c, 1)); cv.px(x, y + 1, C(c, 1)); cv.px(x, y - 1, C("leaf", 3))
    return cv


def belt_ug(rot=1):
    """Underground belt (Level 2): a belt stub at the back, a dark tunnel mouth facing `rot`."""
    cv = Canvas(T, T)
    # facing east (rot 1): the belt comes in from the west
    cv.rect(0, 3, 8, 10, C("ink", 1))
    cv.rect(0, 3, 8, 1, OUT); cv.rect(0, 12, 8, 1, OUT)
    for k in range(0, 8, 4):                      # chevrons on the stub
        cv.px(k + 1, 6, C("stone", 2)); cv.px(k + 2, 7, C("stone", 2)); cv.px(k + 2, 8, C("stone", 2))
        cv.px(k + 1, 9, C("stone", 2))
    cv.rrect(5, 1, 10, 14, C("stone", 2), OUT, r=2)
    cv.rect(8, 3, 5, 10, C("ink", 0)); cv.rect(9, 4, 3, 8, C("ink", 1))
    cv.rect(7, 2, 1, 12, C("sun", 2)); cv.px(7, 2, C("sun", 4))
    k = {0: 1, 1: 0, 2: 3, 3: 2}[rot]
    return cv.rot(k) if k else cv


def splitter(rot=1):
    """Splitter (Level 2): a belt in from the back, out to the left and right in turn."""
    cv = Canvas(T, T)
    # facing east (rot 1): input from the west, outputs north and south
    body(cv, 0, 0, 16, 16, C("stone", 2), lip=2)
    cv.rect(1, 6, 8, 4, C("ink", 1))                    # the input lane
    cv.rect(6, 1, 4, 14, C("ink", 1))                   # the two output lanes
    for (x, y) in ((7, 3), (8, 2), (9, 3)):             # arrow up
        cv.px(x, y, C("sun", 3))
    for (x, y) in ((7, 12), (8, 13), (9, 12)):          # arrow down
        cv.px(x, y, C("sun", 3))
    cv.px(3, 7, C("stone", 3)); cv.px(4, 8, C("stone", 3)); cv.px(3, 8, C("stone", 3))
    cv.px(8, 7, C("sun", 2)); cv.px(8, 8, C("sun", 2))
    k = {0: 1, 1: 0, 2: 3, 3: 2}[rot]
    return cv.rot(k) if k else cv


def irrigator(frame=0):
    cv = Canvas(T, T)
    cv.rect(7, 6, 2, 8, C("stone", 3)); cv.rect(7, 6, 1, 8, OUT)
    cv.rrect(4, 12, 8, 3, C("stone", 2), OUT, r=1)
    cv.rrect(4, 3, 8, 4, C("teal", 1), OUT, r=1)
    cv.px(5 + frame * 4, 4, C("teal", 3))
    drops = ((1, 2), (14, 3), (2, 8), (13, 9)) if frame else ((3, 1), (12, 1), (0, 5), (15, 6))
    for (x, y) in drops:
        cv.px(x, y, C("water", 3))
    return cv


def harvester(frame=0):
    cv = Canvas(32, 32)
    body(cv, 1, 4, 30, 27, C("leaf", 3), lip=4)
    cv.rrect(5, 7, 22, 12, C("cream", 2), OUT, r=3)                    # seed hopper
    cv.rect(7, 9, 18, 2, C("earth", 3))
    for k in range(4):
        cv.disc(9 + k * 5, 14, 1, C("earth", 3))
    # spinning reel at the bottom
    for k in range(5):
        x = 4 + k * 6 + (frame * 3)
        cv.rect(x % 26 + 3, 22, 2, 5, C("sun", 2))
    cv.rect(3, 21, 26, 1, OUT); cv.rect(3, 27, 26, 1, OUT)
    moss(cv, 3, 3)
    return cv


# ---------------------------------------------------------------------------
# Production
# ---------------------------------------------------------------------------
def core(frame=0):
    """3x3 Seed Vault - the player's base/storage."""
    cv = Canvas(48, 48)
    body(cv, 0, 1, 48, 47, C("cream", 2), lip=4)
    # side ports (item intake)
    for (x, y, w, h) in ((20, 1, 8, 3), (20, 43, 8, 3), (1, 20, 3, 8), (44, 20, 3, 8)):
        cv.rect(x, y, w, h, C("ink", 1))
        cv.rect(x + 1, y + 1, max(1, w - 2), max(1, h - 2), C("sun", 2))
    cv.ring(24, 22, 17, C("sun", 1), 2)
    cv.ring(24, 22, 16, C("sun", 3), 1)
    cv.disc(24, 22, 14, OUT)
    cv.disc(24, 22, 13, C("teal", 1))
    cv.disc(23, 21, 11, C("teal", 2))
    # sapling inside
    cv.rect(23, 20, 2, 10, C("earth", 2))
    cv.rect(24, 21, 1, 8, C("earth", 3))
    for (lx, ly) in ((18, 16), (26, 13), (21, 11)):
        cv.disc(lx + 2, ly + 2, 3, C("leaf", 2))
        cv.disc(lx + 1, ly + 1, 2, C("leaf", 3))
        cv.px(lx, ly, C("leaf", 5))
    glow = [C("sun", 4), C("sun", 3)][frame % 2]
    for (gx, gy) in ((17, 24), (30, 19), (28, 27), (19, 13)):
        cv.px(gx, gy, glow)
    # glass glare
    for k in range(5):
        cv.px(15 + k, 15 - k, C("teal", 3)); cv.px(16 + k, 15 - k, C("teal", 3))
    cv.px(30, 28, C("teal", 3)); cv.px(31, 27, C("teal", 3))
    moss(cv, 3, 3); moss(cv, 44, 3, flip=True); moss(cv, 3, 39)
    return cv


def drill(frame=0, burner=False):
    cv = Canvas(32, 32)
    top = C("rust", 1) if burner else C("cream", 2)
    body(cv, 0, 1, 32, 31, top, lip=4)
    if burner:
        for x in range(3, 29, 5):
            cv.rect(x, 3, 1, 22, darker(top))
    cv.disc(16, 14, 9, OUT)
    cv.disc(16, 14, 8, C("stone", 0))
    cv.disc(16, 15, 6, C("ink", 1))
    a = frame * math.pi / 8
    for k in range(3):
        ang = a + k * 2 * math.pi / 3
        ex, ey = 16 + math.cos(ang) * 7, 14 + math.sin(ang) * 7
        cv.line(16, 14, ex, ey, C("sun", 2))
        cv.line(16, 15, ex, ey + 1, C("sun", 1))
    cv.disc(16, 14, 2, C("sun", 3))
    cv.px(15, 13, C("sun", 4))
    if burner:
        cv.rrect(24, 0, 6, 7, C("stone", 1), OUT, r=1)
        cv.rect(25, 1, 4, 2, C("ink", 0))
    else:
        cv.rect(26, 4, 3, 3, C("teal", 2)); cv.px(26, 4, C("teal", 3))
        moss(cv, 3, 2)
    return cv


def smoke(cv, x, y, n=3, dirty=True):
    """Smog puffs from dirty buildings (tinged violet: it feeds the Blight)."""
    cols = [C("stone", 2), mix(C("stone", 2), C("blight", 2), 0.4), C("stone", 3)]
    for k in range(n):
        r = 2 + k
        px, py = x + k * 2, y - k * 5
        cv.disc(px, py, r, OUT if False else cols[1] if dirty else cols[0])
        cv.disc(px - 1, py - 1, max(1, r - 1), cols[2] if not dirty else cols[0])


def furnace(frame=0):
    cv = Canvas(32, 32)
    body(cv, 0, 1, 32, 31, C("earth", 2), lip=4)
    for row, y in enumerate(range(4, 24, 4)):
        cv.rect(2, y, 28, 1, C("earth", 1))
        for x in range(4 + (row % 2) * 4, 30, 8):
            cv.rect(x, y, 1, 4, C("earth", 1))
    cv.rrect(9, 15, 14, 11, OUT, OUT, r=2)
    glow = [C("sun", 2), C("sun", 3)][frame % 2]
    cv.rect(11, 18, 10, 7, C("copper", 1))
    cv.rect(12, 20, 8, 5, glow)
    cv.rect(14, 22, 4, 3, C("sun", 4))
    cv.rrect(3, 0, 7, 8, C("stone", 1), OUT, r=1)
    cv.rect(4, 1, 5, 2, C("ink", 0))
    return cv


def geared_drill(frame=0):
    """Geared Drill (Level 2): the Burner Drill a tier up, copper-trimmed with a gear."""
    import math
    cv = drill(frame, burner=True)
    cv.rect(1, 2, 30, 2, C("copper", 2)); cv.rect(1, 2, 30, 1, C("copper", 3))
    cx, cy = 26, 9
    cv.disc(cx, cy, 4, OUT); cv.disc(cx, cy, 3, C("copper", 2)); cv.px(cx, cy, C("copper", 0))
    for k in range(6):
        a = frame * 0.5 + k * math.pi / 3
        cv.px(int(round(cx + math.cos(a) * 4)), int(round(cy + math.sin(a) * 4)), C("copper", 3))
    return cv


def brick_furnace(frame=0):
    """Brick Furnace (Level 2): the Stone Furnace a tier up: red brick, copper bands, a bigger fire."""
    cv = furnace(frame)
    a = cv.a
    for src, dst in ((C("earth", 2), C("rust", 2)), (C("earth", 1), C("rust", 1))):
        m = (a[..., 0] == src[0]) & (a[..., 1] == src[1]) & (a[..., 2] == src[2]) & (a[..., 3] > 0)
        a[m, 0], a[m, 1], a[m, 2] = dst[0], dst[1], dst[2]
    cv.rect(1, 12, 30, 1, C("copper", 2)); cv.rect(1, 26, 30, 1, C("copper", 2))
    cv.rect(12, 19, 8, 6, [C("sun", 3), C("sun", 4)][frame % 2])
    return cv


def crusher(frame=0):
    """Stone Crusher (Level 2): a stone hopper over two grinding wheels that turn."""
    import math
    cv = Canvas(32, 32)
    body(cv, 0, 2, 32, 30, C("stone", 1), lip=4)
    cv.rect(2, 6, 28, 1, C("stone", 0))
    # the hopper on top
    cv.rrect(7, 0, 18, 9, C("stone", 2), OUT, r=1)
    cv.rect(9, 2, 14, 5, C("ink", 1))
    for (x, y) in ((11, 4), (14, 3), (17, 5), (20, 3)):
        cv.px(x, y, C("earth", 3)); cv.px(x + 1, y, C("earth", 2))
    # two wheels, turning against each other
    for i, cx in enumerate((10, 22)):
        cy = 19
        cv.disc(cx, cy, 6, OUT); cv.disc(cx, cy, 5, C("stone", 3)); cv.disc(cx, cy, 2, C("stone", 1))
        turn = (frame * 0.4) * (1 if i == 0 else -1)
        for k in range(6):
            a = turn + k * math.pi / 3
            x, y = int(round(cx + math.cos(a) * 5)), int(round(cy + math.sin(a) * 5))
            cv.px(x, y, OUT)
        cv.px(cx, cy, C("sun", 3))
    # crushed bits falling out below
    for (x, y) in ((15, 27), (17, 28), (16, 29)):
        cv.px(x, y, C("leaf", 3))
    return cv


def fabricator(frame=0):
    cv = Canvas(32, 32)
    body(cv, 0, 1, 32, 31, C("cream", 2), lip=4)
    cv.rrect(4, 4, 24, 13, C("teal", 0), OUT, r=1)
    cv.rect(5, 5, 22, 11, C("teal", 1))
    for k in range(4):
        cv.px(6 + k, 14 - k, C("teal", 3)); cv.px(7 + k, 14 - k, C("teal", 3))
    # gear emblem
    g = Canvas(11, 11)
    g.disc(5, 5, 4, C("sun", 2))
    a = frame * math.pi / 12
    for k in range(6):
        ang = a + k * math.pi / 3
        g.px(5 + round(math.cos(ang) * 5), 5 + round(math.sin(ang) * 5), C("sun", 2))
    g.disc(5, 5, 1, C("teal", 1))
    cv.blit(outline(g), 10, 17)
    cv.rect(24, 21, 3, 3, C("leaf", 3)); cv.px(24, 21, C("leaf", 5))
    moss(cv, 28, 2, flip=True)
    return cv


def fabricator_big(frame=0):
    """The Fabricator at 3x3 (D84): the factory's hub, a workshop with a big screen,
    three intake slots on its back (one per ingredient) and a turning gear."""
    cv = Canvas(48, 48)
    body(cv, 0, 1, 48, 47, C("cream", 2), lip=5)
    # screen
    cv.rrect(5, 5, 38, 17, C("teal", 0), OUT, r=1)
    cv.rect(6, 6, 36, 15, C("teal", 1))
    for k in range(6):
        cv.px(8 + k, 18 - k, C("teal", 3)); cv.px(9 + k, 18 - k, C("teal", 3))
    # a little sprout on the screen: it makes Nature Samples
    cv.rect(33, 12, 1, 6, C("leaf", 3)); cv.px(32, 12, C("leaf", 4)); cv.px(34, 11, C("leaf", 4))
    cv.rect(31, 17, 5, 3, C("copper", 1)); cv.rect(31, 17, 5, 1, C("copper", 2))
    # gear emblem, turning
    g = Canvas(15, 15)
    g.disc(7, 7, 5, C("sun", 2))
    a = frame * math.pi / 12
    for k in range(8):
        ang = a + k * math.pi / 4
        g.px(7 + round(math.cos(ang) * 6.5), 7 + round(math.sin(ang) * 6.5), C("sun", 2))
        g.px(7 + round(math.cos(ang) * 6), 7 + round(math.sin(ang) * 6), C("sun", 2))
    g.disc(7, 7, 2, C("teal", 1))
    cv.blit(outline(g), 6, 25)
    # three tool bays
    for k, c in enumerate((C("leaf", 3), C("sun", 2), C("copper", 2))):
        x = 25 + k * 6
        cv.rrect(x, 26, 5, 10, OUT, OUT, r=1)
        cv.rect(x + 1, 27, 3, 8, C("ink", 1))
        cv.rect(x + 1, 33 - (frame + k) % 3, 3, 2, c)
    moss(cv, 3, 2); moss(cv, 44, 37, flip=True)
    return cv


def solar_panel():
    cv = Canvas(32, 32)
    cv.rrect(0, 1, 32, 31, C("sun", 1), OUT, r=2)
    cv.rect(1, 28, 30, 2, C("sun", 0))
    cv.rect(2, 2, 28, 1, C("sun", 3))
    for (cx, cy) in ((3, 4), (17, 4), (3, 16), (17, 16)):
        cv.rect(cx, cy, 12, 11, C("water", 0))
        cv.rect(cx + 1, cy + 1, 10, 9, C("water", 1))
        for k in range(1, 10, 3):
            cv.rect(cx + 1, cy + k, 10, 1, C("water", 0))
        cv.rect(cx + 6, cy + 1, 1, 9, C("water", 0))
        for k in range(4):
            cv.px(cx + 2 + k, cy + 7 - k, C("water", 3))
        cv.px(cx + 9, cy + 2, C("water", 4))
    # vine creeping up the frame
    for (x, y, ch) in ((0, 22, "g"), (1, 21, "G"), (1, 23, "h"), (2, 25, "G"), (0, 26, "g"), (2, 20, "h")):
        cv.px(x, y, CH[ch])
    cv.px(1, 24, C("bloom", 2))
    return cv


def wind_turbine(frame=0):
    cv = Canvas(32, 32)
    cv.disc(16, 17, 6, OUT); cv.disc(16, 17, 5, C("cream", 1)); cv.disc(15, 16, 3, C("cream", 2))
    a = frame * math.pi / 9 - math.pi / 2
    for k in range(3):
        ang = a + k * 2 * math.pi / 3
        for t in range(3, 15):
            x, y = 16 + math.cos(ang) * t, 16 + math.sin(ang) * t
            w = 1.6 if t < 11 else 1.1
            nx, ny = -math.sin(ang), math.cos(ang)
            for s in (-w, 0, w):
                cv.px(round(x + nx * s), round(y + ny * s), WHITE)
    # re-outline blades
    o = outline(cv)
    o.disc(17, 17, 2, C("sun", 2)); o.px(16, 16, C("sun", 4))
    return o.crop(1, 1, 32, 32)


def power_pole():
    cv = Canvas(T, T)
    cv.rrect(5, 6, 6, 9, C("earth", 2), OUT, r=1)
    cv.rect(6, 7, 1, 7, C("earth", 3))
    cv.rrect(2, 3, 12, 4, C("earth", 3), OUT, r=1)
    cv.rect(3, 3, 10, 1, C("earth", 4))
    for x in (3, 11):
        cv.rect(x, 1, 2, 2, C("teal", 2)); cv.px(x, 1, C("teal", 3))
    cv.px(5, 12, C("leaf", 2)); cv.px(4, 13, C("leaf", 3)); cv.px(10, 10, C("leaf", 2))
    return cv


def battery():
    cv = Canvas(32, 32)
    body(cv, 1, 1, 30, 31, C("cream", 2), lip=4)
    for k, x in enumerate((5, 13, 21)):
        cv.rrect(x, 5, 6, 18, OUT, OUT, r=1)
        cv.rect(x + 1, 6 + 6, 4, 10, C("leaf", 3) if k < 2 else C("leaf", 1))
        cv.rect(x + 1, 6 + 6, 4, 1, C("leaf", 5))
    moss(cv, 27, 2, flip=True)
    return cv


# --- D89: power, as built in the game -------------------------------------------------

def electric_drill(frame=0):
    """Electric Drill (2x2): a clean cream drill, copper coils, a yellow bolt; no chimney."""
    cv = drill(frame, burner=False)
    for y in (4, 7, 10):
        cv.rect(2, y, 4, 2, C("copper", 2)); cv.rect(2, y, 4, 1, C("copper", 3))
    bolt = [(27, 2), (26, 3), (25, 4), (26, 4), (27, 4), (26, 5), (25, 6)]
    for x, y in bolt:
        cv.px(x, y + 18, C("sun", 3))
    return cv


def wind_turbine_tall(frame=0):
    """Wind Turbine (2x2 footprint, 32x48): a slim cream tower on a stone footing with
    a three-bladed rotor facing us. `frame` 0..5 turns it a sixth of a third."""
    cv = Canvas(32, 48)
    cv.rrect(7, 38, 18, 9, C("stone", 2), OUT, r=2)                    # footing
    cv.rect(8, 39, 16, 1, C("stone", 3))
    for y in range(12, 40):                                             # the tower, tapering
        hw = 2 + (y - 12) // 9
        cv.rect(16 - hw - 1, y, 2 * hw + 2, 1, OUT)
        cv.rect(16 - hw, y, 2 * hw, 1, C("cream", 2))
        cv.px(16 - hw, y, C("cream", 3))
    cv.rect(13, 30, 6, 1, C("copper", 2))
    hub = (16, 11)
    a0 = frame * (2 * math.pi / 3) / 6 - math.pi / 2
    blades = Canvas(32, 48)
    for k in range(3):
        ang = a0 + k * 2 * math.pi / 3
        for t in range(2, 13):
            x, y = hub[0] + math.cos(ang) * t, hub[1] + math.sin(ang) * t
            w = 1.2 if t < 9 else 0.6
            nx, ny = -math.sin(ang), math.cos(ang)
            for sd in (-w, 0, w):
                blades.px(round(x + nx * sd), round(y + ny * sd), WHITE)
    blades = outline(blades)
    cv.blit(blades, 0, 0)
    cv.disc(hub[0], hub[1], 2, OUT); cv.disc(hub[0], hub[1], 1, C("sun", 2)); cv.px(hub[0] - 1, hub[1] - 1, C("sun", 4))
    return cv


def power_pole_tall():
    """Power Pole (1x1 footprint, 16x28): a wooden post with a crossbar and two teal
    insulators at the top, where the wires hang (y 3)."""
    cv = Canvas(16, 28)
    cv.rect(6, 4, 4, 22, OUT); cv.rect(7, 5, 2, 21, C("earth", 2)); cv.rect(7, 5, 1, 21, C("earth", 3))
    cv.rrect(1, 4, 14, 3, C("earth", 3), OUT, r=1)
    for x in (2, 12):
        cv.rect(x, 1, 2, 3, OUT); cv.rect(x, 2, 2, 2, C("teal", 2)); cv.px(x, 2, C("teal", 3))
    cv.rrect(4, 24, 8, 4, C("stone", 1), OUT, r=1)                      # a stone at its foot
    cv.px(3, 26, C("leaf", 2)); cv.px(12, 25, C("leaf", 3))
    return cv


def battery_level(level=0):
    """Battery (2x2): three cells; `level` 0..3 of them lit green."""
    cv = Canvas(32, 32)
    body(cv, 1, 1, 30, 31, C("cream", 2), lip=4)
    for k, x in enumerate((5, 13, 21)):
        cv.rrect(x, 6, 6, 18, OUT, OUT, r=1)
        cv.rect(x + 1, 7, 4, 16, C("ink", 1))
        if k < level:
            cv.rect(x + 1, 9, 4, 14, C("leaf", 3)); cv.rect(x + 1, 9, 4, 1, C("leaf", 4))
        cv.rect(x + 2, 4, 2, 2, C("copper", 2))
    cv.rect(4, 26, 24, 2, C("cream", 3))                                 # a band of salt
    moss(cv, 27, 2, flip=True)
    return cv


# --- D91: flowers and stone decorations -------------------------------------------

FLOWER_RAMP = {"red": ("red", (0, 1, 2)), "yellow": ("sun", (1, 2, 4)), "blue": ("water", (1, 2, 3))}


def flower_bed(colour=None, frame=0):
    """Flower Bed (1x1): a stone-edged bed of soil; `colour` red/yellow/blue blooms
    in it (None: just green shoots). frame 0/1 nods the heads."""
    cv = Canvas(T, T)
    cv.rrect(0, 3, 16, 13, C("stone", 2), OUT, r=2)
    cv.rect(2, 5, 12, 9, C("earth", 1))
    for x, y in ((3, 7), (6, 11), (10, 6), (12, 11), (8, 9)):
        cv.px(x, y + 1, C("leaf", 2)); cv.px(x, y + 2, C("leaf", 2))
    if colour:
        ramp, idx = FLOWER_RAMP[colour]
        for k, (x, y) in enumerate(((3, 6), (6, 10), (10, 5), (12, 10), (8, 8))):
            dx = (frame + k) % 2
            x += dx if k % 2 else 0
            cv.px(x - 1, y, C(ramp, idx[1])); cv.px(x + 1, y, C(ramp, idx[1]))
            cv.px(x, y - 1, C(ramp, idx[2])); cv.px(x, y + 1, C(ramp, idx[0]))
            cv.px(x, y, C("sun", 3))
    else:
        for x, y in ((4, 8), (9, 7), (11, 10)):
            cv.px(x, y, C("leaf", 3))
    cv.rect(1, 4, 14, 1, C("stone", 3))
    return cv


def beehive(frame=0):
    """Beehive (1x1, D92): a straw skep on a little stand, two bees about."""
    cv = Canvas(T, T)
    cv.rect(3, 13, 10, 2, OUT); cv.rect(4, 13, 8, 1, C("earth", 2))
    for (y, hw, c) in ((3, 3, 3), (5, 5, 3), (7, 6, 2), (9, 6, 3), (11, 6, 2)):
        cv.rect(8 - hw - 1, y, 2 * hw + 2, 2, OUT)
    for (y, hw, c) in ((3, 3, 3), (5, 5, 3), (7, 6, 2), (9, 6, 3), (11, 6, 2)):
        cv.rect(8 - hw, y, 2 * hw, 2, C("sun", c)); cv.rect(8 - hw, y + 1, 2 * hw, 1, C("sun", c - 1))
    cv.rect(7, 2, 2, 1, OUT)
    cv.rect(7, 10, 2, 2, OUT)                                   # the door
    for k, (x, y) in enumerate(((2, 2), (13, 5))):
        x += (frame + k) % 2
        cv.px(x, y, C("ink", 0)); cv.px(x + 1, y, C("sun", 3)); cv.px(x, y - 1, WHITE)
    return cv


def fence(conn=()):
    """Stone fence (1x1): low brick posts with a rail that joins its neighbours."""
    cv = Canvas(T, T)
    cv.rrect(5, 4, 6, 10, C("stone", 2), OUT, r=1); cv.rect(6, 5, 4, 1, C("stone", 3))
    if "E" in conn: cv.rect(10, 7, 6, 3, OUT); cv.rect(10, 8, 6, 1, C("cream", 2))
    if "W" in conn: cv.rect(0, 7, 6, 3, OUT); cv.rect(0, 8, 6, 1, C("cream", 2))
    if "N" in conn: cv.rect(7, 0, 2, 5, OUT); cv.rect(7, 0, 1, 5, C("cream", 2))
    if "S" in conn: cv.rect(7, 13, 2, 3, OUT); cv.rect(7, 13, 1, 3, C("cream", 2))
    cv.rect(6, 2, 4, 2, OUT); cv.rect(7, 2, 2, 1, C("stone", 3))
    return cv


def stone_path(v=0):
    """Stone path (1x1, flat): worn cobbles in the grass."""
    cv = Canvas(T, T)
    rng = np.random.default_rng(40 + v)
    for (x, y, w, h) in ((1, 1, 6, 5), (8, 0, 7, 6), (0, 7, 5, 5), (6, 7, 5, 4), (11, 7, 5, 5), (2, 12, 6, 4), (9, 12, 6, 4)):
        cv.rrect(x, y, w, h, C("stone", int(rng.integers(2, 4))), C("stone", 1), r=1)
        cv.px(x + 1, y + 1, C("stone", 4))
    return cv


def bench(rot=0):
    """Bench (1x1): a stone seat on two legs, a little moss."""
    cv = Canvas(T, T)
    cv.rect(2, 10, 3, 5, OUT); cv.rect(11, 10, 3, 5, OUT)
    cv.rect(3, 10, 1, 4, C("stone", 2)); cv.rect(12, 10, 1, 4, C("stone", 2))
    cv.rrect(0, 6, 16, 5, C("stone", 2), OUT, r=1); cv.rect(1, 7, 14, 1, C("stone", 3))
    cv.rrect(1, 1, 14, 5, C("earth", 2), OUT, r=1); cv.rect(2, 2, 12, 1, C("earth", 3))
    moss(cv, 12, 5)
    return cv


def statue():
    """Statue (1x1, 16x30): a little stone Sprig on a plinth."""
    cv = Canvas(16, 30)
    cv.rrect(1, 22, 14, 8, C("stone", 2), OUT, r=1); cv.rect(2, 23, 12, 1, C("stone", 3))
    cv.rect(3, 26, 10, 1, C("sun", 2))
    cv.disc(8, 14, 6, OUT); cv.disc(8, 14, 5, C("stone", 3)); cv.disc(7, 13, 2, C("stone", 4))
    cv.rect(5, 13, 6, 3, C("stone", 1)); cv.px(6, 14, C("teal", 3)); cv.px(9, 14, C("teal", 3))
    cv.rect(8, 4, 1, 4, OUT)
    cv.disc(5, 4, 2, OUT); cv.disc(5, 4, 1, C("leaf", 2))
    cv.disc(11, 3, 2, OUT); cv.disc(11, 3, 1, C("leaf", 3))
    cv.rect(6, 20, 4, 2, OUT)
    return cv


def fountain(frame=0):
    """Fountain (2x2): a round stone basin with a spout and rippling water."""
    cv = Canvas(32, 32)
    cv.disc(16, 19, 14, OUT); cv.disc(16, 19, 13, C("stone", 2)); cv.disc(16, 18, 13, C("stone", 3))
    cv.disc(16, 19, 10, OUT); cv.disc(16, 19, 9, C("water", 2))
    cv.disc(15, 18, 6, C("water", 3))
    for k in range(3):
        rr = 3 + ((frame + k) % 3) * 2
        cv.ring(16, 19, rr, C("water", 4), 0.6)
    cv.rect(14, 6, 4, 12, OUT); cv.rect(15, 7, 2, 11, C("stone", 3))
    cv.disc(16, 6, 3, OUT); cv.disc(16, 6, 2, C("stone", 3))
    for k, (dx, dy) in enumerate(((-4, -1), (4, -1), (-6, 3), (6, 3))):
        if (frame + k) % 2 == 0:
            cv.px(16 + dx, 6 + dy, C("water", 4))
    cv.px(16, 3, C("water", 4)); cv.px(16, 2, WHITE)
    return cv


def greenhouse(frame=0):
    cv = Canvas(48, 48)
    body(cv, 0, 1, 48, 47, C("cream", 2), lip=5)
    # plants first, glass blended over
    rng = np.random.default_rng(3)
    inner = Canvas(40, 34, C("earth", 2))
    for row in range(3):
        for col in range(5):
            x, y = 4 + col * 8, 5 + row * 11
            inner.disc(x, y, 4, C("leaf", 1)); inner.disc(x - 1, y - 1, 3, C("leaf", 2))
            inner.px(x - 2, y - 2, C("leaf", 4))
            if rng.random() < 0.4:
                inner.px(x + 1, y, C("bloom", 2)); inner.px(x, y + 1, C("sun", 3))
    glass = C("water", 4)
    for j in range(inner.h):
        for i in range(inner.w):
            c = inner.get(i, j)
            inner.a[j, i, :3] = mix(c, glass, 0.28)
    cv.blit(inner, 4, 4)
    for x in (4, 17, 30, 43):
        cv.rect(x, 4, 1, 34, C("cream", 1))
    for y in (4, 21, 37):
        cv.rect(4, y, 40, 1, C("cream", 1))
    for k in range(9):
        cv.px(7 + k, 18 - k, WHITE)
        cv.px(33 + k // 2, 34 - k, C("water", 4))
    moss(cv, 3, 40); moss(cv, 44, 40, flip=True)
    return cv


def pump():
    cv = Canvas(T, T)
    body(cv, 1, 1, 14, 14, C("teal", 1), lip=3)
    cv.disc(8, 6, 3, OUT); cv.disc(8, 6, 2, C("water", 2)); cv.px(7, 5, C("water", 4))
    return cv


def lab():
    """Seed Library: research building (consumes science seeds)."""
    cv = Canvas(32, 32)
    body(cv, 0, 1, 32, 31, C("cream", 2), lip=4)
    cv.disc(16, 13, 9, OUT); cv.disc(16, 13, 8, C("teal", 3)); cv.disc(15, 12, 6, C("teal", 2))
    for k, c in enumerate((C("leaf", 3), C("sun", 2), C("bloom", 1))):
        cv.rect(10 + k * 4, 22, 3, 5, OUT); cv.rect(11 + k * 4, 23, 1, 3, c)
    cv.px(13, 9, WHITE); cv.px(14, 8, WHITE)
    cv.rect(15, 11, 2, 5, C("leaf", 1)); cv.disc(16, 10, 2, C("leaf", 3))
    moss(cv, 3, 2)
    return cv


# ---------------------------------------------------------------------------
# Defense + healing
# ---------------------------------------------------------------------------
def turret(angle=0.0):
    cv = Canvas(32, 32)
    cv.rrect(1, 2, 30, 30, C("stone", 2), OUT, r=2)
    cv.rect(2, 27, 28, 3, C("stone", 1))
    cv.rect(3, 3, 26, 1, C("stone", 3))
    cv.disc(16, 15, 9, C("sun", 1)); cv.ring(16, 15, 9, OUT)
    head = Canvas(32, 32)
    head.disc(16, 15, 6, C("cream", 2))
    ex, ey = math.cos(angle), math.sin(angle)
    for t in range(4, 14):
        for s in (-1, 0, 1):
            head.px(round(16 + ex * t - ey * s), round(15 + ey * t + ex * s), C("cream", 1))
    head = outline(head).crop(1, 1, 32, 32)
    cv.blit(head, 0, 0)
    cv.px(round(16 + ex * 13), round(15 + ey * 13), C("sun", 3))
    cv.disc(15, 14, 2, C("cream", 3)); cv.px(17, 16, C("teal", 2))
    moss(cv, 3, 3)
    return cv


def hedge(conn=()):
    """Bramble hedge wall that merges with neighbours."""
    cv = Canvas(T, T)
    x0 = 0 if "W" in conn else 1
    x1 = 16 if "E" in conn else 15
    y0 = 0 if "N" in conn else 2
    cv.rect(x0, y0, x1 - x0, 15 - y0, C("leaf", 0))
    cv.rect(x0, y0, x1 - x0, 11 - y0, C("leaf", 1))
    for (bx, by) in ((4, 5), (10, 4), (7, 8), (13, 8), (2, 9)):
        if x0 <= bx < x1:
            cv.disc(bx, by, 2, C("leaf", 2)); cv.px(bx - 1, by - 1, C("leaf", 3))
    for (tx, ty) in ((3, 12), (9, 13), (13, 11), (6, 3)):
        cv.px(tx, ty, C("cream", 2))
    if "W" not in conn: cv.rect(x0, y0, 1, 15 - y0, OUT)
    if "E" not in conn: cv.rect(x1 - 1, y0, 1, 15 - y0, OUT)
    if "N" not in conn: cv.rect(x0, y0, x1 - x0, 1, OUT)
    cv.rect(x0, 15, x1 - x0, 1, OUT)
    return cv


def sprinkler(frame=0):
    """Bloom Sprinkler: sprays Lifewater, heals blighted ground in a radius."""
    cv = Canvas(32, 32)
    cv.disc(16, 17, 12, OUT); cv.disc(16, 17, 11, C("cream", 1)); cv.disc(16, 16, 10, C("cream", 2))
    for k in range(5):
        ang = frame * 0.3 + k * 2 * math.pi / 5
        px, py = 16 + math.cos(ang) * 5, 15 + math.sin(ang) * 5
        cv.disc(px, py, 4, C("bloom", 0)); cv.disc(px, py, 3, C("bloom", 1))
        cv.px(round(px - 1), round(py - 1), C("bloom", 2))
    cv.disc(16, 15, 3, C("sun", 2)); cv.px(15, 14, C("sun", 4))
    return cv


# ---------------------------------------------------------------------------
# Rail
# ---------------------------------------------------------------------------
def rail_h():
    cv = Canvas(T, T)
    for x in range(1, 16, 5):
        cv.rect(x, 2, 3, 12, C("earth", 1)); cv.rect(x, 2, 3, 1, C("earth", 2))
    for y in (4, 10):
        cv.rect(0, y, T, 2, C("stone", 3)); cv.rect(0, y + 2, T, 1, C("stone", 0))
        cv.rect(0, y, T, 1, C("stone", 4))
    return cv


def tram():
    """Solar tram locomotive (2 tiles long)."""
    cv = Canvas(34, 16)
    cv.rrect(1, 1, 32, 14, C("cream", 2), OUT, r=2)
    cv.rect(2, 11, 30, 3, C("leaf", 2))
    cv.rect(2, 11, 30, 1, C("leaf", 3))
    for x in range(4, 28, 6):
        cv.rect(x, 3, 5, 6, C("water", 1)); cv.rect(x, 3, 5, 1, C("water", 3))
    cv.rrect(28, 3, 4, 8, C("sun", 2), OUT, r=1)
    cv.px(30, 5, C("sun", 4))
    return cv


# ---------------------------------------------------------------------------
# Units (string-grid sprites, auto-outlined)
# ---------------------------------------------------------------------------
DRONE_A = [
    "................",
    "..hH........Hh..",
    ".hHHhh....hhHHh.",
    "..ggghhkkhhggg..",
    "......kYYk......",
    ".....kkkkkk.....",
    "....kwwwcccck...",
    "...kwwccccccCk..",
    "...kwkkkkkkkCk..",
    "...kckQqqqtkCk..",
    "...kckqqqttkCk..",
    "...kCckkkkkCCk..",
    "....kCCCCCCCk...",
    ".....kkkkkkk....",
    "................",
    "................",
]
DRONE_B = [
    "................",
    ".......Hh.......",
    "......hHHh......",
    ".......hhkk.....",
    "......kYYk.hh...",
    ".....kkkkkkHHh..",
    "....kwwwcccck...",
    "...kwwccccccCk..",
    "...kwkkkkkkkCk..",
    "...kckQqqqtkCk..",
    "...kckqqqttkCk..",
    "...kCckkkkkCCk..",
    "....kCCCCCCCk...",
    ".....kkkkkkk....",
    "................",
    "................",
]
SMOGLING = [
    "................",
    "......bbbb......",
    "....bbBBBBbb....",
    "...bBBmBBBBBb...",
    "..bBBBBBBmBBBb..",
    "..bBkMkBBkMkBb..",
    "..bBBkBBBBkBBb..",
    ".bBBBBBmmBBBBBb.",
    ".bBBmBBBBBBBmBb.",
    ".bBBBBBBBBBBBBb.",
    "..bBBbBBBbBBBb..",
    "...bb.bBb..bb...",
    "......b.b.......",
]
RUSTBEETLE = [
    "................",
    "....b......b....",
    ".....b....b.....",
    "......bbbb......",
    ".....bMbbMb.....",
    "....rRRRRRRr....",
    "...rRRmRRRRRr...",
    "..rRRRRRRrRmRr..",
    "..rRRRrRRrRRRr..",
    "..rrRRRrrRRRrr..",
    ".b.rrRmRRRrr.b..",
    "b...rrrrrrr...b.",
    "................",
]
SPOREFLY = [
    "................",
    "..BB........BB..",
    ".BmMB......BMmB.",
    ".BMmBB....BBmMB.",
    "..BBmBb..bBmBB..",
    "...BBBbkkbBBB...",
    "....bBbMMbBb....",
    "...bBBbkkbBBb...",
    "..BmBb.kk.bBmB..",
    "..BBb..bb..bBB..",
    "...b........b...",
]


def unit(rows):
    return outline(sprite(rows))


def blight_heart(frame=0):
    cv = Canvas(40, 40)
    rng = np.random.default_rng(11)
    for k in range(9):
        ang = k * 2 * math.pi / 9 + 0.3
        for t in range(10, 19):
            x = 20 + math.cos(ang + math.sin(t * 0.6) * 0.15) * t
            y = 20 + math.sin(ang + math.sin(t * 0.6) * 0.15) * t
            cv.px(round(x), round(y), C("blight", 2 if t < 15 else 1))
            cv.px(round(x) + 1, round(y), C("blight", 1))
    cv.disc(20, 21, 12, OUT)
    cv.disc(20, 20, 11, C("blight", 1))
    cv.disc(19, 19, 9, C("blight", 2))
    for _ in range(7):
        x, y = 20 + rng.integers(-8, 9), 20 + rng.integers(-8, 9)
        cv.disc(x, y, 2, C("blight", 3)); cv.px(x - 1, y - 1, C("blight", 4))
    pulse = 4 + (frame % 2)
    cv.disc(20, 20, pulse + 1, C("blight", 1))
    cv.disc(20, 20, pulse, C("blight", 4))
    cv.disc(19, 19, 2, WHITE)
    return cv


# ---------------------------------------------------------------------------
# Item icons (8x8). Digits 1-3 map onto a material ramp.
# ---------------------------------------------------------------------------
ICON_T = {
    "ore": ["..kkk...", ".k323k..", "k33232k.", "k23322kk", "k12221k.", ".k111k..", "..kkk...", "........"],
    "cobble": [".kkkk...", "k3332k..", "k3221kkk", "k2211332k", ".kkk3221k", "..k22211k", "...kkkkk.", "........"],
    "ingot": ["........", "...kkkkk", "..k3332k", ".k33322k", "k22221k.", "k1111k..", "kkkkk...", "........"],
    "gear": ["...kk...", ".kk33kk.", ".k3223k.", "k32kk23k", "k32kk21k", ".k3221k.", ".kk11kk.", "...kk..."],
    "flask": ["..kkk...", "..kwk...", "..kwk...", ".k333k..", "k32223k.", "k22221k.", "k11111k.", ".kkkkk.."],
    "drop": ["...k....", "..k3k...", ".k332k..", "k33222k.", "k32221k.", "k22211k.", ".k111k..", "..kkk..."],
    "leaf": [".....kk.", "...kk33k", "..k3332k", ".k3322k.", ".k3221k.", "k.k11k..", ".kkkk...", "k......."],
    "crystal": ["...k....", "..k3k...", ".k332k..", ".k332k..", "k33221k.", ".k321k..", "..k1k...", "...k...."],
    "wire": ["........", ".kkk....", "k232k.kk", "k2k2kk3k", ".kk.k32k", "....k22k", ".....kk.", "........"],
    "seed": ["....hh..", "...hHg..", "..kkgkk.", ".k3322k.", "k333221k", "k322211k", ".k2111k.", "..kkkk.."],
    # Level 1 rebuild (D80): stone bricks, a heap of dirt, a sprout in a clay pot
    "brick": ["........", ".kkkkkk.", ".k3322k.", "kkkkkkkk", "k332k32k", "k211k21k", "kkkkkkkk", "........"],
    "pile": ["........", "...kk...", "..k32k..", ".k3h22k.", ".k3221k.", "k322211k", "k221111k", ".kkkkkk."],
    "pot": [".hH...Hh", "..hHGHh.", "....G...", ".kkkkkk.", ".k3333k.", "..k221k.", "..k211k.", "...kkk.."],
    # D91: a flower (petals 1-3, a yellow eye, a stem) and a little jar of dye
    "flower": ["..k.k...", ".k3k3k..", "k32y23k.", ".k3k2k..", "..kGk...", "...G.G..", "..GGG...", "...G...."],
    "jar": ["..kkk...", ".kcccck.", ".kkkkk..", "k33332k.", "k32221k.", "k22211k.", "k21111k.", ".kkkkk.."],
    "chip": ["kkkkkkkk", "k221222k", "k2kkk23k", "k3k1k22k", "k2kkk22k", "k223212k", "kkkkkkkk", "........"],
}


def icon(kind, ramp, idx=(1, 2, 3)):
    cmap = dict(CH)
    cmap["y"] = C("sun", 3); cmap["c"] = C("cream", 2)
    cmap["1"], cmap["2"], cmap["3"] = (C(ramp, i) for i in idx)
    return sprite(ICON_T[kind], cmap)


ITEMS = {
    "iron ore": ("ore", "iron", (1, 2, 3)),
    "copper ore": ("ore", "copper", (0, 1, 2)),
    "coal": ("ore", "ink", (0, 1, 2)),
    "stone": ("cobble", "earth", (1, 2, 3)),     # warm tan cobbles: never mistaken for iron ore
    "sunstone": ("crystal", "sun", (1, 3, 4)),
    "salt rock": ("crystal", "cream", (1, 2, 3)),
    "minerals": ("cobble", "leaf", (1, 2, 3)),     # the fertilizer (D70): green-flecked grit
    "salt": ("cobble", "cream", (1, 2, 3)),
    "grass seed": ("seed", "teal", (1, 2, 3)),
    "iron plate": ("ingot", "iron", (1, 2, 3)),
    "copper plate": ("ingot", "copper", (1, 2, 3)),
    "gear": ("gear", "stone", (1, 2, 3)),
    "wire": ("wire", "copper", (1, 2, 3)),
    "circuit": ("chip", "leaf", (2, 3, 4)),
    "biomass": ("leaf", "leaf", (1, 2, 3)),
    "lifewater": ("drop", "teal", (1, 2, 3)),
    "pip seed": ("seed", "earth", (1, 2, 3)),
    "stone brick": ("brick", "rust", (0, 1, 2)),
    "dirt": ("pile", "earth", (0, 1, 2)),
    "grassland sample": ("pot", "copper", (0, 1, 2)),
    "riverbank sample": ("pot", "water", (0, 1, 2)),      # D82: the same sprout, in a river-blue pot
    "remedy": ("flask", "bloom", (0, 1, 2)),               # D86: a pink tonic that cures a Blight Heart
    "sprout seed": ("seed", "leaf", (1, 2, 3)),
    "gear seed": ("seed", "sun", (1, 2, 3)),
    "bloom seed": ("seed", "bloom", (0, 1, 2)),
    # D91: flowers from a Flower Bed, dyes from the Fabricator
    "red flower": ("flower", "red", (0, 1, 2)),
    "yellow flower": ("flower", "sun", (1, 2, 4)),
    "blue flower": ("flower", "water", (1, 2, 3)),
    "red dye": ("jar", "red", (0, 1, 2)),
    "yellow dye": ("jar", "sun", (1, 2, 3)),
    "blue dye": ("jar", "water", (1, 2, 3)),
}
