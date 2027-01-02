"""Every sound effect, synthesised. Register with @sfx(takes=n, db=playback level). fn(rng, k) gets the take number."""
import numpy as np
import instruments as I
from dsp import *

REG = {}


def sfx(takes=1, level=0.0, loop=False, name=None):
    def deco(fn):
        REG[name or fn.__name__] = (fn, takes, level, loop)
        return fn
    return deco


# ---------- ingredients ----------
def mix(*parts):
    """(offset seconds, sound, gain) -> stereo"""
    n = max(secs(o) + len(x) for o, x, g in parts)
    out = np.zeros((n, 2))
    for o, x, g in parts:
        s = int(o * SR)
        x = stereo(x) if x.ndim == 1 else x
        out[s:s + len(x)] += x * g
    return out


def whoosh(rng, t=.25, f=(500, 2600, 700), q=1.3, peak=.45, pan=(0, 0), sharp=2.0):
    n = secs(t)
    u = np.linspace(0, 1, n)
    fc = np.exp(np.interp(u, [0, peak, 1], np.log(f)))
    e = np.where(u < peak, (u / peak) ** sharp, np.clip((1 - u) / (1 - peak), 0, 1) ** (sharp * .9))
    x = svf(noise(n, rng), fc, q, "bp") + .35 * svf(noise(n, rng), fc * 2.1, q, "bp")
    p = np.linspace(pan[0], pan[1], n)
    return np.column_stack([x * np.cos((p + 1) * np.pi / 4), x * np.sin((p + 1) * np.pi / 4)]) * e[:, None] * 1.6


def metal(rng, f=900, t=.6, n_modes=14, bright=1.0, spread=6.0, attack=.6):
    n = secs(t * 1.1)
    r = np.sort(np.concatenate([[1], rng.uniform(1.2, spread, n_modes - 1)]))
    fr = f * r
    am = rng.uniform(.5, 1, n_modes) * r ** (-.8 + .5 * bright)
    ts = t * r ** -.45
    x = modal(fr, am / am.sum() * 2, ts, rng.uniform(0, 6, n_modes), n)
    k = secs(.006)
    x[:k] += noise(k, rng) * attack * np.linspace(1, 0, k)
    return fade(x, .03)


def shing(rng, f=3200, t=.35, up=1.25):
    """Blade ring that slides."""
    n = secs(t)
    glide = np.linspace(1, up, n)
    x = sum(np.sin(TAU * np.cumsum(f * r * glide) / SR + r) * a for r, a in ((1, .6), (1.48, .5), (2.13, .35), (2.9, .2)))
    return fade(x * decay(n, t * .9, .012), .03) * .35


def thump(f0=55, f1=190, t=.25, dr=2.5, tc=.02):
    n = secs(t * 1.3)
    f = f0 + (f1 - f0) * np.exp(-np.arange(n) / SR / tc)
    return fade(drive(np.sin(TAU * np.cumsum(f) / SR) * decay(n, t), dr), .02)


def crunch(rng, t=.12, lo=300, hi=5000, dr=4):
    n = secs(t)
    x = eq(eq(noise(n, rng), "hp", lo), "lp", hi) * decay(n, t, .0008)
    return fade(oversampled_drive(x, dr), .01)


def debris(rng, t=.5, count=14, f=(900, 4200)):
    n = secs(t)
    x = np.zeros(n + secs(.1))
    for _ in range(count):
        s = int(rng.beta(1, 2.2) * n)
        k = secs(rng.uniform(.01, .04))
        g = eq(noise(k, rng), "bp", rng.uniform(*f), q=2) * decay(k, .03)
        x[s:s + k] += g * rng.uniform(.2, 1)
    return x


def tone(notes, gap=.06, inst="glock", dur=.3, vel=.8, rng=None, **o):
    rng = rng or np.random.default_rng(1)
    return mix(*[(i * gap, stereo(getattr(I, inst)(m, dur, vel, rng, **o)), 1) for i, m in enumerate(notes)])


def zap(rng, t=.3, f=70, rough=1.0):
    """Electric arc."""
    n = secs(t)
    gate = np.repeat(rng.uniform(0, 1, n // 90 + 1) > .35, 90)[:n]
    w = pulse(f * (1 + .5 * np.repeat(rng.uniform(-1, 1, n // 400 + 1), 400)[:n]), .15)
    x = (w * .6 + noise(n, rng) * .8) * (.3 + .7 * gate)
    return fade(drive(eq(eq(x, "hp", 700), "peak", 3800, 8, .8), 2.5 * rough), .02) * decay(n, t * 1.6)


def room(x, rt=.5, wet=.2, tail=None):
    x = stereo(x) if x.ndim == 1 else x
    x = np.vstack([x, np.zeros((secs(tail or rt * .9), 2))])
    return fade(x + reverb(x, rt, pre=.006, size=.5) * wet, .05)


def sweep(a, b, t, wave="sine", vib=0):
    n = secs(t)
    f = a * (b / a) ** np.linspace(0, 1, n)
    if vib:
        f = f * (1 + .03 * np.sin(TAU * vib * np.arange(n) / SR))
    return sine(f) if wave == "sine" else saw(f) if wave == "saw" else pulse(f, .4)


def env(x, a=.005, r=.05):
    return fade(x, r, a)


# ---------- swings ----------
def _swing(rng, k, t, f, body, ring=0.0, rf=3000):
    d = 1 if k % 2 else -1
    j = rng.uniform(.9, 1.12)
    p = [(0, whoosh(rng, t, tuple(x * j for x in f), 1.4, .42, (-.5 * d, .5 * d)), 1), (0, whoosh(rng, t * 1.1, tuple(x * .35 * j for x in f), .9, .45), body)]
    if ring:
        p.append((t * .3, shing(rng, rf * j, t * 1.3, 1.15), ring))
    return mix(*p)


for nm, t, f, body, ring, rf, lv in (
        ("swing_light", .22, (700, 3400, 900), .4, .12, 3600, -7), ("swing_heavy", .36, (350, 2100, 400), .9, .1, 2400, -4),
        ("swing_sword_light", .2, (900, 4200, 1100), .3, .22, 3900, -7), ("swing_sword_heavy", .34, (450, 2900, 500), .7, .25, 2800, -4),
        ("swing_lance_light", .17, (1100, 4600, 1500), .25, .1, 4700, -7), ("swing_lance_heavy", .33, (500, 3200, 600), .6, .14, 3400, -4),
        ("swing_axe_light", .28, (350, 2200, 450), .8, .05, 1900, -6), ("swing_axe_heavy", .46, (200, 1500, 220), 1.3, .06, 1500, -3),
        ("swing_gauntlet_light", .14, (400, 1800, 500), .9, 0, 0, -7), ("swing_gauntlet_heavy", .26, (250, 1400, 300), 1.2, 0, 0, -4)):
    sfx(3, lv, name=nm)(lambda rng, k, a=(t, f, body, ring, rf): _swing(rng, k, *a))


@sfx(3, -6)
def swing_magic_light(rng, k):
    return mix((0, whoosh(rng, .22, (900, 3800, 2200), 2.2), .6), (.02, stereo(I.glass(86 + [0, 3, 7][k], .2, .7, rng, ring=.2)), .6), (.05, shing(rng, 4200, .2, 1.4), .3))


@sfx(3, -3)
def swing_magic_heavy(rng, k):
    return mix((0, whoosh(rng, .5, (250, 2600, 900), 1.8, .6), .8), (.1, tone([74, 77, 81, 86], .035, "glass", .2, .7, rng, ring=.25), .5), (.25, thump(60, 300, .25), .5))


# ---------- hits ----------
@sfx(4, -3)
def hit(rng, k):
    return room(mix((0, thump(75, 260, .13), .8), (0, crunch(rng, .09, 500, 6000), .8), (.004, whoosh(rng, .09, (3000, 2000, 600), .8, .1), .5)), .25, .12)


@sfx(3, 0)
def heavy_hit(rng, k):
    return room(mix((0, thump(42, 210, .36, 3.5, .03), 1.1), (0, crunch(rng, .2, 200, 4500, 6), .9), (.01, debris(rng, .3, 12), .5), (0, crunch(rng, .02, 2000, 12000), .7)), .5, .2)


@sfx(3, -2)
def hit_sword(rng, k):
    return room(mix((0, crunch(rng, .08, 1400, 9000, 5), .8), (0, thump(80, 240, .12), .6), (.003, shing(rng, 3300 * rng.uniform(.9, 1.1), .25, .92), .45), (.01, whoosh(rng, .12, (5000, 2600, 900), 1, .08), .7)), .3, .14)


@sfx(3, -2)
def hit_lance(rng, k):
    return room(mix((0, crunch(rng, .05, 1800, 10000, 5), .9), (0, thump(90, 380, .1), .7), (.002, metal(rng, 1500, .18, 10), .35)), .3, .14)


@sfx(3, -1)
def hit_axe(rng, k):
    return room(mix((0, thump(50, 220, .28, 3), 1), (0, crunch(rng, .15, 300, 5000, 6), .9), (.005, metal(rng, 520, .25, 12), .35), (.02, debris(rng, .2, 8), .4)), .4, .16)


@sfx(3, -1)
def hit_gauntlet(rng, k):
    return room(mix((0, thump(62, 320, .18, 3.5, .012), 1.1), (0, crunch(rng, .05, 400, 3500, 6), 1)), .25, .14)


@sfx(3, -2)
def hit_magic(rng, k):
    return room(mix((0, thump(70, 400, .2), .7), (0, tone([88, 93, 81], .012, "glass", .2, .9, rng, ring=.15), .7), (0, crunch(rng, .12, 2500, 12000, 2), .5)), .6, .25)


@sfx(3, -3)
def hit_armor(rng, k):
    return room(mix((0, metal(rng, 380, .45, 16, .9), .9), (0, thump(90, 260, .12), .6), (0, crunch(rng, .04, 1500, 9000), .5)), .4, .18)


# ---------- defence ----------
@sfx(3, -3)
def block(rng, k):
    return room(mix((0, metal(rng, 560, .3, 14, .7), .9), (0, thump(95, 300, .12), .7), (0, crunch(rng, .06, 800, 6000), .5)), .35, .15)


@sfx(3, 0)
def parry(rng, k):
    """Bright, unmistakable: a struck-steel chord in fifths with a long shimmer."""
    f = 1318.5 * [1, 1.0595, .944][k]
    n = secs(1.3)
    bellp = modal(np.array([f, f * 1.5, f * 2.01, f * 2.76, f * 4.07, f * 5.4]), np.array([.6, .5, .45, .4, .3, .2]), np.array([1.1, .9, .8, .6, .4, .3]), np.zeros(6), n)
    return room(mix((0, bellp, .55), (0, metal(rng, 1900, .5, 18, 1.3), .7), (0, crunch(rng, .035, 2500, 14000, 5), 1), (0, thump(110, 420, .1), .7), (.01, shing(rng, 5200, .6, 1.08), .35)), .9, .25)


@sfx(1, -1)
def perfect_dodge(rng, k):
    """Air sucked out, then a held-breath shimmer while time slows."""
    a = whoosh(rng, .3, (4500, 900, 200), 1.6, .15, (-.7, .7))
    rev = fade(tone([86, 89, 93], .01, "glass", .5, .8, rng, ring=.4)[::-1][-secs(.45):], .005, .2)
    return room(mix((0, a, 1), (0, rev, .5), (.42, env(sweep(900, 180, .7), .01, .3), .35), (.42, thump(45, 120, .5), .6)), 1.2, .35)


@sfx(1, 0)
def dodge_counter(rng, k):
    return room(mix((0, whoosh(rng, .16, (800, 6000, 2000), 1.5, .7), 1), (.13, shing(rng, 4400, .5, 1.1), .7), (.13, crunch(rng, .1, 900, 9000, 6), 1), (.13, thump(48, 320, .35, 3.5), 1)), .7, .22)


@sfx(3, -8)
def dodge(rng, k):
    return mix((0, whoosh(rng, .24, (300, 1500, 350), .9, .3, (-.3, .3)), 1), (.02, eq(crunch(rng, .07, 200, 1800, 1.5), "lp", 1500), .3))


@sfx(2, -9)
def jump(rng, k):
    return mix((0, whoosh(rng, .18, (250, 1100, 800), .9, .35), .8), (0, thump(90, 170, .07, 1.5), .5))


@sfx(2, -7)
def land(rng, k):
    return mix((0, thump(65, 160, .12, 2), .9), (0, crunch(rng, .07, 150, 2200, 2), .5))


@sfx(1, 1)
def guard_break(rng, k):
    return room(mix((0, metal(rng, 330, .9, 20, .8), .9), (0, debris(rng, .7, 30, (2000, 7500)), .9), (0, thump(40, 240, .5, 4, .03), 1.1), (0, crunch(rng, .25, 600, 8000, 6), .8), (.05, env(sweep(700, 110, .5, "saw"), .005, .2), .18)), .9, .3)


@sfx(1, 1)
def stun(rng, k):
    """Posture broken: deep hit, then a ringing opening that says 'now'."""
    ring = modal(np.array([587.3, 880, 1174.7, 1760, 2349]), np.array([.5, .5, .4, .3, .2]), np.array([1.6, 1.5, 1.2, .9, .6]), np.zeros(5), secs(1.6))
    return room(mix((0, thump(38, 260, .6, 4, .035), 1.1), (0, crunch(rng, .14, 500, 9000, 6), .9), (.05, ring, .5), (.06, fade(I.rev_crash(.8, rng, .5)), .25)), 1.3, .3)


@sfx(1, 0)
def peril(rng, k):
    """Unblockable attack warning: two-note minor-second alarm with a low swell."""
    n = secs(.55)
    x = sum(pulse(np.full(n, f), .3) for f in (622.3, 659.3, 1244.5)) / 3 * (decay(n, .7, .004))
    y = np.concatenate([x[:secs(.11)], x])
    return room(mix((0, eq(drive(y, 2), "lp", 5000), .6), (0, env(sweep(60, 95, .6, "saw"), .05, .2), .25), (0, shing(rng, 2500, .5, 1.3), .4)), .8, .3)


@sfx(1, -4)
def low_stamina(rng, k):
    return mix((0, thump(52, 80, .12, 1.5), .8), (.19, thump(48, 70, .14, 1.5), .6))


# ---------- grapple and air ----------
@sfx(2, -2)
def grapple(rng, k):
    """Line thrown: ratchet chain under a fast zip."""
    clicks = mix(*[(i * .018, metal(rng, 2100 + 60 * i, .04, 6, 1), .35) for i in range(12)])
    return mix((0, whoosh(rng, .28, (600, 4800, 2600), 1.8, .7, (0, .3)), 1), (.01, clicks, .8), (0, env(sweep(300, 1500, .24, "saw"), .01, .05), .08))


@sfx(1, -2)
def grapple_hit(rng, k):
    return room(mix((0, metal(rng, 1100, .25, 12), .8), (0, crunch(rng, .05, 900, 8000), .7), (0, thump(85, 260, .12), .7)), .3, .15)


@sfx(1, -2)
def grapple_pull(rng, k):
    return mix((0, whoosh(rng, .38, (350, 3800, 1200), 1.4, .75, (.4, -.2)), 1.1), (0, env(sweep(180, 900, .34, "saw"), .02, .04), .1), (.3, thump(70, 180, .1), .5))


@sfx(2, 0)
def launch(rng, k):
    return room(mix((0, thump(50, 300, .22, 3), 1), (0, crunch(rng, .1, 400, 6000, 5), .8), (.03, whoosh(rng, .42, (300, 3400, 4200), 1.3, .35), .9)), .5, .16)


@sfx(2, 1)
def slam(rng, k):
    return room(mix((0, thump(34, 190, .7, 4, .04), 1.2), (0, crunch(rng, .3, 120, 3500, 7), .9), (.03, debris(rng, .8, 34, (500, 3200)), .8)), .9, .25)


# ---------- encounter flow ----------
@sfx(1, 2)
def deathblow(rng, k):
    return room(mix((0, whoosh(rng, .22, (700, 6500, 3000), 1.3, .85), 1), (.2, crunch(rng, .28, 700, 11000, 8), 1), (.2, thump(36, 300, .8, 4, .04), 1.2), (.21, shing(rng, 2900, .9, .9), .6), (.34, whoosh(rng, .5, (4200, 1600, 300), .8, .1), .5)), 1.3, .3)


@sfx(2, -1)
def kill(rng, k):
    """Remnant comes apart: a hit dissolving into falling glass."""
    fall = mix(*[(.05 + i * .028 + rng.uniform(0, .012), stereo(I.glass(98 - i * 1.5 + rng.integers(-2, 3), .1, .6, rng, ring=.12), rng.uniform(-.7, .7)), .3) for i in range(16)])
    return room(mix((0, thump(50, 220, .3, 3), .9), (0, crunch(rng, .15, 400, 7000), .7), (0, fall, .9), (.05, whoosh(rng, .6, (2400, 1100, 200), .9, .1), .5)), .9, .3)


@sfx(1, 1)
def battle_start(rng, k):
    """Field shatters into the battle."""
    shards = mix(*[(.28 + rng.uniform(0, .25), stereo(I.glass(rng.integers(82, 101), .1, .8, rng, ring=.15), rng.uniform(-.9, .9)), .22) for i in range(22)])
    ch = mix(*[(.28, I.brass(m, .5, 1, rng, stab=True), .4) for m in (50, 62, 65, 69, 76)])
    return room(mix((0, fade(I.rev_crash(1, rng, .3)), .7), (0, whoosh(rng, .32, (200, 3500, 7000), 1.2, .9), .9), (.28, thump(36, 260, .8, 4, .04), 1.1), (.28, crunch(rng, .2, 1500, 13000, 5), .8), (.28, shards, 1), (0, ch, 1)), 1.2, .25)


@sfx(1, 2)
def advantage(rng, k):
    ch = mix(*[(i * .085, mix(*[(0, I.brass(m + s, .07 if i < 3 else .8, 1, rng, stab=i < 3), .35) for m in (57, 62, 65, 69)]), 1) for i, s in enumerate((0, 0, 3, 5))])
    return room(mix((0, ch, 1), (.255, thump(38, 260, .7, 4), 1), (.255, stereo(I.crash(1, rng, 1.4)), .8)), 1, .25)


@sfx(1, 0)
def ambushed(rng, k):
    ch = mix(*[(.0, I.strings(m, .8, .95, rng, att=.01, trem=True), .6) for m in (50, 56, 61, 62, 67)])
    return room(mix((0, ch, 1), (0, thump(36, 200, .7, 4), 1), (0, stereo(I.china(1, rng)), .7)), 1, .3)


@sfx(1, -3)
def aggro(rng, k):
    return room(mix((0, tone([74, 75], .05, "synth_lead", .07, .9, rng), .8), (0, thump(70, 200, .12), .6), (.05, shing(rng, 3000, .25, 1.2), .3)), .4, .2)


@sfx(1, -8)
def lock_on(rng, k):
    return tone([81, 88], .04, "chip", .035, .8, rng)


@sfx(1, -5)
def weapon_switch(rng, k):
    return mix((0, whoosh(rng, .14, (900, 3600, 1800), 1.4, .6), .6), (.08, metal(rng, 1600, .18, 10), .5), (.085, shing(rng, 3900, .25, 1.15), .4))


# ---------- footsteps ----------
def _step(rng, lo, hi, body, t=.07, dr=1.5, grit=0):
    p = [(0, crunch(rng, t, lo, hi, dr), .6), (0, thump(70, 140, .06, 1.2), body)]
    if grit:
        p.append((.01, debris(rng, .09, grit, (lo * 2, hi)), .5))
    return mix(*p)


for nm, a in dict(stone=(500, 3200, .5, .05), metal=(900, 5200, .5, .05), sand=(900, 5500, .25, .13, .8, 6), grass=(1400, 7000, .25, .12, .7, 9), wood=(200, 1700, .9, .06)).items():
    sfx(4, -14, name=f"step_{nm}")(lambda rng, k, a=a, nm=nm: _step(rng, *a) if nm != "metal" else mix((0, _step(rng, *a), 1), (0, metal(rng, 700, .12, 8), .25)))


# ---------- turn-based battle ----------
@sfx(1, -5)
def turn_start(rng, k):
    return room(mix((0, whoosh(rng, .22, (500, 3200, 1400), 1.3, .6, (-.6, .6)), .8), (.1, tone([74, 81], .045, "vibes", .2, .8, rng, ring=.2), .6)), .5, .2)


@sfx(1, -4)
def enemy_turn(rng, k):
    return room(mix((0, whoosh(rng, .3, (1800, 500, 200), 1.1, .3, (.6, -.6)), .8), (.06, tone([50, 49], .07, "synth_bass", .14, .9, rng), .7)), .5, .2)


@sfx(1, -3)
def press_turn_gain(rng, k):
    """A half turn icon earned."""
    return room(tone([81, 86, 93], .045, "glock", .2, .9, rng, ring=.35), .7, .25)


@sfx(1, -4)
def press_turn_lost(rng, k):
    return room(mix((0, debris(rng, .25, 12, (1800, 6500)), .6), (0, tone([65, 59], .07, "synth_bass", .09, .9, rng), .7)), .4, .18)


@sfx(1, 1)
def weak(rng, k):
    return room(mix((0, crunch(rng, .12, 900, 11000, 7), 1), (0, thump(44, 320, .4, 4), 1), (.01, tone([86, 93], .02, "bell", .2, 1, rng, ring=.12), .6), (0, metal(rng, 1250, .5, 14, 1.2), .5)), .7, .22)


@sfx(1, 2)
def critical(rng, k):
    return room(mix((0, whoosh(rng, .12, (1500, 7000, 5000), 1.2, .9), .7), (.11, crunch(rng, .3, 400, 12000, 9), 1.1), (.11, thump(34, 360, .7, 5, .03), 1.2), (.11, shing(rng, 3600, .7, .88), .6)), .9, .25)


@sfx(1, -3)
def resist(rng, k):
    return room(mix((0, thump(110, 200, .1, 1.5), .9), (0, eq(metal(rng, 300, .15, 10, .3), "lp", 1800), .9)), .3, .12)


@sfx(1, -2)
def nullify(rng, k):
    return room(mix((0, eq(metal(rng, 440, .6, 12, .4, attack=.2), "lp", 2600), .8), (0, env(sweep(520, 260, .35), .005, .2), .5)), .7, .3)


@sfx(1, -1)
def repel(rng, k):
    return room(mix((0, metal(rng, 1400, .6, 14, 1.2), .8), (.02, env(sweep(400, 2400, .28, "saw"), .005, .1), .2), (.02, whoosh(rng, .32, (600, 5000, 7000), 1.5, .6, (.7, -.7)), .8)), .7, .25)


@sfx(1, -2)
def drain(rng, k):
    return room(mix((0, whoosh(rng, .7, (2600, 900, 350), 2, .5), .6), (0, env(sweep(900, 220, .6, vib=14), .03, .2), .35), (.35, tone([69, 74, 77], .06, "flute", .12, .7, rng), .35)), .8, .3)


@sfx(2, -6)
def miss(rng, k):
    return whoosh(rng, .3, (900, 2800, 700), 1.1, .35, (-.8, .8))


@sfx(3, 0)
def shoot(rng, k):
    """Firearm: crack, body and a slap of room."""
    return room(mix((0, crunch(rng, .03, 1500, 14000, 9), 1.2), (0, crunch(rng, .16, 200, 4200, 7), .9), (0, thump(48, 260, .2, 4, .012), 1), (.05, metal(rng, 2600, .1, 6), .12)), .7, .3)


@sfx(1, -4)
def aim(rng, k):
    return mix((0, metal(rng, 1900, .05, 7), .6), (.07, metal(rng, 1300, .07, 8), .8), (.07, thump(140, 260, .05, 1.5), .4))


@sfx(1, -3)
def guard(rng, k):
    return room(mix((0, metal(rng, 480, .35, 14, .6), .7), (0, env(sweep(200, 420, .25), .01, .1), .4), (0, whoosh(rng, .2, (400, 1800, 900), 1.1, .4), .5)), .5, .2)


@sfx(1, -3)
def cast(rng, k):
    """Power gathers; cut to the element when it lands."""
    return room(mix((0, whoosh(rng, .6, (250, 1800, 5200), 1.6, .88), .8), (0, env(sweep(146.8, 587.3, .55, "saw"), .2, .04), .07), (.05, tone([62, 69, 74, 77, 81, 86], .075, "glass", .2, .6, rng, ring=.2), .45)), .9, .3)


@sfx(1, 1)
def afterimage(rng, k):
    """The other self steps out: reversed voices, a split-stereo double hit."""
    v = mix(*[(0, I.choir(m, .75, .9, rng, "ah", .3, .6), .6) for m in (50, 57, 62, 65, 69)])
    return room(mix((0, v, 1), (0, fade(I.rev_crash(.9, rng, .55)), .5), (.55, stereo(thump(40, 280, .6, 4), -.7), 1), (.61, stereo(thump(40, 280, .6, 4), .7), .9), (.55, shing(rng, 3000, .9, 1.06), .5), (.56, whoosh(rng, .6, (5000, 1800, 300), .9, .08), .7)), 1.6, .35)


@sfx(2, 1)
def fire(rng, k):
    n = secs(1.3)
    fl = eq(noise(n, rng), "lp", 1400) * (1 + .6 * eq(noise(n, rng), "lp", 14) * 30)
    e = pts([(0, 0), (.05, 1), (.35, .7), (1.3, 0)], n)
    crack = debris(rng, 1.0, 40, (1500, 6000))
    return room(mix((0, whoosh(rng, .5, (300, 1900, 500), .7, .2), 1.1), (0, drive(fl * e, 2), .7), (.02, thump(42, 160, .6, 3), .9), (.05, crack, .5)), .8, .2)


@sfx(2, 0)
def ice(rng, k):
    sh = mix(*[(rng.beta(1, 2) * .35, stereo(I.glass(rng.integers(86, 104), .1, .9, rng, ring=.12), rng.uniform(-.8, .8)), .3) for _ in range(20)])
    return room(mix((0, env(sweep(2600, 5200, .22), .01, .03), .12), (.18, sh, 1), (.18, crunch(rng, .18, 2200, 13000, 5), .9), (.18, thump(70, 300, .25), .7), (.25, debris(rng, .5, 26, (3000, 8000)), .6)), 1, .3)


@sfx(2, 1)
def volt(rng, k):
    return room(mix((0, crunch(rng, .04, 1000, 14000, 9), 1.2), (0, stereo(zap(rng, .45, 90), -.4), .7), (.04, stereo(zap(rng, .5, 64), .4), .7), (.01, thump(40, 220, .6, 4), 1), (.25, zap(rng, .25, 120), .35)), .9, .25)


@sfx(2, 0)
def wind(rng, k):
    a = whoosh(rng, .9, (300, 2400, 500), 2.4, .4, (-.9, .9))
    b = whoosh(rng, .8, (500, 3600, 700), 2.8, .45, (.9, -.9))
    return room(mix((0, a, 1), (.1, b, .8), (.25, whoosh(rng, .18, (1500, 6500, 2200), 1.5), .7), (.38, whoosh(rng, .18, (1500, 7200, 2200), 1.5), .7)), .7, .2)


@sfx(1, 0)
def light(rng, k):
    c = tone([74, 78, 81, 86, 90], .03, "bell", .4, .8, rng, ring=.3)
    v = mix(*[(.05, I.choir(m, .5, .8, rng, "ah", .06, .6), .5) for m in (74, 78, 81)])
    return room(mix((0, c, .7), (0, v, .8), (.0, whoosh(rng, .5, (2000, 7000, 9000), 1, .3), .5), (0, thump(60, 200, .3), .5)), 1.8, .4)


@sfx(1, 1)
def dark(rng, k):
    n = secs(1.1)
    g = reverb(np.column_stack([noise(n, rng)] * 2) * decay(n, .6)[:, None], .8, size=2)
    v = mix(*[(0, I.choir(m, .7, .9, rng, "oh", .1, .5), .6) for m in (38, 44, 50)])
    return room(mix((0, env(sweep(320, 45, .9, "saw"), .02, .3), .25), (0, thump(32, 140, 1.1, 4, .08), 1.1), (0, v, 1), (0, eq(g, "lp", 900), .5)), 1.5, .3)


@sfx(1, 2)
def almighty(rng, k):
    return room(mix((0, fade(I.rev_crash(1, rng, .6)), .7), (.58, stereo(I.boom(1, rng)), 1.1), (.58, crunch(rng, .5, 300, 9000, 6), .7), (.6, tone([62, 69, 74, 81, 86, 93], .02, "bell", .5, .9, rng, ring=.35), .5)), 2, .35)


@sfx(1, -2)
def heal(rng, k):
    return room(mix((0, tone([74, 78, 81, 86, 90, 93], .055, "glock", .2, .6, rng, ring=.4), .7), (0, mix(*[(0, I.flute(m, .5, .5, rng), .25) for m in (74, 81)]), 1), (0, whoosh(rng, .7, (1200, 4200, 6500), 1.5, .5), .2)), 1.3, .35)


@sfx(1, -1)
def revive(rng, k):
    v = mix(*[(.1, I.choir(m, .9, .7, rng, "ah", .3, .7), .5) for m in (62, 66, 69, 74)])
    return room(mix((0, tone([62, 69, 74, 78, 81, 86, 90, 93], .06, "harp", .2, .8, rng), .8), (0, v, .8), (.5, tone([98], .1, "glock", .2, .8, rng), .5)), 1.8, .35)


@sfx(1, -3)
def buff(rng, k):
    return room(mix((0, tone([62, 66, 69, 74], .06, "synth_lead", .08, .8, rng), .7), (0, whoosh(rng, .4, (500, 2600, 5200), 1.5, .8), .5)), .6, .25)


@sfx(1, -3)
def debuff(rng, k):
    return room(mix((0, tone([69, 65, 62, 56], .07, "synth_lead", .09, .8, rng), .7), (0, whoosh(rng, .45, (3800, 1200, 250), 1.5, .2), .5)), .6, .25)


@sfx(1, -3)
def ailment(rng, k):
    return room(mix((0, env(sweep(420, 300, .5, "pulse", 9), .02, .2), .25), (0, tone([63, 62, 57], .08, "synth_bass", .12, .9, rng), .6)), .7, .25)


@sfx(1, -4)
def item_use(rng, k):
    return room(mix((0, tone([79, 86], .06, "marimba", .1, .9, rng), .9), (0, whoosh(rng, .15, (800, 2600, 1800), 1.2), .4)), .4, .18)


@sfx(1, 1)
def hero_down(rng, k):
    return room(mix((0, thump(38, 160, .8, 3, .06), 1.1), (0, tone([62, 61, 57], .12, "piano", .7, .9, rng), .7), (.02, crunch(rng, .2, 150, 2000, 4), .6)), 1.3, .3)


@sfx(1, 2)
def cutin(rng, k):
    """Portrait slash across the screen."""
    return room(mix((0, whoosh(rng, .26, (600, 5500, 3200), 1.2, .8, (-1, 1)), 1.1), (.2, shing(rng, 3300, .7, 1.1), .7), (.2, crunch(rng, .1, 1500, 12000, 5), .7), (.2, thump(46, 300, .4, 4), .9), (.2, mix(*[(0, I.brass(m, .18, 1, rng, stab=True), .3) for m in (62, 69, 74, 77)]), .9)), .7, .22)


@sfx(1, 2)
def finisher(rng, k):
    """Single-hero finish: silence-making hit and a long tail."""
    return room(mix((0, whoosh(rng, .45, (250, 4500, 8000), 1.1, .95), 1), (.43, stereo(I.boom(1, rng)), 1.2), (.43, crunch(rng, .35, 400, 12000, 9), 1.1), (.44, shing(rng, 2600, 1.4, .85), .6), (.43, stereo(I.crash(1, rng, 2.4)), .9)), 2, .35)


@sfx(1, 2)
def finisher_party(rng, k):
    """Four strikes, one per hero, then the walk-away boom."""
    p = []
    for i, m in enumerate((62, 65, 69, 74)):
        o = i * .16
        p += [(o, whoosh(rng, .16, (700, 6000, 2500), 1.3, .5, (-.8 + .5 * i, .8 - .5 * i)), .8), (o + .06, crunch(rng, .1, 900, 10000, 6), .7), (o + .06, thump(60, 300, .16, 3), .8), (o + .06, I.brass(m, .1, 1, rng, stab=True), .5)]
    p += [(.9, stereo(I.boom(1, rng)), 1.3), (.9, stereo(I.crash(1, rng, 2.4)), 1), (.9, mix(*[(0, I.brass(m, 1.3, 1, rng, rel=.5), .35) for m in (50, 57, 62, 65, 69, 76)]), 1)]
    return room(mix(*p), 2.2, .35)


# ---------- menus: everything in D minor so it sits on any track ----------
@sfx(3, -12)
def ui_move(rng, k):
    return mix((0, stereo(I.stick(.9, rng)), .5), (0, tone([81 + (0, 3, 5)[k]], .01, "marimba", .05, .5, rng, ring=.12), .9))


@sfx(1, -7)
def ui_confirm(rng, k):
    return room(mix((0, whoosh(rng, .1, (1200, 4200, 2400), 1.2), .4), (0, tone([74, 81], .035, "marimba", .1, .9, rng, ring=.5), .9), (.03, tone([93], .01, "glock", .1, .5, rng, ring=.12), .4)), .25, .12)


@sfx(1, -9)
def ui_cancel(rng, k):
    return room(mix((0, whoosh(rng, .12, (2600, 1300, 500), 1.2, .25), .5), (0, tone([77, 69], .04, "marimba", .1, .8, rng, ring=.4), .8)), .25, .1)


@sfx(1, -8)
def ui_error(rng, k):
    return tone([56, 56], .09, "synth_bass", .05, .8, rng)


@sfx(1, -5)
def ui_open(rng, k):
    return room(mix((0, whoosh(rng, .26, (400, 4200, 2200), 1.3, .55, (-.8, .5)), .9), (.07, tone([62, 69, 77, 84], .022, "rhodes", .25, .8, rng), .5), (.12, crunch(rng, .03, 2000, 9000, 2), .3)), .5, .18)


@sfx(1, -7)
def ui_close(rng, k):
    return room(mix((0, whoosh(rng, .22, (2800, 1600, 300), 1.3, .3, (.5, -.8)), .9), (.02, tone([77, 69, 62], .025, "rhodes", .12, .6, rng), .4)), .35, .12)


@sfx(2, -9)
def ui_tab(rng, k):
    return mix((0, whoosh(rng, .13, (1000, 5200, 2600), 1.6, .5, (-.6, .6) if k else (.6, -.6)), .7), (.03, stereo(I.stick(.8, rng)), .5))


@sfx(3, -9)
def ui_stance(rng, k):
    """Hovering a battle command: the hero shifts stance, so a little cloth and steel."""
    return mix((0, whoosh(rng, .17, (500, 1900, 800), 1, .4), .7), (.05, shing(rng, 3600 + 300 * k, .16, 1.1), .3), (0, tone([74 + (0, 3, 7)[k]], .01, "marimba", .05, .5, rng, ring=.2), .5))


@sfx(1, -12)
def ui_page(rng, k):
    return mix((0, whoosh(rng, .16, (2200, 5200, 3000), .8, .5), .8))


@sfx(1, -3)
def ui_save(rng, k):
    return room(tone([74, 78, 81, 88, 86], .07, "vibes", .3, .7, rng, ring=.4), 1, .3)


@sfx(1, -6)
def ui_buy(rng, k):
    return room(mix((0, metal(rng, 2900, .25, 6, 1, 3), .5), (.06, metal(rng, 3500, .35, 6, 1, 3), .6), (0, tone([81, 86], .06, "marimba", .1, .8, rng), .5)), .3, .15)


@sfx(1, -6)
def ui_equip(rng, k):
    return room(mix((0, metal(rng, 900, .14, 10), .7), (.06, metal(rng, 1500, .2, 10), .5), (0, thump(100, 200, .07), .5)), .3, .12)


@sfx(3, -17)
def dialogue_tick(rng, k):
    n = secs(.035)
    return fade(modal(np.array([740., 1480]) * (1, 1.06, .95)[k], np.array([.6, .2]), np.array([.03, .02]), np.zeros(2), n), .008)


@sfx(1, -14)
def exp_tick(rng, k):
    return tone([93], .01, "marimba", .04, .6, rng, ring=.08)


@sfx(1, 0)
def level_up(rng, k):
    ch = mix(*[(i * .09, mix(*[(0, I.brass(m, .08 if i < 3 else .7, .9, rng, stab=i < 3), .32) for m in c]), 1) for i, c in enumerate(((62, 66, 69), (62, 66, 69), (64, 67, 71), (66, 69, 73, 78)))])
    return room(mix((0, ch, 1), (.27, tone([86, 90, 93, 98], .045, "glock", .3, .8, rng), .5)), 1, .28)


@sfx(1, -5)
def notify(rng, k):
    return room(tone([81, 88], .08, "vibes", .2, .8, rng, ring=.3), .5, .22)


@sfx(1, -2)
def quest_update(rng, k):
    return room(mix((0, whoosh(rng, .2, (700, 3000, 1500), 1.2), .4), (.05, tone([62, 69, 74, 81], .08, "rhodes", .4, .9, rng), .8)), .9, .28)


@sfx(1, -2)
def item_get(rng, k):
    return room(tone([74, 78, 81, 86], .07, "glock", .3, .8, rng, ring=.5), .9, .28)


# ---------- world ----------
@sfx(1, 0)
def fast_travel(rng, k):
    return room(mix((0, whoosh(rng, .9, (200, 2600, 7500), 1.4, .85, (-.6, .6)), 1), (0, tone([62, 66, 69, 74, 78, 81, 86, 90], .09, "harp", .2, .7, rng), .5), (.8, thump(45, 200, .5, 3), .8)), 1.4, .3)


@sfx(1, -1)
def map_zoom_in(rng, k):
    """Pixel map dives into the real city: chip arpeggio turning into air."""
    return room(mix((0, tone([62, 69, 74, 78, 81, 86, 90, 93], .045, "chip", .04, .7, rng), .6), (.1, whoosh(rng, .8, (300, 2200, 6500), 1.2, .8), 1), (.75, thump(50, 180, .4, 3), .7)), 1, .25)


@sfx(1, -1)
def map_zoom_out(rng, k):
    return room(mix((.25, tone([93, 90, 86, 81, 78, 74, 69, 62], .045, "chip", .04, .7, rng), .6), (0, whoosh(rng, .75, (5500, 2000, 300), 1.2, .2), 1)), 1, .25)


@sfx(2, -19)
def map_step(rng, k):
    return stereo(I.chip(74 + 3 * k, .02, .5, rng))


@sfx(1, -5)
def door(rng, k):
    return room(mix((0, metal(rng, 620, .08, 8, .5), .5), (.06, whoosh(rng, .35, (250, 900, 300), .9, .5), .8), (.38, thump(70, 170, .14, 2), .8)), .5, .2)


@sfx(1, -2)
def chest(rng, k):
    return room(mix((0, metal(rng, 700, .1, 9, .6), .6), (.08, whoosh(rng, .28, (250, 1000, 600), .9), .6), (.25, tone([74, 78, 81, 86, 90], .05, "glock", .3, .8, rng, ring=.5), .7)), 1, .28)


@sfx(1, -2)
def checkpoint(rng, k):
    v = mix(*[(0, I.choir(m, .8, .6, rng, "oo", .2, .7), .5) for m in (62, 69, 76)])
    return room(mix((0, v, .9), (0, tone([74, 81, 88], .1, "glass", .5, .7, rng, ring=.5), .6)), 1.8, .35)


@sfx(1, -4)
def switch_on(rng, k):
    return room(mix((0, thump(90, 200, .08), .7), (0, metal(rng, 800, .1, 8), .5), (.05, env(sweep(110, 220, .5, "saw"), .05, .2), .15), (.05, zap(rng, .1, 110), .2)), .5, .2)


# ---------- ambience loops ----------
def _loop(fn, t=16.0, x=2.0):
    """Crossfade the end into the start so the bed never clicks."""
    a = fn(t + x)
    k = secs(x)
    w = np.linspace(0, 1, k)[:, None]
    out = a[:secs(t)].copy()
    out[:k] = a[:k] * np.sqrt(w) + a[secs(t):secs(t) + k] * np.sqrt(1 - w)
    return out


def _st(n, rng):
    return np.column_stack([noise(n, rng), noise(n, rng)])


@sfx(1, -10, True)
def amb_rain(rng, k):
    def f(t):
        n = secs(t)
        x = eq(eq(_st(n, rng), "hp", 900), "lp", 7000) * .35 + eq(_st(n, rng), "lp", 350) * .25
        for _ in range(int(t * 45)):
            s, m = rng.integers(0, n - 2000), secs(rng.uniform(.004, .014))
            x[s:s + m] += (eq(noise(m, rng), "bp", rng.uniform(1500, 6000), q=3) * decay(m, .012))[:, None] * rng.uniform(.3, 1.5) * np.array([rng.uniform(.3, 1), rng.uniform(.3, 1)])
        h = np.arange(n) / SR
        return x + (np.sin(TAU * 100 * h) * .02 + np.sin(TAU * 200 * h) * .012)[:, None]
    return _loop(f)


def _gusts(rng, n, lo, hi, q, rate):
    t = np.arange(n) / SR
    g = sum(np.sin(TAU * rate * r * t + rng.uniform(0, 6)) for r in (1, 1.7, 2.9)) / 3
    return np.column_stack([svf(noise(n, rng), lo + (hi - lo) * (.5 + .5 * g), q, "bp") * (.55 + .45 * g) for _ in (0, 1)])


@sfx(1, -12, True)
def amb_grassland(rng, k):
    def f(t):
        n = secs(t)
        x = _gusts(rng, n, 300, 900, .8, .11) * .5 + eq(_gusts(rng, n, 2500, 5000, .7, .17), "hp", 2000) * .25
        for _ in range(int(t * .9)):  # birds
            s, p, b = rng.integers(0, n - SR), rng.uniform(.2, .9), rng.uniform(2600, 4300)
            for c in range(rng.integers(2, 5)):
                m = secs(.07)
                w = np.sin(TAU * np.cumsum(b * (1 + .12 * np.sin(np.linspace(0, 6, m) + c))) / SR) * np.hanning(m) * .07
                o = s + secs(.11) * c
                x[o:o + m] += w[:, None] * np.array([p, 1.1 - p])
        return x
    return _loop(f)


@sfx(1, -12, True)
def amb_desert(rng, k):
    return _loop(lambda t: _gusts(rng, secs(t), 220, 700, 1.6, .08) * .7 + eq(_gusts(rng, secs(t), 3500, 6500, .8, .13), "hp", 3000) * .18)


@sfx(1, -10, True)
def amb_sea(rng, k):
    def f(t):
        x = np.zeros((secs(t) + 1, 2))
        for s in np.arange(-3, t, 4.5):
            w = I._wave(60, 8, 1, rng)
            a, b = secs(max(s, 0)) if s > 0 else 0, secs(-s) if s < 0 else 0
            m = min(len(x) - a, len(w) - b)
            x[a:a + m] += w[b:b + m]
        x[:secs(t)] += eq(_st(secs(t), rng), "lp", 400) * .2
        return x
    return _loop(f, 18)


@sfx(1, -12, True)
def amb_machinery(rng, k):
    def f(t):
        n = secs(t)
        h = np.arange(n) / SR
        hum = sum(np.sin(TAU * 60 * m * h + m) * a for m, a in ((1, .5), (2, .6), (3, .25), (5, .12), (7, .06)))
        x = (hum * .22)[:, None] + eq(_st(n, rng), "bp", 320, q=.6) * .18
        for s in np.arange(.5, t - 1, 2.0):
            c = metal(np.random.default_rng(5), 420, .3, 8, .3)
            i = secs(s)
            x[i:i + len(c)] += c[:len(x) - i, None] * np.array([.05, .1])
        return x
    return _loop(f)


@sfx(1, -12, True)
def amb_seam(rng, k):
    def f(t):
        n = secs(t)
        h = np.arange(n) / SR
        x = np.zeros((n, 2))
        for i, fr in enumerate((123.47, 185, 277.18, 369.99, 554.37, 739.99)):
            a = (.5 + .5 * np.sin(TAU * (i + 2) / 16 * h + i)) * .09 / (1 + i * .25)
            x[:, i % 2] += np.sin(TAU * fr * h) * a
            x[:, 1 - i % 2] += np.sin(TAU * fr * 1.002 * h + 1) * a * .7
        return x + _gusts(rng, n, 1500, 4000, 2, .1) * .08
    return _loop(f)


# ---------- output ----------
def trim(x, thr=-62):
    a = np.max(np.abs(x), axis=1)
    k = np.nonzero(a > db(thr) * a.max())[0]
    return fade(x[:k[-1] + 1], .02)


def loudest(x, w=.1):
    """Loudest 100 ms, perceptually weighted, in dB."""
    y = eq(eq(x, "hp", 90), "high", 1800, 4)
    p = np.convolve((y ** 2).mean(1), np.ones(secs(w)) / secs(w), "same" if len(y) > secs(w) else "full")
    return 10 * np.log10(p.max() + 1e-12)


def one(name):
    import zlib
    fn, takes, level, loop = REG[name]
    out = []
    for k in range(takes):
        x = fn(np.random.default_rng(zlib.crc32(f"{name}{k}".encode())), k)
        x = stereo(x) if x.ndim == 1 else x
        assert np.all(np.isfinite(x)), name
        x = eq(x, "hp", 30)
        if not loop:
            x = trim(x)
        # level 0 sits at -15 dB; the file is normalised to that loudness, held under the ceiling by a limiter
        x = x * db(-15 + level - loudest(x))
        over = np.abs(x).max()
        out.append(limit(x, -1) if over > db(-1) else x)
    return name, out, loop


def build(folder, names, write):
    from concurrent.futures import ProcessPoolExecutor
    folder.mkdir(parents=True, exist_ok=True)
    data = {}
    with ProcessPoolExecutor(4) as ex:
        for name, xs, loop in ex.map(one, names or list(REG), chunksize=4):
            files = []
            for k, x in enumerate(xs):
                f = f"{name}.ogg" if k == 0 else f"{name}_{k + 1}.ogg"
                write(folder / f, x, SR)
                files.append(f"sfx/{f}")
            data[name] = dict(files=files, loop=loop, length=round(max(len(x) for x in xs) / SR, 2))
    return data
