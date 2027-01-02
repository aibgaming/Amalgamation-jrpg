"""Draws the game's display typeface, "Merge Display", from scratch.

Each glyph is a pen skeleton. The pen is wider across than tall, which gives
heavy stems and thin bars, and a slanted knife cut nicks the stems so letters
look like cut paper. Lowercase letters are small capitals.

    pip install fonttools shapely
    python game/ui/tools/build_font.py game/ui/fonts/merge_display.ttf
"""
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely.affinity import scale, translate
from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union

CAP = 720
W = 132          # stem width
THIN = 0.56      # bar thickness relative to the stem
SMALL = 0.80     # small capital height
GAP = 34

# Skeletons on a grid: x in units of glyph width (0..1), y 0 (base) .. 1 (cap).
G = {
    "A": (400, [[(0, 0), (.38, 1), (.62, 1), (1, 0)], [(.16, .28), (.84, .28)]]),
    "B": (370, [[(0, 0), (0, 1), (.78, 1), (.96, .84), (.96, .68), (.74, .53), (0, .53)], [(.74, .53), (1, .38), (1, .16), (.8, 0), (0, 0)]]),
    "C": (360, [[(1, .74), (1, .86), (.8, 1), (.2, 1), (0, .84), (0, .16), (.2, 0), (.8, 0), (1, .14), (1, .26)]]),
    "D": (380, [[(0, 0), (0, 1), (.66, 1), (1, .74), (1, .26), (.66, 0), (0, 0)]]),
    "E": (320, [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, .53), (.84, .53)]]),
    "F": (310, [[(1, 1), (0, 1), (0, 0)], [(0, .5), (.84, .5)]]),
    "G": (380, [[(1, .76), (1, .86), (.8, 1), (.2, 1), (0, .84), (0, .16), (.2, 0), (1, 0), (1, .46), (.56, .46)]]),
    "H": (380, [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, .53), (1, .53)]]),
    "I": (0, [[(0, 0), (0, 1)]]),
    "J": (300, [[(1, 1), (1, .16), (.78, 0), (.22, 0), (0, .16), (0, .28)]]),
    "K": (380, [[(0, 0), (0, 1)], [(1, 1), (.1, .5), (1, 0)]]),
    "L": (300, [[(0, 1), (0, 0), (1, 0)]]),
    "M": (520, [[(0, 0), (0, 1), (.5, .3), (1, 1), (1, 0)]]),
    "N": (400, [[(0, 0), (0, 1), (1, 0), (1, 1)]]),
    "O": (390, [[(.2, 1), (.8, 1), (1, .84), (1, .16), (.8, 0), (.2, 0), (0, .16), (0, .84), (.2, 1)]]),
    "P": (360, [[(0, 0), (0, 1), (.78, 1), (1, .84), (1, .58), (.78, .42), (0, .42)]]),
    "Q": (390, [[(.2, 1), (.8, 1), (1, .84), (1, .16), (.8, 0), (.2, 0), (0, .16), (0, .84), (.2, 1)], [(.6, .26), (1.12, -.12)]]),
    "R": (370, [[(0, 0), (0, 1), (.78, 1), (1, .84), (1, .62), (.78, .46), (0, .46)], [(.5, .46), (1, 0)]]),
    "S": (350, [[(1, .76), (1, .86), (.8, 1), (.2, 1), (0, .86), (0, .67), (.16, .55), (.84, .47), (1, .35), (1, .14), (.8, 0), (.2, 0), (0, .14), (0, .24)]]),
    "T": (380, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
    "U": (380, [[(0, 1), (0, .16), (.2, 0), (.8, 0), (1, .16), (1, 1)]]),
    "V": (400, [[(0, 1), (.5, 0), (1, 1)]]),
    "W": (600, [[(0, 1), (.22, 0), (.5, .72), (.78, 0), (1, 1)]]),
    "X": (390, [[(0, 1), (1, 0)], [(0, 0), (1, 1)]]),
    "Y": (390, [[(0, 1), (.5, .46), (1, 1)], [(.5, .46), (.5, 0)]]),
    "Z": (360, [[(0, 1), (1, 1), (0, 0), (1, 0)]]),
    "0": (350, [[(.2, 1), (.8, 1), (1, .84), (1, .16), (.8, 0), (.2, 0), (0, .16), (0, .84), (.2, 1)]]),
    "1": (350, [[(.16, .8), (.55, 1), (.55, 0)]]),
    "2": (350, [[(0, .76), (0, .86), (.2, 1), (.8, 1), (1, .84), (1, .62), (0, 0), (1, 0)]]),
    "3": (350, [[(0, 1), (.94, 1), (.44, .58), (.8, .58), (1, .42), (1, .16), (.8, 0), (.2, 0), (0, .16)]]),
    "4": (350, [[(.74, 0), (.74, 1), (0, .28), (1.06, .28)]]),
    "5": (350, [[(.94, 1), (.06, 1), (0, .56), (.78, .6), (1, .44), (1, .16), (.8, 0), (.2, 0), (0, .14)]]),
    "6": (350, [[(.9, 1), (.24, 1), (0, .8), (0, .16), (.2, 0), (.8, 0), (1, .16), (1, .42), (.8, .57), (0, .57)]]),
    "7": (350, [[(0, 1), (1, 1), (.3, 0)]]),
    "8": (350, [[(.2, 1), (.8, 1), (.96, .86), (.96, .68), (.78, .54), (.22, .54), (.04, .68), (.04, .86), (.2, 1)], [(.22, .54), (0, .38), (0, .16), (.2, 0), (.8, 0), (1, .16), (1, .38), (.78, .54)]]),
    "9": (350, [[(.1, 0), (.76, 0), (1, .2), (1, .84), (.8, 1), (.2, 1), (0, .84), (0, .58), (.2, .43), (1, .43)]]),
    "-": (190, [[(0, .46), (1, .46)]]),
    "+": (280, [[(0, .46), (1, .46)], [(.5, .8), (.5, .12)]]),
    "=": (280, [[(0, .62), (1, .62)], [(0, .3), (1, .3)]]),
    "/": (280, [[(0, -.06), (1, 1.06)]]),
    "%": (480, [[(.12, 0), (.88, 1)], [(0, .98), (0, .72)], [(1, .28), (1, .02)]]),
    "(": (130, [[(1, 1.1), (0, .8), (0, .2), (1, -.1)]]),
    ")": (130, [[(0, 1.1), (1, .8), (1, .2), (0, -.1)]]),
    "?": (320, [[(0, .74), (0, .86), (.2, 1), (.8, 1), (1, .84), (1, .64), (.5, .46), (.5, .28)]]),
    "&": (420, [[(1, .5), (.5, 0), (.18, 0), (0, .16), (0, .34), (.7, .72), (.7, .88), (.54, 1), (.3, 1), (.14, .88), (.14, .74), (1, 0)]]),
    ">": (260, [[(0, .86), (1, .46), (0, .06)]]),
    "<": (260, [[(1, .86), (0, .46), (1, .06)]]),
    "×": (260, [[(0, .74), (1, .2)], [(0, .2), (1, .74)]]),
}


def pen(points, width, height):
    """Elliptical pen: buffer in a space where y is stretched, then squash it."""
    pts = [(x * width, y * (height - W * THIN) / THIN) for x, y in points]
    closed = points[0] == points[-1]
    line = Polygon(pts).exterior if closed else LineString(pts)
    shape = line.buffer(W / 2, cap_style="flat" if len(points) > 1 else "square", join_style="mitre", mitre_limit=1.6)
    return translate(scale(shape, 1, THIN, origin=(0, 0)), 0, W * THIN / 2)


def stroke_ends(points, width, height):
    """Flat caps stop at the skeleton, so push open vertical ends to the line."""
    pts = [tuple(p) for p in points]
    if pts[0] == pts[-1]:
        return pts
    grow = W * THIN / 2 / (height - W * THIN)
    side = W / 2 / width if width else 0
    for end, near in ((0, 1), (-1, -2)):
        (x, y), (nx, ny) = pts[end], pts[near]
        if abs(y - ny) < 1e-6:
            x += side if x > nx else -side
        elif y in (0, 1):
            k = grow / abs(y - ny)
            x, y = x + (x - nx) * k, y + (y - ny) * k
        pts[end] = (x, y)
    return pts


def build(char, height=CAP):
    width, strokes = G[char]
    width = width * (0.9 if height < CAP else 1)
    shape = unary_union([pen(stroke_ends(s, width, height), width, height) for s in strokes])
    shape = shape.intersection(Polygon([(-900, -130), (1500, -130), (1500, height + 90), (-900, height + 90)]))
    if char.isalnum():
        shape = shape.intersection(Polygon([(-900, 0), (1500, 0), (1500, height), (-900, height)])) if char != "Q" else shape
        # The knife cut: one slim diagonal nick low on the left stem.
        y = height * 0.17
        x0 = shape.bounds[0]
        cut = Polygon([(x0 - 10, y), (x0 + W * .62, y + 44), (x0 + W * .62, y + 54), (x0 - 10, y + 26)])
        shape = shape.difference(cut)
    return shape


def dot(x, y, r=W * .5, drop=0):
    return Polygon([(x - r, y), (x + r, y), (x + r - drop, y + 2 * r * .8), (x - r, y + 2 * r * .8)]) if not drop else \
        Polygon([(x - r * .2, y - drop), (x + r, y), (x + r, y + 1.6 * r), (x - r, y + 1.6 * r), (x - r, y)])


SPECIAL = {
    ".": lambda: dot(0, 0), ",": lambda: dot(0, 0, drop=90),
    ":": lambda: unary_union([dot(0, 60), dot(0, 400)]), ";": lambda: unary_union([dot(0, 60, drop=90), dot(0, 400)]),
    "'": lambda: Polygon([(-50, 720), (50, 720), (24, 480), (-24, 480)]),
    '"': lambda: unary_union([Polygon([(-50 + d, 720), (50 + d, 720), (24 + d, 480), (-24 + d, 480)]) for d in (0, 150)]),
    "!": lambda: unary_union([dot(0, 0), Polygon([(-68, 720), (68, 720), (38, 190), (-38, 190)])]),
    "·": lambda: dot(0, 290), "_": lambda: Polygon([(0, -60), (360, -60), (360, 0), (0, 0)]),
}


def to_glyph(shape):
    p = TTGlyphPen(None)
    polys = [] if shape is None or shape.is_empty else getattr(shape, "geoms", [shape])
    for poly in polys:
        if poly.area < 60:
            continue
        for ring, clockwise in [(poly.exterior, True)] + [(r, False) for r in poly.interiors]:
            pts = list(ring.coords)[:-1]
            if ring.is_ccw == clockwise:
                pts.reverse()
            p.moveTo(tuple(round(v) for v in pts[0]))
            for q in pts[1:]:
                p.lineTo(tuple(round(v) for v in q))
            p.closePath()
    return p.glyph()


def main(out):
    glyphs, metrics, cmap = {}, {}, {}

    def add(name, code, shape):
        left = shape.bounds[0]
        shape = translate(shape, GAP - left, 0)
        glyphs[name] = to_glyph(shape)
        metrics[name] = (round(shape.bounds[2] + GAP), GAP)
        cmap[code] = name

    glyphs[".notdef"] = to_glyph(Polygon([(40, 0), (300, 0), (300, 720), (40, 720)]))
    metrics[".notdef"] = (340, 40)
    glyphs["space"], metrics["space"], cmap[32], cmap[160] = to_glyph(None), (230, 0), "space", "space"
    for ch in G:
        add("u%04X" % ord(ch), ord(ch), build(ch))
        if ch.isalpha():
            add("u%04X" % ord(ch.lower()), ord(ch.lower()), build(ch, CAP * SMALL))
    for ch, make in SPECIAL.items():
        add("u%04X" % ord(ch), ord(ch), make())
    cmap[0x2019] = cmap[ord("'")]

    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=820, descent=-180)
    fb.setupNameTable({"familyName": "Merge Display", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=820, sTypoDescender=-180, usWinAscent=900, usWinDescent=200, sCapHeight=CAP)
    fb.setupPost()
    fb.save(out)


if __name__ == "__main__":
    main(sys.argv[1])
