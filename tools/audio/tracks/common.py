import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from song import *  # noqa
from dsp import *   # noqa


def bassline(tr, prog, pat, every=4.0, lo=28, vel=.8, gate=.9):
    """pat: [(beat, degree, dur, vel)], degree R 3 5 7 8 9 or 'a' (half-step into the next root)."""
    b, end = prog[0][0], prog[-1][0] + prog[-1][2]
    pat = [p if len(p) == 4 else (*p, 1) for p in pat]

    def at(x):
        for i, (s, sym, d) in enumerate(prog):
            if s - 1e-6 <= x < s + d - 1e-6:
                return i
        return None

    def low(pc):
        return lo + (pc - lo) % 12
    while b < end - 1e-6:
        for r, deg, d, v in pat:
            i = at(b + r)
            if i is None:
                continue
            s, sym, L = prog[i]
            bass, root, iv = chord(sym)
            if deg == "a":
                nx = low(chord(prog[(i + 1) % len(prog)][1])[0])
                m = nx - 1 if nx - 1 >= lo else nx + 1
            else:
                third = next((x for x in iv if x in (3, 4)), 5)
                fifth = next((x for x in iv if x in (6, 7, 8)), 7)
                sev = next((x for x in iv if x in (10, 11)), 12)
                m = low(bass) if deg in "R8" else low(root) + {"3": third, "5": fifth, "7": sev, "9": 14}[deg]
                if deg == "8":
                    m += 12
            tr.note(b + r, m, d * gate, vel * v)
        b += every


def kit(d, at, bars, k="", s="", h="", g="", o="", r="", kick="kick_acoustic", bpb=4):
    """One or more bars of a drum groove from step grids."""
    for txt, name in ((k, kick), (s, "snare"), (h, "hat"), (g, "ghost"), (o, "hat_open"), (r, "ride")):
        if txt:
            t = txt.replace(" ", "").replace("|", "")
            d.grid(at, t, name, .25, int(round(bars * bpb * 4 / len(t))))


def fill(d, at, kind=0):
    """A drum fill over the beat(s) before `at`."""
    if kind == 0:
        d.grid(at - 1, "xxXX", "snare")
    elif kind == 1:
        for i, f in enumerate((180, 180, 140, 140, 105, 105, 80, 80)):
            d.grid(at - 2 + i * .25, "X" if i % 2 == 0 else "x", "tom", f=f)
    else:
        d.grid(at - 2, "x.xx|xxXX", "snare")
        d.grid(at - 1, "..X.", "tom", f=90)


def crash(d, *beats, v="X"):
    for b in beats:
        d.grid(b, v, "crash")


def sparkle(x):
    return eq(x, "high", 7000, 3)


def warm(x):
    return eq(eq(x, "low", 180, 2), "high", 6000, -3)


def phaser_wide(x):
    return chorus(x, .4, .002, .009, .6)
