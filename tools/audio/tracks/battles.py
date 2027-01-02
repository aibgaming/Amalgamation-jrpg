"""Turn-based battle, real-time combat, bosses, victory, defeat."""
from .common import *


def battle():
    """Afterimage Step: acid-jazz funk in D minor. Carries the game's motif (D E F A | G F C D)."""
    s = Song("battle", 128, intro=4, beats=56 * 4, swing=.10, title="Afterimage Step", rev=dict(rt=1.5), lufs=-14.5)
    d = s.drums(2, rev=.07)
    bass = s.track("finger_bass", -1, opts=dict(slap=True), jitter=3, fx=lambda x: compress(x, -20, 4, .005, .1, 3))
    ep = s.track("rhodes", -9, pan=-.15, rev=.15, fx=phaser_wide)
    gtr = s.track("cl_guitar", -12, pan=.5, rev=.08, opts=dict(mute=True))
    wah = s.track("clav", -10, pan=-.55, rev=.06)
    org = s.track("organ", -1, pan=.05, rev=.16, dly=.10, mono=False)
    br = s.track("brass", -4, pan=.12, rev=.22, opts=dict(stab=True))
    st = s.track("strings", -9, rev=.3)
    vio = s.track("violin", 0.5, pan=-.08, rev=.28, dly=.14, mono=True)
    brl = s.track("brass", -3, pan=.1, rev=.22)
    lead = s.track("lead_guitar", 1, pan=.06, rev=.2, dly=.2, mono=True)
    b0 = 16
    A = "Dm9:4 Dm9:4 Bbmaj9:4 A7#9:4 | Dm9:4 G13:4 Bbmaj9:2 C9:2 A7#9:4 "
    B = "Gm9:4 C13:4 Fmaj9:4 Bbmaj9:4 | Em7b5:4 A7#9:4 Dm9:2 C9:2 Bbmaj9:2 A7#9:2 "
    C = "Bbmaj9:4 C9:4 Am7:4 Dm9:4 | Gm9:4 C13:4 Fmaj9:4 A7b9:4 | Bbmaj9:4 C9:4 Am7:4 D7#9:4 | Gm9:4 A7b9:4 Dm9:4 Dm9:4 "
    D = "Dm9:4 G13:4 Dm9:4 G13:4 | Bbmaj9:4 C9:4 Dm9:2 F6:2 A7#9:4 "
    form = {}
    at = b0
    for name, p in (("A1", A), ("A2", A), ("B", B), ("C", C), ("D", D), ("A3", A)):
        form[name] = Prog(p, at)
        at = form[name].end
    assert at == b0 + 56 * 4, at
    intro = Prog("Dm9:8 Dm9:8", 0)

    funk = [(0, "R", .5, 1.1), (.75, "R", .22, .7), (1, "8", .2, .95), (1.5, "7", .4, .8), (2, "5", .22, .75), (2.5, "R", .45, 1),
            (3.25, "5", .22, .7), (3.5, "a", .45, .9)]
    drivep = [(0, "R", .7, 1.1), (.75, "R", .25, .8), (1, "5", .45, .9), (1.5, "8", .45, 1), (2, "R", .7, 1), (2.75, "5", .25, .75),
              (3, "3", .45, .85), (3.5, "a", .45, .95)]
    solo = [(0, "R", .25, 1.1), (.5, "R", .22, .6), (.75, "8", .22, .9), (1.5, "R", .22, .8), (1.75, "7", .22, .8), (2, "8", .45, .9),
            (2.75, "5", .22, .7), (3, "7", .45, .9), (3.5, "a", .4, .9)]
    bassline(bass, intro[1:], funk)
    bass.seq(0, "D2:.5! r:.25 D2:.25 D3:.25_ r:1.25 C2:.5 D2:1! | r:4", .85)
    for k, pt in (("A1", funk), ("A2", funk), ("B", drivep), ("C", drivep), ("D", solo), ("A3", funk)):
        bassline(bass, form[k], pt)

    # drums
    d.grid(0, "X...........x.x.", "kick_acoustic"); crash(d, 0, 8, b0)
    d.grid(4, "x.x.x.x.xxxxXXXX", "snare", .25)
    kit(d, 8, 2, "X..x..x...X..x..", "....X.......X...", "x.o.x.o.x.o.x.oo", ".g.....g.g.....g")
    for k, n in (("A1", 8), ("A2", 8), ("A3", 8)):
        t = form[k][0][0]
        kit(d, t, n, "X..x..x...X..x.. X..x..xx..X.....", "....X.......X...", "xoxoxoxoxoxoxoxo", ".g.....g.g.....g", "..............x. ................")
    t = form["B"][0][0]
    kit(d, t, 8, "X.....x.x.x.....", "....X.......X..g", "", ".......g.g......", "", "x.o.x.oox.o.x.oo")
    t = form["C"][0][0]
    kit(d, t, 16, "X.x...x.X.x...x. X.x...x.X.xx..x.", "....X.......X...", "", ".......g.......g", "x.x.x.x.x.x.x.x.")
    d.grid(t, "x...x...x...x...", "tamb", .25, 16)
    crash(d, form["A2"][0][0], t, t + 16, t + 32, t + 48, form["D"][0][0], form["A3"][0][0])
    t = form["D"][0][0]
    kit(d, t, 8, "X..x..x...X..x..", "....X.......X...", "xoxoxoxoxoxoxoxo", ".g.....g.g.g...g")
    d.grid(t, "..o.o.x...o.x.o.", "conga", .25, 8, f=230); d.grid(t, "x.......o.......", "conga", .25, 8, f=165)
    for k, kd in (("A2", 0), ("B", 1), ("C", 2), ("D", 1), ("A3", 2)):
        fill(d, form[k][0][0], kd)
    fill(d, form["C"][8][0], 1)
    d.grid(form["C"][0][0] - 2, "X", "riser", t=.93)

    # comping
    epr = [(0, .6, 1), (.75, .2, .7), (1.5, .9, .95), (2.75, .2, .6), (3.5, .4, .85)]
    for k in ("A1", "A2", "B", "A3", "D"):
        ep.comp(form[k], epr, 62, 4, .62)
    ep.hold(form["C"], 62, 4, .55, .97)
    ep.comp(intro[1:], epr, 62, 4, .6)
    scr = [(.25, .1, .6), (.5, .1, .9), (1.25, .1, .6), (1.5, .1, .8), (2.25, .1, .6), (2.5, .1, .95), (2.75, .1, .6), (3.25, .1, .7), (3.5, .1, .9)]
    for k in ("A2", "B", "C", "A3"):
        gtr.comp(form[k], scr, 69, 3, .7)
    wahr = [(0, .2, 1), (.75, .12, .7), (1.25, .12, .8), (1.75, .12, .7), (2.5, .25, 1), (3, .12, .6), (3.25, .12, .7)]
    wah.comp(intro, wahr, 57, 3, .8)
    for k in ("A1", "A2", "A3", "D"):
        wah.comp(form[k], wahr, 57, 3, .72)

    # A theme on organ
    def theme(at, tr, vel, trk):
        trk.seq(at, "r:.5 D5:.5 E5:.5 F5:.5 A5:1.5 G5:.5 | F5:.75 G5:.75 F5:.5 C5:.5 D5:1.5!"
                    "| r:.5 D5:.5 F5:.5 A5:.5 C6:1! A5:.5 G5:.5 | A5:.75 G5:.75 E5:.5 C#5:1 E5:.5 r:.5"
                    "| r:.5 D5:.5 E5:.5 F5:.5 A5:1 C6:.5! A5:.5 | B5:.75! A5:.75 G5:.5 E5:1 F5:.5 G5:.5"
                    "| A5:.75 F5:.75 D5:.5 G5:.75 E5:.75 C5:.5 | C#5:.5 E5:.5 G5:.5 Bb5:.5! A5:1.5 r:.5", vel, tr=tr)
    theme(form["A1"][0][0], 0, .72, org)
    theme(form["A2"][0][0], 0, .78, org)
    theme(form["A2"][0][0], -12, .5, brl)
    theme(form["A3"][0][0], 0, .8, org)
    theme(form["A3"][0][0], 0, .55, vio)
    stabs = "r:1.5 X:.25! r:1.75 X:.25 r:.25"
    for k in ("A2", "A3"):
        br.comp(form[k], [(1.5, .22, 1), (3.5, .3, .9)], 65, 3, .7)
    # B: strings answer, brass pushes
    t = form["B"][0][0]
    vio.seq(t, "r:1 D5:.5 G5:.5 Bb5:1.5! A5:.5 | G5:.75 E5:.75 D5:.5 E5:2 | r:1 C5:.5 F5:.5 A5:1.5! G5:.5 | F5:.75 D5:.75 C5:.5 D5:2"
               "| r:1 E5:.5 G5:.5 Bb5:1 D6:1! | C#6:.75 Bb5:.75 A5:.5 G5:.5 E5:.5 C#5:1 | D5:.5 E5:.5 F5:.5 A5:.5 G5:1 E5:1 | F5:1 A5:1 G5:.5 C#5:.5 E5:1!", .72)
    st.hold(form["B"], 64, 4, .5)
    br.comp(form["B"], [(0, .25, 1), (.75, .25, .8)], 65, 3, .68, every=8)
    # C: big chorus
    t = form["C"][0][0]
    mel = ("D5:1.5 F5:.5 A5:1.5! F5:.5 | G5:1.5 E5:.5 G5:1 Bb5:1 | A5:1.5! G5:.5 E5:1 C5:1 | D5:.5 E5:.5 F5:.5 A5:2.5!"
           "| Bb5:1.5! A5:.5 G5:1 F5:1 | E5:1.5 G5:.5 A5:1 Bb5:1 | C6:1.5! A5:.5 G5:1 A5:1 | Bb5:.75 A5:.75 G5:.5 E5:.5 C#5:.5 E5:1"
           "| D5:.5 F5:.5 A5:.5 D6:1.5! C6:.5 A5:.5 | Bb5:1 G5:1 E5:.5 G5:.5 C6:1! | C6:1.5 A5:.5 E5:1 G5:1 | F#5:.5 A5:.5 C6:.5 F6:1! D6:.5 C6:1"
           "| Bb5:.75! A5:.75 G5:.5 F5:.5 G5:.5 A5:.5 Bb5:.5 | C#6:1! Bb5:.5 A5:.5 G5:.5 E5:.5 C#5:1 | D5:.5 E5:.5 F5:.5 A5:.5 G5:.75 F5:.75 C5:.5 | D5:3! r:1")
    vio.seq(t, mel, .82)
    brl.seq(t, mel, .68, tr=-12)
    st.hold(form["C"], 66, 4, .6)
    br.comp(form["C"][8:], [(2.5, .2, .8), (3, .2, .7), (3.5, .25, 1)], 65, 3, .6, every=8, offset=0)
    # D: guitar solo
    t = form["D"][0][0]
    lead.seq(t, "r:.5 A4:.5~ D5:1! C5:.25 D5:.25 F5:.5~ G5:1 | F5:.25 G5:.25 F5:.25 D5:.25 E5:.5 D5:.5 B4:1! r:1"
                "| r:.5 D5:.25 F5:.25 G5:.5~ A5:1! C6:.5 A5:.5 G5:.5 | B5:.5~ A5:.5 G5:.5 F5:.5 D5:.5 E5:.5 D5:1"
                "| F5:.5~ A5:.5 C6:.5 D6:1.5! C6:.5 A5:.5 | Bb5:.5 G5:.5 E5:.5 G5:.5 C6:.5~ D6:1.5! | D6:.25 C6:.25 A5:.25 G5:.25 F5:.25 G5:.25 A5:.25 C6:.25 A5:.5 F5:.5 D5:.5 C5:.5"
                "| C#5:.25 E5:.25 G5:.25 A5:.25 C6:.5 Bb5:.5 A5:1.5! r:.5", .8)
    st.hold(form["D"][4:], 64, 4, .5)
    # intro hit
    br.seq(0, "A4+D5+F5:.5! r:2 C5+E5+G5:.5 A4+D5+F5:1!", .8)
    br.seq(8, "r:1.5 A4+D5+F5:.25! r:5.75", .7)
    st.seq(4, "D5:.5 E5:.5 F5:.5 A5:.5 G5:.5 F5:.5 C5:.5 C#5:.5", .7); st.seq(4, "D6:.5 E6:.5 F6:.5 A6:.5 G6:.5 F6:.5 C6:.5 C#6:.5", .5)
    s.melody = (sum((list(p) for p in form.values()), []), [vio, org, lead])
    return s


def combat():
    """Cut to the Quick: field combat, 168 bpm drum-and-bass rock in E minor. Renders calm and full layers."""
    s = Song("combat", 168, intro=4, beats=56 * 4, title="Cut to the Quick", rev=dict(rt=1.3), lufs=-14.5)
    d = s.drums(2, rev=.06); hats = s.drums(-6, rev=.05)
    bass = s.track("reese", -1, opts=dict(cutoff=900), jitter=0)
    pulse_ = s.track("arp", -8, pan=-.3, rev=.12, dly=.18, opts=dict(cutoff=2600, dec=.1), jitter=0)
    gt = s.track("power_guitar", -3, jitter=2)
    st = s.track("strings", -7, rev=.25)
    sp = s.track("spicc", -6, pan=.2, rev=.2)
    lead = s.track("violin", 1, pan=-.05, rev=.25, dly=.12, mono=True)
    syn = s.track("synth_lead", -1, pan=.08, rev=.15, dly=.2, mono=True)
    br = s.track("brass", -5, rev=.2, opts=dict(stab=True))
    A = "Em9:8 Cmaj9:8 Am9:8 B7#9:8 "
    B = "Cmaj9:4 D6:4 Bm7:4 Em9:4 | Am9:4 D9:4 Gmaj9:4 B7b9:4 | Cmaj9:4 D6:4 B7/D#:4 Em9:4 | Am9:4 B7#9:4 Em9:8 "
    C = "Em:4 G:4 D:4 A:4 | Em:4 G:4 C:4 B:4 "
    P = {}; at = 16
    for k, p in (("A1", A), ("A2", A), ("B1", B), ("C", C), ("B2", B)):
        P[k] = Prog(p, at); at = P[k].end
    assert at == 16 + 224, at
    I0 = Prog("Em9:16", 0)
    rb = [(0, "R", 1.4, 1), (1.5, "R", .9, .9), (2.5, "8", .4, .9), (3, "7", .45, .85), (3.5, "5", .45, .85), (4, "R", 2.4, 1), (6.5, "R", .45, .8), (7, "5", .45, .8), (7.5, "a", .45, .9)]
    rr = [(i * .5, "R" if i != 7 else "a", .46, 1 if i % 2 == 0 else .8) for i in range(8)]
    for k in ("A1", "A2"): bassline(bass, P[k], rb, 8)
    for k in ("B1", "B2", "C"): bassline(bass, P[k], rr)
    bassline(bass, Prog("Em9:8", 8), rb, 8)
    brk = "X.....x.....x..."
    sn = "....X..g.g..X..g"
    kit(d, 8, 2, brk + "X.x...x.....x...", sn, "")
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        if k == "C":
            kit(d, t, n, "X...x...X.x.x...", "........X.......", "")
        else:
            kit(d, t, n, "X...x.....x..... X.x.......x..x..", "....X..g.g..X..g ....X..g.g..X.xx")
        crash(d, t); fill(d, t, 2 if k != "C" else 1)
    crash(d, P["B1"][8][0], P["B2"][8][0], P["C"][4][0])
    hats.grid(0, "x.o.x.o.x.o.x.o.", "hat", .25, 4)
    for k in P:
        hats.grid(P[k][0][0], "x.oox.oox.oox.oo" if k[0] == "A" else "x.x.x.x.x.x.x.x.", "hat" if k[0] == "A" else "ride", .25, int((P[k].end - P[k][0][0]) / 4))
    d.grid(12, "X", "riser", t=1.42)
    pulse_.arpeggio(I0, [0, 2, 4, 3, 5, 3, 4, 2], .25, 64, 4, .7)
    for k in P:
        pulse_.arpeggio(P[k], [0, 2, 4, 3, 5, 3, 4, 2], .25, 64, 4, .65)
    # guitars: gallop in A2, sustained in B, chug in C
    def chug(p, rh):
        for st0, sym, L in p:
            r = 40 + (chord(sym)[0] - 4) % 12
            for o in range(int(L // 4)):
                for b, dd, mu in rh:
                    gt.note(st0 + o * 4 + b, r, dd, .8 if mu else .95, mute=mu)
    chug(P["A2"], [(0, .9, False)] + [(x, .22, True) for x in (1, 1.25, 1.5, 2, 2.5, 2.75, 3, 3.5)])
    chug(P["B1"], [(0, 1.9, False), (2, 1.4, False), (3.5, .45, False)]); chug(P["B2"], [(0, 1.9, False), (2, 1.4, False), (3.5, .45, False)])
    chug(P["C"], [(x, .22, True) for x in (0, .5, .75, 1, 1.5, 2, 2.5, 2.75)] + [(3, .9, False)])
    chug(Prog("Em9:8", 8), [(0, 3.9, False)])
    for k in ("A1", "A2"): st.hold(P[k], 64, 4, .5)
    for k in ("B1", "B2"): st.hold(P[k], 67, 4, .6)
    # theme: motif in E  (E F# G B | A G D E) pushed across the bar
    t = P["A1"][0][0]
    th = ("E5:1.5 F#5:.5 G5:1 B5:2.5! A5:.5 G5:1 D5:1 | E5:3 r:1 G5:1.5 D5:.5 E5:2 | C5:1.5 E5:.5 G5:1 C6:2.5! B5:.5 A5:1 G5:1 | A5:3 r:.5 G5:.5 F#5:1.5! D#5:.5 B4:1 F#5:1")
    syn.seq(t, th, .7)
    syn.seq(P["A2"][0][0], th, .78); lead.seq(P["A2"][0][0], th, .6, tr=12)
    br.comp(P["A2"], [(0, .3, 1), (1.5, .3, .8), (6, .3, .8), (7.5, .3, 1)], 64, 3, .7, every=8)
    hook = ("G5:1.5! E5:.5 G5:1 B5:1 | A5:1.5 F#5:.5 A5:1 D6:1! | F#5:1 A5:.5 B5:1.5! A5:.5 F#5:.5 | E5:.5 F#5:.5 G5:.5 B5:2.5!"
            "| C6:1.5! B5:.5 A5:1 G5:1 | F#5:1.5 A5:.5 C6:1 D6:1 | B5:2! A5:.5 B5:.5 D6:1 | C6:.75 B5:.75 A5:.5 F#5:.5 D#5:.5 F#5:1"
            "| G5:1.5! E5:.5 G5:.5 B5:.5 E6:1! | D6:1.5 B5:.5 A5:1 F#5:1 | D#6:1.5! B5:.5 A5:1 F#5:1 | G5:.5 F#5:.5 E5:.5 G5:.5 B5:2!"
            "| C6:.75! B5:.75 A5:.5 G5:.5 A5:.5 B5:.5 C6:.5 | D#6:1! C6:.5 A5:.5 F#5:.5 A5:.5 B5:1 | E5:.5 F#5:.5 G5:.5 B5:.5 A5:.75 G5:.75 D5:.5 | E5:3.5! r:.5")
    lead.seq(P["B1"][0][0], hook, .8)
    lead.seq(P["B2"][0][0], hook, .85); syn.seq(P["B2"][0][0], hook, .6, tr=-12)
    t = P["C"][0][0]
    sp.arpeggio(P["C"], [0, 1, 2, 3, 2, 1, 2, 4], .5, 67, 3, .8)
    br.seq(t, "r:3 B4+E5+G5:.9! | r:3 B4+D5+G5:.9! | r:3 A4+D5+F#5:.9! | r:3 A4+C#5+E5:.9! | r:3 B4+E5+G5:.9! | r:3 B4+D5+G5:.9! | r:3 C5+E5+G5:.9! | B4+D#5+F#5:.45! r:.55 B4+D#5+F#5:.45! r:.55 B4+D#5+F#5:1.9!", .8)
    syn.seq(t + 16, "E5:.25 G5:.25 B5:.25 E6:.25 D6:.5 B5:.5 G5:.5 A5:.5 B5:1! | D6:.5 B5:.5 G5:.5 D5:.5 G5:.5 A5:.5 B5:1! | C6:.25 B5:.25 G5:.25 E5:.25 G5:.5 C6:.5 E6:1! D6:.5 C6:.5 | B5:1 F#5:1 D#5:1 B4:1", .75)
    sp.comp(I0, [(0, .1, 1), (.5, .1, .7), (.75, .1, .7), (1.5, .1, .9), (2, .1, .7), (2.75, .1, .8), (3.5, .1, .9)], 64, 3, .7)
    full = {id(x) for x in (gt, lead, syn, br)}
    s.layers = {"": None, "_calm": lambda tr: id(tr) not in full and tr is not d}
    s.melody = (sum((list(p) for p in P.values()), []), [lead, syn])
    return s


def battle_advantage():
    """First Strike: the battle theme's chorus flipped to a faster, brighter funk for air-stun openings."""
    s = Song("battle_advantage", 144, intro=2, beats=40 * 4, swing=.06, title="First Strike", rev=dict(rt=1.4), lufs=-14.5)
    d = s.drums(2, rev=.06)
    bass = s.track("finger_bass", -1, opts=dict(slap=True, bright=.4), jitter=3, fx=lambda x: compress(x, -20, 4, .005, .1, 3))
    ep = s.track("rhodes", -9, pan=-.2, rev=.12, fx=phaser_wide)
    wah = s.track("cl_guitar", -9, pan=.5, rev=.06, opts=dict(mute=True, wah=1))
    br = s.track("brass", -1.5, rev=.2, opts=dict(stab=True))
    org = s.track("organ", -3, pan=-.1, rev=.15, dly=.1)
    vio = s.track("violin", 0, pan=.06, rev=.25, dly=.12, mono=True)
    st = s.track("strings", -9, rev=.28)
    syn = s.track("synth_lead", -2, pan=.1, rev=.15, dly=.18, mono=True)
    A = "Gm9:4 C13:4 Gm9:4 C13:4 | Ebmaj9:4 F13:4 Gm9:2 F9:2 D7#9:4 "
    C = "Ebmaj9:4 F9:4 Dm7:4 Gm9:4 | Cm9:4 F13:4 Bbmaj9:4 D7b9:4 | Ebmaj9:4 F9:4 D7#9:4 Gm9:4 | Cm9:4 D7b9:4 Gm9:4 Gm9:4 "
    P = {}; at = 8
    for k, p in (("A1", A), ("C", C), ("A2", A), ("S", "Gm9:8 C13:8 Ebmaj9:8 D7#9:8 ")):
        P[k] = Prog(p, at); at = P[k].end
    assert at == 8 + 160, at
    fk = [(0, "R", .25, 1.1), (.5, "8", .22, .9), (.75, "R", .22, .7), (1.5, "7", .22, .8), (1.75, "8", .3, 1), (2.5, "R", .22, .8), (2.75, "5", .22, .8), (3, "7", .25, .9), (3.5, "a", .4, .95)]
    wk = [(0, "R", .9, 1), (1, "8", .45, .9), (1.5, "5", .45, .8), (2, "R", .7, 1), (2.75, "8", .22, .8), (3, "5", .45, .85), (3.5, "a", .45, .9)]
    for k in P: bassline(bass, P[k], wk if k == "C" else fk)
    br.seq(0, "G4+Bb4+D5:.4! r:.1 G4+Bb4+D5:.25 A4+C5+Eb5:.5! r:.25 Bb4+D5+F5:1! r:1.5 | G4+Bb4+D5:.5 A4+C5+F5:.5 Bb4+D5+G5:.5! C5+F#5+A5:1.5! r:1", .8)
    bass.seq(0, "G1:.4! r:.1 G1:.25 C2:.5 r:.25 D2:1 r:1.5 | G1:.5 F2:.5 G2:.5 D2:1.5! r:1", .9)
    d.grid(0, "X.x.X...X.......", "kick_acoustic"); d.grid(4, "x.x.X.x.X..gxxXX", "snare")
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        kit(d, t, n, "X..x....X.x...x. X..x..x.X.....x." if k != "C" else "X.x...x.X..x..x.", "....X..g.g..X...", "xoxoxoxoxoxoxoxo" if k != "C" else "", "", "..............x. ................" if k != "C" else "", "x.x.x.x.x.x.x.x." if k == "C" else "")
        crash(d, t); fill(d, t, 2)
        d.grid(t, "x.oxx.oxx.oxx.ox", "tamb", .25, n)
        ep.comp(P[k], [(0, .5, 1), (1.5, .4, .9), (2.75, .5, .8)], 64, 4, .6)
        wah.comp(P[k], [(x / 4, .12, v) for x, v in zip((0, 1, 3, 4, 6, 7, 9, 10, 12, 14, 15), (1, .6, .8, 1, .7, .9, .6, 1, .8, 1, .6))], 67, 3, .75)
    a = ("r:.5 G5:.5 A5:.5 Bb5:.5 D6:1! C6:.5 Bb5:.5 | A5:.75 Bb5:.75 G5:.5 E5:1 G5:1 | r:.5 G5:.5 A5:.5 Bb5:.5 D6:.75! F6:.75 D6:.5 | E6:.75 D6:.75 C6:.5 A5:1.5 r:.5"
         "| G5:.5 Bb5:.5 D6:.5 Eb6:1.5! D6:.5 Bb5:.5 | C6:1 A5:.5 C6:.5 D6:1 C6:1 | Bb5:.75 A5:.75 G5:.5 A5:.75 C6:.75 F5:.5 | F#5:.5 A5:.5 C6:.5 D6:1.5! r:1")
    org.seq(P["A1"][0][0], a, .75); br.seq(P["A1"][0][0], "r:3 Bb4+D5+G5:.2! r:.55 Bb4+D5+G5:.25 | r:4 | r:3 Bb4+D5+G5:.2! r:.55 Bb4+D5+G5:.25 | r:4", .75)
    org.seq(P["A2"][0][0], a, .8); vio.seq(P["A2"][0][0], a, .6)
    c = ("G5:1.5 Bb5:.5 D6:1.5! Bb5:.5 | C6:1.5 A5:.5 C6:1 Eb6:1 | D6:1.5! C6:.5 A5:1 F5:1 | G5:.5 A5:.5 Bb5:.5 D6:2.5!"
         "| Eb6:1.5! D6:.5 C6:1 Bb5:1 | A5:1.5 C6:.5 D6:1 Eb6:1 | F6:1.5! D6:.5 C6:1 D6:1 | Eb6:.75 D6:.75 C6:.5 A5:.5 F#5:.5 A5:1"
         "| G5:.5 Bb5:.5 D6:.5 G6:1.5! F6:.5 D6:.5 | Eb6:1 C6:1 A5:.5 C6:.5 F6:1! | F#6:1.5! D6:.5 C6:1 A5:1 | Bb5:.5 D6:.5 G6:1 F6:1 D6:1"
         "| Eb6:.75! D6:.75 C6:.5 Bb5:.5 C6:.5 D6:.5 Eb6:.5 | F#6:1! Eb6:.5 D6:.5 C6:.5 A5:.5 F#5:1 | G5:.5 A5:.5 Bb5:.5 D6:.5 C6:.75 Bb5:.75 F5:.5 | G5:3! r:1")
    vio.seq(P["C"][0][0], c, .85); br.seq(P["C"][0][0], c, .6, tr=-12)
    st.hold(P["C"], 67, 4, .6); st.hold(P["A2"], 66, 4, .5)
    syn.seq(P["S"][0][0], "G5:.25 A5:.25 Bb5:.25 D6:.25 r:.5 F5:.5~ G5:1! r:.5 D5:.5 | F5:.5 G5:.25 F5:.25 D5:.5 C5:.5 D5:1.5 r:.5 | E5:.5 G5:.5 A5:.5 C6:.5~ D6:1! C6:.5 A5:.5 | G5:.25 A5:.25 G5:.25 E5:.25 C5:.5 E5:.5 G5:1 r:1"
            "| Bb5:.5 D6:.5 F6:.5 G6:1.5! F6:.5 D6:.5 | Bb5:.25 C6:.25 D6:.25 F6:.25 D6:.5 Bb5:.5 G5:1 Bb5:1 | A5:.5 C6:.5 F6:.5~ F#6:1.5! D6:1 | C6:.25 A5:.25 F#5:.25 D5:.25 F#5:.25 A5:.25 C6:.25 D6:.25 F#6:1.5! r:.5", .8)
    st.hold(P["S"][2:], 66, 4, .55)
    s.melody = (sum((list(p) for p in P.values()), []), [vio, org, syn])
    return s


def boss():
    """Leftover Giants: chanting choir, orchestra and rock band in C minor, for the city bosses."""
    s = Song("boss", 152, intro=8, beats=56 * 4, title="Leftover Giants", air=5, rev=dict(rt=2.4, tone=4200), lufs=-14.0)
    d = s.drums(1.5, rev=.1); tk = s.drums(-2, rev=.25)
    bass = s.track("finger_bass", -3, opts=dict(bright=.5), jitter=2)
    gt = s.track("power_guitar", -3, jitter=2)
    low = s.track("strings", -4, rev=.25, opts=dict(att=.03, rel=.15))
    sp = s.track("spicc", -4, pan=-.2, rev=.2)
    ch = s.track("chant", -1, rev=.4); cl = s.track("choir", -3, rev=.45)
    br = s.track("brass", -2, rev=.28); vio = s.track("violin", 0, rev=.3, dly=.1, mono=True)
    org = s.track("organ", -9, rev=.3, opts=dict(bars=(8, 8, 8, 8, 0, 6, 0, 0, 4), perc=0, fast=False))
    bl = s.track("bell", -8, rev=.5)
    A = "Cm:8 Ab:8 Fm:8 G:8 | Cm:8 Db:8 Fm:4 Ab:4 G7b9:8 "
    B = "Abmaj7:4 Bb:4 Gm7:4 Cm:4 | Fm7:4 Bb7:4 Ebmaj7:4 G7/B:4 | Abmaj7:4 Bb:4 G7/B:4 Cm:4 | Db:4 Fm7:4 G7b9:8 "
    C = "Cm:8 Cm:8 Db:8 G:8 "
    P = {}; at = 32
    for k, p in (("A1", A), ("B1", B), ("C", C), ("B2", B)):
        P[k] = Prog(p, at); at = P[k].end
    s.L = at - 32
    assert s.L == 64 + 64 + 32 + 64, s.L
    # intro: bells, chant, build
    bl.seq(0, "C4+C5:4! G4:4 C4+Eb5:4! G4+D5:4", .8)
    ch.seq(16, "C4+G4+C5:.5! C4+G4+C5:.5 r:.5 C4+G4+C5:.5 Eb4+G4+Eb5:1! D4+G4+D5:1 | C4+G4+C5:.5! C4+G4+C5:.5 r:.5 C4+G4+C5:.5 Ab3+Eb4+C5:1! B3+G4+B4:1 | C4+G4+C5:.5! C4+G4+C5:.5 r:.5 C4+G4+C5:.5 Eb4+G4+Eb5:1! F4+Ab4+F5:1 | G4+B4+G5:2! r:2", .8)
    low.seq(0, "C2+C3:8 C2+C3:8 C2+C3:8 Ab1+Ab2:4 G1+G2:4", .65)
    tk.grid(8, "x.......x.......|x.....x.x.x.x.x.", "taiko"); tk.grid(16, "X..x..x.X..x..x.", "taiko", .25, 3); tk.grid(28, "XxxxXxxxXXXXXXXX", "taiko")
    d.grid(28, "X", "riser", t=1.55)
    ost = [0, 1, 2, 1, 3, 1, 2, 1]
    sp.arpeggio(Prog("Cm:16", 16), ost, .5, 62, 3, .7)
    gal = [(0, .9, False), (1, .22, True), (1.25, .22, True), (1.5, .22, True), (2, .45, False), (2.5, .22, True), (2.75, .22, True), (3, .22, True), (3.25, .22, True), (3.5, .45, False)]
    sus = [(0, 1.9, False), (2, .9, False), (3, .45, True), (3.5, .45, True)]
    brk = [(0, .22, True), (.75, .22, True), (1.5, .22, True), (2, .22, True), (2.75, .22, True), (3.25, .22, True), (3.5, .45, False)]
    for k in P:
        rh = {"A": gal, "B": sus, "C": brk}[k[0]]
        for t0, sym, L in P[k]:
            r = 36 + chord(sym)[0] % 12
            r = r if r <= 44 else r - 12
            for o in range(int(L // 4)):
                for b, dd, mu in rh:
                    gt.note(t0 + o * 4 + b, r, dd, .95 if not mu else .8, mute=mu)
                    bass.note(t0 + o * 4 + b, r - 12 if r - 12 >= 28 else r, dd, .85)
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        if k[0] == "A": kit(d, t, n, "X.xxX.xxX.xxX.xx", "....X.......X...", "x...x...x...x...", kick="kick")
        elif k[0] == "B": kit(d, t, n, "X...x.x.X.x...x.", "....X.......X..g", "", r="x.x.x.x.x.x.x.x.", kick="kick")
        else: kit(d, t, n, "X..x..X.X..x.xX.", "............X...", "", kick="kick"); tk.grid(t, "X..x..x.X..x.x..", "taiko", .25, n)
        crash(d, t, *(t + i for i in range(32, int(P[k].end - t), 32))); fill(d, t, 1)
        d.grid(t, "x.......", "china" if k == "C" else "crash", .5, 1)
    for k in ("A1", "C"): sp.arpeggio(P[k], ost, .5, 63, 3, .75)
    for k in ("B1", "B2"):
        cl.hold(P[k], 63, 4, .65); org.hold(P[k], 60, 4, .6); sp.arpeggio(P[k], [0, 2, 1, 2, 3, 2, 1, 2], .25 if k == "B2" else .5, 67, 3, .6)
    org.hold(P["A1"], 57, 3, .5)
    br.seq(P["A1"][0][0], "C4:1.5! D4:.5 Eb4:1 G4:3 F4:1 Eb4:1 | C5:2! Bb4:1 Ab4:2 G4:1 Eb4:2 | F4:1.5! G4:.5 Ab4:1 C5:3! Bb4:1 Ab4:1 | G4:4! B4:2 D5:2"
           "| C5:1.5! D5:.5 Eb5:1 G5:3! F5:1 Eb5:1 | F5:2 Db5:1 Ab4:2 Db5:1 F5:2 | Ab5:1.5! G5:.5 F5:2 | Eb5:1.5 D5:.5 C5:2 | B4:2 D5:2 F5:2 Ab5:2!", .8)
    hits = "C4+G4+C5:.45! r:1.05 C4+G4+C5:.45 r:.05 Eb4+G4+Eb5:.45! r:1.55 | r:4"
    for o in range(0, 64, 16): ch.seq(P["A1"][0][0] + o + 4, "r:1 X".replace("X", "G4+C5:.45! r:.05 G4+C5:.45 r:.05 G4+Eb5:.45!") if o % 32 == 0 else "r:1 Ab4+C5:.45! r:.05 Ab4+C5:.45 r:.05 Ab4+F5:.45!", .8)
    m = ("C5:1.5! Eb5:.5 G5:1.5! Eb5:.5 | F5:1.5 D5:.5 F5:1 Bb5:1! | G5:1.5 F5:.5 D5:1 Bb4:1 | C5:.5 D5:.5 Eb5:.5 G5:2.5!"
         "| Ab5:1.5! G5:.5 F5:1 Eb5:1 | D5:1.5 F5:.5 Ab5:1 Bb5:1 | G5:1.5 Bb5:.5 D6:1! Bb5:1 | F5:.75 G5:.75 B5:.5 D6:1! B5:1"
         "| C6:1.5! G5:.5 Eb5:1 G5:1 | Bb5:1.5 F5:.5 D5:1 F5:1 | D6:1.5! B5:.5 G5:1 F5:1 | Eb5:.5 F5:.5 G5:.5 C6:2.5!"
         "| Db6:1.5! Ab5:.5 F5:1 Ab5:1 | C6:1.5 Ab5:.5 F5:1 Ab5:1 | B5:2! Ab5:1 F5:1 | D5:1 F5:1 G5:1 B5:1")
    vio.seq(P["B1"][0][0], m, .82); vio.seq(P["B2"][0][0], m, .88); br.seq(P["B2"][0][0], m, .7, tr=-12)
    t = P["C"][0][0]
    ch.seq(t, "G4+C5:.45! r:.3 G4+C5:.45 r:.3 G4+C5:.45 r:.05 G4+Eb5:.95! G4+D5:.95 | r:4 | G4+C5:.45! r:.3 G4+C5:.45 r:.3 G4+C5:.45 r:.05 G4+Eb5:.95! G4+F5:.95 | r:4"
               "| Ab4+Db5:.45! r:.3 Ab4+Db5:.45 r:.3 Ab4+Db5:.45 r:.05 Ab4+F5:.95! Ab4+Eb5:.95 | r:4 | G4+B4:.45! r:.3 G4+B4:.45 r:.3 G4+D5:.45 r:.05 G4+F5:1.9! | G4+B4+D5:3.5!", .9)
    bl.seq(t, "C5:8! C5:8 Db5:8! G4:8", .8)
    vio.seq(t + 4, "G5:.25 C6:.25 Eb6:.25 D6:.25 C6:.25 G5:.25 Eb5:.25 G5:.25 C6:2! | r:4 | G5:.25 C6:.25 Eb6:.25 G6:.25 F6:.25 Eb6:.25 D6:.25 B5:.25 C6:2! | r:4 | F5:.25 Ab5:.25 Db6:.25 F6:.25 Eb6:.25 Db6:.25 Ab5:.25 F5:.25 Db6:2!", .8)
    low.hold(P["C"], 48, 3, .6)
    s.melody = (sum((list(p) for p in P.values()), []), [vio, br])
    return s


def boss_ovi():
    """The One Who Came Whole: Ivo's duel with his counterpart. The battle theme's motif turned upside down."""
    s = Song("boss_ovi", 174, intro=8, beats=56 * 4, title="The One Who Came Whole", rev=dict(rt=2.0), lufs=-14.3)
    d = s.drums(1.5, rev=.07)
    bass = s.track("reese", -1, opts=dict(cutoff=1100, lfo=.7), jitter=0)
    pno = s.track("piano", -2, rev=.25, dly=.08)
    ss = s.track("supersaw", -6, rev=.2, duck=.5, jitter=0)
    gt = s.track("power_guitar", -5, jitter=2)
    vio = s.track("violin", 0.5, rev=.28, dly=.12, mono=True); syn = s.track("synth_lead", -1, pan=.1, rev=.2, dly=.2, mono=True, opts=dict(wave="saw"))
    ch = s.track("choir", -6, rev=.4, opts=dict(vowel="oh")); ar = s.track("arp", -8, pan=.3, rev=.15, dly=.2, jitter=0)
    gl = s.track("glass", -7, pan=-.3, rev=.4)
    A = "Bm9:8 Gmaj9:8 Em9:8 F#7#9:8 "
    B = "Gmaj9:4 A6:4 F#m7:4 Bm9:4 | Em9:4 A9:4 Dmaj9:4 F#7b9:4 | Gmaj9:4 A6:4 F#7/A#:4 Bm9:4 | Em9:4 F#7b9:4 Bm9:8 "
    C = "Bm9:16 Gmaj9:8 F#7#9:8 "
    P = {}; at = 32
    for k, p in (("A1", A), ("B1", B), ("C", C), ("A2", A), ("B2", B)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 32 == 224, at
    # inverted motif: D5 C#5 B4 G4 | A4 B4 E5 D5 ... intro piano alone
    inv = "F#5:1.5 E5:.5 D5:1 B4:2 C#5:1 D5:1 G5:1 | F#5:4 r:1 D5:1 E5:1 F#5:1 | G5:1.5 F#5:.5 E5:1 B4:2 D5:1 E5:1 A5:1 | A#5:3 G5:1 F#5:2 C#5:2"
    pno.seq(0, inv, .6, gate=1.3); pno.arpeggio(Prog("Bm9:8 Gmaj9:8 Em9:8 F#7#9:8", 0), [0, 1, 2, 3, 2, 1, 2, 3], .5, 54, 4, .4, 2)
    d.grid(28, "X", "riser", t=1.35); d.grid(24, "x...x...x...x...|x.x.x.x.xxxxXXXX", "snare")
    r1 = [(0, "R", 1.4, 1), (1.5, "R", 1.4, .9), (3, "5", .9, .85), (4, "R", 1.4, 1), (5.5, "8", .9, .9), (6.5, "7", .45, .85), (7, "5", .45, .85), (7.5, "a", .45, .9)]
    r2 = [(i * .5, "R" if i != 7 else "a", .46, 1 if i % 2 == 0 else .8) for i in range(8)]
    for k in P:
        bassline(bass, P[k], r1 if k[0] in "AC" else r2, 8 if k[0] in "AC" else 4)
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        if k == "C": kit(d, t, n, "X...............", "........x.......", "x.o.x.o.x.o.x.oo")
        else:
            kit(d, t, n, "X...x.....x..... X.x.......x..x..", "....X..g.g..X..g ....X..g.g..X.xx", "x.o.x.o.x.o.x.o." if k[0] == "A" else "", r="x.x.x.x.x.x.x.x." if k[0] == "B" else "")
            fill(d, t, 2)
        crash(d, t)
        ar.arpeggio(P[k], [0, 2, 4, 3, 5, 3, 4, 2], .25, 66, 4, .6)
        if k[0] == "B":
            ss.hold(P[k], 66, 4, .7); ch.hold(P[k], 62, 3, .6)
            for t0, sym, L in P[k]:
                r = 35 + (chord(sym)[0] - 11) % 12
                for o in range(int(L // 4)):
                    for b, dd in ((0, 1.9), (2, 1.4), (3.5, .45)): gt.note(t0 + o * 4 + b, r, dd, .9)
        else:
            pno.comp(P[k], [(0, 1.3, 1), (1.5, 1.3, .8), (3, .9, .9)], 62, 4, .6)
    crash(d, P["B1"][8][0], P["B2"][8][0]); d.grid(P["A2"][0][0] - 4, "X", "riser", t=1.35)
    syn.seq(P["A1"][0][0], inv, .75); syn.seq(P["A2"][0][0], inv, .8); vio.seq(P["A2"][0][0], inv, .6, tr=12)
    h = ("B4:.5 D5:.5 F#5:.5 B5:1.5! A5:.5 F#5:.5 | E5:1 A5:1 C#6:1.5! A5:.5 | A5:1.5! F#5:.5 E5:1 C#5:1 | D5:1 C#5:.5 D5:.5 F#5:2!"
         "| G5:1.5! F#5:.5 G5:1 B5:1 | C#6:1.5! B5:.5 A5:1 G5:1 | F#5:1.5 A5:.5 D6:1! C#6:1 | A#5:1 G5:.5 E5:.5 C#5:1 F#5:1"
         "| B5:.5 D6:.5 F#6:1.5! D6:.5 B5:1 | C#6:1.5 A5:.5 E5:1 A5:1 | A#5:1 C#6:1 E6:1.5! C#6:.5 | D6:1.5! C#6:.5 B5:1 F#5:1"
         "| G5:.75! A5:.75 B5:.5 D6:1 B5:1 | C#6:1! A#5:1 G5:.5 F#5:.5 E5:1 | F#5:1 E5:.5 D5:.5 C#5:1 B4:1 | B4:3 r:1")
    vio.seq(P["B1"][0][0], h, .82); vio.seq(P["B2"][0][0], h, .88); syn.seq(P["B2"][0][0], h, .65, tr=-12)
    t = P["C"][0][0]
    gl.seq(t, "B4:1 C#5:1 D5:1 F#5:1 | E5:1 D5:1 A4:1 B4:1 | B4:1 C#5:1 D5:1 F#5:1 | G5:1 F#5:1 C#5:2 | B4:1 D5:1 F#5:1 A5:1 | G5:1 F#5:1 D5:2 | E5:1 C#5:1 A#4:2", .7)
    ch.hold(P["C"], 60, 4, .5)
    s.melody = (sum((list(p) for p in P.values()), []), [vio, syn])
    return s


def boss_partition():
    """The Partition: final boss. Everyone's voices over the full band; ends in the major."""
    s = Song("boss_partition", 138, intro=8, beats=72 * 4, title="The Partition", air=5, rev=dict(rt=2.8, tone=4200), lufs=-14.0)
    d = s.drums(1.5, rev=.1); tk = s.drums(-3, rev=.25)
    bass = s.track("finger_bass", -2, opts=dict(bright=.5), jitter=2); gt = s.track("power_guitar", -4, jitter=2)
    cl = s.track("choir", -1.5, rev=.45); ch = s.track("chant", -1, rev=.4)
    st = s.track("strings", -4, rev=.35); sp = s.track("spicc", -5, pan=.2, rev=.2)
    br = s.track("brass", -2, rev=.3); vio = s.track("violin", 0, rev=.3, dly=.1, mono=True); ld = s.track("lead_guitar", 0, rev=.22, dly=.2, mono=True)
    org = s.track("organ", -8, rev=.4, opts=dict(bars=(8, 8, 8, 8, 4, 6, 0, 0, 5), perc=0, fast=False)); bl = s.track("bell", -8, rev=.5); pno = s.track("piano", -5, rev=.3)
    A = "Dm:8 Bb:8 Gm:8 A7:8 | Dm:8 Eb:8 Gm:4 Bb:4 A7b9:8 "
    B = "Bbmaj7:4 C:4 Am7:4 Dm:4 | Gm7:4 C7:4 Fmaj7:4 A7/C#:4 | Bbmaj7:4 C:4 A7/C#:4 Dm:4 | Gm7:4 A7:4 Dm:8 "
    Q = "Dmadd9:8 Bbmaj9:8 Fadd9:8 C6:8 "
    F = "Gmaj7:4 A:4 F#m7:4 Bm7:4 | Em7:4 A7:4 Dmaj7:4 F#7/A#:4 | Gmaj7:4 A:4 F#7/A#:4 Bm7:4 | Em7:4 F#7:4 Gmaj7:2 A:2 D:4 "
    P = {}; at = 32
    for k, p in (("A1", A), ("B1", B), ("Q", Q), ("F", F), ("A2", A)):
        P[k] = Prog(p, at); at = P[k].end
    assert at - 32 == 288, at
    cl.seq(0, "D4+A4:8 D4+Bb4:8 D4+G4+Bb4:8 C#4+G4+A4:8", .6); org.seq(0, "D2+D3+A3:8 Bb1+Bb2+F3:8 G1+G2+D3:8 A1+A2+E3:8", .6)
    bl.seq(0, "D5:2! E5:2 F5:2 A5:2 | G5:2 F5:2 C5:2 D5:2 | D5:2 E5:2 F5:2 A5:2 | G5:2 E5:2 C#5:4", .7)
    tk.grid(16, "X.......x...x...", "taiko", .25, 2); tk.grid(24, "X...x...x.x.x.x.|XxxxXxxxXXXXXXXX", "taiko"); d.grid(28, "X", "riser", t=1.7)
    gal = [(0, .9, False), (1, .22, True), (1.5, .22, True), (1.75, .22, True), (2, .45, False), (2.5, .22, True), (2.75, .22, True), (3, .45, True), (3.5, .45, False)]
    sus = [(0, 1.9, False), (2, .9, False), (3, .45, True), (3.5, .45, True)]
    for k in P:
        t, n = P[k][0][0], int((P[k].end - P[k][0][0]) / 4)
        crash(d, t)
        if k == "Q":
            pno.arpeggio(P[k], [0, 1, 2, 3, 4, 3, 2, 1], .5, 60, 4, .6, 2); st.hold(P[k], 62, 4, .5); bass.hold(Prog("D:8 Bb:8 F:8 C:8", t), 34, 1, .6)
            tk.grid(t + 24, "x...x...x...x...|x.x.x.x.xxxxXXXX", "taiko"); d.grid(P[k].end - 4, "X", "riser", t=1.7); d.grid(P[k].end - 4, "xxxxxxxxXXXXXXXX", "snare")
            continue
        for t0, sym, L in P[k]:
            r = 38 + (chord(sym)[0] - 2) % 12
            r = r if r <= 46 else r - 12
            for o in range(int(L // 4)):
                for b, dd, mu in (gal if k[0] == "A" else sus):
                    gt.note(t0 + o * 4 + b, r, dd, .8 if mu else .95, mute=mu); bass.note(t0 + o * 4 + b, r - 12 if r - 12 >= 28 else r, dd, .85)
        kit(d, t, n, "X.xxX.x.X.xxX.x." if k[0] == "A" else "X...x.x.X.x...x.", "....X.......X..g", "x...x...x...x..." if k[0] == "A" else "", r="" if k[0] == "A" else "x.x.x.x.x.x.x.x.", kick="kick")
        fill(d, t, 1 if k != "F" else 0); crash(d, t + 32)
        if k[0] == "A":
            sp.arpeggio(P[k], [0, 1, 2, 1, 3, 1, 2, 1], .25, 64, 3, .7); org.hold(P[k], 58, 3, .5)
            for o in range(0, 64, 16):
                ch.seq(t + o, "D4+A4:.45! r:.3 D4+A4:.45 r:.3 D4+A4:.45 r:.05 D4+A4+D5:1.9!" if o in (0, 32) else "D4+G4:.45! r:.3 D4+G4:.45 r:.3 D4+G4:.45 r:.05 D4+G4+Bb4:1.9!", .85)
        else:
            cl.hold(P[k], 64, 4, .7); st.hold(P[k], 67, 4, .65); org.hold(P[k], 60, 4, .55); sp.arpeggio(P[k], [0, 2, 1, 2, 3, 2, 1, 2], .25, 69, 3, .55)
    aa = ("D4:1.5! E4:.5 F4:1 A4:3! G4:1 F4:1 | D5:2! C5:1 Bb4:2 A4:1 F4:2 | G4:1.5! A4:.5 Bb4:1 D5:3! C5:1 Bb4:1 | A4:4! C#5:2 E5:2"
          "| D5:1.5! E5:.5 F5:1 A5:3! G5:1 F5:1 | G5:2 Eb5:1 Bb4:2 Eb5:1 G5:2 | Bb5:1.5! A5:.5 G5:2 | F5:1.5 E5:.5 D5:2 | C#5:2 E5:2 G5:2 Bb5:2!")
    br.seq(P["A1"][0][0], aa, .8); br.seq(P["A2"][0][0], aa, .8); vio.seq(P["A2"][0][0], aa, .65, tr=12)
    b = ("D5:1.5 F5:.5 A5:1.5! F5:.5 | G5:1.5 E5:.5 G5:1 C6:1! | A5:1.5! G5:.5 E5:1 C5:1 | D5:.5 E5:.5 F5:.5 A5:2.5!"
         "| Bb5:1.5! A5:.5 G5:1 F5:1 | E5:1.5 G5:.5 A5:1 Bb5:1 | C6:1.5! A5:.5 G5:1 A5:1 | G5:.75 A5:.75 C#6:.5 E6:1! C#6:1"
         "| D6:1.5! A5:.5 F5:1 A5:1 | C6:1.5 G5:.5 E5:1 G5:1 | E6:1.5! C#6:.5 A5:1 G5:1 | F5:.5 G5:.5 A5:.5 D6:2.5!"
         "| Bb5:.75! A5:.75 G5:.5 F5:.5 G5:.5 A5:.5 Bb5:.5 | C#6:1! Bb5:.5 A5:.5 G5:.5 E5:.5 C#5:1 | D5:.5 E5:.5 F5:.5 A5:.5 G5:.75 F5:.75 C5:.5 | D5:3.5! r:.5")
    vio.seq(P["B1"][0][0], b, .85)
    vio.seq(P["Q"][0][0], "r:2 D5:1 E5:1 F5:2 A5:2 | G5:3 F5:1 D5:4 | r:2 C5:1 F5:1 G5:2 A5:2 | C6:2 A5:2 G5:4", .6)
    vio.seq(P["F"][0][0], b, .9, tr=-3); ld.seq(P["F"][0][0], b, .75, tr=-3); br.seq(P["F"][0][0], b, .6, tr=-15)
    s.melody = (sum((list(p) for p in P.values()), []), [vio, br])
    return s


def victory():
    """Same Time Tomorrow: fanfare into a loungey results loop."""
    s = Song("victory", 112, intro=2, beats=16 * 4, swing=.16, title="Same Time Tomorrow", rev=dict(rt=1.4), lufs=-16)
    d = s.drums(0, rev=.06); bass = s.track("finger_bass", -2, jitter=3)
    ep = s.track("rhodes", -6, pan=-.15, rev=.15, fx=phaser_wide); br = s.track("brass", -2, rev=.2, opts=dict(stab=True))
    org = s.track("organ", -2, rev=.15, dly=.1); gtr = s.track("cl_guitar", -9, pan=.45, opts=dict(mute=True, wah=.8)); vb = s.track("vibes", -3, pan=.2, rev=.25, dly=.12)
    br.seq(0, "D4+F#4+A4:.25! D4+F#4+A4:.25 D4+F#4+A4:.25! r:.25 E4+G4+B4:.5! F#4+A4+C#5:1! r:.5 G4+B4+D5:.5! A4+C#5+E5:.5 | B4+D5+F#5:1.5! A4+D5+F#5:2!", .85)
    bass.seq(0, "D2:.5 D2:.5 E2:.5 F#2:1 r:.5 G2:.5 A2:.5 | B2:1.5 A2:2", .9)
    d.grid(0, "X.X.X.x...X.X...|X.....X.........", "kick_acoustic"); d.grid(6, "..gxxxXX", "snare"); crash(d, 0, 4, 5.5, 8)
    p = Prog("Gmaj9:4 F#m7:4 Em9:4 A13:4 | Gmaj9:4 F#7#9:4 Bm9:2 E13:2 A9sus4:4 | Gmaj9:4 F#m7:4 Em9:4 A13:4 | Gmaj9:4 F#7#9:4 Bm9:2 E13:2 A13:4", 8)
    bassline(bass, p, [(0, "R", .7, 1), (.75, "R", .22, .7), (1.5, "8", .3, .8), (1.75, "5", .22, .7), (2, "R", .5, .9), (2.75, "5", .22, .7), (3, "7", .4, .8), (3.5, "a", .4, .85)])
    kit(d, 8, 16, "X..x..x...x..x..", "....X.......X...", "xoxoxoxoxoxoxoxo", ".g.....g.g.....g"); d.grid(8, "..o.o.x...o.x.o.", "conga", .25, 16, f=225)
    fill(d, 8 + 32, 0); crash(d, 40)
    ep.comp(p, [(0, .8, 1), (1.5, .3, .8), (2.75, .7, .9)], 62, 4, .6)
    gtr.comp(p, [(x / 4, .12, v) for x, v in zip((2, 3, 6, 10, 11, 14), (1, .6, .9, 1, .6, .8))], 67, 3, .7)
    vb.seq(8, "r:.5 D5:.5 E5:.5 F#5:.5 A5:1.5! B5:.5 | A5:.75 G#5:.25 A5:.5 E5:.5 C#5:1 r:1 | r:.5 B4:.5 D5:.5 F#5:.5 G5:1 F#5:.5 D5:.5 | E5:.75 F#5:.75 C#5:.5 B4:1.5 r:.5"
              "| r:.5 D5:.5 F#5:.5 A5:.5 B5:1! A5:.5 F#5:.5 | E5:.5 C#5:.5 A#4:.5 C#5:.5 E5:1 F#5:1 | D5:.75 C#5:.25 B4:.5 F#5:.5 G#5:1 E5:1 | D5:1 E5:1 A5:1.5 r:.5", .75)
    org.seq(40, "r:.5 D5:.5 E5:.5 F#5:.5 A5:1! D6:1 | C#6:.75 B5:.75 A5:.5 E5:2 | r:.5 B5:.5 D6:.5 B5:.5 A5:.75 G5:.75 F#5:.5 | E5:1 C#5:.5 E5:.5 F#5:1.5 r:.5"
                "| r:.5 D5:.5 F#5:.5 A5:.5 D6:1! B5:1 | C#6:.5 A#5:.5 F#5:.5 E5:.5 A5:1 F#5:1 | D5:.5 F#5:.5 B5:.5 D6:.5 C#6:.75 B5:.75 G#5:.5 | A5:3 r:1", .7)
    s.melody = (list(p), [vb, org])
    return s


def game_over():
    """Left Over: short defeat cue, then a sparse loop."""
    s = Song("game_over", 66, intro=0, beats=12 * 4, title="Left Over", rev=dict(rt=3.5), lufs=-19, tail=5)
    pno = s.track("piano", 0, rev=.4, dly=.1, opts=dict(soft=True)); pd = s.track("pad", -7, rev=.3, opts=dict(cutoff=900)); vc = s.track("violin", -3, rev=.4, mono=True, opts=dict(vibd=.2))
    p = Prog("Dmadd9:4 Bbmaj7:4 Gm9:4 A7sus4:4 | Dmadd9:4 Bbmaj9:4 Gm9:4 A7:4 | Bbmaj9:4 C6:4 Gm9:4 A7sus4:4", 0)
    pd.hold(p, 58, 4, .6); pno.arpeggio(p, [0, 2, 3, 4, 3, 2], .5, 57, 4, .4, 2)
    pno.seq(0, "D5:1 E5:1 F5:1 A5:1 | G5:1 F5:1 C5:1 D5:1 | r:1 Bb4:1 D5:1 A5:1 | G5:2 E5:2", .6, gate=1.5)
    vc.seq(16, "F4:2 E4:1 D4:1 | F4:3 C4:1 | D4:2 Bb3:1 D4:1 | E4:2 C#4:2 | D4:1 F4:1 A4:2 | G4:2 E4:2 | F4:1 D4:1 Bb3:2 | D4:2 E4:2", .55)
    s.melody = (list(p), [pno, vc])
    return s
