"""Export building sprites + item icons for the game.

Outputs:
  assets/sprites/buildings.png / buildings.lua   atlas: name -> {x, y, w, h}
  assets/sprites/items.png / items.lua           8x8 item icons

Names:
  conveyor_<rot>_<shape>_<frame>   rot 0..3 = N E S W, shape straight/left/right, frame 0..7
  <building>_<frame>               machines (frame count varies; see FRAMES in the .lua)

Run from the repo root:  python3 tools/export_buildings.py
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "concept_art"))
sys.path.insert(0, os.path.join(ROOT, "tools"))

from PIL import Image  # noqa: E402
from pix import Canvas  # noqa: E402
import sprites as S  # noqa: E402
from export_tiles import Atlas  # noqa: E402

LETTER = ["N", "E", "S", "W"]


WHITE_ = (248, 248, 248, 255)


def main():
    at = Atlas(256)
    frames = {}
    # belts: out direction, and which side feeds them
    for rot in range(4):
        back, left, right = (rot + 2) % 4, (rot + 3) % 4, (rot + 1) % 4
        for shape, side in (("straight", back), ("left", left), ("right", right)):
            for fr in range(8):
                cv = S.conveyor(fr, 1, (LETTER[side],), LETTER[rot])
                at.add("conveyor_%d_%s_%d" % (rot, shape, fr), cv)
                # Level 2: the Fast Belt (tier 2, teal rails)
                at.add("fastbelt_%d_%s_%d" % (rot, shape, fr), S.conveyor(fr, 2, (LETTER[side],), LETTER[rot]))
    frames["conveyor"] = 8

    def add(name, cvs):
        for i, cv in enumerate(cvs):
            at.add("%s_%d" % (name, i), cv)
        frames[name] = len(cvs)

    add("burner_drill", [S.drill(k * 8 / 9, burner=True) for k in range(6)])
    add("stone_furnace", [S.furnace(k) for k in range(2)])
    # Level 2 upgrades: the same machines, a tier up
    add("geared_drill", [S.geared_drill(k * 8 / 9) for k in range(6)])
    add("brick_furnace", [S.brick_furnace(k) for k in range(2)])
    add("fabricator", [S.fabricator_big(k) for k in range(4)])          # 3x3 since D84
    # D98: non-square buildings: as they stand facing north, and on their side ("_v_")
    add("stone_crusher", [S.crusher_oblong(k, True) for k in range(4)])
    for k in range(4):
        at.add("stone_crusher_v_%d" % k, S.crusher_oblong(k, False))
    add("seed_library", [S.lab()])
    add("chest", [S.chest()])
    add("junction", [S.junction()])
    add("core", [S.core(k) for k in range(2)])
    add("bramble_hedge", [S.hedge(())])
    add("lamp", [S.lamp(False), S.lamp(True)])
    # agriculture (D63)
    add("greenhouse", [S.greenhouse_big(k) for k in range(2)])          # 3x3 since D98
    add("water_pump", [S.water_pump(k) for k in range(2)])
    add("irrigator", [S.irrigator(k) for k in range(2)])
    add("bloom_sprinkler", [S.bloom_sprinkler(k) for k in range(2)])
    add("harvester", [S.harvester(k) for k in range(2)])
    add("pipe", [S.pipe(("E", "W"))])
    add("pipe_ug", [S.pipe_ug(1)])
    for m in range(16):
        conn = tuple(L for bit, L in ((1, "N"), (2, "E"), (4, "S"), (8, "W")) if m & bit)
        at.add("pipe_m%d" % m, S.pipe(conn))
    for r in range(4):
        at.add("pipe_ug_r%d" % r, S.pipe_ug(r))
    # Level 2 logistics
    add("belt_ug", [S.belt_ug(1)])
    add("splitter", [S.splitter(1)])
    for r in range(4):
        at.add("belt_ug_r%d" % r, S.belt_ug(r))
        at.add("splitter_r%d" % r, S.splitter(r))
    import tools_mockup as TM
    # Level 2: the Sprout plant (green pods instead of brown)
    for k in range(3):
        sp = TM.pip_plant(k)
        a = sp.a
        import numpy as _np
        from pix import C as _C
        for src, dst in ((_C("earth", 3), _C("leaf", 4)), (_C("earth", 4), _C("teal", 3))):
            m = (a[..., 0] == src[0]) & (a[..., 1] == src[1]) & (a[..., 2] == src[2]) & (a[..., 3] > 0)
            a[m, 0], a[m, 1], a[m, 2] = dst[0], dst[1], dst[2]
        at.add("sprout_plant_%d" % k, sp)
    for v in range(4):
        at.add("soil_dry_%d" % v, TM.soil(False, 30 + v))
        at.add("soil_wet_%d" % v, TM.soil(True, 30 + v))
    for k in range(3):
        at.add("pip_plant_%d" % k, TM.pip_plant(k))
    add("pebble_thrower", [S.turret(-0.6)])
    # D89: power
    add("electric_drill", [S.electric_drill_big(k * 8 / 9) for k in range(6)])   # 3x3 since D98
    add("wind_turbine", [S.wind_turbine_tall(k) for k in range(6)])
    add("power_pole", [S.power_pole_tall()])
    add("battery", [S.battery_oblong(k, True) for k in range(5)])       # 2x3 since D98: 4 cells
    for k in range(5):
        at.add("battery_v_%d" % k, S.battery_oblong(k, False))
    # D91: flowers and stone decorations
    add("flower_bed", [S.flower_bed(None, 0)])
    for col in ("red", "yellow", "blue"):
        for k in range(2):
            at.add("flower_bed_%s_%d" % (col, k), S.flower_bed(col, k))
    add("beehive", [S.beehive(k) for k in range(2)])
    add("fence", [S.fence(())])
    for m in range(16):
        conn = tuple(L for bit, L in ((1, "N"), (2, "E"), (4, "S"), (8, "W")) if m & bit)
        at.add("fence_m%d" % m, S.fence(conn))
    add("stone_path", [S.stone_path(k) for k in range(1)])
    for k in range(4):
        at.add("stone_path_v%d" % k, S.stone_path(k))
    add("bench", [S.bench()])
    add("statue", [S.statue()])
    add("fountain", [S.fountain(k) for k in range(3)])
    # Stage 8: hedges that join their neighbours (mask N=1 E=2 S=4 W=8), the
    # thrower's head in 8 directions (0 = east, clockwise), the Blight's creatures
    for m in range(16):
        conn = tuple(L for bit, L in ((1, "N"), (2, "E"), (4, "S"), (8, "W")) if m & bit)
        at.add("hedge_%d" % m, S.hedge(conn))
    import math
    for k in range(8):
        at.add("pebble_thrower_a%d" % k, S.turret(k * math.pi / 4))
    smog = S.unit(S.SMOGLING)
    squash = Canvas(smog.w, smog.h)               # second frame: squashed by a pixel
    squash.blit(smog.crop(0, 0, smog.w, smog.h - 1), 0, 1)
    at.add("smogling_0", smog)
    at.add("smogling_1", squash)
    # ruins (D80): three kinds, 0 ruined / 1 cleared / 2 restored / 3 improved
    import ruins_art as RA
    for kind in RA.KINDS:
        for st in range(4):
            at.add("ruin_%s_%d" % (kind, st), RA.ruin(kind, st))
    at.add("heart_0", S.blight_heart(0))
    at.add("heart_1", S.blight_heart(1))

    # small icons for 3x3 buildings (hotbar slots and menus are 16 px): area-averaged
    from PIL import Image as _I
    import numpy as _np2
    def fit16(cv):                                  # scale to fit 16x16, centred
        w, h = cv.w, cv.h
        k = 16 / max(w, h)
        nw, nh = max(1, round(w * k)), max(1, round(h * k))
        im = _I.fromarray(cv.a, "RGBA").resize((nw, nh), _I.LANCZOS)
        out = _I.new("RGBA", (16, 16)); out.paste(im, ((16 - nw) // 2, (16 - nh) // 2))
        return out
    for big, cv in (("fabricator", S.fabricator_big(0)), ("wind_turbine", S.wind_turbine_tall(0)),
                    ("greenhouse", S.greenhouse_big(0)), ("electric_drill", S.electric_drill_big(0)),
                    ("stone_crusher", S.crusher_oblong(0, True)), ("battery", S.battery_oblong(4, True)),
                    ("power_pole", S.power_pole_tall()), ("statue", S.statue())):
        src = fit16(cv) if cv.w != cv.h else _I.fromarray(cv.a, "RGBA").resize((16, 16), _I.LANCZOS)
        arr = _np2.array(src)
        arr[..., :3] &= 0xF8                            # 15-bit colour, like everything else
        arr[..., 3] = _np2.where(arr[..., 3] > 110, 255, 0)
        ic = Canvas(16, 16); ic.a = arr.astype(_np2.uint8)
        at.add(big + "_icon", ic)

    img, placed = at.build()
    out = os.path.join(ROOT, "assets", "sprites")
    os.makedirs(out, exist_ok=True)
    Image.fromarray(img.a, "RGBA").save(os.path.join(out, "buildings.png"))
    with open(os.path.join(out, "buildings.lua"), "w") as f:
        f.write("-- GENERATED by tools/export_buildings.py\nreturn {\n  FRAMES = {\n")
        for k in sorted(frames):
            f.write('    %s = %d,\n' % (k, frames[k]))
        f.write("  },\n  quads = {\n")
        for name in sorted(placed):
            f.write('    ["%s"] = {%d, %d, %d, %d},\n' % ((name,) + placed[name]))
        f.write("  },\n}\n")

    # item icons (8x8)
    names = sorted(S.ITEMS.keys())
    icons = Canvas(8 * len(names), 8)
    for i, n in enumerate(names):
        kind, ramp, idx = S.ITEMS[n]
        icons.blit(S.icon(kind, ramp, idx), i * 8, 0)
    Image.fromarray(icons.a, "RGBA").save(os.path.join(out, "items.png"))
    with open(os.path.join(out, "items.lua"), "w") as f:
        f.write("-- GENERATED by tools/export_buildings.py: icon name -> x offset (8x8 each)\nreturn {\n")
        for i, n in enumerate(names):
            f.write('  ["%s"] = %d,\n' % (n, i * 8))
        f.write("}\n")
    print("buildings atlas %dx%d (%d sprites), %d item icons" % (img.w, img.h, len(placed), len(names)))

    # research node icons (16x16 cells): row 0 normal, row 1 silhouette (beyond the level cap)
    import research as RS
    import ui as UI
    kinds = ["pip", "sprout", "hedge", "turret", "drone", "suction", "victory", "lamp", "till", "water", "harvest"]
    tech = Canvas(16 * len(kinds), 32)
    for i, k in enumerate(kinds):
        ic = RS.node_icon(k)
        ox, oy = i * 16 + (16 - ic.w) // 2, (16 - ic.h) // 2
        tech.blit(ic, ox, oy)
        tech.blit(UI.silhouette(ic), ox, 16 + oy)
    Image.fromarray(tech.a, "RGBA").save(os.path.join(out, "tech.png"))
    with open(os.path.join(out, "tech.lua"), "w") as f:
        f.write("-- GENERATED by tools/export_buildings.py: research icon -> cell index (16x16; row 2 = silhouette)\nreturn {\n")
        for i, k in enumerate(kinds):
            f.write('  %s = %d,\n' % (k, i))
        f.write("}\n")
    print("%d research icons" % len(kinds))

    # Sprig's dialogue portraits (round chibi, D63): 36x36 cells, one per expression
    import portraits as PO
    faces = PO.EXPR + ["DIRECTIVE"]                # + her Directive's warning sign (D79)
    sheet = Canvas(PO.SZ * len(faces), PO.SZ)
    for i, e in enumerate(faces):
        sheet.blit(PO.directive() if e == "DIRECTIVE" else PO.round_chibi(e), i * PO.SZ, 0)
    Image.fromarray(sheet.a, "RGBA").save(os.path.join(out, "sprig.png"))
    with open(os.path.join(out, "sprig.lua"), "w") as f:
        f.write("-- GENERATED by tools/export_buildings.py: Sprig's portraits, 36x36 cells\nreturn { size = %d, %s }\n"
                % (PO.SZ, ", ".join('%s = %d' % (e.lower(), i) for i, e in enumerate(faces))))
    print("%d Sprig portraits" % len(PO.EXPR))

    # tool-bar icons (D63): 12x12 cells
    import tools_mockup as TM
    from pix import C as PC

    def icon_fertilize():                  # a sack of Minerals with a green sparkle (Level 2)
        cv = Canvas(12, 12)
        cv.rrect(2, 3, 8, 8, PC("earth", 2), None, r=2)
        cv.rect(4, 2, 4, 1, PC("earth", 1))
        for (x, y) in ((4, 6), (6, 7), (7, 5), (5, 8)):
            cv.px(x, y, PC("leaf", 3))
        cv.px(9, 2, PC("leaf", 4)); cv.px(10, 1, PC("leaf", 4)); cv.px(10, 3, PC("leaf", 3))
        return S.outline(cv)

    def seed_bag(ramp, sprig):             # a seed bag in a colour, with a sprig on top
        cv = Canvas(12, 12)
        cv.rrect(2, 3, 8, 8, PC("cream", 2), None, r=2)
        cv.rect(4, 2, 4, 1, PC("earth", 2))
        cv.disc(6, 7, 2, PC(ramp, 2)); cv.px(6, 6, PC(ramp, 3))
        for (x, y) in sprig:
            cv.px(x, y, PC("leaf", 3))
        return S.outline(cv)

    def icon_salt():                       # a little heap of white salt crystals
        cv = Canvas(12, 12)
        cv.rect(2, 9, 8, 2, PC("cream", 1)); cv.rect(3, 7, 6, 2, PC("cream", 2)); cv.rect(4, 5, 4, 2, PC("cream", 3))
        cv.px(5, 4, PC("cream", 3)); cv.px(6, 3, WHITE_)
        for (x, y) in ((4, 8), (7, 9), (6, 6)):
            cv.px(x, y, WHITE_)
        return S.outline(cv)

    def icon_remedy():                     # D86: a round pink tonic bottle with a cork and a leaf
        cv = Canvas(12, 12)
        cv.rect(5, 0, 3, 2, PC("earth", 3))
        cv.rect(5, 2, 3, 2, PC("cream", 3))
        cv.disc(6, 7, 4, PC("bloom", 1)); cv.disc(5, 6, 2, PC("bloom", 2)); cv.px(4, 5, WHITE_)
        cv.px(8, 4, PC("leaf", 3)); cv.px(9, 3, PC("leaf", 4))
        return S.outline(cv)

    def icon_paint(ramp, idx):             # D91: a brush dipped in a colour (None: a clean, wet brush)
        def fn():
            cv = Canvas(12, 12)
            for k in range(6):
                cv.px(9 - k, 1 + k, PC("earth", 2)); cv.px(10 - k, 1 + k, PC("earth", 3))
            cv.rect(3, 7, 3, 2, PC("stone", 2))
            if ramp:
                cv.disc(3, 9, 2, PC(ramp, idx[1])); cv.px(2, 8, PC(ramp, idx[2])); cv.px(1, 11, PC(ramp, idx[0]))
            else:
                cv.disc(3, 9, 2, PC("cream", 2)); cv.px(2, 11, PC("water", 3)); cv.px(5, 11, PC("water", 3))
            return S.outline(cv)
        return fn

    tools = [("till", TM.icon_till), ("water", TM.icon_water), ("plant_pip", TM.icon_seeds), ("harvest", TM.icon_harvest),
             ("fertilize", icon_fertilize),
             ("plant_sprout", lambda: seed_bag("leaf", ((6, 1), (7, 0), (5, 0)))),
             ("plant_grass", lambda: seed_bag("teal", ((5, 1), (6, 0), (7, 1), (8, 0)))),
             ("salt", icon_salt), ("remedy", icon_remedy),
             ("paint_red", icon_paint("red", (0, 1, 2))), ("paint_yellow", icon_paint("sun", (1, 2, 4))),
             ("paint_blue", icon_paint("water", (1, 2, 3))), ("paint_clean", icon_paint(None, None))]
    strip = Canvas(12 * len(tools), 12)
    for i, (_, fn) in enumerate(tools):
        strip.blit(fn(), i * 12, 0)
    Image.fromarray(strip.a, "RGBA").save(os.path.join(out, "tools.png"))
    with open(os.path.join(out, "tools.lua"), "w") as f:
        f.write("-- GENERATED by tools/export_buildings.py: tool icon -> cell (12x12)\nreturn { %s }\n"
                % ", ".join("%s = %d" % (n, i) for i, (n, _) in enumerate(tools)))


if __name__ == "__main__":
    main()
