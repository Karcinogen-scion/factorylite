"""Animated mockup: machines vacuum items off a shared belt and spit products out
the opposite side (their "front"). Three particle intensities side by side.

A row of 3 fabricators sits under one input belt of iron plates. Each pulls
what it needs, so the belt thins out along the row (the end-of-row balancing
puzzle), and gears are spat onto the output belt below.
"""
import math
import numpy as np
from PIL import Image
from pix import Canvas, C, INK, WHITE, text_width
import sprites as S

T = 16
PW, PH = 8 * T, 6 * T          # panel: 8x6 tiles
BELT_IN_Y, BELT_OUT_Y = 1, 4   # tile rows
MACH_X = [1, 3, 5]             # 2x2 machines at these tile columns, row 2
LOOP = 24                      # frames per seamless loop
SPACING = 8                    # px between items on the input belt
FLY_IN, WORK, FLY_OUT = 6, 10, 5

PLATE = S.icon(*S.ITEMS["iron plate"][:1], *S.ITEMS["iron plate"][1:])
GEAR = S.icon(*S.ITEMS["gear"][:1], *S.ITEMS["gear"][1:])


def half(icon):
    c = Canvas(4, 4)
    c.a = icon[::2, ::2].copy()
    return c


def simulate():
    """Run long enough to reach steady state; return per-frame event lists."""
    total = LOOP * 12
    intake = [(mx + 1) * T for mx in MACH_X]
    items = []          # [x, target machine]
    flights_in, working, flights_out, out_items = [], [], [], []
    frames = []
    spawned = 0
    for t in range(total):
        if t % SPACING == 0:
            items.append([-8, spawned % 3])
            spawned += 1
        snap = {"belt": [], "in": [], "out": [], "outbelt": [], "suck": [], "puff": []}
        for it in items[:]:
            it[0] += 1
            m = it[1]
            if it[0] >= intake[m]:
                items.remove(it)
                flights_in.append([m, 0])
            else:
                snap["belt"].append(it[0])
        for f in flights_in[:]:
            f[1] += 1
            snap["in"].append((f[0], f[1] / FLY_IN))
            snap["suck"].append(f[0])
            if f[1] >= FLY_IN:
                flights_in.remove(f)
                working.append([f[0], 0])
        for w in working[:]:
            w[1] += 1
            if w[1] >= WORK:
                working.remove(w)
                flights_out.append([w[0], 0])
        for f in flights_out[:]:
            f[1] += 1
            snap["out"].append((f[0], f[1] / FLY_OUT))
            if f[1] == 1:
                snap["puff"].append((f[0], 0))
            if f[1] == 2:
                snap["puff"].append((f[0], 1))
            if f[1] == 3:
                snap["puff"].append((f[0], 2))
            if f[1] >= FLY_OUT:
                flights_out.remove(f)
                out_items.append([intake[f[0]]])
        for o in out_items[:]:
            o[0] += 1
            if o[0] > PW + 8:
                out_items.remove(o)
            else:
                snap["outbelt"].append(o[0])
        frames.append(snap)
    return frames[-LOOP:]


def base_panel(frame, seed):
    tiles = ["." * 9] * 7
    cv = S.Terrain(tiles, seed=seed).render().crop(0, 0, PW, PH)
    for x in range(8):
        cv.blit(S.conveyor(frame, 1, step=1), x * T, BELT_IN_Y * T)
        cv.blit(S.conveyor(frame, 1, step=1), x * T, BELT_OUT_Y * T)
    for mx in MACH_X:
        spr = S.fabricator(frame // 3)
        cv.shadow(spr, mx * T, 2 * T, 2, 2)
        cv.blit(spr, mx * T, 2 * T)
        cx = (mx + 1) * T
        # intake grille on the back (north) edge
        cv.rect(cx - 6, 2 * T, 12, 3, INK)
        for k in range(cx - 5, cx + 5, 2):
            cv.px(k, 2 * T + 1, C("stone", 2))
        # spout on the front (south) edge
        cv.rect(cx - 3, 4 * T - 3, 6, 3, INK)
        cv.rect(cx - 2, 4 * T - 3, 4, 2, C("sun", 2))
        cv.px(cx - 2, 4 * T - 3, C("sun", 4))
    return cv


def particles(cv, snap, frame, level):
    """level: 0 subtle, 1 medium, 2 strong."""
    top = BELT_IN_Y * T + 2
    intake_y = 2 * T + 1
    if level >= 1:
        # gentle continuous inflow streams above every machine
        offs = (-6, -2, 2, 6) if level == 1 else (-10, -7, -4, -1, 2, 5, 8, 11)
        period = 8
        for mi, mx in enumerate(MACH_X):
            cx = (mx + 1) * T
            for si, off in enumerate(offs):
                p = ((frame + si * 3 + mi * 2) % period) / period
                x = cx + off * (1 - p * 0.75)
                y = top + (intake_y - top) * p
                if level == 1 and (si + frame // 2) % 2:
                    continue
                col = WHITE if p > 0.4 else C("teal", 3)
                cv.px(x, y, col)
                if level == 2:
                    cv.px(x, y - 1, C("teal", 3))
    for m in snap["suck"]:
        cx = (MACH_X[m] + 1) * T
        for k, off in enumerate((-4, 0, 4)):
            p = ((frame + k * 2) % 6) / 6
            x = cx + off * (1 - p)
            y = top + 2 + (intake_y - top - 2) * p
            cv.px(x, y, WHITE)
            if level == 2:
                cv.px(x, y - 1, WHITE)
                cv.px(x + (1 if off < 0 else -1), y - 2, C("teal", 3))
        if level == 2:
            # glow arc over the intake
            for a in range(0, 181, 30):
                r = 7
                cv.px(cx + math.cos(math.radians(a)) * r, intake_y - math.sin(math.radians(a)) * 3, C("teal", 3))
    for (m, step) in snap["puff"]:
        cx = (MACH_X[m] + 1) * T
        y = 4 * T + 1
        r = step + 2
        pts = [(-r, 0), (r, 0)] if level == 0 else [(-r, 0), (r, 0), (-r + 1, 1), (r - 1, 1)]
        if level == 2:
            pts += [(-r - 1, -1), (r + 1, -1), (0, r)]
        for dx, dy in pts:
            if level == 0 and step > 0:
                break
            cv.px(cx + dx, y + dy, WHITE)


def render_frame(snap, frame, level, seed):
    cv = base_panel(frame, seed)
    by = BELT_IN_Y * T + 4
    for x in snap["belt"]:
        cv.blit(PLATE, x - 4, by)
    for x in snap["outbelt"]:
        cv.blit(GEAR, x - 4, BELT_OUT_Y * T + 4)
    particles(cv, snap, frame, level)
    for (m, p) in snap["in"]:
        cx = (MACH_X[m] + 1) * T
        y = by + (2 * T - 2 - by) * (p * p)
        ic = PLATE if p < 0.55 else half(PLATE).a
        off = 4 if p < 0.55 else 2
        cv.blit(ic, cx - off, y)
    for (m, p) in snap["out"]:
        cx = (MACH_X[m] + 1) * T
        y = 4 * T - 4 + (BELT_OUT_Y * T + 4 - (4 * T - 4)) * p - math.sin(math.pi * p) * 4
        cv.blit(GEAR, cx - 4, y)
    return cv


def build(out_dir, scale=3):
    frames = simulate()
    labels = ["SUBTLE", "MEDIUM", "STRONG"]
    gap, lab_h = 8, 14
    W = 3 * PW + 4 * gap
    H = PH + 2 * gap + lab_h
    imgs = []
    for f, snap in enumerate(frames):
        sheet = Canvas(W, H, C("ink", 1))
        for i in range(3):
            panel = render_frame(snap, f, i, seed=4)
            x = gap + i * (PW + gap)
            sheet.blit(panel, x, gap)
            tw = text_width(labels[i])
            sheet.text(x + (PW - tw) // 2, gap + PH + 4, labels[i], C("cream", 3))
        img = Image.fromarray(sheet.a, "RGBA").convert("RGB")
        imgs.append(img.resize((W * scale, H * scale), Image.NEAREST))
    imgs[0].save(f"{out_dir}/vacuum_particles.gif", save_all=True, append_images=imgs[1:],
                 duration=60, loop=0, disposal=1)
    imgs[LOOP // 3].save(f"{out_dir}/vacuum_particles.png")


if __name__ == "__main__":
    import sys
    build(sys.argv[1] if len(sys.argv) > 1 else ".")
