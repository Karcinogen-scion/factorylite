"""Mock-ups for the agriculture controls (D63 draft): a building hotbar and a
tool hotbar that R2 switches between, farmland, Pip plants, and B-to-remove.

Draws over a real in-game frame (captured with FL_NOHUD=1) so the mock-ups
match the game's current look.

  python3 tools/concept_art/tools_mockup.py <base_screenshot_720.png> <out_dir>
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pix import Canvas, C, INK, WHITE, text_width  # noqa: E402
import sprites as S  # noqa: E402
import scene as SC  # noqa: E402

T = 16
OX, OY = 0, -1          # tile grid offset in the base frame
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def load_base(path):
    im = Image.open(path).convert("RGBA")
    im = im.resize((im.width // 3, im.height // 3), Image.NEAREST)
    cv = Canvas(im.width, im.height)
    cv.a = np.array(im)
    return cv


# --- farm art ------------------------------------------------------------------
def soil(wet=False, seed=0):
    rng = np.random.default_rng(seed)
    cv = Canvas(T, T)
    base, mid, hi, lo = (C("earth", 0), C("earth", 1), C("earth", 2), C("ink", 0)) if wet else \
                        (C("earth", 1), C("earth", 2), C("earth", 3), C("earth", 0))
    cv.rect(0, 0, T, T, mid)
    for row in (2, 7, 12):                       # furrows
        cv.rect(1, row, 14, 1, base if not wet else lo)
        cv.rect(1, row + 1, 14, 1, hi)
    for _ in range(6):
        cv.px(int(rng.integers(0, 16)), int(rng.integers(0, 16)), base)
    if wet:
        for _ in range(4):
            x, y = int(rng.integers(1, 15)), int(rng.integers(1, 15))
            cv.px(x, y, C("teal", 3))
    return cv


def pip_plant(stage):
    cv = Canvas(T, T)
    g1, g2, g3 = C("leaf", 1), C("leaf", 3), C("leaf", 4)
    if stage == 0:                                # sprout
        cv.px(7, 11, g1); cv.px(7, 10, g1)
        cv.px(6, 9, g3); cv.px(5, 9, g2); cv.px(8, 9, g3); cv.px(9, 9, g2)
    elif stage == 1:                              # young
        cv.rect(7, 6, 1, 6, g1)
        for (x, y) in ((5, 8), (4, 8), (6, 7), (8, 6), (9, 6), (10, 7), (5, 4), (6, 4), (8, 3)):
            cv.px(x, y, g3 if x > 6 else g2)
    else:                                         # ripe: seed pods
        cv.rect(7, 5, 1, 7, g1)
        for (x, y) in ((4, 8), (5, 7), (9, 6), (10, 7), (11, 8), (6, 4), (8, 3)):
            cv.px(x, y, g2)
        for (x, y) in ((4, 4), (10, 3), (7, 1)):
            cv.disc(x + 1, y + 1, 1, C("earth", 3)); cv.px(x + 1, y, C("earth", 4))
            cv.px(x + 1, y - 1, g3)
    out = S.outline(cv)
    return out


# --- tool icons (12x12) -----------------------------------------------------------
def icon_till():
    cv = Canvas(12, 12)
    for k in range(9):
        cv.px(2 + k, 10 - k, C("earth", 2))
    cv.rect(7, 1, 4, 2, C("stone", 3)); cv.rect(9, 3, 2, 2, C("stone", 2))
    return S.outline(cv)


def icon_water():
    cv = Canvas(12, 12)
    cv.rrect(2, 4, 7, 6, C("teal", 2), None, r=1)
    cv.rect(3, 5, 5, 1, C("teal", 3))
    cv.rect(9, 5, 2, 1, C("teal", 2)); cv.px(10, 4, C("teal", 2))
    cv.rect(4, 2, 3, 2, C("teal", 1))
    cv.px(10, 8, C("teal", 3)); cv.px(11, 10, C("teal", 3))
    return S.outline(cv)


def icon_seeds():
    cv = Canvas(12, 12)
    cv.rrect(2, 3, 8, 8, C("cream", 2), None, r=2)
    cv.rect(4, 2, 4, 1, C("earth", 2))
    cv.disc(6, 7, 2, C("earth", 3)); cv.px(6, 4, C("leaf", 3)); cv.px(7, 4, C("leaf", 4))
    return S.outline(cv)


def icon_harvest():
    cv = Canvas(12, 12)
    for (x, y) in ((3, 3), (4, 2), (5, 2), (6, 2), (7, 3), (8, 4), (8, 5), (7, 6)):
        cv.px(x, y, C("stone", 3))
    for k in range(4):
        cv.px(3 + k, 7 + k, C("earth", 2))
    return S.outline(cv)


TOOLS = [("TILL", icon_till), ("WATER", icon_water), ("PIP SEED", icon_seeds), ("HARVEST", icon_harvest)]


def building_icons():
    return [S.conveyor(0, 1), S.junction(), S.drill(0), S.furnace(), S.fabricator(0), S.lab(), S.chest(), None]


# --- HUD pieces ------------------------------------------------------------------
def slot(cv, x, y, ic, on, dim=False, sw=18):
    fill = C("cream", 3) if on else (C("cream", 0) if dim else C("cream", 1))
    cv.rrect(x, y, sw, sw, fill, C("sun", 2) if on else INK, r=1)
    if on:
        cv.frame(x - 1, y - 1, sw + 2, sw + 2, INK)
    if ic is not None:
        if ic.w > 16:
            small = Canvas(16, 16); small.a = ic.a[::2, ::2].copy(); ic = small
        if ic.w == 16:
            ic = ic.crop(1, 1, 14, 14)
        if dim:
            ic = ic.crop(0, 0, ic.w, ic.h)
            ic.a[..., 3] = (ic.a[..., 3] * 0.45).astype(np.uint8)
        cv.blit(ic, x + (sw - ic.w) // 2, y + (sw - ic.h) // 2)


def tag(cv, x, y, text, fill=C("cream", 3), ink=INK):
    w = text_width(text)
    cv.rrect(x, y, w + 8, 10, fill, INK, r=1)
    cv.text(x + 4, y + 2, text, ink)
    return w + 8


def r2_badge(cv, x, y):
    w = text_width("R2") + 5
    cv.rrect(x, y, w, 10, C("ink", 1), INK, r=1)
    cv.text(x + 3, y + 2, "R2", C("sun", 3))
    return w


def hotbar_row(cv, icons, sel, y0, active=True, sw=18, n=8, held_label=None):
    total = n * (sw + 1) - 1
    x0 = (cv.w - total) // 2
    cv.blend_rect(x0 - 14, y0 - 2, total + 28, sw + 4, C("ink", 0), 0.6 if active else 0.4)
    for i in range(n):
        ic = icons[i] if i < len(icons) else None
        on = active and i == sel
        slot(cv, x0 + i * (sw + 1), y0 - (2 if on else 0), ic, on, dim=not active, sw=sw)
    if active:
        cv.text(x0 - 11, y0 + 5, "L", C("sun", 3), shadow=INK)
        cv.text(x0 + total + 5, y0 + 5, "R", C("sun", 3), shadow=INK)
    return x0, total


def farm(cv, tiles):
    """tiles: list of (tx, ty, kind) kind in tilled / wet / plant0..2 / ghost."""
    for (tx, ty, kind) in tiles:
        x, y = tx * T + OX, ty * T + OY
        if kind.startswith("plant"):
            cv.blit(soil(True, tx * 7 + ty), x, y)
            cv.blit(pip_plant(int(kind[-1])), x, y - 2)
        elif kind == "wet":
            cv.blit(soil(True, tx * 7 + ty), x, y)
        elif kind == "tilled":
            cv.blit(soil(False, tx * 7 + ty), x, y)
        elif kind == "ghost":
            g = soil(False, 1)
            g.a[..., 3] = 150
            cv.blit(g, x, y)


# Sprig hovers at tile (7, 7); the cursor is one tile down-right, at (8, 8)
FARM = ([(tx, 4, "plant2") for tx in range(3, 8)] + [(tx, 5, "plant1") for tx in range(3, 8)] +
        [(tx, 6, "plant0") for tx in range(3, 8)] + [(tx, 7, "wet") for tx in range(3, 7)] +
        [(tx, 8, "tilled") for tx in range(3, 8)])
GHOST = [(8, 8, "ghost"), (9, 8, "ghost")]


def scene_with_farm(base, ghost=False):
    cv = Canvas(base.w, base.h); cv.a = base.a.copy()
    farm(cv, FARM + (GHOST if ghost else []))
    # Sprig on top again (the farm was drawn over the frame)
    d = Image.open(os.path.join(ROOT, "assets", "sprites", "drone.png")).convert("RGBA")
    dc = Canvas(d.width // 2, d.height); dc.a = np.array(d)[:, : d.width // 2].copy()
    cv.blit(dc, 7 * T + OX - 1, 7 * T + OY - 6)
    return cv


# --- the three layouts -------------------------------------------------------------
def variant_flip(base, tools_active):
    """A: one hotbar that flips between BUILD and TOOLS with R2."""
    cv = scene_with_farm(base, ghost=tools_active)
    y0 = cv.h - 21
    tools = [f() for _, f in TOOLS]
    if tools_active:
        hotbar_row(cv, tools, 0, y0, n=8)
    else:
        hotbar_row(cv, building_icons(), 0, y0)
    # tabs above the bar
    tx = 26
    w = tag(cv, tx, y0 - 15, "BUILD", C("sun", 3) if not tools_active else C("cream", 0))
    bw = r2_badge(cv, tx + w + 2, y0 - 15)
    tag(cv, tx + w + bw + 4, y0 - 15, "TOOLS", C("leaf", 4) if tools_active else C("cream", 0))
    label = "TILL: HOLD A + FLY" if tools_active else "CONVEYOR X33"
    tag(cv, cv.w - text_width(label) - 14, y0 - 15, label)
    return cv


def variant_stacked(base):
    """B: both bars visible; R2 moves L1/R1 and A between them."""
    cv = scene_with_farm(base)
    tools = [f() for _, f in TOOLS]
    farm(cv, [(8, 8, "wet")])
    # tools row (small, above), active
    sw = 14
    n = 4
    total = n * (sw + 1) - 1
    x0 = (cv.w - total) // 2
    y1 = cv.h - 40
    cv.blend_rect(x0 - 14, y1 - 2, total + 28, sw + 4, C("ink", 0), 0.6)
    for i, ic in enumerate(tools):
        on = i == 1
        slot(cv, x0 + i * (sw + 1), y1 - (1 if on else 0), ic, on, sw=sw)
    cv.text(x0 - 11, y1 + 3, "L", C("sun", 3), shadow=INK)
    cv.text(x0 + total + 5, y1 + 3, "R", C("sun", 3), shadow=INK)
    r2_badge(cv, x0 - 34, y1 + 1)
    # building row (dimmed)
    hotbar_row(cv, building_icons(), 0, cv.h - 21, active=False)
    tag(cv, x0 + total + 18, y1 + 1, "WATER")
    return cv


def variant_side(base):
    """C: tools in a column on the left edge; R2 hops between column and bar."""
    cv = scene_with_farm(base)
    tools = [f() for _, f in TOOLS]
    farm(cv, [(8, 8, "plant0")])
    sw = 16
    x = 3
    y0 = 60
    cv.blend_rect(x - 2, y0 - 14, sw + 4, len(tools) * (sw + 1) + 15, C("ink", 0), 0.6)
    cv.text(x, y0 - 12, "R2", C("sun", 3), shadow=INK)
    for i, ic in enumerate(tools):
        on = i == 2
        slot(cv, x + (1 if on else 0), y0 + i * (sw + 1), ic, on, sw=sw)
    hotbar_row(cv, building_icons(), 0, cv.h - 21, active=False)
    tag(cv, 24, y0 + 2 * (sw + 1) + 3, "PIP SEED X12")
    return cv


def remove_card(base):
    """B removes the building under the cursor when your hand is empty and you're still."""
    cv = Canvas(base.w, base.h); cv.a = base.a.copy()
    hotbar_row(cv, building_icons(), -1, cv.h - 21)       # nothing in hand
    x, y = 8 * T + OX, 8 * T + OY                           # the cursor, down-right of Sprig
    cv.blit(S.chest(), x, y)
    tint = Canvas(T, T); tint.rect(0, 0, T, T, C("red", 2)); tint.a[..., 3] = 45
    cv.blit(tint, x, y)
    SC.cursor_brackets(cv, x, y, C("red", 2))
    tag(cv, x - 34, y + 20, "B: REMOVE CHEST", C("red", 2), WHITE)
    tag(cv, 4, cv.h - 36, "HAND EMPTY, STANDING STILL", C("cream", 1))
    return cv


def label_sheet(frames, labels, out_path, scale=2, pad=12):
    ims = [Image.fromarray(f.a, "RGBA").resize((f.w * scale, f.h * scale), Image.NEAREST) for f in frames]
    W = sum(im.width for im in ims) + pad * (len(ims) + 1)
    H = ims[0].height + pad * 2 + 34
    out = Image.new("RGBA", (W, H), (24, 32, 40, 255))
    x = pad
    for im, lab in zip(ims, labels):
        out.paste(im, (x, pad))
        lc = Canvas(text_width(lab) + 2, 9)
        lc.text(0, 0, lab, C("cream", 3))
        li = Image.fromarray(lc.a, "RGBA").resize((lc.w * 2, lc.h * 2), Image.NEAREST)
        out.alpha_composite(li, (x + (im.width - li.width) // 2, pad + im.height + 10))
        x += im.width + pad
    out.save(out_path)


def main():
    base = load_base(sys.argv[1])
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    a1, a2 = variant_flip(base, False), variant_flip(base, True)
    b, c, rm = variant_stacked(base), variant_side(base), remove_card(base)
    label_sheet([a1, a2], ["A: BUILD BAR", "A: R2 -> TOOL BAR"], os.path.join(out, "mockup_tools_A.png"))
    label_sheet([b, c], ["B: BOTH BARS, R2 SWAPS", "C: TOOL COLUMN"], os.path.join(out, "mockup_tools_BC.png"))
    label_sheet([rm], ["B REMOVES (EMPTY HAND, STILL)"], os.path.join(out, "mockup_remove.png"))
    # the farm art up close
    sheet = Canvas(6 * 20 + 4, 22)
    for i, cvx in enumerate([soil(False), soil(True), pip_plant(0), pip_plant(1), pip_plant(2)]):
        sheet.blit(cvx, 2 + i * 20, 3)
    for i, (_, f) in enumerate(TOOLS):
        pass
    Image.fromarray(sheet.a, "RGBA").resize((sheet.w * 6, sheet.h * 6), Image.NEAREST).save(os.path.join(out, "mockup_farm_tiles.png"))


if __name__ == "__main__":
    main()
