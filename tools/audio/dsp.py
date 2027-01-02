"""Signal-processing building blocks. Everything in the game's soundtrack is made from these."""
import numpy as np
from numba import njit
from scipy.signal import fftconvolve, lfilter

SR = 44100
TAU = 2 * np.pi


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def secs(t):
    return max(1, int(round(t * SR)))


def db(x):
    return 10 ** (x / 20)


# ---------- oscillators ----------
@njit(cache=True, fastmath=True)
def _blep(t, dt):
    if t < dt:
        t /= dt
        return t + t - t * t - 1.0
    if t > 1.0 - dt:
        t = (t - 1.0) / dt
        return t * t + t + t + 1.0
    return 0.0


@njit(cache=True, fastmath=True)
def saw(f, phase=0.0):
    """Band-limited saw; f is a per-sample frequency array."""
    out = np.empty(len(f))
    p = phase
    for i in range(len(f)):
        dt = f[i] / 44100.0
        out[i] = 2 * p - 1 - _blep(p, dt)
        p += dt
        if p >= 1:
            p -= 1
    return out


@njit(cache=True, fastmath=True)
def pulse(f, pw, phase=0.0):
    out = np.empty(len(f))
    p = phase
    for i in range(len(f)):
        dt = f[i] / 44100.0
        v = 1.0 if p < pw else -1.0
        q = p - pw
        if q < 0:
            q += 1
        out[i] = v + _blep(p, dt) - _blep(q, dt) - (2 * pw - 1)
        p += dt
        if p >= 1:
            p -= 1
    return out


def sine(f, phase=0.0):
    return np.sin(TAU * (np.cumsum(f) - f[0]) / SR + phase)


def noise(n, rng):
    return rng.uniform(-1, 1, n)


@njit(cache=True, fastmath=True)
def modal(freqs, amps, t60s, phases, n):
    """Bank of exponentially decaying sines: bells, bars, drum heads, pianos."""
    out = np.zeros(n)
    for k in range(len(freqs)):
        if freqs[k] >= 20000 or freqs[k] <= 0:
            continue
        w = 2 * np.pi * freqs[k] / 44100.0
        r = 10 ** (-3.0 / (t60s[k] * 44100.0))
        a1 = 2 * r * np.cos(w)
        a2 = -r * r
        y1 = amps[k] * np.sin(phases[k] - w) / r
        y2 = amps[k] * np.sin(phases[k] - 2 * w) / (r * r)
        for i in range(n):
            y = a1 * y1 + a2 * y2
            out[i] += y
            y2 = y1
            y1 = y
    return out


@njit(cache=True, fastmath=True)
def pluck(exc, f, t60, damp, n):
    """Karplus-Strong string. damp 0..0.5 darkens the loop."""
    rho = min(0.99999, 10 ** (-3.0 / (f * t60)))
    total = 44100.0 / f - damp
    N = int(total - 0.2)
    frac = total - N
    c = (1 - frac) / (1 + frac)
    buf = np.zeros(N)
    out = np.empty(n)
    idx = 0
    last = 0.0
    apx = 0.0
    apy = 0.0
    m = len(exc)
    for i in range(n):
        d = buf[idx]
        lp = rho * ((1 - damp) * d + damp * last)
        last = d
        ap = c * lp + apx - c * apy
        apx = lp
        apy = ap
        v = ap + (exc[i] if i < m else 0.0)
        buf[idx] = v
        out[i] = v
        idx += 1
        if idx == N:
            idx = 0
    return out


# ---------- envelopes ----------
def adsr(n, a, d, s, r, curve=4.0):
    """n = held samples; returns n + release samples. Times in seconds."""
    a_, d_, r_ = secs(a), secs(d), secs(r)
    at = np.arange(n)
    env = np.where(at < a_, at / a_, s + (1 - s) * np.exp(-curve * np.maximum(at - a_, 0) / d_))
    rel = np.exp(-5 * np.arange(r_) / r_) * np.linspace(1, 0, r_)
    return np.concatenate([env, env[-1] * rel])


def decay(n, t60, attack=0.0005):
    t = np.arange(n) / SR
    return 10 ** (-3 * t / t60) * np.minimum(1, t / attack)


def fade(x, out=0.005, inn=0.0):
    x = x.copy()
    k = min(len(x), secs(out))
    w = np.linspace(1, 0, k)
    x[-k:] *= w if x.ndim == 1 else w[:, None]
    if inn:
        k = min(len(x), secs(inn))
        w = np.linspace(0, 1, k)
        x[:k] *= w if x.ndim == 1 else w[:, None]
    return x


def pts(points, n):
    """Breakpoint curve: [(seconds, value), ...]"""
    t = np.arange(n) / SR
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def expo(a, b, t, n):
    """Exponential glide from a to b with time constant t."""
    return b + (a - b) * np.exp(-np.arange(n) / SR / t)


# ---------- filters ----------
@njit(cache=True, fastmath=True)
def _svf(x, fc, q, mode):
    out = np.empty(len(x))
    i1 = 0.0
    i2 = 0.0
    k = 1.0 / q
    for i in range(len(x)):
        g = np.tan(np.pi * min(max(fc[i], 20.0), 19500.0) / 44100.0)
        a1 = 1 / (1 + g * (g + k))
        a2 = g * a1
        a3 = g * a2
        v3 = x[i] - i2
        v1 = a1 * i1 + a2 * v3
        v2 = i2 + a2 * i1 + a3 * v3
        i1 = 2 * v1 - i1
        i2 = 2 * v2 - i2
        if mode == 0:
            out[i] = v2
        elif mode == 1:
            out[i] = k * v1
        else:
            out[i] = x[i] - k * v1 - v2
    return out


def svf(x, fc, q=0.707, mode="lp"):
    fc = np.full(len(x), float(fc)) if np.isscalar(fc) else np.asarray(fc, float)
    return _svf(np.ascontiguousarray(x, dtype=float), fc, q, {"lp": 0, "bp": 1, "hp": 2}[mode])


def eq(x, kind, f, gain=0.0, q=0.707):
    """RBJ biquad on mono or stereo: lp hp bp peak low high."""
    f = min(f, 20000)
    w = TAU * f / SR
    A = 10 ** (gain / 40)
    c, s = np.cos(w), np.sin(w)
    al = s / (2 * q)
    if kind == "lp":
        b, a = [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al]
    elif kind == "hp":
        b, a = [(1 + c) / 2, -1 - c, (1 + c) / 2], [1 + al, -2 * c, 1 - al]
    elif kind == "bp":
        b, a = [al, 0, -al], [1 + al, -2 * c, 1 - al]
    elif kind == "peak":
        b, a = [1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A]
    else:
        r = 2 * np.sqrt(A) * al
        sg = 1 if kind == "low" else -1
        b = [A * ((A + 1) - sg * (A - 1) * c + r), sg * 2 * A * ((A - 1) - sg * (A + 1) * c),
             A * ((A + 1) - sg * (A - 1) * c - r)]
        a = [(A + 1) + sg * (A - 1) * c + r, -sg * 2 * ((A - 1) + sg * (A + 1) * c),
             (A + 1) + sg * (A - 1) * c - r]
    return lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)


# ---------- effects ----------
def stereo(x, pan=0.0):
    """Constant-power pan; stereo input is balanced."""
    l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    if x.ndim == 1:
        return np.column_stack([x * l, x * r])
    return x * np.array([l, r]) * np.sqrt(2)


@njit(cache=True, fastmath=True)
def _moddelay(x, d, fb):
    n = len(x)
    M = 8192
    buf = np.zeros(M)
    out = np.empty(n)
    for i in range(n):
        p = i - d[i]
        j = int(np.floor(p))
        f = p - j
        v = buf[j % M] * (1 - f) + buf[(j + 1) % M] * f if j >= 0 else 0.0
        out[i] = v
        buf[i % M] = x[i] + fb * v
    return out


def chorus(x, rate=0.6, depth=0.003, base=0.012, mix=0.5, fb=0.0):
    if x.ndim == 1:
        x = np.column_stack([x, x])
    t = np.arange(len(x)) / SR
    out = np.empty_like(x)
    for ch in (0, 1):
        d = (base + depth * np.sin(TAU * rate * t + ch * np.pi / 2)) * SR
        out[:, ch] = x[:, ch] * (1 - mix * .5) + mix * _moddelay(np.ascontiguousarray(x[:, ch]), d, fb)
    return out


def delay(x, time, fb=0.35, tone=3500, pingpong=True, reps=7):
    out = np.zeros_like(x)
    d = secs(time)
    w = x.copy()
    g = 1.0
    for k in range(1, reps + 1):
        if k * d >= len(x):
            break
        w = eq(eq(w, "lp", tone), "hp", 180)
        src = w[:, ::-1] if pingpong and k % 2 else w
        out[k * d:] += src[:len(x) - k * d] * g
        g *= fb
    return out


_ir = {}


def reverb(x, rt=1.8, pre=0.018, tone=5000, size=1.0, low=180):
    """Convolution with a synthetic room: band-wise decaying noise plus early reflections."""
    key = (rt, pre, tone, size)
    if key not in _ir:
        rng = np.random.default_rng(7)
        n = secs(rt * 1.25)
        t = np.arange(n) / SR
        ir = np.zeros((n, 2))
        edges = [120, 400, 1200, 3500, 9000]
        for k, fc in enumerate(edges):
            band = rng.normal(size=(n, 2))
            band = eq(eq(band, "hp", fc / 1.8), "lp", min(fc * 1.8, 16000))
            dec = rt * [1.1, 1.0, .9, .65, .4][k]
            g = 1.0 if fc < tone else tone / fc
            ir += band * (10 ** (-3 * t / dec))[:, None] * g / np.sqrt(np.mean(band ** 2))
        build = 1 - np.exp(-t / (0.012 * size))
        ir *= build[:, None]
        ir /= np.sqrt(np.sum(ir ** 2) / 2)
        for _ in range(14):
            p = int(rng.uniform(.004, .06) * size * SR)
            if p < n:
                ir[p, rng.integers(2)] += rng.choice([-1, 1]) * .22 * np.exp(-p / SR / .04)
        ir = np.vstack([np.zeros((secs(pre), 2)), ir])
        _ir[key] = ir
    x = eq(x, "hp", low)
    return np.column_stack([fftconvolve(x[:, c], _ir[key][:, c])[:len(x)] for c in (0, 1)])


@njit(cache=True, fastmath=True)
def _comp_gain(level, thr, ratio, att, rel):
    g = np.empty(len(level))
    e = 0.0
    for i in range(len(level)):
        over = max(0.0, level[i] - thr) * (1 - 1 / ratio)
        e = over + (e - over) * (att if over > e else rel)
        g[i] = e
    return g


def compress(x, thr=-18, ratio=3, att=0.01, rel=0.12, makeup=0.0, key=None):
    k = x if key is None else key
    lv = np.abs(k) if k.ndim == 1 else np.max(np.abs(k), axis=1)
    lv = 20 * np.log10(lv + 1e-7)
    g = db(makeup - _comp_gain(lv, thr, ratio, np.exp(-1 / (att * SR)), np.exp(-1 / (rel * SR))))
    return x * (g if x.ndim == 1 else g[:, None])


def drive(x, amount, bias=0.0):
    return (np.tanh(x * amount + bias) - np.tanh(bias)) / np.tanh(amount)


def oversampled_drive(x, amount, bias=0.0):
    from scipy.signal import resample_poly
    return resample_poly(drive(resample_poly(x, 4, 1, axis=0), amount, bias), 1, 4, axis=0)[:len(x)]


def limit(x, ceiling=-1.0, look=0.004, rel=0.08):
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    c = db(ceiling)
    pk = np.max(np.abs(x), axis=1) if x.ndim == 2 else np.abs(x)
    need = np.minimum(1, c / np.maximum(pk, 1e-9))
    w = secs(look)
    held = minimum_filter1d(need, 2 * w + 1)
    g = _release(held, np.exp(-1 / (rel * SR)))
    g = np.minimum(uniform_filter1d(g, w), 1)
    y = x * (g[:, None] if x.ndim == 2 else g)
    return np.clip(y, -c, c)


@njit(cache=True)
def _release(g, r):
    out = np.empty(len(g))
    e = 1.0
    for i in range(len(g)):
        e = g[i] if g[i] < e else 1 - (1 - e) * r
        if e > g[i]:
            e = g[i]
        out[i] = e
    return out


def norm(x, peak=1.0):
    return x * (peak / (np.max(np.abs(x)) + 1e-12))
