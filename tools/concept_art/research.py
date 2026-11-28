"""Research menu mockup (Level 1 tree, capped, with Level 2 teasers)."""
from pix import Canvas, C, INK, WHITE, text_width, lighter
import sprites as S
import scene as SC
import ui as UI

PIP = S.icon(*S.ITEMS["pip seed"])
SPROUT = S.icon(*S.ITEMS["sprout seed"])


def trophy():
    cv = Canvas(14, 14)
    cv.rect(3, 1, 8, 6, C("sun", 2)); cv.rect(4, 7, 6, 1, C("sun", 2)); cv.rect(5, 8, 4, 1, C("sun", 1))
    cv.rect(6, 9, 2, 2, C("sun", 1)); cv.rect(4, 11, 6, 2, C("sun", 1))
    cv.rect(1, 2, 2, 1, C("sun", 2)); cv.rect(1, 3, 1, 2, C("sun", 2)); cv.rect(11, 2, 2, 1, C("sun", 2)); cv.rect(12, 3, 1, 2, C("sun", 2))
    cv.rect(4, 2, 1, 4, C("sun", 4)); cv.px(5, 2, C("sun", 4))
    return S.outline(cv)


def node_icon(kind):
    if kind == "pip":
        c = Canvas(12, 12); c.blit(PIP, 2, 2); return c
    if kind == "sprout":
        c = Canvas(12, 12); c.blit(SPROUT, 2, 2); return c
    if kind == "hedge":
        return S.hedge(()).crop(2, 2, 12, 12)
    if kind == "turret":
        return UI.half(S.turret(-0.7)).crop(2, 2, 12, 12)
    if kind == "drone":
        return S.unit(S.DRONE_A).crop(3, 1, 12, 14)
    if kind == "suction":
        c = Canvas(12, 12)
        c.rrect(0, 2, 12, 10, C("cream", 2), INK, r=1)
        c.rect(2, 3, 8, 2, INK)
        for k in range(2):
            c.rect(3 + k * 3, 0, 2, 2, WHITE)
        return c
    if kind == "victory":
        return trophy()
    if kind == "lamp":
        return S.lamp(True).crop(2, 0, 12, 15)
    if kind in ("till", "water", "harvest"):
        import tools_mockup as TM
        return {"till": TM.icon_till, "water": TM.icon_water, "harvest": TM.icon_harvest}[kind]()


def node(v, x, y, kind, state, big=False, progress=None, queue=None):
    """state: done / avail / active / capped"""
    s = 26 if big else 20
    fill = {"done": C("leaf", 3), "avail": C("cream", 3), "active": C("cream", 3),
            "capped": C("ink", 2)}[state]
    edge = C("sun", 2) if big and state != "capped" else INK
    v.rrect(x - s // 2, y - s // 2, s, s, fill, edge, r=2)
    if big:
        v.frame(x - s // 2 - 1, y - s // 2 - 1, s + 2, s + 2, INK)
    ic = node_icon(kind)
    if state == "capped":
        ic = UI.silhouette(ic)
    v.blit(ic, x - ic.w // 2, y - ic.h // 2)
    if state == "done":
        for (dx, dy) in ((0, 0), (1, 1), (2, 0), (3, -1), (4, -2)):
            v.px(x + s // 2 - 7 + dx, y + s // 2 - 4 + dy, C("leaf", 0))
    if progress is not None:
        bw = s - 4
        v.rect(x - bw // 2, y + s // 2 + 2, bw, 3, INK)
        v.rect(x - bw // 2 + 1, y + s // 2 + 3, int((bw - 2) * progress), 1, C("leaf", 4))
    if queue:
        v.rrect(x + s // 2 - 5, y - s // 2 - 4, 9, 9, C("sun", 2), INK, r=1)
        SC.mini_text(v, x + s // 2 - 2, y - s // 2 - 2, str(queue), INK, shadow=C("sun", 3))
    if state == "capped":
        tag = "LV 2"
        tw = text_width(tag)
        v.rrect(x - tw // 2 - 3, y + s // 2 + 2, tw + 6, 11, C("blight", 2), INK, r=1)
        v.text(x - tw // 2, y + s // 2 + 4, tag, WHITE)


def link(v, a, b, lit=True, mx=None):
    (x0, y0), (x1, y1) = a, b
    mx = (x0 + x1) // 2 if mx is None else mx
    col = C("cream", 2) if lit else C("ink", 2)
    for (ax, ay, bx, by) in ((x0, y0, mx, y0), (mx, y0, mx, y1), (mx, y1, x1, y1)):
        if ay == by:
            v.rect(min(ax, bx), ay - 1, abs(bx - ax) + 1, 3, INK)
            v.rect(min(ax, bx), ay, abs(bx - ax) + 1, 1, col)
        else:
            v.rect(ax - 1, min(ay, by), 3, abs(by - ay) + 1, INK)
            v.rect(ax, min(ay, by), 1, abs(by - ay) + 1, col)


def research_menu(world):
    v = SC.viewport(world, 240, 240)
    v.blend_rect(0, 0, 240, 240, C("ink", 0), 0.6)
    # graph area: a dark "seed-bed" panel with a faint grid
    v.rrect(4, 18, 232, 132, C("ink", 1), INK, r=2)
    for x in range(10, 232, 12):
        for y in range(24, 146, 12):
            v.px(x, y, C("ink", 2))
    P = {"pip": (26, 84), "hedge": (74, 46), "turret": (122, 46), "drone": (74, 84),
         "victory": (140, 108), "sprout": (204, 62), "suction": (204, 112)}
    link(v, P["pip"], P["hedge"]); link(v, P["hedge"], P["turret"])
    link(v, P["pip"], P["drone"]); link(v, P["pip"], P["victory"], mx=44)
    link(v, P["victory"], P["sprout"], lit=False); link(v, P["sprout"], P["suction"], lit=False, mx=222)
    node(v, *P["pip"], "pip", "done")
    node(v, *P["hedge"], "hedge", "done")
    node(v, *P["turret"], "turret", "avail")
    node(v, *P["drone"], "drone", "active", progress=5 / 8, queue=1)
    node(v, *P["victory"], "victory", "avail", big=True, queue=2)
    node(v, *P["sprout"], "sprout", "capped")
    node(v, *P["suction"], "suction", "capped")
    SC.cursor_brackets(v, P["victory"][0] - 15, P["victory"][1] - 15, WHITE, size=30)
    # header
    v.blend_rect(0, 0, 240, 15, C("ink", 0), 0.85)
    v.rect(0, 15, 240, 1, C("sun", 1))
    v.text(4, 4, "RESEARCH", C("leaf", 4), shadow=INK)
    x = 70
    v.blit(PIP, x, 3)
    SC.mini_text(v, x + 10, 5, "12", WHITE)
    v.text(x + 22, 4, "IN CORE", C("cream", 1))
    qx = 166
    v.text(qx, 4, "QUEUE", C("cream", 1))
    for k, kind in enumerate(("drone", "victory")):
        bx = qx + 32 + k * 18
        v.rrect(bx, 1, 16, 13, C("cream", 3), INK, r=1)
        ic = node_icon(kind)
        v.blit(ic, bx + 8 - ic.w // 2, 7 - ic.h // 2)
    # info window
    wy = 156
    UI.window(v, 6, wy, 228, 78, "VICTORY")
    v.text(12, wy + 7, "WINS THE LEVEL. THE ARCHIVIST", INK)
    v.text(12, wy + 16, "WILL BE SO PROUD OF YOU.", INK)
    v.blit(PIP, 12, wy + 28)
    SC.mini_text(v, 22, wy + 30, "30", C("leaf", 1), shadow=C("cream", 1))
    v.text(36, wy + 29, "SEEDS", C("ink", 2))
    v.text(84, wy + 29, "~3:00", C("ink", 2))
    v.text(124, wy + 29, "QUEUED: 2ND", C("sun", 1))
    # progress
    v.rrect(12, wy + 41, 214, 9, C("ink", 1), INK, r=1)
    v.rect(13, wy + 42, int(212 * 0.0), 7, C("leaf", 3))
    v.text(16, wy + 42, "0 / 30", C("cream", 2))
    v.rrect(12, wy + 55, 72, 13, C("cream", 1), INK, r=2)
    v.text(16, wy + 58, "X UNQUEUE", INK)
    v.rrect(160, wy + 55, 66, 13, C("sun", 2), INK, r=2)
    v.text(166, wy + 58, "B BACK", INK)
    return v


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    world = SC.render_world(0)
    SC.device_frame(research_menu(world), 3, label="RESEARCH MENU (START > RESEARCH)").save(f"{out}/mockup_research.png")
