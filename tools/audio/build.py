#!/usr/bin/env python3
"""Render the whole soundtrack and/or sound effects.
  build.py music [name ...]   build.py sfx [name ...]   build.py all
"""
import importlib, json, os, sys, time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
import soundfile as sf

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
OUT = HERE.parent.parent / "assets" / "audio"


def write_ogg(path, x, sr, q=.5):
    path.parent.mkdir(parents=True, exist_ok=True)
    with sf.SoundFile(str(path), "w", sr, x.shape[1] if x.ndim == 2 else 1, format="OGG", subtype="VORBIS", compression_level=1 - q) as f:
        for i in range(0, len(x), 65536):  # libsndfile overflows on very large vorbis writes
            f.write(x[i:i + 65536])


def one(name):
    from tracks import SONGS
    t = time.time()
    song = SONGS[name]()
    out = []
    for suffix, only in (getattr(song, "layers", None) or {"": None}).items():
        song.lufs -= 4 if suffix == "_calm" else 0
        x, off = song.render(only)
        path = OUT / "bgm" / f"{name}{suffix}.ogg"
        write_ogg(path, x, 44100)
        out.append((name + suffix, dict(file=f"bgm/{name}{suffix}.ogg", title=song.title, bpm=song.bpm, beats_per_bar=song.bpb,
                                        loop=song.loop, loop_offset=round(off, 6), length=round(len(x) / 44100, 3))))
    print(f"{name}: {len(x)/44100:.1f}s, rendered in {time.time()-t:.0f}s", flush=True)
    return out


def main():
    what, names = (sys.argv[1] if len(sys.argv) > 1 else "all"), sys.argv[2:]
    man = OUT / "manifest.json"
    data = json.loads(man.read_text()) if man.exists() else {"music": {}, "sfx": {}}
    if what in ("music", "all"):
        from tracks import SONGS
        with ProcessPoolExecutor(min(4, os.cpu_count())) as ex:
            for r in ex.map(one, names or list(SONGS)):
                data["music"].update(dict(r))
    if what in ("sfx", "all"):
        import sfx
        data["sfx"] = {**(data["sfx"] if names else {}), **sfx.build(OUT / "sfx", names, write_ogg)}
    data = {k: dict(sorted(v.items())) for k, v in data.items()}
    man.parent.mkdir(parents=True, exist_ok=True)
    man.write_text(json.dumps(data, indent=1) + "\n")


if __name__ == "__main__":
    main()
