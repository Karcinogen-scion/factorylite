"""Concept art for the game's vision (docs/CONCEPT.md): what a cozy, late-game
solarpunk factory looks like, and the same valley at the start.

    python3 vision.py      -> docs/concept/vision_*.png

New concept sprites live here (tall wind turbines, a water wheel, horticulture
towers, flower beds, beehives, a solar canopy over belts, a ruined and a restored
mill). They follow docs/ART.md: ink outlines, cream bodies, gold trim, teal glass,
a moss tuft on everything. Nothing here is in the game yet.
"""
import math
import numpy as np
from pix import Canvas, C, CH, INK, WHITE, MINI, darker, lighter, mix, fbm, text_width, BAYER4
import sprites as S
from sprites import body, moss, outline, OUT

T = 16
W, H = 30, 17          # the valley, in tiles (480 x 272 px)
OUTDIR = "../../docs/concept/"


# ---------------------------------------------------------------------------
# New sprites
# ---------------------------------------------------------------------------
def tall_turbine(frame=0, h=46):
    """A wind turbine in 3/4 view: a slim cream mast on a 1x1 pad, blades turning."""
    cv = Canvas(40, h + 26)
    cx, top = 20, 20
    # pad
    cv.rrect(12, h + 14, 16, 10, C("stone", 2), OUT, r=2)
    cv.rect(13, h + 15, 14, 1, C("stone", 3))
    cv.rect(13, h + 21, 14, 2, C("stone", 1))
    # mast: tapering, lit on the left
    for y in range(top, h + 18):
        t = (y - top) / (h - 2)
        w = 2 + round(t * 2)
        cv.rect(cx - w, y, 2 * w + 1, 1, C("cream", 2))
        cv.px(cx - w, y, C("cream", 3))
        cv.px(cx + w, y, C("cream", 1))
        cv.px(cx - w - 1, y, OUT); cv.px(cx + w + 1, y, OUT)
    cv.rect(cx - 3, h + 4, 7, 2, C("sun", 2))                      # gold band
    for (x, y, ch) in ((cx - 4, h + 12, "g"), (cx - 3, h + 11, "G"), (cx - 4, h + 9, "h"), (cx + 3, h + 14, "g")):
        cv.px(x, y, CH[ch])                                          # vine on the foot
    cv.px(cx - 3, h + 10, C("bloom", 2))
    # nacelle
    cv.rrect(cx - 4, top - 4, 9, 7, C("cream", 3), OUT, r=2)
    cv.px(cx - 2, top - 3, WHITE)
    # blades
    a = frame * 2 * math.pi / 12 - math.pi / 2
    for k in range(3):
        ang = a + k * 2 * math.pi / 3
        for t in range(2, 19):
            w = 1.4 if t < 12 else 0.8
            x, y = cx + math.cos(ang) * t, top + math.sin(ang) * t * 0.92
            nx, ny = -math.sin(ang), math.cos(ang)
            for s in (-w, 0, w):
                cv.px(round(x + nx * s), round(y + ny * s), WHITE)
    o = outline(cv)
    o.disc(cx + 1, top + 1, 2, C("sun", 2)); o.px(cx + 1, top, C("sun", 4))
    return o


def water_wheel(frame=0):
    """A 2x2 mill house on the bank with an undershot wheel turning in the stream."""
    cv = Canvas(44, 40)
    # house
    body(cv, 14, 10, 30, 29, C("cream", 2), lip=4)
    cv.rrect(12, 2, 34, 12, C("leaf", 2), OUT, r=2)                   # turf roof
    for x in range(14, 44, 3):
        cv.px(x, 3 + (x % 2), C("leaf", 4))
    cv.px(20, 4, C("bloom", 2)); cv.px(33, 5, C("sun", 3)); cv.px(40, 4, C("bloom", 2))
    cv.rect(26, 18, 8, 8, OUT); cv.rect(27, 19, 6, 6, C("teal", 2)); cv.px(28, 20, C("teal", 3))
    cv.rect(37, 28, 3, 3, C("teal", 3))                                # power light
    # wheel (left side, in the water)
    wx, wy, r = 11, 26, 11
    cv.disc(wx, wy, r, OUT); cv.disc(wx, wy, r - 1, C("earth", 2)); cv.disc(wx, wy, r - 3, C("earth", 1))
    cv.disc(wx, wy, r - 4, C("water", 1))
    a = frame * math.pi / 8
    for k in range(8):
        ang = a + k * math.pi / 4
        cv.line(wx, wy, wx + math.cos(ang) * (r - 1), wy + math.sin(ang) * (r - 1), C("earth", 3))
        px, py = wx + math.cos(ang) * (r - 1), wy + math.sin(ang) * (r - 1)
        cv.rect(round(px) - 1, round(py) - 1, 3, 3, C("earth", 3))
    cv.disc(wx, wy, 2, C("sun", 2)); cv.px(wx, wy, C("sun", 4))
    # splash
    for (x, y) in ((1, 34), (3, 36), (19, 36), (21, 34), (0, 37)):
        cv.px(x, y, WHITE); cv.px(x + 1, y, C("water", 4))
    moss(cv, 41, 34, flip=True)
    return cv


def horti_tower(frame=0, seed=0):
    """Horticulture tower: a 2x2 vertical farm, three glass tiers of planters
    spilling with greenery and flowers, gold ribs, a little turbine on top."""
    rng = np.random.default_rng(seed)
    cv = Canvas(34, 70)
    base_y = 44
    body(cv, 1, base_y, 32, 25, C("cream", 2), lip=4)
    cv.rect(6, base_y + 5, 22, 8, C("teal", 1)); cv.rect(7, base_y + 6, 20, 1, C("teal", 3))
    # tiers, narrowing upward
    tiers = [(3, 30, 28), (5, 17, 24), (7, 5, 20)]
    for (x, y, w) in tiers:
        cv.rrect(x, y, w, 15, C("teal", 2), OUT, r=2)                  # glass
        cv.rect(x + 1, y + 1, w - 2, 1, C("teal", 3))
        cv.rect(x, y + 11, w, 4, C("cream", 2)); cv.rect(x, y + 11, w, 1, C("sun", 2))   # planter lip
        cv.rect(x, y + 14, w, 1, OUT)
        for k in range(w // 3):                                          # plants inside
            px = x + 2 + k * 3
            cv.rect(px, y + 6, 1, 5, C("leaf", 1))
            cv.px(px - 1, y + 6, C("leaf", 3)); cv.px(px + 1, y + 5, C("leaf", 4))
        for _ in range(4):                                               # spilling vines + flowers
            vx = x + rng.integers(1, w - 1)
            for d in range(rng.integers(2, 5)):
                cv.px(vx, y + 15 + d, C("leaf", 2 + (d % 2)))
            cv.px(vx + 1, y + 13, [C("bloom", 2), C("sun", 3), WHITE, C("bloom", 1)][rng.integers(0, 4)])
        for rx in (x + w // 3, x + 2 * w // 3):
            cv.rect(rx, y + 2, 1, 9, C("sun", 2))                      # gold ribs
    # glint
    for k in range(4):
        cv.px(9 + k, 40 - k, WHITE)
    # little rooftop turbine
    cx, cy = 17, 3
    cv.rect(cx, cy, 1, 3, OUT)
    a = frame * math.pi / 5
    for k in range(3):
        ang = a + k * 2 * math.pi / 3
        cv.line(cx, cy, cx + math.cos(ang) * 4, cy + math.sin(ang) * 3, WHITE)
    cv.px(cx, cy, C("sun", 3))
    moss(cv, 3, base_y + 19); moss(cv, 30, base_y + 19, flip=True)
    return cv


FLOWER_COLS = [("bloom", 2), ("bloom", 1), ("sun", 3), ("sun", 4), ("teal", 3), ("cream", 3), ("copper", 2)]


def flower_bed(seed=0, w=1):
    """A raised wooden planter (w tiles wide) bursting with flowers: grown for fun."""
    rng = np.random.default_rng(seed)
    cv = Canvas(16 * w, 16)
    cv.rrect(0, 7, 16 * w, 9, C("earth", 2), OUT, r=1)
    cv.rect(1, 8, 16 * w - 2, 1, C("earth", 3))
    cv.rect(1, 13, 16 * w - 2, 1, C("earth", 1))
    cv.rect(1, 6, 16 * w - 2, 3, C("earth", 0))
    for _ in range(9 * w):
        x, y = rng.integers(2, 16 * w - 2), rng.integers(1, 8)
        cv.rect(x, y + 1, 1, 3, C("leaf", 2))
        r, i = FLOWER_COLS[rng.integers(0, len(FLOWER_COLS))]
        c = C(r, i)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            cv.px(x + dx, y + dy, c)
        cv.px(x, y, C("sun", 2) if r != "sun" else C("copper", 1))
    return cv


def wildflowers(cv, x0, y0, w, h, n, seed):
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x, y = x0 + rng.random() * w, y0 + rng.random() * h
        r, i = FLOWER_COLS[rng.integers(0, len(FLOWER_COLS))]
        c = C(r, i)
        cv.px(x, y + 1, C("leaf", 1))
        cv.px(x - 1, y, c); cv.px(x + 1, y, c); cv.px(x, y - 1, c)
        cv.px(x, y, C("sun", 3))


def beehive():
    cv = Canvas(12, 15)
    cv.rect(2, 11, 1, 4, OUT); cv.rect(9, 11, 1, 4, OUT)
    for k, y in enumerate((3, 6, 9)):
        cv.rrect(1, y, 10, 4, C("cream", 3) if k % 2 == 0 else C("sun", 2), OUT, r=1)
    cv.rrect(0, 0, 12, 4, C("leaf", 2), OUT, r=1)
    cv.rect(5, 10, 2, 1, OUT)
    return cv


def bee(cv, x, y):
    cv.px(x, y, C("sun", 3)); cv.px(x + 1, y, OUT); cv.px(x, y - 1, WHITE)


def bench():
    cv = Canvas(20, 12)
    cv.rect(2, 8, 2, 4, OUT); cv.rect(16, 8, 2, 4, OUT)
    cv.rrect(0, 0, 20, 5, C("earth", 3), OUT, r=1)
    cv.rect(1, 1, 18, 1, C("earth", 4))
    cv.rrect(0, 5, 20, 4, C("earth", 2), OUT, r=1)
    return cv


def trellis_arch():
    """A vine-covered arch over a path (1 tile wide, 2 tall)."""
    cv = Canvas(22, 30)
    for x in (2, 18):
        cv.rect(x, 8, 2, 21, OUT); cv.rect(x, 8, 1, 21, C("earth", 3))
    for a in range(0, 181, 4):
        r = 9
        x, y = 11 + math.cos(math.radians(a + 180)) * r, 10 - math.sin(math.radians(a)) * r * 0.8
        cv.rect(round(x) - 1, round(y) - 1, 3, 3, C("leaf", 2))
    rng = np.random.default_rng(4)
    for _ in range(22):
        a = rng.random() * math.pi
        x, y = 11 - math.cos(a) * 9 + rng.integers(-1, 2), 10 - math.sin(a) * 7 + rng.integers(-1, 2)
        cv.px(x, y, C("leaf", 4))
    for _ in range(10):
        a = rng.random() * math.pi
        x, y = 11 - math.cos(a) * 9, 10 - math.sin(a) * 7
        cv.px(x, y, [C("bloom", 2), WHITE, C("sun", 3)][rng.integers(0, 3)])
    for y in range(12, 28, 3):
        cv.px(1 + (y % 2), y, C("leaf", 3)); cv.px(20 - (y % 2), y + 1, C("leaf", 3))
    return outline(cv, C("leaf", 0))


def solar_canopy(n=3):
    """Solar panels on gold posts over a belt line: power and shade (n tiles long)."""
    w = 16 * n
    cv = Canvas(w, 26)
    for x in range(4, w, 16):
        cv.rect(x, 12, 2, 14, OUT); cv.rect(x, 12, 1, 14, C("sun", 2))
    cv.rrect(0, 0, w, 12, C("sun", 1), OUT, r=1)
    for x in range(1, w - 1, 8):
        cv.rect(x + 1, 1, 6, 9, C("water", 1))
        cv.rect(x + 1, 1, 6, 1, C("water", 3))
        cv.px(x + 5, 3, C("water", 4))
    cv.rect(1, 10, w - 2, 1, C("sun", 0))
    for (x, ch) in ((2, "g"), (3, "G"), (w - 4, "h")):
        cv.px(x, 12, CH[ch]); cv.px(x, 13, CH["g"])
    return cv


def mill(restored=True, frame=0):
    """The Old Mill: a stone tower with sails. Ruined: broken walls, a collapsed
    roof, rubble, Blight stains. Restored: clean stone, cream timber, a green
    roof, new sails, flower boxes and a banner."""
    cv = Canvas(48, 66)
    stone, stone_d, stone_l = C("stone", 2), C("stone", 1), C("stone", 3)
    # tower
    x0, y0, w, h = 10, 22, 28, 40
    cv.rrect(x0, y0, w, h, stone, OUT, r=2)
    rng = np.random.default_rng(8)
    for y in range(y0 + 3, y0 + h - 2, 5):
        cv.rect(x0 + 1, y, w - 2, 1, stone_d)
        for x in range(x0 + 3 + (y // 5 % 2) * 3, x0 + w - 2, 7):
            cv.rect(x, y - 4, 1, 4, stone_d)
    cv.rect(x0 + 1, y0 + 1, 2, h - 2, stone_l)
    cv.rect(x0 + 10, y0 + h - 14, 8, 13, OUT)                              # door
    if restored:
        cv.rect(x0 + 11, y0 + h - 13, 6, 12, C("earth", 2)); cv.px(x0 + 16, y0 + h - 7, C("sun", 3))
        cv.rect(x0 + 4, y0 + 10, 6, 7, OUT); cv.rect(x0 + 5, y0 + 11, 4, 5, C("sun", 3))    # lit windows
        cv.rect(x0 + 18, y0 + 10, 6, 7, OUT); cv.rect(x0 + 19, y0 + 11, 4, 5, C("teal", 2))
        for (fx, fy) in ((x0 + 3, y0 + 17), (x0 + 17, y0 + 17)):           # flower boxes
            cv.rect(fx, fy, 8, 3, C("earth", 2)); cv.rect(fx, fy, 8, 1, OUT)
            for k in range(4):
                cv.px(fx + 1 + k * 2, fy - 1, [C("bloom", 2), C("sun", 3)][k % 2])
        cv.rrect(x0 - 3, y0 - 10, w + 6, 14, C("leaf", 2), OUT, r=3)         # green roof
        for x in range(x0 - 1, x0 + w + 2, 3):
            cv.px(x, y0 - 9 + (x % 2), C("leaf", 4))
        cv.px(x0 + 5, y0 - 7, C("bloom", 2)); cv.px(x0 + 20, y0 - 8, C("sun", 3))
        # banner
        cv.rect(x0 + w - 3, y0 - 20, 1, 12, OUT)
        cv.rect(x0 + w - 2, y0 - 20, 6, 4, C("leaf", 3)); cv.px(x0 + w + 1, y0 - 19, C("sun", 3))
        # ivy, tidy
        for y in range(y0 + 20, y0 + h - 1):
            cv.px(x0 + 1 + (y % 3 == 0), y, C("leaf", 2 + (y % 2)))
        # sails (turning)
        hx, hy = x0 + w // 2, y0 + 4
        a = frame * math.pi / 10 + 0.3
        for k in range(4):
            ang = a + k * math.pi / 2
            for t in range(3, 21):
                x, y = hx + math.cos(ang) * t, hy + math.sin(ang) * t * 0.9
                cv.px(x, y, C("earth", 3))
                if t > 6:
                    nx, ny = -math.sin(ang), math.cos(ang)
                    for s in range(1, 5):
                        cv.px(x + nx * s, y + ny * s, C("cream", 3) if s < 4 else OUT)
        cv.disc(hx, hy, 2, C("sun", 2))
    else:
        cv.rect(x0 + 11, y0 + h - 13, 6, 12, C("ink", 1))
        # broken top: bite out of the wall
        for x in range(x0, x0 + w):
            d = int(4 + 5 * abs(math.sin(x * 0.7)) + (x % 3))
            cv.rect(x, y0 - 1, 1, d, (0, 0, 0)); cv.a[y0 - 1:y0 - 1 + d, x, 3] = 0
            cv.px(x, y0 - 1 + d, OUT)
        cv.rect(x0 + 5, y0 + 14, 5, 6, C("ink", 1)); cv.rect(x0 + 19, y0 + 16, 5, 5, C("ink", 1))
        # Blight stains + rust streaks
        for _ in range(30):
            x, y = x0 + rng.integers(1, w - 1), y0 + rng.integers(8, h - 1)
            if cv.a[y, x, 3]:
                cv.px(x, y, [C("blight", 1), C("blight", 2), C("rust", 0)][rng.integers(0, 3)])
        # one broken sail hanging
        hx, hy = x0 + w // 2, y0 + 10
        cv.line(hx, hy, hx - 12, hy + 16, C("earth", 1))
        cv.line(hx + 1, hy, hx - 11, hy + 16, C("earth", 1))
        # rubble
        for _ in range(9):
            rx, ry = rng.integers(0, 46), rng.integers(56, 65)
            cv.rrect(rx, ry, 4, 3, C("stone", 1), OUT, r=1)
    moss(cv, x0 + 2, y0 + h - 4); moss(cv, x0 + w - 3, y0 + h - 4, flip=True)
    return cv


def helper(cv, x, y, item=None, frame=0):
    """A little helper drone (a Seedling) carrying an item."""
    spr = S.unit(S.DRONE_A if frame % 2 == 0 else S.DRONE_B)
    small = Canvas(10, 10)
    small.a = spr.a[::2, ::2].copy()
    for dx in range(-2, 3):
        gx, gy = int(x + dx), int(y + 10)
        if 0 <= gx < cv.w and 0 <= gy < cv.h:
            cv.a[gy, gx, :3] = darker(cv.get(gx, gy))
    cv.blit(small, x - 5, y - 5)
    if item:
        kind, ramp, idx = S.ITEMS[item]
        cv.blit(S.icon(kind, ramp, idx), x - 4, y + 2)


# ---------------------------------------------------------------------------
# The valley
# ---------------------------------------------------------------------------
CORE = (13, 7)


def valley_tiles():
    tiles = [["."] * W for _ in range(H)]
    ores = [["."] * W for _ in range(H)]
    # the river: in from the top, past the mill, out the bottom left
    for y in range(H):
        xc = 5 + math.sin(y * 0.42) * 1.6 - y * 0.12
        for x in range(W):
            if abs(x - xc) < 1.3:
                tiles[y][x] = "w"
    # a pond by the river
    for y in range(H):
        for x in range(W):
            if math.hypot((x - 3.0) / 1.4, (y - 13.6) / 1.0) < 1.6:
                tiles[y][x] = "w"
    rng = np.random.default_rng(2)
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            if tiles[y][x] == "." and any(tiles[y + dy][x + dx] == "w" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                if rng.random() < 0.5:
                    tiles[y][x] = "s"
    # paths: from the Core out in four directions
    cx, cy = CORE[0] + 1, CORE[1] + 1
    for x in range(8, 27):
        tiles[cy + 2][x] = "d"
    for y in range(0, H):
        if tiles[y][cx + 4] != "w":
            tiles[y][cx + 4] = "d"
    for (x, y) in ((8, 10), (8, 11), (8, 12), (8, 13)):
        tiles[y][x] = "d"
    # ore: iron and copper far right, under drills
    for y in range(H):
        for x in range(W):
            if math.hypot(x - 25.5, y - 13.5) < 2.4 and rng.random() < 0.9:
                ores[y][x] = "i"
            if math.hypot(x - 21.0, y - 14.8) < 1.6 and rng.random() < 0.9:
                ores[y][x] = "c"
    return ["".join(r) for r in tiles], ["".join(r) for r in ores]


def ground(early):
    tiles, ores = valley_tiles()
    terr = S.Terrain(tiles, ores, blight_field=None, seed=12)
    cv = terr.render()
    if early:
        # withered ground and Blight creeping in from the right edge
        n = fbm(cv.w, cv.h, 31, (40, 20, 10))
        ys, xs = np.mgrid[0:cv.h, 0:cv.w]
        f = (xs / T - 17) / 9 + (n - 0.5) * 1.2 + (ys / T) * 0.02
        grass = np.isin(np.array([[terr.t(x // T, y // T) for x in range(cv.w)] for y in range(cv.h)]), [".", ",", "d"])
        b = BAYER4[ys % 4, xs % 4]
        dead = (f + (b - 0.5) * 0.25 > 0.2) & grass
        cols = cv.a[:, :, :3].astype(np.float32)
        grey = np.array(mix(C("stone", 1), C("earth", 1), 0.45), np.float32)
        lum = cols.mean(axis=2, keepdims=True) / 255
        cv.a[dead, :3] = (np.clip(grey * (0.75 + lum[dead] * 0.6), 0, 255).astype(np.uint8) & 0xF8)
        blight = (f + (b - 0.5) * 0.3 > 0.85) & grass
        bc = np.where((n[blight] > 0.5)[:, None], np.array(C("blight", 1)), np.array(C("blight", 2)))
        cv.a[blight, :3] = bc
        return cv, f
    return cv, None


def draw_belt_line(cv, pts, tier, items=None, frame=0):
    """Belts along a path of tiles [(x, y), ...]; item icons riding them."""
    dirs = {(1, 0): "E", (-1, 0): "W", (0, 1): "S", (0, -1): "N"}
    opp = {"E": "W", "W": "E", "N": "S", "S": "N"}
    for k, (x, y) in enumerate(pts):
        nxt = pts[k + 1] if k + 1 < len(pts) else (x + (x - pts[k - 1][0]), y + (y - pts[k - 1][1]))
        prv = pts[k - 1] if k > 0 else (x - (nxt[0] - x), y - (nxt[1] - y))
        out = dirs[(nxt[0] - x, nxt[1] - y)]
        ins = opp[dirs[(x - prv[0], y - prv[1])]]
        cv.blit(S.conveyor(frame, tier, (ins,), out), x * T, y * T)
    if items:
        for k, (x, y) in enumerate(pts[:-1]):
            it = items[k % len(items)]
            if not it:
                continue
            nx, ny = pts[k + 1]
            kind, ramp, idx = S.ITEMS[it]
            cv.blit(S.icon(kind, ramp, idx), x * T + 4 + (nx - x) * 6, y * T + 4 + (ny - y) * 6)


def valley(early=False, frame=0):
    cv, field = ground(early)
    rng = np.random.default_rng(9)
    objs = []                     # (sort_y, sprite, px, py, shadow)

    def put(spr, px, py, sort=None, sh=2):
        objs.append(((sort if sort is not None else py + spr.h), spr, px, py, sh))

    cx, cy = CORE
    if not early:
        # flower meadow wherever there's open grass, more near the Core
        wildflowers(cv, 2 * T, 0, 26 * T, H * T, 260, 3)
        wildflowers(cv, (cx - 3) * T, (cy - 2) * T, 9 * T, 7 * T, 160, 4)
        # belts: iron from the drills (gold T3) to the Core; copper (teal T2) to a fabricator
        draw_belt_line(cv, [(x, 13) for x in range(23, 14, -1)] + [(15, 12), (15, 11), (15, 10)], 3,
                       ["iron plate", None, "iron plate", "gear"], frame)
        draw_belt_line(cv, [(22, 12), (21, 12), (21, 11), (20, 11), (20, 10)], 2, ["copper plate", None], frame)
        # pipes from the river to the horticulture towers
        for x in range(7, 11):
            cv.blit(S.pipe({"W", "E"}), x * T, 3 * T)
        put(solar_canopy(4), 17 * T, 13 * T - 12, sort=13 * T + 15)
        # buildings
        put(S.core(frame), cx * T, cy * T)
        put(water_wheel(frame), 3 * T + 4, 5 * T - 6)
        put(horti_tower(frame, 1), 10 * T, 3 * T - 44)
        put(horti_tower(frame + 2, 2), 8 * T - 2, 4 * T - 40)
        put(horti_tower(frame + 1, 3), 21 * T, 4 * T - 44)
        for (x, y) in ((23, 6), (25, 6), (23, 8), (25, 8)):
            put(S.solar_panel(), x * T, y * T)
        put(S.crusher(frame), 9 * T, 13 * T)
        # a little solar tram on its line along the bottom
        for x in range(9, 30):
            cv.blit(S.rail_h(), x * T, 16 * T)
        put(S.tram(), 22 * T, 16 * T, sort=16 * T + 15)
        put(S.greenhouse(frame), 9 * T, 9 * T)
        put(S.fabricator(frame), 17 * T, 9 * T)
        put(S.fabricator(frame + 1), 19 * T - 1, 8 * T - 2)
        put(S.battery(), 13 * T, 12 * T)
        for (x, y) in ((24, 12), (26, 12), (24, 14), (26, 14)):
            put(S.drill(frame + x), x * T - 8, y * T - 8)
        for (x, y, f) in ((25, 3, 0), (28, 4, 4)):
            put(tall_turbine(frame + f), x * T - 12, y * T - 52)
        put(mill(True, frame), 0 * T + 2, 7 * T - 22)
        # cozy things
        put(flower_bed(1, 2), 12 * T, 11 * T - 4)
        put(flower_bed(2, 1), 16 * T, 6 * T)
        put(flower_bed(3, 1), 11 * T, 6 * T)
        put(flower_bed(5, 2), 19 * T, 6 * T)
        put(trellis_arch(), 18 * T - 3, 5 * T + 2, sort=6 * T + 14)
        for (x, y) in ((6, 9), (6, 10)):
            put(beehive(), x * T + 2, y * T)
        put(bench(), 14 * T + 4, 5 * T + 4)
        for (x, y) in ((12, 10), (16, 7), (21, 9), (9, 8)):
            put(S.lamp(False), x * T, y * T - 2)
        for (x, y) in ((13, 3), (16, 4), (20, 15)):
            put(S.power_pole(), x * T, y * T)
        for (x, y, s) in ((29, 9, 1), (28, 11, 3), (1, 1, 5), (19, 1, 6), (14, 15, 7), (3, 15, 2)):
            put(S.tree(s, "fruit" if s % 2 else "round"), x * T - 9, y * T - 22, sort=y * T + 14)
        for (x, y) in ((10, 15), (27, 7), (12, 1)):
            put(S.bush(x), x * T + 1, y * T + 3)
    else:
        # the same valley at the start: smoke, burners, a ruin, withered ground
        put(S.core(frame), cx * T, cy * T)
        put(S.furnace(frame), 16 * T, 9 * T)
        put(S.drill(frame, burner=True), 24 * T - 8, 12 * T - 8)
        put(S.drill(frame + 3, burner=True), 26 * T - 8, 14 * T - 8)
        draw_belt_line(cv, [(x, 12) for x in range(23, 16, -1)] + [(17, 11), (17, 10)], 1, ["iron ore", None], frame)
        put(mill(False), 0 * T + 2, 7 * T - 22)
        for (x, y, s) in ((1, 1, 5), (20, 1, 6), (14, 15, 7), (3, 15, 2)):
            put(S.tree(s, "round"), x * T - 9, y * T - 22, sort=y * T + 14)
        for (x, y) in ((10, 15), (18, 3)):
            put(S.bush(x), x * T + 1, y * T + 3)
        hs = S.blight_heart(frame)
        cv.blit(hs, 27 * T, 4 * T)
        put(S.greenhouse(frame), 9 * T, 9 * T) if False else None
        # a few wrecked buildings to restore
        for (x, y) in ((10, 2), (21, 6)):
            r = Canvas(30, 20)
            for k in range(7):
                r.rrect(rng.integers(0, 22), rng.integers(4, 14), rng.integers(4, 9), rng.integers(3, 6),
                        C("stone", rng.integers(1, 3)), OUT, r=1)
            r.rect(4, 2, 2, 8, OUT); r.rect(5, 2, 1, 8, C("rust", 1))
            put(r, x * T, y * T)
    objs.sort(key=lambda o: o[0])
    for (_, spr, px, py, sh) in objs:
        if sh:
            cv.shadow(spr, px, py, sh, sh)
        cv.blit(spr, px, py)
    if not early:
        # helpers ferrying things; bees; Sprig
        helper(cv, 8 * T, 7 * T, "pip seed", 0)
        helper(cv, 19 * T + 6, 5 * T, "minerals", 1)
        helper(cv, 11 * T + 8, 14 * T, "gear", 0)
        helper(cv, 25 * T, 10 * T + 4, "copper plate", 1)
        for (x, y) in ((6 * T + 9, 8 * T + 8), (7 * T + 4, 9 * T + 2), (5 * T + 12, 10 * T + 6), (11 * T, 11 * T + 2)):
            bee(cv, x, y)
        S_drone(cv, 15 * T + 2, 11 * T + 4, frame)
        # power wires between poles and the turbines
        for (a, b) in (((13, 3), (16, 4)), ((16, 4), (25, 3)), ((16, 4), (16, 7))):
            ax, ay, bx, by = a[0] * T + 8, a[1] * T + 3, b[0] * T + 8, b[1] * T + 3
            cv.line(ax, ay, bx, by, C("ink", 1))
    else:
        for (x, y) in ((16 * T + 6, 9 * T - 3), (24 * T + 19, 12 * T - 9), (26 * T + 19, 14 * T - 9)):
            S.smoke(cv, x, y, 4)
        S_drone(cv, 14 * T + 2, 11 * T + 4, frame)
        # violet smog haze over the right side
        ys, xs = np.mgrid[0:cv.h, 0:cv.w]
        haze = np.clip((xs / cv.w - 0.45) * 0.7, 0, 0.35)
        hc = np.array(mix(C("stone", 1), C("blight", 2), 0.5), np.float32)
        cv.a[:, :, :3] = ((cv.a[:, :, :3] * (1 - haze[..., None]) + hc * haze[..., None]).astype(np.uint8) & 0xF8)
    return cv


def S_drone(cv, x, y, frame):
    spr = S.unit(S.DRONE_A if frame % 2 == 0 else S.DRONE_B)
    for dx in range(-4, 5):
        for dy in (-1, 0, 1):
            if dx * dx / 20 + dy * dy / 2 <= 1:
                gx, gy = x + dx, y + 9 + dy
                if 0 <= gx < cv.w and 0 <= gy < cv.h:
                    cv.a[gy, gx, :3] = darker(cv.get(gx, gy))
    cv.blit(spr, x - 9, y - 12)


# ---------------------------------------------------------------------------
# Night: the same late valley, lit by lanterns, windows and string lights
# ---------------------------------------------------------------------------
def night(cv):
    out = Canvas(cv.w, cv.h)
    out.a = cv.a.copy()
    out.blend_rect(0, 0, cv.w, cv.h, C("night", 1), 0.58)
    lights = [(12.5, 10.0, 30), (16.5, 7.0, 30), (21.5, 9.0, 28), (9.5, 8.0, 28), (14.5, 8.5, 40),
              (1.2, 8.8, 24), (2.2, 9.5, 20), (11.0, 2.5, 22), (23.0, 2.0, 22), (10.5, 10.5, 30),
              (4.5, 6.0, 18)]
    ys, xs = np.mgrid[0:cv.h, 0:cv.w]
    lit = np.zeros((cv.h, cv.w))
    for (tx, ty, r) in lights:
        d = np.hypot(xs - tx * T, ys - ty * T)
        lit = np.maximum(lit, np.clip(1 - d / r, 0, 1))
    b = BAYER4[ys % 4, xs % 4]
    m = lit > b * 0.9
    warm = np.array(C("sun", 4), np.float32)
    mixk = (lit * 0.35)[..., None]
    base = cv.a[:, :, :3].astype(np.float32)
    lifted = base * (0.55 + lit[..., None] * 0.5) * (1 - mixk) + warm * mixk
    out.a[m, :3] = (np.clip(lifted[m], 0, 255).astype(np.uint8) & 0xF8)
    # string lights across the path, lanterns, fireflies
    for x in range(10 * T, 22 * T, 5):
        y = 10 * T - 6 + int(3 * math.sin((x - 10 * T) / 60 * math.pi))
        out.px(x, y, C("sun", 4)); out.px(x, y + 1, C("sun", 3))
    for (x, y) in ((12, 10), (16, 7), (21, 9), (9, 8)):
        out.rect(x * T + 5, y * T + 0, 6, 4, C("sun", 4))
    rng = np.random.default_rng(6)
    for _ in range(40):
        x, y = rng.integers(0, cv.w), rng.integers(0, cv.h)
        out.px(x, y, C("leaf", 5)); out.px(x + 1, y, C("sun", 4))
    return out


# ---------------------------------------------------------------------------
# Labels (the annotated version)
# ---------------------------------------------------------------------------
LABELS = [
    (1, "WIND TURBINES", 26.6, 0.6), (2, "WATER WHEEL", 3.5, 3.6), (3, "HORTICULTURE TOWERS", 11.6, 0.3),
    (4, "RESTORED OLD MILL", 0.4, 4.4), (5, "FLOWER BEDS (FOR FUN)", 18.8, 5.4), (6, "BEEHIVES", 5.6, 8.6),
    (7, "SOLAR CANOPY OVER BELTS", 16.6, 14.4), (8, "HELPER DRONES", 19.8, 3.0), (9, "TRELLIS + LANTERNS", 16.9, 5.2),
    (10, "GREENHOUSE", 9.2, 12.0), (11, "FABRICATORS", 17.4, 7.6), (12, "ELECTRIC DRILLS, RICH ORE", 23.0, 11.0),
    (13, "SOLAR FIELD", 22.6, 5.6), (14, "SOLAR TRAM", 21.6, 15.4), (15, "STONE CRUSHER", 8.4, 12.6),
]


def tag(cv, n, x, y):
    s = str(n)
    w = len(s) * 4 + 5
    cv.rrect(x, y, w, 9, C("sun", 3), INK, r=1)
    xx = x + 3
    for ch in s:
        g = MINI[ch]
        for j, row in enumerate(g):
            for i, bch in enumerate(row):
                if bch == "#":
                    cv.px(xx + i, y + 2 + j, INK)
        xx += len(g[0]) + 1


def annotated(cv):
    out = Canvas(cv.w, cv.h + 84)
    out.rect(0, 0, out.w, out.h, C("ink", 0))
    out.blit(cv, 0, 0)
    for (n, name, tx, ty) in LABELS:
        tag(out, n, int(tx * T), int(ty * T) + 4)
    # legend under the picture
    col_w = out.w // 3
    for k, (n, name, _, _) in enumerate(LABELS):
        x = 6 + (k % 3) * col_w
        y = cv.h + 6 + (k // 3) * 15
        tag(out, n, x, y)
        out.text(x + 14, y + 1, name, C("cream", 3))
    return out


def main():
    late = valley(False, 0)
    late.save(OUTDIR + "vision_valley_late.png", 3)
    annotated(late).save(OUTDIR + "vision_valley_late_labels.png", 3)
    night(late).save(OUTDIR + "vision_valley_night.png", 3)
    valley(True, 0).save(OUTDIR + "vision_valley_early.png", 3)
    # the ruin and its restoration, side by side
    pair = Canvas(130, 84)
    pair.rect(0, 0, pair.w, pair.h, C("leaf", 1))
    pair.rect(0, 74, pair.w, 10, C("earth", 2))
    wildflowers(pair, 68, 50, 60, 30, 40, 1)
    for i, restored in enumerate((False, True)):
        m = mill(restored, 2)
        pair.shadow(m, 6 + i * 66, 8, 2, 2)
        pair.blit(m, 6 + i * 66, 8)
    pair.text(4, 2, "RUIN", C("cream", 3), shadow=INK)
    pair.text(70, 2, "RESTORED", C("cream", 3), shadow=INK)
    pair.save(OUTDIR + "vision_restore.png", 4)
    print("ok")


if __name__ == "__main__":
    main()
