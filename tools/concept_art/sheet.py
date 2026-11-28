"""Sprite & palette sheets for the concept-art pack."""
import numpy as np
from pix import Canvas, C, RAMPS, INK, WHITE, MINI, text_width
import sprites as S

PANEL = C("ink", 1)
LABEL = C("cream", 3)


def grass_patch(w, h, seed):
    tiles = ["." * (w // 16 + 1)] * (h // 16 + 1)
    return S.Terrain(tiles, seed=seed).render().crop(0, 0, w, h)


def palette_sheet(path):
    names = list(RAMPS.keys())
    cv = Canvas(240, 16 + len(names) * 13, PANEL)
    cv.text(6, 4, "FACTORYLITE PALETTE - GBA 15-BIT", C("sun", 3))
    for r, n in enumerate(names):
        y = 16 + r * 13
        cv.text(6, y + 3, n.upper(), LABEL)
        for i, c in enumerate(RAMPS[n]):
            cv.rrect(64 + i * 26, y, 24, 11, c, INK, r=1)
            hx = "%02X%02X%02X" % c
            col = WHITE if sum(c) < 360 else INK
            cv.text(64 + i * 26 + 2, y + 3, "", col)
    cv.save(path, 3)


def sprite_sheet(path):
    entries = [
        ("CORE", S.core(), 3), ("GREENHOUSE", S.greenhouse(), 3),
        ("E-DRILL", S.drill(0), 2), ("BURNER DRILL", S.drill(1, burner=True), 2),
        ("FURNACE", S.furnace(), 2), ("FABRICATOR", S.fabricator(), 2),
        ("SOLAR", S.solar_panel(), 2), ("WIND", S.wind_turbine(2), 2),
        ("BATTERY", S.battery(), 2), ("SEED LIBRARY", S.lab(), 2),
        ("TURRET", S.turret(-0.6), 2), ("SPRINKLER", S.sprinkler(), 2),
        ("BLIGHT HEART", S.blight_heart(), 3),
    ]
    small = [
        ("BELT T1", S.conveyor(0, 1)), ("BELT T2", S.conveyor(0, 2)),
        ("BELT T3", S.conveyor(0, 3)), ("CORNER", S.conveyor(0, 1, ins=("S",), out="E")),
        ("JUNCTION", S.junction()), ("BRIDGE", S.bridge_end()),
        ("SORTER", S.sorter(C("copper", 2))), ("CHEST", S.chest()),
        ("PIPE", S.pipe({"E", "W"})), ("PIPE T", S.pipe({"E", "W", "S"})),
        ("PUMP", S.pump()), ("POLE", S.power_pole()),
        ("HEDGE", S.hedge(())), ("RAIL", S.rail_h()),
        ("DRONE", S.unit(S.DRONE_A)), ("DRONE 2", S.unit(S.DRONE_B)),
        ("SMOGLING", S.unit(S.SMOGLING)), ("RUSTBEETLE", S.unit(S.RUSTBEETLE)),
        ("SPOREFLY", S.unit(S.SPOREFLY)), ("BUSH", S.bush()),
    ]
    W = 300
    cv = Canvas(W, 460, PANEL)
    cv.text(6, 4, "BUILDINGS  (16PX GRID)", C("sun", 3))
    x, y, rowh = 6, 16, 0
    for name, spr, tiles in entries:
        cw = max(tiles * 16 + 8, text_width(name) + 4)
        if x + cw > W - 4:
            x, y = 6, y + rowh + 12
            rowh = 0
        bg = grass_patch(tiles * 16 + 8, tiles * 16 + 8, hash(name) % 97)
        cv.blit(bg, x, y)
        cv.shadow(spr, x + 4, y + 4, 2, 2)
        cv.blit(spr, x + 4 + (tiles * 16 - spr.w) // 2, y + 4 + (tiles * 16 - spr.h) // 2)
        cv.text(x, y + tiles * 16 + 10, name, LABEL)
        rowh = max(rowh, tiles * 16 + 8)
        x += cw + 6
    y += rowh + 22
    cv.text(6, y, "TILES & UNITS", C("sun", 3))
    y += 12
    x = 6
    for name, spr in small:
        cw = max(26, text_width(name) + 4)
        if x + cw > W - 4:
            x, y = 6, y + 40
        bg = grass_patch(24, 24, len(name))
        cv.blit(bg, x, y)
        if name.startswith(("DRONE", "SPORE")):
            cv.disc(x + 12, y + 19, 3, C("leaf", 1))
        cv.blit(spr, x + 12 - spr.w // 2, y + 12 - spr.h // 2)
        cv.text(x, y + 27, name, LABEL)
        x += cw + 4
    y += 42
    cv.text(6, y, "ITEMS (8PX ICONS)", C("sun", 3))
    y += 12
    x = 6
    for name, (kind, ramp, idx) in S.ITEMS.items():
        ic = S.icon(kind, ramp, idx)
        cv.rrect(x, y, 14, 14, C("cream", 3), INK, r=1)
        cv.blit(ic, x + 3, y + 3)
        x += 18
    y += 20
    # ore + terrain strip
    cv.text(6, y, "TERRAIN & ORE", C("sun", 3))
    y += 12
    tiles = ["..wwws.dd.XX"] * 2
    ores = ["iicoorryzz..", "ccioyyrr...."]
    field = np.zeros((32, 12 * 16))
    field[:, 10 * 16:] = 1.0
    terr = S.Terrain(tiles, ores, blight_field=field, seed=5).render()
    cv.blit(terr, 6, y)
    cv = cv.crop(0, 0, W, y + 36)
    cv.save(path, 3)


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    palette_sheet(f"{out}/palette.png")
    sprite_sheet(f"{out}/sprites.png")
