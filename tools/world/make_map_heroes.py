#!/usr/bin/env python3
"""Draws the heroes' world map sprites. Usage: python3 tools/world/make_map_heroes.py
Sheets have 24x32 frames. Rows: down, left, right, up. Columns: 0 stand, 1 blink, 2-7 walk, 8-13 run.
Every frame keeps an empty border, so neighbouring frames can never bleed into each other."""
import math, os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "environments", "worldmap")
FW, FH, COLS = 24, 32, 14
INK = (14, 11, 22)
LOOK = {
    "ivo": dict(hair="1b1926", hi="4a4664", skin="f0c6a2", eye="f0a800", coat="23202e", trim="ffd400", leg="2f2d40", boot="ffd400"),
    "maren": dict(hair="dfe6f2", hi="ffffff", skin="9c6644", eye="12e0d8", coat="174a68", trim="12c8c0", leg="17344e", boot="12c8c0"),
    "bram": dict(hair="a8431c", hi="dc7434", skin="eab894", eye="4a9a3a", coat="57a83c", trim="6b4026", leg="5c5650", boot="6b4026"),
    "samira": dict(hair="30182a", hi="6a3a52", skin="c48a60", eye="ff8a3c", coat="e0405a", trim="ff9a3c", leg="3a2444", boot="2a1830"),
    "elin": dict(hair="ded6f6", hi="ffffff", skin="f2e6f4", eye="a060ff", coat="2a2038", trim="f4eefc", leg="e6def2", boot="1c1428"),
}


def rgb(h, k=1.0):
    return tuple(int(min(255, int(h[i:i + 2], 16) * k)) for i in (0, 2, 4))


class Frame:
    def __init__(s):
        s.a = np.zeros((FH, FW, 4), np.uint8)

    def px(s, x, y, c):
        if 1 <= x < FW - 1 and 1 <= y < FH - 1:
            s.a[y, x] = (*c, 255)

    def rect(s, x, y, w, h, col, k=1.0):
        for j in range(h):
            for i in range(w):
                s.px(x + i, y + j, rgb(col, k))

    def part(s, x, y, w, h, col, round_=0):
        """A shaded block: light top edge, dark right third, optional cut corners."""
        for j in range(h):
            for i in range(w):
                if round_ and min(i, w - 1 - i) + min(j, h - 1 - j) < round_:
                    continue
                k = 1.18 if j == 0 else .74 if i >= w - max(1, w // 4) else .88 if j == h - 1 else 1.0
                s.px(x + i, y + j, rgb(col, k))

    def limb(s, x0, y0, x1, y1, w, col, k=1.0):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for t in range(n + 1):
            s.rect(round(x0 + (x1 - x0) * t / n), round(y0 + (y1 - y0) * t / n), w, 1, col, k)

    def ink(s):
        al = s.a[..., 3] > 0
        o = np.zeros_like(al)
        o[1:] |= al[:-1]; o[:-1] |= al[1:]; o[:, 1:] |= al[:, :-1]; o[:, :-1] |= al[:, 1:]
        s.a[o & ~al] = (*INK, 255)


def legs(f, h, side, p, run, cx, hip):
    c = LOOK[h]
    amp, up = (5, 4) if run else (3, 2)
    for near in (False, True):
        q = None if p is None else p + (0 if near else math.pi)
        k = 1.0 if near else .68
        fx = 0
        if side:
            fx = round(-amp * math.cos(q)) if p is not None else fx
            ly = round(up * max(0, math.sin(q))) if p is not None else 0
            f.limb(cx - 1, hip, cx - 1 + fx, 27 - ly, 3, c["leg"], k)
            f.rect(cx - 2 + fx, 28 - ly, 4, 2, c["leg"], k * .55)
            f.rect(cx - 2 + fx, 27 - ly, 4, 1, c["boot"], k)
        else:
            ly = round(up * max(0, math.sin(q))) if p is not None else 0
            x = cx - 4 if near else cx + 1
            f.part(x, hip, 3, 28 - ly - hip, c["leg"])
            f.rect(x, 27 - ly, 3, 1, c["boot"], .9)
            f.rect(x, 28 - ly, 3, 2, c["leg"], .55)


def skirt(f, c, cx, y0, y1, lag):
    """Bell skirt with a lace hem that swings with the step."""
    for y in range(y0, y1 + 1):
        half = 3 + (y - y0) // 2 + (1 if y > y0 else 0)
        off = round(lag * (y - y0) / max(1, y1 - y0))
        for x in range(cx - half + off, cx + half + off):
            fold = (x - cx - off) % 3 == 0
            f.px(x, y, rgb(c["trim"] if y == y1 else "7a48c0" if y == y1 - 2 else c["coat"], .8 if fold else 1.15))


def veil(f, x0, x1, y0, y1, lag):
    """See-through: tints whatever is under it, with a dotted lace edge."""
    for y in range(y0, y1 + 1):
        off = round(lag * (y - y0) / 8)
        for x in range(x0 + off, x1 + off + 1):
            if not (1 <= x < FW - 1 and 1 <= y < FH - 1):
                continue
            edge = y == y1 or x in (x0 + off, x1 + off)
            if edge and (x + y) % 2 == 0:
                f.px(x, y, rgb("3a2a52"))
            elif f.a[y, x, 3]:
                f.a[y, x, :3] = (f.a[y, x, :3] * .72 + np.array(rgb("3a2a52")) * .28).astype(np.uint8)


def frame(h, d, col):
    c = LOOK[h]
    f = Frame()
    run = col >= 8
    step = None if col < 2 else (col - 2) % 6
    p0 = None if step is None else step * math.tau / 6
    side = d in (1, 2)
    small = {"samira": 2, "elin": 5}.get(h, 0)
    big = 1 if h == "bram" else 0
    bob = 0 if p0 is None else (1 if step % 3 == 1 else 0) * (2 if run else 1)
    lag = 0 if p0 is None else round(math.sin(p0 - .9) * (1.6 if run else 1.1))
    lean = 2 if run and side else 0
    cx = 12
    top = 4 + small - bob                       # top of the head
    chest, hip = top + 12, 24 - bob
    sway = (3 if run else 0) + lag if side else lag

    # things that hang behind the body
    if h == "samira":
        for j in range(hip - chest + 3):
            w = 9 + j // 3
            f.rect(cx - w // 2 + (sway * j // 7), chest + j, w, 1, c["coat"], .7 if d != 3 else 1.0)
    if h == "maren" and d == 0:
        for j in range(10):
            f.rect(cx + 5 + (lag * j // 6), top + 7 + j, 2, 1, c["hair"], .72 if j % 3 == 2 else .92)
        f.rect(cx + 5 + lag, top + 17, 2, 1, c["trim"])

    if h == "elin" and side:
        for j in range(9):
            f.rect(cx + 2 + (sway * j // 7), top + 8 + j, 4, 1, c["hair"], .8)

    # legs
    if p0 is None:
        if side:
            f.part(cx - 2, hip, 4, 28 - hip, c["leg"]); f.rect(cx - 2, 27, 4, 1, c["boot"], .9); f.rect(cx - 3, 28, 5, 2, c["leg"], .55)
        else:
            legs(f, h, False, None, False, cx, hip)
    else:
        legs(f, h, side, p0, run, cx, hip)

    swing = 0 if p0 is None else math.cos(p0)
    bx = cx - lean
    if side:
        # far arm, body, near arm
        f.limb(bx, chest + 1, round(bx + swing * (5 if run else 3)), chest + 6, 2, c["coat"], .55)
        f.part(bx - 3 - big, chest, 6 + big * 2, hip - chest + 1, c["coat"], 1)
        f.rect(bx - 3 - big, hip - 1, 6 + big * 2, 1, c["trim"])
        if h == "ivo":
            f.rect(bx - 3, chest + 2, 6, 1, c["trim"]); f.part(bx + 1, hip - 3, 4, 4, c["trim"])
        if h == "samira":
            f.rect(bx - 2, chest, 5, 2, "3a2048")
        if h == "elin":
            skirt(f, c, bx, chest + 4, hip + 2, lag)
        ax = round(bx - 1 - swing * (5 if run else 3))
        f.limb(bx - 1, chest + 1, ax, chest + 6, 2, c["coat"], 1.25 if h in ("ivo", "maren") else .82)
        f.rect(ax, chest + 6, 2, 2, c["skin"])
        if h == "bram":
            f.part(bx - 3, chest - 1, 6, 3, "c4cad4", 1)
    else:
        w = 8 + big * 2 - (1 if small else 0)
        x = cx - w // 2
        f.part(x, chest, w, hip - chest + 1, c["coat"], 1)
        if h == "ivo":
            f.rect(x, chest + 3, w, 1, c["trim"]); f.rect(x, hip - 1, w, 1, c["trim"])
            for j in range(6):
                f.rect(x + 1 + j, chest + 1 + j, 1, 1, "8a8698")
            if d == 0:
                f.rect(cx - 1, chest, 2, 2, c["trim"])
            else:
                f.part(cx, hip - 3, 5, 4, c["trim"])
        elif h == "maren":
            f.rect(x, chest + 2, w, 1, c["trim"]); f.rect(cx - 1, chest + 3, 2, 4, c["trim"], .7); f.rect(x, hip - 1, w, 1, "0c2438")
        elif h == "bram":
            for j in range(1, 7, 2):
                f.rect(x + 1, chest + j, w - 2, 1, c["coat"], .78)
            f.limb(x + 2, chest, x + (2 if d == 0 else 6), hip - 2, 1, c["trim"]); f.limb(x + w - 3, chest, x + w - (3 if d == 0 else 7), hip - 2, 1, c["trim"])
            f.rect(x, hip - 1, w, 1, c["trim"])
        elif h == "elin":
            skirt(f, c, cx, chest + 4, hip + 2, lag)
            f.rect(cx - 2, chest, 4, 1, c["trim"]); f.px(cx - 1, chest + 1, rgb("a060ff")); f.px(cx, chest + 1, rgb("a060ff"))
        else:
            f.rect(x - 1, hip - 1, w + 2, 2, c["coat"]); f.rect(x - 1, hip + 1, w + 2, 1, c["trim"])
            f.rect(cx - 1, chest + 2, 1, hip - chest, "3a2048") if d == 0 else None
            f.rect(x + 1, chest, w - 2, 2, "3a2048")
        for s in (-1, 1):
            lift = round(swing * s * (3 if run else 1.4))
            ax = x - 2 if s < 0 else x + w
            f.limb(ax, chest + 1, ax, chest + 5 - max(0, lift), 2, c["coat"], 1.15 if s < 0 else .72)
            f.rect(ax, chest + 6 - max(0, lift), 2, 2, c["skin"], 1.0 if s < 0 else .85)
        if h == "bram":
            f.part(x - 2, chest - 1, 4, 3, "c4cad4", 1); f.part(x + w - 2, chest - 1, 4, 3, "9aa2ae", 1)

    # head
    hx = cx - 5 - (lean + 1 if side and run else 1 if side else 0)
    f.part(hx, top + 2, 10, 10, c["skin"], 1)
    hair, hi = c["hair"], c["hi"]
    blink = col == 1
    if d == 0:
        for ex in (hx + 2, hx + 7):
            if blink:
                f.rect(ex - (ex > cx), top + 8, 2, 1, "2a1a24")
            else:
                f.rect(ex, top + 7, 1, 3, "14101c"); f.rect(ex + (1 if ex < cx else -1), top + 7, 1, 2, "ffffff"); f.px(ex, top + 8, rgb(c["eye"]))
                f.rect(ex - (ex > cx), top + 6, 2, 1, hair if h != "maren" else "5a4438")
        f.rect(hx + 4, top + 10, 2, 1, c["skin"], .66)
        f.px(hx + 1, top + 10, rgb(c["skin"], .88)); f.px(hx + 8, top + 10, rgb(c["skin"], .7))
    elif side:
        if blink:
            f.rect(hx + 1, top + 8, 2, 1, "2a1a24")
        else:
            f.rect(hx + 1, top + 7, 1, 3, "14101c"); f.rect(hx + 2, top + 7, 1, 2, "ffffff"); f.px(hx + 1, top + 8, rgb(c["eye"]))
        f.px(hx - 1, top + 9, rgb(c["skin"]))
        f.rect(hx, top + 10, 2, 1, c["skin"], .66)
        f.rect(hx + 6, top + 8, 2, 2, c["skin"], .78)

    cap = 10 if d == 3 else 4
    if h == "ivo":
        f.part(hx - 1, top, 12, cap, hair, 1)
        for i, (sx, hh) in enumerate([(0, 2), (3, 3), (6, 2), (9, 3)]):
            for j in range(hh):
                f.rect(hx + sx + (sway if j else 0) * (1 if side else 0) // 2, top - 1 - j, max(1, 3 - j), 1, hair)
        f.rect(hx + 1, top + 1, 3, 1, hi)
        if d == 0:
            f.rect(hx - 1, top + 3, 2, 5, hair); f.rect(hx + 9, top + 3, 2, 5, hair, .8)
            f.rect(hx + 3, top + 4, 1, 2, hair); f.rect(hx + 6, top, 2, 6, "fff0a0"); f.px(hx + 6, top + 6, rgb("fff0a0"))
        elif side:
            f.part(hx + 5, top + 3, 6, 6, hair); f.rect(hx + 10 + max(0, sway) // 2, top + 5, 2, 2, hair); f.rect(hx + 2, top, 2, 5, "fff0a0")
        else:
            for i in range(0, 10, 3):
                f.rect(hx + i, top + 10, 2, 1 + (i // 3 + lag) % 2, hair)
    elif h == "maren":
        f.part(hx - (0 if side else 1), top, 11 if side else 12, cap - (1 if d == 0 else 0), hair, 2)
        f.rect(hx + 1, top + 1, 4, 1, hi)
        gx = hx - (0 if side else 1)
        f.rect(gx, top + 3, 11 if side else 12, 1, "17344e")
        if d == 0:
            f.part(hx, top + 2, 4, 3, c["trim"], 1); f.part(hx + 6, top + 2, 4, 3, c["trim"], 1); f.px(hx + 1, top + 3, (255, 255, 255)); f.px(hx + 7, top + 3, (255, 255, 255))
            f.rect(hx - 1, top + 5, 1, 4, hair, .8); f.rect(hx + 9, top + 5, 2, 3, hair, .8)
        elif side:
            f.part(hx + 1, top + 2, 4, 3, c["trim"], 1); f.px(hx + 2, top + 3, (255, 255, 255)); f.part(hx + 6, top + 4, 5, 4, hair)
        if side:
            for j in range(11):
                f.rect(hx + 10 + round(sway * j / 8), top + 6 + j, 2, 1, hair, .74 if j % 3 == 2 else 1.0)
            f.rect(hx + 10 + round(sway * 10 / 8), top + 17, 2, 1, c["trim"])
        elif d == 3:
            for j in range(13):
                f.rect(cx - 1 + round(lag * j / 9), top + 5 + j, 3, 1, hair, .74 if j % 3 == 2 else 1.1)
            f.rect(cx - 1 + lag, top + 18, 3, 1, c["trim"])
    elif h == "bram":
        f.part(hx - (0 if side else 1), top, 11 if side else 12, cap, hair, 1)
        for i in range(0, 9, 3):
            f.rect(hx + i + (1 if side and lag > 0 else 0), top - 1 - (i == 3), 3, 1 + (i == 3), hair, 1.1)
        f.rect(hx + 1, top + 1, 4, 1, hi)
        if d == 0:
            f.rect(hx - 1, top + 3, 1, 5, hair); f.rect(hx + 10, top + 3, 1, 5, hair, .8)
            f.part(hx, top + 9, 10, 4, hair, 1); f.rect(hx + 4, top + 10, 2, 1, "7a2c20"); f.rect(hx + 3, top + 9, 4, 1, hi, .9)
        elif side:
            f.part(hx + 6, top + 3, 5, 5, hair); f.part(hx - 1, top + 9, 8, 4, hair, 1); f.rect(hx + 5, top + 7, 2, 3, hair)
    elif h == "elin":
        f.part(hx - (0 if side else 1), top, 11 if side else 12, cap, hair, 2)
        f.rect(hx + 1, top + 1, 4, 1, hi)
        if d == 0:
            f.rect(hx, top + 4, 10, 1, hair)
            for s in (hx - 1, hx + 9):
                f.part(s + (lag if s > cx else 0), top + 4, 2, 11, hair)
        elif side:
            f.part(hx + 5, top + 3, 6, 9, hair, 1); f.rect(hx, top + 4, 4, 1, hair)
        else:
            f.part(hx - 1 + lag, top + 8, 12, 8, hair, 1)
        veil(f, hx - 1, hx + 10 + (1 if side else 0), top + (3 if d == 0 else 1), top + (5 if d == 0 else 14), 0 if d == 0 else sway)
        f.rect(hx + 1, top - 1, 8, 1, c["coat"]); f.px(hx + 2, top - 2, rgb("a060ff")); f.px(hx + 7, top - 2, rgb("a060ff")); f.rect(hx + 3, top - 2, 4, 1, c["coat"])
        for i in range(0, 10, 2):
            f.px(hx + i, top, rgb(c["trim"]))
    else:
        f.part(hx - 2, top - 1, 14, 5 if d != 3 else 13, hair, 2)
        for i, (sx, sy) in enumerate([(-3, 3), (11, 3), (-3, 7), (11, 7), (-2, 10), (10, 10)]):
            if side and sx < 0:
                continue
            f.part(hx + sx + (lag if sy > 5 else 0), top + sy, 3, 4, hair, 1)
        f.rect(hx + 1, top, 3, 1, hi); f.rect(hx + 7, top + 1, 2, 1, hi)
        if d == 0:
            f.rect(hx - 1, top + 3, 12, 1, "6a3a2a"); f.part(hx, top + 1, 4, 4, "ffb040", 1); f.part(hx + 6, top + 1, 4, 4, "ffb040", 1); f.px(hx + 1, top + 2, (255, 246, 200)); f.px(hx + 7, top + 2, (255, 246, 200))
        elif side:
            f.part(hx + 5, top + 3, 7, 9, hair, 1); f.rect(hx - 1, top + 3, 12, 1, "6a3a2a"); f.part(hx, top + 1, 4, 4, "ffb040", 1); f.px(hx + 1, top + 2, (255, 246, 200))
        else:
            for i, j in ((1, 4), (6, 3), (3, 8), (8, 7)):
                f.rect(hx + i, top + j, 2, 1, hi)
    f.ink()
    a = f.a
    assert (a[1:-1, 1:-1, 3].sum() > 0)
    return a[:, ::-1] if d == 2 else a


if __name__ == "__main__":
    for h in LOOK:
        sheet = np.zeros((FH * 4, FW * COLS, 4), np.uint8)
        for d in range(4):
            for col in range(COLS):
                sheet[d * FH:(d + 1) * FH, col * FW:(col + 1) * FW] = frame(h, d, col)
        Image.fromarray(sheet).save(f"{OUT}/{h}.png")
