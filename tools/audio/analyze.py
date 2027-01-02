"""Objective mix report, since nobody here has ears: balance per band, loudness, stem levels, loop seam."""
import json, sys
from pathlib import Path
import numpy as np, soundfile as sf, pyloudnorm
sys.path.insert(0, str(Path(__file__).parent))
from dsp import SR
BANDS = [(20, 60), (60, 120), (120, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 16000)]


def bands(x):
    m = x.mean(1)
    S = np.zeros(4097)
    for i in range(0, len(m) - 8192, 8192):
        S += np.abs(np.fft.rfft(m[i:i + 8192] * np.hanning(8192))) ** 2
    f = np.fft.rfftfreq(8192, 1 / SR)
    e = np.array([S[(f >= a) & (f < b)].sum() for a, b in BANDS])
    return 10 * np.log10(e / e.sum() + 1e-9)


def report(name, x):
    l = pyloudnorm.Meter(SR).integrated_loudness(x)
    c = np.corrcoef(x[:, 0], x[:, 1])[0, 1]
    crest = 20 * np.log10(np.abs(x).max() / np.sqrt((x ** 2).mean()))
    print(f"{name:20s} {l:6.1f} LUFS crest {crest:4.1f} corr {c:5.2f} | " + " ".join(f"{b:5.0f}" for b in bands(x)))


if __name__ == "__main__":
    root = Path(__file__).resolve().parent.parent.parent / "assets/audio"
    man = json.loads((root / "manifest.json").read_text())["music"]
    print(" " * 52 + "| " + " ".join(f"{a:5d}" for a, _ in BANDS))
    for n in sys.argv[1:] or man:
        x, sr = sf.read(root / man[n]["file"])
        report(n, x)
        if man[n]["loop"]:
            o = int(man[n]["loop_offset"] * sr)
            step = np.abs(x[-1] - x[o]).max()
            usual = np.percentile(np.abs(np.diff(x[:sr * 20], axis=0)), 99.5)
            print(f"{'':20s} loop seam step {step:.4f} (typical big step {usual:.4f}) {'OK' if step < usual * 3 else 'CHECK'}")
