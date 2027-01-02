#!/usr/bin/env python3
"""Draws the pixel-art world map, its walk mask and the four hero map sprites. Usage: python3 tools/world/make_worldmap.py"""
import json, math, os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "environments", "worldmap")
W, H = 960, 640
rng = np.random.default_rng(22)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
CITY = {k: v["map_position"] for k, v in json.load(open(os.path.join(ROOT, "game/data/locations.json"))).items()}


def hx(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def noise(scale, seed, octaves=4):
    out = np.zeros((H, W), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        r = np.random.default_rng(seed + o)
        s = scale / 2 ** o
        gh, gw = int(H / s) + 3, int(W / s) + 3
        g = r.random((gh, gw)).astype(np.float32)
        y, x = Y / s, X / s
        yi, xi = y.astype(int), x.astype(int)
        fy, fx = y - yi, x - xi
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        v = (g[yi, xi] * (1 - fx) + g[yi, xi + 1] * fx) * (1 - fy) + (g[yi + 1, xi] * (1 - fx) + g[yi + 1, xi + 1] * fx) * fy
        out += v * amp; tot += amp; amp *= 0.5
    return out / tot


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16
DITHER = np.tile(BAYER, (H // 4, W // 4))


def ramp(v, cols):
    """Dithered palette ramp: v in 0..1."""
    cols = np.array([hx(c) for c in cols])
    i = np.clip(np.floor(v * (len(cols) - 1) + DITHER), 0, len(cols) - 1).astype(int)
    return cols[i]


def segdist(a, b):
    ax, ay, bx, by = *a, *b
    dx, dy = bx - ax, by - ay
    t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(X - ax - t * dx, Y - ay - t * dy)


def polydist(pts):
    return np.min([segdist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)], axis=0)


# --- land and biomes -----------------------------------------------------
n1, n2, n3 = noise(140, 1), noise(60, 9), noise(24, 30, 3)
wx, wy = (noise(90, 50) - .5) * 130, (noise(90, 60) - .5) * 130
cx, cy = X + wx, Y + wy
coast = 1 - np.maximum(np.abs(X - W / 2) / (W / 2), np.abs(Y - H / 2) / (H / 2)) ** 3
land = coast * .75 + n1 * .5 - .52
bay = np.hypot((X - 790) / 215, (Y - 520) / 175)
land -= np.clip(1.25 - bay, 0, 1) * 1.1
for k in ("kilowatt", "windrow", "ochre", "seam"):
    land += np.clip(1 - np.hypot(X - CITY[k][0], Y - CITY[k][1]) / 90, 0, 1) * .6
isles = [(744, 472, 34), (684, 560, 20), (842, 430, 24), (820, 560, 28), (880, 510, 14), (640, 500, 16)]
for ix, iy, r in isles:
    land += np.clip(1 - np.hypot(X - ix, Y - iy) / r, 0, 1) * 1.3

ROADS = [
    [CITY["kilowatt"], (232, 380), (222, 306), (268, 250), CITY["windrow"]],
    [CITY["windrow"], (386, 160), (470, 132), (560, 168), CITY["ochre"]],
    [CITY["ochre"], (672, 240), (648, 312), (676, 384), CITY["undertow"]],
    [CITY["kilowatt"], (290, 470), (376, 430), (420, 372), CITY["seam"]],
    [CITY["seam"], (552, 336), (648, 312)],
]
ROADS = [[(float(x), float(y)) for x, y in r] for r in ROADS]


def smooth(pts, it=3):
    for _ in range(it):
        q = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        pts = q + [pts[-1]]
    return pts


road = np.min([polydist(smooth(r, 2)) for r in ROADS], axis=0)
road_w = road + (n3 - .5) * 3
is_land = land > 0
causeway = (road < 5) & ~is_land

seeds = {"kilowatt": [(200, 440), (110, 520), (330, 560), (90, 360)], "windrow": [(312, 184), (150, 150), (180, 250), (430, 90)],
         "ochre": [(648, 168), (830, 130), (820, 260), (560, 90)], "undertow": [(744, 472), (620, 440), (560, 570)], "seam": [(480, 312)]}
names = list(seeds)
dist = np.stack([np.min([np.hypot(cx - x, cy - y) for x, y in seeds[k]], axis=0) for k in names])
dist[4] += 62
biome = np.argmin(dist, axis=0)

img = np.zeros((H, W, 3), np.float32)
tex = np.clip(n2 * .9 + n3 * .5 - .2, 0, 1)
RAMPS = {
    0: ["1a1438", "241c4c", "322662", "42307a", "3a2a70"],
    1: ["2e7a3a", "3f9444", "57ad4a", "79c456", "9ad768"],
    2: ["c98a3e", "dca04a", "ecb85c", "f5cc78", "fbdd98"],
    3: ["2f8a72", "44a584", "66bf92", "8fd6a2", "d9e8b0"],
    4: ["3a2a66", "52398c", "7450b4", "a07cdc", "d0b8f8"],
}
for b, cols in RAMPS.items():
    m = biome == b
    img[m] = ramp(tex, cols)[m]
# dune ridges, circuit lines, field rows, seam cracks
ridge = np.sin((Y + np.sin(X / 23 + n1 * 6) * 9 + n2 * 20) / 4.2)
img[(biome == 2) & (ridge > .82)] = hx("d2934a")
img[(biome == 2) & (ridge < -.93)] = hx("ffe8b0")
gx, gy = (X.astype(int) % 24), (Y.astype(int) % 24)
cell = (np.sin((X // 24) * 12.9 + (Y // 24) * 78.2) * 43758.5) % 1
circ = ((gx == 5) & (cell > .45)) | ((gy == 9) & (cell < .6)) | ((gx == 17) & (gy < 9) & (cell > .7))
img[(biome == 0) & circ] = hx("6a3ab0")
img[(biome == 0) & (gx == 5) & (gy == 9) & (cell > .3)] = hx("19e0ff")
fld = (noise(70, 77, 1) > .62) & (biome == 1)
img[fld & (Y.astype(int) % 4 == 0)] = hx("d8b84a")
img[fld & (Y.astype(int) % 4 == 1)] = hx("b8963a")
v = np.abs(noise(46, 91, 2) - .5)
img[(biome == 4) & (v < .014)] = hx("ffffff")
img[(biome == 4) & (v >= .014) & (v < .03)] = hx("c060ff")

# roads
m = is_land & (road_w < 5); img[m] = img[m] * .72
m = is_land & (road_w < 3.6)
RC = {0: "8a6ad0", 1: "e2c88a", 2: "a8683a", 3: "ead9a0", 4: "f0e4ff"}
for b, c in RC.items():
    img[m & (biome == b)] = hx(c)
img[m & (n3 > .6)] *= .9

# sea
seav = np.clip(-land * 1.6, 0, 1)
sea = ramp(1 - np.clip(seav * 1.7, 0, 1), ["173a7a", "1c4f94", "2070ae", "2a97c0", "45c0cc"])
wave = np.sin(Y / 3.1 + np.sin(X / 17) * 2 + n2 * 9)
sea[(wave > .96) & (n3 > .55)] = hx("7fe0e0")
img[~is_land] = sea[~is_land]
img[~is_land & (land > -.035)] = hx("e8fff6")
img[~is_land & (land > -.02)] = hx("ffffff")
beach = is_land & (land < .035)
img[beach] = hx("f3e2aa"); img[is_land & (land < .012)] = hx("c9a86a")
img[beach & (biome == 0)] = hx("5a4690")
# causeway planks over water
img[causeway] = hx("9a6a44")
img[causeway & (road > 3.6)] = hx("5a3a2a")
img[causeway & (road <= 3.6) & ((X + Y).astype(int) % 4 == 0)] = hx("7a5034")

blocked = ~(is_land | causeway)


# --- sprites --------------------------------------------------------------
def put(px, py, c):
    px, py = int(px), int(py)
    if 0 <= px < W and 0 <= py < H:
        img[py, px] = c


def rect(x, y, w, h, c):
    x, y, w, h = int(x), int(y), int(w), int(h)
    img[max(y, 0):max(y + h, 0), max(x, 0):max(x + w, 0)] = hx(c)


def shadow(x, y, rx, ry):
    m = ((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 < 1
    img[m] *= .68


def blob(x, y, r, cols, ry=None):
    ry = ry or r
    x0, x1, y0, y1 = int(x - r - 1), int(x + r + 2), int(y - ry - 1), int(y + ry + 2)
    for j in range(y0, y1):
        for i in range(x0, x1):
            d = ((i - x) / r) ** 2 + ((j - y) / ry) ** 2
            if d <= 1:
                l = (-(i - x) / r - (j - y) / ry) * .5
                put(i, j, hx(cols[0]) if d > .78 else hx(cols[3] if l > .42 else cols[2] if l > -.05 else cols[1]))


def mountain(x, y, h, cols):
    for j in range(h):
        w = int(j * .78 + math.sin(j * 1.3 + x) * 1.2)
        for i in range(-w, w + 1):
            edge = abs(i) >= w or j == h - 1
            ridge_x = math.sin(j * .5 + x) * 2.5 + j * .12
            c = cols[1] if i > ridge_x else cols[2]
            if j < h * .3 + math.sin(i * 1.7) * 2 and not edge:
                c = cols[3] if i <= ridge_x else cols[4]
            if not edge and i > ridge_x and (i * 2 + j) % 7 == 0:
                c = cols[0]
            put(x + i, y - h + j, hx(cols[0]) if edge else hx(c))


TREES = {0: ["0e0a24", "2a1a5a", "5a2f9a", "ff2f8e"], 1: ["17502c", "2b7a38", "4aa244", "8ed45a"],
         2: ["2f5a34", "3f7a40", "5e9c4c", "9ac85e"], 3: ["1a5a54", "2b8a74", "4ab890", "9ae8b8"], 4: ["3a1f70", "7a4ad0", "b890ff", "ffffff"]}
MOUNT = {0: ["120e2a", "2a2150", "3f3270", "b04adf", "6a2a9a"], 1: ["2a3a34", "50665a", "7a927a", "f4fff0", "c4d8cc"],
         2: ["6a3420", "98502c", "c4743c", "f0b868", "d08a48"], 3: ["204a50", "3a7070", "5c9a90", "e8fff4", "b0d8d0"], 4: ["2a1a50", "4a3088", "7a58c4", "ffffff", "c8b0ff"]}
clear = lambda x, y, r: road[int(y), int(x)] > r and all(math.hypot(x - c[0], y - c[1]) > 54 for c in CITY.values())
items = []
mn = noise(80, 121, 2)
for gy_ in range(14, H - 6, 9):
    for gx_ in range(8, W - 8, 9):
        x, y = gx_ + int(rng.integers(-3, 4)), gy_ + int(rng.integers(-3, 4))
        x, y = min(max(x, 4), W - 5), min(max(y, 4), H - 5)
        if land[y, x] < .1 or not clear(x, y, 12):
            continue
        b = int(biome[y, x])
        # ranges follow biome borders
        s = np.sort(dist[:, y, x]); border = s[1] - s[0]
        if border < 20 + mn[y, x] * 14 and rng.random() < .75:
            if road[y, x] > 20 and math.hypot(x - 480, y - 312) > 66:
                items.append((y, "m", x, b, int(rng.integers(15, 27))))
        elif n2[y, x] > (.5 if b in (1, 3) else .66) and rng.random() < .7:
            items.append((y, "t", x, b, int(rng.integers(4, 7))))
for y, kind, x, b, s in sorted(items):
    if kind == "m":
        shadow(x + 3, y, s * .8, 3); mountain(x, y, s, MOUNT[b])
        blocked |= (np.abs(X - x) < s * .7) & (Y > y - 9) & (Y < y + 2)
    else:
        shadow(x + 1, y, s * .9, 2)
        if b == 2:
            rect(x - 1, y - 9, 3, 9, "3f7a40"); rect(x - 4, y - 6, 2, 3, "3f7a40"); rect(x - 4, y - 4, 4, 1, "3f7a40")
            rect(x + 3, y - 8, 2, 4, "3f7a40"); rect(x + 1, y - 5, 4, 1, "3f7a40"); rect(x - 1, y - 9, 1, 8, "9ac85e")
        elif b == 0:
            rect(x, y - 11, 1, 11, "0e0a24"); rect(x - 3, y - 11, 7, 1, "0e0a24"); put(x - 3, y - 10, hx("ff2f8e")); put(x + 3, y - 10, hx("19e0ff"))
        elif b == 4:
            for j in range(9):
                w = min(j // 2, (9 - j))
                rect(x - w, y - 9 + j, w * 2 + 1, 1, "b890ff"); put(x - w, y - 9 + j, hx("ffffff"))
        else:
            rect(x, y - 3, 2, 3, "5a3a24"); blob(x, y - s, s, TREES[b], s * .9)


# --- towns (about 72 px wide) --------------------------------------------
def house(x, y, w, h, wall, roof, lit="ffe08a", dark="20182c"):
    rect(x - 1, y - h - 1, w + 2, h + 2, dark); rect(x, y - h, w, h, wall)
    rect(x + w * 2 // 3, y - h, w - w * 2 // 3, h, roof if False else wall)
    img[y - h:y, x + w * 2 // 3:x + w] *= .78
    for j in range(5):
        rect(x - 2 + j, y - h - 1 - j, w + 4 - 2 * j, 1, roof)
    for i in range(2, w - 2, 4):
        rect(x + i, y - h + 3, 2, 2, lit)


def town_kilowatt(x, y):
    shadow(x, y + 6, 46, 12)
    cols = ["2a2058", "3a2a78", "4a3694", "322466"]
    for i, (dx, w, h, dy) in enumerate([(-38, 11, 26, -8), (-26, 12, 40, -10), (-13, 10, 31, -12), (14, 12, 44, -11), (27, 11, 29, -9), (-32, 13, 18, 4), (-17, 11, 24, 5), (10, 13, 21, 5), (25, 14, 16, 5)]):
        bx, by = x + dx, y + dy
        rect(bx - 1, by - h - 1, w + 2, h + 2, "0c0820"); rect(bx, by - h, w, h, cols[i % 4]); img[by - h:by, bx + w - 3:bx + w] *= .7
        for j in range(by - h + 3, by - 2, 4):
            for k in range(bx + 2, bx + w - 3, 3):
                if rng.random() < .7:
                    put(k, j, hx(["ffd400", "19e0ff", "ff2f8e"][int(rng.integers(3))])); put(k, j + 1, hx("8a6a30"))
        rect(bx, by - h, w, 1, ["ff2f8e", "19e0ff"][i % 2])
    for j in range(58):
        w = max(1, int(7 - j * .12)); rect(x - w // 2, y - 6 - j, w, 1, "17103a")
        if j % 9 == 4:
            rect(x - w // 2 - 2, y - 6 - j, w + 4, 2, "ffd400" if j % 2 else "ff2f8e")
    rect(x - 7, y - 4, 15, 12, "0c0820"); rect(x - 5, y - 2, 11, 10, "ff2f8e"); rect(x - 3, y, 7, 8, "0c0820")


def town_windrow(x, y):
    shadow(x, y + 6, 46, 12)
    for dx, dy, w, h in [(-38, -6, 16, 9), (-16, -12, 14, 9), (18, -8, 17, 9), (-34, 8, 17, 9), (16, 9, 18, 10), (-10, 4, 15, 9)]:
        house(x + dx, y + dy, w, h, "f4e6c0", ["c8503a", "d88a3a"][abs(dx) % 2], "7a5a3a", "4a3020")
    for mx, my, s in [(-22, -14, 1), (30, -14, 1), (4, -16, 1.5)]:
        bx, by = x + mx, y + my; hgt = int(22 * s)
        for j in range(hgt):
            w = int(2 + j * .2); rect(bx - w, by - hgt + j, w * 2, 1, "fff6dc"); rect(bx + w - 2, by - hgt + j, 2, 1, "c8b48a")
        rect(bx - 3, by - hgt - 3, 6, 4, "c8503a")
        L = int(13 * s)
        for a in range(4):
            ang = .5 + a * math.pi / 2
            for t in range(3, L):
                for k in (0, 1, 2):
                    put(bx + math.cos(ang) * t - math.sin(ang) * k, by - hgt + math.sin(ang) * t + math.cos(ang) * k, hx("6a4a30") if k == 0 else hx("ffffff"))


def town_ochre(x, y):
    shadow(x, y + 6, 46, 12)
    for dx, dy, w, h in [(-38, -4, 17, 15), (-20, -12, 15, 22), (20, -6, 18, 17), (-30, 8, 20, 12), (12, 9, 24, 12)]:
        bx, by = x + dx, y + dy
        rect(bx - 1, by - h - 1, w + 2, h + 2, "5a2a18"); rect(bx, by - h, w, h, "e8a85a"); img[by - h:by, bx + w - 5:bx + w] *= .76
        for k in range(bx, bx + w, 4):
            rect(k, by - h - 3, 2, 3, "e8a85a")
        for k in range(bx + 3, bx + w - 5, 5):
            rect(k, by - h + 4, 2, 4, "4b2a80")
    blob(x + 1, y - 20, 15, ["3a2a9a", "4b3bd6", "7a8cff", "dff4ff"], 15); rect(x - 15, y - 14, 33, 16, "5a2a18"); rect(x - 14, y - 14, 31, 15, "f0b868")
    rect(x - 2, y - 41, 1, 8, "ffd400"); rect(x - 4, y - 8, 11, 9, "4b2a80"); rect(x - 2, y - 6, 7, 7, "ffe08a")
    for s in (-27, 28):
        rect(x + s, y - 40, 5, 34, "f0b868"); rect(x + s + 3, y - 40, 2, 34, "b8743a"); blob(x + s + 2, y - 42, 4, ["3a2a9a", "4b3bd6", "7a8cff", "dff4ff"])


def town_undertow(x, y):
    m = ((X - x) / 46) ** 2 + ((Y - y) / 24) ** 2 < 1
    img[m & ~is_land] = hx("2aa8c0")
    for dx, dy, w in [(-44, 6, 40), (2, 8, 42), (-30, -8, 60), (-6, -6, 12)]:
        rect(x + dx, y + dy, w, 4, "8a5a3a"); rect(x + dx, y + dy + 4, w, 1, "4a2a20")
        for k in range(x + dx + 2, x + dx + w, 7):
            rect(k, y + dy + 5, 2, 5, "4a2a20")
    for i, (dx, dy, w, h) in enumerate([(-42, 5, 14, 9), (-25, 5, 13, 12), (10, 7, 15, 10), (29, 7, 13, 8), (-28, -9, 14, 11), (16, -9, 14, 12)]):
        house(x + dx, y + dy, w, h, ["fff0e0", "9ae8e0", "ffc8b0"][i % 3], ["ff7a66", "12a8a8", "ff7a66"][i % 3], "0e5a66", "143a4a")
    for j in range(40):
        w = 5 - j // 12; rect(x - w, y - 8 - j, w * 2, 1, "ffffff" if (j // 7) % 2 else "ff6a58")
    rect(x - 4, y - 54, 8, 6, "ffe878"); rect(x - 5, y - 56, 10, 2, "143a4a")


def town_seam(x, y):
    m = ((X - x) / 44) ** 2 + ((Y - y) / 20) ** 2
    img[m < 1] = hx("2a1560"); img[(m < .8)] = hx("14083a")
    for j in range(-62, 14):
        w = max(1, int((1 - abs(j + 20) / 42) * 9 + math.sin(j * .7) * 2)) if abs(j + 20) < 42 else 1
        c = x + int(math.sin(j * .22) * 4)
        rect(c - w - 2, y + j, w * 2 + 4, 1, "8a5cff"); rect(c - w, y + j, w * 2, 1, "ffffff")
    for dx, dy, s in [(-34, -10, 9), (-22, -32, 6), (30, -14, 10), (20, -38, 5), (-14, 6, 5), (24, 8, 6)]:
        for j in range(s):
            ww = min(j + 1, s - j); rect(x + dx - ww, y + dy + j, ww * 2, 1, "b890ff" if j < s / 2 else "5a3aa8")


for name, fn in [("kilowatt", town_kilowatt), ("windrow", town_windrow), ("ochre", town_ochre), ("undertow", town_undertow), ("seam", town_seam)]:
    fn(*CITY[name])
    cx_, cy_ = CITY[name]
    blocked &= ~(((X - cx_) / 48) ** 2 + ((Y - cy_ - 4) / 18) ** 2 < 1)
blocked &= ~(road < 7)
os.makedirs(OUT, exist_ok=True)
rgb = np.clip(img, 0, 255).astype(np.uint8)
Image.fromarray(rgb).save(f"{OUT}/map.png")
Image.fromarray(np.where(blocked, 0, 255).astype(np.uint8)).resize((W // 4, H // 4), Image.BOX).point(lambda v: 255 if v > 127 else 0).save(f"{OUT}/walk_mask.png")


# --- hero sprites: 16x24, rows = down, left, right, up; 4 walk frames ------
HERO = {
    "ivo": dict(hair="14121c", hair2="3a3648", streak="fff2a8", skin="eabf98", coat="1c1a26", trim="ffd400", leg="2c2a3a"),
    "maren": dict(hair="dfe6f0", hair2="a8b4c8", streak="12c8c0", skin="96603e", coat="0f6a78", trim="12c8c0", leg="16303c"),
    "bram": dict(hair="8a3a1c", hair2="5e2410", streak="8a3a1c", skin="e0ac86", coat="8a7a54", trim="5fbf3a", leg="40362a"),
    "samira": dict(hair="2a1620", hair2="4a2a38", streak="ff8a3c", skin="bd8258", coat="c03658", trim="ff8a3c", leg="34203a"),
}
INK = "0c0a14"


def hero_frame(h, d, f):
    a = np.zeros((24, 16, 4), np.uint8)
    wide = 1 if h == "bram" else 0
    top = 2 if h == "samira" else 0
    c = HERO[h]
    bob = 1 if f % 2 else 0

    def r(x, y, w, hh, col):
        y = y + top if y < 17 else y
        a[max(y, 0):y + hh, max(x, 0):x + w] = (*[int(v) for v in hx(col)], 255)
    step = [0, 1, 0, -1][f]
    if d in (1, 2):
        r(6 + step, 18, 3, 5, c["leg"]); r(7 - step, 18, 3, 5 - abs(step), c["leg"]); r(5 + step, 22, 4, 1, INK); r(6 - step, 22 - abs(step), 4, 1, INK)
    else:
        r(5, 18, 3, 5 - (step == 1), c["leg"]); r(8, 18, 3, 5 - (step == -1), c["leg"])
        r(5, 22 - (step == 1), 3, 1, INK); r(8, 22 - (step == -1), 3, 1, INK)
    y = 11 - bob
    bx, bw = 4 - wide, 8 + wide * 2
    r(bx, y, bw, 8 - top, c["coat"])
    if h == "samira":
        r(3, y + 4, 10, 3, c["coat"]); r(3, y + 6, 10, 1, c["trim"])
    r(bx, y + 4, bw, 1, c["trim"])
    if d == 0:
        r(7, y, 2, 4, c["trim"])
    if d in (0, 3):
        r(bx - 1, y + 1 + (step == 1), 2, 5, c["coat"]); r(bx + bw - 1, y + 1 + (step == -1), 2, 5, c["coat"])
        r(bx - 1, y + 5 + (step == 1), 2, 1, c["skin"]); r(bx + bw - 1, y + 5 + (step == -1), 2, 1, c["skin"])
    else:
        r(7 + step, y + 1, 2, 5, c["hair2"] if h == "ivo" else c["leg"]); r(7 + step, y + 5, 2, 1, c["skin"])
    hy = 2 - bob
    r(4, hy, 8, 9, c["skin"])
    r(3, hy - 1, 10, 4, c["hair"]); r(4, hy - 2, 8, 1, c["hair"])
    if d == 3:
        r(3, hy, 10, 8, c["hair"]); r(4, hy + 1, 3, 1, c["hair2"])
    elif d == 0:
        r(3, hy + 2, 1, 4, c["hair"]); r(12, hy + 2, 1, 4, c["hair"])
        r(5, hy + 5, 2, 2, INK); r(9, hy + 5, 2, 2, INK); r(5, hy + 5, 1, 1, "ffffff"); r(9, hy + 5, 1, 1, "ffffff")
        r(9, hy, 2, 3, c["streak"]) if h == "ivo" else None
    else:
        r(7, hy, 6, 6, c["hair"]); r(5, hy + 5, 1, 2, INK)
    if h == "ivo":
        for px, py in ((3, -2), (6, -3), (10, -3), (12, -2)):
            r(px, hy + py, 1, 1, c["hair"])
    if h == "maren":
        if d == 3: r(7, hy + 6, 2, 9, c["hair2"]); r(7, hy + 14, 2, 1, c["trim"])
        elif d == 0: r(12, hy + 5, 2, 8, c["hair2"]); r(12, hy + 12, 2, 1, c["trim"])
        else: r(12, hy + 4, 2, 8, c["hair2"]); r(12, hy + 11, 2, 1, c["trim"])
    if h == "bram":
        if d == 0: r(4, hy + 7, 8, 3, c["hair"]); r(7, hy + 7, 2, 1, c["skin"])
        elif d != 3: r(4, hy + 7, 5, 3, c["hair"])
        r(bx - 1, y, 3, 2, "b8bcc4"); r(bx + bw - 2, y, 3, 2, "b8bcc4")
    if h == "samira":
        r(2, hy + 1, 2, 5, c["hair"]); r(12, hy + 1, 2, 5, c["hair"])
        if d != 3: r(4, hy + 1, 8 if d == 0 else 5, 2, "ff8a3c"); r(5, hy + 1, 2, 1, "ffe8b0")
    # ink outline
    al = a[..., 3] > 0
    o = np.zeros_like(al)
    o[1:] |= al[:-1]; o[:-1] |= al[1:]; o[:, 1:] |= al[:, :-1]; o[:, :-1] |= al[:, 1:]
    a[o & ~al] = (*[int(v) for v in hx(INK)], 255)
    return a[:, ::-1] if d == 2 else a


for h in HERO:
    sheet = np.zeros((96, 64, 4), np.uint8)
    for d in range(4):
        for f in range(4):
            sheet[d * 24:d * 24 + 24, f * 16:f * 16 + 16] = hero_frame(h, d, f)
    Image.fromarray(sheet).save(f"{OUT}/{h}.png")
