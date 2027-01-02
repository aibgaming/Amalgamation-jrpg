"""A tiny sequencer and mixer: notes in, mastered seamless loop out."""
import re
import zlib
import numpy as np
import pyloudnorm
import instruments as I
from dsp import *

PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUAL = {
    "": (0, 4, 7), "m": (0, 3, 7), "5": (0, 7), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "69": (0, 4, 7, 9, 14),
    "7": (0, 4, 7, 10), "maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "9": (0, 4, 7, 10, 14), "maj9": (0, 4, 7, 11, 14),
    "m9": (0, 3, 7, 10, 14), "m11": (0, 3, 7, 10, 14, 17), "13": (0, 4, 10, 14, 21), "maj13": (0, 4, 11, 14, 21),
    "add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14), "sus4": (0, 5, 7), "sus2": (0, 2, 7), "7sus4": (0, 5, 7, 10),
    "9sus4": (0, 5, 7, 10, 14), "7b9": (0, 4, 7, 10, 13), "7#9": (0, 4, 7, 10, 15), "7alt": (0, 4, 10, 15, 20),
    "m7b5": (0, 3, 6, 10), "dim": (0, 3, 6), "dim7": (0, 3, 6, 9), "aug": (0, 4, 8), "mmaj7": (0, 3, 7, 11),
    "maj7#11": (0, 4, 7, 11, 18), "7#11": (0, 4, 7, 10, 18),
}


def nn(s):
    m = re.fullmatch(r"([A-G])([#b]*)(-?\d)", s)
    if not m:
        raise ValueError(f"bad note {s!r}")
    return PC[m[1]] + m[2].count("#") - m[2].count("b") + 12 * (int(m[3]) + 1)


def chord(sym):
    """-> (bass pitch class, root pitch class, chord tones as intervals)"""
    top, _, bass = sym.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(.*)", top)
    r = nn(m[1] + "0") % 12
    return (nn(bass + "0") % 12 if bass else r), r, QUAL[m[2]]


def voicing(sym, center=62, n=4, prev=None, rootless=True):
    """Close voicing near `center`, chosen for the smoothest move from `prev`."""
    _, r, iv = chord(sym)
    iv = list(iv)
    if rootless and len(iv) > n:
        iv = iv[1:]
    if len(iv) > n and 7 in iv:
        iv.remove(7)
    pcs = [(r + i) % 12 for i in iv][:n]
    best, cost = None, 1e9
    pcs_s = sorted(set(pcs))
    for start in range(center - 14, center + 8):
        if start % 12 not in pcs_s:
            continue
        k = pcs_s.index(start % 12)
        v, p = [start], start
        for q in pcs_s[k + 1:] + pcs_s[:k]:
            p += (q - p) % 12
            v.append(p)
        c = abs(np.mean(v) - center) * (1 if prev is None else .5)
        if prev is not None:
            c += abs(np.sort(v)[-1] - prev[-1]) + abs(v[0] - prev[0]) * .7
        if any(b - a == 1 and a < 55 for a, b in zip(v, v[1:])):
            c += 4
        if c < cost:
            best, cost = v, c
    return best


class Prog(list):
    """Chord progression: 'Dm9:4 G13:4' -> [(start, sym, beats)]"""
    def __init__(self, text, start=0.0):
        for tok in text.replace("|", " ").split():
            s, _, d = tok.rpartition(":")
            self.append((start, s, float(d)))
            start += float(d)
        self.end = start


class Track:
    def __init__(self, song, inst, gain=0, pan=0, rev=0, dly=0, fx=None, opts=None, mono=False, bus="music", duck=0, jitter=4):
        self.__dict__.update(song=song, inst=inst, gain=gain, pan=pan, rev=rev, dly=dly, fx=fx, opts=opts or {},
                             mono=mono, bus=bus, duck=duck, jitter=jitter, ev=[])
        song.tracks.append(self)

    def note(self, beat, m, dur, vel=.75, **o):
        self.ev.append((float(beat), m, float(dur), float(vel), o))

    def seq(self, beat, text, vel=.75, gate=.95, tr=0, slur=False):
        """'D4:1 F4:.5! r:1 A4+C5:2,'  ! accent, ',' soft, '~' tie into next (legato glide), '_' staccato."""
        prev = None
        for tok in text.replace("|", " ").split():
            m = re.fullmatch(r"([^:]+):([\d./]+)([!,~_]*)", tok)
            if not m:
                raise ValueError(f"bad token {tok!r}")
            d = eval(m[2]) if "/" in m[2] else float(m[2])
            if m[1] != "r":
                v = min(1, vel + .17) if "!" in m[3] else vel * .7 if "," in m[3] else vel
                g = .45 if "_" in m[3] else 1.03 if "~" in m[3] else gate
                for p in m[1].split("+"):
                    o = {}
                    if self.mono and prev is not None:
                        o["frm"] = prev
                    self.note(beat, nn(p) + tr, d * g, v, **o)
                prev = nn(m[1].split("+")[-1]) + tr if ("~" in m[3] or slur) else None
            else:
                prev = None
            beat += d
        return beat

    def comp(self, prog, rhythm, center=62, n=4, vel=.6, every=4.0, strum=0, offset=0):
        """Play chords on a repeating rhythm [(beat, dur, vel_mult), ...] of length `every`."""
        prev = None
        end = prog[-1][0] + prog[-1][2]
        vs = []
        for s, sym, d in prog:
            prev = voicing(sym, center, n, prev)
            vs.append((s, s + d, prev))
        b = prog[0][0]
        while b < end - 1e-6:
            for r, d, v in rhythm:
                at = b + r
                # anticipations take the next chord
                hit = next((x for s, e, x in vs if s <= at + offset + 1e-6 < e), None)
                if hit is None or at >= end - 1e-6:
                    continue
                for i, p in enumerate(hit):
                    self.note(at + i * strum, p, d, vel * v)
            b += every
        return self

    def hold(self, prog, center=60, n=4, vel=.6, gate=1.0):
        prev = None
        for s, sym, d in prog:
            prev = voicing(sym, center, n, prev)
            for p in prev:
                self.note(s, p, d * gate, vel)
        return self

    def arpeggio(self, prog, pattern, step=.5, center=64, n=4, vel=.6, gate=.9):
        prev = None
        for s, sym, d in prog:
            prev = voicing(sym, center, n, prev, rootless=False)
            b, i = 0, 0
            while b < d - 1e-6:
                k = pattern[i % len(pattern)]
                if k is not None:
                    self.note(s + b, prev[k % len(prev)] + 12 * (k // len(prev)), step * gate, vel * (1.15 if i % 4 == 0 else .9))
                b += step
                i += 1
        return self

    def grid(self, beat, text, name=None, step=.25, bars=1, **o):
        """Drum grid: X accent, x normal, o soft, g ghost, . rest. Repeats `bars` times."""
        text = text.replace(" ", "").replace("|", "")
        for k in range(bars):
            for i, c in enumerate(text):
                if c != ".":
                    self.ev.append((beat + (k * len(text) + i) * step, name, 0, {"X": 1, "x": .78, "o": .5, "g": .28}[c], o))
        return self


class Song:
    def __init__(self, name, bpm, intro=0, beats=0, bpb=4, swing=0.0, title="", rev=None, lufs=-16.0, loop=True, tail=3.0, glue=True, air=1.5):
        self.__dict__.update(name=name, bpm=bpm, intro=intro * bpb, L=beats, bpb=bpb, swing=swing, title=title or name,
                             revp=rev or {}, lufs=lufs, loop=loop, tail=tail, tracks=[], glue=glue, air=air, mixfx=None, kicks=None)

    def track(self, inst, *a, **k):
        return Track(self, inst, *a, **k)

    def drums(self, gain=0, **k):
        return Track(self, "drums", gain, **k)

    def t(self, beat):
        """Beat -> seconds, with 16th swing."""
        q = beat * 2
        fr = q - np.floor(q + 1e-9)
        if self.swing:
            fr = fr * (1 + self.swing) if fr <= .5 else 1 - (1 - fr) * (1 - self.swing)
        return (np.floor(q + 1e-9) + fr) / 2 * 60 / self.bpm

    def render(self, only=None):
        """-> (stereo float array, loop_offset_seconds)"""
        XB = 0
        if self.loop:
            XB = self.bpb * int(np.ceil(self.tail / (60 / self.bpm * self.bpb)))
            XB = min(XB, self.L)
        total = self.t(self.intro + self.L + XB) + (0 if self.loop else self.tail)
        N = int(round(total * SR))
        dry = {"music": np.zeros((N, 2)), "drums": np.zeros((N, 2))}
        revs, dls = np.zeros((N, 2)), np.zeros((N, 2))
        kick_t = []
        cache = {}
        stems = []
        meter = pyloudnorm.Meter(SR)
        for ti, tr in enumerate(self.tracks):
            if only and not only(tr):
                continue
            buf = np.zeros((N, 2))
            ev = []
            rng = np.random.default_rng(zlib.crc32(f"{self.name}{ti}".encode()))
            for (b, m, d, v, o) in sorted(tr.ev, key=lambda e: e[0]):
                j = rng.normal(0, tr.jitter / 1000) if tr.jitter else 0
                j = np.clip(j, -.008, .008)
                v = float(np.clip(v * rng.uniform(.93, 1.05), .05, 1))
                ev.append((b, m, d, v, o, j))
                if self.loop and self.intro <= b < self.intro + XB:
                    ev.append((b + self.L, m, d, v, o, j))
            for (b, m, d, v, o, j) in ev:
                t0 = self.t(b) + j
                if b >= self.intro + self.L + XB or (not self.loop and t0 > total):
                    continue
                s = max(0, int(round(t0 * SR)))
                vq = round(v * 12) / 12 or 1 / 12
                var = int(s * 7919 % 3) if not self.loop else int((round(b * 48) % (self.L * 48)) % 3)
                if tr.inst == "drums":
                    key = (m, vq, var, tuple(sorted(o.items())))
                    if m in ("kick", "kick_acoustic"):
                        kick_t.append(s)
                else:
                    ds = round((self.t(b + d) - self.t(b)) * 200) / 200
                    key = (m, ds, vq, var, tuple(sorted(o.items())))
                x = cache.get((ti, key))
                if x is None:
                    r2 = np.random.default_rng(zlib.crc32(repr((self.name, ti, key)).encode()))
                    if tr.inst == "drums":
                        x = getattr(I, m)(vq, r2, **o)
                        x = stereo(x, {"hat": .25, "hat_open": .25, "ride": -.35, "shaker": .5, "tamb": -.45, "conga": -.3,
                                       "tek": .3, "rim": -.15, "triangle": .5}.get(m, 0) if m != "tom" else (o.get("f", 110) - 120) / 150)
                    else:
                        x = stereo(getattr(I, tr.inst)(m, max(ds, .03), vq, r2, **{**tr.opts, **o}), 0)
                    cache[(ti, key)] = x
                e = min(N, s + len(x))
                if e > s:
                    buf[s:e] += x[:e - s]
            if tr.fx:
                buf = tr.fx(buf)
            buf = stereo(buf, tr.pan)
            if np.any(buf):  # gain = target loudness while playing; 0 is a lead line
                lv = meter.integrated_loudness(buf)
                buf = buf * db((-20 - lv if np.isfinite(lv) else 0) + tr.gain)
            stems.append((tr, buf))
        duck = np.ones(N)
        for s in kick_t:
            k = min(N - s, secs(.28))
            if k > 0:
                duck[s:s + k] = np.minimum(duck[s:s + k], 1 - np.exp(-np.arange(k) / SR / .09))
        for tr, buf in stems:
            if tr.duck:
                buf = buf * (1 - tr.duck * (1 - duck))[:, None]
            dry[tr.bus if tr.inst != "drums" else "drums"] += buf
            if tr.rev:
                revs += buf * tr.rev
            if tr.dly:
                dls += buf * tr.dly
        self.stems = stems
        d = dry["drums"]
        if np.any(d):
            d = d + .35 * compress(d, -28, 8, .002, .09, 9)
        mix = dry["music"] + d
        if np.any(dls):
            w = delay(dls, 60 / self.bpm * .75, .4)
            mix += w
            revs += w * .3
        if np.any(revs):
            mix += reverb(revs, **{"rt": 1.8, **self.revp})
        if self.mixfx:
            mix = self.mixfx(mix)
        return self.master(mix, XB)

    def master(self, x, XB):
        x = eq(eq(x, "hp", 30), "high", 4000, self.air)
        x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * db(-17)
        if self.glue:
            x = compress(x, -17, 2, .025, .18)
        meter = pyloudnorm.Meter(SR)
        for _ in range(3):
            x = x * db(np.clip(self.lufs - meter.integrated_loudness(x), -20, 20))
            x = limit(x, -1.5)
        off = 0.0
        if self.loop:
            a = int(round(self.t(self.intro + XB) * SR))
            k = secs(.04)
            w = np.linspace(0, 1, k)[:, None]
            k = min(k, a)
            x[-k:] = x[-k:] * np.sqrt(1 - w[-k:]) + x[a - k:a] * np.sqrt(w[-k:]) if k > 0 else x[-k:]
            off = a / SR
        else:
            x = fade(x, .4)
        return x, off

    # ---------- checks that stand in for ears ----------
    def lint(self, prog, *tracks):
        """Long melody notes that clash (semitone above a chord tone, or outside the chord's colours)."""
        bad = []
        for tr in tracks:
            for b, m, d, v, o in tr.ev:
                if d < .9:
                    continue
                for s, sym, L in prog:
                    if s <= b + .25 < s + L:
                        _, r, iv = chord(sym)
                        tones = {(r + i) % 12 for i in iv}
                        if m % 12 not in tones and ((m - 1) % 12 in tones or (m + 1) % 12 in {(r + i) % 12 for i in iv if i in (3, 4, 10, 11)}):
                            bad.append((self.name, b, m, sym))
        return bad
