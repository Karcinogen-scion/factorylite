"""Static diagrams: ways to feed a 2-ingredient recipe (iron plate + wire -> circuit)
to a row of vacuum machines. Device scale (3x)."""
import math
from PIL import Image
from pix import Canvas, C, INK, WHITE, text_width
import sprites as S
import vacuum as V

T = 16
PW, PH = 8 * T, 7 * T
IRON = S.icon(*S.ITEMS["iron plate"])
WIRE = S.icon(*S.ITEMS["wire"])
CHIP = S.icon(*S.ITEMS["circuit"])
MX = [1, 3, 5]


def half(ic):
    return ic[::2, ::2].copy()


def machines(cv, row):
    for mx in MX:
        spr = S.fabricator(0)
        cv.shadow(spr, mx * T, row * T, 2, 2)
        cv.blit(spr, mx * T, row * T)
        cx = (mx + 1) * T
        cv.rect(cx - 6, row * T, 12, 3, INK)
        for k in range(cx - 5, cx + 5, 2):
            cv.px(k, row * T + 1, C("stone", 2))
        cv.rect(cx - 3, (row + 2) * T - 3, 6, 3, INK)
        cv.rect(cx - 2, (row + 2) * T - 3, 4, 2, C("sun", 2))


def belt_row(cv, row):
    for x in range(8):
        cv.blit(S.conveyor(0, 1), x * T, row * T)


def stream(cv, x, y0, y1, n=5):
    """Strong-style suction streak from y0 down to y1 around column x."""
    for k in range(n):
        p = k / (n - 1)
        for off in (-5, 0, 5):
            px = x + off * (1 - p * 0.7)
            py = y0 + (y1 - y0) * p
            cv.px(px, py, WHITE if k % 2 == 0 else C("teal", 3))
    for a in range(0, 181, 30):
        cv.px(x + math.cos(math.radians(a)) * 7, y1 - math.sin(math.radians(a)) * 3, C("teal", 3))


def panel_mixed():
    cv = S.Terrain(["." * 9] * 8, seed=2).render().crop(0, 0, PW, PH)
    belt_row(cv, 1)
    machines(cv, 2)
    belt_row(cv, 4)
    for i, x in enumerate(range(2, PW - 18, 9)):
        cv.blit(IRON if i % 2 == 0 else WIRE, x, T + 4)
    # end of the belt: a chest that soaks up leftovers
    cv.blit(S.chest(), 7 * T, 1 * T)
    for mx in MX:
        stream(cv, (mx + 1) * T, T + 2, 2 * T + 1)
    for x in range(4, PW, 13):
        cv.blit(CHIP, x, 4 * T + 4)
    return cv


def panel_long():
    cv = S.Terrain(["." * 9] * 8, seed=3).render().crop(0, 0, PW, PH)
    belt_row(cv, 0)
    belt_row(cv, 1)
    machines(cv, 2)
    belt_row(cv, 4)
    for x in range(2, PW, 10):
        cv.blit(WIRE, x, 4)
    for x in range(6, PW, 10):
        cv.blit(IRON, x, T + 4)
    for mx in MX:
        stream(cv, (mx + 1) * T, 3, 2 * T + 1, n=8)
    for x in range(4, PW, 13):
        cv.blit(CHIP, x, 4 * T + 4)
    return cv


def panel_twolane():
    cv = S.Terrain(["." * 9] * 8, seed=4).render().crop(0, 0, PW, PH)
    belt_row(cv, 1)
    # lane divider
    cv.rect(0, T + 7, PW, 2, C("ink", 2))
    machines(cv, 2)
    belt_row(cv, 4)
    hi, hw = half(IRON), half(WIRE)
    for x in range(2, PW, 7):
        cv.blit(hi, x, T + 4)
        cv.blit(hw, x + 3, T + 9)
    for mx in MX:
        stream(cv, (mx + 1) * T, T + 2, 2 * T + 1)
    for x in range(4, PW, 13):
        cv.blit(CHIP, x, 4 * T + 4)
    return cv


def legend(cv, x, y):
    for ic, name in ((IRON, "IRON"), (WIRE, "WIRE"), (CHIP, "CIRCUIT")):
        cv.rrect(x, y, 12, 12, C("cream", 3), INK, r=1)
        cv.blit(ic, x + 2, y + 2)
        x = cv.text(x + 15, y + 3, name, C("cream", 3)) + 10


def build(out_dir, scale=3):
    panels = [
        (panel_mixed(), "MIXED BELT", ["ONE BELT, BOTH ITEMS.", "LEFTOVERS MUST DUMP", "INTO A CHEST AT THE END."]),
        (panel_long(), "A: LONG SUCTION", ["MACHINES REACH TWO", "BELTS DEEP. ONE BELT", "PER INGREDIENT."]),
        (panel_twolane(), "B: TWO-LANE BELTS", ["ONE BELT, TWO LANES", "(FACTORIO). ITEMS", "SHRINK TO 4PX."]),
    ]
    gap = 8
    W = 3 * PW + 4 * gap
    H = PH + gap + 60
    sheet = Canvas(W, H, C("ink", 1))
    for i, (p, title, lines) in enumerate(panels):
        x = gap + i * (PW + gap)
        sheet.blit(p, x, gap + 14)
        sheet.text(x, gap + 2, title, C("sun", 3))
        for j, ln in enumerate(lines):
            sheet.text(x, gap + 14 + PH + 5 + j * 10, ln, C("cream", 3))
    sheet = sheet.crop(0, 0, W, gap + 14 + PH + 40)
    big = Canvas(W, sheet.h + 18, C("ink", 1))
    big.blit(sheet, 0, 0)
    legend(big, gap, sheet.h)
    big.save(f"{out_dir}/two_input_options.png", scale)


if __name__ == "__main__":
    import sys
    build(sys.argv[1] if len(sys.argv) > 1 else ".")
