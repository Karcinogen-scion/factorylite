"""Start-up (title) screen and campaign level select with medals."""
import math
import numpy as np
from pix import Canvas, C, INK, WHITE, mix, darker, lighter, fbm, text_width, BAYER4
import sprites as S
import scene as SC
import ui as UI

MEDAL = {  # ramp, (dark, mid, light)
    "bronze": ("rust", (0, 1, 2)),
    "silver": ("stone", (1, 3, 4)),
    "gold": ("sun", (1, 3, 4)),
}


def medal(kind, earned=True):
    """11x13 medal: ribbon + disc. Unearned = hollow outline."""
    cv = Canvas(11, 13)
    if earned:
        for (x, c) in ((3, C("teal", 1)), (4, C("teal", 2)), (6, C("bloom", 1)), (7, C("bloom", 0))):
            cv.rect(x, 0, 1, 5, c)
        ramp, (d, m, l) = MEDAL[kind]
        cv.disc(5, 8, 4, INK)
        cv.disc(5, 8, 3, C(ramp, m))
        cv.px(4, 7, C(ramp, l)); cv.px(3, 8, C(ramp, l)); cv.px(4, 6, C(ramp, l))
        cv.px(6, 10, C(ramp, d)); cv.px(7, 9, C(ramp, d))
        cv.px(5, 8, C(ramp, l))
    else:
        cv.rect(3, 1, 1, 4, C("ink", 2)); cv.rect(7, 1, 1, 4, C("ink", 2))
        cv.ring(5, 8, 4, C("ink", 2))
    return cv


def planet(v, cx, cy, R, heal_x):
    """Planet disc; land west of heal_x (in -1..1 of R) is healed, east is Blight."""
    land = fbm(v.w, v.h, 21, (34, 17, 9))
    bl = fbm(v.w, v.h, 77, (50, 25))
    for y in range(cy - R - 1, cy + R + 2):
        for x in range(cx - R - 1, cx + R + 2):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d > R:
                continue
            light = (-dx * 0.6 - dy * 0.5) / R
            b = BAYER4[y % 4, x % 4] - 0.5
            is_land = land[y, x] > 0.47
            blighted = (dx / R) - heal_x + (bl[y, x] - 0.5) * 0.9 > 0
            if is_land:
                c = C("leaf", 2) if land[y, x] > 0.56 else C("leaf", 3)
                if land[y, x] > 0.64:
                    c = C("earth", 3)
                if blighted:
                    c = C("blight", 2) if land[y, x] < 0.58 else C("blight", 1)
            else:
                c = C("water", 2) if land[y, x] > 0.40 else C("water", 1)
                if blighted:
                    c = mix(c, C("blight", 1), 0.5)
            if light + b * 0.25 < -0.35:
                c = darker(c)
            if light + b * 0.25 < -0.7:
                c = darker(c)
            if light + b * 0.2 > 0.55:
                c = lighter(c)
            if d > R - 1.5:
                c = mix(c, C("teal", 3), 0.5)
            v.px(x, y, c)
    v.ring(cx, cy, R + 2, C("teal", 1), 1)


def dotted(v, a, b, c):
    (x0, y0), (x1, y1) = a, b
    n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 3))
    for k in range(n):
        if k % 2 == 0:
            t = k / n
            px, py = int(x0 + (x1 - x0) * t), int(y0 + (y1 - y0) * t)
            v.rect(px, py, 3, 3, INK)
            v.rect(px, py, 2, 2, c)


def tiny_tree(v, x, y):
    v.rect(x - 1, y - 1, 2, 5, C("earth", 1))
    v.disc(x, y - 4, 4, INK)
    v.disc(x, y - 4, 3, C("leaf", 2)); v.disc(x - 1, y - 5, 1, C("leaf", 4))


# Campaign state for the mockup: best medal per level (None = unplayed)
LEVELS = [
    ("1", "FIRST LIGHT", "gold"), ("2", "COPPER CREEK", "silver"), ("3", "SUNPETAL VALE", "bronze"),
    ("4", "MISTY FEN", "bronze"), ("5", "THE RUST FIELDS", None), ("6", "HOLLOW MESA", "locked"),
    ("7", "THE FIRST TREE", "locked"),
]
NODES = [(72, 60), (86, 88), (70, 110), (102, 118), (124, 92), (150, 108), (156, 68)]
SEL = 4


def level_select():
    v = Canvas(240, 240, C("night", 0))
    UI.starfield(v, 3)
    cx, cy, R = 116, 84, 62
    planet(v, cx, cy, R, heal_x=0.05)
    for i in range(len(NODES) - 1):
        col = C("cream", 3) if LEVELS[i + 1][2] != "locked" else C("stone", 1)
        dotted(v, NODES[i], NODES[i + 1], col)
    for i, ((x, y), (num, name, best)) in enumerate(zip(NODES, LEVELS)):
        locked = best == "locked"
        if best in MEDAL:
            ramp, (d, m, l) = MEDAL[best]
            v.disc(x, y, 8, INK)
            v.disc(x, y, 7, C(ramp, m))
            v.px(x - 4, y - 5, C(ramp, l)); v.px(x - 5, y - 4, C(ramp, l))
        fill = C("stone", 2) if locked else C("leaf", 3) if best in MEDAL else C("cream", 2)
        v.disc(x, y, 5, INK)
        v.disc(x, y, 4, fill)
        if num == "7":
            tiny_tree(v, x, y + 2) if not locked else None
        if locked and num == "7":   # finale: a withered World Tree silhouette
            v.rect(x, y - 1, 1, 4, C("blight", 1))
            v.disc(x, y - 2, 2, C("blight", 1)); v.px(x - 1, y - 3, C("blight", 3))
        elif locked:
            v.rect(x - 2, y - 1, 5, 4, C("stone", 0)); v.rect(x - 1, y - 3, 3, 2, C("stone", 0))
            v.px(x, y - 2, C("stone", 2))
        else:
            SC.mini_text(v, x - 1, y - 2, num, INK, shadow=lighter(fill))
        if i == SEL:
            SC.cursor_brackets(v, x - 9, y - 9, WHITE, size=18)
    # the final World Tree glows inside the Blight
    tx, ty = NODES[6]
    v.ring(tx, ty, 11, C("blight", 4), 1)

    # header: medal totals
    v.blend_rect(0, 0, 240, 15, C("ink", 0), 0.75)
    v.text(4, 4, "CAMPAIGN", C("leaf", 4), shadow=INK)
    x = 124
    for kind, n in (("bronze", "4/7"), ("silver", "2/7"), ("gold", "1/7")):
        v.blit(medal(kind), x, 1)
        x = SC.mini_text(v, x + 13, 5, n, WHITE) + 7

    # info window
    wy = 150
    UI.window(v, 6, wy, 228, 86, "LEVEL 5")
    v.text(12, wy + 6, "THE RUST FIELDS", INK)
    v.text(12, wy + 16, "GOAL: HEAL THE OLD ORCHARD", C("leaf", 1))
    # difficulty cards
    cards = [("bronze", "BRONZE", ["PEACEFUL"], False),
             ("silver", "SILVER", ["CREEPING"], False),
             ("gold", "GOLD", ["CREEPING +", "NIGHT WAVES"], False)]
    sel = 0
    for i, (kind, title, lines, earned) in enumerate(cards):
        x0, y0 = 11 + i * 74, wy + 27
        on = i == sel
        v.rrect(x0, y0, 70, 37, C("leaf", 4) if on else C("cream", 2), INK, r=2)
        ramp, (d, m, l) = MEDAL[kind]
        v.blit(medal(kind, earned or on), x0 + 3, y0 + 3)
        v.text(x0 + 16, y0 + 5, title, C(ramp, d) if kind != "silver" else C("ink", 2))
        for j, ln in enumerate(lines):
            v.text(x0 + 4, y0 + 17 + j * 9, ln, INK if on else C("ink", 2))
        if on:
            SC.cursor_brackets(v, x0 + 1, y0 + 1, C("sun", 2), size=68) if False else None
            v.frame(x0 - 1, y0 - 1, 72, 39, C("sun", 2))
    # seed + start
    by = wy + 69
    v.text(12, by + 3, "SEED: RANDOM", C("ink", 2))
    v.rrect(88, by, 52, 13, C("cream", 1), INK, r=2)
    v.text(92, by + 3, "Y SEED", INK)
    v.rrect(160, by, 66, 13, C("sun", 2), INK, r=2)
    v.text(166, by + 3, "A START", INK)
    return v


def startup_screen(world, name="FACTORYLITE"):
    v = SC.viewport(world, 240, 240, cam=(19, 17))
    # dawn: cool top fading to warm, world slightly dimmed
    for y in range(240):
        t = y / 239
        c = mix(C("night", 1), C("sun", 2), t * 0.6)
        v.blend_rect(0, y, 240, 1, c, 0.45 - t * 0.2)
    lg = UI.big_text(name, 3, C("leaf", 5), C("leaf", 3), outline2=C("leaf", 0))
    x = (240 - lg.w) // 2
    v.blend_rect(0, 30, 240, lg.h + 32, C("ink", 0), 0.6)
    v.blit(lg, x, 38)
    v.blit(UI.leaf_glyph(), x - 9, 34)
    v.blit(UI.leaf_glyph(True), x + lg.w + 1, 34)
    tag = "GROW THE FACTORY, HEAL THE WORLD"
    v.text((240 - text_width(tag)) // 2, 38 + lg.h + 6, tag, C("cream", 3), shadow=INK)
    SC.drone(v, 120, 110, 0)
    # menu window
    UI.window(v, 28, 138, 184, 68)
    opts = [("CONTINUE", "LEVEL 5 - SILVER - NIGHT 2"), ("CAMPAIGN", None),
            ("SANDBOX", None), ("SETTINGS", None)]
    y = 144
    for i, (o, sub) in enumerate(opts):
        h = 21 if sub else 11
        if i == 0:
            v.rrect(32, y - 2, 176, h, C("leaf", 4), C("leaf", 2), r=1)
            v.text(36, y, ">", C("leaf", 1))
        v.text(44, y, o, INK)
        if sub:
            v.blit(medal("silver"), 44 + text_width(o) + 4, y - 4)
            v.text(44, y + 9, sub, C("leaf", 1))
        y += h + 2
    v.text(4, 230, "NAME TBD", C("cream", 2), shadow=INK)
    v.text(236 - text_width("V0.1"), 230, "V0.1", C("cream", 2), shadow=INK)
    return v


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    world = SC.render_world(0)
    SC.device_frame(startup_screen(world), 3, label="START-UP SCREEN").save(f"{out}/mockup_startup.png")
    SC.device_frame(level_select(), 3, label="CAMPAIGN LEVEL SELECT").save(f"{out}/mockup_level_select.png")
