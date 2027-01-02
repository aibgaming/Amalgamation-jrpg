"""Loudness of each four-bar section, to spot holes and blasts."""
import json
from pathlib import Path
import numpy as np, soundfile as sf
from dsp import eq
root = Path(__file__).resolve().parent.parent.parent / "assets/audio"
for n, m in json.loads((root / "manifest.json").read_text())["music"].items():
    x, sr = sf.read(root / m["file"])
    y = eq(eq(x, "hp", 90), "high", 1800, 4)
    k = int(sr * 60 / m["bpm"] * m["beats_per_bar"] * 4)
    print(f"{n:18s}", " ".join(f"{10 * np.log10((y[i:i + k] ** 2).mean() + 1e-9):4.0f}" for i in range(0, len(y) - k // 2, k)))
