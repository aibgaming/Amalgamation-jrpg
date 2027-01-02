"""One line per sound effect: length, peak, brightness, and when its hit lands."""
import json
from pathlib import Path
import numpy as np, soundfile as sf
root = Path(__file__).resolve().parent.parent.parent / "assets/audio"
m = json.loads((root / "manifest.json").read_text())["sfx"]
print(len(m), "sounds,", sum(len(v["files"]) for v in m.values()), "files")
for n, v in m.items():
    x, sr = sf.read(root / v["files"][0])
    S, f = np.abs(np.fft.rfft(x.mean(1))) ** 2, np.fft.rfftfreq(len(x), 1 / sr)
    w = int(.01 * sr)
    env = np.convolve((x ** 2).mean(1), np.ones(w) / w, "same")
    print(f"{n:22s}{v['length']:6.2f}s  peak {20 * np.log10(np.abs(x).max()):6.1f} dB  centre {(S * f).sum() / S.sum():6.0f} Hz  hit at {env.argmax() / sr:.2f}s")
