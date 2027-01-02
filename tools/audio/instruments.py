"""Synthesised instruments. Each is fn(midi, dur, vel, rng, **opts) -> mono or stereo array incl. release."""
import numpy as np
from dsp import *


def _vib(f, n, rate=5.3, depth=0.25, delay=0.25, rng=None, ramp=0.35):
    """Frequency curve in Hz with delayed vibrato; depth in semitones."""
    t = np.arange(n) / SR
    ph = rng.uniform(0, TAU) if rng is not None else 0
    amt = np.clip((t - delay) / ramp, 0, 1) * depth
    return f * 2 ** (amt * np.sin(TAU * rate * t + ph) / 12)


# ---------- keys ----------
def rhodes(m, dur, vel, rng, bark=1.0, trem=0.25):
    f = hz(m)
    env = adsr(secs(dur), .002, 2.6 * (60 / max(m, 30)) ** .7, .0, .18, 2.2)
    n = len(env)
    t = np.arange(n) / SR
    idx = bark * (0.25 + 1.5 * vel ** 2) * np.clip((96 - m) / 40, .2, 1.1)
    mod = np.sin(TAU * f * t) * idx * (0.35 + .65 * np.exp(-t / .35))
    tine = np.sin(TAU * f * 14.02 * t) * np.exp(-t / .045) * .09 * vel if f * 14 < 18000 else 0
    x = np.sin(TAU * f * t + mod) + .22 * np.sin(TAU * f * 1.0015 * t) + tine
    x = eq(x, "low", 200, -3) * env * (.35 + .65 * vel)
    wob = trem * np.sin(TAU * 4.6 * t)
    return np.column_stack([x * (1 + wob), x * (1 - wob)]) * .5


def piano(m, dur, vel, rng, soft=False):
    f = hz(m)
    n = secs(dur) + secs(.35)
    K = int(min(28, 15000 / f))
    k = np.arange(1, K + 1)
    B = 0.0003 * 2 ** ((m - 60) / 12 * 1.1)
    fr = f * k * np.sqrt(1 + B * k * k)
    hardness = (.75 if soft else 1) * (.45 + .75 * vel)
    amp = np.abs(np.sin(np.pi * k * .121)) / k ** (1.9 - .75 * hardness)
    amp = amp * np.exp(-k * f / (2600 + 6500 * hardness))
    t60 = 13 * 2 ** (-(m - 40) / 17) / (1 + .18 * (k - 1))
    fs, am, ts = [], [], []
    for det, a, mul in ((-.35, .5, 1), (.3, .5, .9), (.02, .55, .22)):
        fs.append(fr * 2 ** (det / 1200 * 2)); am.append(amp * a); ts.append(t60 * mul)
    ph = rng.uniform(-.3, .3, K * 3)
    x = modal(np.concatenate(fs), np.concatenate(am), np.concatenate(ts), ph, n)
    nk = secs(.03)
    x[:nk] += eq(noise(nk, rng), "lp", 1800) * decay(nk, .03) * .25 * vel
    env = np.ones(n)
    h = secs(dur)
    env[h:] = np.exp(-np.arange(n - h) / SR / .07)
    x = x * env * np.minimum(1, np.arange(n) / 40) * (.25 + .75 * vel)
    p = np.clip((m - 62) / 60, -.35, .35)
    return stereo(fade(x, .03), p) * .6


def organ(m, dur, vel, rng, bars=(8, 8, 8, 3, 0, 2, 0, 0, 1), perc=.5, grit=1.6, fast=True):
    """Tonewheel organ through an overdriven rotary speaker."""
    f = hz(m)
    env = adsr(secs(dur), .004, .1, 1, .04)
    n = len(env)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for r, b in zip((.5, 1.5, 1, 2, 3, 4, 5, 6, 8), bars):
        if b and f * r < 15000:
            x += np.sin(TAU * f * r * t + r) * 10 ** (-(8 - b) * 3 / 20)
    x = x * env * .22 + perc * .5 * np.sin(TAU * f * 3 * t) * np.exp(-t / .12) * env
    c = secs(.004)
    x[:c] += noise(c, rng) * .12
    x = drive(x * (.6 + .4 * vel), grit)
    sp = 6.7 if fast else .8
    w = TAU * sp * t
    l = _mod(x, (.0012 + .0004 * np.sin(w)) * SR) * (1 + .22 * np.sin(w))
    r = _mod(x, (.0012 + .0004 * np.sin(w + 2)) * SR) * (1 + .22 * np.sin(w + 2))
    return np.column_stack([l, r]) * .4


def _mod(x, d):
    i = np.arange(len(x)) - d
    return np.interp(i, np.arange(len(x)), x, left=0)


def clav(m, dur, vel, rng, wah=True):
    f = hz(m)
    n = secs(dur) + secs(.05)
    e = secs(.004)
    exc = noise(e, rng) * np.hanning(e)
    x = pluck(exc, f, 2.2, .12, n) - .6 * np.roll(pluck(exc, f, 2.2, .12, n), int(SR / f * .18))
    x = norm(x) * np.where(np.arange(n) < secs(dur), 1, np.exp(-(np.arange(n) - secs(dur)) / SR / .012))
    if wah:
        fc = 500 + (900 + 2200 * vel) * np.exp(-np.arange(n) / SR / .11)
        x = .45 * x + 1.5 * svf(x, fc, 3.2, "bp")
    return fade(eq(x, "hp", 140) * (.4 + .6 * vel)) * .6


# ---------- basses ----------
def finger_bass(m, dur, vel, rng, slap=False, bright=0.0):
    f = hz(m)
    n = secs(dur) + secs(.06)
    e = int(SR / f)
    exc = noise(e, rng)
    exc = eq(exc, "lp", (900 + 2600 * vel + 2500 * bright) * (2.2 if slap else 1))
    pos = max(1, int(e * .17))
    exc = np.concatenate([exc, np.zeros(pos)]) - np.concatenate([np.zeros(pos), exc])
    x = norm(pluck(exc - exc.mean(), f, 5.5, .32, n))
    t = np.arange(n) / SR
    sub = np.sin(TAU * f * t) * np.exp(-t / 1.4) * .75 + .28 * np.sin(TAU * 2 * f * t) * np.exp(-t / .5)
    y = .62 * x + sub
    if slap:
        k = secs(.02)
        y[:k] += eq(noise(k, rng), "hp", 2000) * decay(k, .018) * .9 * vel
        y = y + .5 * eq(y, "peak", 2600, 7) * np.exp(-t / .12)
    y = drive(y, 1.5)
    env = np.where(t < dur, 1, np.exp(-(t - dur) / .018)) * np.minimum(1, t / .002)
    return fade(y * env * (.45 + .55 * vel)) * .75


def synth_bass(m, dur, vel, rng, cutoff=500, envamt=2200, res=2.2, dec=.18, sub=.6, slide=None):
    f = hz(m)
    env = adsr(secs(dur), .003, .5, .75, .05)
    n = len(env)
    fr = np.full(n, f)
    if slide is not None:
        fr = f * 2 ** ((slide - m) / 12 * np.exp(-np.arange(n) / SR / .035))
    x = .5 * saw(fr, .1) + .5 * saw(fr * 1.006, .6)
    fc = cutoff + envamt * vel * np.exp(-np.arange(n) / SR / dec)
    x = svf(svf(x, fc, res), fc * 1.3, .7)
    return fade(drive((x + sub * sine(fr * 1.0)) * env, 1.6) * (.5 + .5 * vel)) * .65


def reese(m, dur, vel, rng, cutoff=700, lfo=.3):
    f = hz(m)
    env = adsr(secs(dur), .01, .5, .9, .08)
    n = len(env)
    fr = np.full(n, f)
    t = np.arange(n) / SR
    x = sum(saw(fr * 2 ** (c / 1200), p) for c, p in ((-14, .1), (0, .4), (13, .8))) / 3
    x = svf(drive(x, 2.2), cutoff * (1 + .5 * np.sin(TAU * lfo * t)), 1.4)
    return fade((x * .8 + .6 * np.sin(TAU * f * t)) * env * (.5 + .5 * vel)) * .6


# ---------- guitars ----------
def _string(m, n, rng, t60=5, damp=.25, pos=.15, bright=6000):
    f = hz(m)
    e = max(8, int(SR / f))
    exc = eq(noise(e, rng), "lp", bright)
    p = max(1, int(e * pos))
    exc = np.concatenate([exc, np.zeros(p)]) - np.concatenate([np.zeros(p), exc])
    return norm(pluck(exc - exc.mean(), f, t60, damp, n))


def ac_guitar(m, dur, vel, rng):
    n = secs(dur) + secs(.25)
    x = _string(m, n, rng, 4.2, .22, .13, 2500 + 7000 * vel)
    x = x + .5 * eq(x, "bp", 105, q=2) + .4 * eq(x, "bp", 215, q=2) + .25 * eq(x, "high", 4500, 5)
    env = np.where(np.arange(n) < secs(dur), 1, np.exp(-(np.arange(n) - secs(dur)) / SR / .08))
    return fade(eq(x, "hp", 75) * env * (.3 + .7 * vel), .02) * .5


def cl_guitar(m, dur, vel, rng, mute=False, wah=0):
    n = secs(dur) + secs(.08)
    x = _string(m, n, rng, .35 if mute else 4, .3, .22, 3000 + 5000 * vel)
    if wah:
        t = np.arange(n) / SR
        x = .25 * x + 1.7 * svf(x, 550 + wah * 1900 * np.exp(-((t - .05) / .09) ** 2), 2.6, "bp")
    env = np.where(np.arange(n) < secs(dur), 1, np.exp(-(np.arange(n) - secs(dur)) / SR / .02))
    return fade(eq(eq(x, "hp", 160), "peak", 2400, 4) * env * (.35 + .65 * vel)) * .5


def cabinet(x):
    x = eq(eq(x, "hp", 85), "peak", 130, 3, 1)
    x = eq(eq(x, "peak", 420, -4, 1), "peak", 2600, 5, .9)
    return eq(eq(x, "lp", 4800), "lp", 5600, q=.9)


def power_guitar(m, dur, vel, rng, mute=False, notes=(0, 7, 12), gain=9):
    """Double-tracked distorted power chord."""
    out = []
    for side in (0, 1):
        n = secs(dur) + secs(.05)
        x = 0
        for k in notes:
            x = x + _string(m + k + (side - .5) * .09, n, rng, .5 if mute else 7, .3 if mute else .2, .12 + .05 * side,
                            2200 if mute else 6000)
        t = np.arange(n) / SR
        x = eq(x, "hp", 110) * (np.exp(-t / .09) if mute else 1)
        x = cabinet(oversampled_drive(x / len(notes) * 1.6, gain, .08))
        env = np.where(t < dur, 1, np.exp(-(t - dur) / .015)) * np.minimum(1, t / .002)
        out.append(fade(x * env))
    return np.column_stack(out) * (.45 + .55 * vel) * .42


def lead_guitar(m, dur, vel, rng, frm=None):
    """Sustained singing lead; frm bends in from another note."""
    env = adsr(secs(dur), .006, .8, .85, .09)
    n = len(env)
    f = _vib(hz(m), n, 5.6, .32, .22, rng)
    if frm is not None:
        f = f * 2 ** ((frm - m) / 12 * np.exp(-np.arange(n) / SR / .03))
    x = .6 * saw(f) + .4 * pulse(f * 1.001, .3, .2)
    k = secs(.02)
    x[:k] += noise(k, rng) * .5 * np.linspace(1, 0, k)
    x = eq(svf(x, 1400 + 2400 * np.exp(-np.arange(n) / SR / .4) + 900 * vel, .9), "hp", 180)
    x = cabinet(oversampled_drive(x * 1.1, 4.5, .1)) * env
    return fade(x) * (.5 + .5 * vel) * .42


# ---------- strings, brass, winds, voices ----------
def strings(m, dur, vel, rng, att=.09, rel=.35, bright=1.0, voices=6, trem=False):
    """Section: detuned bowed voices spread across the stereo field."""
    env = adsr(secs(dur), att, .6, .88, rel)
    n = len(env)
    out = np.zeros((n, 2))
    for v in range(voices):
        f = _vib(hz(m) * 2 ** (rng.normal(0, 7) / 1200), n, rng.uniform(4.6, 6.2), .14, .15, rng)
        x = saw(f, rng.uniform())
        if trem:
            t = np.arange(n) / SR
            x = x * (.55 + .45 * np.sin(TAU * rng.uniform(11, 13) * t + rng.uniform(0, 6)))
        out += stereo(x, (v / (voices - 1) * 2 - 1) * .8)
    out /= voices ** .6
    fc = (1100 + 3800 * vel) * bright
    out = eq(eq(out, "lp", fc), "lp", fc * 1.6)
    out = eq(eq(eq(out, "hp", 130), "peak", 480, 2.5, 1.2), "peak", 2900, 2, 1.5)
    return fade(out * env[:, None], .02) * (.35 + .65 * vel) * .5


def spicc(m, dur, vel, rng, voices=5):
    return strings(m, min(dur, .11), vel, rng, .012, .13, 1.15, voices) * 1.15


def violin(m, dur, vel, rng, frm=None, vibd=.28):
    env = adsr(secs(dur), .045, .5, .9, .12)
    n = len(env)
    f = _vib(hz(m), n, 5.7, vibd, .14, rng, .25)
    if frm is not None:
        f = f * 2 ** ((frm - m) / 12 * np.exp(-np.arange(n) / SR / .028))
    x = saw(f, .3) + .05 * eq(noise(n, rng), "bp", 3200, q=.8)
    for fr, g, q in ((290, 5, 3), (460, 4, 3), (700, 3, 2), (1150, -3, 1.5), (2700, 6, 1.2), (4200, 2, 1.5)):
        x = eq(x, "peak", fr, g, q)
    x = eq(eq(x, "hp", 190), "lp", 4200 + 3000 * vel)
    return fade(x * env, .01) * (.4 + .6 * vel) * .3


def brass(m, dur, vel, rng, voices=3, stab=False, rel=.08):
    env = adsr(secs(dur), .022, .15, .8, rel)
    n = len(env)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for v in range(voices):
        f = hz(m) * 2 ** (rng.normal(0, 5) / 1200)
        fr = _vib(f, n, 5.1, .12, .35, rng) * 2 ** (-.5 * np.exp(-t / .018) / 12)
        x = saw(fr, rng.uniform())
        pk = (900 + 4600 * vel) * (1 + .15 * rng.normal())
        fc = pk * (.3 + .7 * (1 - np.exp(-t / .03))) * (.62 + .38 * np.exp(-t / (.12 if stab else .5)))
        x = svf(svf(x, fc, .9), fc * 1.5)
        out += stereo(x, (v - (voices - 1) / 2) * .45)
    out = eq(eq(eq(out, "hp", 130), "peak", 620, 2, 1), "peak", 1700, 3.5, 1.2)
    return fade(drive(out * env[:, None] / voices ** .7, 1.3)) * (.35 + .65 * vel) * .6


def flute(m, dur, vel, rng, frm=None, breath=1.0):
    env = adsr(secs(dur), .05, .3, .9, .1)
    n = len(env)
    f = _vib(hz(m), n, 5.0, .18, .25, rng)
    if frm is not None:
        f = f * 2 ** ((frm - m) / 12 * np.exp(-np.arange(n) / SR / .025))
    ph = TAU * np.cumsum(f) / SR
    am = 1 + .1 * np.sin(TAU * 5 * np.arange(n) / SR)
    x = (np.sin(ph) + (.2 + .25 * vel) * np.sin(2 * ph) + .12 * vel * np.sin(3 * ph) + .04 * np.sin(4 * ph)) * am
    nz = noise(n, rng)
    x += breath * (.10 * svf(nz, np.clip(f * 2, 100, 9000), 1.5, "bp") + .03 * eq(nz, "hp", 4000))
    k = min(n, secs(.05))
    x[:k] += breath * .25 * eq(noise(k, rng), "bp", 1800) * np.hanning(k)
    return fade(x * env) * (.45 + .55 * vel) * .42


def reed(m, dur, vel, rng, frm=None):
    """Ney/duduk-like breathy reed for Ochre."""
    env = adsr(secs(dur), .07, .3, .88, .14)
    n = len(env)
    f = _vib(hz(m), n, 5.2, .35, .3, rng, .5)
    if frm is not None:
        f = f * 2 ** ((frm - m) / 12 * np.exp(-np.arange(n) / SR / .05))
    x = pulse(f, .42) * .8 + .12 * svf(noise(n, rng), f * 1.5, 1.2, "bp")
    x = eq(eq(eq(x, "lp", 1500 + 1500 * vel), "peak", 560, 6, 1.5), "hp", 160)
    return fade(x * env) * (.4 + .6 * vel) * .3


def accordion(m, dur, vel, rng):
    env = adsr(secs(dur), .035, .3, .9, .06)
    n = len(env)
    f = np.full(n, hz(m))
    x = np.column_stack([pulse(f * 2 ** (c / 1200), w, p) + .5 * pulse(f * 2 ** ((c + 4) / 1200), w, p + .3)
                         for c, w, p in ((-7, .22, 0), (8, .26, .3))])
    x = eq(eq(eq(x, "hp", 180), "lp", 3600), "peak", 900, 3, 1)
    return fade(x * env[:, None]) * (.4 + .6 * vel) * .22


_FORM = {"ah": ((750, 1, 7), (1180, .55, 8), (2700, .28, 9), (3500, .2, 10)),
         "oh": ((480, 1, 6), (830, .5, 8), (2600, .12, 9), (3300, .08, 10)),
         "oo": ((340, 1, 5), (700, .22, 7), (2400, .05, 9), (3200, .03, 9)),
         "eh": ((560, 1, 7), (1750, .5, 10), (2500, .33, 10), (3500, .18, 10))}


def choir(m, dur, vel, rng, vowel="ah", att=.14, rel=.5, voices=7):
    env = adsr(secs(dur), att, .8, .92, rel)
    n = len(env)
    ex = np.zeros((n, 2))
    for v in range(voices):
        f = _vib(hz(m) * 2 ** (rng.normal(0, 11) / 1200), n, rng.uniform(4.5, 6), .2, .1, rng)
        ex += stereo(saw(f, rng.uniform()), rng.uniform(-.9, .9))
    ex += .12 * np.column_stack([noise(n, rng), noise(n, rng)])
    ex = eq(ex, "lp", 4500)
    sh = 1.0 if m < 60 else 1.12
    out = sum(eq(ex, "bp", f0 * sh, q=q) * g * 2.2 for f0, g, q in _FORM[vowel]) + .10 * eq(ex, "lp", 700)
    return fade(out * env[:, None] / voices ** .6, .02) * (.35 + .65 * vel) * .75


def chant(m, dur, vel, rng, vowel="eh"):
    return choir(m, min(dur, .5), vel, rng, vowel, .025, .16, 8)


# ---------- synths ----------
def pad(m, dur, vel, rng, cutoff=1800, att=.7, rel=1.2, det=11, sweep=.3):
    env = adsr(secs(dur), att, 1, .95, rel)
    n = len(env)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    fr = np.full(n, hz(m))
    for v, c in enumerate((-det, -det * .4, det * .45, det)):
        out += stereo(saw(fr * 2 ** (c / 1200), rng.uniform()), (-1, .5, -.5, 1)[v] * .9)
    fc = cutoff * (1 + sweep * np.sin(TAU * .13 * t + rng.uniform(0, 6)))
    out = np.column_stack([svf(svf(out[:, c], fc, .8), fc * 1.4) for c in (0, 1)])
    return fade(eq(out, "hp", 120) * env[:, None], .02) * (.4 + .6 * vel) * .3


def supersaw(m, dur, vel, rng, cutoff=6000, att=.004, rel=.12, dec=None):
    env = adsr(secs(dur), att, .5, .85, rel)
    n = len(env)
    out = np.zeros((n, 2))
    fr = np.full(n, hz(m))
    for v, c in enumerate((-22, -13, -6, 0, 7, 14, 21)):
        out += stereo(saw(fr * 2 ** (c / 1200), rng.uniform()), (-.9, .7, -.4, 0, .4, -.7, .9)[v])
    fc = cutoff * (.5 + .5 * vel)
    if dec:
        fc = 300 + fc * np.exp(-np.arange(n) / SR / dec)
        out = np.column_stack([svf(out[:, c], fc, 1.1) for c in (0, 1)])
    else:
        out = eq(out, "lp", fc)
    return fade(eq(out, "hp", 170) * env[:, None]) * (.4 + .6 * vel) * .2


def synth_lead(m, dur, vel, rng, frm=None, wave="pulse", cutoff=3800):
    env = adsr(secs(dur), .008, .4, .85, .1)
    n = len(env)
    f = _vib(hz(m), n, 5.8, .25, .2, rng)
    if frm is not None:
        f = f * 2 ** ((frm - m) / 12 * np.exp(-np.arange(n) / SR / .025))
    if wave == "pulse":
        t = np.arange(n) / SR
        x = pulse(f, .36) * .6 + pulse(f * 1.005, .5, .4) * .4
    else:
        x = saw(f) * .55 + saw(f * 1.006, .5) * .45
    x = svf(x, cutoff * (.6 + .4 * vel) * (1 + .8 * np.exp(-np.arange(n) / SR / .12)), 1.1)
    return fade(eq(x, "hp", 200) * env) * (.45 + .55 * vel) * .36


def arp(m, dur, vel, rng, cutoff=2400, dec=.14, res=1.8):
    n = secs(max(dur, .12)) + secs(.12)
    f = np.full(n, hz(m))
    x = .5 * saw(f) + .5 * pulse(f * 1.004, .5)
    e = np.exp(-np.arange(n) / SR / dec)
    x = svf(x, 250 + cutoff * vel * e, res) * np.exp(-np.arange(n) / SR / (dec * 1.5)) * np.minimum(1, np.arange(n) / 60)
    return fade(eq(x, "hp", 150), .03) * (.4 + .6 * vel) * .5


def chip(m, dur, vel, rng, pw=.25):
    env = adsr(secs(dur), .002, .15, .6, .03)
    return fade(eq(pulse(np.full(len(env), hz(m)), pw), "lp", 9000) * env) * (.4 + .6 * vel) * .25


# ---------- mallets, bells, plucks ----------
def _modal_inst(ratios, amps, t60s, noise_amt=.0, body=None):
    def play(m, dur, vel, rng, ring=1.0):
        f = hz(m)
        t = np.array(t60s) * ring * 2 ** (-(m - 60) / 30)
        n = secs(min(max(t) * 1.0, 6))
        a = np.array(amps) * np.array([1 if i == 0 else .35 + .75 * vel for i in range(len(amps))])
        x = modal(f * np.array(ratios), a, t, np.zeros(len(a)), n)
        if noise_amt:
            k = secs(.015)
            x[:k] += eq(noise(k, rng), "lp", 3000) * decay(k, .015) * noise_amt * vel
        x *= np.minimum(1, np.arange(n) / 30)
        return fade(x, .05) * (.3 + .7 * vel) * .45
    return play


marimba = _modal_inst((1, 3.93, 9.6), (1, .28, .07), (1.1, .25, .08), .35)
vibes = _modal_inst((1, 4.0, 10.1), (1, .22, .05), (4.5, 1.2, .25), .08)
glock = _modal_inst((1, 2.76, 5.4, 8.9), (1, .3, .15, .06), (3.2, 1.5, .7, .3), .03)
bell = _modal_inst((.5, 1, 1.19, 1.5, 2, 2.52, 3.01, 4.1), (.35, 1, .5, .3, .6, .25, .2, .12),
                   (7, 6, 4.5, 3.5, 3, 2, 1.5, 1), .03)
glass = _modal_inst((1, 2.32, 4.25, 6.63, 9.38), (1, .4, .22, .1, .05), (4, 2.4, 1.4, .8, .5), .0)
steelpan = _modal_inst((1, 2.0, 3.01, 4.05, 5.3), (1, .6, .28, .14, .06), (1.6, 1.0, .5, .3, .2), .06)
kalimba = _modal_inst((1, 2.0, 5.9, 11.0), (1, .12, .12, .04), (1.8, .9, .25, .1), .15)


def harp(m, dur, vel, rng):
    n = secs(2.6)
    return fade(eq(_string(m, n, rng, 3.5, .3, .35, 1800 + 5000 * vel), "hp", 90) * (.3 + .7 * vel), .2) * .5


def oud(m, dur, vel, rng):
    n = secs(max(dur, .15)) + secs(.35)
    x = _string(m, n, rng, 2.0, .36, .09, 2500 + 5000 * vel) + .8 * _string(m + .07, n, rng, 1.8, .36, .11, 2500 + 4000 * vel)
    x = x + .8 * eq(x, "bp", 190, q=1.8) + .5 * eq(x, "peak", 1100, 6)
    return fade(x * (.3 + .7 * vel), .15) * .33


def pizz(m, dur, vel, rng):
    n = secs(.6)
    x = _string(m, n, rng, .55, .42, .2, 1800 + 2500 * vel)
    return fade(x + .6 * eq(x, "bp", 300, q=1.5), .1) * (.35 + .65 * vel) * .55


# ---------- percussion: fn(vel, rng) ----------
def kick(vel=1, rng=None, f0=48, sweep=210, t=.34, click=.5, dr=2.0):
    n = secs(t + .12)
    f = f0 + sweep * np.exp(-np.arange(n) / SR / .016) + 45 * np.exp(-np.arange(n) / SR / .07)
    x = np.sin(TAU * np.cumsum(f) / SR) * decay(n, t * 1.5)
    k = secs(.008)
    x[:k] += eq(noise(k, rng), "hp", 1800) * decay(k, .007) * click * 1.4
    return fade(eq(drive(x, dr), "peak", 3200, 3, 1), .03) * vel * .95


def kick_acoustic(vel=1, rng=None):
    return eq(eq(kick(vel, rng, 52, 130, .22, .7, 1.5), "peak", 350, -5, 1), "peak", 4000, 4, 1)


def snare(vel=1, rng=None, tune=1.0, tail=.2, crack=1.0):
    n = secs(tail + .15)
    t = np.arange(n) / SR
    fr = tune * (1 + .25 * np.exp(-t / .01))
    body = (np.sin(TAU * np.cumsum(188 * fr) / SR) * decay(n, .16) + .6 * np.sin(TAU * np.cumsum(332 * fr) / SR) * decay(n, .1))
    nz = noise(n, rng)
    wires = eq(eq(nz, "hp", 1500), "peak", 5200, 5, .8) * decay(n, tail * (.6 + .4 * vel), .001)
    wires += .6 * eq(nz, "bp", 2400, q=.9) * decay(n, .07)
    k = secs(.004)
    x = .75 * body + .42 * wires
    x[:k] += eq(noise(k, rng), "hp", 900) * crack
    return fade(drive(x, 1.8), .03) * vel ** 1.2 * .8


def ghost(vel=.3, rng=None):
    return eq(snare(.55, rng, 1.05, .09, .3), "lp", 6500) * vel


def rim(vel=1, rng=None):
    n = secs(.12)
    x = modal(np.array([410., 820, 1720, 2540]), np.array([.5, .6, 1, .5]), np.array([.08, .06, .045, .03]), np.zeros(4), n)
    k = secs(.003)
    x[:k] += noise(k, rng) * .5
    return fade(x) * vel * .5


def clap(vel=1, rng=None):
    n = secs(.35)
    nz = eq(eq(noise(n, rng), "hp", 700), "bp", 1500, q=.7)
    t = np.arange(n) / SR
    e = sum(np.where(t >= d, np.exp(-(t - d) / .006), 0) for d in (0, .011, .022)) + np.where(t > .03, .7 * np.exp(-(t - .03) / .07), 0)
    return fade(drive(nz * e * 2.5, 1.5)) * vel * .6


_HAT = np.array([2050., 3070, 4155, 5430, 6790, 8210, 9370, 11240])


def _metal(n, rng, t60, hp, tone=.5, scale=1.0):
    t = np.arange(n) / SR
    sq = sum(np.sign(np.sin(TAU * f * .41 * scale * t + i)) for i, f in enumerate(_HAT)) / 8
    x = tone * sq + (1 - tone) * noise(n, rng)
    return eq(eq(eq(x, "hp", hp), "hp", hp * .8), "lp", 14500) * decay(n, t60)


def hat(vel=1, rng=None, t60=.07):
    return fade(_metal(secs(t60 + .03), rng, t60 * (.6 + .6 * vel), 7200)) * vel * .55


def hat_open(vel=1, rng=None):
    return fade(_metal(secs(.45), rng, .5, 6500, .45), .05) * vel * .5


def ride(vel=1, rng=None, bell_amt=.3):
    n = secs(1.4)
    r = np.random.default_rng(3)
    f = np.sort(r.uniform(2600, 13500, 90))
    x = modal(f, r.uniform(.3, 1, 90) / 16, r.uniform(.25, 1.1, 90), r.uniform(0, 6, 90), n)
    x += bell_amt * modal(np.array([1130., 1710, 2660]), np.array([.3, .25, .2]), np.array([.9, .8, .7]), np.zeros(3), n)
    k = secs(.01)
    x[:k] += eq(noise(k, rng), "hp", 5000) * decay(k, .01) * .8
    x += .35 * eq(noise(n, rng), "hp", 6500) * decay(n, .4)
    return fade(eq(x, "hp", 900), .2) * vel * .3


def crash(vel=1, rng=None, t60=2.4):
    n = secs(t60)
    r = np.random.default_rng(11)
    f = np.sort(r.uniform(900, 13000, 60))
    x = modal(f, r.uniform(.3, 1, 60) / 16, r.uniform(min(.5, t60 * .4), t60, 60) * (4000 / f) ** .4, r.uniform(0, 6, 60), n)
    L = eq(noise(n, rng), "hp", 3800) * decay(n, t60 * .55, .002)
    R = eq(noise(n, rng), "hp", 3800) * decay(n, t60 * .55, .002)
    return fade(np.column_stack([x + .55 * L, x + .55 * R]), .3) * vel * .38


def china(vel=1, rng=None):
    n = secs(.9)
    return fade(drive(_metal(n, rng, .8, 1800, .7, .55), 2), .1) * vel * .35


def tom(vel=1, rng=None, f=110):
    n = secs(.5)
    fr = f * (1 + .55 * np.exp(-np.arange(n) / SR / .03))
    x = np.sin(TAU * np.cumsum(fr) / SR) * decay(n, .55) + .2 * np.sin(TAU * np.cumsum(fr * 1.58) / SR) * decay(n, .2)
    k = secs(.012)
    x[:k] += noise(k, rng) * .5 * np.linspace(1, 0, k)
    return fade(drive(x, 1.5), .05) * vel * .75


def taiko(vel=1, rng=None, f=62):
    n = secs(1.1)
    fr = f * (1 + .5 * np.exp(-np.arange(n) / SR / .025))
    x = np.sin(TAU * np.cumsum(fr) / SR) * decay(n, 1.1) + .35 * np.sin(TAU * np.cumsum(fr * 1.52) / SR) * decay(n, .5)
    x += .2 * np.sin(TAU * np.cumsum(fr * 2.3) / SR) * decay(n, .25)
    x += .7 * eq(noise(n, rng), "bp", 420, q=.7) * decay(n, .09)
    return fade(drive(x, 1.9), .1) * vel * .85


def shaker(vel=1, rng=None):
    n = secs(.09)
    return fade(eq(eq(noise(n, rng), "hp", 5500), "lp", 12000) * np.hanning(n)) * vel * .4


def tamb(vel=1, rng=None):
    n = secs(.22)
    x = modal(np.array([5200., 6350, 7900, 9800]), np.ones(4) * .15, np.array([.2, .16, .14, .1]), np.arange(4.), n)
    return fade(x + .5 * eq(noise(n, rng), "hp", 7000) * decay(n, .13)) * vel * .4


def conga(vel=1, rng=None, f=210, slap=False):
    n = secs(.35)
    fr = f * (1 + .12 * np.exp(-np.arange(n) / SR / .01))
    x = np.sin(TAU * np.cumsum(fr) / SR) * decay(n, .1 if slap else .32) + .3 * np.sin(TAU * np.cumsum(fr * 1.9) / SR) * decay(n, .09)
    k = secs(.02)
    x[:k] += eq(noise(k, rng), "bp", 2600 if slap else 1000, q=.8) * decay(k, .02) * (1.6 if slap else .6)
    return fade(x) * vel * .5


def doum(vel=1, rng=None):
    return eq(conga(vel, rng, 92), "low", 120, 4) * 1.2


def tek(vel=1, rng=None):
    n = secs(.12)
    x = modal(np.array([640., 1180, 1900, 3100]), np.array([.5, .7, .6, .4]), np.array([.07, .09, .06, .04]), np.zeros(4), n)
    k = secs(.006)
    x[:k] += noise(k, rng) * .7
    return fade(x) * vel * .4


def stick(vel=1, rng=None):
    n = secs(.05)
    return fade(modal(np.array([1900., 3300]), np.array([1., .5]), np.array([.03, .02]), np.zeros(2), n)) * vel * .4


def triangle(vel=1, rng=None):
    n = secs(1.6)
    return fade(modal(np.array([3980., 6200, 8890, 11300]), np.array([.5, .6, .4, .2]), np.array([1.8, 1.4, 1, .7]), np.zeros(4), n), .2) * vel * .15


def riser(vel=1, rng=None, t=2.0):
    n = secs(t)
    fc = 300 * 40 ** (np.arange(n) / n)
    L = svf(noise(n, rng), fc, 1.6, "bp")
    R = svf(noise(n, rng), fc, 1.6, "bp")
    return fade(np.column_stack([L, R]) * ((np.arange(n) / n) ** 2)[:, None], .01) * vel * .6


def rev_crash(vel=1, rng=None, t=1.6):
    return fade(crash(vel, rng, t)[::-1], .005)


def boom(vel=1, rng=None):
    n = secs(2.5)
    f = 34 + 60 * np.exp(-np.arange(n) / SR / .09)
    x = drive(np.sin(TAU * np.cumsum(f) / SR) * decay(n, 2.6), 2.2)
    x += .5 * eq(noise(n, rng), "lp", 300) * decay(n, .7)
    return fade(x, .3) * vel * .8


# ---------- places: long ambient textures, played as notes ----------
def _wave(m, dur, vel, rng):
    """One slow swell of sea."""
    n = secs(dur)
    t = np.linspace(0, 1, n)
    e = np.sin(np.pi * t) ** 1.5
    fc = 300 + 2600 * np.exp(-((t - .5) / .18) ** 2)
    return np.column_stack([svf(noise(n, rng), fc * (1 + .1 * c), .6) for c in (-1, 1)]) * e[:, None] * .4


def _wind(m, dur, vel, rng):
    n = secs(dur)
    t = np.arange(n) / SR
    fc = 420 + 180 * np.sin(TAU * t / dur) + 90 * np.sin(TAU * 3 * t / dur + 1)
    e = np.sin(np.pi * np.linspace(0, 1, n)) ** .7
    return np.column_stack([svf(noise(n, rng), fc * (1 + .15 * c), 4, "bp") for c in (-1, 1)]) * e[:, None]


def _hum(m, dur, vel, rng):
    n = secs(dur)
    t = np.arange(n) / SR
    x = sum(np.sin(TAU * hz(m) * k * t) * a for k, a in ((1, .6), (2, 1), (3, .4), (4, .5), (6, .2)))
    return fade(x * (1 + .12 * np.sin(TAU * .5 * t)), .3, .3) * .2


def _sonar(m, dur, vel, rng):
    n = secs(2.5)
    return fade(np.sin(TAU * hz(m) * np.arange(n) / SR) * decay(n, 1.6, .006), .2) * .4


def anvil(vel=1, rng=None):
    n = secs(.9)
    x = modal(np.array([520., 1410, 2230, 3320, 4710, 6400]), np.array([.3, .6, .8, .6, .4, .25]), np.array([.5, .9, .8, .6, .4, .3]), np.zeros(6), n)
    k = secs(.005)
    x[:k] += noise(k, rng)
    return fade(x, .1) * vel * .25
