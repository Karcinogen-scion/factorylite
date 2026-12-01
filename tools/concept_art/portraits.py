"""Stylized portraits of Sprig for the dialogue box (review sheet).

Three styles x four expressions, 36x36 each (the dialogue portrait window):
  1 VISOR FACE   - Sprig's real shape up close: cream body, teal visor with
                   LED eyes, gold stem and leaf rotor
  2 GBA BUST     - three-quarter view with richer shading (Golden Sun style)
  3 ROUND CHIBI  - a round, simpler, bolder take (Advance Wars CO style)

  python3 tools/concept_art/portraits.py <out_dir>
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pix import Canvas, C, INK, WHITE, text_width  # noqa: E402
import sprites as S  # noqa: E402

SZ = 36
EXPR = ["HAPPY", "CURIOUS", "WORRIED", "EXCITED"]


def ellipse(cv, cx, cy, rx, ry, col):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                cv.px(x, y, col)


def leaf(cv, cx, cy, rx, ry, flip=False, dark=False):
    """A pointed leaf blade (lens shape) with an outline, a highlight and a vein."""
    import math
    body, hi = (C("leaf", 2), C("leaf", 3)) if dark else (C("leaf", 3), C("leaf", 4))
    x0, x1 = int(cx - rx), int(cx + rx)
    for x in range(x0, x1 + 1):
        t = (x - x0) / max(1, x1 - x0)
        hh = ry * math.sin(math.pi * (t ** (0.8 if not flip else 1.25)))
        for y in range(int(cy - hh), int(cy + hh) + 1):
            cv.px(x, y, body)
        cv.px(x, int(cy - hh) - 1, INK); cv.px(x, int(cy + hh) + 1, INK)
        if hh >= 1:
            cv.px(x, int(cy - hh) + 0, hi)                # sunlit upper edge
        cv.px(x, int(round(cy)), C("leaf", 1) if 0.1 < t < 0.9 else body)   # vein
    cv.px(x0 - 1, int(cy), INK); cv.px(x1 + 1, int(cy), INK)


def eyes(cv, expr, lx, rx_, y, big=False, col=None):
    """LED eyes on the visor. lx/rx_ = eye centres, y = eye line."""
    c = col or WHITE
    glow = C("teal", 3)
    if expr == "HAPPY":                                    # ^  ^ (two pixels thick)
        for ex in (lx, rx_):
            for dy in (0, 1):
                cv.px(ex - 2, y + 1 + dy, c); cv.px(ex - 1, y + dy, c); cv.px(ex, y - 1 + dy, c)
                cv.px(ex + 1, y + dy, c); cv.px(ex + 2, y + 1 + dy, c)
    elif expr == "CURIOUS":                                # one big, one small eye
        cv.rect(lx - 1, y - 2, 3, 4 + (1 if big else 0), c); cv.px(lx, y - 2, glow)
        cv.rect(rx_ - 1, y - 1, 3, 3, c)
        cv.rect(rx_ - 2, y - 4, 4, 1, c)                   # raised brow
    elif expr == "WORRIED":                                # / \\ brows over small eyes
        cv.rect(lx - 1, y, 2, 2, c); cv.rect(rx_, y, 2, 2, c)
        cv.px(lx - 2, y - 3, c); cv.px(lx - 1, y - 3, c); cv.px(lx, y - 4, c); cv.px(lx + 1, y - 4, c)
        cv.px(rx_ - 1, y - 4, c); cv.px(rx_, y - 4, c); cv.px(rx_ + 1, y - 3, c); cv.px(rx_ + 2, y - 3, c)
    else:                                                  # EXCITED: big sparkly eyes
        for ex in (lx, rx_):
            cv.rect(ex - 2, y - 2, 4, 5, c)
            cv.px(ex - 1, y - 1, glow); cv.px(ex + 1, y + 1, C("teal", 2))


def mouth(cv, expr, cx, y, col=None):
    c = col or WHITE
    if expr == "HAPPY":
        cv.px(cx - 2, y, c); cv.rect(cx - 1, y + 1, 3, 1, c); cv.px(cx + 2, y, c)
    elif expr == "CURIOUS":
        cv.rect(cx - 1, y, 2, 2, c)                       # little "o"
    elif expr == "WORRIED":
        cv.px(cx - 2, y + 1, c); cv.px(cx - 1, y, c); cv.px(cx, y + 1, c); cv.px(cx + 1, y, c); cv.px(cx + 2, y + 1, c)
    else:
        cv.rect(cx - 2, y, 5, 2, c); cv.rect(cx - 1, y + 2, 3, 1, C("teal", 2))


def visor_face(expr):
    cv = Canvas(SZ, SZ)
    # rotor: gold stem and two big leaves
    cv.rect(17, 6, 2, 6, C("sun", 2)); cv.px(17, 6, C("sun", 4))
    leaf(cv, 10, 6, 7, 3)
    leaf(cv, 26, 6, 7, 3, flip=True)
    cv.disc(18, 6, 2, C("sun", 1)); cv.px(17, 5, C("sun", 4))
    # body
    cv.rrect(4, 11, 28, 23, C("cream", 2), INK, r=4)
    cv.rect(6, 12, 22, 1, WHITE)
    cv.rect(5, 29, 26, 4, C("cream", 1))
    # gold trim + bolt "ears"
    cv.rect(5, 28, 26, 1, C("sun", 2))
    for ex in (4, 31):
        cv.disc(ex, 21, 2, C("sun", 2)); cv.px(ex, 20, C("sun", 4))
    # visor
    cv.rrect(8, 15, 20, 12, C("teal", 0), INK, r=2)
    cv.rect(9, 16, 18, 1, C("teal", 1))
    cv.rect(9, 25, 18, 1, C("teal", 1))                   # a faint lower scanline
    cv.px(25, 17, C("teal", 3)); cv.px(26, 18, C("teal", 3))  # glint
    eyes(cv, expr, 13, 22, 20)
    mouth(cv, expr, 18, 23)
    S.moss(cv, 27, 31)
    return cv


def gba_bust(expr):
    cv = Canvas(SZ, SZ)
    # rotor in motion: leaves tilted, a motion arc behind
    for k in range(14):
        cv.px(4 + k * 2, 4 + abs(7 - k) // 3, C("leaf", 1))
    leaf(cv, 9, 7, 7, 3, dark=True)
    leaf(cv, 25, 5, 8, 3, flip=True)
    cv.rect(17, 7, 2, 5, C("sun", 1)); cv.px(18, 7, C("sun", 3))
    cv.disc(18, 7, 2, C("sun", 2)); cv.px(17, 6, C("sun", 4))
    # body, three-quarter: light from the top left
    cv.rrect(3, 11, 29, 24, C("cream", 2), INK, r=5)
    for y in range(12, 34):                               # shaded right side, dithered edge
        for x in range(24, 31):
            if x >= 27 or (x + y) % 2 == 0:
                cv.px(x, y, C("cream", 1))
    cv.rect(6, 12, 15, 1, WHITE); cv.rect(5, 13, 2, 6, WHITE)
    cv.rect(4, 30, 27, 1, C("sun", 2)); cv.rect(4, 31, 27, 3, C("cream", 0))
    cv.disc(30, 22, 2, C("sun", 1)); cv.px(29, 21, C("sun", 3))
    # visor, angled: wider on the near side
    cv.rrect(6, 15, 21, 13, C("teal", 0), INK, r=3)
    ellipse(cv, 15, 20, 9, 4, C("teal", 1))
    for k in range(5):
        cv.px(8 + k, 25 - k, C("teal", 2))                # reflection streak
    eyes(cv, expr, 12, 20, 21)
    mouth(cv, expr, 16, 24)
    S.moss(cv, 4, 31, flip=True)
    return cv


def round_chibi(expr):
    cv = Canvas(SZ, SZ)
    # a little three-leaf sprout
    cv.rect(17, 3, 2, 7, C("leaf", 1))
    leaf(cv, 12, 4, 5, 2)
    leaf(cv, 23, 3, 5, 2, flip=True)
    leaf(cv, 18, 1, 2, 2)
    # round body with a bold outline
    cv.disc(18, 21, 14, INK)
    cv.disc(18, 21, 13, C("cream", 2))
    ellipse(cv, 21, 25, 11, 8, C("cream", 1))
    ellipse(cv, 13, 13, 5, 3, WHITE)
    # wide visor
    ellipse(cv, 18, 21, 11, 6, INK)
    ellipse(cv, 18, 21, 10, 5, C("teal", 0))
    ellipse(cv, 16, 19, 7, 2, C("teal", 1))
    eyes(cv, expr, 13, 23, 21, big=True)
    mouth(cv, expr, 18, 24)
    # blush
    cv.rect(7, 26, 3, 1, C("bloom", 1)); cv.rect(27, 26, 3, 1, C("bloom", 1))
    return cv


def directive():
    """Sprig's pre-programmed Directive (D79): playtest #7 asked for it to be clearly
    coming out of her, so it's Sprig herself, her visor showing a warning triangle
    with an exclamation mark instead of her eyes."""
    cv = Canvas(SZ, SZ)
    cv.rect(17, 3, 2, 7, C("leaf", 1))
    leaf(cv, 12, 4, 5, 2)
    leaf(cv, 23, 3, 5, 2, flip=True)
    leaf(cv, 18, 1, 2, 2)
    cv.disc(18, 21, 14, INK)
    cv.disc(18, 21, 13, C("cream", 2))
    ellipse(cv, 21, 25, 11, 8, C("cream", 1))
    ellipse(cv, 13, 13, 5, 3, WHITE)
    # the visor goes dark red while the Directive speaks
    ellipse(cv, 18, 21, 11, 6, INK)
    ellipse(cv, 18, 21, 10, 5, C("red", 0))
    # a warning triangle with an exclamation mark, on the visor
    top, base = 16, 26
    for y in range(top, base + 1):
        half = (y - top) * 0.62
        x0, x1 = round(18 - half), round(18 + half)
        cv.rect(x0, y, x1 - x0 + 1, 1, INK)
    for y in range(top + 2, base):
        half = (y - top - 2) * 0.5
        x0, x1 = round(18 - half), round(18 + half)
        cv.rect(x0, y, x1 - x0 + 1, 1, C("sun", 2))
    cv.rect(18, 19, 1, 4, INK)
    cv.px(18, 24, INK)
    return cv


STYLES = [("VISOR FACE", visor_face), ("GBA BUST", gba_bust), ("ROUND CHIBI", round_chibi)]


def framed(p):
    """The portrait in the dialogue window colours (teal sky, leaf ground)."""
    cv = Canvas(SZ + 2, SZ + 4)
    cv.rect(0, 0, cv.w, cv.h, INK)
    cv.rect(1, 1, SZ, SZ + 2, C("teal", 1))
    cv.rect(1, SZ - 6, SZ, 8, C("leaf", 2))
    cv.blit(p, 1, 2)
    return cv


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    scale, pad = 4, 10
    cell = (SZ + 2) * scale
    label_w = 120
    W = label_w + len(EXPR) * (cell + pad) + pad
    H = 34 + len(STYLES) * ((SZ + 4) * scale + pad) + pad
    sheet = Image.new("RGBA", (W, H), (24, 32, 40, 255))

    def write(text, x, y, col=C("cream", 3), s=2):
        lc = Canvas(text_width(text) + 2, 9)
        lc.text(0, 0, text, col)
        sheet.alpha_composite(Image.fromarray(lc.a, "RGBA").resize((lc.w * s, lc.h * s), Image.NEAREST), (x, y))

    for j, e in enumerate(EXPR):
        write(e, label_w + j * (cell + pad) + 20, 10)
    for i, (name, fn) in enumerate(STYLES):
        y = 34 + i * ((SZ + 4) * scale + pad)
        write(str(i + 1), 12, y + 40, C("sun", 3), 4)
        for k, word in enumerate(name.split()):
            write(word, 12, y + 80 + k * 20)
        for j, e in enumerate(EXPR):
            f = framed(fn(e))
            im = Image.fromarray(f.a, "RGBA").resize((f.w * scale, f.h * scale), Image.NEAREST)
            sheet.alpha_composite(im, (label_w + j * (cell + pad), y))
    path = os.path.join(out, "mockup_sprig_portraits.png")
    sheet.save(path)
    print(path, sheet.size)


if __name__ == "__main__":
    main()
