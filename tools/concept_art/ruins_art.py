"""Ruins (D80): three old-world buildings in four states each.

    ruin(kind, state) -> Canvas 48 x 64 (the 3x3 footprint is the bottom 48 px)
    kinds: water_wheel, old_greenhouse, observatory
    states: 0 ruined, 1 cleared, 2 restored, 3 improved

Ruined: broken walls, rubble, Blighted (violet tint, glowing veins, goo at the
base). Cleared: the rubble and goo are gone, still broken, dead veins left. Restored: whole again, cream and gold, a moss tuft. Improved: plus
flowers, a banner and gold trim.
"""
import math
import numpy as np
from pix import Canvas, C, CH, WHITE, darker, lighter
from sprites import body, moss, outline, OUT

W, H = 48, 64
FLOWERS = [("bloom", 2), ("sun", 3), ("cream", 3), ("bloom", 1)]


def stone_wall(cv, x0, y0, w, h, seed=0):
    cv.rrect(x0, y0, w, h, C("stone", 2), OUT, r=2)
    for y in range(y0 + 4, y0 + h - 2, 5):
        cv.rect(x0 + 1, y, w - 2, 1, C("stone", 1))
        off = 3 if (y // 5) % 2 else 0
        for x in range(x0 + 3 + off, x0 + w - 2, 7):
            cv.rect(x, y - 4, 1, 4, C("stone", 1))
    cv.rect(x0 + 1, y0 + 1, 2, h - 2, C("stone", 3))


def broken_top(cv, x0, y0, w, depth=8, seed=0):
    """Bite jagged gaps out of a wall's top edge."""
    rng = np.random.default_rng(seed)
    for x in range(x0, x0 + w):
        d = int(depth * abs(math.sin(x * 0.55 + seed)) + rng.integers(0, 3))
        if d > 0:
            cv.a[y0:y0 + d, x, 3] = 0
            if y0 + d < cv.h and cv.a[y0 + d, x, 3]:
                cv.px(x, y0 + d, OUT)


def stains(cv, x0, y0, w, h, n, seed):
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x, y = x0 + rng.integers(1, w - 1), y0 + rng.integers(1, h - 1)
        if cv.a[y, x, 3]:
            cv.px(x, y, [C("blight", 1), C("blight", 2), C("rust", 0)][rng.integers(0, 3)])


def rubble(cv, seed, n=9):
    rng = np.random.default_rng(seed)
    for _ in range(n):
        rx, ry = rng.integers(0, 44), rng.integers(54, 62)
        cv.rrect(rx, ry, int(rng.integers(3, 6)), 3, C("stone", int(rng.integers(1, 3))), OUT, r=1)


def flowers(cv, seed, n=10):
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x, y = rng.integers(2, 46), rng.integers(55, 63)
        r, i = FLOWERS[rng.integers(0, len(FLOWERS))]
        cv.px(x, y + 1, C("leaf", 2))
        for dx, dy in ((-1, 0), (1, 0), (0, -1)):
            cv.px(x + dx, y + dy, C(r, i))
        cv.px(x, y, C("sun", 3))


def banner(cv, x, y):
    cv.rect(x, y, 1, 13, OUT)
    cv.rect(x + 1, y, 7, 5, C("leaf", 3)); cv.rect(x + 1, y + 4, 7, 1, C("leaf", 1))
    cv.px(x + 4, y + 2, C("sun", 3))


def water_wheel(state):
    cv = Canvas(W, H)
    whole = state >= 2
    stone_wall(cv, 14, 26, 32, 36)
    cv.rect(26, 46, 9, 15, OUT)                                       # door
    cv.rect(27, 47, 7, 14, C("earth", 2) if whole else C("ink", 1))
    cv.rect(18, 32, 7, 7, OUT); cv.rect(35, 32, 7, 7, OUT)            # windows
    cv.rect(19, 33, 5, 5, C("sun", 3) if whole else C("ink", 1))
    cv.rect(36, 33, 5, 5, C("teal", 2) if whole else C("ink", 1))
    if whole:
        cv.rrect(11, 14, 38, 15, C("leaf", 2), OUT, r=3)              # turf roof
        for x in range(13, 47, 3):
            cv.px(x, 15 + (x % 2), C("leaf", 4))
        cv.px(20, 17, C("bloom", 2)); cv.px(38, 16, C("sun", 3))
    else:
        broken_top(cv, 14, 26, 32, 9, seed=3)
    # the wheel on the left, in a little millrace
    cv.rect(0, 52, 15, 10, C("water", 1)); cv.rect(0, 52, 15, 1, C("water", 3))
    wx, wy, r = 9, 44, 10
    if whole or state == 1:
        cv.disc(wx, wy, r, OUT); cv.disc(wx, wy, r - 1, C("earth", 2)); cv.disc(wx, wy, r - 3, C("earth", 1))
        cv.disc(wx, wy, r - 4, C("water", 1) if whole else C("ink", 1))
        for k in range(8):
            if not whole and k in (2, 5, 6):
                continue                                              # missing paddles
            a = k * math.pi / 4 + 0.2
            cv.line(wx, wy, wx + math.cos(a) * (r - 1), wy + math.sin(a) * (r - 1), C("earth", 3))
        cv.disc(wx, wy, 2, C("sun", 2) if whole else C("stone", 1))
    else:                                                             # the wheel lies broken
        cv.line(1, 50, 14, 40, C("earth", 1)); cv.line(2, 51, 15, 41, C("earth", 2))
        cv.line(4, 42, 12, 52, C("earth", 1))
    if whole:
        moss(cv, 42, 56, flip=True)
        cv.rect(43, 50, 3, 3, C("teal", 3))                           # power light
    if state == 0:
        stains(cv, 14, 26, 32, 36, 26, 5)
        rubble(cv, 7)
    if state == 3:
        flowers(cv, 9)
        banner(cv, 40, 2)
        cv.rect(14, 60, 32, 1, C("sun", 2))
    return cv


def old_greenhouse(state):
    cv = Canvas(W, H)
    whole = state >= 2
    body(cv, 1, 44, 46, 19, C("cream", 2) if whole else C("stone", 2), lip=3)
    # glass house: a frame of ribs; panes whole (teal, plants) or broken (dark gaps)
    cv.rrect(3, 16, 42, 32, C("teal", 2) if whole else C("ink", 1), OUT, r=8)
    rng = np.random.default_rng(4)
    if whole:
        cv.rect(5, 18, 38, 1, C("teal", 3))
        for k in range(6):
            px = 8 + k * 6
            cv.rect(px, 34, 1, 10, C("leaf", 1))
            cv.disc(px, 32, 3, C("leaf", 2)); cv.px(px - 1, 31, C("leaf", 4))
            if k % 2 == 0:
                cv.px(px + 1, 33, C("bloom", 2))
        for k in range(5):
            cv.px(9 + k, 25 - k, WHITE)
    else:
        for _ in range(9):                                            # what's left of the glass
            x, y = rng.integers(5, 40), rng.integers(18, 42)
            cv.rect(x, y, int(rng.integers(2, 5)), int(rng.integers(2, 5)), C("teal", 1))
            cv.px(x, y, C("teal", 3))
        if state == 0:
            for _ in range(5):                                        # dead weeds
                x = rng.integers(6, 42)
                cv.line(x, 46, x + rng.integers(-2, 3), 38, C("earth", 1))
    ribs = C("sun", 2) if whole else C("rust", 1)
    for x in (13, 24, 35):
        cv.rect(x, 17, 1, 30, ribs)
    cv.rect(4, 31, 40, 1, ribs)
    if not whole:
        broken_top(cv, 3, 16, 42, 6, seed=8)
    if whole:
        moss(cv, 3, 56); moss(cv, 44, 56, flip=True)
    if state == 0:
        stains(cv, 1, 44, 46, 19, 14, 6)
        rubble(cv, 11, 7)
    if state == 3:
        flowers(cv, 12)
        banner(cv, 2, 0)
        cv.rect(2, 61, 44, 1, C("sun", 2))
    return cv


def observatory(state):
    cv = Canvas(W, H)
    whole = state >= 2
    stone_wall(cv, 8, 30, 32, 32)
    cv.rect(20, 46, 8, 15, OUT)
    cv.rect(21, 47, 6, 14, C("earth", 2) if whole else C("ink", 1))
    cv.rect(12, 36, 5, 6, OUT); cv.rect(31, 36, 5, 6, OUT)
    cv.rect(13, 37, 3, 4, C("sun", 3) if whole else C("ink", 1))
    cv.rect(32, 37, 3, 4, C("sun", 3) if whole else C("ink", 1))
    # the dome
    if whole:
        cv.disc(24, 30, 17, OUT); cv.disc(24, 30, 16, C("cream", 2))
        cv.disc(21, 26, 10, C("cream", 3))
        cv.a[31:, :, :] = np.where(cv.a[31:, :, 3:4] > 0, cv.a[31:, :, :], cv.a[31:, :, :])
        cv.rect(22, 14, 5, 16, C("ink", 1)); cv.rect(23, 15, 3, 14, C("teal", 1))   # the slit
        cv.rect(8, 29, 32, 2, C("sun", 2))                            # gold band
        cv.line(24, 18, 33, 9, C("sun", 2)); cv.line(25, 18, 34, 9, C("sun", 1))   # telescope
        moss(cv, 10, 57)
    else:
        cv.disc(24, 30, 17, OUT); cv.disc(24, 30, 16, C("stone", 1))
        # half the dome caved in
        for y in range(12, 31):
            for x in range(24, 42):
                if (x - 24) + (31 - y) * 0.6 > 6:
                    cv.a[y, x, 3] = 0
        cv.line(24, 13, 33, 30, OUT)
        broken_top(cv, 24, 30, 16, 6, seed=2)
    # rebuild the wall's top line over the dome's foot
    if state == 0:
        stains(cv, 8, 14, 32, 48, 26, 9)
        rubble(cv, 13)
    if state == 3:
        flowers(cv, 15)
        banner(cv, 38, 0)
        for k in range(5):
            cv.px(30 + k * 2, 6 + (k % 2), C("sun", 4))               # a twinkle of stars
    return cv


def pump_house(state):
    """D85: a squat stone pump house with a teal tank and pipes running out to the fields."""
    cv = Canvas(W, H)
    whole = state >= 2
    stone_wall(cv, 4, 30, 30, 32)
    cv.rect(13, 46, 8, 15, OUT)
    cv.rect(14, 47, 6, 14, C("earth", 2) if whole else C("ink", 1))
    cv.rect(8, 36, 6, 6, OUT); cv.rect(9, 37, 4, 4, C("sun", 3) if whole else C("ink", 1))
    cv.rect(24, 36, 6, 6, OUT); cv.rect(25, 37, 4, 4, C("teal", 2) if whole else C("ink", 1))
    if whole:
        cv.rrect(1, 20, 36, 13, C("rust", 1), OUT, r=2)             # a tiled roof
        for x in range(3, 35, 4):
            cv.rect(x, 22, 1, 9, C("rust", 0))
        cv.rect(2, 21, 34, 1, C("rust", 2))
    else:
        broken_top(cv, 4, 30, 30, 8, seed=5)
    # the tank and its pipe
    tank = C("teal", 2) if whole else C("stone", 1)
    cv.rrect(35, 26, 12, 30, tank, OUT, r=4)
    cv.rect(37, 28, 2, 26, C("teal", 3) if whole else C("stone", 2))
    if whole:
        cv.rect(36, 40, 10, 1, C("sun", 2)); cv.rect(36, 32, 10, 1, C("sun", 2))
        cv.rect(37, 57, 11, 4, OUT); cv.rect(38, 58, 10, 2, C("teal", 1))      # pipe out to the fields
        for (x, y) in ((44, 62), (46, 61)):
            cv.px(x, y, C("water", 3))
        moss(cv, 6, 57)
    else:
        cv.line(37, 24, 46, 18, C("rust", 1))                           # a snapped pipe
        cv.px(46, 18, OUT)
    if state == 0:
        stains(cv, 4, 30, 30, 32, 22, 17)
        rubble(cv, 19)
    if state == 3:
        flowers(cv, 21)
        banner(cv, 2, 6)
        cv.rect(4, 60, 30, 1, C("sun", 2))
    return cv


def apothecary(state):
    """D86: a narrow stone cottage with a herb garden roof, a round window and a
    bubbling copper still: where Remedies are brewed."""
    cv = Canvas(W, H)
    whole = state >= 2
    stone_wall(cv, 6, 28, 30, 34)
    cv.rect(17, 46, 8, 15, OUT)
    cv.rect(18, 47, 6, 14, C("earth", 2) if whole else C("ink", 1))
    cv.disc(21, 37, 4, OUT); cv.disc(21, 37, 3, C("bloom", 2) if whole else C("ink", 1))   # round window
    if whole:
        cv.rect(19, 36, 1, 2, WHITE)
        cv.rrect(3, 16, 36, 14, C("leaf", 2), OUT, r=3)             # herb-garden roof
        for x in range(6, 36, 4):
            cv.px(x, 18 + (x % 3), [C("bloom", 2), C("sun", 3), WHITE, C("leaf", 4)][x % 4])
        cv.rect(30, 6, 5, 12, C("stone", 1)); cv.rect(30, 6, 5, 2, OUT)      # chimney
        for k in range(3):
            cv.disc(33 + k, 3 - k, 1 + k % 2, C("bloom", 2))                  # pink steam
    else:
        broken_top(cv, 6, 28, 30, 8, seed=12)
    # the still
    still = C("copper", 1) if whole else C("rust", 0)
    cv.disc(41, 52, 6, OUT); cv.disc(41, 52, 5, still); cv.px(39, 49, C("copper", 3) if whole else C("rust", 1))
    cv.rect(40, 40, 2, 8, OUT); cv.rect(40, 40, 6, 2, OUT)
    if whole:
        cv.rect(37, 58, 9, 3, OUT); cv.rect(38, 59, 7, 1, C("bloom", 2))
        moss(cv, 8, 57)
    if state == 0:
        stains(cv, 6, 28, 30, 34, 24, 23)
        rubble(cv, 25)
    if state == 3:
        flowers(cv, 27)
        banner(cv, 2, 4)
        cv.rect(6, 60, 30, 1, C("sun", 2))
    return cv


LW, LH = 64, 84      # D92: Landmarks are 4x4 (64 px) and tall


def ellipse(cv, cx, cy, rx, ry, col):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                cv.px(x, y, col)


def world_tree(state):
    """World Tree sapling (Level 1's Landmark): a stone ring on a little mound. Ruined,
    a dead grey stump; cleared, the stump in clean soil; replanted, a young green
    sapling; awakened, a full little tree hung with glowing lantern-fruit."""
    cv = Canvas(LW, LH)
    # the mound and the stone ring
    ellipse(cv, 32, 68, 31, 15, OUT); ellipse(cv, 32, 68, 30, 14, C("earth", 1))
    ellipse(cv, 32, 67, 28, 12, C("leaf", 1) if state >= 2 else (C("earth", 2) if state else C("earth", 1)))
    for k in range(14):
        a = k * 2 * math.pi / 14
        x, y = 32 + math.cos(a) * 25, 68 + math.sin(a) * 11
        cv.rrect(int(x) - 3, int(y) - 2, 6, 5, C("stone", 2 if (k % 3) else 3), OUT, r=1)
    if state <= 1:                                     # a dead stump with snapped branches
        bark = C("stone", 1) if state == 0 else C("earth", 1)
        cv.rect(26, 46, 12, 22, OUT); cv.rect(27, 47, 10, 20, bark); cv.rect(28, 47, 2, 20, lighter(bark))
        cv.line(27, 50, 18, 40, OUT); cv.line(28, 50, 19, 41, bark)
        cv.line(36, 48, 44, 38, OUT); cv.line(36, 49, 44, 39, bark)
        cv.rect(25, 44, 14, 3, OUT)
    elif state == 2:                                   # a young sapling
        cv.rect(30, 44, 4, 24, OUT); cv.rect(31, 44, 2, 24, C("earth", 2))
        for (x, y, r) in ((32, 38, 9), (24, 44, 6), (40, 43, 6)):
            cv.disc(x, y, r + 1, OUT); cv.disc(x, y, r, C("leaf", 2)); cv.disc(x - 2, y - 2, r - 3, C("leaf", 3))
        moss(cv, 36, 64)
    else:                                              # awake: a full tree with lantern-fruit
        cv.rect(28, 40, 8, 28, OUT); cv.rect(29, 40, 6, 28, C("earth", 2)); cv.rect(30, 40, 2, 28, C("earth", 3))
        cv.line(29, 52, 20, 44, OUT); cv.line(35, 50, 44, 42, OUT)
        for (x, y, r) in ((32, 22, 18), (17, 32, 11), (47, 31, 11), (32, 36, 13)):
            cv.disc(x, y, r + 1, OUT)
        for (x, y, r) in ((32, 22, 18), (17, 32, 11), (47, 31, 11), (32, 36, 13)):
            cv.disc(x, y, r, C("leaf", 2)); cv.disc(x - 3, y - 3, r - 5, C("leaf", 3))
        for (x, y) in ((24, 18), (38, 14), (44, 30), (20, 34), (30, 32), (40, 38), (14, 28)):
            cv.disc(x, y, 2, C("sun", 3)); cv.px(x, y, WHITE); cv.px(x, y - 3, OUT)
        flowers(cv, 41)
        banner(cv, 2, 46)
    if state == 0:
        blighted(cv, seed=91, live=True)
    elif state == 1:
        blighted(cv, seed=92, live=False)
    return cv


def old_fountain(state):
    """Old Fountain (Level 2's Landmark): a big stone basin with a tiered spout.
    Ruined: cracked and dry; cleared: dry but clean; rebuilt: whole, still dry;
    springing: water fountaining and the basin full."""
    cv = Canvas(LW, LH)
    full = state >= 3
    ellipse(cv, 32, 68, 31, 15, OUT); ellipse(cv, 32, 68, 30, 14, C("stone", 1)); ellipse(cv, 32, 67, 30, 13, C("stone", 3))
    ellipse(cv, 32, 68, 24, 10, OUT); ellipse(cv, 32, 68, 23, 9, C("water", 2) if full else C("ink", 1))
    if full:
        ellipse(cv, 30, 67, 16, 6, C("water", 3))
        for k in range(3):
            ellipse(cv, 32 + (k - 1) * 9, 69, 3, 1, C("water", 4))
    # the tiered spout
    cv.rect(28, 24, 8, 44, OUT); cv.rect(29, 25, 6, 43, C("stone", 3)); cv.rect(29, 25, 2, 43, C("stone", 4))
    ellipse(cv, 32, 42, 11, 5, OUT); ellipse(cv, 32, 42, 10, 4, C("stone", 2)); ellipse(cv, 32, 41, 8, 3, C("water", 3) if full else C("ink", 1))
    ellipse(cv, 32, 26, 6, 3, OUT); ellipse(cv, 32, 26, 5, 2, C("stone", 3))
    if full:
        for (dx, dy) in ((-6, -2), (6, -2), (-9, 4), (9, 4), (-11, 10), (11, 10)):
            cv.px(32 + dx, 22 + dy, C("water", 4))
        cv.rect(31, 14, 2, 8, C("water", 4)); cv.px(32, 12, WHITE)
        flowers(cv, 52)
        banner(cv, 2, 40)
    if state <= 1:                                     # cracks; the top tier broken off
        cv.a[18:24, 26:38, 3] = 0
        cv.line(14, 64, 20, 74, OUT); cv.line(48, 62, 44, 74, OUT)
        if state == 0:
            rubble(cv, 53)
    if state == 0:
        blighted(cv, seed=93, live=True)
    elif state == 1:
        blighted(cv, seed=94, live=False)
    return cv


KINDS = {"water_wheel": water_wheel, "old_greenhouse": old_greenhouse, "observatory": observatory,
         "pump_house": pump_house, "apothecary": apothecary, "world_tree": world_tree, "old_fountain": old_fountain}


def blighted(cv, seed, live=True):
    """The Blight's mark on a ruin (your direction: ruins look Blighted).
    live (state 0, ruined): violet-tinted stone, crusted Blight patches on the
    walls, thick glowing veins climbing from goo pooled at the base, pink pustules.
    not live (state 1, cleared): the goo and crust are scraped off; dead
    grey-violet veins and a faint tint are left."""
    rng = np.random.default_rng(seed)
    a = cv.a
    solid = a[:, :, 3] > 0
    ink = np.all(a[:, :, :3] == np.array(OUT[:3], np.uint8), axis=2)
    body_ = solid & ~ink
    tint = np.array(C("blight", 1) if live else C("stone", 0), np.float32)
    t = 0.40 if live else 0.18
    a[body_, :3] = (a[body_, :3].astype(np.float32) * (1 - t) + tint * t).astype(np.uint8)
    cols = np.where(solid.any(axis=0))[0]
    rows_ = np.where(solid.any(axis=1))[0]
    if len(cols) == 0:
        return
    top, bot = int(rows_.min()), int(rows_.max())

    def on(x, y):
        return 0 <= x < cv.w and 0 <= y < cv.h and solid[y, x]

    if live:                                   # crusted patches on the walls
        for _ in range(3):
            cx = int(rng.choice(cols)); cy = int(rng.integers(top + (bot - top) // 3, bot - 4))
            r = rng.integers(3, 6)
            for y in range(cy - r, cy + r + 1):
                for x in range(cx - r - 1, cx + r + 2):
                    d = ((x - cx) / (r + 1.0)) ** 2 + ((y - cy) / float(r)) ** 2
                    if d <= 1.0 - 0.25 * rng.random() and on(x, y):
                        cv.px(x, y, C("blight", 1) if d > 0.45 else C("blight", 2))
            cv.px(cx, cy, C("blight", 4)); cv.px(cx + 1, cy - 1, C("blight", 3))
    # veins: thick random walks up from the base, only over the building itself
    for _ in range(10 if live else 5):
        x = int(rng.choice(cols))
        y = int(np.where(solid[:, x])[0].max())
        for k in range(int(rng.integers(14, 30 if live else 18))):
            if on(x, y):
                if live:
                    cv.px(x, y, C("blight", 3) if k % 5 == 0 else C("blight", 2))
                    if on(x + 1, y):
                        cv.px(x + 1, y, C("blight", 1))
                else:
                    cv.px(x, y, C("blight", 1))
            y -= 1
            x += int(rng.choice([-1, 0, 0, 1]))
            if y < top:
                break
        if live and on(x, y + 1):
            cv.px(x, y + 1, C("blight", 4))                          # a pustule at the tip
    if not live:
        return
    # goo pooled at the base, climbing a little
    for _ in range(int(rng.integers(3, 5))):
        cx, w = int(rng.integers(3, cv.w - 3)), int(rng.integers(8, 16))
        for x in range(cx - w // 2, cx + w // 2 + 1):
            hgt = int(2 + 4 * math.cos((x - cx) / (w / 2 + 0.01) * math.pi / 2) + rng.integers(0, 2))
            for y in range(cv.h - hgt, cv.h):
                cv.px(x, y, C("blight", 1))
            cv.px(x, cv.h - hgt, C("blight", 2))
            cv.px(x, cv.h - hgt - 1, C("blight", 0))
        cv.px(cx, cv.h - 4, C("blight", 4)); cv.px(cx + 3, cv.h - 3, C("blight", 3)); cv.px(cx - 3, cv.h - 2, C("blight", 3))


def ruin(kind, state):
    cv = KINDS[kind](state)
    if state <= 1 and kind not in ("world_tree", "old_fountain"):   # (Landmarks Blight themselves)
        blighted(cv, seed=len(kind) * 7 + state, live=state == 0)
    return cv


if __name__ == "__main__":
    sheet = Canvas(4 * 68, len(KINDS) * 88, C("leaf", 1))
    for j, k in enumerate(KINDS):
        for s in range(4):
            sheet.blit(ruin(k, s), s * 68 + 2, j * 88 + 2)
    sheet.save("/tmp/claude-0/-home-user-factorylite/178fe337-4456-57e9-91ce-76a610306672/scratchpad/ruins.png", 3)
