"""Elin's fighting set: the heroes' lance and magic clips retold in small, floating movements, and her lace parasol.
Closed it is her lance, open it is her magic. Every clip keeps her upright, so the long skirt always hangs and covers."""
import numpy as np
from geo import *
from rig import Clip, DEFAULT
import clips as C
D = dict

def parasol(c='#a06cff', body='#2c2140', steel='#e4d8ff', wrap='#6a3fc8', open_=False):
    """Origin at the grip, tip along +Y."""
    bd, vi, ln, lace = Mat(body, .6), Mat(wrap, 0, .1), Mat(c, 0, .35), Mat('#f4eeff'); dark = Mat('#211830'); m = Model(); tau = 2*np.pi
    top = .66 if open_ else .84
    m.add(tube([(0, -.30, 0), (0, 0, 0), (0, top, 0)], [.0095]*3, bd, None, k=10, steps=4), tube([(0, y, 0) for y in (-.06, 0, .06)], [.0135]*3, vi, None, k=10, steps=4))
    m.add(tube([(0, -.28, 0), (0, -.345, .002), (0, -.385, .030), (0, -.375, .072), (0, -.335, .078)], [.0125, .0125, .0125, .012, .009], vi, None, k=10, steps=14), torus((0, -.285, 0), .012, .006, lace, k=14, j=6))
    bows = lambda y, r: [p for s in (1, -1) for p in (lock([(0, y, r), (.03*s, y+.030, r+.012), (.065*s, y+.022, r+.006), (.045*s, y-.006, r)], .030, .010, ln, (0, 0, 1), None, 8), lock([(0, y, r), (.016*s, y-.03, r+.010), (.030*s, y-.085, r+.004)], .020, .006, vi, (0, 0, 1), None, 6))]
    if open_:
        n = 8; k = n*8; a = np.arange(k)/k*tau; u = (a*n/tau) % 1; sag = 4*u*(1-u); R = []; T = np.linspace(0, 1, 9)
        def at(t): return np.c_[np.sin(a)*t*.37*(1-.055*sag*t), .655-.185*t**2.1+.030*sag*t**2, np.cos(a)*t*.37*(1-.055*sag*t)]
        m.add(shell([at(max(t, .04)) for t in T], .004, lambda i, j: lace if i == 6 else (dark if (j//8) % 2 else vi), None, inner=bd, closed=True, out=(0, .2, 0)))
        cs = np.cos(np.arange(k)*np.pi/2)[:, None]; E_ = at(1.); d = unit(E_*[1, 0, 1]); m.add(shell([E_+d*((.004+.010*q)+.010*q*cs)+v3(0, -.055*q, 0)+v3(0, .012, 0)*(q == 1)*(cs < -.5) for q in (0, .5, 1.)], .004, lace, None, closed=True, out=(0, .3, 0)))
        for i in range(n): b = i/n*tau; m.add(tube([(np.sin(b)*.37*t, .645-.185*t**2.1, np.cos(b)*.37*t) for t in (.05, .5, 1.)], [.004]*3, ln, None, k=6, steps=8), ball((np.sin(b)*.378, .468, np.cos(b)*.378), .010, ln, None, 8, 6))
        m.add(bows(.665, .020)); m.tip = (0, .74, 0); y = .65
        rg = np.random.default_rng(5)
        for i in range(6): b = i/6*tau+.3; q = .46+.04*(i % 2); L = .05+.02*(i % 3); m.add(solid([[(.011*w*np.cos(x), h*L, .007*w*np.sin(x)) for x in np.arange(4)*tau/4] for h, w in ((-.5, .05), (0, 1), (.5, .05))], Mat('#d2a8ff', 1., .7), None).xf(rot((0, 0, 1), rg.uniform(-40, 40)), (np.sin(b)*q, .52+.05*(i % 3), np.cos(b)*q)))
    else:
        n = 8; k = n*6; a = np.arange(k)/k*tau; R = []
        for y_, r in ((.16, .050), (.19, .052), (.24, .046), (.40, .050), (.56, .040), (.72, .024), (.82, .013)):
            tw = a+(y_-.16)*1.6; R.append(np.c_[np.sin(tw)*r*(1+.20*np.cos(a*n)), np.full(k, y_), np.cos(tw)*r*(1+.20*np.cos(a*n))])
        m.add(shell(R, .004, lambda i, j: dark if (j//6) % 2 else vi, None, inner=bd, closed=True, out=(0, .5, 0)))
        cs = np.cos(np.arange(k)*np.pi)[:, None]; E_ = R[0]; d = unit(E_*[1, 0, 1]); m.add(shell([E_+d*(.003+.018*q+.008*q*cs)+v3(0, -.055*q, 0) for q in (0, .5, 1.)], .004, lace, None, closed=True, out=(0, .6, 0)))
        m.add(torus((0, .38, 0), .052, .009, ln, k=20, j=6)); m.add(bows(.38, .056)); y = .82; m.tip = (0, 1.06, 0)
    m.add(tube([(0, y, 0), (0, y+.05, 0), (0, m.tip[1], 0)], [.014, .011, .0015], Mat(steel, 1.), None, k=8, steps=6), torus((0, y+.012, 0), .014, .006, ln, k=14, j=6)); return m

def crayon():
    """Her stand-in for the heroes' grapple pistol: a big violet crayon, held like a wand, pointing along +Z."""
    m = Model(); wax, paper, line = Mat('#8a4cff', .5, .25), Mat('#6a3fc8'), Mat('#f4eeff')
    m.add(tube([(0, 0, -.07), (0, 0, .05), (0, 0, .15)], [.019]*3, paper, None, k=14, up=(0, 1, 0), steps=4), tube([(0, 0, .15), (0, 0, .165), (0, 0, .215)], [.0175, .0165, .006], wax, None, k=14, up=(0, 1, 0), steps=5), tube([(0, 0, -.085), (0, 0, -.075), (0, 0, -.068)], [.017]*3, wax, None, k=14, up=(0, 1, 0), steps=3))
    for z in (-.055, .135): m.add(torus((0, 0, z), .0185, .0035, line, axis=(0, 0, 1), k=18, j=6))
    m.tip = (0, 0, .215); return m

def _soft(ch, v, spin):
    v = tuple(float(x) for x in v)
    if ch in ('lf', 'rf'): return (v[0]*.72, v[1]*.50, v[2]*.55, v[3]*.6, v[4]*.7)
    if ch == 'h': return (v[0]*.6, v[1]*.50, v[2]*.55)
    if ch == 'hr': return (v[0]*.75, np.clip(v[1]*.5, -7, 9), v[2]*.5)
    if ch == 's': return (v[0]*.9, np.clip(v[1]*.5, -10, 14), v[2]*.6)
    if ch == 'hd': return (v[0]*.8, np.clip(v[1]*.5, -12, 16), v[2])
    if ch == 'fl': return (0, v[1]+(v[0] if spin else 0), v[2]*.3)        # somersaults become twirls
    return v
def _aim(r):
    """Open parasol: rests over the shoulder while the hand is near, points its canopy where the hand reaches."""
    d = unit(r[:3]); w = float(smooth(r[3], .66, .95)); return tuple(unit(d*w+v3(-.10, .92, -.38)*(1-w)+v3(0, .12, 0)))
def soften(c, open_=False):
    spin = any(abs(k['fl'][0]) > 150 for _, k in c.keys if 'fl' in k)
    def key(k):
        o = {ch: (_soft(ch, v, spin) if ch in DEFAULT and ch not in ('r', 'l', 'rw', 'lw', 'g') else v) for ch, v in k.items()}
        if open_ and 'r' in k: o['rw'] = _aim(k['r'])
        elif open_: o.pop('rw', None)
        if open_ and 'g' in k: o['g'] = (1, k['g'][1])
        return o
    base = key({**DEFAULT, **c.base}); base.update(g=(1, c.base['g'][1]) if open_ else base['g'])
    n = Clip(c.length, base, [(t, key(k)) for t, k in c.keys], loop=c.loop, hits=c.hits, cancel=c.cancel, lunge=c.lunge, hold=c.hold, breathe=c.breathe, post=c.post)
    if hasattr(c, 'speed'): n.speed = c.speed
    return n

def clips(own):
    """own: her everyday clips (walk, run)."""
    H = C.hero_clips(); c = {}
    for n, x in H.items():
        w = n.split('_')[0]
        if w in ('sword', 'axe', 'gauntlet'): continue
        c[n] = x if x.post else soften(x, w == 'magic')
    FL = D(h=(0, .05, 0), lf=(.050, .03, .075, 6, 30), rf=(-.050, -.05, .055, -6, 44))                # toes just off the ground
    # waiting with the parasol up: she drifts a hand's width above the ground
    idle = {**c['magic_idle'].base, **FL, **D(hr=(-10, 0, 0), s=(0, 0, 0), hd=(0, 4, 5), r=(-.20, -.50, .84, .58), rw=(-.16, .93, -.33), l=(.52, -.80, .15, .80), lw=(.3, .2, .9), g=(1, .1))}
    bob = [(.75, D(h=(.006, .075, 0), hr=(-8, 0, 2), lf=(.050, .04, .10, 6, 32), rf=(-.050, -.05, .080, -6, 46), rw=(-.10, .94, -.33))), (1.5, D(h=(0, .088, 0), hd=(0, 2, -4), lf=(.050, .03, .112, 6, 30), rf=(-.050, -.05, .092, -6, 48), rw=(-.20, .92, -.34))), (2.25, D(h=(-.006, .070, 0), hr=(-12, 0, -2), lf=(.050, .02, .095, 6, 30), rf=(-.050, -.06, .075, -6, 46)))]
    c['magic_idle'] = c['magic_battle_idle'] = Clip(3.0, idle, bob, loop=True, breathe=.6)
    # drifting down under the open parasol, both hands on the handle, feet dangling; the skirt hangs as always
    gl = {**DEFAULT, **D(h=(0, .035, 0), hr=(0, 2, 0), s=(0, -3, 0), hd=(0, 8, 4), r=(-.02, .42, .78, .66), rw=(0, 1, -.06), lo=(1, -.11), l=(.1, .3, .8, .6), g=(1, 1), lf=(0.045, -0.030, 0.025, 6, 52), rf=(-0.045, -0.118, -0.005, -6, 60))}
    c['magic_glide'] = Clip(2.4, gl, [(.6, D(hr=(3, 2, 3), hd=(0, 9, -2), lf=(0.045, -0.006, 0.035, 6, 48), rf=(-0.045, -0.134, 0.005, -6, 64))), (1.2, D(h=(0, .050, 0), hd=(0, 6, -4), lf=(0.045, -0.038, 0.030, 6, 54), rf=(-0.045, -0.102, 0.005, -6, 58))), (1.8, D(hr=(-3, 2, -3), hd=(0, 9, 2), lf=(0.045, -0.070, 0.005, 6, 60), rf=(-0.045, -0.046, 0.025, -6, 52)))], loop=True)
    st = {**c['lance_idle'].base}; c['lance_idle'] = c['lance_battle_idle'] = Clip(2.6, st, [(1.3, D(h=(0, -.035, 0), hd=(0, 2, 4)))], loop=True, breathe=.9)
    # knocked down: she folds onto her knees inside the skirt, never onto her back
    b = {**C.STANCE['lance'], **D(lo=(0, 0))}; b = {k: _soft(k, v, False) if k in ('h', 'hr', 's', 'hd', 'lf', 'rf') else v for k, v in b.items()}
    sit = D(h=(0, -.44, 0), hr=(0, 4, 0), s=(0, 22, 0), hd=(-6, 34, 6), lf=(.10, -.20, 0, 4, 70), rf=(-.10, -.24, 0, -4, 70), r=(-.38, -.84, .48, .86), l=(.34, -.84, .50, .88), rw=(-.5, .1, .8), lw=(-.9, .1, .3), g=(.6, .1), fl=(0, 0, 0))
    c['knockdown'] = Clip(.80, b, [(.12, D(h=(0, .06, -.10), hr=(-10, -5, 0), s=(-8, -8, 4), hd=(0, -10, 8), fl=(0, 40, 0), r=(-.8, .25, .5, .8), l=(.8, .30, .5, .8), lf=(.06, .06, .09, 8, 34), rf=(-.06, -.04, .07, -8, 46))), (.40, {**sit, 'h': (0, -.47, 0), 's': (0, 30, 0)}), (.56, sit), (.80, sit)], hold=True)
    c['down'] = Clip(2.4, {**b, **sit}, [(1.2, D(s=(0, 25, 0), hd=(-8, 38, 6)))], loop=True, breathe=1.4)
    up = {k: b.get(k, DEFAULT[k]) for k in sit}
    c['getup'] = Clip(.72, {**b, **sit}, [(.30, D(h=(0, -.24, .02), s=(0, 16, 0), hd=(0, 14, 0))), (.72, up)], hold=True)
    c['revive'] = Clip(.9, {**b, **sit}, [(.35, D(h=(0, -.26, .02), s=(0, 14, 0), hd=(0, 8, 0))), (.65, D(h=(0, .05, 0), s=(0, -5, 0), hd=(0, -8, 4), r=(-.8, .0, .5, .8), l=(.8, 0, .5, .8), lf=(.05, .03, .07, 6, 30), rf=(-.05, -.05, .05, -6, 44))), (.9, up)], hold=True)
    # finishing blow with the open parasol: gather, rise in a slow spin while the splinters fly, settle with a curtsy
    gz = D(h=(0, -.10, 0), hr=(0, 6, 0), s=(0, 12, 0), hd=(0, 16, 0), r=(-.05, -.30, .95, .55), rw=(-.05, .95, .25), l=(.02, -.40, .92, .52), lw=(-.3, .9, .2), g=(1, .5))
    def air(y, yaw): return D(h=(0, .16, 0), hr=(0, 0, 0), s=(0, -6, 0), hd=(0, -14, 4), r=(-.20, .93, .25, .93), rw=(-.10, 1, .05), l=(.80, .10, .45, .90), lw=(.2, .9, .3), fl=(0, yaw, 0), lf=(.05, .03, .19, 6, 34), rf=(-.05, -.05, .17, -6, 50))
    land = D(h=(0, -.13, -.02), hr=(0, 5, 0), s=(0, 16, 0), hd=(0, 24, 0), fl=(0, 360, 0), r=(-.35, -.55, .70, .70), rw=(-.25, .90, -.25), l=(.72, -.62, .22, .88), lw=(.3, .2, .9), lf=(.05, .09, 0, 14, 0), rf=(-.03, -.18, 0, -26, 44), g=(1, .7))
    c['magic_finisher'] = Clip(2.0, {**idle, 'fl': (0, 0, 0)}, [(.32, gz), (.46, gz), (.60, air(0, 90)), (.95, air(0, 300)), (1.45, land), (2., land)], hits=[(.56, .72)], hold=True)
    v0 = {**FL, **D(hr=(8, 0, 0), s=(0, -2, 0), hd=(8, 0, -8), r=(-.24, -.36, .86, .56), rw=(-.18, .93, -.30), l=(.62, -.45, .55, .80), lw=(.2, .9, .2), g=(1, .1))}
    c['victory'] = Clip(1.6, {**b, 'fl': (0, 0, 0)}, [(.22, D(h=(0, -.10, 0), s=(-14, 6, 0))), (.60, {**air(0, 180), 'h': (0, .12, 0)}), (1.05, {**v0, 'h': (0, .08, 0), 'fl': (0, 360, 0)}), (1.6, {**v0, 'fl': (0, 360, 0)})], hold=True)
    c['victory_hold'] = Clip(3.0, {**idle, **v0}, [(1.5, D(h=(0, .085, 0), lf=(.050, .03, .11, 6, 30), rf=(-.050, -.05, .09, -6, 46), hd=(4, -2, 6)))], loop=True, breathe=.8)
    hold = D(l=(.52, -.80, .18, .84), lw=(.3, .2, .9), lo=(0, 0), _r=1)
    for w, kb in (('lance', D(r=(-.42, -.86, -.05, .76), rw=(.06, .30, .95), g=(1, .5))), ('magic', D(r=(-.20, -.50, .84, .58), rw=(-.16, .93, -.30), g=(1, .2)))):
        kb = {**hold, **kb}
        for n, L, st, lift, bob_, lean, arm, sf in (('run', .50, .62, .16, .028, 8, .30, .42), ('sprint', .42, .80, .20, .034, 11, .34, .36)): c[f'{w}_{n}'] = C.gait(L, st, lift, bob_, lean, arm, stance=sf, heel=56, toe=4, drop=.03, width=.05, hipyaw=8, twist=8, base=kb)
        for n, L, st, lift, arm in (('walk', .92, .40, .07, .22), ('walk_slow', 1.3, .32, .05, .14)): c[f'{w}_{n}'] = C.gait(L, st, lift, .014, 1, arm, stance=.58, heel=36, toe=12, width=.045, hipyaw=8, twist=6, low=-.90, base=kb)
    for n in ('battle_idle', 'ready_attack', 'attack', 'guard'): c[n] = c['lance_'+n]         # she carries no weapon until set_weapon()
    c['sprint'] = C.gait(.42, .80, .20, .034, 11, .34, stance=.36, heel=58, toe=4, drop=.03, width=.05, hipyaw=10, twist=10)
    return c
