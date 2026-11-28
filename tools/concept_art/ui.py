"""Menu / meta-screen mockups and logo sketches."""
import math
import numpy as np
from pix import Canvas, C, CH, INK, WHITE, mix, darker, lighter, fbm, text_width, BAYER4
import sprites as S
import scene as SC

PANEL_BG = C("cream", 3)
PANEL_EDGE = C("leaf", 1)


def window(cv, x, y, w, h, title=None):
    """Solarpunk window: cream paper, ink line, green outer frame, gold corners."""
    cv.rrect(x - 2, y - 2, w + 4, h + 4, PANEL_EDGE, INK, r=2)
    cv.rrect(x, y, w, h, PANEL_BG, INK, r=2)
    cv.rect(x + 2, y + 1, w - 4, 1, WHITE)
    for (cx, cy) in ((x - 2, y - 2), (x + w - 2, y - 2), (x - 2, y + h - 2), (x + w - 2, y + h - 2)):
        cv.rect(cx, cy, 4, 4, C("sun", 2)); cv.px(cx, cy, INK); cv.px(cx + 1, cy + 1, C("sun", 4))
    if title:
        tw = text_width(title)
        cv.rrect(x + 8, y - 6, tw + 10, 11, C("leaf", 2), INK, r=1)
        cv.text(x + 13, y - 4, title, WHITE, shadow=INK)


def half(spr):
    out = Canvas(spr.w // 2, spr.h // 2)
    out.a = spr.a[::2, ::2].copy()
    return out


def silhouette(spr):
    out = Canvas(spr.w, spr.h)
    out.a = spr.a.copy()
    m = out.a[:, :, 3] > 0
    out.a[m, :3] = C("cream", 0)
    return out


def tab_icon(kind):
    cv = Canvas(12, 12)
    if kind == "belt":
        cv.blit(half(S.conveyor(0, 1).rot(0)).crop(0, 0, 8, 8) if False else S.conveyor(0, 1).crop(2, 2, 12, 12), 0, 0)
    elif kind == "prod":
        cv.blit(half(S.drill(1)).crop(2, 2, 12, 12), 0, 0)
    elif kind == "power":
        cv.rrect(0, 0, 12, 12, C("ink", 1), INK, r=1)
        SC.bolt(cv, 3, 3, C("sun", 3)); SC.bolt(cv, 4, 3, C("sun", 2))
    elif kind == "fluid":
        cv.blit(S.icon("drop", "water", (1, 2, 3)), 2, 2)
    elif kind == "defense":
        cv.blit(half(S.turret(-0.7)).crop(2, 2, 12, 12), 0, 0)
    elif kind == "rail":
        cv.blit(S.rail_h().crop(2, 2, 12, 12), 0, 0)
    elif kind == "nature":
        cv.blit(S.icon("leaf", "leaf", (1, 2, 3)), 2, 2)
    return cv


def build_menu(world):
    v = SC.viewport(world, 240, 240)
    v.blend_rect(0, 0, 240, 240, C("ink", 0), 0.55)
    SC.hud_top(v)
    window(v, 8, 26, 224, 206, "BUILD")
    # category tabs
    tabs = ["belt", "prod", "power", "fluid", "defense", "rail", "nature"]
    sel_tab = 1
    tx0 = 14
    for i, t in enumerate(tabs):
        x = tx0 + i * 20
        y = 32 if i == sel_tab else 34
        v.rrect(x, y, 18, 18, C("sun", 3) if i == sel_tab else C("cream", 1), INK, r=1)
        v.blit(tab_icon(t), x + 3, y + 3)
    v.text(14 + 7 * 20 + 6, 36, "L", C("leaf", 1)); v.text(14 + 7 * 20 + 14, 36, "R", C("leaf", 1))
    v.text(14, 55, "PRODUCTION", C("leaf", 1))
    v.rect(14, 63, 212, 1, C("cream", 1))
    # grid
    items = [("BURNER DRILL", S.drill(0, burner=True), True), ("DRILL", S.drill(0), True),
             ("FURNACE", S.furnace(), True), ("FABRICATOR", S.fabricator(), True),
             ("GREENHOUSE", S.greenhouse(), True), ("SEED LIBRARY", S.lab(), True),
             ("KILN", S.furnace(1), False), ("PRESS", S.fabricator(1), False),
             ("SUN DRILL", S.drill(3), False), ("REFINERY", S.greenhouse(), False)]
    sel = 1
    for i, (name, spr, unlocked) in enumerate(items):
        col, row = i % 5, i // 5
        x, y = 14 + col * 43, 68 + row * 40
        v.rrect(x, y, 40, 37, C("cream", 2) if i != sel else C("leaf", 4), INK, r=2)
        sm = half(spr) if spr.w >= 48 else spr
        icon = sm if unlocked else silhouette(sm)
        v.blit(icon, x + 20 - icon.w // 2, y + 18 - icon.h // 2)
        if not unlocked:
            v.rrect(x + 26, y + 3, 9, 9, C("stone", 2), INK, r=1)
            v.rect(x + 29, y + 5, 3, 2, C("stone", 0)); v.rect(x + 28, y + 7, 5, 3, C("sun", 2))
        if i == sel:
            SC.cursor_brackets(v, x + 1, y + 1, C("sun", 2), size=38)
    # info panel
    y = 152
    v.rrect(14, y, 212, 58, C("cream", 2), C("cream", 0), r=2)
    v.text(19, y + 5, "DRILL", INK)
    v.text(19 + text_width("DRILL") + 6, y + 5, "2X2", C("cream", 0))
    v.text(19, y + 16, "MINES ORE UNDER IT.", C("ink", 2))
    v.text(19, y + 25, "CLEAN: NO SMOG.", C("leaf", 1))
    # cost
    cx = 19
    for item, n, ok in (("iron plate", "12", True), ("gear", "6", True), ("circuit", "3", False)):
        kind, ramp, idx = S.ITEMS[item]
        v.blit(S.icon(kind, ramp, idx), cx, y + 37)
        cx = SC.mini_text(v, cx + 10, y + 39, n, C("leaf", 1) if ok else C("red", 1), shadow=C("cream", 1)) + 6
    SC.bolt(v, 150, y + 38, C("sun", 1))
    v.text(158, y + 38, "90 KW", C("sun", 1))
    # needs circuit -> warn
    v.text(19, y + 48, "NEED 3 CIRCUIT", C("red", 1))
    # button hints
    v.rrect(132, 216, 96, 11, C("ink", 1), INK, r=1)
    v.text(136, 218, "A PICK  B BACK", C("cream", 3))
    return v


def starfield(cv, seed=1):
    rng = np.random.default_rng(seed)
    for _ in range(140):
        x, y = rng.integers(0, cv.w), rng.integers(0, cv.h)
        c = [C("night", 2), C("stone", 2), WHITE, C("sun", 3)][rng.integers(0, 4)]
        cv.px(x, y, c)
        if c == WHITE and rng.random() < 0.3:
            cv.px(x + 1, y, C("night", 2)); cv.px(x - 1, y, C("night", 2))
            cv.px(x, y + 1, C("night", 2)); cv.px(x, y - 1, C("night", 2))


def planet_map():
    v = Canvas(240, 240, C("night", 0))
    starfield(v)
    cx, cy, R = 120, 108, 78
    land = fbm(240, 240, 21, (40, 20, 10))
    blight = fbm(240, 240, 77, (60, 30))
    for y in range(cy - R - 1, cy + R + 2):
        for x in range(cx - R - 1, cx + R + 2):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d > R:
                continue
            light = (-dx * 0.6 - dy * 0.5) / R  # lit from upper-left
            b = BAYER4[y % 4, x % 4] - 0.5
            is_land = land[y, x] > 0.47
            blighted = (dx / R) * 0.9 + (blight[y, x] - 0.5) * 1.2 > 0.05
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
    # sectors
    nodes = [(84, 80, "healed"), (98, 112, "healed"), (72, 128, "healed"), (126, 92, "current"),
             (118, 136, "open"), (150, 116, "blight"), (160, 78, "blight"), (142, 156, "locked"),
             (176, 140, "locked"), (104, 62, "open")]
    links = [(0, 1), (1, 2), (1, 3), (0, 9), (3, 5), (3, 4), (4, 7), (5, 6), (5, 8), (9, 3)]
    for a, b in links:
        (x0, y0, _), (x1, y1, _) = nodes[a], nodes[b]
        n = int(math.hypot(x1 - x0, y1 - y0) / 3)
        for k in range(n):
            if k % 2 == 0:
                t = k / n
                v.px(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, C("cream", 3))
    for i, (x, y, st) in enumerate(nodes):
        col = {"healed": C("leaf", 3), "current": C("sun", 3), "open": C("cream", 2),
               "blight": C("blight", 4), "locked": C("stone", 2)}[st]
        v.disc(x, y, 5, INK); v.disc(x, y, 4, col); v.px(x - 1, y - 2, WHITE)
        if st == "healed":
            v.px(x, y, C("leaf", 1)); v.px(x + 1, y - 1, C("leaf", 1))
        if st == "current":
            SC.cursor_brackets(v, x - 7, y - 7, WHITE, size=14)
        if st == "locked":
            v.rect(x - 1, y - 1, 3, 3, C("stone", 0))
    # header
    v.blend_rect(0, 0, 240, 14, C("ink", 0), 0.7)
    v.text(4, 4, "WORLD HEALED", C("leaf", 4), shadow=INK)
    bx = 4 + text_width("WORLD HEALED") + 6
    v.rrect(bx, 4, 100, 7, C("ink", 1), INK, r=1)
    v.rect(bx + 1, 5, 23, 5, C("leaf", 3)); v.rect(bx + 1, 5, 23, 1, C("leaf", 5))
    SC.mini_text(v, bx + 104, 5, "23%", WHITE)
    # info window
    SC_w = 224
    window(v, 8, 196 - 4, SC_w, 42, "SECTOR 4")
    v.text(14, 198, "SUNPETAL VALE", INK)
    v.text(14, 208, "THREAT: WAVES (12)", C("blight", 2))
    v.text(14, 218, "GOAL: HEAL 80% OF LAND", C("leaf", 1))
    x = 160
    for item in ("iron ore", "copper ore", "sunstone"):
        kind, ramp, idx = S.ITEMS[item]
        v.rrect(x, 198, 12, 12, C("cream", 2), INK, r=1)
        v.blit(S.icon(kind, ramp, idx), x + 2, 200)
        x += 15
    v.rrect(170, 213, 56, 14, C("sun", 2), INK, r=2)
    v.text(176, 217, "A LAND", INK)
    return v


# ---------------------------------------------------------------------------
# Logos
# ---------------------------------------------------------------------------
def big_text(s, scale=2, top=None, bot=None, outline1=INK, outline2=None):
    top = top or C("sun", 4)
    bot = bot or C("sun", 2)
    w = text_width(s) + 2
    m = Canvas(w, 8)
    m.text(0, 0, s, WHITE)
    mask = m.a[:, :, 3] > 0
    mask = np.repeat(np.repeat(mask, scale, 0), scale, 1)
    h, w2 = mask.shape
    cv = Canvas(w2, h)
    for y in range(h):
        t = y / max(1, h - 1)
        c = top if t < 0.45 else mix(top, bot, 0.5) if t < 0.6 else bot
        cv.a[y, mask[y], :3] = c
        cv.a[y, mask[y], 3] = 255
    # shine pixels on the top rows
    out = S.outline(cv, outline1)
    if outline2:
        out = S.outline(out, outline2)
    # drop shadow
    sh = Canvas(out.w + 2, out.h + 2)
    m2 = out.a[:, :, 3] > 0
    sh.a[2:, 2:][m2, :3] = INK
    sh.a[2:, 2:][m2, 3] = 255
    sh.blit(out, 0, 0)
    return sh


def leaf_glyph(flip=False):
    rows = ["....hh", "..hHHg", ".hHhgg", "hHhgg.", "hhgg..", ".gg...", "g....."]
    spr = S.outline(S.sprite(rows))
    if flip:
        spr.a = spr.a[:, ::-1].copy()
    return spr


NAMES = [
    ("BLOOMWORKS", "GROW THE FACTORY, HEAL THE WORLD", ("leaf", 5), ("leaf", 3)),
    ("SPROUT & SPROCKET", "A TINY DRONE'S GREEN REVOLUTION", ("sun", 4), ("sun", 2)),
    ("SUNFORGE", "INDUSTRY, POWERED BY THE SUN", ("sun", 4), ("copper", 2)),
    ("VERDANT ENGINE", "BUILD IT GREEN, KEEP IT RUNNING", ("teal", 3), ("teal", 2)),
    ("MOSSWORKS", "SLOW-GROWN, FAST-RUNNING", ("leaf", 4), ("leaf", 2)),
    ("PETAL & PISTON", "FLOWERS ON EVERY FACTORY", ("bloom", 2), ("bloom", 1)),
    ("ROOTWORK", "DIG DEEP. GROW BACK.", ("earth", 4), ("earth", 3)),
    ("CANOPY", "A FACTORY UNDER THE LEAVES", ("leaf", 5), ("teal", 2)),
    ("GREENLINE", "EVERY BELT A LIFELINE", ("leaf", 4), ("teal", 2)),
    ("SEEDLING INC.", "WE PLANT INDUSTRY", ("cream", 3), ("sun", 2)),
    ("FACTORYLITE", "THE CURRENT WORKING TITLE", ("stone", 4), ("stone", 2)),
]


def logo_sheet():
    rows = []
    for name, tag, top, bot in NAMES:
        lg = big_text(name, 2, C(*top), C(*bot))
        rows.append((lg, tag))
    Wd = 300
    Hd = sum(r[0].h + 16 for r in rows) + 20
    cv = Canvas(Wd, Hd, C("ink", 1))
    cv.text(6, 5, "NAME IDEAS (PICK ONE, OR MIX)", C("sun", 3))
    y = 20
    for i, (lg, tag) in enumerate(rows):
        x = (Wd - lg.w) // 2
        cv.blit(leaf_glyph(), x - 10, y + 1)
        cv.blit(leaf_glyph(True), x + lg.w + 2, y + 1)
        cv.blit(lg, x, y)
        tw = text_width(tag)
        cv.text((Wd - tw) // 2, y + lg.h + 2, tag, C("cream", 1))
        y += lg.h + 16
    return cv


def title_screen(world, name="BLOOMWORKS"):
    v = SC.viewport(world, 240, 240, cam=(19, 17))
    v.blend_rect(0, 0, 240, 240, C("night", 1), 0.35)
    lg = big_text(name, 3, C("leaf", 5), C("leaf", 3), outline2=C("leaf", 0))
    x = (240 - lg.w) // 2
    v.blend_rect(0, 46, 240, lg.h + 30, C("ink", 0), 0.55)
    v.blit(lg, x, 56)
    v.blit(leaf_glyph(), x - 9, 52)
    v.blit(leaf_glyph(True), x + lg.w + 1, 52)
    tag = "GROW THE FACTORY, HEAL THE WORLD"
    v.text((240 - text_width(tag)) // 2, 56 + lg.h + 6, tag, C("cream", 3), shadow=INK)
    # menu
    opts = ["CONTINUE", "CAMPAIGN", "ENDLESS WILDS", "SETTINGS"]
    window(v, 70, 150, 100, 56)
    for i, o in enumerate(opts):
        y = 156 + i * 12
        if i == 0:
            v.rect(74, y - 2, 92, 11, C("leaf", 4))
            v.text(76, y, ">", C("leaf", 1))
        v.text(84, y, o, INK)
    SC.drone(v, 120, 128, 0)
    return v


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    world = SC.render_world(0)
    SC.device_frame(build_menu(world), 3, label="BUILD MENU (X)").save(f"{out}/mockup_build_menu.png")
    SC.device_frame(planet_map(), 3, label="CAMPAIGN PLANET MAP").save(f"{out}/mockup_planet_map.png")
    SC.device_frame(title_screen(world), 3, label="TITLE SCREEN (NAME TBD)").save(f"{out}/mockup_title.png")
    logo_sheet().save(f"{out}/name_ideas.png", 3)
