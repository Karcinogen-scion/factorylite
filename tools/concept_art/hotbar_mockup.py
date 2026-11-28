"""Mock-ups for managing the hotbar (playtest #2, item 8): three alternatives.

  1. PICK A SLOT  the hotbar stays visible under the X menu; A on a kit lifts it,
                  LEFT/RIGHT picks a slot, A drops it there
  2. AUTO-FILL    the hotbar fills itself: kits you craft or pick up go to the
                  front; buildings you have no kits for drop off the end
  3. HOTBAR TAB   a fourth X-menu tab just for arranging both bars

Draws over real in-game frames (720 x 720 screenshots, FL_FRESH=1 FL_DEMO=1):

  python3 tools/concept_art/hotbar_mockup.py <craft.png> <world.png> <world_nohud.png> <out_dir>
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pix import Canvas, C, INK, WHITE, text_width  # noqa: E402
import sprites as S  # noqa: E402
import tools_mockup as TM  # noqa: E402

W = 240


def load(path):
    im = Image.open(path).convert("RGBA")
    im = im.resize((im.width // 3, im.height // 3), Image.NEAREST)
    cv = Canvas(im.width, im.height)
    cv.a = np.array(im)
    return cv


def copy(cv):
    out = Canvas(cv.w, cv.h)
    out.a = cv.a.copy()
    return out


ICONS = {
    "conveyor": lambda: S.conveyor(0, 1), "drill": lambda: S.drill(0, True), "furnace": S.furnace,
    "greenhouse": S.seed_greenhouse, "library": S.lab, "fabricator": lambda: S.fabricator(0),
    "junction": S.junction, "chest": S.chest, "lamp": S.lamp, "pump": lambda: S.water_pump(0),
}
DEFAULT_BAR = ["conveyor", "drill", "furnace", "greenhouse", "library", "fabricator", "junction", "chest"]


def icons(names):
    return [ICONS[n]() if n else None for n in names]


def bar(cv, names, sel, y0, active=True, sw=16, lift=None, counts=None, mark=None):
    """A hotbar row like the game's. `lift`: an icon floating above slot `sel`."""
    n = 8
    total = n * (sw + 1) - 1
    x0 = (cv.w - total) // 2
    cv.blend_rect(x0 - 14, y0 - 2, total + 28, sw + 4, C("ink", 0), 0.75 if active else 0.5)
    ics = icons(names)
    for i in range(n):
        on = i == sel
        TM.slot(cv, x0 + i * (sw + 1), y0 - (2 if on else 0), ics[i] if i < len(ics) else None, on,
                dim=not active, sw=sw)
        if counts and i < len(counts) and counts[i] is not None:
            s = "x%d" % counts[i]
            cv.text(x0 + i * (sw + 1) + sw - text_width(s), y0 + sw - 6, s, WHITE, shadow=INK)
    if mark is not None:                       # a little "NEW" flag over a slot
        mx = x0 + mark * (sw + 1) - 2
        TM.tag(cv, mx - 2, y0 - 14, "NEW", C("leaf", 4))
    if active:
        cv.text(x0 - 11, y0 + 4, "L", C("sun", 3), shadow=INK)
        cv.text(x0 + total + 5, y0 + 4, "R", C("sun", 3), shadow=INK)
    if lift is not None:                       # the lifted kit hovers in the chosen slot
        lx = x0 + sel * (sw + 1)
        cv.frame(lx - 2, y0 - 4, sw + 4, sw + 4, C("sun", 3))
        for k in range(3):                     # a little arrow pointing into it
            cv.rect(lx + sw // 2 - k, y0 - 9 + k, 1 + 2 * k, 1, C("sun", 3))
    return x0, total


def cover_hint(cv, text, color=None):
    """Replace the Crafting tab's hint line (bottom of the info panel)."""
    y = 203
    bg = tuple(int(v) for v in cv.a[y - 1, 120][:3])
    cv.rect(26, y, 178, 10, bg + (255,))
    cv.text(29, y + 1, text, color or C("leaf", 1))


def toast(cv, text, y=52):
    w = text_width(text)
    x = (cv.w - w) // 2
    cv.rect(x - 5, y - 3, w + 10, 13, INK)
    cv.rect(x - 4, y - 2, w + 8, 11, C("leaf", 2))
    cv.text(x, y, text, WHITE, shadow=INK)


def dim_menu(cv, t=0.45):
    cv.blend_rect(17, 19, 206, 202, C("ink", 0), t)


def card_box(cv, x, y, c):
    """Highlight a crafting card (26 x 26 at x, y)."""
    cv.frame(x - 1, y - 1, 28, 28, c)
    cv.frame(x - 2, y - 2, 30, 30, INK)


# The Fabricator card in the captured Crafting frame (Production row, 3rd card)
FAB_CARD = (89, 94)


# --- 1. pick a slot ----------------------------------------------------------------
def pick_slot(craft):
    a = copy(craft)
    bar(a, DEFAULT_BAR, -1, 222, active=False)
    cover_hint(a, "A: PUT ON HOTBAR   Y: CRAFT")

    b = copy(craft)
    dim_menu(b, 0.2)
    card_box(b, *FAB_CARD, C("sun", 3))
    lifted = list(DEFAULT_BAR)
    lifted[3] = "fabricator"
    bar(b, lifted, 3, 222, active=True, lift="fabricator")
    cover_hint(b, "LEFT/RIGHT: SLOT  A: DROP  B: BACK", C("sun", 0))

    c = copy(craft)
    names = list(DEFAULT_BAR)
    names[3] = "fabricator"
    bar(c, names, 3, 222, active=False)
    cover_hint(c, "A: PUT ON HOTBAR   Y: CRAFT")
    toast(c, "FABRICATOR ON SLOT 4", 150)
    return [a, b, c], ["1  A ON A KIT", "LEFT/RIGHT PICKS A SLOT", "A DROPS IT THERE"]


# --- 2. auto-fill --------------------------------------------------------------------
def auto_fill(craft, world):
    world = WORLD_NOHUD
    a = copy(craft)
    card_box(a, *FAB_CARD, C("leaf", 3))
    bar(a, ["fabricator", "conveyor", "drill", "junction", None, None, None, None], 0, 222, active=False)
    cover_hint(a, "Y: CRAFT  (IT JOINS THE HOTBAR)")
    toast(a, "FABRICATOR KIT: ADDED TO THE HOTBAR", 150)

    b = copy(world)
    # the real bar is replaced by an automatic one: only kits you have, newest first
    names = ["fabricator", "conveyor", "drill", "junction", None, None, None, None]
    bar(b, names, 0, b.h - 21, sw=18, mark=0)
    TM.tag(b, 4, b.h - 46, "ONLY WHAT YOU HAVE KITS FOR", C("cream", 1))
    TM.tag(b, 4, b.h - 34, "NEWEST FIRST, EMPTY ONES DROP OFF", C("cream", 1))
    return [a, b], ["2  CRAFT A KIT (Y)", "THE BAR SORTS ITSELF"]


# --- 3. hotbar tab ----------------------------------------------------------------------
def tab_bar(cv, x0, y0, w, tabs, on):
    cv.rect(x0, y0, w, 16, C("ink", 1))
    cv.rect(x0, y0 + 15, w, 1, C("sun", 1))
    cv.text(x0 + 3, y0 + 5, "L", C("sun", 3), shadow=INK)
    cv.text(x0 + w - 8, y0 + 5, "R", C("sun", 3), shadow=INK)
    total = sum(text_width(t) + 12 for t in tabs)
    tx = x0 + (w - total) // 2
    for i, t in enumerate(tabs):
        tw = text_width(t) + 10
        cv.rect(tx, y0 + 2, tw, 13, INK)
        cv.rect(tx + 1, y0 + 3, tw - 2, 11, C("sun", 3) if i == on else C("cream", 0))
        cv.text(tx + 5, y0 + 5, t, INK)
        tx += tw + 2


def hotbar_tab(world, picked=False):
    cv = copy(WORLD_NOHUD)
    cv.blend_rect(0, 0, 240, 240, C("ink", 0), 0.5)
    x0, y0, w, h = 19, 19, 202, 202
    cv.rect(x0 - 1, y0 - 1, w + 2, h + 2, INK)
    cv.blend_rect(x0, y0, w, h, C("ink", 0), 0.4)
    tab_bar(cv, x0, y0, w, ["ITEMS", "CRAFT", "HOTBAR", "RESEARCH"], 2)
    # window
    wx, wy, ww, wh = x0 + 6, y0 + 24, w - 12, h - 30
    cv.rrect(wx, wy, ww, wh, C("cream", 3), INK, r=1)
    cv.text(wx + 5, wy + 5, "BUILD BAR", C("leaf", 1))
    sw = 18
    bx = wx + (ww - (8 * (sw + 1) - 1)) // 2
    build = list(DEFAULT_BAR)
    if picked:
        build[3] = "lamp"
    bics = icons(build)
    for i in range(8):
        on = picked and i == 3
        TM.slot(cv, bx + i * (sw + 1), wy + 15 - (2 if on else 0), bics[i], on, sw=sw)
    if picked:
        cv.text(bx + 3 * (sw + 1) + 3, wy + 15 + sw + 2, "^", C("sun", 0))
    cv.text(wx + 5, wy + 41, "TOOL BAR", C("leaf", 1))
    tools = [f() for _, f in TM.TOOLS[:3]]
    for i in range(8):
        TM.slot(cv, bx + i * (sw + 1), wy + 51, tools[i] if i < 3 else None, False, sw=sw)
    # every kit you can build
    cv.rect(wx + 4, wy + 76, ww - 8, 1, C("cream", 1))
    cv.text(wx + 5, wy + 80, "ALL BUILDINGS", C("leaf", 1))
    allb = ["conveyor", "junction", "chest", "lamp", "drill", "furnace", "fabricator", "library",
            "greenhouse", "pump"]
    gics = icons(allb)
    for i, ic in enumerate(gics):
        gx = wx + 6 + (i % 8) * (sw + 4)
        gy = wy + 90 + (i // 8) * (sw + 4)
        sel = (i == 3)
        TM.slot(cv, gx, gy, ic, sel and not picked, sw=sw, dim=picked and not sel)
    if picked:
        cv.text(wx + 6, wy + wh - 22, "LAMP PICKED UP", C("sun", 0))
        cv.text(wx + 6, wy + wh - 11, "A: DROP  Y: SWAP  B: CLEAR SLOT", C("leaf", 1))
    else:
        cv.text(wx + 6, wy + wh - 22, "LAMP  X3", INK)
        cv.text(wx + 6, wy + wh - 11, "A: PICK UP  UP/DOWN: ROWS", C("leaf", 1))
    return cv


def hotbar_tab_frames(world):
    return [hotbar_tab(world, False), hotbar_tab(world, True)], ["3  A NEW HOTBAR TAB", "UP TO THE BAR, A DROPS"]


def sheet(frames, labels, title, out_path, scale=2, pad=12):
    ims = [Image.fromarray(f.a, "RGBA").resize((f.w * scale, f.h * scale), Image.NEAREST) for f in frames]
    Wd = sum(im.width for im in ims) + pad * (len(ims) + 1)
    H = ims[0].height + pad * 2 + 34 + 26
    out = Image.new("RGBA", (Wd, H), (24, 32, 40, 255))
    tc = Canvas(text_width(title) + 2, 9)
    tc.text(0, 0, title, C("sun", 3))
    ti = Image.fromarray(tc.a, "RGBA").resize((tc.w * 2, tc.h * 2), Image.NEAREST)
    out.alpha_composite(ti, (pad, 8))
    x = pad
    for im, lab in zip(ims, labels):
        out.paste(im, (x, pad + 26))
        lc = Canvas(text_width(lab) + 2, 9)
        lc.text(0, 0, lab, C("cream", 3))
        li = Image.fromarray(lc.a, "RGBA").resize((lc.w * 2, lc.h * 2), Image.NEAREST)
        out.alpha_composite(li, (x + (im.width - li.width) // 2, pad + 26 + im.height + 10))
        x += im.width + pad
    out.save(out_path)


def main():
    global WORLD_NOHUD
    craft, world, out = load(sys.argv[1]), load(sys.argv[2]), sys.argv[4]
    WORLD_NOHUD = load(sys.argv[3])
    os.makedirs(out, exist_ok=True)
    f, l = pick_slot(craft)
    sheet(f, l, "OPTION 1: PICK A SLOT (THE HOTBAR STAYS UNDER THE MENU)", os.path.join(out, "mockup_hotbar_1_pick.png"))
    f, l = auto_fill(craft, world)
    sheet(f, l, "OPTION 2: AUTO-FILL (NOTHING TO MANAGE)", os.path.join(out, "mockup_hotbar_2_auto.png"))
    f, l = hotbar_tab_frames(world)
    sheet(f, l, "OPTION 3: HOTBAR TAB", os.path.join(out, "mockup_hotbar_3_tab.png"))


if __name__ == "__main__":
    main()
