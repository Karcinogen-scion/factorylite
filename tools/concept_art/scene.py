"""Gameplay mockups: one world, viewed through different device viewports."""
import math
import numpy as np
from pix import Canvas, C, CH, INK, WHITE, MINI, FONT, mix, darker, lighter, fbm, text_width, BAYER4 as BAYER
import sprites as S

T = 16
W = H = 40
CAM = (20, 18)          # tile the drone hovers over (screen centre)


# ---------------------------------------------------------------------------
# World layout
# ---------------------------------------------------------------------------
def build_world():
    rng = np.random.default_rng(42)
    tiles = [["."] * W for _ in range(H)]
    ores = [["."] * W for _ in range(H)]

    # lake + stream feeding it from the west
    for y in range(H):
        for x in range(W):
            d = math.hypot((x - 11.5) / 1.45, (y - 21.8) / 1.1)
            if d < 2.5 + math.sin(x * 1.7 + y) * 0.35:
                tiles[y][x] = "w"
    for x in range(0, 12):
        yc = 21 + round(math.sin(x * 0.55) * 1.2)
        tiles[yc][x] = "w"
        if x % 3 != 1:
            tiles[yc + 1][x] = "w"
    # sandy shore
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            if tiles[y][x] == "." and any(tiles[y + dy][x + dx] == "w"
                                          for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                if rng.random() < 0.55:
                    tiles[y][x] = "s"
    # soil paths around the core
    for x in range(15, 20):
        tiles[19][x] = "d"
    for y in range(15, 20):
        tiles[y][15] = "d"

    def patch(cx, cy, r, kind, dens=0.85):
        for y in range(H):
            for x in range(W):
                if math.hypot(x - cx, y - cy) < r + rng.random() * 0.8 and rng.random() < dens:
                    if tiles[y][x] in ".,":
                        ores[y][x] = kind
    patch(12.5, 12.5, 2.6, "i")
    patch(25, 17.5, 2.4, "c")
    patch(9, 11, 1.5, "o")
    patch(27.5, 9.5, 1.6, "y")
    patch(7.5, 16, 1.4, "r")
    patch(31, 23.5, 1.6, "z")
    for _ in range(45):
        x, y = rng.integers(0, W), rng.integers(0, H)
        if tiles[y][x] == ".":
            tiles[y][x] = ","
    return ["".join(r) for r in tiles], ["".join(r) for r in ores]


def blight_field(sprinklers):
    pw, ph = W * T, H * T
    ys, xs = np.mgrid[0:ph, 0:pw] / T
    n = fbm(pw, ph, 99, (40, 20, 10))
    f = (xs + ys - 47.0) / 5.0 + (n - 0.5) * 1.4 + 0.5
    for (sx, sy, r) in sprinklers:
        d = np.hypot(xs - sx, ys - sy)
        f -= np.clip((r - d) / 1.5, 0, 1) * 1.2
    return np.clip(f, 0, 1)


# Buildings: (kind, tile_x, tile_y, extra)
BUILDINGS = [
    ("core", 16, 16), ("drill", 12, 12), ("furnace", 16, 12),
    ("burner", 24, 17), ("greenhouse", 16, 20), ("lab", 13, 16),
    ("solar", 21, 10), ("solar", 23, 10), ("solar", 21, 12), ("solar", 23, 12),
    ("wind", 26, 12), ("battery", 25, 14), ("fabricator", 9, 17),
    ("turret", 22, 21), ("sprinkler", 19, 23), ("pole", 20, 15), ("pole", 14, 14),
    ("pole", 20, 9), ("pump", 14, 21), ("chest", 11, 18),
]
BELTS = [  # (x, y, ins, out, item)
    (14, 13, ("W",), "E", "iron ore"), (15, 13, ("W",), "E", "iron ore"),
    (17, 14, ("N",), "S", "iron plate"), (17, 15, ("N",), "S", "iron plate"),
    (23, 18, ("E",), "W", "copper ore"), (22, 18, ("E",), "W", "copper ore"),
    (21, 18, ("E",), "W", None),
    (11, 17, ("N",), "S", None), (11, 16, ("E",), "S", None), (12, 16, ("E",), "W", "gear"),
]
PIPES = [(15, 21, {"W", "E"})]
HEDGES = [(25, 20), (25, 21), (25, 22), (25, 23), (21, 24), (22, 24), (23, 24), (24, 24), (25, 24)]
TREES = [(8, 7, 0), (11, 6, 1), (29, 6, 2), (31, 14, 3), (6, 13, 4), (8, 26, 5), (13, 27, 6),
         (33, 9, 7), (4, 18, 8), (18, 6, 9), (30, 18, 10)]
BUSHES = [(19, 9), (27, 16), (10, 15), (15, 26), (23, 7), (6, 10), (12, 25), (29, 12), (3, 24)]
ENEMIES = [("smog", 27.2, 22.4), ("smog", 26.5, 25.2), ("beetle", 28.3, 24.1), ("fly", 26.2, 19.0)]
HEART = (29, 26)
SPRINKLERS = [(20.0, 24.0, 3.2)]


def render_world(frame=0):
    tiles, ores = build_world()
    field = blight_field(SPRINKLERS)
    terr = S.Terrain(tiles, ores, blight_field=field, seed=3)
    cv = terr.render()
    rng = np.random.default_rng(5)

    # healed ring: extra flowers just inside the sprinkler radius
    for (sx, sy, r) in SPRINKLERS:
        for _ in range(60):
            a, d = rng.random() * 6.28, rng.random() * r
            x, y = (sx + math.cos(a) * d) * T, (sy + math.sin(a) * d) * T
            if field[int(y) % (H * T), int(x) % (W * T)] < 0.4:
                c = [C("bloom", 2), WHITE, C("sun", 3), C("teal", 3)][rng.integers(0, 4)]
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    cv.px(x + dx, y + dy, c)
                cv.px(x, y, C("sun", 2))

    # belts (flat, drawn before buildings)
    for (x, y, ins, out, item) in BELTS:
        cv.blit(S.conveyor(frame, 1, ins, out), x * T, y * T)
    for (x, y, conn) in PIPES:
        cv.blit(S.pipe(conn), x * T, y * T)
    hset = set(HEDGES)
    for (x, y) in HEDGES:
        conn = {d for d, (dx, dy) in {"N": (0, -1), "S": (0, 1), "E": (1, 0), "W": (-1, 0)}.items()
                if (x + dx, y + dy) in hset}
        cv.blit(S.hedge(conn), x * T, y * T)

    # items riding the belts
    for (x, y, ins, out, item) in BELTS:
        if item:
            kind, ramp, idx = S.ITEMS[item]
            ic = S.icon(kind, ramp, idx)
            dx, dy = {"E": (1, 0), "W": (-1, 0), "S": (0, 1), "N": (0, -1)}[out]
            for k in (0, 1):
                off = (k * 8 + frame * 2) % 16 - 8
                cv.blit(ic, x * T + 4 + dx * off * 0.5 + dx * 2, y * T + 4 + dy * off * 0.5 + dy * 2)

    # blight heart (ground-level, under units)
    hs = S.blight_heart(frame)
    cv.blit(hs, HEART[0] * T - 4, HEART[1] * T - 4)

    makers = {
        "core": lambda: S.core(frame), "drill": lambda: S.drill(frame + 2),
        "burner": lambda: S.drill(frame, burner=True), "furnace": lambda: S.furnace(frame),
        "greenhouse": lambda: S.greenhouse(frame), "lab": S.lab, "solar": S.solar_panel,
        "wind": lambda: S.wind_turbine(frame + 1), "battery": S.battery,
        "fabricator": lambda: S.fabricator(frame), "turret": lambda: S.turret(0.15),
        "sprinkler": lambda: S.sprinkler(frame), "pole": S.power_pole,
        "pump": S.pump, "chest": S.chest,
    }
    objs = []
    for (kind, x, y) in BUILDINGS:
        objs.append((y, kind, x, y, makers[kind]()))
    for (x, y, seed) in TREES:
        objs.append((y + 1, "tree", x, y, S.tree(seed, "fruit" if seed % 3 == 0 else "round")))
    for (x, y) in BUSHES:
        objs.append((y, "bush", x, y, S.bush(x)))
    objs.sort(key=lambda o: o[0])
    for (_, kind, x, y, spr) in objs:
        px, py = x * T, y * T
        if kind == "tree":
            px, py = x * T - 1, y * T - 20
            cv.shadow(spr, px, py + 4, 3, 2)
        elif kind == "bush":
            px, py = x * T + 1, y * T + 3
            cv.shadow(spr, px, py, 1, 1)
        else:
            d = 4 if S.BRIGHT else 2
            cv.shadow(spr, px, py, d, d)
        cv.blit(spr, px, py)

    # sprinkler spray droplets
    for k in range(10):
        a = k * 0.63 + frame
        d = 1.2 + (k % 3) * 0.6
        cv.px((20 + math.cos(a) * d) * T, (24 + math.sin(a) * d) * T, C("teal", 3))
        cv.px((20 + math.cos(a) * d) * T + 1, (24 + math.sin(a) * d) * T, WHITE)

    # smog puffs from dirty buildings
    S.smoke(cv, 24 * T + 27, 17 * T - 2)
    S.smoke(cv, 16 * T + 6, 12 * T - 3)

    # enemies
    sprs = {"smog": S.unit(S.SMOGLING), "beetle": S.unit(S.RUSTBEETLE), "fly": S.unit(S.SPOREFLY)}
    for (kind, x, y) in ENEMIES:
        spr = sprs[kind]
        px, py = x * T, y * T
        if kind == "fly":
            cv.disc(px + 9, py + 20, 3, darker(cv.get(int(px + 9), int(py + 20))))
            py -= 6
        cv.blit(spr, px, py)
    # turret shot: pebble in flight toward the smogling
    for k in range(3):
        cv.disc(23.6 * T + k * 9, 21.9 * T + k * 2, 1.5 - k * 0.4, C("stone", 3 if k else 4))
    cv.disc(27.6 * T, 22.7 * T, 3, C("sun", 4))  # impact flash
    cv.px(27.6 * T - 4, 22.7 * T - 3, C("sun", 3)); cv.px(27.6 * T + 4, 22.7 * T + 2, C("sun", 3))

    # power wires (overhead: line + ground shadow)
    def wire(a, b):
        (x0, y0), (x1, y1) = a, b
        ax, ay, bx, by = x0 * T + 8, y0 * T + 3, x1 * T + 8, y1 * T + 3
        cv.line(ax + 2, ay + 8, bx + 2, by + 8, darker(cv.get(int((ax + bx) / 2), int((ay + by) / 2 + 8))))
        cv.line(ax, ay, bx, by, C("ink", 1))
    wire((20, 15), (14, 14))
    wire((20, 15), (20, 9))
    return cv


# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------
def mini_text(cv, x, y, s, c, shadow=INK):
    for ch in s:
        g = MINI.get(ch)
        if g is None:
            x += 2
            continue
        for j, row in enumerate(g):
            for i, b in enumerate(row):
                if b == "#":
                    cv.px(x + i + 1, y + j + 1, shadow)
                    cv.px(x + i, y + j, c)
        x += len(g[0]) + 1
    return x


def bolt(cv, x, y, c=None):
    c = c or C("sun", 3)
    for (dx, dy) in ((3, 0), (2, 1), (1, 2), (2, 2), (3, 2), (2, 3), (1, 4)):
        cv.px(x + dx, y + dy, c)


def hud_top(cv, mode="waves"):
    w = cv.w
    cv.blend_rect(0, 0, w, 12, C("ink", 0), 0.72)
    cv.rect(0, 12, w, 1, C("sun", 1))
    x = 3
    for name, n in (("iron plate", "248"), ("copper ore", "96"), ("gear", "37")):
        kind, ramp, idx = S.ITEMS[name]
        cv.blit(S.icon(kind, ramp, idx), x, 2)
        x = mini_text(cv, x + 10, 4, n, C("cream", 3)) + 5
    # right side: power + threat
    rx = w - 3
    if mode == "waves":
        label = "1:24"
        tw = len(label) * 4
        mini_text(cv, rx - tw, 4, label, WHITE)
        wx = rx - tw - 4 - text_width("WAVE 4")
        cv.text(wx, 3, "WAVE 4", C("blight", 4), shadow=INK)
        rx = wx - 6
    pw = "86%"
    rx -= len(pw) * 4
    mini_text(cv, rx, 4, pw, C("leaf", 4))
    bolt(cv, rx - 7, 4)


def hotbar(cv, sel=0):
    w, h = cv.w, cv.h
    n, sw = 8, 18
    total = n * (sw + 1) - 1
    x0, y0 = (w - total) // 2, h - sw - 3
    cv.blend_rect(x0 - 14, y0 - 2, total + 28, sw + 4, C("ink", 0), 0.6)
    icons = [S.conveyor(0, 1), S.junction(), S.drill(0), S.furnace(), S.solar_panel(),
             S.power_pole(), S.pipe({"E", "W"}), S.hedge(())]
    for i in range(n):
        x = x0 + i * (sw + 1)
        y = y0 - (2 if i == sel else 0)
        cv.rrect(x, y, sw, sw, C("cream", 3) if i == sel else C("cream", 1),
                 C("sun", 2) if i == sel else INK, r=1)
        if i == sel:
            cv.frame(x - 1, y - 1, sw + 2, sw + 2, INK)
        ic = icons[i]
        if ic.w > 16:  # half-size icon for 2x2 buildings
            small = Canvas(16, 16)
            small.a = ic.a[::2, ::2].copy()
            ic = small
        cv.blit(ic.crop(1, 1, 14, 14) if ic.w == 16 else ic, x + 2, y + 2)
    cv.text(x0 - 11, y0 + 5, "L", C("sun", 3), shadow=INK)
    cv.text(x0 + total + 5, y0 + 5, "R", C("sun", 3), shadow=INK)
    # selected label tag
    label = "CONVEYOR"
    tw = text_width(label)
    tx = x0
    cv.rrect(tx, y0 - 13, tw + 8, 10, C("cream", 3), INK, r=1)
    cv.text(tx + 4, y0 - 11, label, INK)


def cursor_brackets(cv, x, y, c=WHITE, size=16):
    L = 4
    for (cx, cy, sx, sy) in ((x - 1, y - 1, 1, 1), (x + size, y - 1, -1, 1),
                             (x - 1, y + size, 1, -1), (x + size, y + size, -1, -1)):
        for k in range(L):
            cv.px(cx + k * sx + 1, cy + 1, INK); cv.px(cx + 1, cy + k * sy + 1, INK)
        for k in range(L):
            cv.px(cx + k * sx, cy, c); cv.px(cx, cy + k * sy, c)


def ghost(cv, spr, x, y, ok=True):
    tint = C("teal", 3) if ok else C("red", 2)
    for j in range(spr.h):
        for i in range(spr.w):
            if spr.a[j, i, 3]:
                tx, ty = x + i, y + j
                if 0 <= tx < cv.w and 0 <= ty < cv.h:
                    under = cv.get(tx, ty)
                    cv.a[ty, tx, :3] = mix(mix(under, tuple(int(v) for v in spr.a[j, i, :3]), 0.55), tint, 0.25)


def offscreen_alert(cv, side="right", y=None):
    """Red edge arrow pointing at off-screen threats (important on tiny screens)."""
    y = y or cv.h // 2 + 30
    x = cv.w - 12
    cv.rrect(x - 4, y - 7, 14, 14, C("red", 1), INK, r=2)
    cv.text(x + 1, y - 3, "!", WHITE)
    for k in range(4):
        cv.rect(x + 10 + 0, y - 3 + k, 1, 7 - 2 * k, C("red", 2)) if False else None


def drone(cv, cx, cy, frame=0, tilt=0):
    spr = S.unit(S.DRONE_A if frame % 2 == 0 else S.DRONE_B)
    # ground shadow
    for dx in range(-4, 5):
        for dy in (-1, 0, 1):
            if dx * dx / 20 + dy * dy / 2 <= 1:
                x, y = cx + dx, cy + 7 + dy
                if 0 <= x < cv.w and 0 <= y < cv.h:
                    cv.a[y, x, :3] = darker(cv.get(x, y))
    cv.blit(spr, cx - 9, cy - 16)


# ---------------------------------------------------------------------------
# Viewports
# ---------------------------------------------------------------------------
def viewport(world, vw, vh, cam=CAM):
    cx, cy = cam[0] * T + 8, cam[1] * T + 8
    return world.crop(cx - vw // 2, cy - vh // 2, vw, vh)


def gameplay(world, vw, vh, frame=0, alert=True):
    v = viewport(world, vw, vh)
    cx, cy = vw // 2 - 8, vh // 2 - 8   # top-left of the cursor tile
    ghost(v, S.conveyor(0, 1, ("E",), "W"), cx, cy)
    ghost(v, S.conveyor(0, 1, ("E",), "W"), cx - 16, cy)
    cursor_brackets(v, cx, cy)
    drone(v, cx + 8, cy + 4, frame)
    hud_top(v)
    hotbar(v)
    if alert and vw <= 260:
        offscreen_alert(v)
    return v


def aim_mode(world, vw=240, vh=240):
    """L2 held: drone parks, a free cursor moves within build range."""
    v = viewport(world, vw, vh)
    cx, cy = vw // 2, vh // 2
    r = 6 * T
    ys, xs = np.mgrid[0:vh, 0:vw]
    outside = np.hypot(xs - cx, ys - cy) > r
    dim = v.a[:, :, :3].astype(np.float32) * 0.55 + np.array(C("night", 1)) * 0.45
    v.a[outside, :3] = (dim.astype(np.int32) & 0xF8).astype(np.uint8)[outside]
    for a in range(0, 360, 2):
        if (a // 6) % 2:
            continue
        x = cx + math.cos(math.radians(a)) * r
        y = cy + math.sin(math.radians(a)) * r
        v.px(x + 1, y + 1, INK)
        v.px(x, y, C("teal", 3))
    drone(v, cx, cy - 4, 0)
    tx, ty = cx - 8 + 2 * T, cy - 8 + 5 * T
    ghost(v, S.hedge(()), tx, ty)
    cursor_brackets(v, tx, ty, C("sun", 3))
    v.line(cx, cy, tx + 8, ty + 8, C("teal", 3))
    hud_top(v)
    hotbar(v, sel=7)
    tag = "AIM  (HOLD L2)"
    v.rrect(4, 16, text_width(tag) + 8, 11, C("teal", 1), INK, r=1)
    v.text(8, 18, tag, WHITE, shadow=INK)
    return v


LIGHTS = [  # (tile x, tile y, radius px) - furnace mouths, core, lamps, sprinkler
    (17.0, 13.3, 26), (17.5, 17.4, 34), (25.0, 18.2, 20), (20.5, 15.2, 22),
    (14.5, 14.2, 22), (20.0, 24.0, 20), (29.7, 26.7, 30), (20.5, 18.3, 18),
]
EMISSIVE = {C("blight", 4), C("sun", 4), C("sun", 3), C("teal", 3)}


def night_world(world):
    """Tint to night, then restore light pools (dithered falloff) + emissives."""
    out = Canvas(world.w, world.h)
    out.a = world.a.copy()
    out.blend_rect(0, 0, world.w, world.h, C("night", 1), 0.6)
    ys, xs = np.mgrid[0:world.h, 0:world.w]
    lit = np.zeros((world.h, world.w))
    for (tx, ty, r) in LIGHTS:
        d = np.hypot(xs - tx * T, ys - ty * T)
        lit = np.maximum(lit, np.clip(1 - d / r, 0, 1))
    bayer = np.tile(BAYER, (world.h // 4 + 1, world.w // 4 + 1))[:world.h, :world.w]
    full = lit * 1.6 > 0.35 + bayer * 0.6
    half = (lit * 1.6 > 0.1 + bayer * 0.5) & ~full
    warm = np.array(C("sun", 3), np.float32)
    orig = world.a[:, :, :3].astype(np.float32)
    out.a[full, :3] = ((orig[full] * 0.8 + warm * 0.2).astype(np.int32) & 0xF8).astype(np.uint8)
    mid = (orig * 0.55 + np.array(C("night", 1)) * 0.3 + warm * 0.15)
    out.a[half, :3] = (mid.astype(np.int32) & 0xF8).astype(np.uint8)[half]
    em = np.zeros((world.h, world.w), bool)
    for c in EMISSIVE:
        em |= np.all(world.a[:, :, :3] == np.array(c, np.uint8), axis=2)
    out.a[em, :3] = world.a[em, :3]
    return out


def device_frame(screen, scale, pad=24, label=None, bezel=C("stone", 4), body=C("cream", 2)):
    """Wrap an upscaled screen in a simple device bezel for presentation."""
    from PIL import Image, ImageDraw
    img = Image.fromarray(screen.a, "RGBA").resize((screen.w * scale, screen.h * scale), Image.NEAREST)
    W2, H2 = img.width + pad * 2, img.height + pad * 2 + (40 if label else 0)
    out = Image.new("RGBA", (W2, H2), (24, 32, 40, 255))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle([4, 4, W2 - 5, img.height + pad * 2 - 5], 28, fill=(40, 48, 64, 255))
    out.paste(img, (pad, pad))
    if label:
        lab = Canvas(text_width(label) + 2, 9)
        lab.text(0, 0, label, C("cream", 3))
        li = Image.fromarray(lab.a, "RGBA").resize((lab.w * 3, lab.h * 3), Image.NEAREST)
        out.alpha_composite(li, ((W2 - li.width) // 2, img.height + pad * 2 + 8))
    return out


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    world = render_world(0)
    world.save(f"{out}/world_overview.png", 2)
    g3 = gameplay(world, 240, 240)
    device_frame(g3, 3, label="RG ROTATE 720X720 - 3X SCALE - 240X240 VIEW").save(f"{out}/mockup_rotate_3x.png")
    g2 = gameplay(world, 360, 360)
    device_frame(g2, 2, label="RG ROTATE 720X720 - 2X SCALE - 360X360 VIEW").save(f"{out}/mockup_rotate_2x.png")
    g43 = gameplay(world, 320, 240)
    device_frame(g43, 2, label="640X480 - 2X SCALE - 320X240 VIEW").save(f"{out}/mockup_4x3_2x.png")
    device_frame(gameplay(night_world(world), 240, 240), 3, label="NIGHT - SOLAR SLEEPS, BATTERIES CARRY").save(f"{out}/mockup_night.png")
    device_frame(aim_mode(world), 3, label="PRECISION AIM - HOLD L2").save(f"{out}/mockup_aim.png")
