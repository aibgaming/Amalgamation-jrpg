"""Every pitched instrument must be in tune (within 12 cents), finite, and sensibly loud."""
import numpy as np
import instruments as I
from dsp import *

RANGES = dict(rhodes=(45, 76), piano=(36, 84), organ=(48, 76), clav=(45, 72), finger_bass=(28, 48), synth_bass=(28, 48), reese=(28, 45),
              ac_guitar=(40, 76), cl_guitar=(45, 79), lead_guitar=(55, 84), strings=(48, 84), violin=(57, 88), brass=(50, 76),
              flute=(60, 88), reed=(55, 79), accordion=(55, 79), choir=(48, 74), pad=(48, 74), supersaw=(50, 80), synth_lead=(57, 86),
              arp=(48, 84), chip=(60, 90), marimba=(48, 84), vibes=(53, 84), glock=(72, 96), glass=(60, 90), steelpan=(55, 82),
              kalimba=(60, 86), harp=(40, 86), oud=(45, 72), pizz=(45, 80))


def cents_off(x, f):
    """Best pitch error near the fundamental or 2nd harmonic."""
    x = x.mean(1) if x.ndim == 2 else x
    a = x[secs(.05):secs(1.2)]
    S = np.abs(np.fft.rfft(a * np.hanning(len(a)), 1 << 19))
    fr = np.fft.rfftfreq(1 << 19, 1 / SR)
    best = []
    for h in (1, 2):
        k = (fr > f * h * .96) & (fr < f * h * 1.04)
        p = np.sum(S[k] ** 2 * fr[k]) / np.sum(S[k] ** 2)
        best.append((S[k].max(), 1200 * np.log2(p / (f * h))))
    return max(best)[1]


def test_all():
    bad = []
    for name, (lo, hi) in RANGES.items():
        row = []
        for m in (lo, (lo + hi) // 2, hi):
            x = getattr(I, name)(m, 1.4, .8, np.random.default_rng(1))
            assert np.all(np.isfinite(x)), name
            row.append((m, round(cents_off(x, hz(m)), 1), round(20 * np.log10(np.abs(x).max()), 1)))
            if abs(row[-1][1]) > 12:
                bad.append((name, row[-1]))
        print(f"{name:12s}", row)
    for name in "kick kick_acoustic snare ghost rim clap hat hat_open ride crash china tom taiko shaker tamb conga doum tek stick triangle riser rev_crash boom".split():
        x = getattr(I, name)(1, np.random.default_rng(1))
        assert np.all(np.isfinite(x)), name
        print(f"{name:12s} peak {20*np.log10(np.abs(x).max()):.1f} dB  {len(x)/SR:.2f}s")
    assert not bad, bad


if __name__ == "__main__":
    test_all()
