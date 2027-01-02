"""Townsfolk and Elin. Townsfolk vertices hold palette slots instead of colours: 0 skin 1 hair 2 coat 3 trim 4 legs 5 shoes
6 darker coat 7 pale cloth. Townsfolk (townsfolk.gd) fills the palette at run time, so ten bodies dress a whole city."""
import numpy as np
from geo import *
from body import Build
from heroes import locks, lathe, HAIR
import heroes, clips as C, rig
from rig import Clip
D = dict
def S(i, f=1., metal=0.): return Mat(((i+.5)/10, f*.5, 1.), metal)
SKIN, HR, HR2, COAT, TRIM, LEG, SHOE, DARK, PALE = S(0), S(1, 1, HAIR), S(1, .84, HAIR), S(2), S(3), S(4), S(5), S(6), S(7)

def folk_clips():
    s = C.shared(); c = {n: s[n] for n in ('relax', 'walk', 'walk_slow', 'run')}; R = C.RELAX
    c['idle'] = s['relax']
    c['talk'] = Clip(3.0, {**R, **D(l=(.22, -.80, .55, .70), lw=(-.4, .7, .6))}, [(.5, D(l=(.35, -.35, .85, .62), lw=(.2, .9, .3), hd=(6, -3, 4), s=(4, 2, 0))), (1.1, D(l=(.15, -.45, .88, .58), lw=(-.3, .9, .2), hd=(-4, 4, -3))), (1.8, D(l=(.45, -.40, .75, .68), lw=(.5, .8, .2), r=(-.35, -.55, .75, .62), rw=(-.2, .9, .3), hd=(3, 0, 5), s=(-3, 2, 2))), (2.4, D(l=(.22, -.75, .6, .68), r=(-.24, -.92, .2, .9), hd=(0, 4, 0)))], loop=True, breathe=.8)
    c['listen'] = Clip(3.2, {**R, **D(r=(.18, -.60, .78, .50), rw=(.9, .3, .1), l=(-.14, -.56, .82, .52), lw=(-.9, .3, .1), g=(.5, .5))}, [(1.0, D(hd=(4, 8, 3))), (1.25, D(hd=(4, 0, 3))), (1.5, D(hd=(4, 7, 3))), (2.3, D(hd=(-3, 0, -2)))], loop=True, breathe=1.)
    up = D(r=(-.42, .72, .45, .80), rw=(-.1, 1, -.1), g=(.05, .3), hd=(0, -6, 4)); c['wave'] = Clip(1.8, R, [(.3, up)]+[(.3+.2*i, {**up, 'rw': (-.55 if i % 2 else .45, .9, 0), 'r': (-.5 if i % 2 else -.34, .72, .45, .80)}) for i in range(1, 6)]+[(1.45, up)])
    c['look'] = Clip(4.0, R, [(.8, D(hd=(46, -4, 0), s=(12, 0, 0))), (1.6, D(hd=(44, -6, 0), s=(12, 0, 0))), (2.4, D(hd=(-44, 2, 0), s=(-12, 0, 0))), (3.2, D(hd=(-42, 0, 0), s=(-10, 0, 0)))], loop=True, breathe=.8)
    c['phone'] = Clip(3.0, {**R, **D(l=(.10, -.35, .92, .46), lw=(-.15, .75, -.6), hd=(4, 26, 2), s=(0, 7, 0), g=(.3, .7))}, [(1.0, D(hd=(6, 28, 2))), (2.0, D(hd=(2, 24, 3), l=(.10, -.33, .92, .48)))], loop=True, breathe=.8)
    sit = {**R, **D(h=(0, -.50, -.04), hr=(0, -4, 0), s=(0, 8, 0), hd=(0, 2, 0), lf=(.13, .40, 0, 8, 0), rf=(-.12, .36, 0, -10, 0), r=(-.16, -.72, .62, .78), l=(.16, -.72, .62, .78), rw=(.5, .2, .9), lw=(-.5, .2, .9), g=(.3, .3))}
    c['sit'] = Clip(3.6, sit, [(1.2, D(hd=(14, 0, 2))), (2.4, D(hd=(-8, 4, -2)))], loop=True, breathe=1.)
    c['work'] = Clip(1.6, {**R, **D(h=(0, -.05, 0), s=(0, 18, 0), hd=(0, 24, 0), r=(-.1, -.5, .9, .7), l=(.15, -.5, .88, .66), rw=(0, .9, .4), lw=(0, .9, .4), g=(.9, .8), lf=(.13, .10, 0, 10, 0), rf=(-.13, -.10, 0, -20, 0))}, [(.5, D(r=(-.15, -.15, .98, .66), s=(8, 12, 0))), (.8, D(r=(-.05, -.62, .8, .86), s=(-6, 24, 0))), (1.1, D(r=(-.1, -.5, .9, .74)))], loop=True)
    c['cheer'] = Clip(1.0, {**R, **D(r=(-.4, .9, .1, .9), l=(.4, .9, .1, .9), rw=(0, 1, 0), lw=(0, 1, 0), g=(1, 1), hd=(0, -12, 0))}, [(.25, D(h=(0, -.12, 0), r=(-.45, .55, .5, .7), l=(.45, .55, .5, .7))), (.5, D(h=(0, .04, 0), lf=(.1, .02, .05, 8, 30), rf=(-.1, -.02, .05, -8, 30)))], loop=True)
    return c

# ------------------------------------------------------------------ shared pieces
def base(b, m, top=COAT, fem=False, legs=LEG, legoff=.010, short=False, leg0=-.10):
    # leg0: where the leg starts (0 hip, 1 ankle); skirted bodies hide the part that would push through the cloth
    if leg0 > 0: b.coat_push = 1.12
    m.add(b.head_part(SKIN, .92 if fem else 1.04), b.neck_part(SKIN), b.ears(SKIN), b.torso(1.0, 1.455, top, .006), b.torso(.845, 1.05, legs, .008 if leg0 < 0 else -.012), b.hand_parts(SKIN, SKIN)); m.add(b.trouser(leg0, .56 if short else .98, legs, lambda t: legoff+.012*smooth(t, .3, .9)), b.shoe(SHOE, DARK, .98, 1.1))
    if short: m.add(b.trouser(.5, 1.0, SKIN, 0), b.trouser(.88, 1.02, PALE, .008, steps=4))
def short_hair(b, m, seed, L=.42, lift=.07, line=.50, mat=HR): m.add(b.scalp(mat, line=line, back=-.52), b.hair_field(mat, 34, L, .29, .055, seed=seed, lift=lift, droop=.35, jitter=.2, hang=.4, front_cut=.2), fringe(b, mat, seed))
def fringe(b, mat, seed, lo=.52, n=7, w=.18, part=.05):
    rg = np.random.default_rng(seed); R = []
    for x in np.linspace(-.29, .29, n): d = x-part; R.append(((part+.35*d, .97, .08), (x*1.05, .93-.5*x*x, .41-.5*x*x), (x*1.25, lo+rg.uniform(-.05, .05)-.35*abs(x), .42-.9*x*x), w, .05))
    return locks(b, R, mat, b.headh, b.hp(0, .5, -.04))
def long_hair(b, m, low, flare=.06, mat=HR, seed=3, n=17, back=-.55):
    R = []; rg = np.random.default_rng(seed)
    for i, a in enumerate(np.radians(np.linspace(62, 298, n))): s, c = np.sin(a), np.cos(a); j = rg.uniform(-.05, .05); R.append(((s*.26, .88, c*.28-.05), (s*.46, .48, c*.50-.05), (s*(.43+flare), low+j, c*(.46+flare)-.05), .25, .07))
    m.add(b.scalp(mat, line=.50, back=back), locks(b, R, [mat, HR2], b.headh, b.hp(0, .5, -.04), peak=.55, root=.7, tip=.25))
def beard(b, m, mat=HR): m.add(locks(b, [((x, .22-.1*abs(x), .36-.5*x*x), (x*1.05, .10, .42-.6*x*x), (x*.7, -.07+.3*abs(x), .36-.6*x*x), .15, .05) for x in np.linspace(-.24, .24, 7)], mat, b.headh, b.hp(0, .4, 0), root=.9), locks(b, [((.01*s, .262, .392), (.07*s, .262, .41), (.14*s, .215, .37), .07, .035) for s in (1, -1)], mat, b.headh, b.hp(0, .3, 0), root=.8))
F = lambda fem=0, **k: {**dict(w=.19, h=.108 if fem else .092, iris='#6b5a48', dark='#2c211c', light='#c8ad8a', browc='#3a2c2c', shade='#9a5f50', brow=9 if fem else 14, browy=1.15, tilt=.11, fem=fem), **k}

def jacket_man():
    b = Build(1.77, shoulder=1.0, girth=.95, waist=.98); m = Model(); k = b.k; base(b, m, PALE); gap = lambda y: 14+18*smooth(y, 1.2, 1.44)
    m.add(b.jacket(.97, 1.462, lambda y, a: DARK if y < 1.0 else COAT, .024, gap, .012, cuts=(1.0,), inner=DARK), b.sleeve(-.07, .96, lambda t, a: DARK if t > .9 else COAT, lambda t: .014+.008*t, cuts=(.9,))); m.add(torus(v3(0, 1.462, -.012)*k, .075*k, .018*k, TRIM, weights='UpperChest', squash=1.5)); short_hair(b, m, 2); return b, m, F()
def coat_woman():
    b = Build(1.68, shoulder=.9, hip=1.04, girth=.9, waist=.86, arm=.9, bust=.7, chest=.92, neck=.85, hand=.9, head=1.03); m = Model(); k = b.k; base(b, m, PALE, True, legoff=-.006, leg0=.53); gap = lambda y: 8+22*smooth(y, 1.26, 1.44)
    m.add(b.jacket(1.0, 1.462, lambda y, a: DARK if (a < gap(y)+13 or a > 347-gap(y)) and y > 1.2 else COAT, .022, gap, .012, inner=DARK, k=44), b.skirt(1.03, .48, .13, lambda y, d: TRIM if y < .51 else COAT, .036, (8, 352), 44, .011, chains=8, cuts=(.51,), inner=DARK), b.sleeve(-.07, .97, lambda t, a: TRIM if t > .9 else COAT, .014, cuts=(.9,)))
    m.add(solid([b.torso_ring(y, o) for y, o in ((1.03, .030), (1.035, .048), (1.07, .048), (1.075, .024))], TRIM, b.torso_w)); long_hair(b, m, -.10, .04); m.add(fringe(b, HR, 4, .50)); return b, m, F(1)
def worker():
    b = Build(1.80, shoulder=1.12, girth=1.08, arm=1.1, waist=1.08, chest=1.05, neck=1.1, hand=1.08); m = Model(); k = b.k; base(b, m, COAT, legoff=.018)
    m.add(b.torso(.90, 1.12, LEG, .020), b.jacket(1.10, 1.33, LEG, .020, lambda y: 62-0*y, .010, inner=DARK)); m.parts.pop(); a = np.linspace(-48, 48, 14); m.add(shell([[*b.torso_ring(y, .020, 14, np.radians(-46), np.radians(46))] for y in np.linspace(1.10, 1.34, 7)], .012*k, LEG, b.torso_w, out=(0, 1.2*k, 0)))
    for s in (1, -1): m.add(tube([v3(.085*s, 1.335, .135)*k, v3(.095*s, 1.42, .118)*k, v3(.085*s, 1.468, .0)*k, v3(.06*s, 1.40, -.128)*k, v3(.02*s, 1.20, -.118)*k, v3(.0, 1.10, -.118)*k], [(.016*k, .006*k)]*6, LEG, b.torso_w, k=8, steps=18), box(v3(.03, .022, .01)*k, S(3, 1, 1.), .2, 'Chest').xf(t=v3(.085*s, 1.325, .155)*k))
    m.add(b.sleeve(-.07, .50, COAT, .016), b.sleeve(.46, .53, DARK, .022, steps=4), b.sleeve(.45, 1.02, SKIN, 0)); short_hair(b, m, 5, .34, .05); beard(b, m)
    m.add(solid([[b.hp(np.sin(t)*r, y, np.cos(t)*r*1.15-.04) for t in np.arange(24)*2*np.pi/24] for y, r in ((.74, .43), (.80, .445), (.95, .42), (1.08, .30), (1.12, .05))], TRIM, 'Head'), solid([[b.hp(x, .76+.03*np.cos(x*3)+d, z) for x, z in ((-.30, .32), (-.25, .56), (0, .66), (.25, .56), (.30, .32))] for d in (0, .035)], DARK, 'Head')); return b, m, F(brow=17)
def dress_woman():
    b = Build(1.64, shoulder=.88, hip=1.05, girth=.92, waist=.86, arm=.88, bust=.8, chest=.92, neck=.84, hand=.9, head=1.04); m = Model(); k = b.k; base(b, m, COAT, True, legoff=-.002, leg0=.53); m.add(b.torso(1.0, 1.45, COAT, .012), b.skirt(1.10, .50, .19, lambda y, d: TRIM if y < .56 else COAT, .014, (0, 360), 48, .010, chains=10, cuts=(.56,), inner=DARK, wave=.012), b.sleeve(-.07, .36, COAT, lambda t: .012+.02*np.sin(np.clip(t/.36, 0, 1)*np.pi)), b.sleeve(.3, 1.02, SKIN, 0))
    m.add(solid([b.torso_ring(y, o) for y, o in ((1.085, .010), (1.09, .024), (1.125, .024), (1.13, .010))], TRIM, b.torso_w), torus(v3(0, 1.46, -.01)*k, .068*k, .014*k, TRIM, weights='UpperChest', squash=1.4)); m.add(b.scalp(HR, line=.52, back=-.5, off=.05), ball(b.hp(0, .98, -.36), v3(.23, .21, .22)*b.headh, HR2, 'Head'), fringe(b, HR, 7, .50, 6, .2, -.08)); m.add(locks(b, [((s*.30, .80, .18), (s*.42, .52, .20), (s*.39, .20, .18), .10, .05) for s in (1, -1)], HR, b.headh, b.hp(0, .5, 0)), b.both(torus(b.hp(.385, .25, -.05), .012*k, .004*k, TRIM, (1, 0, 0), 'Head', 10, 5))); return b, m, F(1)
def elder():
    b = Build(1.66, shoulder=.96, girth=1.02, waist=1.12, arm=.92, leg=.9, neck=.9); m = Model(); k = b.k; base(b, m, PALE); gap = lambda y: 10+20*smooth(y, 1.2, 1.44); m.add(b.jacket(.96, 1.462, lambda y, a: TRIM if a < gap(y)+6 or a > 354-gap(y) else COAT, .026, gap, .014, inner=DARK, k=48), b.sleeve(-.07, .96, lambda t, a: TRIM if t > .92 else COAT, .018, cuts=(.92,))); R = []
    for s in (1, -1): R += [((s*.36, .62, .05), (s*.44, .55, -.1), (s*.40, .28, -.14), .20, .08), ((s*.33, .62, -.2), (s*.40, .5, -.34), (s*.30, .22, -.40), .22, .08)]
    R += [((x, .62, -.40), (x, .46, -.52), (x, .18, -.45), .22, .07) for x in (-.18, 0, .18)]; m.add(locks(b, R, [HR, HR2], b.headh, b.hp(0, .45, 0), root=.8), locks(b, [((s*.06, .575, .375), (s*.16, .605, .385), (s*.27, .565, .32), .07, .05) for s in (1, -1)], HR, b.headh, b.hp(0, .5, 0), root=.9)); beard(b, m)
    for s in (1, -1): m.add(torus(b.hp(.165*s, .42, .415), .105*b.headh, .011*b.headh, S(3, .7, 1.), (.25*s, 0, 1), 'Head', 20, 6))
    return b, m, F(w=.17, h=.075, ey=.43, browc='#00000000')
def hoodie():
    b = Build(1.70, shoulder=.96, girth=.92, waist=.95, head=1.04); m = Model(); k = b.k; base(b, m, COAT, legoff=.016); m.add(b.torso(.95, 1.46, lambda y, a: DARK if y < .985 else (TRIM if 1.26 < y < 1.30 else COAT), .030, cuts=(.985, 1.26, 1.30)), b.sleeve(-.07, .98, lambda t, a: DARK if t > .92 else COAT, lambda t: .022+.008*t, cuts=(.92,)), b.trouser(.3, .92, lambda t, a: TRIM if 78 < a < 102 else LEG, .024, k=28)); G = []
    for q, (y, r) in enumerate(((1.43, .115), (1.47, .135), (1.52, .140), (1.55, .125))): an = np.radians(np.linspace(38, 322, 26)); G.append(np.c_[np.sin(an)*r, y-.03*np.cos(an)*-1*0+.02*(np.cos(an) < 0)*q/3, np.cos(an)*r-.03]*k)
    m.add(shell(G, .020*k, COAT, 'UpperChest', inner=DARK, out=(0, 1.49*k, 0)))
    for s in (1, -1): m.add(tube([v3(.04*s, 1.44, .10)*k, v3(.045*s, 1.38, .142)*k, v3(.04*s, 1.31, .152)*k], [.005*k]*3, PALE, 'UpperChest', k=6, steps=6))
    m.add(box(v3(.24, .30, .11)*k, TRIM, .25, 'UpperChest').xf(t=v3(0, 1.28, -.19)*k), box(v3(.18, .12, .05)*k, DARK, .25, 'UpperChest').xf(t=v3(0, 1.20, -.25)*k)); short_hair(b, m, 9, .5, .10, .48); return b, m, F(h=.102)
def raincoat():
    b = Build(1.72, shoulder=.98, girth=.95); m = Model(); k = b.k; base(b, m, DARK, legoff=.006, leg0=.49); m.add(b.trouser(.56, 1.02, TRIM, .022, steps=8), b.jacket(1.0, 1.465, COAT, .034, lambda y: 3, .012, inner=DARK), b.skirt(1.03, .52, .14, lambda y, d: TRIM if y < .55 else COAT, .036, (3, 357), 44, .012, chains=8, cuts=(.55,), inner=DARK), b.sleeve(-.07, .97, lambda t, a: TRIM if t > .9 else COAT, lambda t: .020+.016*t, cuts=(.9,))); G = []
    for q in np.linspace(0, 1, 15):
        an = np.radians(np.linspace(42, 318, 30)); e = np.pi/2-q*2.15; r = max(np.cos(e), 0)*.56 if e > 0 else .56-.10*(-e); G.append([b.hp(np.sin(t)*max(r, .02)*.96, .50+.66*np.sin(e) if e > -.1 else .50+.75*np.sin(e), np.cos(t)*max(r, .02)*1.02-.05) for t in an])
    m.add(shell(G, .014, lambda i, j: TRIM if j in (0, 28) else COAT, 'Head', inner=DARK, out=b.hp(0, .5, 0)), fringe(b, HR, 12, .50), torus(v3(0, 1.462, -.005)*k, .095*k, .024*k, COAT, weights='UpperChest', squash=1.2)); m.add([lathe(b, v3(.0, y, b.torso_at(y)[1]+.040)*k, [(0, .011*k), (.008*k, .008*k)], TRIM, b.torso_w, k=8) for y in (1.36, 1.26, 1.16, 1.06)]); return b, m, F()
def robe():
    b = Build(1.74, shoulder=.96, girth=.92); b.coat_knee = True; m = Model(); k = b.k; base(b, m, COAT, legoff=-.008, leg0=.80); m.add(b.torso(1.0, 1.462, lambda y, a: TRIM if a < 9 or a > 351 else COAT, .018, k=44), b.skirt(1.06, .12, .13, lambda y, d: TRIM if y < .17 or min(d, 360-d) < 9 else COAT, .036, (0, 360), 64, .010, 16, chains=9, cuts=(.17,), inner=DARK, wave=.006, segs=3), b.sleeve(-.07, .94, lambda t, a: TRIM if t > .88 else COAT, lambda t: .014+.045*smooth(t, .4, .94), cuts=(.88,))); m.add(b.strap(1.10, .8, .06, TRIM, .034)); m.add(solid([b.torso_ring(y, o) for y, o in ((1.03, .030), (1.035, .046), (1.10, .046), (1.105, .018))], DARK, b.torso_w))
    for i, (y, r, t) in enumerate(((.66, .44, 4), (.78, .45, -5), (.90, .41, 5), (1.0, .30, -4))): m.add(solid([[b.hp(np.sin(a)*(r+o), y+h+np.sin(np.radians(t))*np.sin(a)*.5, np.cos(a)*(r+o)*1.12-.05) for a in np.arange(26)*2*np.pi/26] for h, o in ((-.07, -.02), (-.03, .035), (.04, .035), (.09, -.03))], HR if i % 2 else HR2, 'Head'))
    m.add(solid([[b.hp(np.sin(a)*r, y, np.cos(a)*r-.05) for a in np.arange(16)*2*np.pi/16] for y, r in ((1.0, .28), (1.10, .18), (1.13, .02))], HR, 'Head'), lathe(b, b.hp(0, .74, .46), [(0, .07*b.headh), (.03*b.headh, .05*b.headh)], S(3, 1, 1.), 'Head')); m.add(torus(v3(0, 1.465, -.005)*k, .085*k, .024*k, HR2, weights='UpperChest', squash=1.1)); return b, m, F(h=.098)
def kid(h=1.22, **k): return Build(h, **{**dict(shoulder=.82, hip=.9, girth=.92, waist=1.02, arm=.9, leg=.92, head=1.16, hand=.95, neck=.78, chest=.9), **k})
def boy():
    b = kid(); m = Model(); k = b.k; base(b, m, COAT, legoff=.018, short=True); m.add(b.torso(.97, 1.455, lambda y, a: TRIM if 1.20 < y < 1.28 else COAT, .018, cuts=(1.20, 1.28)), b.sleeve(-.07, .42, COAT, .020), b.sleeve(.3, 1.02, SKIN, 0)); short_hair(b, m, 21, .5, .11, .50); return b, m, F(h=.128, w=.205, brow=10, mouth=.85)
def girl():
    b = kid(1.18); m = Model(); k = b.k; base(b, m, COAT, True, legoff=-.002, leg0=.36); m.add(b.torso(1.0, 1.45, COAT, .012), b.skirt(1.12, .58, .17, lambda y, d: TRIM if y < .63 else COAT, .014, (0, 360), 44, .010, chains=8, cuts=(.63,), inner=DARK, wave=.012), b.sleeve(-.07, .98, lambda t, a: TRIM if t > .9 else COAT, .012, cuts=(.9,))); m.add(b.scalp(HR, line=.50, back=-.5, off=.045), fringe(b, HR, 31, .50, 8))
    for s in (1, -1): m.add(torus(b.hp(.42*s, .74, -.18), .07*b.headh, .035*b.headh, TRIM, (s, .4, -.3), 'Head', 14, 6), locks(b, [((.40*s, .76, -.18+z), ((.66+x)*s, .74, -.22+z), ((.60+x)*s, .18, -.20+z), .20, .12) for x, z in ((0, .08), (.06, -.05), (-.05, -.14))], HR, b.headh, b.hp(0, .5, 0)))
    return b, m, F(1, h=.135, w=.21, mouth=.85)
FOLK = dict(jacket=jacket_man, coat=coat_woman, worker=worker, dress=dress_woman, elder=elder, hoodie=hoodie, raincoat=raincoat, robe=robe, boy=boy, girl=girl)

def elin():
    """Thole's daughter, left over from the Merge: a child drawn in pale porcelain with pieces already gone."""
    import enemies as E
    b = kid(1.20, girth=.84, hand=.95); m = Model(); k = b.k; H = b.headh; c = b.hp(0, .5, -.04); rg = np.random.default_rng(2)
    skin = Mat('#e6defa'); hair = Mat('#f4f0ff', HAIR); hair2 = Mat('#cfc2ff', HAIR); dress = Mat('#b9a8ff'); d2 = Mat('#9a8be0'); wht = Mat('#ffffff'); ink = Mat('#2c2742'); grey = Mat('#5b5e6b'); g2 = Mat('#474a56'); glow = Mat('#8f5cff', 0, .5, .5)
    m.add(b.head_part(skin, .9), b.neck_part(skin), b.ears(skin), b.torso(1.0, 1.455, dress, .008), b.torso(.845, 1.05, wht, .006)); m.add(b.sleeve(-.07, 1.02, lambda t, a: glow if .70 < t < .72 else (ink if t > .72 else skin), 0, cuts=(.70, .72)), b.hand_parts(ink, ink)); m.add(b.trouser(-.1, 1.02, lambda t, a: glow if .62 < t < .635 else (ink if t > .635 else skin), 0, cuts=(.62, .635)), b.shoe(ink, ink, .88, .55))
    m.add(b.skirt(1.10, .44, .20, lambda y, d: wht if y < .50 else dress, .012, (0, 360), 52, .010, chains=10, cuts=(.50,), inner=d2, wave=.014, hem=E.rag(3, .86, 5), segs=3), torus(v3(0, 1.462, -.01)*k, .072*k, .020*k, wht, weights='UpperChest', squash=1.3))
    # her father's jacket over her shoulders, far too big
    m.add(b.jacket(1.36, 1.478, grey, lambda y: .056-.02*smooth(y, 1.44, 1.478), 34, .016, inner=g2), b.skirt(1.44, .74, .13, lambda y, d: g2 if y < .80 or d < 50 or d > 310 else grey, .060, (36, 324), 48, .016, 14, chains=8, cuts=(.80,), name='SwayCape', parent='UpperChest', inner=Mat('#6d4fc4'), segs=3)); m.add(lathe(b, v3(.075, 1.35, .165)*k, [(0, .014*k), (.006*k, .012*k)], Mat('#dfe0ea', 1.), 'UpperChest', axis=(.3, 0, 1)))
    # long loose hair fading to lilac, and a crown of missing pieces
    R = []
    for i, a in enumerate(np.radians(np.linspace(58, 302, 21))): s, q = np.sin(a), np.cos(a); R.append(((s*.26, .90, q*.28-.05), (s*.50, .40, q*.54-.06), (s*(.52+.05*(i % 2)), -.55-.5*(1-q)*.5+.12*(i % 3), q*.56-.10), .26, .075))
    names = [b.add_bone(f'SwayHair_{i}', b.hp(0, y, -.48-.02*i), 'Head' if i == 0 else f'SwayHair_{i-1}') or f'SwayHair_{i}' for i, y in enumerate((.25, -.15, -.55))]
    hw = chain(['Head']+names, [b.hp(0, .9, -.3), b.hp(0, .25, -.48), b.hp(0, -.15, -.5), b.hp(0, -.55, -.52), b.hp(0, -1.1, -.54)], [.04, .03, .03]); L = locks(b, R, [hair, hair, hair2], H, c, peak=.55, root=.7, tip=.12)
    for p in L: p.W = hw
    m.add(b.scalp(hair, line=.50, back=-.60, off=.045), L, fringe(b, hair, 41, .47, 8, .19, 0)); m.add(locks(b, [((.33*s, .78, .18), (.43*s, .40, .26), (.40*s, -.22, .24), .13, .05) for s in (1, -1)], hair2, H, c)); m.add(E.shards(b.hp(-.34, 1.02, -.16), 9, .34*H, .055*H, [hair, hair2, glow], 'Head', 14), E.shards(b.p('RightHand')+v3(0, .02, 0), 6, .09, .016, [ink, glow, hair2], 'RightHand', 3)); m.add(E.crack(b, [b.hp(-.30, .66, .25), b.hp(-.24, .55, .33), b.hp(-.27, .42, .32), b.hp(-.20, .32, .35), b.hp(-.22, .22, .33)], 'Head', .0035, glow))
    return b, m, F(1, w=.215, h=.140, iris='#8a5cff', dark='#3b2080', light='#dccdff', browc='#b9aee0', shade='#a894d0', lash='#4a3a6a', mouth=.8, blush='#b79aff')
