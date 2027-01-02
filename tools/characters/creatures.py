"""Remnants that do not stand on two legs: the hound (own four-legged rig) and the flicker (floating lamp).

Hound channels: h hips offset, hr hips (yaw,pitch,roll), s chest relative to hips, nk neck relative to chest, hd head relative to
the world, jw jaw opening, tl tail (yaw,pitch), a1/a2 left/right front paw and b1/b2 left/right hind paw (x,z,lift,pitch) from rest,
fa/ha 0..1 how much the front/hind legs follow the body instead of the ground, fl whole body (flip,spin,tilt).
"""
import numpy as np
from geo import *
from rig import Clip, Solver, eul, rx, axang, frame, quat
import rig
from enemies import INK, INK2, BONE, BONE2, VIO, EYE, shards, crack, rag, remnant, mask, belt, humanoid
from body import Build
D = dict
Q0 = dict(nk=(0, 0, 0), jw=0., tl=(0, 0), a1=(0, 0, 0, 0), a2=(0, 0, 0, 0), b1=(0, 0, 0, 0), b2=(0, 0, 0, 0), fa=0., ha=0., hd=(0, 4, 0))

class Beast:
    """Joints of the four-legged rig. Front legs reuse arm names so sockets and effects keep working."""
    def __init__(s):
        J = {'Root': ((0, 0, 0), None), 'Hips': ((0, .86, -.42), 'Root'), 'Spine': ((0, .88, -.12), 'Hips'), 'UpperChest': ((0, .88, .16), 'Spine'), 'Neck': ((0, .98, .36), 'UpperChest'), 'Head': ((0, 1.16, .54), 'Neck'), 'Jaw': ((0, 1.115, .62), 'Head'), 'WeaponR': ((0, 1.08, .92), 'Head'), 'Tail0': ((0, .88, -.60), 'Hips'), 'Tail1': ((0, .80, -.76), 'Tail0')}
        for S, m in (('Left', 1), ('Right', -1)):
            for n, p, q in (('UpperArm', (.125, .80, .27), 'UpperChest'), ('LowerArm', (.15, .52, .15), S+'UpperArm'), ('Hand', (.15, .125, .25), S+'LowerArm'), ('UpperLeg', (.11, .82, -.46), 'Hips'), ('LowerLeg', (.155, .50, -.29), S+'UpperLeg'), ('Foot', (.15, .31, -.64), S+'LowerLeg'), ('Toes', (.15, .06, -.55), S+'Foot')): J[S+n] = ((p[0]*m, p[1], p[2]), q)
        s.J = {b: (np.array(p, float), q) for b, (p, q) in J.items()}; s.k = 1.
    def add_bone(s, n, p, q): s.J[n] = (np.asarray(p, float), q)
    def p(s, b): return s.J[b][0]
    skeleton = Build.skeleton; both = Build.both

class BeastSolver(Solver):
    def __init__(s, b): s.b = b; s.J = J = {n: p for n, (p, q) in b.J.items()}; s.par = {n: q for n, (p, q) in b.J.items()}; s.k = 1.; s.off = {n: J[n]-(J[s.par[n]] if s.par[n] else 0) for n in J}
    def pose(s, P):
        J, off = s.J, s.off; G = {'Root': np.eye(3)}; X = {'Root': np.zeros(3)}; Hr = eul(P['hr']); G['Hips'] = Hr; X['Hips'] = J['Hips']+P['h']
        def put(n, R): q = s.par[n]; X[n] = X[q]+G[q]@off[n]; G[n] = R
        put('Spine', Hr@eul(P['s']*.5)); put('UpperChest', G['Spine']@eul(P['s']*.5)); C = G['UpperChest']; put('Neck', C@eul(P['nk']))
        q0 = G['Neck'].T@eul(P['hd']); a = np.arccos(np.clip((np.trace(q0)-1)/2, -1, 1)); ax = np.array([q0[2, 1]-q0[1, 2], q0[0, 2]-q0[2, 0], q0[1, 0]-q0[0, 1]]); put('Head', G['Neck']@axang(ax, min(a, 1.3)) if a > 1e-4 else G['Neck'])
        put('Jaw', G['Head']@rx(float(P['jw']))); put('WeaponR', G['Head']); ty, tp = P['tl']; put('Tail0', Hr@eul((ty*.6, tp*.6, 0))); put('Tail1', G['Tail0']@eul((ty*.7, tp*.5, 0)))
        for S, f, h in (('Left', 'a1', 'b1'), ('Right', 'a2', 'b2')):
            dx, dz, up, pit = P[f]; w = float(P['fa']); d = v3(dx, up, dz); rest = J[S+'Hand']; g = rest+d; bd = X['UpperChest']+C@(rest-J['UpperChest']+d); H = g*(1-w)+bd*w
            put(S+'UpperArm', C); A = X[S+'UpperArm']; r1, r2 = off[S+'LowerArm'], off[S+'Hand']; K, H, p = s.limb(A, H, np.linalg.norm(r1), np.linalg.norm(r2), C@v3(0, -.15, -1)); z = v3(0, 0, -1); G[S+'UpperArm'] = frame(K-A, p)@frame(r1, z).T; X[S+'LowerArm'] = K; G[S+'LowerArm'] = frame(H-K, p)@frame(r2, z).T; X[S+'Hand'] = H; G[S+'Hand'] = (np.eye(3) if w < .5 else C)@rx(pit)
            dx, dz, up, pit = P[h]; w = float(P['ha']); d = v3(dx, up, dz); rest = J[S+'Toes']; g = rest+d; bd = X['Hips']+Hr@(rest-J['Hips']+d); T = g*(1-w)+bd*w; B = np.eye(3) if w < .5 else Hr
            r1, r2, r3 = off[S+'LowerLeg'], off[S+'Foot'], off[S+'Toes']; put(S+'UpperLeg', Hr); A = X[S+'UpperLeg']; M = B@rx(pit*.55+(T[2]-A[2]-(rest[2]-J[S+'UpperLeg'][2]))*-35); F = T-M@r3; K, F, p = s.limb(A, F, np.linalg.norm(r1), np.linalg.norm(r2), Hr@v3(0, .2, 1)); z = v3(0, 0, 1)
            G[S+'UpperLeg'] = frame(K-A, p)@frame(r1, z).T; X[S+'LowerLeg'] = K; G[S+'LowerLeg'] = frame(F-K, p)@frame(r2, z).T; X[S+'Foot'] = F; G[S+'Foot'] = frame(T-F, B@z)@frame(r3, z).T if np.linalg.norm(T-F) > .02 else M; X[S+'Toes'] = F+G[S+'Foot']@r3; G[S+'Toes'] = B@rx(pit)
        hp = X['Hips']
        if np.abs(P['fl']).max() > .01:
            M = rig.ry(P['fl'][1])@rx(P['fl'][0])@rig.rz(P['fl'][2]); c = (X['Hips']+X['UpperChest'])/2; hp = c+M@(hp-c)
            for n in G:
                if n != 'Root': G[n] = M@G[n]
        return G, hp

# ------------------------------------------------------------------ hound motion
def beast_gait(L, stride, lift, phases, stance, *, bob=.02, pitch=3., flex=0., low=0., head=4., base=None, lean=0., way=0.):
    wx, wz = np.sin(np.radians(way)), np.cos(np.radians(way))
    def post(T, o):
        p = T/L; w = 2*np.pi*p
        for c, ph in phases.items():
            u = (p+ph) % 1.; a = u/stance; b = (u-stance)/(1-stance); z = np.where(u < stance, stride/2-stride*a, -stride/2+stride*(b*b*(3-2*b))); y = np.where(u < stance, 0, lift*np.sin(np.pi*np.clip(b, 0, 1)))
            o[c] = np.c_[z*wx, z*wz, y, np.where(u < stance, interp(np.clip(a, 0, 1), [0, .2, .6, 1], [-8, 0, 0, 35]), interp(np.clip(b, 0, 1), [0, .5, 1], [45, 50, -8]))]
        n = 1 if flex else 2; o['h'][:, 1] += -low+bob*np.cos(n*w); o['hr'][:, 1] += lean+pitch*np.sin(n*w); o['s'][:, 1] += -pitch*1.2*np.sin(n*w)+flex*np.cos(w); o['hr'][:, 0] += 3*np.sin(w); o['s'][:, 0] -= 5*np.sin(w); o['nk'][:, 1] += head*.5*np.sin(n*w+.8); o['tl'][:, 0] += 14*np.sin(w); o['tl'][:, 1] += 8*np.sin(n*w)
    c = Clip(L, {**Q0, **(base or {})}, [], loop=True, post=post); c.speed = stride/(stance*L); return c
def hound_clips():
    st = {**rig.DEFAULT, **Q0, **D(h=(0, -.05, -.02), hr=(0, 5, 0), s=(0, 0, 0), nk=(0, 20, 0), hd=(0, 8, 0), jw=4., tl=(0, 0), a1=(.02, .10, 0, 0), a2=(-.02, -.02, 0, 0), b1=(.02, -.04, 0, 0), b2=(-.02, .08, 0, 0))}
    al = lambda *k: {q: st[q] for q in (k or [*Q0, 'h', 'hr', 's', 'fl'])}; c = {}
    def osc(a=1.):
        def post(T, o): w = 2*np.pi*T/T[-1]; o['h'][:, 1] += .010*a*np.sin(w); o['s'][:, 1] += 1.6*a*np.sin(w); o['nk'][:, 1] -= 2*a*np.sin(w-.5); o['jw'] += 3*a*np.sin(2*w); o['tl'][:, 0] += 12*a*np.sin(w)
        return post
    c['idle'] = Clip(2.2, st, [], loop=True, post=osc()); low = D(h=(0, -.14, -.03), hr=(0, 7, 0), nk=(0, 34, 0), hd=(0, 2, 0), jw=14.)
    c['battle_idle'] = Clip(1.8, {**st, **low, 'a1': (.05, .14, 0, 0), 'a2': (-.05, .0, 0, 0)}, [], loop=True, post=osc(1.3))
    c['walk'] = beast_gait(.62, .54, .10, dict(b1=0, a1=.75, b2=.5, a2=.25), .62, bob=.014, pitch=1.8, low=.04, base=D(nk=(0, 18, 0), hd=(0, 8, 0), jw=6.))
    for n, way in (('walk_b', 180), ('strafe_l', 90), ('strafe_r', -90)): c[n] = beast_gait(.50, .36 if way == 180 else .28, .08, dict(b1=0, a1=.5, b2=.5, a2=0), .58, bob=.012, pitch=1.2, low=.10, base={**low, 'jw': 16.}, way=way)
    flinch = D(h=(0, -.14, -.12), hr=(0, -4, 0), nk=(0, -4, 0), hd=(0, 16, 0), jw=0.); c['guard_hit'] = Clip(.3, {**st, **low}, [(.05, flinch)], cancel=.16)
    air = D(h=(0, .02, 0), hr=(0, 8, 0), s=(0, -6, 0), nk=(0, 10, 0), hd=(0, 10, 0), jw=20., fa=1., ha=1., a1=(.04, .22, .06, 30), a2=(-.04, .16, .10, 34), b1=(.03, -.20, .06, 50), b2=(-.03, -.14, .10, 46), tl=(0, 40)); c['fall'] = Clip(.7, {**st, **air}, [(.35, D(a1=(.04, .16, .10, 34), a2=(-.04, .22, .06, 30), b1=(.03, -.14, .10, 46), b2=(-.03, -.20, .06, 50), tl=(0, 30)))], loop=True)
    c['land'] = Clip(.35, st, [(0, air), (.09, D(h=(0, -.22, .02), hr=(0, 6, 0), nk=(0, 44, 0), hd=(0, 10, 0), jw=4., fa=0., ha=0., a1=(.06, .12, 0, 0), a2=(-.06, .04, 0, 0), b1=(.04, -.02, 0, 0), b2=(-.04, .06, 0, 0))), (.35, al(*air))])
    c['run'] = beast_gait(.46, 1.05, .24, dict(b1=0, b2=.10, a1=.55, a2=.45), .34, bob=.05, pitch=8, flex=13, low=.10, head=10, base=D(nk=(0, 26, 0), hd=(0, 4, 0), jw=18., tl=(0, -30)))
    rear = D(h=(0, -.06, -.10), hr=(0, -34, 0), s=(0, -14, 0), nk=(0, 4, 0), fa=1., a1=(.02, .06, .20, 40), a2=(-.02, .12, .26, 40))
    c['alert'] = Clip(.7, st, [(.14, D(h=(0, -.12, -.04), nk=(0, 40, 0), hd=(0, 16, 0), jw=0.)), (.34, D(h=(0, -.02, .02), nk=(0, -14, 0), hd=(0, -34, 0), jw=34., tl=(0, 40), s=(0, -6, 0))), (.52, D(nk=(0, -12, 0), hd=(0, -30, 0), jw=30.)), (.7, al())])
    cr = D(h=(0, -.20, -.14), hr=(0, 4, 0), s=(0, 5, 0), nk=(0, 42, 0), hd=(0, -2, 0), jw=22., a1=(.05, .10, 0, 0), a2=(-.05, .02, 0, 0), b1=(.03, .05, 0, 0), b2=(-.03, .14, 0, 0), tl=(0, -20))
    c['telegraph'] = Clip(.6, st, [(.3, cr), (.6, {**cr, 'h': (0, -.22, -.17)})], hold=True); c['ready_attack'] = Clip(.42, {**st, **low}, [(.2, cr), (.42, cr)], hold=True)
    # snapping bite, claw swipe, pounce
    b1 = D(h=(0, -.06, .16), hr=(0, 4, 0), s=(0, 0, 0), nk=(0, 24, 6), hd=(0, -2, 10), jw=42., a1=(.05, .36, 0, 0), a2=(-.05, .22, 0, 0), b1=(.02, -.10, 0, 20), b2=(-.02, .0, 0, 10))
    c['attack_1'] = Clip(.84, st, [(.24, cr), (.34, b1), (.38, {**b1, 'jw': 0., 'h': (0, -.07, .20)}), (.50, {**b1, 'jw': 0., 'hd': (26, 6, 24), 'nk': (20, 30, 0)}), (.84, al())], hits=[(.32, .42)], cancel=.55, lunge=.9)
    sw = D(h=(0, -.04, -.02), hr=(8, -12, 0), s=(18, -16, 0), nk=(0, 16, 0), hd=(0, 4, 0), jw=26., a2=(-.20, .16, .50, 60), a1=(.04, .12, 0, 0))
    c['attack_2'] = Clip(.84, st, [(.24, sw), (.33, {**sw, 'h': (0, -.05, .10), 'hr': (0, -4, 0), 's': (-10, 0, 0), 'a2': (.06, .52, .28, 10)}), (.42, {**sw, 'h': (0, -.10, .14), 'hr': (-8, 6, 0), 's': (-22, 6, -6), 'a2': (.30, .28, .02, 0), 'nk': (0, 28, 0)}), (.56, {**sw, 'h': (0, -.10, .12), 'hr': (-8, 6, 0), 's': (-20, 6, -6), 'a2': (.28, .26, 0, 0), 'nk': (0, 28, 0)}), (.84, al())], hits=[(.29, .42)], cancel=.58, lunge=.8)
    fly = D(h=(0, .30, .20), hr=(0, -14, 0), s=(0, -8, 0), nk=(0, 20, 0), hd=(0, 2, 0), jw=44., fa=1., ha=1., a1=(.05, .34, .30, -20), a2=(-.05, .30, .26, -20), b1=(.0, -.34, .16, 60), b2=(0, -.30, .12, 60), tl=(0, -10))
    def pounce(w, pre, L): return Clip(L, st, [(w*.55, cr), (w, {**cr, 'h': (0, -.26, -.20)}), (w+.10, {**fly, 'hr': (0, -24, 0), 'h': (0, .12, .05)}), (w+.22, fly), (w+.34, D(h=(0, -.16, .26), hr=(0, 12, 0), s=(0, 4, 0), nk=(0, 34, 0), hd=(0, 14, 0), jw=6., fa=0., ha=0., a1=(.08, .44, 0, 0), a2=(-.08, .36, 0, 0), b1=(.04, .22, 0, 0), b2=(-.04, .30, 0, 0))), (w+.56, D(h=(0, -.15, .24), hr=(0, 11, 0), jw=10., hd=(0, 6, 0))), (L, al())], hits=[(w+.12, w+.33)], cancel=w+.6, lunge=3.)
    c['attack_heavy'] = pounce(.50, cr, 1.30); c['attack'] = pounce(.20, cr, 1.10)
    howl = D(h=(0, -.10, -.06), hr=(0, -10, 0), s=(0, -12, 0), nk=(0, -34, 0), hd=(0, -62, 0), jw=36., tl=(0, 20), a1=(.03, .10, 0, 0), a2=(-.03, .08, 0, 0), b1=(.03, .12, 0, 0), b2=(-.03, .16, 0, 0))
    c['cast'] = Clip(1.3, st, [(.22, {**cr, 'hd': (0, 20, 0)}), (.50, howl), (.95, {**howl, 'hd': (0, -66, 4)}), (1.3, al())], hits=[(.50, .60)], cancel=.95)
    c['guard'] = Clip(1.4, {**st, **D(h=(0, -.20, -.10), hr=(0, 2, 0), nk=(0, 52, 0), hd=(0, 30, 0), jw=0., tl=(0, 20), a1=(.06, .08, 0, 0), a2=(-.06, .04, 0, 0))}, [], loop=True, post=osc(.6))
    rec = D(h=(0, .02, -.14), hr=(0, -16, 0), s=(0, -12, 4), nk=(10, -16, 0), hd=(14, -30, 12), jw=30., a1=(.12, .14, .30, 40), a2=(-.10, .10, .18, 30))
    c['parried'] = Clip(.9, st, [(.08, rec), (.30, {**rec, 'h': (0, -.04, -.20)}), (.50, D(h=(0, -.12, -.12), hr=(0, 6, 0), s=(0, 4, 0), nk=(0, 30, 0), hd=(0, 20, 0), a1=(.06, -.04, 0, 0), a2=(-.06, -.10, 0, 0))), (.9, al())])
    c['hit'] = Clip(.36, st, [(.06, D(h=(.03, -.10, -.08), hr=(-6, 4, 6), s=(-14, 2, 6), nk=(-18, 24, 0), hd=(-34, 18, 16), jw=26.)), (.36, al())]); c['stagger'] = Clip(.72, st, [(.08, D(h=(.06, -.14, -.14), hr=(-12, 6, 10), s=(-20, 4, 8), nk=(-24, 20, 0), hd=(-50, 16, 24), jw=34., a1=(.16, .0, .10, 20), b1=(.10, -.08, 0, 0))), (.34, D(h=(.03, -.20, -.12), hr=(-6, 8, 4), nk=(-6, 44, 0), hd=(-16, 36, 8), a1=(.14, .02, 0, 0))), (.72, al())])
    lim = D(h=(0, -.26, -.04), hr=(0, 6, 5), s=(0, 8, 0), nk=(8, 58, 0), hd=(16, 62, 14), jw=22., tl=(0, -40), a1=(.14, .14, 0, 0), a2=(-.14, .0, 0, 0), b1=(.08, .0, 0, 0), b2=(-.08, .14, 0, 0))
    c['stunned'] = Clip(1.8, {**st, **lim}, [(.45, D(h=(.03, -.27, -.04), hd=(26, 64, 20))), (.9, D(h=(0, -.29, -.03))), (1.35, D(h=(-.03, -.27, -.04), hd=(4, 64, 4)))], loop=True)
    air = D(h=(0, .05, 0), hr=(0, 0, 0), s=(0, -16, 0), nk=(0, -20, 0), hd=(0, -40, 20), jw=30., fa=1., ha=1., a1=(.10, .10, .16, 50), a2=(-.08, .20, .24, 40), b1=(.10, .14, .12, 40), b2=(-.08, .02, .18, 40), tl=(20, 30), fl=(-46, 0, 30))
    c['launched'] = Clip(.42, st, [(0, D(fl=(0, 0, 0))), (.08, D(h=(0, -.14, 0), fl=(4, 0, 4))), (.42, air)], hold=True); c['airborne'] = Clip(1.1, {**st, **air}, [(.55, D(fl=(-58, 10, 44), a1=(.10, .18, .22, 50), b2=(-.08, .10, .14, 40)))], loop=True)
    c['air_hit'] = Clip(.34, {**st, **air}, [(.06, D(fl=(-30, 8, 20), s=(14, 20, 0), hd=(0, 30, 0)))])
    lie = D(h=(0, -.66, 0), hr=(0, 0, 0), s=(8, 4, 0), nk=(10, 20, 0), hd=(20, 10, 0), jw=14., fa=1., ha=1., a1=(.0, .16, .06, 30), a2=(.0, .24, .10, 30), b1=(.0, .14, .06, 30), b2=(0, .22, .10, 30), tl=(10, 10), fl=(0, 0, 82))
    c['slammed'] = Clip(.6, {**st, **air}, [(.10, {**lie, 'h': (0, -.68, 0)}), (.20, {**lie, 'h': (0, -.46, 0), 'fl': (0, 0, 70)}), (.32, lie), (.6, lie)], hold=True)
    c['getup'] = Clip(1.0, {**st, **lie}, [(.2, D(h=(0, -.64, 0), fl=(0, 0, 70), hd=(10, 0, -20))), (.5, D(h=(0, -.34, 0), fl=(0, 0, 12), fa=.0, ha=.0, a1=(.1, .1, 0, 0), a2=(-.1, .1, 0, 0), b1=(.06, .1, 0, 0), b2=(-.06, .1, 0, 0), nk=(0, 40, 0), hd=(0, 20, 0))), (.7, D(h=(0, -.12, 0), fl=(0, 0, 0))), (1.0, al())], hold=True)
    up = D(h=(0, .16, .10), hr=(0, -40, 0), s=(0, -20, 0), nk=(0, -10, 0), hd=(0, -40, 10), jw=32., fa=1., ha=1., a1=(.08, .0, .2, 50), a2=(-.08, .08, .26, 50), b1=(.06, .06, .05, 30), b2=(-.06, -.04, .1, 30))
    c['grappled'] = Clip(.5, st, [(.10, up), (.5, {**up, 'hd': (0, -44, -8)})], hold=True)
    pin = {**lim, **D(h=(0, -.30, -.06), nk=(0, 20, 0), hd=(0, -6, 0), jw=36.)}
    c['deathblown'] = Clip(1.6, {**st, **lim}, [(.06, D(h=(0, -.20, -.12), hd=(0, -20, 0))), (.18, pin), (.72, {**pin, 'h': (0, -.32, -.05)}), (.86, {**rec, 'fl': (0, 0, 10)}), (1.25, lie), (1.6, lie)], hold=True)
    c['death'] = Clip(1.4, st, [(.10, rec), (.45, {**lim, 'h': (0, -.34, 0)}), (.62, {**lim, 'h': (0, -.36, 0), 'fl': (0, 0, 10)}), (1.0, lie), (1.4, lie)], hold=True)
    return c

# ------------------------------------------------------------------ models
def hound():
    b = Beast(); m = Model(); P = b.p; V = lambda *a: v3(*a)
    W = chain(['Hips', 'Spine', 'UpperChest', 'Neck', 'Head'], [V(0, .86, -.6), P('Spine'), P('UpperChest'), P('Neck')+V(0, 0, .02), P('Head'), P('Head')+V(0, .1, .1)], [.10, .08, .06, .05])
    m.add(tube([V(0, .85, -.655), V(0, .865, -.56), V(0, .875, -.38), V(0, .90, -.16), V(0, .87, .06), V(0, .85, .24), V(0, .93, .38), V(0, 1.06, .48), V(0, 1.16, .55)], [(.045, .06), (.115, .135), (.118, .145), (.088, .105), (.125, .175), (.135, .205), (.105, .155), (.082, .105), (.075, .085)], lambda t, a: VIO if .300 < t < .309 or .345 < t < .352 else INK, W, k=22, up=(0, 1, 0), steps=34, cuts=(.300, .309, .345, .352)))
    up = tube([V(.085, .92, .24), V(.120, .78, .25), V(.150, .54, .155), V(.152, .36, .20), V(.15, .15, .25), V(.15, .07, .27)], [(.055, .10), (.066, .098), (.044, .052), (.036, .042), (.028, .032), (.032, .034)], lambda t, a: INK2 if t > .62 else INK, chain(['LeftUpperArm', 'LeftLowerArm', 'LeftHand'], [P('LeftUpperArm'), P('LeftLowerArm'), P('LeftHand'), V(.15, 0, .27)], [.05, .025]), k=14, steps=22)
    hl = tube([V(.07, .92, -.48), V(.115, .76, -.44), V(.150, .55, -.30), V(.152, .43, -.43), V(.15, .315, -.625), V(.15, .20, -.60), V(.15, .07, -.55)], [(.05, .11), (.078, .128), (.055, .070), (.038, .052), (.026, .034), (.025, .028), (.032, .034)], lambda t, a: INK2 if t > .66 else INK, chain(['LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'LeftToes'], [P('LeftUpperLeg'), P('LeftLowerLeg'), P('LeftFoot'), P('LeftToes'), V(.15, 0, -.50)], [.05, .03, .02]), k=14, steps=26)
    parts = [up, hl]
    for z, bn in ((.25, 'LeftHand'), (-.55, 'LeftToes')):
        parts.append(solid([[(.15+w*np.sin(a), max(.002, y+h*np.cos(a)), z+q) for a in np.arange(12)*2*np.pi/12] for q, w, y, h in ((-.045, .02, .035, .025), (-.02, .046, .042, .042), (.04, .054, .040, .040), (.085, .046, .030, .028), (.10, .02, .025, .015))], INK2, bn))
        for i in (-1, 0, 1): parts.append(lock([V(.15+i*.032, .030, z+.085), V(.15+i*.036, .038, z+.125), V(.15+i*.038, .004, z+.165)], .022, .012, BONE, (0, 1, 0), bn, 7, root=.9))
    # porcelain bracers, so the legs read from far away
    parts.append(tube([V(.152, .40, .19), V(.151, .28, .222), V(.15, .17, .247)], [(.047, .054), (.043, .049), (.038, .042)], BONE2, 'LeftLowerArm', k=12, steps=6)); m.add(b.both(*parts))
    # dog-skull mask
    sk = [(.455, 1.205, .070, .075), (.52, 1.22, .098, .098), (.60, 1.215, .102, .092), (.67, 1.185, .080, .070), (.74, 1.160, .056, .050), (.84, 1.145, .047, .040), (.915, 1.138, .042, .035), (.945, 1.135, .022, .018)]
    m.add(solid([[(w*np.sign(np.sin(a))*abs(np.sin(a))**.85, y+(h if np.cos(a) > 0 else h*.72)*np.cos(a), z) for a in np.arange(20)*2*np.pi/20] for z, y, w, h in [tuple(r) for r in np.c_[np.linspace(.455, .945, 22), interp(np.linspace(.455, .945, 22), [r[0] for r in sk], np.array([r[1:] for r in sk]))]]], lambda i, j: INK if i < 4 or (i < 11 and 6 <= j <= 13) else BONE, 'Head'))
    m.add(ball((0, 1.150, .945), (.024, .018, .016), EYE, 'Head', 10, 7))
    for s in (1, -1):
        m.add(ball((.072*s, 1.222, .655), (.026, .024, .030), EYE, 'Head', 10, 7), ball((.083*s, 1.222, .668), (.013, .012, .014), VIO, 'Head', 8, 6)); m.add(lock([V(.060*s, 1.275, .53), V(.085*s, 1.36, .50), V(.10*s, 1.46, .44)], .085, .028, INK2, (.3*s, 0, 1), 'Head', 9, root=.9, peak=.2)); m.add(lock([V(.064*s, 1.285, .545), V(.084*s, 1.35, .520), V(.094*s, 1.41, .475)], .045, .016, BONE2, (.3*s, 0, 1), 'Head', 7, root=.9, peak=.2))
        for i in range(4): z = .74+.05*i; m.add(lock([V(.040*s, 1.122, z), V(.043*s, 1.10, z+.004), V(.040*s, 1.070+.012*(i % 2), z+.008)], .020, .010, BONE, (s, 0, 0), 'Head', 6, root=1, peak=.1)); m.add(lock([V(.030*s, 1.095, z+.02), V(.032*s, 1.115, z+.022), V(.031*s, 1.132, z+.024)], .014, .008, BONE2, (s, 0, 0), 'Jaw', 6, root=1, peak=.1))
    m.add(solid([[(w*np.sin(a), y+h*np.cos(a), z) for a in np.arange(12)*2*np.pi/12] for z, y, w, h in ((.58, 1.13, .05, .03), (.66, 1.10, .052, .030), (.78, 1.082, .036, .020), (.90, 1.082, .028, .016), (.93, 1.085, .012, .008))], INK2, 'Jaw')); m.add(tube([V(-.02, 1.318, .62), V(.005, 1.288, .70), V(-.022, 1.225, .745), V(.01, 1.205, .80)], [.002, .006, .006, .002], VIO, 'Head', k=6, steps=9))
    # hackles of glassy ink, and a flank that is simply not there
    for i in range(9):
        t = i/8; z = -.42+.88*t; y = interp([z], [-.56, -.38, -.16, .06, .24, .38, .48], [1.0, 1.015, 1.0, 1.04, 1.05, 1.08, 1.16])[0]; L = .10+.10*np.sin(np.pi*min(1, t*1.1)); dz = -1.1
        m.add(lock([V(0, y-.03, z), V(0, y+L*.55, z+dz*L*.5), V(0, y+L*.7, z+dz*L*1.3)], .09, .035, INK2 if i % 2 else VIO, (1, 0, 0), W, 8, root=.9, peak=.15))
    m.add(shards(V(.135, .90, -.30), 8, .12, .034, [BONE2, INK2, VIO], 'Hips', 4), shards(V(-.13, .96, .10), 6, .11, .030, [INK2, BONE2], 'UpperChest', 9)); m.add(tube([V(.118, .95, -.44), V(.122, .88, -.36), V(.108, .93, -.28), V(.095, .85, -.20)], [.003, .010, .010, .003], VIO, 'Hips', k=6, steps=10))
    # someone's collar, tag and a snapped lead
    red = Mat('#e0405c', 0, .2); gold = Mat('#f2c14a', 1.); ax = unit(V(0, .75, .62)); m.add(torus(V(0, 1.035, .455), .102, .017, red, ax, 'Neck', 24, 8, 1.7), torus(V(0, .938, .535), .020, .006, gold, (1, 0, 0), 'Neck', 12, 6), ball((0, .905, .545), (.026, .026, .007), gold, 'Neck', 12, 7))
    pts = [V(.095, 1.02, .42), V(.165, .93, .36), V(.185, .78, .33), V(.18, .62, .33), V(.19, .46, .31)]; prev = 'Neck'; nm = []
    for i, p in enumerate(pts[:-1]): b.add_bone(f'SwayLead_{i}', p, prev); prev = f'SwayLead_{i}'; nm.append(prev)
    m.add(tube(pts, [.010, .011, .011, .011, .006], red, chain(nm, pts, .03), k=7, steps=20))
    tp = [V(0, .90, -.60), V(0, .86, -.72), V(0, .74, -.86), V(0, .60, -.95), V(0, .48, -.98)]; b.add_bone('SwayTail_0', tp[2], 'Tail1'); b.add_bone('SwayTail_1', tp[3], 'SwayTail_0')
    m.add(tube(tp, [.040, .042, .050, .038, .004], lambda t, a: VIO if t > .86 else (INK2 if t > .5 else INK), chain(['Tail0', 'Tail1', 'SwayTail_0', 'SwayTail_1'], tp, [.04, .04, .03]), k=10, steps=18, cuts=(.5, .86)))
    return b, m, 'sword', hound_clips(), BeastSolver

def hover(cl, up, drift=False):
    """Lifts a two-legged clip set off the floor. drift: arms trail instead of swinging."""
    def fl(x, name):
        old = x.post; ground = name in ('slammed', 'getup', 'death', 'deathblown')
        def post(T, o):
            if old: old(T, o)
            w = 2*np.pi*T/max(T[-1], 1e-6); lift = np.full(len(T), up)
            if ground: lift = lift*(1-smooth(T/T[-1], .1, .5) if name in ('death', 'deathblown') else (smooth(T/T[-1], .3, .9) if name == 'getup' else 0*T))
            if x.loop: lift = lift+.22*up*np.sin(w*(1 if x.length > 1 else 2))
            if name in ('walk', 'run', 'walk_b', 'strafe_l', 'strafe_r'):
                x.__dict__.pop('speed', None)
                o['hr'][:, 0] *= .3
                if drift: o['r'][:] = o['r'][:]*.3+np.array([-.45, -.55, .45, .8])*.7; o['l'][:] = o['l'][:]*.3+np.array([.5, -.6, -.3, .8])*.7
                else:
                    for f, z in (('lf', .02), ('rf', -.10)): o[f][:, 1] = z; o[f][:, 2] = 0
            o['h'][:, 1] += lift
            for f, q in (('lf', 24), ('rf', 38)):
                o[f][:, 2] += lift
                if not drift and not ground: o[f][:, 4] = np.maximum(o[f][:, 4], q)
        x.post = post; return x
    return {n: fl(x, n) for n, x in cl.items()}
def flicker():
    """A standard lamp that kept the evening going: shade for a head, no legs, a tablecloth for a body."""
    b = Build(1.62, shoulder=.82, girth=.66, armlen=1.18, waist=.72, arm=.85, head=1.0, hand=1.2); m = Model(); k = b.k; H = b.headh; c = b.hp(0, 0, 0); rg = np.random.default_rng(4)
    WARM = Mat('#ffd98a', 0, .95, .4); GLOW = Mat('#ffb54a', 0, .8, .6); SH = Mat('#e9c7a0', 0, .30); SH2 = Mat('#c76a5a', 0, .18); BR = Mat('#b98b4a', 1.); CL = Mat('#3b3556'); CL2 = Mat('#55497c'); L = lambda y, r, n=28, w=0.: [b.hp(np.sin(a)*r*(1+w*np.cos(a*7)), y, np.cos(a)*r*(1+w*np.cos(a*7))) for a in np.arange(n)*2*np.pi/n]
    m.add(b.neck_part(INK), b.torso(.90, 1.46, INK, 0), b.sleeve(-.07, 1.03, lambda t, a: INK2 if t > .62 else INK, 0, cuts=(.62,)), b.hand_parts(BONE, BONE2))
    # bulb, harp and shade
    m.add(solid([L(y, r, 18) for y, r in ((.02, .10), (.10, .12), (.16, .14))], BR, 'Head'), solid([L(y, r, 18) for y, r in ((.16, .13), (.28, .22), (.42, .27), (.56, .24), (.66, .12), (.69, .02))], WARM, 'Head'))
    G = [L(y, r, 42, .018) for y, r in zip(np.linspace(1.15, .30, 10), .34+.46*np.linspace(0, 1, 10)**1.25)]; m.add(shell(G, .012, lambda i, j: SH2 if i in (0, 8) else (SH if (j//3) % 2 else Mat('#f4dcb8', 0, .36)), 'Head', inner=GLOW, closed=True, out=b.hp(0, .6, 0))); m.add(torus(b.hp(0, 1.16, 0), .345*H, .03*H, BR, weights='Head'), solid([L(y, r, 12) for y, r in ((1.14, .05), (1.24, .05), (1.30, .09), (1.36, .05), (1.42, .01))], BR, 'Head'))
    for i in range(28): a = i*2*np.pi/28; p = b.hp(np.sin(a)*.79, .30, np.cos(a)*.79); m.add(tube([p, p-v3(0, .045, 0), p-v3(0, .075+.012*(i % 2), 0)], [.004, .008, .003], SH2 if i % 2 else GLOW, 'Head', k=6, steps=4))
    # a cut-out face burnt into the shade
    for s in (1, -1): m.add(lock([b.hp(.10*s, .80, .655), b.hp(.20*s, .765, .655), b.hp(.31*s, .84, .555)], .13*H, .03*H, EYE, (0, .25, 1), 'Head', 8, root=.3, peak=.5))
    m.add(lock([b.hp(-.20, .58, .70), b.hp(0, .47, .80), b.hp(.20, .58, .70)], .07*H, .03*H, EYE, (0, .25, 1), 'Head', 9, root=.2, peak=.5))
    # cloth: cape over the shoulders, then a long ragged train instead of legs
    lace = lambda y, d: BONE2 if y < .60 else CL2; m.add(b.skirt(1.452, 1.13, .13, CL2, .016, (0, 360), 40, .010, hem=rag(5, .8, 6), chains=8, name='SwayCape', parent='UpperChest', inner=CL, segs=1)); m.add(torus(v3(0, 1.45, -.01)*k, .070*k, .016*k, BR, weights='UpperChest', squash=1.3))
    m.add(b.skirt(1.13, .42, .15, CL, .014, (0, 360), 48, .010, 14, hem=rag(6, .72, 5), chains=8, name='SwayTrain', inner=INK2, segs=3)); m.add(b.skirt(1.10, .10, .02, INK2, -.012, (0, 360), 36, .010, 14, hem=rag(8, .6, 4), chains=6, name='SwayInner', inner=INK, segs=3)); m.add(belt(b, 1.115, .03, BR, .024))
    # flex and plug dragging behind
    pts = [v3(0, 1.10, -.10)*k, v3(.06, .80, -.24)*k, v3(-.03, .45, -.30)*k, v3(.05, .18, -.38)*k, v3(.02, .04, -.52)*k]; prev = 'Hips'; nm = []
    for i, p in enumerate(pts[:-1]): b.add_bone(f'SwayFlex_{i}', p, prev); prev = f'SwayFlex_{i}'; nm.append(prev)
    m.add(tube(pts, [.008]*5, BONE2, chain(nm, pts, .03), k=7, steps=24), box((.035, .03, .04), BONE, .25, nm[-1]).xf(t=pts[-1])); m.add(shards(v3(0, .62, 0)*k, 8, .34, .03, [GLOW, BONE2, INK2], 'Hips', 6, (1, .8, 1)))
    cl = humanoid('magic', 1.15, .15, hunch=5, loll=3); return b, m, 'magic', hover(cl, .16, True), None
ALL = {'hound': hound, 'flicker': flicker}
PALETTE = {'flicker': ('#ffb54a', '#55497c', '#ffd98a', '#1d1a2b')}
