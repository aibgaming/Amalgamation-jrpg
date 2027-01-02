"""The five guardians and the field version of Ovi. Same rig and clip set as the other two-legged Remnants, plus `intro` and `phase`."""
import numpy as np, copy
from geo import *
from body import Build
from enemies import INK, INK2, BONE, BONE2, VIO, EYE, shards, crack, rag, remnant, mask, belt, humanoid
from creatures import hover
import weapons
D = dict
def disc(c, axis, prof, mat, bone, k=20):
    """Turned shape along an axis. prof: (along, radius)."""
    ax = unit(axis); u = unit(np.cross(ax, (.13, 1, .21))); w = np.cross(u, ax); return solid([[np.asarray(c)+ax*h+(u*np.cos(a)+w*np.sin(a))*r for a in np.arange(k)*2*np.pi/k] for h, r in prof], mat, bone)
def cable(b, m, name, pts, r, mat, parent, end=None):
    pts = [np.asarray(p, float) for p in pts]; prev = parent; nm = []
    for i, p in enumerate(pts[:-1]): b.add_bone(f'Sway{name}_{i}', p, prev); prev = f'Sway{name}_{i}'; nm.append(prev)
    m.add(tube(pts, [r]*len(pts), mat, chain(nm, pts, .03*b.k), k=8, steps=len(pts)*5))
    if end: m.add(end(pts[-1], nm[-1]))
def face_bit(c, s, mat, bone, yaw=0, pitch=0, roll=0, hat=None):
    """A small lost face: dark head, porcelain mask, optional hard hat."""
    R = rot((0, 1, 0), yaw)@rot((1, 0, 0), pitch)@rot((0, 0, 1), roll); P = [ball((0, 0, 0), (.40, .50, .44), INK, bone, 16, 10)]; G = []
    for y in np.linspace(-.44, .30, 9):
        r = np.sqrt(max(0, 1-(y/.52)**2)); a = np.radians(np.linspace(-72, 72, 13)); G.append(np.c_[np.sin(a)*.42*r, np.full(13, y), np.cos(a)*.47*r])
    P.append(shell(G, .03, mat, bone, out=(0, 0, -.1)))
    for x in (-.17, .17): P.append(lock([(x-.10, .04, .46), (x, .06, .49), (x+.10, .02, .45)], .11, .03, EYE, (0, 0, 1), bone, 6, root=.3, peak=.5))
    P.append(lock([(-.07, -.24, .44), (0, -.22, .455), (.07, -.24, .44)], .10, .03, EYE, (0, 0, 1), bone, 6, root=.3, peak=.5))
    if hat: P += [solid([[(np.sin(a)*r*.98, y, np.cos(a)*r*1.1+(.16 if i < 2 and np.cos(a) > 0 else 0)*np.cos(a)) for a in np.arange(20)*2*np.pi/20] for i, (y, r) in enumerate(((.20, .50), (.245, .52), (.25, .45), (.42, .40), (.56, .24), (.60, .02)))], hat, bone), box((.10, .10, .80), hat, .3, bone).xf(t=(0, .55, -.02))]
    return [p.xf(R*s, np.asarray(c)) for p in P]

def night_shift():
    b = Build(3.5, shoulder=1.55, girth=1.25, arm=1.45, leg=1.1, chest=1.35, head=.86, hand=1.7, neck=1.3, armlen=1.2); m = Model(); k = b.k; H = b.headh
    YEL, BLK, STL, ORG, REF, ARC, LAMP, CU = Mat('#ffcf1a', .0), Mat('#1b1c26'), Mat('#5b6272', 1.), Mat('#f0642a'), Mat('#e8f0e0', 1., .25), Mat('#45d4ff', 0, .5, .5), Mat('#fff6c8', 0, 1., .5), Mat('#c8743a', 1.)
    remnant(b, m, bands=False); haz = lambda y, a: YEL if ((a*.9+y*900) // 18) % 2 else BLK
    # transformer casing over the chest, hazard band, bolts
    m.add(b.torso(1.08, 1.47, lambda y, a: haz(y, a) if 1.135 < y < 1.185 else (ARC if 1.20 < y < 1.212 else STL), .060, cuts=(1.135, 1.185, 1.20, 1.212), n=4.2, k=80)); m.add(b.torso(.95, 1.10, BLK, .03)); m.add(belt(b, 1.05, .05, CU, .05))
    for s in (1, -1): m.add(lathe2(v3(.075*s, 1.34, .245)*k, (0, 0, 1), [(0, .050*k), (.02*k, .050*k), (.02*k, .038*k), (.032*k, .036*k), (.036*k, .002)], lambda i, j: LAMP if i >= 2 else CU, 'UpperChest'))
    for i in range(5): m.add(box(v3(.20, .010, .02)*k, BLK, .2, 'Chest').xf(t=v3(0, 1.225+.012*i*1.6, .215)*k))
    # floodlight head under a hard hat
    m.add(disc(b.hp(0, .45, -.45), (0, 0, 1), [(0, .30*H), (.25*H, .52*H), (.90*H, .56*H), (.98*H, .60*H), (1.02*H, .60*H), (1.02*H, .50*H)], STL, 'Head', 24), disc(b.hp(0, .45, .56), (0, 0, 1), [(0, .50*H), (.03*H, .46*H), (.07*H, .30*H), (.09*H, .01)], lambda i, j: LAMP if i < 2 else Mat('#ffffff', 0, 1.), 'Head', 24))
    for x in (-.22, 0, .22): m.add(box(v3(.04, 1.05, .04)*H, BLK, .2, 'Head').xf(t=b.hp(x, .45, .66)))
    m.add([p.xf(None, None) for p in [solid([[b.hp(np.sin(a)*r, y, np.cos(a)*r*1.12+.05) for a in np.arange(26)*2*np.pi/26] for y, r in ((.74, .74), (.80, .78), (.84, .74), (.85, .62), (1.05, .58), (1.25, .40), (1.32, .03))], YEL, 'Head')]]); m.add(box(v3(.16, .14, 1.15)*H, BLK, .3, 'Head').xf(t=b.hp(0, 1.24, .05)))
    # crew members fused into the casing
    for c, s, y, p, r, h in (((.23, 1.50, .06), .17, 20, -6, 12, YEL), ((-.25, 1.49, .08), .16, -24, 0, -14, REF), ((.36, 1.41, -.04), .135, 50, 6, 18, YEL), ((-.10, 1.215, .245), .125, -12, 8, 20, None), ((.145, 1.20, .225), .12, 22, 4, -16, None), ((-.37, 1.38, -.05), .13, -55, 0, -20, YEL), ((.05, 1.56, -.20), .15, 170, 0, 8, YEL)):
        m.add(face_bit(v3(*c)*k, s*k*1.0, BONE if r > 0 else BONE2, 'UpperChest' if c[1] > 1.3 else 'Chest', y, p, r, h))
    for s, a in ((1, (.20, 1.13, .16)), (-1, (.19, 1.28, .20)), (1, (.27, 1.30, -.12)), (-1, (.10, 1.06, .20))):
        A = v3(a[0]*s, a[1], a[2]); E = A+v3(.10*s, -.02, .09); W = E+v3(-.02*s, .10, .10); m.add(tube([A*k, E*k, W*k], [.036*k, .034*k, .026*k], lambda t, q: REF if .55 < t < .65 else ORG, 'Chest', k=10, steps=10, cuts=(.55, .65))); m.add(ball(W*k, .032*k, INK2, 'Chest', 10, 7))
        for i in range(4): d = unit(v3(-.3*s+.25*(i-1.5), .8, .5)); m.add(tube([W*k, (W+d*.045)*k, (W+d*.075+v3(0, -.008, .012))*k], [.011*k, .010*k, .005*k], INK2, 'Chest', k=6, steps=5))
    # back: insulator stacks with arcing tips
    m.add(box(v3(.36, .30, .16)*k, STL, .12, 'UpperChest').xf(t=v3(0, 1.36, -.24)*k))
    for x, L in ((-.13, .20), (0, .30), (.13, .24)):
        c = v3(x, 1.50, -.26); pr = [(0, .03)]; n = 5
        for i in range(n): h = L*(i/n); pr += [(h+.004, .026), (h+.010, .050), (h+.022, .050), (h+.030, .026)]
        pr += [(L, .018)]; m.add(disc(c*k, (x*.8, 1, -.25), [(h*k, r*k) for h, r in pr], lambda i, j: BONE2 if i % 4 else CU, 'UpperChest', 16)); m.add(ball((c+unit(v3(x*.8, 1, -.25))*(L+.02))*k, .034*k, ARC, 'UpperChest', 12, 8))
    for i, (x, z, L) in enumerate(((-.20, -.28, .9), (-.08, -.33, 1.05), (.07, -.33, .95), (.20, -.28, 1.1))): cable(b, m, f'Cab{i}_', [v3(x, 1.28, z)*k, v3(x*1.3, 1.1, z-.14)*k, v3(x*1.5, 1.28-L*.55, z-.16)*k, v3(x*1.6, 1.28-L*.85, z-.18)*k, v3(x*1.9, max(.04, 1.26-L), z-.28)*k], .016*k, BLK if i % 2 else YEL, 'UpperChest', lambda p, bn: [box(v3(.05, .05, .05)*k, CU, .2, bn).xf(t=p), ball(p-v3(0, .03, 0)*k, .018*k, ARC, bn, 8, 6)])
    # hi-vis work trousers and sleeves
    m.add(b.trouser(-.06, .98, lambda t, a: REF if (.60 < t < .64 or .70 < t < .74) else (ORG if t < .80 else BLK), lambda t: .016+.012*smooth(t, .6, .9), cuts=(.60, .64, .70, .74, .80)), b.shoe(BLK, YEL, 1.25, 1.5)); m.add(b.sleeve(.02, .60, lambda t, a: REF if (.38 < t < .43) else ORG, lambda t: .018+.006*t, cuts=(.38, .43)), b.sleeve(.60, .96, lambda t, a: CU if int(t*50) % 2 else STL, .026, steps=19, n=2.6), b.hand_parts(BLK, BLK))
    return b, m, 'gauntlet', humanoid('gauntlet', 1.5, .32, hunch=10, wide=.10, low=.05, boss=True), None
def lathe2(c, ax, pr, mat, bone): return disc(c, ax, pr, mat, bone, 20)

def straw(c, d, n, L, w, mats, bone, seed=0, spread=.5):
    rg = np.random.default_rng(seed); d = unit(d); out = []
    for i in range(n):
        q = unit(d+rg.normal(0, spread, 3)); l = L*rg.uniform(.7, 1.2); p = np.asarray(c)+rg.normal(0, .15, 3)*w*3; out.append(lock([p, p+q*l*.5, p+q*l+v3(0, -.12*l, 0)], w, w*.4, mats[i % len(mats)], unit(np.cross(q, (.3, .5, .8))), bone, 6, root=.8, peak=.2))
    return out
def tenant():
    b = Build(3.85, shoulder=1.0, girth=.72, arm=.9, armlen=1.22, leg=.85, head=1.45, waist=.7, hand=1.35, neck=.8); m = Model(); k = b.k; H = b.headh
    SACK, SACK2, STR, STR2, WOOD, COAT, COAT2, LIN, RED, GLO = Mat('#d9bd8a'), Mat('#b89464'), Mat('#f2cf63'), Mat('#d8a93e'), Mat('#7a5636'), Mat('#4d5a3a'), Mat('#3a452e'), Mat('#8a6d3c'), Mat('#b8433a'), Mat('#a2e83c', 0, .45, .5); ST = [STR, STR2, Mat('#ffe394')]
    remnant(b, m, bands=False, hands=False, feet=False); m.add(b.hand_parts(WOOD, WOOD), b.trouser(-.05, .92, lambda t, a: LIN if .46 < t < .56 and 0 < a < 120 else Mat('#6b5a45'), lambda t: .020+.016*smooth(t, .3, .9), cuts=(.46, .56)), b.shoe(Mat('#3a2c22'), WOOD, 1.1, 1.2))
    # sack head with button eyes and a stitched grin
    R = [[b.hp(np.sin(a)*r*(1+.03*np.cos(5*a+y*6)), y, np.cos(a)*r*.96*(1+.03*np.sin(4*a))) for a in np.arange(30)*2*np.pi/30] for y, r in ((-.20, .30), (-.10, .24), (-.02, .30), (.14, .45), (.36, .53), (.60, .53), (.82, .44), (.98, .25), (1.04, .05))]; m.add(solid(R, lambda i, j: SACK2 if (i > 2 and 17 < j < 24) else SACK, 'Head')); m.add(torus(b.hp(0, -.10, 0), .25*H, .035*H, RED, weights='Head'))
    for x, r, mt in ((-.19, .115, EYE), (.19, .135, GLO)): m.add(disc(b.hp(x, .50, .46), (x*1.1, .02, 1), [(0, r*H), (.05*H, r*H), (.06*H, r*.75*H), (.045*H, .01)], mt, 'Head', 16)); m.add([tube([b.hp(x-.06*s, .50-.06, .545), b.hp(x+.06*s, .50+.06, .545)], [.012*H, .012*H], BONE, 'Head', k=6, steps=3) for s in (1, -1)])
    mt = [b.hp(x, .23+.9*x*x, np.sqrt(max(.0, .50**2-x*x))*.96-.005) for x in np.linspace(-.30, .30, 9)]; m.add(tube(mt, [.016*H]*9, EYE, 'Head', k=6, steps=20)); m.add([tube([p+v3(0, .055, .012)*H, p+v3(.01, -.055, .012)*H], [.011*H]*2, EYE, 'Head', k=6, steps=3) for p in mt[1:-1]])
    # straw hat with a bite out of it
    hat = [[b.hp(np.sin(a)*r*(1-.22*np.exp(-((a-5.2)/.22)**2)*(r > .7)), y+.05*np.sin(a*2)*(r > .6), np.cos(a)*r) for a in np.arange(48)*2*np.pi/48] for y, r in ((.70, 1.18), (.755, .95), (.79, .60), (.82, .50), (1.0, .46), (1.25, .30), (1.42, .10), (1.44, .01))]; m.add(shell(hat, .03*H, lambda i, j: RED if i == 3 else (STR2 if (i+j//4) % 2 else STR), 'Head', inner=LIN, closed=True, out=b.hp(0, .6, 0))); m.add(straw(b.hp(0, .74, 0)+v3(.9, 0, .2)*H, (1, -.1, .2), 5, .3*H, .05*H, ST, 'Head', 3), straw(b.hp(0, -.14, 0), (0, -.6, 1), 14, .42*H, .07*H, ST, 'UpperChest', 1, .8), straw(b.hp(0, -.14, 0), (0, -.6, -1), 9, .42*H, .07*H, ST, 'UpperChest', 2, .8))
    # the pole it was hung on, with crows and somebody's keys
    Y = 1.475; m.add(tube([v3(-.62, Y+.03, -.11)*k, v3(0, Y, -.11)*k, v3(.60, Y-.02, -.11)*k], [.030*k, .034*k, .028*k], WOOD, 'UpperChest', k=9, steps=12)); m.add(tube([v3(0, 1.70, -.14)*k, v3(0, 1.2, -.13)*k, v3(.02, .92, -.15)*k], [.026*k, .030*k, .020*k], WOOD, b.torso_w, k=9, steps=10)); m.add([torus(v3(x, Y+.01, -.11)*k, .038*k, .011*k, SACK, (1, 0, 0), 'UpperChest', 14, 6) for x in (-.06, -.035, .035, .06)])
    for x, y, f in ((-.46, Y+.055, 1), (.38, Y+.03, -1), (.52, Y+.02, 1)):
        c = v3(x, y+.055, -.11); q = lambda *p: (c+v3(p[0], p[1], p[2]*f))*k; BK = Mat('#20222e'); m.add(tube([q(0, -.01, -.12), q(0, 0, -.05), q(0, .01, .02), q(0, .055, .05), q(0, .07, .075)], [(.012*k, .006*k), (.032*k, .030*k), (.040*k, .042*k), (.026*k, .026*k), (.022*k, .020*k)], BK, 'UpperChest', k=10, up=(0, 1, 0), steps=12), lock([q(0, .068, .085), q(0, .068, .11), q(0, .056, .14)], .020*k, .010*k, STR2, (0, 1, 0), 'UpperChest', 6, root=1, peak=.1))
        for s in (1, -1): m.add(lock([q(.032*s, .03, .03), q(.055*s, .0, -.05), q(.02*s, -.015, -.16)], .060*k, .012*k, INK2, (s, .4, 0), 'UpperChest', 7), ball(q(.018*s, .078, .082), .006*k, GLO, 'UpperChest', 6, 5))
    cable(b, m, 'Key', [v3(.56, Y-.04, -.11)*k, v3(.56, Y-.14, -.11)*k, v3(.56, Y-.24, -.11)*k], .007*k, SACK, 'UpperChest', lambda p, bn: [torus(p-v3(0, .03, 0)*k, .030*k, .006*k, Mat('#f2c14a', 1.), (0, 0, 1), bn, 16, 6)]+[box(v3(.018, .10, .007)*k, Mat('#f2c14a', 1.), .2, bn).xf(rot((0, 0, 1), a), p+v3(.05*np.sin(np.radians(a)), -.10, 0)*k) for a in (-22, 4, 26)])
    # long coat, patched
    patch = lambda y, a: RED if (1.14 < y < 1.22 and 300 < a < 335) else (LIN if (1.24 < y < 1.33 and 30 < a < 58) else COAT); m.add(b.jacket(1.03, 1.462, patch, .020, lambda y: 9+20*smooth(y, 1.28, 1.44), .010, inner=LIN, cuts=(1.14, 1.22, 1.24, 1.33))); m.add(b.skirt(1.06, .34, .22, lambda y, d: LIN if (.62 < y < .78 and 60 < d < 95) else (RED if .48 < y < .60 and 200 < d < 228 else COAT), .030, (16, 344), 56, .012, 16, chains=9, hem=rag(11, .62, 5), inner=COAT2, segs=3, cuts=(.62, .78))); m.add(belt(b, 1.055, .035, SACK, .036))
    m.add(b.sleeve(-.06, .86, lambda t, a: RED if .40 < t < .50 and a < 150 else COAT, lambda t: .016+.030*smooth(t, .4, .86), cuts=(.40, .50))); m.add(b.both(*straw(b.sh+(b.wrist-b.sh)*.84, b.armdir, 16, .17*k, .022*k, ST, 'LeftLowerArm', 7, .45))); m.add(b.both(*straw(b.p('LeftFoot')+v3(0, .10, 0)*k, (0, -1, 0), 12, .12*k, .020*k, ST, 'LeftFoot', 8, .6))); m.add(crack(b, [v3(.0, 1.36, .115)*k, v3(.02, 1.28, .125)*k, v3(-.015, 1.2, .12)*k, v3(.01, 1.12, .105)*k], b.torso_w, .016, GLO))
    return b, m, 'lance', humanoid('lance', 1.4, .3, hunch=12, loll=10, a2='light_3', heavy='heavy_2', boss=True), None

def mother_crucible():
    b = Build(3.45, shoulder=1.22, girth=1.12, hip=1.25, waist=.78, bust=.8, arm=1.15, armlen=1.08, head=.95, hand=1.45, neck=1.05); b.coat_max = 22; m = Model(); k = b.k; H = b.headh
    IRN, IR2, MOL, HOT, GLS, GL2, SOOT, BRS = Mat('#4a3f4d', 1.), Mat('#33293a', 1.), Mat('#ff7a1e', 0, .45, .5), Mat('#ffd66a', 0, .6, .4), Mat('#ff5a3c', 1., .5), Mat('#ffb46a', 1., .55), Mat('#2a2230'), Mat('#d79a4a', 1.)
    remnant(b, m, bands=False, feet=False, legs=False); m.add(b.head_part(INK, nose=0), *mask(b, BONE, .0, .90, eyes=((-.155, .44, 10), (.155, .44, -10)), esize=(.22, .05), chin=.02))
    # molten tears and mouth
    for s, L in ((1, .26), (-1, .34)): m.add(tube([b.hp(.155*s, .41, .40), b.hp(.165*s, .41-L*.5, .405), b.hp(.16*s, .41-L, .38)], [.014*H, .020*H, .028*H], MOL, 'Head', k=7, steps=8))
    m.add(lock([b.hp(-.07, .17, .385), b.hp(0, .16, .41), b.hp(.07, .17, .385)], .05*H, .02*H, MOL, (0, 0, 1), 'Head', 7, root=.3, peak=.5))
    # the crucible she wears, still pouring
    L = lambda y, r, n=28: [b.hp(np.sin(a)*r, y, np.cos(a)*r-.06) for a in np.arange(n)*2*np.pi/n]
    m.add(solid([L(y, r) for y, r in ((.74, .42), (.78, .50), (.84, .50), (.88, .46), (1.05, .58), (1.35, .70), (1.50, .72), (1.53, .80), (1.62, .80), (1.64, .70), (1.54, .64))], lambda i, j: BRS if i in (0, 1, 7, 8) else (MOL if i in (3, 4) and j % 7 == 0 else IRN), 'Head')); m.add(disc(b.hp(0, 1.56, -.06), (0, 1, 0), [(0, .66*H), (.03*H, .62*H), (.06*H, .30*H), (.05*H, .01)], HOT, 'Head', 24))
    for i, a in enumerate((28, 75, 128, 180, 235, 290, 335)):
        q = np.radians(a); d = v3(np.sin(q), 0, np.cos(q)); l = (.55, .95, .7, 1.2, .8, 1.05, .42)[i]; m.add(tube([b.hp(*(d*.66+v3(0, 1.62, -.06))), b.hp(*(d*.83+v3(0, 1.62, -.06))), b.hp(*(d*.82+v3(0, 1.62-l*.5, -.06))), b.hp(*(d*.76+v3(0, 1.62-l, -.06)))], np.array([.07, .085, .06, .085])*H, MOL if i % 2 else HOT, 'Head', k=9, steps=14))
    for s in (1, -1): m.add(torus(b.hp(.80*s, 1.30, -.06), .15*H, .04*H, BRS, (0, 0, 1), 'Head', 18, 7))
    # iron corset, riveted collar
    m.add(b.torso(1.03, 1.44, lambda y, a: MOL if 1.172 < y < 1.180 or 1.338 < y < 1.346 else (BRS if y < 1.05 or y > 1.425 else (IR2 if (a // 22.5) % 2 else IRN)), .028, cuts=(1.05, 1.172, 1.18, 1.338, 1.346, 1.425), k=48)); m.add(torus(v3(0, 1.462, -.012)*k, .085*k, .020*k, BRS, weights='UpperChest', squash=1.4))
    # furnace skirt: plates with glowing joints and a door of fire
    def plate(y, d):
        d = d % 360; e = min(d, 360-d)
        if min(d % 45, 45-d % 45) < 2.2 and y < .92: return MOL
        return BRS if y < .09 or y > .97 or .195 < y < .235 else (IR2 if int(d // 45) % 2 else IRN)
    m.add(b.skirt(1.05, .05, .34, plate, .040, (0, 360), 160, .020, 44, chains=10, name='SwayCoatF', cuts=(.09, .195, .235, .92, .97), inner=MOL, segs=1)); sk = m.parts[-1]
    def arch(h, w, y0, o, mat):
        G = []
        for t in np.linspace(0, 1, 22):
            y = y0+h*t; q = np.radians(w*np.sqrt(max(0, 1-t**2.4))*np.linspace(-1, 1, 19)); ring_ = b.torso_ring(1.05, .040, 721, -np.pi/2, np.pi/2, 2.1); base = np.array([ring_[int(round((x+np.pi/2)/np.pi*720))] for x in q]); G.append(np.c_[base[:, 0], np.full(19, y*k), base[:, 2]]+np.c_[np.sin(q), 0*q, np.cos(q)]*(.34*(1.05-y)**.85+o)*k)
        return shell(G, .03*k, mat, sk.W, out=(0, .5*k, 0))
    m.add(arch(.52, 29, .26, .012, BRS), arch(.45, 24.5, .29, .020, MOL), arch(.27, 15, .29, .028, HOT)); m.add([tube([p*k for p in (v3(x, .30, .545), v3(x, .50, .495))], [.008*k]*2, IR2, sk.W, k=7, steps=5) for x in ()]); m.add(b.skirt(1.08, .78, .20, lambda y, d: BRS if y < .80 else IR2, .050, (30, 330), 44, .014, chains=8, name='SwayCoatP', cuts=(.80,), inner=IR2, segs=1)); m.add(belt(b, 1.055, .05, BRS, .055))
    # arms of a glassblower: iron cuffs, blown-glass shoulders
    m.add(b.sleeve(-.04, .42, SOOT, lambda t: .030+.020*np.sin(np.clip(t/.42, 0, 1)*np.pi)), b.sleeve(.50, .99, lambda t, a: MOL if .735 < t < .755 else (BRS if t < .53 or t > .955 else IRN), lambda t: .020+.014*smooth(t, .6, .98), cuts=(.53, .735, .755, .955), n=2.5), b.hand_parts(IR2, IRN))
    S = b.p('LeftUpperArm'); m.add(b.both(ball(S+v3(.03, .05, 0)*k, v3(.115, .105, .115)*k, GLS, 'LeftUpperArm', 20, 13), ball(S+v3(.07, .11, .05)*k, v3(.05, .045, .05)*k, GL2, 'LeftUpperArm', 14, 9), ball(S+v3(.05, .10, -.07)*k, v3(.062, .058, .062)*k, MOL, 'LeftUpperArm', 14, 9), torus(S+v3(.01, .0, 0)*k, .105*k, .014*k, BRS, (.8, .6, 0), 'LeftUpperArm', 24, 7)))
    # cooling shards orbiting her, blowpipe on the back
    m.add(shards(v3(0, 1.50, -.42)*k, 12, .50*k, .045*k, [GLS, GL2, MOL], 'UpperChest', 12, (1.1, .5, .8), .8)); m.add(tube([v3(-.34, 1.62, -.22)*k, v3(0, 1.28, -.22)*k, v3(.34, .92, -.24)*k], [.014*k]*3, BRS, 'UpperChest', k=9, steps=6), ball(v3(-.38, 1.67, -.22)*k, v3(.085, .085, .085)*k, GL2, 'UpperChest', 16, 11))
    return b, m, 'magic', humanoid('magic', 1.5, .35, hunch=3, walk=1.1, boss=True), None

def last_ferry():
    b = Build(3.65, shoulder=1.5, girth=1.2, arm=1.25, leg=1.05, chest=1.2, head=.88, hand=1.45, neck=1.3, armlen=1.12); b.coat_max = 70; m = Model(); k = b.k; H = b.headh
    HUL, HU2, RED, WHT, RST, GLO, ICE, IC2, ROP, DRK, DEK = Mat('#1f4a5c', 1.), Mat('#173845', 1.), Mat('#b04a3c'), Mat('#e6ecea'), Mat('#9a5a3a'), Mat('#3fd0ee', 0, .45, .5), Mat('#bdf0ff', 1., .30), Mat('#7fd0ea', 1., .25), Mat('#d8c08a'), Mat('#12242c'), Mat('#8a6a48')
    remnant(b, m, bands=False, hands=False, feet=False)
    # the bow is the chest: plan outlines stacked from keel to deck
    def hull(y):
        t = (y-.98)/.50; w = interp([t], [0, .25, .6, 1.], [.060, .175, .262, .315])[0]; f = interp([t], [0, .25, .6, 1.], [.16, .25, .34, .46])[0]; r = interp([t], [0, .3, 1.], [.10, .165, .19])[0]; a = np.arange(56)*2*np.pi/56; s, c = np.sin(a), np.cos(a)
        return np.c_[np.sign(s)*np.abs(s)**np.where(c > 0, 1.15, .85)*w, np.full(56, y+.05*max(0, t-.3)*0+np.where(c > 0, c**3*.05*t, 0)), np.where(c > 0, np.sign(c)*np.abs(c)**1.5*f, -np.abs(c)**.9*r)]*k
    ys = np.unique(np.r_[np.linspace(.98, 1.48, 22), 1.13, 1.155, 1.40, 1.425]); m.add(solid([hull(y) for y in ys], lambda i, j: (lambda y: RED if y < 1.13 else (WHT if y < 1.155 or y > 1.425 else (RST if (j*7+i*3) % 23 == 0 else HUL)))((ys[i]+ys[min(i+1, len(ys)-1)])/2), b.torso_w)); dk = hull(1.48); m.add(solid([dk*[.97, 1, .97]+v3(0, .0, 0), dk*[.95, 1, .95]+v3(0, .012, 0)*k], DEK, 'UpperChest'))
    for s in (1, -1):     # portholes, rail, anchor pipe
        for i, j in enumerate((7, 11, 15)): p = hull(1.30)[j if s > 0 else 56-j]; d = unit(v3(p[0], 0, p[2]*.6)); m.add(torus(p+d*.004*k, .026*k, .007*k, WHT, d, 'Chest', 16, 6), disc(p-d*.01*k, d, [(0, .024*k), (.016*k, .022*k), (.02*k, .01)], GLO, 'Chest', 14))
    rail = [dk[i % 56]*[.95, 1, .95]+v3(0, .085, 0)*k for i in range(-17, 18)]; m.add(tube(rail, [.007*k]*35, WHT, 'UpperChest', k=7, steps=50)); m.add([tube([dk[i % 56]*[.95, 1, .95], rail[i+17]], [.006*k]*2, WHT, 'UpperChest', k=6, steps=3) for i in range(-16, 17, 4)])
    # wheelhouse head with lit windows
    def bx(y, x, z0, z1): return np.array([b.hp(*p) for p in ((-x, y, z1), (-x*.55, y, z1+.10), (x*.55, y, z1+.10), (x, y, z1), (x, y, z0), (x*.5, y, z0), (-x*.5, y, z0), (-x, y, z0))])
    hy = ((-.22, .50, -.50, .42), (.26, .50, -.50, .42), (.30, .53, -.50, .45), (.66, .53, -.50, .45), (.70, .50, -.50, .42), (.80, .62, -.60, .56), (.88, .62, -.60, .56), (.92, .50, -.5, .44)); m.add(solid([bx(*q) for q in hy], lambda i, j: GLO if i == 2 and j != 5 else (RED if i == 5 else WHT), 'Head'))
    for x, z in ((-.53, .45), (-.29, .55), (0, .56), (.29, .55), (.53, .45), (.53, 0), (-.53, 0)): m.add(box(v3(.07, .44, .07)*H, WHT, .2, 'Head').xf(t=b.hp(x, .48, z)))
    for s in (1, -1): m.add(lock([b.hp(.09*s, .55, .585), b.hp(.22*s, .50, .575), b.hp(.36*s, .58, .53)], .15*H, .04*H, DRK, (0, 0, 1), 'Head', 8, root=.3, peak=.5))
    m.add(tube([b.hp(0, .90, 0), b.hp(0, 1.5, 0), b.hp(0, 1.95, -.05)], [.04*H, .035*H, .02*H], DRK, 'Head', k=8, steps=6), tube([b.hp(-.34, 1.45, 0), b.hp(.34, 1.45, 0)], [.025*H]*2, DRK, 'Head', k=7, steps=3), ball(b.hp(0, 1.62, .07), .085*H, GLO, 'Head', 12, 8)); m.add([ball(b.hp(.34*s, 1.45, 0), .055*H, Mat('#ff5a5a', 0, .9) if s > 0 else Mat('#6aff9a', 0, .9), 'Head', 10, 7) for s in (1, -1)])
    # twin funnels, smoke gone to ice
    for s in (1, -1): m.add(disc(v3(.13*s, 1.36, -.20)*k, (.18*s, 1, -.28), [(0, .075*k), (.20*k, .070*k), (.25*k, .070*k), (.31*k, .068*k), (.36*k, .074*k), (.38*k, .074*k), (.37*k, .055*k)], lambda i, j: RED if i == 2 else (DRK if i > 3 else WHT), 'UpperChest', 20)); m.add(shards(v3(.22*s, 1.86, -.36)*k, 6, .11*k, .05*k, [IC2, ICE, INK2], 'UpperChest', 20+s, (1, 1.3, 1)))
    # lifebuoys at the shoulders under a crust of ice
    S = b.p('LeftUpperArm'); ax = unit(v3(.85, .5, 0)); B = torus(S+v3(.055, .01, 0)*k, .118*k, .036*k, WHT, ax, 'LeftUpperArm', 32, 10); B.mats = [RED if (i//20) % 8 in (0, 1) else WHT for i in range(len(B.F))]; P = [B]; rg = np.random.default_rng(6)
    for i in range(9): d = unit(v3(rg.uniform(.1, .9), 1, rg.uniform(-.9, .9))); c = S+(v3(.02, .03, 0)+d*.06)*k; l = rg.uniform(.10, .21)*k; P.append(lock([c, c+d*l*.5, c+d*l], .065*k, .035*k, ICE if i % 2 else IC2, None, 'LeftUpperArm', 6, center=S-v3(0, .2, 0), root=1, peak=.1, blend=0))
    m.add(b.both(*P)); m.add(b.sleeve(.05, .55, DRK, .008), b.sleeve(.50, .99, lambda t, a: WHT if t < .53 or t > .95 else (RST if (int(t*40)+int(a/40)) % 7 == 0 else HUL), lambda t: .022+.014*smooth(t, .6, .98), cuts=(.53, .95), n=3.), b.hand_parts(HU2, HU2))
    for i in range(4): t = .60+.08*i; m.add(b.both(lock([b.sh+(b.wrist-b.sh)*t+v3(.05, .03, 0)*k, b.sh+(b.wrist-b.sh)*t+v3(.11, .07, 0)*k, b.sh+(b.wrist-b.sh)*t+v3(.15, .13, -.01)*k], .05*k, .03*k, ICE if i % 2 else IC2, (0, 0, 1), 'LeftLowerArm', 6, root=1, peak=.1)))
    # torn sail and hawser for a skirt, sea boots
    m.add(b.skirt(1.05, .36, .16, lambda y, d: HU2 if (d // 36) % 2 else Mat('#cfd9d6'), .030, (10, 350), 56, .012, 16, chains=9, hem=rag(13, .55, 5), inner=DRK, segs=3)); m.add([torus(v3(0, 1.03-.028*i, 0)*k, .170*k, .018*k, ROP if i % 2 else Mat('#b99a62'), (.05*i, 1, 0), 'Hips', 36, 7) for i in range(3)])
    cable(b, m, 'Rope', [v3(.17, 1.0, .12)*k, v3(.22, .82, .16)*k, v3(.20, .62, .16)*k, v3(.22, .46, .18)*k], .016*k, ROP, 'Hips', lambda p, bn: [torus(p-v3(0, .05, 0)*k, .045*k, .015*k, RED, (0, 0, 1), bn, 18, 7)]); m.add(b.trouser(-.05, .6, DRK, .012), b.trouser(.52, 1.0, lambda t, a: RED if t < .57 else HU2, lambda t: .030-.010*t, cuts=(.57,)), b.shoe(HU2, DRK, 1.25, 1.5))
    return b, m, 'axe', humanoid('axe', 1.55, .35, hunch=4, wide=.10, boss=True, walk=1.05), None

def partition():
    """Cassian Thole on both sides of the door."""
    b = Build(3.5, shoulder=1.06, girth=.95, leg=.95, head=1.05, hand=1.15, armlen=1.05); b.coat_max = 48; m = Model(); k = b.k; H = b.headh
    G1, G2, W1, W2, BLK, LILAC, LIT, SIL, SHIRT = Mat('#4b4e5c'), Mat('#353844'), Mat('#f3f1fa'), Mat('#d8d3ea'), Mat('#1e1e26'), Mat('#6d4fc4'), Mat('#8f5cff', 0, .5, .5), Mat('#dfe0ea', 1.), Mat('#bdb9cc'); L = lambda a: a % 360 < 180
    hd = b.head_part(BLK, nose=0); hd.surface = 'body'; hd.uv = None; m.add(hd, b.neck_part(BLK))
    M = mask(b, W1, .0, .96, eyes=((-.155, .45, 6), (.155, .45, -6)), esize=(.22, .07), chin=.03); q = M[0]; cx = q.V[q.F].mean(1)[:, 0]; q.mats = [Mat('#565a6b') if x > 0 else W1 for x in cx]; m.add(M)
    m.add(tube([b.hp(0, 1.02, .28), b.hp(0, .80, .405), b.hp(0, .55, .42), b.hp(0, .36, .475), b.hp(0, .24, .42), b.hp(0, -.01, .40)], [.018*H]*6, LIT, 'Head', k=7, steps=22))
    m.add(b.scalp(BLK, line=.60, back=-.5, off=.02)); c = b.hp(0, .5, -.04)
    for s, ha, hb in ((1, Mat('#9a9eab'), Mat('#7d8190')), (-1, Mat('#ffffff'), W2)):
        for i, a in enumerate(np.linspace(4, 168, 13)):
            r = np.radians(a); d = v3(np.sin(r)*s, .45+.35*np.cos(r), np.cos(r)*.9); root = b.skull(d, .01); up = .22+.10*(i % 2); m.add(lock([root, b.skull(unit(d)+v3(0, .55, -.25), up), b.skull(unit(d)+v3(.1*s, .7, -1.1), up+.22+(.35 if i > 7 else .1))], .25*H, .07*H, ha if i % 2 else hb, None, 'Head', center=c, steps=9, root=.6, peak=.4))
    # suit split down the middle, seam alight
    m.add(b.torso(.86, 1.462, lambda y, a: SHIRT if L(a) else W1, .008), b.trouser(-.10, .99, G2, .014, side=False)); rt = b.trouser(-.10, .99, W2, .014); m.add(rt[1]); m.add([p for p, s in zip(b.shoe(BLK, BLK, 1.0, .9), (1, 1, 0, 0)) if s], [p for p, s in zip(b.shoe(W1, LILAC, 1.0, .9), (0, 0, 1, 1)) if s])
    gap = lambda y: 4+22*smooth(y, 1.16, 1.44); m.add(b.jacket(.98, 1.465, lambda y, a: (G2 if a < gap(y)+15 else G1) if L(a) else (W2 if a > 345-gap(y) else W1), .024, gap, .012, inner=LILAC, k=48)); m.add(tube([v3(0, 1.45, .078)*k, v3(0, 1.34, .135)*k, v3(0, 1.20, .142)*k, v3(0, 1.0, .125)*k], [(.014*k, .01), (.024*k, .01), (.028*k, .01), (.010*k, .01)], LIT, b.torso_w, k=8, steps=14))
    sl = b.sleeve(-.07, .94, G1, lambda t: .018+.008*t); m.add(sl[0]); m.add(b.sleeve(-.07, .94, W1, lambda t: .018+.008*t)[1]); m.add(b.hand_parts(W1, W1)); m.add(b.sleeve(.90, .97, lambda t, a: LIT, .030, steps=4))
    m.add(b.skirt(1.03, .22, .26, lambda y, d: (G2 if y < .26 else G1) if L(d) else (W2 if y < .26 else W1), .030, (9, 351), 60, .014, 18, chains=10, cuts=(.26,), inner=LILAC, segs=3)); m.add(b.jacket(1.37, 1.55, lambda y, a: G2 if L(a) else W2, lambda y: .035+.35*max(0, y-1.45), lambda y: 48-90*max(0, y-1.46), .012, inner=LILAC, n=2.2))
    # a door for each world, hung from his shoulders like wings
    for s, d1, d2 in ((1, G1, G2), (-1, W1, W2)):
        R = rot((0, 1, 0), -34*s)@rot((0, 0, 1), -7*s); o = v3(.12*s, 1.46, -.24)*k; bn = 'UpperChest'
        for p in (box(v3(.46, 1.04, .045)*k, d1, .12, bn).xf(t=v3(.28*s, -.14, 0)*k), *(box(v3(.33, .36, .060)*k, d2, .10, bn).xf(t=v3(.28*s, y, 0)*k) for y in (.10, -.38)), *(box(v3(.27, .30, .066)*k, d1, .10, bn).xf(t=v3(.28*s, y, 0)*k) for y in (.10, -.38)), ball(v3(.45*s, -.14, .045)*k, .024*k, SIL, bn, 12, 8), ball(v3(.45*s, -.14, -.045)*k, .024*k, SIL, bn, 12, 8), box(v3(.012, 1.08, .07)*k, LIT, .2, bn).xf(t=v3(.515*s, -.14, 0)*k), box(v3(.47, .012, .07)*k, LIT, .2, bn).xf(t=v3(.28*s, .39, 0)*k)): m.add(p.xf(R, o))
    m.add(shards(b.hp(0, 1.05, -.2), 12, .62*H, .06*H, [G1, W1, LIT], 'Head', 31, (1.1, .5, 1), .75)); m.add(torus(b.hp(0, .95, -.55), .80*H, .022*H, LIT, (0, 0, 1), 'Head', 48, 7), torus(b.hp(0, .95, -.55), .92*H, .012*H, SIL, (0, 0, 1), 'Head', 48, 6))
    return b, m, 'magic', hover(humanoid('magic', 1.3, .25, hunch=0, boss=True), .14), None

def ovi():
    import heroes; b, m, f = heroes.CAST['ovi'](); return b, m, 'sword', humanoid('sword', 1.0, .06, hunch=1, wide=0, a2='light_2', heavy='heavy_1', walk=1., boss=True), f

def pitchfork(c, body, steel, wrap):
    m = Model(); st, bd, cc, wr = Mat(steel, 1.), Mat(body), Mat(c, 0, .6), Mat(wrap); R = weapons.rod; m.add(R(-.82, 1.0, .018, bd, 9), R(-.10, .10, .023, wr), R(.40, .62, .023, wr), R(.96, 1.05, .028, st, 10))
    for z in (-.14, -.048, .048, .14): m.add(tube([(0, 1.02, 0), (0, 1.07, z*.8), (0, 1.16, z), (0, 1.34, z*1.02), (0, 1.48, z*.96)], [.014, .016, .014, .011, .002], st, None, k=8, steps=14))
    m.add(tube([(0, .62, .02), (.03, .75, .03), (-.02, .85, .02), (.02, .97, .03)], [.006]*4, cc, None, k=6, steps=14)); m.tip = (0, 1.45, 0); return m
def anchor(c, body, steel, wrap):
    m = Model(); st, bd, cc, wr = Mat(steel, 1.), Mat(body, 1.), Mat(c, 1., .3), Mat(wrap); m.add(tube([(0, -.42, 0), (0, .2, 0), (0, .74, 0)], [(.018, .022), (.020, .025), (.028, .034)], bd, None, k=10, steps=8), weapons.rod(-.10, .08, .026, wr), weapons.rod(-.36, -.22, .026, wr), torus((0, -.47, 0), .045, .013, st, (1, 0, 0), k=18, j=7), box((.05, .035, .30), st, .25).xf(t=(0, .36, 0)))
    for s in (1, -1): m.add(tube([(0, .76, 0), (0, .74, .13*s), (0, .64, .24*s), (0, .50, .29*s)], [(.034, .046), (.032, .042), (.026, .034), (.010, .012)], st, None, k=10, up=(1, 0, 0), steps=14), lock([(0, .46, .30*s), (0, .55, .285*s), (0, .68, .25*s)], .16, .022, bd, (0, 0, s), None, 8, root=.3, peak=.5)); m.add([lock([(x, .70, z*s), (x*2.2, .80, z*1.15*s), (x*2.6, .92, z*1.25*s)], .05, .03, cc, (0, 0, 1), None, 6, root=1, peak=.1) for x, z in ((.018, .06), (-.018, .12), (.012, .19))])
    m.tip = (0, .74, .25); return m
ALL = dict(night_shift=night_shift, tenant=tenant, mother_crucible=mother_crucible, last_ferry=last_ferry, partition=partition, ovi=ovi)
PALETTE = dict(night_shift=('#7df3ff', '#3a3e4c', '#ffcf1a', '#1b1c26'), tenant=('#c8ff7a', '#7a5636', '#b9bcae', '#d9bd8a'), mother_crucible=('#ff6a2a', '#4a3f4d', '#ffd98a', '#33293a'), last_ferry=('#9df5ff', '#3d5560', '#8aa3aa', '#d8c08a'), partition=('#a97dff', '#4b4e5c', '#f3f1fa', '#1e1e26'))
SIZE = dict(night_shift=2.5, tenant=2.1, mother_crucible=2.0, last_ferry=2.15, partition=2.0); MAKE = dict(tenant=pitchfork, last_ferry=anchor)
