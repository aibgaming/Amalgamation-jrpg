"""Stem levels for one song: python3 stems.py battle"""
import sys
from tracks import SONGS
from dsp import *
import pyloudnorm
s = SONGS[sys.argv[1]]()
s.render()
m = pyloudnorm.Meter(SR)
ref = m.integrated_loudness(sum(b for _, b in s.stems))
for tr, b in s.stems:
    print(f"{tr.inst:14s} {m.integrated_loudness(b)-ref:6.1f} LU rel. mix  notes {len(tr.ev)}")
if getattr(s, "melody", None):
    for x in s.lint(s.melody[0], *s.melody[1]): print("clash", x)
