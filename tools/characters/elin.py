"""Elin: Thole's daughter, left over from the Merge. A pale porcelain child in gothic lolita mourning dress under a sheer veil."""
from body import *
from geo import *
from heroes import locks, lathe, sway_chain, HAIR

def ruffle(G, w, mat, W, n=26, depth=.016, lace=None, hem=True, inner=None, thick=.006):
    """Gathered strip hanging from a ring of points G (k,3): w metres long, n folds. lace: colour of the lower part."""
    G = np.asarray(G, float); c = G.mean(0); k = n*4; a = np.arange(k)/k*len(G); i = a.astype(int); f = (a-i)[:, None]; P = G[i % len(G)]*(1-f)+G[(i+1) % len(G)]*f; d = unit((P-c)*[1, 0, 1]); cs = np.cos(np.arange(k)*np.pi/2)[:, None]; R = []
    for t in (0, .25, .55, .8, 1.): R.append(P+d*((.010+.35*w)*t+depth*(.25+.75*t)*cs*smooth(t, 0, .4)+.004)+v3(0, -w*t, 0)+v3(0, .18*w*(t == 1)*hem, 0)*(cs < -.5))
    return shell(R, thick, lambda i, j: lace if lace is not None and i >= 3 else mat, W, closed=True, inner=inner, out=c)
def bow(c, w, mat, knot, W='UpperChest', R=None):
    """Ribbon bow facing +Z."""
    out = []
    for s in (1, -1):
        out += [tube([v3(.02*s, 0, .03)*w, v3(.22*s, .05, .08)*w, v3(.46*s, .09, .06)*w, v3(.60*s, .08, .0)*w], np.array([(.05, .035), (.15, .07), (.25, .085), (.20, .04)])*w, mat, W, k=10, steps=10), tube([v3(.03*s, 0, .01)*w, v3(.16*s, -.20, .03)*w, v3(.30*s, -.52, .02)*w], np.array([(.05, .02), (.09, .02), (.13, .015)])*w, knot, W, k=8, steps=8)]
    out.append(ball((0, 0, .06*w), v3(.11, .13, .09)*w, knot, W, 10, 7))
    return [p.xf(R, np.asarray(c)) for p in out]
def rose(c, r, mat, dark, W='Head', ax=(0, 0, 1)):
    """Cloth rose: a bud and two rings of petals around ax."""
    ax = unit(ax); u = unit(np.cross((0, 1, .01), ax)); w = np.cross(ax, u); c = np.asarray(c); out = [ball(c+ax*r*.35, r*.42, dark, W, 9, 6)]
    for q, (n, rad, h, t) in enumerate(((5, .95, .10, .9), (4, .58, .42, .5))):
        for i in range(n): a = (i+.5*q)*2*np.pi/n; d = u*np.cos(a)+w*np.sin(a); s = np.cross(ax, d); up = unit(d*t+ax*(1-t*.6)); out.append(ball((0, 0, 0), (r*.52, r*.40, r*.16), mat if q == 0 else dark, W, 9, 6).xf(np.c_[s, up, np.cross(s, up)], c+d*r*rad*.62+ax*r*h))
    return out
def ringlet(root, tip, r, turns, mat, W):
    """Drill curl hanging from root to tip."""
    root, tip = np.asarray(root, float), np.asarray(tip, float); n = int(turns*9); ax = unit(tip-root); u = unit(np.cross(ax, (0, 0, 1))); w = np.cross(ax, u); q = np.linspace(0, 1, n); a = q*turns*2*np.pi; e = r*.42*np.sin(np.minimum(1, q*4)*np.pi/2)*(1-.55*q)
    return tube(root+(tip-root)*q[:, None]+(u*np.cos(a)[:, None]+w*np.sin(a)[:, None])*e[:, None], np.c_[r*(.80-.50*q), r*(.66-.40*q)], mat, W, k=8, steps=n*2)
def radial_w(chains, parent, y0, y1):
    """Weights for a hanging sheet over chains [(angle, [bones])], by angle and height."""
    ths = np.array([c[0] for c in chains]); wrap = lambda x: np.abs((x+np.pi) % (2*np.pi)-np.pi)
    def W(V):
        out = []
        for v in V:
            dd = wrap(np.arctan2(v[0], v[2])-ths); i, j = np.argsort(dd)[:2]; gap = wrap(ths[i]-ths[j]); wi = np.clip(1-dd[i]/max(gap, 1e-6), 0, 1) if dd[j] < gap+.02 else 1.
            u = np.clip((y0-v[1])/(y0-y1), 0, 1); top = smooth(u, 0, .26); d = {parent: 1-top}
            for c, w in ((i, wi), (j, 1-wi)):
                B = chains[c][1]; x = u*len(B); q = min(int(x), len(B)-1); f = float(smooth(x-q, .55, 1.25)) if q+1 < len(B) else 0.; d[B[q]] = d.get(B[q], 0)+top*w*(1-f)
                if f > 0: d[B[q+1]] = d.get(B[q+1], 0)+top*w*f
            out.append({a: x for a, x in d.items() if x > 1e-3})
        return out
    return W
def sheet(G, mat, W, folds, flip=None):
    """One-sided cloth grid for the veil shader. UV.x counts lace scallops, UV.y runs down."""
    m, k, _ = G.shape; F, _ = grid_faces(m, k, False); p = Part(G.reshape(-1, 3), F, mat, W, uv=np.array([[j/(k-1)*folds, i/(m-1)] for i in range(m) for j in range(k)]), surface='veil')
    if ((p.normals()*(p.V-flip)).sum()) < 0: p.F = p.F[:, ::-1]
    return p

def elin(kid, F):
    import enemies as E
    b = kid(1.20, girth=.84, hand=.95); m = Model(); k = b.k; H = b.headh; c = b.hp(0, .5, -.04); S = v3(1, 0, 0); Z = v3(0, 0, 1)
    skin = Mat('#eee4f8'); hair = Mat('#a58be6', HAIR); hair2 = Mat('#7f62c9', HAIR); blk = Mat('#241d33'); blk2 = Mat('#372c50'); vio = Mat('#6a3fb5'); vio2 = Mat('#4a2b86'); wht = Mat('#f3eefc'); lace = Mat('#cfc2ee'); glow = Mat('#8f5cff', 0, .5, .5); shoe = Mat('#1a1526'); gem = Mat('#b48cff', 1., .15)
    b.coat_push = 1.12; b.coat_knee = True
    # bloomers, opaque tights, gloves, laced boots
    m.add(b.head_part(skin, 1.0, nose=.6, fine=True), b.neck_part(skin), b.ears(skin), b.torso(.845, 1.05, wht, .006), b.trouser(-.1, .36, wht, .016, steps=8), b.trouser(-.1, 1.02, blk2, .003), b.hand_parts(blk, blk))
    m.add(b.trouser(.66, 1.02, lambda t, a: lace if t < .69 else shoe, lambda t: .012+.006*(t < .69), cuts=(.69,), steps=12), b.shoe(shoe, vio2, .96, 1.9))
    for t in (.74, .80, .86): m.add(b.trouser(t, t+.018, vio, .020, steps=3))
    # bodice: black with a white front, violet lacing, high ruffled collar
    def bm(y, a): a = (a+180) % 360-180; w = 28; return vio if w < abs(a) < w+7 else (wht if abs(a) <= w else blk)
    m.add(b.torso(1.04, 1.462, bm, .012, k=64, steps=18)); fr = lambda y, x, o: v3(x, y, b.torso_at(y)[1]+b.torso_at(y)[3]+o-9*x*x)*k
    for y in (1.15, 1.20, 1.25, 1.30):
        for s in (1, -1): m.add(tube([fr(y, -.036*s, .016), fr(y+.02, 0, .020), fr(y+.04, .036*s, .016)], [.0045*k]*3, vio, b.torso_w, k=6, steps=6))
    nk = lambda y, r: ring(v3(0, y, -.012)*k, S, Z, r*k, 2, 24); m.add(solid([nk(1.455, .070), nk(1.462, .078), nk(1.515, .064), nk(1.52, .056)], blk, 'Neck'), ruffle(nk(1.535, .060), .030*k, wht, 'Neck', 14, .007*k, lace), ruffle(nk(1.472, .078), .060*k, wht, 'UpperChest', 18, .009*k, lace))
    m.add(bow(v3(0, 1.415, .140)*k, .16*k, vio, vio2), lathe(b, v3(0, 1.415, .160)*k, [(0, .017*k), (.006*k, .016*k), (.010*k, .009*k)], gem, 'UpperChest', k=12))
    # long sleeves: gathered puff, ribbon, fitted forearm, wide lace cuff
    puff = lambda t: .010+.046*np.clip(np.sin(np.clip((t+.09)/.44, 0, 1)*np.pi), 0, 1)**.7; m.add(b.sleeve(-.085, .36, blk, puff, steps=18, k=22), b.sleeve(.345, .385, vio, .016, steps=4), b.sleeve(.36, .96, lambda t, a: blk2 if a % 40 < 14 else blk, .010, steps=14, k=27))
    A = b.armdir; L = b.wrist-b.sh; rt = unit(np.cross(A, Z))*-1; cu = []
    for t, r in ((.76, .040), (.82, .050), (.89, .066), (.96, .084)): cu.append([b.sh+L*t+(rt*np.sin(a)+Z*np.cos(a))*(r+.006*np.cos(a*12)*(t > .8))*k for a in np.arange(48)*2*np.pi/48])
    m.add(b.both(shell(cu, .006*k, lambda i, j: lace if i == 2 else wht, b.arm_w(), closed=True, out=b.sh+L*.85)), b.sleeve(.735, .775, vio, .018, steps=4))
    # bell skirt: white petticoat, black skirt with violet stripe and lace, scalloped overskirt; all three share one set of bones
    wv = dict(a=(0, 360), chains=10, segs=3, thick=.008, name='SwayCoatBell'); pet = b.skirt(1.10, .47, .24, wht, .004, k=72, wave=.010, inner=wht, **wv); W = pet.W; m.add(pet)
    sk = b.skirt(1.105, .535, .262, lambda y, d: vio if .585 < y < .605 else (lace if y < .555 else blk), .012, k=72, wave=.012, cuts=(.555, .585, .605), inner=blk2, **wv); ov = b.skirt(1.11, .70, .235, lambda y, d: lace if y < .725 else vio2, .020, k=80, wave=.010, cuts=(.725,), inner=vio2, hem=lambda d: 1-.16*np.abs(np.cos(np.radians(d*4))), **wv); sk.W = ov.W = W; m.add(sk, ov)
    w0, f0, bk0, _ = b.torso_at(1.10); r0 = (w0+f0)/2; hem = np.array([[np.sin(a)*(r0+.245), .505, np.cos(a)*(r0+.245)-.01] for a in np.arange(40)*2*np.pi/40])*k; m.add(ruffle(hem, .062*k, wht, W, 30, .016*k, lace, inner=wht), solid([b.torso_ring(y, o) for y, o in ((1.075, .020), (1.08, .034), (1.125, .034), (1.13, .016))], vio, b.torso_w))
    for a in (45, 135, 225, 315): r = r0+.245; q = np.radians(a); m.add(bow(v3(np.sin(q)*r, .775, np.cos(q)*r)*k, .13*k, vio, gem, W, rot((0, 1, 0), a)))
    # sash bow at the back with two long tails
    bk = v3(0, 1.10, -bk0-.040)*k; m.add(bow(bk, .34*k, vio, vio2, 'Hips', rot((0, 1, 0), 180)))
    for i, x in enumerate((.07, -.07)): pts = [bk, bk+v3(x*.6, -.12, -.10)*k, bk+v3(x*1.2, -.32, -.19)*k, bk+v3(x*1.5, -.52, -.24)*k]; m.add(tube(pts, np.array([(.018, .008), (.036, .006), (.044, .006), (.050, .005)])*k, lambda t, a: lace if t > .93 else vio, sway_chain(b, f'SwaySash{i}', pts, 'Hips'), k=10, steps=16, cuts=(.93,)))
    # hair: blunt fringe, long straight back in three swaying groups, two drill curls on each side
    R = []; D = np.linspace(70, 290, 19)
    for i, a in enumerate(np.radians(D)): s, q = np.sin(a), np.cos(a); R.append(((s*.26, .90, q*.28-.05), (s*.48, .42, q*.52-.06), (s*(.46+.03*(i % 2)), -.62-.12*(i % 3), q*.52-.10), .25, .07))
    for j, (lo, hi) in enumerate(((70, 145), (145, 215), (215, 291))):
        a = np.radians((lo+hi)/2); s, q = np.sin(a), np.cos(a); P = [b.hp(s*.44, .9, q*.44-.06), b.hp(s*.47, .18, q*.5-.06), b.hp(s*.47, -.16, q*.52-.08), b.hp(s*.47, -.48, q*.52-.10), b.hp(s*.47, -.9, q*.52-.10)]; n = [f'SwayBack{j}_{i}' for i in range(3)]
        for i in range(3): b.add_bone(n[i], P[i+1], n[i-1] if i else 'Head')
        ps = locks(b, [r for r, d in zip(R, D) if lo <= d < hi], [hair, hair, hair2], H, c, peak=.55, root=.7, tip=.30); w = chain(['Head']+n, P, [.05, .03, .03])
        for p in ps: p.W = w
        m.add(ps)
    for s in (1, -1):
        for q, (x, z, l, r) in enumerate(((.40, .20, -.52, .095), (.46, .05, -.68, .090))): a, e = b.hp(x*s, .46, z), b.hp((x+.04)*s, l, z+.10-.06*q); m.add(ringlet(a, e, r*H, 4.5, [hair, hair2][q], sway_chain(b, f'SwayCurl{"L" if s > 0 else "R"}{q}', [a, a*.66+e*.34, a*.33+e*.67, e], 'Head')))
    m.add(b.scalp(hair, line=.50, back=-.60, off=.045), locks(b, [((.05*x, .98, .10), (x*1.05, .93-.5*x*x, .42-.5*x*x), (x*1.12, .575-.10*abs(x), .435-.95*x*x), .135, .05) for x in np.linspace(-.31, .31, 9)], hair, H, c, tip=.62, root=.8, peak=.6), locks(b, [((.33*s, .80, .18), (.43*s, .50, .25), (.385*s, .20, .27), .14, .05) for s in (1, -1)], hair2, H, c, tip=.5))
    # headdress: band, two standing ruffles, roses and ribbon tails
    def arc(r, z, n=27, wob=0.): an = np.radians(np.linspace(-98, 98, n)); rr = r+wob*np.cos(np.arange(n)*np.pi/2); return np.array([b.hp(np.sin(t)*q*.92, .50+np.cos(t)*q, z) for t, q in zip(an, rr)])
    m.add(tube(arc(.555, .06), [(.030*H, .070*H)]*27, blk, 'Head', k=8, steps=40, up=(0, 0, 1)))
    for z0, dz in ((.10, .10), (.02, -.08)): m.add(shell([arc(.565, z0, 105), arc(.60, z0+dz*.5, 105, .012), arc(.63, z0+dz, 105, .028)], .010*H, lambda i, j: lace if i == 1 else wht, 'Head', out=b.hp(0, .5, 0)))
    for s in (1, -1):
        ax = (.85*s, .35, .55); m.add(rose(b.hp(.50*s, .76, .16), .125*H, vio, vio2, 'Head', ax), rose(b.hp(.54*s, .58, .12), .09*H, blk2, blk, 'Head', ax))
        for i, (x, l) in enumerate(((.03, -.20), (-.03, -.02))): a = b.hp(.55*s, .56, .08+x); pts = [a, a+v3(.05*s, -.22, .02)*H, a+v3(.07*s, (l-.56)*.7, .02)*H, a+v3(.08*s, l-.56, .03)*H]; m.add(tube(pts, np.array([(.022, .008), (.034, .007), (.036, .007), (.038, .006)])*H, [vio, blk][i], sway_chain(b, f'SwayRibbon{"L" if s > 0 else "R"}{i}', pts, 'Head'), k=8, steps=12))
    # the veil: one sheer sheet from the band down past her shoulders, open at the face, and a short one over her brow
    n = 7; ch = []; net = Mat('#4a3478', 0, 0, 0)
    def vp(t, a, fold=1.):
        s, q = np.sin(a), np.cos(a)
        if t < .30: e = t/.30*np.pi/2; return b.hp(s*np.sin(e)*.625, .58+np.cos(e)*.56, min(q*np.sin(e)*.66-.04, .10-.02*t))
        u = (t-.30)/.70; r = .625+.20*u**.9+.030*np.cos(a*15+.6)*fold*smooth(u, 0, .35); return b.hp(s*r, .58-1.60*u, min(q*r*1.04-.04-.05*u, .094+.9*u))
    for i in range(n):
        a = np.radians(52+256*(i+.5)/n); B = []; prev = 'Head'
        for q, t in enumerate((.36, .58, .80)): nm = f'SwayVeil{i}_{q}'; b.add_bone(nm, vp(t, a, 0), prev); B.append(nm); prev = nm
        ch.append((a, B))
    m.add(sheet(np.array([[vp(t, a) for a in np.radians(np.linspace(52, 308, 97))] for t in np.linspace(0, 1, 24)]), net, radial_w(ch, 'Head', b.hp(0, .62, 0)[1], b.hp(0, -1.02, 0)[1]), 24, c))
    b.add_bone('SwayBlusher_0', b.hp(0, .92, .46), 'Head'); T = np.linspace(0, 1, 8); An = np.radians(np.linspace(-66, 66, 45)); W2 = [({'Head': 1-.8*float(smooth(t, .2, 1)), 'SwayBlusher_0': .8*float(smooth(t, .2, 1))} if t > .25 else {'Head': 1.}) for t in T for _ in An]
    m.add(sheet(np.array([[b.hp(np.sin(a)*(.47+.10*t+.014*np.cos(a*17)*t), 1.04-.44*t-.10*(1-np.cos(a)), np.cos(a)*(.16+.44*t**.6+.014*np.cos(a*17)*t)+.03) for a in An] for t in T]), net, W2, 11, c))
    # what the Merge took: a cracked cheek and splinters drifting off
    m.add(E.shards(b.hp(-.64, 1.10, -.16), 7, .26*H, .050*H, [hair, hair2, glow], 'Head', 14), E.crack(b, [b.hp(-.30, .60, .29), b.hp(-.25, .52, .345), b.hp(-.28, .42, .33), b.hp(-.22, .32, .36), b.hp(-.24, .22, .33)], 'Head', .0035, glow))
    return b, m, F(1, w=.198, h=.142, iris='#8a5cff', dark='#3b2080', light='#dccbff', browc='#5c4494', shade='#c9b2e0', lash='#1f1630', mouth=.80, blush='#d79aff', lip='#a274b8', mline='#6a4080', slant=.14, lid=.96, nose=.85, brow=8, browtilt=-.02, ex=.172)

def clips(cl):
    """Her own set: small, careful movements that set the skirt, curls and veil swinging."""
    from rig import Clip
    import clips as C
    D = dict; fold = D(h=(0, -.010, 0), hr=(0, 0, 0), s=(0, 2, 0), hd=(0, 6, 0), r=(.34, -.70, .66, .66), l=(-.34, -.74, .62, .68), rw=(.9, .1, .3), lw=(-.9, .1, .3), g=(.35, .35), lf=(.065, .02, 0, 14, 0), rf=(-.065, .02, 0, -14, 0)); c = {}
    c['relax'] = c['idle'] = Clip(4.0, fold, [(1., D(hr=(3, 0, 2), hd=(6, 5, 5))), (2., D(hr=(0, 0, 0), hd=(0, 7, 0))), (3., D(hr=(-3, 0, -2), hd=(-7, 4, -5)))], loop=True, breathe=.8)
    hold = D(r=(-.52, -.80, .18, .84), l=(.52, -.80, .18, .84), rw=(-.3, .2, .9), lw=(.3, .2, .9), g=(.8, .8)); dip = {**hold, **D(h=(0, -.15, -.02), hr=(0, 6, 0), s=(0, 20, 0), hd=(0, 34, 0), r=(-.72, -.62, .22, .88), l=(.72, -.62, .22, .88), lf=(.05, .10, 0, 16, 0), rf=(-.02, -.20, 0, -30, 46))}
    c['curtsy'] = Clip(2.2, fold, [(.35, {**hold, 'hd': (0, 2, 0)}), (.85, dip), (1.25, {**dip, 'h': (0, -.155, -.02)}), (1.7, {**hold, 'hd': (0, -2, 4)})])
    out = D(r=(-.90, -.34, .10, .86), l=(.90, -.34, .10, .86), rw=(-.5, .6, .5), lw=(.5, .6, .5), g=(.1, .1)); up = [(t, D(lf=(.03, .0, .0, 8, 34), rf=(-.05, -.06, .10 if i % 2 else .02, -8, 46))) for i, t in enumerate((.5, .75, 1., 1.25))]
    c['twirl'] = Clip(1.9, fold, [(0, D(fl=(0, 0, 0))), (.28, D(h=(0, -.07, 0), s=(-16, 4, 0), hd=(-10, 2, 0), fl=(0, -24, 0), r=(-.5, -.5, .6, .7), l=(.3, -.6, .6, .6))), (.60, {**out, 'fl': (0, 130, 0), 'h': (0, .01, 0), 's': (6, -3, 0), 'hd': (10, -8, 6)}), (1.05, {**out, 'fl': (0, 330, 0), 'h': (0, .01, 0), 's': (4, -3, 0), 'hd': (4, -6, 4)}), (1.32, {**hold, 'fl': (0, 360, 0), 'h': (0, -.05, 0), 's': (0, 6, 0), 'hd': (0, 0, 6)}), (1.9, D(fl=(0, 360, 0)))]+up)
    c['twirl'].keys.sort(key=lambda k: k[0])
    c['shy'] = Clip(2.4, fold, [(.4, D(r=(.18, .02, .98, .46), rw=(.25, .95, .1), hd=(-16, 14, -6), s=(-8, 4, 0), g=(.3, .3))), (1.5, D(r=(.18, .04, .98, .46), rw=(.25, .95, .1), hd=(-12, 10, -8), s=(-6, 4, 0), g=(.3, .3)))])
    c['veil'] = Clip(2.6, fold, [(.5, D(l=(.30, .42, .86, .58), lw=(-.3, .95, 0), hd=(10, 8, 4), g=(.35, .7))), (1.0, D(l=(.55, .34, .72, .66), lw=(-.2, .95, 0), hd=(14, 2, 6), g=(.35, .8))), (1.8, D(l=(.52, .30, .76, .64), lw=(-.2, .95, 0), hd=(8, -2, 4), g=(.35, .8)))])
    w = C.gait(.92, .40, .07, .014, 1, .22, stance=.58, heel=36, toe=12, width=.045, hipyaw=9, twist=8, low=-.90); c['walk'] = w
    c['run'] = C.gait(.50, .62, .16, .028, 9, .30, stance=.42, heel=56, toe=4, drop=.03, width=.05, hipyaw=10, twist=10, base={**hold, '_r': 1})
    return c
