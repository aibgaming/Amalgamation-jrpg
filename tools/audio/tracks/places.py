"""Title, menus, world map, the cities and their dungeons, story scenes."""
from .common import *


def title():
    """Two Worlds, One Night: the motif at its plainest. Piano, strings, rain-slow."""
    s = Song("title", 84, intro=4, beats=32 * 4, title="Two Worlds, One Night", air=4, rev=dict(rt=2.8), lufs=-17, tail=5)
    pno = s.track("piano", 0, rev=.3, dly=.08, opts=dict(soft=True)); ep = s.track("rhodes", -7, pan=-.2, rev=.25, fx=phaser_wide)
    st = s.track("strings", -7, rev=.4, opts=dict(att=.3, rel=.8)); vio = s.track("violin", -1, rev=.35, dly=.1, mono=True)
    bass = s.track("finger_bass", -5); d = s.drums(-5, rev=.15); pd = s.track("pad", -11, rev=.3, opts=dict(cutoff=1300)); gl = s.track("glass", -9, pan=.35, rev=.5, dly=.2)
    A = "Dm9:4 Bbmaj9:4 Fmaj9:4 C6:4 | Gm9:4 Dm9:4 Bbmaj9:4 A7sus4:2 A7:2 "
    B = "Bbmaj9:4 C6:4 Am7:4 Dm9:4 | Gm9:4 C9:4 Fmaj9:4 A7b9:4 "
    P = {}; at = 16
    for k, p in (("A1", A), ("A2", A), ("B", B), ("A3", A)):
        P[k] = Prog(p, at); at = P[k].end
    allp = Prog("Dm9:8 Bbmaj9:8", 0)
    pd.hold(allp, 60, 4, .5); gl.seq(0, "D5:1 E5:1 F5:1 A5:5 | G5:1 F5:1 C5:1 D5:5", .6)
    a = ("D5:1 E5:.5 F5:.5 A5:2! | G5:1 F5:.5 C5:.5 D5:2 | C5:1 F5:.5 G5:.5 A5:1.5 C6:.5 | G5:3 E5:1 | Bb5:1.5! A5:.5 G5:1 F5:1 | A5:2 F5:1 E5:1 | D5:1.5 F5:.5 A5:1 C6:1 | A5:2 G5:1 E5:1")
    for k in P:
        pno.arpeggio(P[k], [0, 1, 2, 3, 4, 3, 2, 1], .5, 55, 4, .42, 1.8); pd.hold(P[k], 62, 4, .45)
    pno.seq(P["A1"][0][0], a, .65, gate=1.3); pno.seq(P["A3"][0][0], a, .6, gate=1.3)
    vio.seq(P["A2"][0][0], a, .65); vio.seq(P["A3"][0][0], a, .6, tr=-12)
    vio.seq(P["B"][0][0], "D5:1.5 F5:.5 A5:1.5! F5:.5 | G5:1.5 E5:.5 G5:1 C6:1 | A5:1.5! G5:.5 E5:1 C5:1 | D5:.5 E5:.5 F5:.5 A5:2.5! | Bb5:1.5! A5:.5 G5:1 F5:1 | E5:1.5 G5:.5 A5:1 Bb5:1 | C6:2! A5:1 G5:1 | Bb5:1 G5:1 E5:1 C#5:1", .75)
    for k in ("A2", "B", "A3"):
        st.hold(P[k], 62, 4, .55); ep.comp(P[k], [(0, 1.4, 1), (1.5, 2.3, .7)], 64, 4, .5)
        bassline(bass, P[k], [(0, "R", 1.4, 1), (1.5, "5", .45, .7), (2, "8", 1.4, .8), (3.5, "a", .45, .7)])
        kit(d, P[k][0][0], 8, "X.....x...x.....", "", "o.o.o.o.o.o.o.o.", ""); d.grid(P[k][0][0], "....x.......x...", "rim", .25, 8)
    crash(d, P["B"][0][0], v="o")
    s.melody = (sum((list(p) for p in P.values()), []), [vio])
    return s


def menu():
    """Coat Pockets: pause-menu lounge, light enough to read under."""
    s = Song("menu", 96, intro=0, beats=32 * 4, swing=.2, title="Coat Pockets", air=3.5, rev=dict(rt=1.3), lufs=-18)
    ep = s.track("rhodes", -3, pan=-.1, rev=.15, fx=phaser_wide); bass = s.track("finger_bass", -3, jitter=5); d = s.drums(-3, rev=.08)
    gt = s.track("cl_guitar", -3, pan=.3, rev=.15, dly=.12); vb = s.track("vibes", -2, pan=-.3, rev=.25, dly=.1); pd = s.track("pad", -14, rev=.2, opts=dict(cutoff=1000))
    A = Prog("Fm9:4 Bb13:4 Ebmaj9:4 Abmaj9:4 | Dm7b5:4 G7#9:4 Cm9:4 C7#9:4 | Fm9:4 Bb13:4 Gm7:4 Cm9:4 | Abmaj9:4 G7#9:4 Cm9:8", 0)
    B = Prog("Abmaj9:4 Bb13:4 Gm7:4 Cm9:4 | Fm9:4 Bb13:4 Ebmaj9:8 | Abmaj9:4 Bb13:4 G7#9:4 Cm9:4 | Fm9:4 G7#9:4 Cm9:4 C7#9:4", 64)
    for p in (A, B):
        ep.comp(p, [(0, .9, 1), (1.75, .25, .6), (2.5, 1.2, .8)], 61, 4, .55)
        bassline(bass, p, [(0, "R", 1.2, 1), (1.5, "5", .4, .7), (2, "8", .7, .8), (2.75, "7", .2, .5), (3, "5", .45, .75), (3.5, "a", .4, .7)])
    kit(d, 0, 32, "x.....x..x......", "", "x.oox.oox.oox.oo", ".......g.g.....g"); d.grid(0, "....x.......x...", "rim", .25, 32); d.grid(64, "..o...o...o...o.", "shaker", .25, 16)
    gt.seq(16, "r:.5 F4:.5 Ab4:.5 C5:.5 D5:1 C5:.5 Ab4:.5 | B4:.75 D5:.75 F5:.5 Bb4:1 G4:1 | C5:.5 Eb5:.5 D5:.5 G4:1.5 r:1 | r:1 E5:.5 Eb5:.5 C5:.5 Bb4:.5 G4:1", .6)
    vb.seq(32, "r:1 C5:.5 Eb5:.5 G5:1.5 F5:.5 | D5:1 F5:.5 G5:.5 C5:2 | r:1 Bb4:.5 D5:.5 F5:1 G5:1 | Eb5:1.5 D5:.5 Bb4:1 r:1 | C5:.5 Eb5:.5 G5:1 Bb5:1 G5:1 | F5:.5 D5:.5 B4:1 Bb4:1 G4:1 | C5:3 r:1 | r:4", .6)
    gt.seq(64, "r:.5 C5:.5 Eb5:.5 G5:.5 Bb5:1.5 G5:.5 | F5:.5 G5:.5 D5:1 C5:1 r:1 | r:.5 Bb4:.5 D5:.5 F5:.5 G5:1 D5:1 | Eb5:.5 D5:.5 C5:.5 G4:1.5 r:1 | r:1 Ab4:.5 C5:.5 Eb5:1 G5:1 | F5:.75 D5:.75 C5:.5 G4:2 | G4:.5 Bb4:.5 D5:.5 F5:2.5 | r:4", .6)
    vb.seq(96, "C5:1 Eb5:1 G5:2 | F5:1 D5:1 G5:2 | B4:1 D5:1 F5:1 Bb5:1 | G5:2 Eb5:1 D5:1 | C5:1 Ab4:1 C5:1 Eb5:1 | D5:1 B4:1 G4:2 | C5:2 D5:1 Eb5:1 | G5:2 E5:1 Eb5:1", .55)
    pd.hold(B, 62, 4, .5)
    s.melody = (list(A) + list(B), [vb, gt])
    return s


def world_map():
    """Every Road at Once: the motif in the major, marching. Brass, strings, flute, acoustic guitar."""
    s = Song("world_map", 126, intro=4, beats=56 * 4, title="Every Road at Once", rev=dict(rt=2.0), lufs=-16)
    d = s.drums(-1, rev=.1); bass = s.track("finger_bass", -3); ag = s.track("ac_guitar", -5, pan=-.35, rev=.12); ag2 = s.track("ac_guitar", -6, pan=.4, rev=.12)
    st = s.track("strings", -6, rev=.3); sp = s.track("spicc", -8, pan=.25, rev=.2); fl = s.track("flute", -1, pan=.1, rev=.3, dly=.1, mono=True)
    br = s.track("brass", -1, rev=.28); vio = s.track("violin", 0, pan=-.08, rev=.28, dly=.1, mono=True); chp = s.track("chip", -11, pan=.45, rev=.15, dly=.25); hp = s.track("harp", -8, pan=-.4, rev=.3)
    A = "D:4 A/C#:4 Bm7:4 G:4 | D/F#:4 G:4 Em7:4 A7sus4:2 A:2 "
    B = "G:4 A:4 F#m7:4 Bm7:4 | Em7:4 A7:4 Dadd9:4 D7:4 | G:4 A:4 F#7/A#:4 Bm7:4 | Em7:4 G/A:4 D:4 D:4 "
    C = "Bbmaj7:4 C:4 F:4 Dm7:4 | Bbmaj7:4 C:4 A7sus4:4 A7:4 "
    P = {}; at = 16
    for k, p in (("A1", A), ("A2", A), ("B1", B), ("C", C), ("B2", B)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 16 == 224, at
    strm = [(0, .45, 1), (.5, .2, .5), (.75, .2, .7), (1, .45, .9), (1.5, .45, .7), (2, .2, .8), (2.25, .2, .5), (2.5, .45, .8), (3, .45, .9), (3.5, .2, .6), (3.75, .2, .6)]
    I0 = Prog("D:4 G/D:4 D:4 A7sus4:4", 0)
    for k, p in [("I", I0)] + list(P.items()):
        ag.comp(p, strm, 57, 4, .65, strum=.015); ag2.comp(p, strm, 64, 4, .55, strum=.02)
        t, n = p[0][0], int((p.end - p[0][0]) / 4)
        bassline(bass, p, [(0, "R", .9, 1), (1, "R", .45, .7), (1.5, "5", .45, .8), (2, "8", .9, .9), (3, "5", .45, .8), (3.5, "a", .45, .8)])
        if k != "I":
            kit(d, t, n, "X.....x.X.x.....", "....X..g....X.gg", "x.o.x.o.x.o.x.o."); d.grid(t, "x.x.x.x.x.x.x.x.", "tamb", .25, n); crash(d, t); fill(d, t, [0, 1, 2][len(k + str(t)) % 3])
            chp.arpeggio(p, [0, 1, 2, 3, 4, 3, 2, 1], .25, 76, 3, .6)
    d.grid(8, "x..xx..xx..xx.xx|x..xx.xxxxxxXXXX", "snare"); hp.arpeggio(I0, [0, 1, 2, 3, 4, 5, 6, 7], .25, 62, 4, .6)
    fl.seq(0, "r:8 | A5:1 B5:.5 C#6:.5 D6:2 | E6:3 r:1", .6)
    a = ("D5:1 E5:.5 F#5:.5 A5:2! | G5:.5 F#5:.5 E5:1 C#5:2 | D5:1 F#5:.5 A5:.5 B5:1.5! A5:.5 | G5:1 D5:1 B4:1 D5:1 | A5:1.5! F#5:.5 D5:1 A5:1 | B5:1 G5:1 D6:2! | B5:.75 A5:.75 G5:.5 E5:1 G5:1 | A5:3 r:1")
    fl.seq(P["A1"][0][0], a, .7); vio.seq(P["A2"][0][0], a, .75); fl.seq(P["A2"][0][0], a, .5, tr=12)
    b = ("D5:1.5 G5:.5 B5:1.5! G5:.5 | A5:1.5 E5:.5 A5:1 C#6:1 | C#6:1.5! B5:.5 A5:1 F#5:1 | D5:.5 E5:.5 F#5:.5 A5:2.5! | G5:1.5! F#5:.5 E5:1 G5:1 | C#6:1.5 B5:.5 A5:1 G5:1 | F#5:1 A5:1 E6:1.5! D6:.5 | C6:1 A5:1 F#5:1 D5:1"
         "| B5:1.5! G5:.5 D6:1.5! B5:.5 | C#6:1 A5:1 E5:1 A5:1 | A#5:1 C#6:1 E6:1! C#6:1 | D6:1.5! C#6:.5 B5:1 F#5:1 | G5:.75! F#5:.75 E5:.5 B5:1 A5:1 | B5:1 G5:1 E5:1 C#6:1 | D6:3! r:1 | r:4")
    br.seq(P["B1"][0][0], b, .8, tr=-12); vio.seq(P["B1"][0][0], b, .75); br.seq(P["B2"][0][0], b, .85, tr=-12); vio.seq(P["B2"][0][0], b, .85)
    for k in ("A2", "B1", "C", "B2"): st.hold(P[k], 62, 4, .6)
    for k in ("B1", "B2"): sp.arpeggio(P[k], [0, 2, 1, 2, 3, 2, 1, 2], .5, 69, 3, .6)
    fl.seq(P["C"][0][0], "D5:1 F5:1 A5:1.5! F5:.5 | G5:1 E5:1 C5:2 | A5:1.5! C6:.5 A5:1 G5:1 | F5:2 D5:1 E5:1 | F5:1 A5:1 D6:1.5! C6:.5 | Bb5:1 G5:1 E5:1 G5:1 | A5:2 D6:2 | C#6:3 r:1", .7)
    hp.arpeggio(P["C"], [0, 1, 2, 3, 4, 5, 4, 3], .25, 60, 4, .6); br.hold(P["C"][4:], 57, 3, .5)
    s.melody = (sum((list(p) for p in P.values()), []), [vio, fl, br])
    return s


def city_kilowatt():
    """Kilowatt After Rain: night-drive synthwave with a jazz bassline."""
    s = Song("city_kilowatt", 104, intro=4, beats=48 * 4, title="Kilowatt After Rain", air=3, rev=dict(rt=2.2), lufs=-16.5)
    d = s.drums(0, rev=.1); bass = s.track("synth_bass", -2, opts=dict(cutoff=350, envamt=1700), jitter=0); pd = s.track("pad", -8, rev=.3, duck=.5, opts=dict(cutoff=2000))
    ar = s.track("arp", -7, pan=.35, rev=.2, dly=.3, jitter=0); ep = s.track("rhodes", -7, pan=-.25, rev=.2, fx=phaser_wide); syn = s.track("synth_lead", 0, rev=.25, dly=.28, mono=True, opts=dict(cutoff=3000))
    gt = s.track("cl_guitar", -9, pan=-.5, rev=.15, dly=.15, opts=dict(mute=True)); br = s.track("supersaw", -9, rev=.25, duck=.4, opts=dict(dec=.3), jitter=0); gl = s.track("glass", -9, pan=-.4, rev=.4, dly=.3)
    A = "Am9:4 Fmaj9:4 Cmaj9:4 Em7:4 | Am9:4 Fmaj9:4 Dm9:4 E7#9:4 "
    B = "Fmaj9:4 G6:4 Em7:4 Am9:4 | Dm9:4 G13:4 Cmaj9:4 E7b9:4 "
    P = {}; at = 16
    for k, p in (("A1", A), ("A2", A), ("B1", B), ("C", "Dm9:8 Am9:8 Fmaj9:8 E7#9:8 "), ("A3", A), ("B2", B)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 16 == 192, at
    I0 = Prog("Am9:8 Fmaj9:8", 0)
    pd.hold(I0, 62, 4, .55); ar.arpeggio(I0, [0, 2, 1, 3, 4, 3, 2, 1], .25, 66, 4, .6); gl.seq(0, "A5:2 E6:2 D6:1 C6:3 | A5:2 C6:2 G5:4", .5); d.grid(12, "X", "riser", t=2.2)
    bp = [(0, "R", .7, 1), (.75, "R", .2, .6), (1, "8", .22, .8), (1.5, "R", .45, .8), (2, "5", .45, .8), (2.5, "7", .3, .8), (2.75, "8", .22, .9), (3.25, "5", .22, .7), (3.5, "a", .45, .8)]
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        bassline(bass, P[k], bp if k != "C" else [(0, "R", 3.5, 1), (4, "R", 2.4, .9), (6.5, "5", .45, .7), (7, "8", .9, .8)], 4 if k != "C" else 8)
        pd.hold(P[k], 62, 4, .5); ar.arpeggio(P[k], [0, 2, 1, 3, 4, 3, 2, 1], .25, 66, 4, .5)
        if k != "C":
            kit(d, t, n, "X......xX.x.....", "....X.......X...", "x.oox.oox.oox.oo", ".........g.....g", kick="kick"); d.grid(t, "....x.......x...", "clap", .25, n)
            gt.comp(P[k], [(.5, .1, .8), (.75, .1, .6), (1.75, .1, .8), (2.5, .1, .9), (3.25, .1, .7)], 69, 3, .6)
        else:
            kit(d, t, n, "X...............", "", "o...o...o...o...", kick="kick"); d.grid(t, "........x.......", "rim", .25, n)
            ep.hold(P[k], 62, 4, .6)
        crash(d, t, v="o")
    fill(d, P["B1"][0][0], 1); fill(d, P["A3"][0][0], 2); fill(d, P["B2"][0][0], 1)
    for k in ("A1", "A2", "A3"): ep.comp(P[k], [(0, .7, 1), (1.5, .3, .7), (2.75, .8, .8)], 62, 4, .55)
    syn.seq(P["A2"][0][0], "r:1 A4:.5 B4:.5 C5:1 E5:1 | D5:.75 C5:.75 G4:.5 A4:2 | r:1 G4:.5 B4:.5 E5:1.5! D5:.5 | B4:1 G4:1 D5:2 | r:1 A4:.5 B4:.5 C5:1 E5:1 | G5:.75! E5:.75 C5:.5 A4:2 | F5:1 E5:.5 D5:.5 A5:1! F5:1 | E5:1 D5:1 G#4:2", .7)
    b = ("A5:1.5! G5:.5 E5:1 C5:1 | D5:1 B4:.5 D5:.5 G5:2! | G5:1.5 F#5:.5 E5:1 B4:1 | C5:.5 B4:.5 C5:.5 E5:2.5! | F5:1.5! E5:.5 D5:1 A4:1 | B4:1 E5:1 F5:1 A5:1! | G5:2 E5:1 D5:1 | F5:1 D5:1 B4:1 G#4:1")
    syn.seq(P["B1"][0][0], b, .75); syn.seq(P["B2"][0][0], b, .8)
    for k in ("B1", "B2"): br.comp(P[k], [(0, .5, 1), (.75, .3, .8), (1.5, .5, .9), (2.5, .4, .8), (3.25, .5, .9)], 66, 4, .65)
    gl.seq(P["C"][0][0], "r:2 A5:1 C6:1 E6:2 D6:2 | r:2 G5:1 B5:1 C6:4 | r:2 E5:1 G5:1 A5:2 C6:2 | B5:2 G5:2 E5:4", .6)
    ep.seq(P["A3"][0][0], "r:2 E5:.5 G5:.5 B5:1 | A5:1 G5:.5 E5:.5 C5:2 | r:2 D5:.5 E5:.5 G5:1 | F#5:1 D5:1 B4:2 | r:2 C5:.5 E5:.5 B5:1 | A5:1 E5:1 G5:2 | r:1 F5:1 A5:1 C6:1 | B5:1 G#5:1 E5:2", .7)
    s.melody = (sum((list(p) for p in P.values()), []), [syn, gl])
    return s


def city_windrow():
    """Long Grass: warm acoustic waltz-time folk in G."""
    s = Song("city_windrow", 108, intro=4, beats=64 * 3, bpb=3, title="Long Grass", rev=dict(rt=1.8), lufs=-17)
    g1 = s.track("ac_guitar", -3, pan=-.3, rev=.14); g2 = s.track("ac_guitar", -7, pan=.35, rev=.14); bass = s.track("finger_bass", -5)
    fl = s.track("flute", 0, pan=.08, rev=.28, dly=.06, mono=True); acc = s.track("accordion", -6, pan=.25, rev=.2); vio = s.track("violin", -1, pan=-.1, rev=.28, mono=True)
    st = s.track("strings", -9, rev=.35, opts=dict(att=.25, rel=.6)); mar = s.track("kalimba", -7, pan=.4, rev=.25); d = s.drums(-6, rev=.12); hp = s.track("harp", -10, pan=-.4, rev=.3)
    A = "G:3 D/F#:3 Em7:3 C:3 | G/B:3 C:3 Am7:3 D:3 | G:3 D/F#:3 Em7:3 C:3 | G/B:3 Am7:3 D7:3 G:3 "
    B = "C:3 D:3 Bm7:3 Em7:3 | C:3 G/B:3 Am7:3 D7:3 | C:3 D:3 B7/D#:3 Em7:3 | Am7:3 D7:3 Gadd9:3 G:3 "
    P = {}; at = 12
    for k, p in (("A1", A), ("A2", A), ("B", B), ("A3", A)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 12 == 192, at
    I0 = Prog("G:3 Cadd9:3 G:3 D7sus4:3", 0)
    for k, p in [("I", I0)] + list(P.items()):
        g1.arpeggio(p, [0, 1, 2, 3, 2, 1], .5, 55, 4, .6, 1.6); bassline(bass, p, [(0, "R", 1.9, 1), (2, "5", .9, .7)], 3, 31)
        if k != "I":
            g2.comp(p, [(1, .9, .8), (2, .9, .7)], 64, 3, .55, strum=.02); t = p[0][0]
            d.grid(t, "x...........", "kick_acoustic", .25, 16); d.grid(t, "....o...o.o.", "shaker", .25, 16); d.grid(t, "........o...", "rim", .25, 16)
    d.grid(P["B"][0][0], "x...x...x.x.", "tamb", .25, 32)
    a = ("B4:1 C5:.5 D5:.5 G5:1 | F#5:1 D5:1 A4:1 | B4:1 E5:1 G5:1 | E5:2 D5:1 | D5:1 G5:1 B5:1! | A5:.5 G5:.5 E5:1 C5:1 | C5:1 E5:1 G5:1 | F#5:2 r:1"
         "| B4:1 C5:.5 D5:.5 G5:1 | A5:1! F#5:1 D5:1 | G5:1 B5:1 E5:1 | G5:2 E5:1 | D5:1 B4:1 G4:1 | C5:1 E5:1 A4:1 | C5:1 B4:.5 A4:.5 F#4:1 | G4:2 r:1")
    fl.seq(P["A1"][0][0], a, .7); vio.seq(P["A2"][0][0], a, .65); acc.hold(P["A2"], 60, 3, .5); fl.seq(P["A3"][0][0], a, .7); vio.seq(P["A3"][0][0], a, .45, tr=-12)
    vio.seq(P["B"][0][0], "G5:2 E5:1 | F#5:1 A5:1 D5:1 | D5:1 F#5:1 B5:1! | G5:2 E5:1 | E5:1 G5:1 C6:1! | B5:1 G5:1 D5:1 | C5:1 E5:1 G5:1 | F#5:2 D5:1 | G5:1 E5:1 C6:1! | A5:1 F#5:1 D5:1 | D#5:1 F#5:1 B5:1! | G5:2 B5:1 | A5:1 G5:1 E5:1 | F#5:1 E5:.5 D5:.5 C5:1 | B4:1 D5:1 A5:1 | G5:2 r:1", .72)
    for k in ("B", "A3"): st.hold(P[k], 62, 4, .5)
    acc.hold(P["B"], 62, 3, .5); mar.arpeggio(P["A3"], [0, 2, 4, 3, 2, 1], .5, 74, 3, .6); hp.arpeggio(P["B"], [0, 1, 2, 3, 4, 5], .5, 58, 4, .6); mar.arpeggio(I0, [0, 2, 4, 3, 2, 1], .5, 74, 3, .6)
    s.melody = (sum((list(p) for p in P.values()), []), [fl, vio])
    return s


def city_ochre():
    """Glass and Saffron: oud, reed and hand drums in D Phrygian dominant, over a slow deep groove."""
    s = Song("city_ochre", 98, intro=4, beats=48 * 4, title="Glass and Saffron", rev=dict(rt=1.9), lufs=-16.5)
    d = s.drums(0, rev=.14); ou = s.track("oud", 0, pan=-.15, rev=.16, dly=.06); ou2 = s.track("oud", -8, pan=.4, rev=.15); rd = s.track("reed", 0, pan=.08, rev=.3, dly=.1, mono=True)
    bass = s.track("finger_bass", -3); st = s.track("strings", -7, rev=.3, opts=dict(att=.15)); gl = s.track("glass", -8, pan=.35, rev=.4, dly=.2); dr = s.track("pad", -12, rev=.25, opts=dict(cutoff=900)); pz = s.track("pizz", -8, pan=.3, rev=.2)
    A = "D:8 Eb:4 D:4 | D:8 Cm:4 D:4 "
    B = "Gm:4 D:4 Cm:4 D:4 | Gm:4 F:4 Eb:4 D:4 "
    P = {}; at = 16
    for k, p in (("A1", A), ("A2", A), ("B1", B), ("C", "D:16 Gm:8 Cm:4 D:4 "), ("A3", A), ("B2", B)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 16 == 192, at
    dr.seq(0, "D3+A3:16", .6); ou.seq(0, "D4:1.5 Eb4:.5 F#4:1 G4:1 | A4:1 G4:.25 F#4:.25 Eb4:.5 D4:2 | r:4 | A4:.5 Bb4:.5 A4:.5 G4:.5 F#4:.5 Eb4:.5 D4:1", .7)
    groove = lambda t, n, full=True: (d.grid(t, "X.....x.X.......", "doum", .25, n), d.grid(t, "..x.x..x....x.xo" if full else "....x.......x...", "tek", .25, n), d.grid(t, "x.o.x.o.x.o.x.o.", "shaker", .25, n))
    d.grid(8, "X.....x.X.......", "doum", .25, 2); d.grid(8, "..x.x..x....x.xo", "tek", .25, 2)
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        groove(t, n); dr.hold(P[k], 55, 2, .5)
        bassline(bass, P[k], [(0, "R", 1.3, 1), (1.5, "R", .4, .8), (2, "8", .45, .8), (2.5, "5", .9, .8), (3.5, "R", .4, .7)])
        ou2.arpeggio(P[k], [0, None, 2, 1, None, 2, 3, 2], .25, 57, 3, .6)
        if k[0] == "B": d.grid(t, "x...x...x...x...", "tamb", .25, n); kit(d, t, n, "X.....x.X.......", "", "")
        d.grid(P[k].end - 1, "xxXx", "tek")
    a = ("D5:1.5! Eb5:.5 F#5:1 A5:1 | G5:.5 F#5:.25 Eb5:.25 F#5:1 D5:2 | Eb5:1 G5:.5 F#5:.5 Eb5:1 Bb4:1 | D5:3 r:1 | A5:1.5! Bb5:.5 A5:1 G5:1 | F#5:.5 G5:.25 F#5:.25 Eb5:1 D5:2 | C5:1 Eb5:1 G5:.5 F5:.5 Eb5:1 | D5:3 r:1")
    ou.seq(P["A1"][0][0], a, .72, tr=-12); rd.seq(P["A2"][0][0], a, .7); rd.seq(P["A3"][0][0], a, .72); ou.seq(P["A3"][0][0], a, .6, tr=-12)
    b = ("Bb5:1.5! A5:.5 G5:1 D5:1 | F#5:1 A5:1 D6:1.5! C6:.5 | Eb6:1! D6:.5 C6:.5 G5:1 Eb5:1 | F#5:1 G5:.5 F#5:.5 D5:2 | Bb5:1.5! A5:.5 G5:1 Bb5:1 | A5:1 C6:1 F5:1 A5:1 | G5:1 Bb5:.5 G5:.5 Eb5:1 G5:1 | F#5:1 Eb5:1 D5:2")
    st.seq(P["B1"][0][0], b, .7); st.seq(P["B1"][0][0], b, .55, tr=-12); st.seq(P["B2"][0][0], b, .75); st.seq(P["B2"][0][0], b, .6, tr=-12); rd.seq(P["B2"][0][0], b, .6)
    pz.arpeggio(P["B1"], [0, 1, 2, 3, 2, 1], .5, 64, 3, .7); pz.arpeggio(P["B2"], [0, 1, 2, 3, 2, 1], .5, 64, 3, .7)
    t = P["C"][0][0]
    gl.seq(t, "D5:1 F#5:1 A5:2 | G5:1 F#5:1 Eb5:2 | D5:1 F#5:1 A5:1 C6:1 | Bb5:1 A5:1 F#5:2 | Bb5:2 G5:2 | D5:2 Bb5:2 | G5:1 Eb5:1 C5:2 | D5:4", .65)
    ou.seq(t, "r:2 A4:.25 Bb4:.25 A4:.25 G4:.25 F#4:1 | r:2 Bb4:.25 A4:.25 G4:.25 F#4:.25 Eb4:1 | r:2 D4:.25 Eb4:.25 F#4:.25 G4:.25 A4:1 | r:2 G4:.25 F#4:.25 Eb4:.25 D4:.25 D4:1", .7)
    s.melody = (sum((list(p) for p in P.values()), []), [rd, st, ou])
    return s


def city_undertow():
    """Low Tide Dub: offbeat chords, steel pan and a bass that does the talking."""
    s = Song("city_undertow", 76, intro=4, beats=36 * 4, swing=.12, title="Low Tide Dub", air=7, rev=dict(rt=2.8), lufs=-16.5, tail=5)
    d = s.drums(0, rev=.14, dly=.03); bass = s.track("synth_bass", 0, opts=dict(cutoff=260, envamt=500, res=1, sub=.9), jitter=5); org = s.track("organ", -7, pan=-.25, rev=.2, dly=.25, opts=dict(bars=(0, 0, 8, 5, 3, 0, 0, 0, 0), perc=.3, fast=False))
    gt = s.track("cl_guitar", -7, pan=.35, rev=.25, dly=.35, opts=dict(mute=True)); pan_ = s.track("steelpan", -1, pan=.12, rev=.3, dly=.22); fl = s.track("flute", -1, pan=-.1, rev=.4, dly=.2, mono=True)
    pd = s.track("pad", -9, rev=.35, opts=dict(cutoff=1100, att=1.5, rel=2)); mar = s.track("marimba", -6, pan=-.4, rev=.25, dly=.1)
    A = "Ebmaj9:4 Cm9:4 Abmaj9:4 Bb9sus4:4 | Ebmaj9:4 Cm9:4 Fm9:4 Bb13:4 "
    B = "Abmaj9:4 Bb6:4 Gm7:4 Cm9:4 | Fm9:4 Gm7:4 Abmaj9:4 Bb9sus4:4 "
    P = {}; at = 16
    for k, p in (("A1", A), ("A2", A), ("B", B), ("D", "Cm9:8 Fm9:8 "), ("A3", A)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 16 == 144, at
    w = s.track("_wave", -11, rev=.2, jitter=0)
    for b in range(0, 16 + 144, 16): w.note(b, 60, 15, .8)
    pd.hold(Prog("Ebmaj9:8 Abmaj9:8", 0), 60, 4, .6); pan_.seq(0, "r:8 | Bb4:.5 Eb5:.5 F5:.5 G5:1.5 r:1 | C5:.5 Eb5:.5 G5:.5 F5:2.5", .6); d.grid(14, "x.xxx.X.", "tom", f=105)
    bl = [(0, "R", .9, 1), (1, "R", .3, .7), (1.5, "5", .45, .8), (2.5, "8", .45, .9), (3, "7", .4, .8), (3.5, "5", .4, .8)]
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        bassline(bass, P[k], bl, 4, 27); pd.hold(P[k], 62, 4, .5)
        org.comp(P[k], [(.5, .2, 1), (.75, .12, .5), (1.5, .2, .9), (2.5, .2, 1), (2.75, .12, .5), (3.5, .2, .9)], 62, 3, .65)
        gt.comp(P[k], [(1, .12, 1), (3, .12, .9)], 69, 3, .7)
        d.grid(t, "........X.......", "kick", .25, n); d.grid(t, "........x.....g.|........x..g....", "rim", .25, n // 2); d.grid(t, "x.oxx.oxx.oxx.ox", "hat", .25, n); d.grid(t, "..o.....o.....o.", "conga", .25, n, f=200)
    for k in ("B", "A3"): fill(d, P[k][0][0], 1); crash(d, P[k][0][0], v="o")
    a = ("r:.5 Eb5:.5 F5:.5 G5:.5 Bb5:1.5! G5:.5 | F5:.75 G5:.75 D5:.5 Eb5:2 | r:.5 C5:.5 Eb5:.5 G5:.5 C6:1! Bb5:1 | Ab5:.5 G5:.5 F5:1 Eb5:1 F5:1 | r:.5 Eb5:.5 F5:.5 G5:.5 Bb5:1 D6:1! | C6:.75 Bb5:.75 G5:.5 Eb5:2 | Ab5:1 G5:.5 F5:.5 C5:1 Eb5:1 | D5:1 F5:1 G5:1.5 r:.5")
    pan_.seq(P["A1"][0][0], a, .7); pan_.seq(P["A3"][0][0], a, .7); fl.seq(P["A3"][0][0], a, .55)
    mar.arpeggio(P["A2"], [0, 2, 3, None, 2, 4, None, 3], .25, 64, 4, .6); fl.seq(P["A2"][0][0], "r:2 G5:2 | Bb5:3 G5:1 | C6:2 Bb5:1 G5:1 | F5:4 | r:2 G5:1 Bb5:1 | D6:2 C6:1 G5:1 | Ab5:2 F5:2 | G5:3 r:1", .6)
    fl.seq(P["B"][0][0], "C5:1 Eb5:1 G5:1.5! Eb5:.5 | F5:1 D5:1 Bb5:2! | Bb5:1.5 A5:.5 F5:1 D5:1 | Eb5:3 D5:.5 Eb5:.5 | Ab5:1.5! G5:.5 F5:1 C5:1 | D5:1 F5:1 G5:1 Bb5:1 | C6:2! Bb5:1 G5:1 | F5:3 r:1", .7)
    mar.arpeggio(P["D"], [0, 1, 2, 3, 4, 3, 2, 1], .25, 64, 4, .6)
    s.melody = (sum((list(p) for p in P.values()), []), [pan_, fl])
    return s


def _dungeon(name, title, bpm, key_prog, build, rt=3.0, lufs=-18, bars=32, intro=0, **kw):
    s = Song(name, bpm, intro=intro, beats=bars * 4, title=title, rev=dict(rt=rt), lufs=lufs, tail=6, **{"air": 5, **kw})
    p = Prog(key_prog, 0)
    assert p.end == bars * 4, (name, p.end)
    build(s, p)
    return s


def dungeon_kilowatt():
    """Substation Zero: 60-cycle hum, a limping breakbeat and a warning light."""
    def b(s, p):
        d = s.drums(0, rev=.18, fx=lambda x: eq(x, "lp", 9000)); bs = s.track("reese", -3, opts=dict(cutoff=420, lfo=.15), jitter=0); ar = s.track("arp", -5, pan=.3, rev=.3, dly=.35, opts=dict(cutoff=1700, dec=.09), jitter=0)
        ep = s.track("rhodes", -3, pan=-.2, rev=.35, dly=.2); pd = s.track("pad", -8, rev=.4, opts=dict(cutoff=900)); gl = s.track("glass", -8, pan=.4, rev=.5, dly=.3); hum = s.track("_hum", -16, jitter=0); ld = s.track("synth_lead", -3, rev=.35, dly=.3, mono=True, opts=dict(cutoff=1600))
        for b0 in range(0, 128, 16): hum.note(b0, 34, 16, .8)
        bassline(bs, p, [(0, "R", 2.4, 1), (2.75, "R", .9, .8), (4, "R", 1.4, .9), (6, "8", .9, .7), (7, "a", .9, .7)], 8)
        kit(d, 0, 32, "X..x......x.....|X.....x...x..x..", "....x..g.g..x...", "x.o.o.x.o.o.x.o.", kick="kick"); d.grid(0, "..............x.", "clap", .25, 32)
        ar.arpeggio(p, [0, None, 2, 0, None, 3, None, 2], .25, 62, 4, .6); pd.hold(p, 58, 4, .5)
        ep.seq(16, "r:2 Bb4:1 Db5:1 | F5:3 Eb5:1 | r:2 C5:1 Eb5:1 | A5:2 F5:2 | r:2 Bb4:1 Db5:1 | Ab5:3 F5:1 | Gb5:2 Db5:2 | Bb4:1 F5:3", .6)
        ld.seq(64, "Bb4:1 C5:.5 Db5:.5 F5:2! | Eb5:1 Db5:.5 Ab4:.5 Bb4:2 | Gb5:2 F5:1 Db5:1 | C5:3 r:1 | Eb5:1.5 F5:.5 Gb5:1 Bb5:1 | Ab5:1 Gb5:1 F5:2 | Eb5:2 Ab5:1 C6:1 | A5:3 r:1", .65)
        gl.seq(96, "F5:4 Db5:4 | Db6:4 Bb5:4 | Bb5:4 Ab5:4 | G5:4 Eb5:4", .5)
        s.melody = (list(p), [ep, ld])
    q = "Bbm9:8 Gbmaj7:8 Ebm9:8 F7#9:8 "
    return _dungeon("dungeon_kilowatt", "Substation Zero", 92, q + "Bbm9:8 Gbmaj7:8 Ebm9:8 C7b9:8 ".replace("C7b9", "F7b9") + "Bbm9:8 Gbmaj7:8 Ebm9:8 F7#9:8 " + "Bbm9:8 Gbmaj7:8 Ebm9:8 C7b9:4 F7b9:4 ", b)


def dungeon_windrow():
    """Hollow Granary: a music box that lost its waltz, creaking strings, one drum."""
    def b(s, p):
        mb = s.track("glock", -3, pan=.15, rev=.4, dly=.15, jitter=8); st = s.track("strings", -5, rev=.4, opts=dict(att=.5, rel=1)); pz = s.track("pizz", -3, pan=-.3, rev=.25, jitter=7); bs = s.track("finger_bass", -6)
        d = s.drums(-3, rev=.3); cl = s.track("reed", -1, rev=.35, dly=.1, mono=True); ch = s.track("choir", -10, rev=.5, opts=dict(vowel="oo")); hp = s.track("kalimba", -5, pan=.35, rev=.3, dly=.1); wd = s.track("_wind", -12, jitter=0)
        for b0 in range(0, 128, 16): wd.note(b0, 60, 16, .8)
        st.hold(p, 58, 3, .5); pz.arpeggio(p, [0, 2, None, 1, 3, None, 2, None], .5, 55, 3, .65); bassline(bs, p, [(0, "R", 1.9, 1), (3, "5", .9, .7)], 4)
        d.grid(0, "x.......|......o.", "taiko", .5, 16, f=70); d.grid(0, "....o...|....o.g.", "stick", .5, 16); d.grid(64, "..g.o.g.|..g.o.gg", "shaker", .5, 8)
        mb.seq(0, "E5:1 F#5:1 G5:1 B5:1 | A5:1 G5:1 D#5:2 | C6:1 B5:1 G5:2 | F#5:1 D#5:1 B4:2 | E5:1 G5:1 B5:1 E6:1 | C6:1 A5:1 E5:2 | D#5:1 F#5:1 A5:1 C6:1 | B5:4", .6)
        cl.seq(32, "E4:2 G4:1 F#4:1 | E4:3 r:1 | C5:2 B4:1 G4:1 | F#4:3 D#4:1 | E4:1 G4:1 B4:2 | C5:1.5 A4:.5 E4:2 | F#4:1 A4:1 C5:1 D#5:1 | B4:3 r:1", .6)
        hp.seq(64, "E5:.5 B5:.5 G5:1 r:2 | D#5:.5 A5:.5 F#5:1 r:2 | E5:.5 C6:.5 G5:1 r:2 | D#5:.5 B5:.5 F#5:1 r:2 | E5:.5 B5:.5 G5:1 r:2 | E5:.5 C6:.5 A5:1 r:2 | F#5:.5 C6:.5 A5:1 r:2 | D#5:.5 A5:.5 F#5:1 r:2", .6); ch.hold(Prog(" ".join(f"{x[1]}:{x[2]}" for x in p[16:]), 64), 62, 3, .5)
        cl.seq(96, "G4:2 B4:1 A4:1 | B4:1 F#4:1 D#4:2 | E4:1 G4:1 C5:1.5 B4:.5 | A4:2 F#4:2 | E5:2 B4:2 | C5:2 A4:1 E4:1 | F#4:2 A4:2 | D#4:4", .65)
        s.melody = (list(p), [cl])
    q = "Em:4 B/D#:4 C:4 B7:4 Em:4 Am:4 D#dim7:4 B7:4 "
    return _dungeon("dungeon_windrow", "Hollow Granary", 80, q + q.replace("B/D#", "Em").replace("C:4 B7", "C:4 B7") + q + q, b, rt=2.6)


def dungeon_ochre():
    """Annealing Works: furnace percussion and glass harmonics in 7/8 feel."""
    def b(s, p):
        d = s.drums(1, rev=.2); bs = s.track("synth_bass", -2, opts=dict(cutoff=240, envamt=900, dec=.3), jitter=0); gl = s.track("glass", -2, pan=.2, rev=.35, dly=.15); ou = s.track("oud", -2, pan=-.25, rev=.2); st = s.track("strings", -6, rev=.3, opts=dict(trem=True, att=.2)); rd = s.track("reed", 0, rev=.35, dly=.12, mono=True)
        n = int(p.end / 3.5)
        d.grid(0, "X..x..X.x.X...", "doum", .25, n); d.grid(0, "..x..x...x.xx.", "tek", .25, n); d.grid(0, "X.............|......x.......", "taiko", .25, n // 2); d.grid(0, "x.o.x.o.x.o.xo", "shaker", .25, n); d.grid(0, "..........x...", "anvil", .25, n)
        bassline(bs, p, [(0, "R", .7, 1), (.75, "R", .6, .8), (1.5, "R", .9, .9), (2.5, "5", .45, .8), (3, "8", .45, .8)], 3.5)
        gl.arpeggio(p, [0, 2, 1, 3, 2, 4, 3], .5, 69, 3, .6); ou.arpeggio(p[8:], [0, None, 1, 0, 2, None, 1, None, 3, 2, 1, None, 0, None], .25, 52, 3, .7)
        st.hold(p[8:], 60, 3, .55)
        ph = "D5:1.5! Eb5:.5 F#5:1.5 | G5:1 F#5:1 Eb5:1.5 | F#5:1.5 G5:.5 A5:1.5 | D5:3.5 | Bb5:1.5! A5:.5 G5:1.5 | G5:1 Eb5:1 Bb4:1.5 | C5:1 Eb5:1 G5:1.5 | F#5:3.5"
        rd.seq(28, ph, .7); rd.seq(84, ph, .75); gl.seq(84, ph, .5, tr=12)
        s.melody = (list(p), [rd])
    q = "D:3.5 Eb:3.5 D:3.5 D:3.5 Gm:3.5 Eb:3.5 Cm:3.5 D:3.5 "
    s = Song("dungeon_ochre", 112, intro=0, beats=112, bpb=3.5, title="Annealing Works", rev=dict(rt=2.4), lufs=-17, tail=4)
    b(s, Prog(q * 4, 0))
    return s


def dungeon_undertow():
    """Drowned Terminal: sonar, slow choir, water on every surface."""
    def b(s, p):
        pd = s.track("pad", -3, rev=.5, opts=dict(cutoff=800, att=2, rel=2.5)); ch = s.track("choir", -5, rev=.6, opts=dict(vowel="oo", att=.8, rel=1.5)); bl = s.track("vibes", -3, pan=.25, rev=.45, dly=.3); pno = s.track("piano", -2, pan=-.1, rev=.45, dly=.15, opts=dict(soft=True))
        bs = s.track("synth_bass", -3, opts=dict(cutoff=200, envamt=300, sub=1, res=.8)); d = s.drums(-4, rev=.35, dly=.1); sn = s.track("_sonar", -9, rev=.5, dly=.3, jitter=0); w = s.track("_wave", -12, rev=.2, jitter=0)
        for b0 in range(0, 128, 16): w.note(b0, 60, 15, .7)
        for b0 in range(0, 128, 8): sn.note(b0 + 2, 86, 1, .7)
        pd.hold(p, 57, 4, .5); ch.hold(p[8:], 62, 3, .5); bassline(bs, p, [(0, "R", 2.9, 1), (3, "R", .4, .7), (3.5, "5", 2.4, .8), (6.5, "8", 1.2, .7)], 8)
        d.grid(0, "x.......|..o.....", "kick", .5, 16); d.grid(0, "....o...|....o..g", "rim", .5, 16); d.grid(64, "o.g.o.g.", "hat", .5, 16)
        bl.arpeggio(p, [0, None, 2, None, 3, None, None, 1, 4, None, None, 2, None, 3, None, None], .5, 66, 4, .5)
        pno.seq(16, "C5:2 D5:1 Eb5:1 | G5:4 | F5:2 Eb5:1 Bb4:1 | C5:4 | Ab5:2 G5:2 | Eb5:3 D5:1 | F5:2 D5:2 | B4:4", .55, gate=1.4)
        pno.seq(80, "Eb5:2 F5:1 G5:1 | C6:4 | Bb5:2 G5:1 Eb5:1 | F5:4 | C6:1 Bb5:1 G5:2 | G5:2 Eb5:2 | D5:2 F5:2 | G5:4 | Ab5:2 C6:2 | Bb5:2 Ab5:2 | G5:2 F5:1 D5:1 | B4:4", .55, gate=1.4)
        s.melody = (list(p), [pno])
    q = "Cm9:8 Abmaj9:8 Fm9:8 G7b9:8 "
    return _dungeon("dungeon_undertow", "Drowned Terminal", 72, "Cm9:8 Abmaj9:8 Cm9:8 Ebmaj9:8 " + "Abmaj9:8 G7b9:8 Cm9:8 Abmaj9:8 " + "Fm9:8 G7b9:8 Cm9:8 Abmaj9:8 ".replace("Fm9:8 G7b9:8", "Cm9:8 Abmaj9:8") + "Ebmaj9:8 Bb6:8 Abmaj9:8 G7b9:8 ".replace("Abmaj9:8 G7b9", "Fm9:8 G7b9"), b, rt=4)


def dungeon_seam():
    """Where the Worlds Show Through: every city's sound, half-remembered, over a white drone."""
    s = Song("dungeon_seam", 100, intro=4, beats=56 * 4, title="Where the Worlds Show Through", air=4, rev=dict(rt=3.5), lufs=-17, tail=5)
    d = s.drums(-1, rev=.2); pd = s.track("pad", -6, rev=.45, opts=dict(cutoff=1600)); gl = s.track("glass", -3, pan=.25, rev=.45, dly=.3); pno = s.track("piano", -1, rev=.35, dly=.15, opts=dict(soft=True)); bs = s.track("reese", -3, opts=dict(cutoff=500), jitter=0)
    ch = s.track("choir", -6, rev=.5, opts=dict(vowel="oh", att=.4)); ar = s.track("arp", -8, pan=-.35, rev=.3, dly=.3, jitter=0); ac = s.track("ac_guitar", -4, pan=-.3, rev=.3); ou = s.track("oud", -3, pan=.3, rev=.3); sp = s.track("steelpan", -4, pan=.1, rev=.35, dly=.2); vio = s.track("violin", 0, rev=.35, dly=.12, mono=True); st = s.track("strings", -7, rev=.4)
    A = "Bm9:8 Gmaj9:8 Em9:8 F#7sus4:8 "
    P = {}; at = 16
    for k, p in (("W", A), ("K", A), ("G", "Gmaj9:8 A6:8 F#m7:8 Bm9:8 "), ("O", A), ("U", "Gmaj9:8 A6:8 F#m7:8 Bm9:8 "), ("T", "Gmaj9:4 A6:4 F#m7:4 Bm9:4 Em9:4 A9:4 Dmaj9:4 F#7b9:4 "), ("T2", "Gmaj9:4 A6:4 F#7/A#:4 Bm9:4 Em9:4 F#7b9:4 Bm9:8 ")):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 16 == 224, at
    pd.seq(0, "B3+F#4+C#5:16", .5); gl.seq(0, "B5:4 F#5:4 D6:4 C#6:4", .5)
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        pd.hold(P[k], 62, 4, .5); bassline(bs, P[k], [(0, "R", 2.9, 1), (3, "R", .9, .8), (4, "R", 2.4, .9), (6.5, "5", .45, .7), (7, "8", .9, .7)] if k not in ("T", "T2") else [(0, "R", 1.4, 1), (1.5, "R", .45, .8), (2, "8", .9, .9), (3, "5", .45, .8), (3.5, "a", .45, .8)], 8 if k not in ("T", "T2") else 4)
        if k != "W": kit(d, t, n, "X......x..x.....", "....x.......x..g", "x.o.x.o.x.o.x.o.", kick="kick"); ar.arpeggio(P[k], [0, 2, 1, 3, 4, 3, 2, 1], .25, 66, 4, .5)
    pno.seq(P["W"][0][0], "B4:1 C#5:1 D5:1 F#5:5 | E5:1 D5:1 A4:1 B4:5 | G4:1 B4:1 E5:1 F#5:5 | E5:1 C#5:1 B4:6", .55, gate=1.2); pno.seq(P["K"][0][0], "r:2 D5:1 F#5:1 A5:2 F#5:2 | B5:3 A5:1 F#5:4 | r:2 G5:1 F#5:1 D5:2 B4:2 | C#5:4 B4:4", .6)
    ac.arpeggio(P["G"], [0, 1, 2, 3, 2, 1], .5, 60, 4, .6, 1.5); ou.arpeggio(P["O"], [0, None, 2, 1, None, 2, 3, 2], .25, 57, 3, .65); d.grid(P["O"][0][0], "X.....x.X.......", "doum", .25, 8); d.grid(P["O"][0][0], "..x.x..x....x.xo", "tek", .25, 8)
    ou.seq(P["O"][0][0], "r:4 F#4:.5 G4:.5 F#4:.5 D4:.5 C#4:1 B3:1 | r:4 D4:.5 E4:.5 F#4:1 G4:1 F#4:1 | r:4 G4:.5 F#4:.5 E4:1 D4:1 B3:1", .7)
    sp.seq(P["U"][0][0], "r:.5 D5:.5 F#5:.5 A5:.5 B5:2! A5:1 F#5:1 r:2 | r:.5 C#5:.5 E5:.5 A5:.5 C#6:2! B5:1 A5:1 r:2 | r:.5 C#5:.5 E5:.5 F#5:.5 A5:2 E5:1 C#5:1 r:2 | D5:1 C#5:1 B4:2 r:4", .65)
    vio.seq(P["T"][0][0], "D5:1.5 F#5:.5 B5:1.5! A5:.5 | A5:1.5 F#5:.5 E5:1 C#5:1 | C#5:1 E5:1 A5:2! | F#5:3 D5:1 | G5:1.5! F#5:.5 E5:1 B4:1 | C#5:1 E5:1 A5:1 B5:1 | C#6:2! A5:1 F#5:1 | G5:1 E5:1 C#5:1 A#4:1", .75)
    vio.seq(P["T2"][0][0], "B5:1.5! F#5:.5 D5:1 B5:1 | C#6:1.5 A5:.5 E5:1 A5:1 | A#5:1 C#6:1 E6:2! | D6:1.5 C#6:.5 B5:2 | G5:1 B5:1 D6:1 B5:1 | C#6:1 A#5:1 G5:1 E5:1 | B4:1 C#5:1 D5:1 F#5:1 | E5:1 D5:1 A4:1 B4:1", .8)
    for k in ("U", "T", "T2"): ch.hold(P[k], 62, 3, .55); st.hold(P[k], 66, 4, .5)
    crash(d, P["T"][0][0], P["K"][0][0]); gl.arpeggio(P["T2"], [0, 1, 2, 3], 1, 74, 4, .5)
    s.melody = (sum((list(p) for p in P.values()), []), [vio, pno, sp])
    return s


def story_epilogue():
    """The Seam at rest: the title theme's harmony in glass and choir."""
    s = Song("story_epilogue", 70, intro=0, beats=24 * 4, title="Everyone You Weren't", rev=dict(rt=4.5), lufs=-18, tail=6)
    gl = s.track("glass", -1, rev=.5, dly=.25); ch = s.track("choir", -4, rev=.6, opts=dict(vowel="oo", att=.8, rel=1.5)); pd = s.track("pad", -5, rev=.4, opts=dict(cutoff=1400, att=1.5, rel=2)); hp = s.track("harp", -6, pan=-.3, rev=.4); vc = s.track("violin", -2, rev=.45, mono=True)
    p = Prog("Bm9:4 Gmaj9:4 Dadd9:4 A6:4 | Em9:4 Bm9:4 Gmaj9:4 A6:4 | Gmaj9:4 A6:4 F#m7:4 Bm9:4 | Em9:4 F#m7:4 Gmaj9:4 A6:4 | Bm9:4 Gmaj9:4 Dadd9:4 A6:4 | Em9:4 F#7sus4:4 Bm9:8", 0)
    pd.hold(p, 60, 4, .5); ch.hold(p[8:], 62, 3, .5); hp.arpeggio(p, [0, 1, 2, 3, 4, 3, 2, 1], .5, 57, 4, .5)
    gl.seq(0, "B4:1 C#5:1 D5:1 F#5:1 | E5:1 D5:1 A4:1 B4:1 | A4:1 D5:1 E5:1 F#5:1 | E5:4 | G5:2 F#5:1 D5:1 | F#5:2 D5:1 C#5:1 | B4:2 D5:2 | C#5:4", .6)
    vc.seq(32, "D5:2 F#5:1 B5:1 | A5:2 F#5:1 E5:1 | C#5:2 E5:2 | D5:4 | G5:2 B5:1 G5:1 | A5:2 E5:1 C#5:1 | D5:2 F#5:2 | E5:4 | D5:3 C#5:1 | B4:4 | A4:2 D5:2 | E5:4 | G5:2 F#5:1 E5:1 | E5:2 C#5:2 | B4:4", .5)
    s.melody = (list(p), [vc, gl])
    return s


def story_tender():
    """Who You Might Have Been: quiet conversations."""
    s = Song("story_tender", 72, intro=0, beats=24 * 4, title="Who You Might Have Been", air=3.5, rev=dict(rt=2.6), lufs=-19, tail=5)
    pno = s.track("piano", 0, rev=.3, opts=dict(soft=True)); st = s.track("strings", -7, rev=.4, opts=dict(att=.4, rel=.9)); ag = s.track("ac_guitar", -7, pan=-.3, rev=.2); vc = s.track("violin", -2, rev=.35, mono=True, opts=dict(vibd=.22)); bs = s.track("finger_bass", -9)
    p = Prog("Fadd9:4 C/E:4 Dm7:4 Bbmaj9:4 | F/A:4 Bbmaj9:4 Gm7:4 C7sus4:2 C:2 | Bbmaj9:4 C6:4 Am7:4 Dm9:4 | Gm7:4 A7/C#:4 Dm9:4 C6:4 | Fadd9:4 C/E:4 Dm7:4 Bbmaj9:4 | Gm7:4 C7sus4:4 Fadd9:8", 0)
    pno.arpeggio(p, [0, 1, 2, 3, 2, 1, 2, 3], .5, 54, 4, .38, 1.7); ag.arpeggio(p[8:], [0, 2, 3, 2], 1, 62, 4, .5, 1.5); st.hold(p[9:], 60, 4, .45); bassline(bs, p[9:], [(0, "R", 2.9, 1), (3, "5", .9, .6)])
    pno.seq(0, "F5:1 G5:.5 A5:.5 C6:2 | G5:1.5 E5:.5 C5:2 | D5:1 F5:1 A5:1 G5:1 | F5:3 D5:1 | C5:1 F5:1 A5:1.5 F5:.5 | D5:1 F5:1 C6:2 | Bb5:1 A5:.5 G5:.5 D5:1 F5:1 | F5:2 E5:2", .55, gate=1.25)
    vc.seq(32, "D5:1.5 F5:.5 A5:1.5 F5:.5 | G5:1.5 E5:.5 A5:2 | E5:1.5 G5:.5 C6:1 G5:1 | F5:1 E5:1 D5:2 | Bb5:1.5 A5:.5 G5:1 D5:1 | E5:1 G5:1 C#5:2 | F5:1 A5:1 E5:2 | G5:4", .6)
    pno.seq(64, "F5:1 G5:.5 A5:.5 C6:2 | G5:2 E5:1 C5:1 | D5:1 F5:1 C6:1 A5:1 | F5:2 D5:2 | Bb4:1 D5:1 F5:1 G5:1 | F5:2 G5:2 | F5:4", .55, gate=1.25)
    s.melody = (list(p), [vc, pno])
    return s


def story_tension():
    """White Gloves: the Partition Office's theme. Polite, ticking, wrong."""
    s = Song("story_tension", 90, intro=0, beats=24 * 4, title="White Gloves", rev=dict(rt=2.2), lufs=-18, tail=5)
    pz = s.track("pizz", -2, pan=-.25, rev=.25, jitter=2); cl = s.track("reed", -1, rev=.3, mono=True); st = s.track("strings", -6, rev=.35, opts=dict(trem=True, att=.3)); pno = s.track("piano", -3, pan=.15, rev=.3); d = s.drums(-5, rev=.2); bs = s.track("finger_bass", -5); vb = s.track("vibes", -6, pan=.3, rev=.35, dly=.15)
    p = Prog("Am:4 Ab:4 Am:4 E7/G#:4 | Am:4 F:4 Bm7b5:4 E7b9:4 | Dm:4 Am:4 Bb:4 E7:4 | F:4 Dm:4 Bm7b5:4 E7b9:4 | Am:4 Ab:4 Am:4 E7/G#:4 | Dm:4 E7b9:4 Am:8", 0)
    pz.arpeggio(p, [0, None, 2, None, 1, 3, None, 2], .5, 57, 3, .7); bassline(bs, p, [(0, "R", .4, 1), (1.5, "R", .4, .7), (3, "5", .4, .8)]); d.grid(0, "x.o.x.o.x.o.x.oo", "stick", .25, 24); d.grid(0, "x...............|............o...", "taiko", .25, 12, f=66)
    cl.seq(16, "E4:1.5 F4:.5 E4:1 C4:1 | A4:2 C5:1 A4:1 | B4:1.5 A4:.5 F4:1 D4:1 | E4:2 G#4:2 | A4:1.5! G#4:.5 A4:1 F4:1 | E4:2 C4:2 | D4:1 F4:1 Bb4:2! | G#4:3 r:1", .6)
    st.hold(p[8:], 60, 3, .5); vb.seq(48, "C5:2 A4:2 | D5:2 F5:2 | D5:1 F5:1 A5:2 | G#5:4 | E5:1 C5:1 A4:2 | Eb5:1 C5:1 Ab4:2 | E5:1 C5:1 A4:2 | D5:2 G#4:2 | F5:2 D5:2 | G#5:1 F5:1 D5:1 B4:1 | A4:4", .55)
    pno.seq(0, "A2+A3:3 r:1 | Ab2+Ab3:3 r:1 | A2+A3:3 r:1 | G#2+G#3:3 r:1", .5); pno.seq(64, "A2+A3:3 r:1 | Ab2+Ab3:3 r:1 | A2+A3:3 r:1 | G#2+G#3:3 r:1 | D3+D4:3 r:1 | E3+E4:3 r:1 | A2+A3:6 r:2", .55)
    s.melody = (list(p), [cl, vb])
    return s
