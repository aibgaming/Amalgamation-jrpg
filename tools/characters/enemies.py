"""Remnants: people left over when the worlds fused. Ink bodies, porcelain masks, pieces missing."""
import numpy as np, copy
from body import *
from geo import *
import clips as C, rig, weapons, glb
from rig import Clip
D = dict
INK = Mat('#1d1a2b'); INK2 = Mat('#2c2742'); BONE = Mat('#efeae2'); BONE2 = Mat('#c9bfd0'); VIO = Mat('#9a5cff', 0, .45, .5); EYE = Mat('#2a1250', 0, 0, .2)
PALETTE = {'stray': ('#9a6bff', '#2c2742', '#d9d4e6', '#1d1a2b'), 'pike': ('#9a6bff', '#3a3354', '#d9d4e6', '#1d1a2b'), 'warden': ('#9a6bff', '#3b3a4e', '#b8b4c8', '#1d1a2b'), 'mauler': ('#9a6bff', '#3b3a4e', '#b8b4c8', '#1d1a2b')}

# ------------------------------------------------------------------ motion
def retime(c, f, wind=0., extra=None):
    """Slow a clip by f and stretch the part before the first hit by `wind` seconds."""
    h = c.hits[0][0] if c.hits else 0; g = lambda t: t*f+(wind*min(1, t/h) if h else 0)
    n = Clip(g(c.length), c.base, [(g(t), k) for t, k in c.keys], loop=c.loop, hits=[(round(g(a), 3), round(g(b), 3)) for a, b in c.hits], cancel=round(g(c.cancel), 3) if c.cancel else None, lunge=c.lunge, hold=c.hold, breathe=c.breathe, post=c.post); return n
def styled(c, hunch=0., wide=0., low=0., loll=0.):
    old = c.post
    def post(T, o):
        if old: old(T, o)
        o['s'][:, 1] += hunch; o['hd'][:, 1] += hunch*.25; o['hd'][:, 2] += loll; o['h'][:, 1] -= low
        for f, m in (('lf', 1), ('rf', -1)): o[f][:, 0] += wide*m
    n = copy.copy(c); n.post = post; return n
def humanoid(w, slow=1.25, wind=.18, hunch=8, wide=.03, low=.0, loll=0., walk=.9, boss=False, heavy='heavy_3', a2='light_3'):
    W = C.WEAPONS[w](); S = C.shared(); st = C.STANCE[w]; c = {}
    c['idle'] = retime(W['idle'], 1.2); k = {**C.CARRY.get(w, {}), '_r': 1} if w in C.CARRY else None
    v = 1.4 if slow <= 1.25 else 1.1; L = 1.06*slow*walk*(.88 if v > 1.2 else .8); c['walk'] = C.gait(L, v*.6*L, .09, .022, 5, .44, heel=50, drop=.045, base=k, width=.09, hipyaw=10); c.update({{'b': 'walk_b', 'l': 'strafe_l', 'r': 'strafe_r'}[d]: x for d, x in C.steps({**rig.DEFAULT, **st}, v, f=1.2 if v > 1.2 else 1.4).items()})
    c['guard_hit'] = C.guarding(st, W['guard'].base)['guard_hit']; c['fall'] = S['fall']; c['land'] = S['land']; c['run'] = C.gait(.66*slow*.9, .92, .2, .035, 20, .7, stance=.42, heel=60, toe=4, drop=.10, width=.08, hipyaw=12, twist=16, elbow=.8, base=k)
    c['alert'] = Clip(.7, C.RELAX, [(0, {k: st[k] for k in ('h', 'hr', 's', 'r', 'l', 'rw', 'lw', 'lf', 'rf') if k in st}), (.16, D(h=(0, -.16, -.06), s=(0, -20, 0), hd=(0, -14, 8), r=(-.8, .1, .3, .9), l=(.8, .1, .3, .9))), (.4, D(h=(0, -.10, .04), s=(0, 24, 0), hd=(0, -4, -6), r=(-.7, -.4, .5, .9), l=(.7, -.4, .5, .9))), (.7, {k: st[k] for k in ('h', 'hr', 's', 'r', 'l', 'rw', 'lw', 'lf', 'rf') if k in st})], hold=True)
    rd = W['ready_attack']; c['telegraph'] = Clip(.6*slow, W['idle'].base, [(.3*slow, rd.keys[0][1]), (.6*slow, rd.keys[-1][1])], hold=True)
    c['attack_1'] = retime(W['light_1'], slow*1.1, wind); c['attack_2'] = retime(W[a2], slow*1.1, wind); c['attack_heavy'] = retime(W[heavy], slow, wind*1.6)
    c['guard'] = W['guard']; c['parried'] = retime(S['guard_break'], .75); c['hit'] = S['hit_light']; c['stagger'] = S['hit_heavy']
    lim = D(h=(0, -.20, .0), hr=(-10, 8, 0), s=(0, 34, 6), hd=(0, 46, 14), r=(-.25, -.95, .30, .97), rw=(.1, -.8, .6), l=(.22, -.95, .35, .97), lw=(-.2, -.3, .9), g=(.9, .15), lo=(0, 0), lf=(.15, .12, 0, 16, 0), rf=(-.15, -.14, 0, -30, 6))
    c['stunned'] = Clip(1.8, {**st, **lim}, [(.45, D(h=(.03, -.21, .01), s=(5, 36, 10), hd=(10, 48, 22))), (.9, D(h=(0, -.24, .02), s=(0, 40, 0), hd=(0, 52, 0))), (1.35, D(h=(-.03, -.21, .01), s=(-5, 36, -8), hd=(-10, 48, -18)))], loop=True)
    air = D(h=(0, .10, 0), hr=(0, -16, 0), s=(0, -22, 4), hd=(0, -30, 10), r=(-.75, -.35, .65, .9), rw=(-.3, -.5, .8), l=(.8, -.2, .6, .9), lw=(-.2, .5, .8), lo=(0, 0), g=(.9, .1), lf=(.13, .30, .18, 10, 30), rf=(-.10, .05, .10, -10, 50), fl=(-38, 0, 0))
    c['launched'] = Clip(.42, st, [(0, D(fl=(0, 0, 0))), (.08, D(h=(0, -.05, -.05), s=(0, 26, 0), hd=(0, 30, 0), fl=(6, 0, 0))), (.42, air)], hold=True)
    c['airborne'] = Clip(1.1, {**st, **air}, [(.55, D(fl=(-50, 6, 5), r=(-.8, -.2, .65, .92), l=(.75, -.35, .65, .9)))], loop=True)
    c['air_hit'] = Clip(.34, {**st, **air}, [(.06, D(s=(10, 34, 8), hd=(0, 20, -10), fl=(-20, 8, -8), r=(-.5, .1, .9, .9), l=(.5, .15, .9, .9)))])
    flat = {**S['knockdown'].keys[-1][1], 'lo': (0, 0)}
    c['slammed'] = Clip(.6, {**st, **air}, [(.10, {**flat, 'h': (0, -.82, 0)}), (.20, {**flat, 'h': (0, -.62, 0), 'fl': (-80, 0, 0)}), (.32, flat), (.6, flat)], hold=True)
    c['getup'] = retime(S['getup'], slow); c['getup'].base = {**rig.DEFAULT, **st, **flat}; c['getup'].keys[-1] = (c['getup'].length, {k: st.get(k, rig.DEFAULT[k]) for k in flat})
    c['grappled'] = Clip(.5, st, [(0, D(fl=(0, 0, 0))), (.10, D(h=(0, .05, .12), s=(0, -30, 0), hd=(0, -34, 0), r=(-.5, -.1, 1, .95), l=(.5, -.1, 1, .95), fl=(24, 0, 0), lf=(.1, -.25, .12, 8, 60), rf=(-.1, -.35, .10, -8, 64), lo=(0, 0))), (.5, D(h=(0, .05, .12), s=(0, -26, 0), hd=(0, -30, 0), r=(-.5, -.1, 1, .95), l=(.5, -.1, 1, .95), fl=(30, 0, 0), lf=(.1, -.3, .14, 8, 64), rf=(-.1, -.4, .12, -8, 68), lo=(0, 0)))], hold=True)
    imp = {**lim, **D(h=(0, -.12, -.10), s=(0, 42, 0), hd=(0, 30, 0), r=(-.4, -.5, .8, .8), l=(.3, -.5, .85, .7), fl=(0, 0, 0))}
    c['deathblown'] = Clip(1.6, {**st, **lim}, [(.06, D(h=(0, -.10, -.16), s=(0, -20, 0), hd=(0, -26, 0), fl=(0, 0, 0))), (.18, imp), (.72, {**imp, 'h': (0, -.14, -.10)}), (.86, D(h=(0, -.06, -.16), s=(30, -24, 0), hd=(0, -40, 0), r=(-.8, .3, .4, .95), l=(.8, .3, .4, .95), fl=(-12, 0, 0))), (1.25, {**flat, 'fl': (-88, 20, 0)}), (1.6, {**flat, 'fl': (-88, 20, 0)})], hold=True)
    kn = D(h=(0, -.48, 0), s=(0, 30, 0), hd=(0, 40, 0), lf=(.13, .05, 0, 6, 60), rf=(-.12, -.05, 0, -10, 66), r=(-.3, -.95, .2, .95), l=(.3, -.95, .2, .95), lo=(0, 0), fl=(0, 0, 0))
    c['death'] = Clip(1.5, st, [(0, D(fl=(0, 0, 0))), (.10, D(h=(0, -.1, -.1), s=(0, -24, 0), hd=(0, -30, 0), r=(-.8, .2, .3, .95), l=(.8, .2, .3, .95), lo=(0, 0))), (.55, kn), (.80, {**kn, 'h': (0, -.50, .02)}), (1.15, {**kn, 'fl': (74, 0, 0), 'h': (0, -.80, .2)}), (1.5, {**kn, 'fl': (78, 0, 0), 'h': (0, -.82, .2)})], hold=True)
    c['battle_idle'] = retime(W['battle_idle'], 1.15); c['ready_attack'] = retime(rd, 1.1); c['attack'] = retime(W['attack'], 1.1); c['cast'] = retime(W['skill'] if w == 'magic' else S['cast'], 1.1)
    if boss:
        up = D(h=(0, .02, 0), hr=(0, -6, 0), s=(0, -22, 0), hd=(0, -26, 0), r=(-.9, .4, .2, .97), l=(.9, .4, .2, .97), rw=(-.5, .8, .2), lw=(.5, .8, .2), lo=(0, 0), g=(1, 0))
        lowp = D(h=(0, -.40, 0), hr=(0, 10, 0), s=(0, 46, 0), hd=(0, 50, 0), r=(-.3, -.9, .5, .9), l=(.3, -.9, .5, .9), lo=(0, 0))
        c['intro'] = Clip(3.2, {**st, **lowp}, [(.8, D(h=(0, -.38, 0), s=(0, 44, 0))), (1.5, up), (2.4, {**up, 'h': (0, .03, 0)}), (3.2, {k: st.get(k, rig.DEFAULT[k]) for k in lowp})], hold=True, hits=[(1.45, 1.6)])
        c['phase'] = Clip(2.4, st, [(.5, lowp), (1.0, lowp), (1.25, up), (1.9, up)], hits=[(1.2, 1.35)])
    return {n: (styled(x, hunch, wide, low, loll) if n not in ('slammed', 'getup', 'death', 'deathblown') else x) for n, x in c.items()}

# ------------------------------------------------------------------ parts
def shards(c, n, r, size, mat, bone, seed=1, spread=(1, 1, 1), lo=.5):
    rg = np.random.default_rng(seed); out = []
    for i in range(n):
        d = unit(rg.normal(0, 1, 3))*np.array(spread); s = size*rg.uniform(.5, 1.3); k = rg.integers(3, 6)
        R = [[(s*q*np.cos(a), y*s*2, s*q*.7*np.sin(a)) for a in np.arange(k)*2*np.pi/k] for y, q in ((-.5, .15), (-.1, 1), (.5, .25))]
        out.append(solid(R, mat if not isinstance(mat, list) else mat[i % len(mat)], bone).xf(rot(rg.normal(0, 1, 3), rg.uniform(0, 360)), np.asarray(c)+d*r*rg.uniform(lo, 1)))
    return out
def mask(b, mat, y0=.02, y1=.92, off=.035, wrap=78, chin=0., cut=None, eye=EYE, eyes=((-.155, .44, 20), (.155, .44, -20)), esize=(.21, .085)):
    """Porcelain face plate with slit eyes."""
    T = b.HEAD; G = []; H = b.headh
    for y in np.linspace(y0, y1, 16):
        w, f, _ = interp([y], T[:, 0], T[:, 1:])[0]; a = np.radians(np.linspace(-wrap, wrap, 19)); r = np.c_[np.sin(a)*(w+off), np.full(19, y-chin*(1-y)**4*np.cos(a)**4), np.cos(a)*(f+off)]; r[:, 2] += .03*np.exp(-(r[:, 0]/.05)**2)*smooth(y, .25, .33)*(1-smooth(y, .42, .6))
        if cut is not None: pass
        G.append([b.hp(*p) for p in r])
    p = [shell(G, .012*b.k, mat, 'Head', out=b.hp(0, .5, -.1))]
    for x, y, t in eyes:
        w, f, _ = interp([y], T[:, 0], T[:, 1:])[0]; z = np.sqrt(max(1-(x/(w+off))**2, 0))*(f+off)+.004
        q = lock([(-.5*esize[0], 0, 0), (-.2*esize[0], .0, .01), (.2*esize[0], 0, .01), (.5*esize[0], 0, 0)], esize[1], .016, eye, (0, 0, 1), 'Head', 8, tip=.05, root=.1, peak=.5); q.xf(rot((0, 1, 0), np.degrees(np.arcsin(np.clip(x/(w+off), -1, 1)))*.9)@rot((0, 0, 1), t), None); p.append(copy.deepcopy(q).xf(None, v3(x, y, z)).xf(scale=H, t=b.head_origin()))
        g = copy.deepcopy(q).xf(scale=(.45, .45, 1)).xf(None, v3(x, y, z+.010)); g.mats = [VIO]*len(g.F); p.append(g.xf(scale=H, t=b.head_origin()))
    return p
def crack(b, pts, bone, r=.006, mat=VIO): return tube(pts, [r*.3]+[r]*(len(pts)-2)+[r*.3], mat, bone, k=6, steps=len(pts)*2)
def remnant(b, m, bands=True, feet=True, hands=True, legs=True):
    """Ink body shared by all two-legged Remnants."""
    k = b.k; m.add(b.neck_part(INK), b.torso(.845, 1.46, lambda y, a: VIO if bands and (1.135 < y < 1.142) else INK, 0, cuts=(1.135, 1.142)))
    m.add(b.sleeve(-.07, 1.03, lambda t, a: VIO if bands and .50 < t < .515 else (INK2 if t > .62 else INK), 0, cuts=(.50, .515, .62)))
    if legs: m.add(b.trouser(-.10, 1.02, lambda t, a: VIO if bands and .50 < t < .512 else (INK2 if t > .6 else INK), 0, cuts=(.50, .512, .6)))
    if hands: m.add(b.hand_parts(INK2, INK))
    if feet: m.add(b.shoe(INK2, INK, 1., .8))
def rag(seed, lo=.55, freq=5):
    rg = np.random.default_rng(seed); ph = rg.uniform(0, 6, 4)
    return lambda deg: lo+(1-lo)*(.5+.25*np.sin(np.radians(deg)*freq+ph[0])+.25*np.sign(np.sin(np.radians(deg)*(freq*2+1)+ph[1])))
def belt(b, y, w, mat, off=.02, bone=None): return solid([b.torso_ring(q, o) for q, o in ((y-w/2, off-.008), (y-w*.4, off), (y+w*.4, off), (y+w/2, off-.008))], mat, bone or b.torso_w)

def stray():
    b = Build(1.76, shoulder=.96, girth=.82, arm=.95, leg=.95, armlen=1.10, waist=.85, head=1.0, hand=1.15); m = Model(); k = b.k
    m.add(b.head_part(INK, nose=0), *mask(b, BONE, eyes=((-.155, .44, 16), (.155, .44, -16)))); remnant(b, m)
    H = b.headh
    # half a face missing: pieces drift off the crown
    m.add(shards(b.hp(-.20, 1.02, -.05), 9, .34*H, .075*H, [BONE, BONE2, INK2], 'Head', 5, (1.2, 1, 1)), shards(b.hp(.1, .95, -.45), 6, .30*H, .06*H, [INK2, VIO], 'Head', 8))
    m.add(crack(b, [b.hp(-.10, .93, .24), b.hp(-.14, .80, .36), b.hp(-.10, .70, .385), b.hp(-.15, .60, .385), b.hp(-.13, .52, .395)], 'Head', .004))
    # torn office shirt and tie: someone's ordinary day
    shirt = Mat('#b9b4c9'); tie = Mat('#6a3df0', 0, .35)
    m.add(b.jacket(1.02, 1.46, shirt, .016, lambda y: 5+22*smooth(y, 1.30, 1.44), .008, inner=Mat('#7d7796'))); m.add(b.sleeve(-.07, .46, shirt, lambda t: .010+.014*smooth(t, .2, .46)))
    m.add(tube([v3(0, 1.43, .088)*k, v3(0, 1.36, .135)*k, v3(.012, 1.18, .128)*k, v3(.03, 1.06, .135)*k], [(.016*k, .006), (.02*k, .006), (.032*k, .006), (.008*k, .004)], tie, b.torso_w, k=8, steps=12))
    m.add(b.skirt(1.06, .70, .05, Mat('#3b3556'), .022, (28, 332), 40, .008, hem=rag(3), chains=6, inner=INK2)); m.add(belt(b, 1.045, .03, INK2, .03))
    m.add(shards(v3(.16, 1.30, -.17)*k, 6, .14, .03, [INK2, VIO, BONE2], 'UpperChest', 2))
    return b, m, 'sword', humanoid('sword', loll=6, hunch=9), None

def pike():
    b = Build(1.96, shoulder=.88, girth=.74, armlen=1.12, waist=.8, leg=.9, head=.92, hand=1.1); m = Model(); k = b.k; H = b.headh; cl = Mat('#4a4370'); cl2 = Mat('#37325a')
    remnant(b, m); m.add(b.head_part(INK, nose=0))
    # long plague-bird mask
    m.add(*mask(b, BONE, .18, .88, eyes=((-.17, .50, -12), (.17, .50, 12)), esize=(.16, .13))); m.add(lock([b.hp(0, .42, .30), b.hp(0, .44, .62), b.hp(0, .34, .95), b.hp(0, .10, 1.22)], .26*H, .10*H, BONE, (0, 1, 0), 'Head', 12, root=.95, peak=.1, ridge=1.1), lock([b.hp(0, .30, .30), b.hp(0, .30, .6), b.hp(0, .22, .88), b.hp(0, .09, 1.10)], .20*H, .08*H, BONE2, (0, -1, 0), 'Head', 12, root=.95, peak=.1))
    # hood and shoulder cape
    G = []
    for q in np.linspace(0, 1, 14):
        a = np.radians(np.linspace(40-10*q, 320+10*q, 30)); e = np.pi/2-q*2.0; r = np.cos(e)*.50 if e > 0 else .50+.06*np.sin(-e); G.append([b.hp(np.sin(t)*max(r, .02)*.95, .52+.58*np.sin(e) if e > -.5 else .24, np.cos(t)*max(r, .02)*1.05-.06) for t in a])
    m.add(shell(G, .012, cl, 'Head', inner=cl2, out=b.hp(0, .5, 0)))
    m.add(b.skirt(1.455, 1.06, .17, cl, .012, (0, 360), 44, .010, hem=rag(7, .7, 4), chains=8, name='SwayCape', parent='UpperChest', inner=cl2, segs=1)); m.add(torus(v3(0, 1.45, -.01)*k, .088*k, .020*k, cl2, weights='UpperChest', squash=1.3)); m.add(box((.05, .05, .02), VIO, .3, 'UpperChest').xf(rot((0, 0, 1), 45), v3(0, 1.43, .11)*k))
    m.add(b.skirt(1.07, .42, .10, cl2, .016, (15, 345), 44, .008, hem=rag(4, .6, 5), chains=8, inner=INK)); m.add(belt(b, 1.05, .035, INK2, .028))
    return b, m, 'lance', humanoid('lance', hunch=10, loll=-4, a2='light_2', heavy='heavy_1'), None

def warden():
    b = Build(2.45, shoulder=1.35, girth=1.25, arm=1.18, leg=1.05, chest=1.2, head=.80, hand=1.3, neck=1.2, armlen=1.05); m = Model(); k = b.k; H = b.headh
    pl, pd, ed = Mat('#5a5874', 1.), Mat('#3b3a50', 1.), Mat('#a8a3bd', 1.)
    remnant(b, m, bands=False); m.add(b.head_part(INK, nose=0))
    # bucket helm with a single slot
    R = [ring(b.hp(0, y, .0), v3(1, 0, 0), v3(0, 0, 1), np.array(r)*H, 2.6, 24) for y, r in ((-.12, (.44, .58, .44, .44)), (-.08, (.48, .62, .48, .48)), (.38, (.49, .60, .49, .52)), (.43, (.53, .65, .53, .56)), (.50, (.53, .65, .53, .56)), (.55, (.49, .58, .49, .52)), (.92, (.42, .46, .42, .46)), (1.1, (.24, .24, .24, .26)))]
    m.add(solid(R, lambda i, j: ed if i in (3,) else (VIO if i == 4 and (j < 4 or j > 19) else pl), 'Head')); m.add(lock([b.hp(0, 1.02, .30), b.hp(0, 1.35, .15), b.hp(0, 1.45, -.3), b.hp(0, 1.15, -.75)], .12*H, .30*H, VIO, (0, 1, 0), 'Head', 10))
    # cuirass, tassets, pauldrons
    off = lambda y: .035+.045*smooth(y, 1.12, 1.30)*(1-smooth(y, 1.40, 1.46)); m.add(b.torso(1.09, 1.465, lambda y, a: ed if y < 1.115 or 1.395 < y < 1.41 else (pd if (a < 14 or a > 346) else pl), off, cuts=(1.115, 1.395, 1.41), n=2.8)); m.add(b.torso(.93, 1.10, pd, .03)); m.add(belt(b, 1.05, .05, ed, .05))
    m.add(crack(b, [v3(-.05, 1.38, .215)*k, v3(.0, 1.33, .225)*k, v3(-.03, 1.27, .222)*k, v3(.03, 1.20, .205)*k], 'Chest', .012)); 
    for a0 in range(6):
        a = a0*60+30; m.add(b.skirt(1.05, .74, .09, lambda y, d: ed if y < .76 else pl, .05, (a-27, a+27), 9, .022, 4, chains=1, name=f'SwayCoatT{a0}_', cuts=(.76,), segs=1))
    S = b.p('LeftUpperArm')
    for i, (r, o) in enumerate(((.20, .035), (.17, -.03), (.145, -.09))):
        P = []; 
        for e in np.linspace(.02, 1.25, 9): P.append([S+np.array([np.sin(e)*np.cos(t)*r*.95+.02, np.cos(e)*r*1.0+o, np.sin(e)*np.sin(t)*r])*k for t in np.linspace(0, 2*np.pi, 22, endpoint=False)])
        m.add(b.both(shell(P, .018*k, lambda q, j: ed if q == 7 else (pl if i % 2 == 0 else pd), 'LeftUpperArm', closed=True, out=S)))
    m.add(b.sleeve(.60, .98, lambda t, a: ed if t < .62 or t > .955 else pl, lambda t: .022+.014*smooth(t, .85, .62), cuts=(.62, .955), n=2.5), b.sleeve(.47, .56, ed, .028, steps=5), b.hand_parts(pd, pd, size=1.1))
    m.add(b.trouser(.58, .99, lambda t, a: ed if t < .60 or t > .97 else pl, lambda t: .022+.010*smooth(t, .8, .6), cuts=(.60, .97), n=2.5), b.trouser(.46, .55, ed, .030, steps=5), b.trouser(.10, .42, pd, .018), b.shoe(pl, ed, 1.25, 1.3))
    return b, m, 'axe', humanoid('axe', 1.45, .3, hunch=6, wide=.07, walk=1.0), None

def mauler():
    b = Build(2.55, shoulder=1.55, girth=1.3, arm=1.5, leg=.95, chest=1.35, waist=.9, hip=.9, head=.72, hand=1.7, neck=1.3, armlen=1.22); m = Model(); k = b.k; H = b.headh
    remnant(b, m); m.add(b.head_part(INK, nose=0), *mask(b, BONE, .0, .80, eyes=((-.15, .42, -24), (.15, .42, 24)), esize=(.23, .10), chin=.08))
    for s in (1, -1): m.add(lock([b.hp(.30*s, .72, .05), b.hp(.62*s, .95, .0), b.hp(.85*s, 1.25, .1), b.hp(.72*s, 1.7, .3)], .24*H, .11*H, BONE, None, 'Head', 12, center=b.hp(0, .6, 0), root=.95, peak=.1, blend=.1))
    # ribs of porcelain over a glowing chest
    m.add(ball(v3(0, 1.30, .13)*k, v3(.075, .09, .05)*k, VIO, 'Chest'))
    for i, y in enumerate((1.20, 1.26, 1.32, 1.38)):
        for s in (1, -1):
            g = b.torso_ring(y, .018, 48); pt = [g[int(q) % 48] for q in ((np.array([3, 6, 9, 13, 17]) if s > 0 else -np.array([3, 6, 9, 13, 17])))]; m.add(tube(pt, np.array([.010, .019, .021, .018, .006])*k, BONE, 'Chest' if i < 3 else 'UpperChest', k=8, steps=12))
    for i in range(7): y = .98+.075*i; r = b.torso_ring(y, .0, 24)[12]; m.add(lock([r, r+v3(0, .03, -.05)*k, r+v3(0, .05, -.10)*k, r+v3(0, .02, -.15)*k], .07*k, .03*k, BONE2, (0, 1, 0), b.torso_w, 7, root=1, peak=.05))
    for t, L in ((.02, .17), (.10, .13), (.20, .09)):
        A = b.sh+(b.wrist-b.sh)*t; n = unit(v3(.75, .65, 0)); m.add(b.both(lock([A+n*.06*k, A+n*(.06+L*.5)*k, A+n*(.05+L)*k+v3(0, .03, -.03)*k, A+n*(.02+L*1.3)*k+v3(0, .08, -.06)*k], .085*k, .035*k, BONE, None, b.arm_w(), 8, center=A, blend=.1, root=1, peak=.05)))
    m.add(b.sleeve(.56, 1.0, lambda t, a: BONE2 if (t*18) % 1 < .5 else INK2, .012, steps=18)); m.add(b.skirt(1.03, .66, .05, Mat('#3b3556'), .02, (0, 360), 40, .01, hem=rag(9, .5, 4), chains=8, inner=INK)); m.add(belt(b, 1.02, .06, BONE2, .035))
    return b, m, 'gauntlet', humanoid('gauntlet', 1.45, .28, hunch=16, wide=.08, low=.06, heavy='heavy_3'), None

ALL = {'stray': stray, 'pike': pike, 'warden': warden, 'mauler': mauler}
SIZE = {'warden': 1.45, 'mauler': 1.5}; MAKE = {}      # MAKE: enemies with a weapon of their own design
def register():
    import creatures, bosses
    for q in (creatures, bosses): ALL.update(q.ALL); PALETTE.update(q.PALETTE); SIZE.update(getattr(q, 'SIZE', {})); MAKE.update(getattr(q, 'MAKE', {}))
def build(e, export, meta):
    """Returns a face-sheet job for enemies with a human face, else None."""
    import os
    b, m, w, cl, sol = ALL[e](); s = (sol if isinstance(sol, type) else rig.Solver)(b); export(f'assets/enemies/{e}', e, m, b.skeleton(), {n: s.bake(c) for n, c in cl.items()}, meta(cl, b.k), w)
    d = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../assets')); pal = PALETTE.get(e)
    if pal:
        for side in ((1, -1) if w == 'gauntlet' else (1,)):
            wm = MAKE.get(e, getattr(weapons, w))(*pal, **({'side': side} if w == 'gauntlet' else {})); z = SIZE.get(e, 1)
            for p in wm.parts: p.xf(scale=z)
            glb.write(f"{d}/characters/weapons/{w}{'_l' if side < 0 else ''}_{e}.glb", wm.bake(), name=w)
    if isinstance(sol, dict): import faces; return [faces.job(sol, f'{d}/enemies/{e}/face.png')]
