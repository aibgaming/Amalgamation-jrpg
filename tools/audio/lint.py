"""Score checks that need no rendering: clashing long notes and overruns. Flagged notes are not all mistakes:
flat ninths over dominants and Phrygian tunes are meant to rub."""
from tracks import SONGS

for n, f in SONGS.items():
    s = f()
    over = [(t.inst, e[0]) for t in s.tracks for e in t.ev if e[0] >= s.intro + s.L]
    print(f"{n:18s} {(s.intro + s.L) * 60 / s.bpm:4.0f}s  notes {sum(len(t.ev) for t in s.tracks):5d}  overrun {over[:2]}")
    for x in s.lint(s.melody[0], *s.melody[1]):
        print(f"    bar {(x[1] - s.intro) / s.bpb:.2f}  midi {x[2]}  over {x[3]}")
