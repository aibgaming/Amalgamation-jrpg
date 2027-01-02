"""The playable cast. Each function returns (Build, Model, face style)."""
from body import *
from geo import *
HAIR = .5      # Mat.metal value the shader treats as hair shine

def ivo(c=None):
    c_ = {**dict(skin='#f3cdb2', ink='#1b1b24', ink2='#2a2a37', yel='#ffd400', wht='#ecebe6', tee='#34343f', hair='#20202b', bleach='#f2e3b0', rub='#101016', gry='#4b4c5b', strap='#4a4c60'), **(c or {})}
    b = Build(1.76, shoulder=.98, girth=.95, leg=.97, waist=.96); m = Model(); k = b.k
    skin = Mat(c_['skin']); ink = Mat(c_['ink']); ink2 = Mat(c_['ink2']); yel = Mat(c_['yel']); wht = Mat(c_['wht']); tee = Mat(c_['tee']); hair = Mat(c_['hair'], HAIR); bleach = Mat(c_['bleach'], HAIR); met = Mat('#b9bcc8', 1.); rub = Mat(c_['rub']); gry = Mat(c_['gry'])
    m.add(b.head_part(skin, .98, cheek=1.1, chin=1.1, fine=True), b.neck_part(skin), b.ears(skin))
    # tee, trousers, boots
    m.add(b.torso(1.0, 1.455, tee, .004, cuts=()), b.torso(.845, 1.055, ink2, .006, cuts=(1.03,)))
    m.add(b.trouser(-.10, .93, lambda t, a: yel if 60 < a < 112 and .1 < t < .80 and not .44 < t < .52 else ink2, lambda t: .010+.012*smooth(t, .45, .8), cuts=(.1, .44, .52, .80), k=20))
    m.add(b.trouser(.76, 1.02, lambda t, a: yel if t > .965 else ink, lambda t: .018+.006*(t < .80), cuts=(.77, .80, .965), steps=10), b.shoe(ink, yel, 1.03, 1.5))
    for q, t in enumerate((.82, .88)): m.add(b.trouser(t, t+.028, gry, .026, steps=4))
    # belt
    m.add(solid([b.torso_ring(y, o) for y, o in ((1.0, .008), (1.004, .018), (1.036, .018), (1.04, .008))], rub, b.torso_w), box(v3(.05, .04, .014)*k, met, .2, 'Hips').xf(t=v3(0, 1.02, .118)*k))
    # cropped jacket
    off = lambda y: .020+.016*smooth(y, 1.12, 1.2)+.006*(y < 1.145)
    gap = lambda y: 20+26*smooth(y, 1.28, 1.44)
    def jm(y, a):
        if y < 1.145: return ink2
        if 1.285 < y < 1.325: return yel
        if 1.335 < y < 1.345: return yel
        return ink
    m.add(b.jacket(1.10, 1.462, jm, off, gap, .014, cuts=(1.145, 1.285, 1.325, 1.335, 1.345), inner=yel))
    # standing collar
    G = []
    for q, (y, r) in enumerate(((1.435, .094), (1.47, .088), (1.51, .096), (1.545, .108))):
        an = np.radians(np.linspace(30+q*4, 330-q*4, 30)); G.append(np.c_[np.sin(an)*r*1.02, y+.018*np.cos(an)*-1*(q/3), np.cos(an)*r-.014]*k)
    m.add(shell(G, .012*k, lambda i, j: yel if i == 2 else ink, 'UpperChest', inner=ink2, out=(0, 1.49*k, 0)))
    # sleeves
    m.add(b.sleeve(-.075, .93, lambda t, a: yel if .30 < t < .36 or .885 < t else ink, lambda t: .013+.010*smooth(t, .6, .86)-.006*(t > .9), cuts=(.30, .36, .885, .9), n=2.1))
    m.add(b.hand_parts(skin, rub), b.sleeve(.91, 1.02, rub, .006, steps=5))
    # crossbody courier strap + bag
    m.add(b.strap(1.24, -1.35, .042, Mat(c_['strap']), .044))
    bag = [box(v3(.20, .15, .075)*k, ink2, .22), box(v3(.205, .085, .082)*k, yel, .2).xf(t=v3(0, .04, .002)*k), box(v3(.03, .05, .09)*k, rub, .2).xf(t=v3(-.05, .01, .002)*k), box(v3(.03, .05, .09)*k, rub, .2).xf(t=v3(.05, .01, .002)*k)]
    for p in bag: p.W = 'Hips'; m.add(p.xf(rot((0, 1, 0), 192), v3(.06, 1.045, -.16)*k))
    # shoulder reflector tag, chest pocket
    m.add(box(v3(.055, .03, .012)*k, wht, .2, 'UpperChest').xf(rot((0, 1, 0), 26), v3(.098, 1.25, .137)*k))
    # hair
    c = b.hp(0, .5, -.04); H = b.headh; m.add(b.scalp(hair, line=.46, back=-.52))
    def L(d): return .50 if d[1] < .1 else .58
    m.add(b.hair_field(hair, 44, L, lambda d: .27, .055, seed=4, lift=.09, droop=.30, jitter=.24, tipout=.13, hang=.5, front_cut=.15))
    def bang(x0, z0, x1, y1, z1, w, mt=hair, lift=.10, y0=.99, th=.05, mid=None):
        p0 = b.hp(x0, y0, z0); p3 = b.hp(x1, y1, z1); p1 = b.hp(x0*1.2, y0+lift, z0+.26); p2 = b.hp(x1*1.05+(x0-x1)*.2, y1+.34, z1+.10)
        return lock([p0, p1, p2, p3], w*H, th*H, mt, None, 'Head', center=c, steps=10, peak=.45, root=.6)
    m.add(bang(-.14, .0, -.32, .44, .34, .20), bang(-.06, .04, -.20, .49, .41, .20), bang(-.01, .06, -.07, .43, .44, .17), bang(.05, .06, .05, .50, .45, .16), bang(.10, .05, .17, .45, .43, .19, bleach, .125, .995, .06), bang(.13, .03, .235, .50, .40, .13, bleach, .12), bang(.16, .0, .33, .42, .33, .20), bang(-.18, -.05, -.40, .36, .22, .19), bang(.20, -.05, .41, .33, .18, .18), bang(-.2, -.12, -.42, .25, .06, .17), bang(.22, -.14, .43, .24, .04, .16))
    for x, z, tx, ty, tz in ((.06, -.18, .22, 1.20, -.02), (-.08, -.2, -.24, 1.17, -.14), (0, -.28, .05, 1.16, -.42)):
        m.add(lock([b.hp(x, .97, z), b.hp(x*1.1, 1.10, z), b.hp(tx*.7, ty+.01, (z+tz)/2), b.hp(tx, ty, tz)], .17*H, .06*H, hair, None, 'Head', center=c, steps=9))
    # earring
    m.add(torus(b.hp(.385, .31, -.05), .012*k, .003*k, Mat(c_['yel'], 1.), (1, 0, 0), 'Head', 12, 6))
    face = dict(w=.205, h=.120, iris='#e0a800', dark='#6b3b00', light='#ffe978', browc='#1b1a22', shade='#c98a74', brow=15, browy=1.02, tilt=.14)
    return b, m, face

def sway_chain(b, name, pts, parent, blend=.03):
    """Bones for a hanging strand, weighted along its length."""
    prev = parent; names = []
    for i, p in enumerate(pts[:-1]): n = f'{name}_{i}'; b.add_bone(n, p, prev); names.append(n); prev = n
    return chain(names, pts, blend)
def braid(b, path, r, mats, name, parent='Head', n=9, bones=4):
    """Plaited tail: overlapping teardrops left and right of the path."""
    P = bezier(path, 40); pts = P[np.linspace(0, 39, bones+1).astype(int)]; W = sway_chain(b, name, pts, parent); out = []; T = unit(np.gradient(P, axis=0))
    for i in range(n):
        for s in (1, -1):
            q = (i+.5+.25*s)/n; j = int(q*39); t = T[j]; c = P[j]; rad = r*(1-.55*q); side = unit(np.cross(t, v3(0, .1, 1))); L = rad*2.6; f = np.cross(side, t)
            a = c+side*s*rad*.95-t*L*.55+f*rad*.1; m = c+side*s*rad*.75+f*rad*.35; e = c-side*s*rad*.25+t*L*.75
            out.append(tube([a, (a+m)/2+side*s*rad*.1, m, e], np.array([.35, .78, .80, .2])*rad, mats[i % len(mats)], W, k=9, steps=9))
    return out, W, P
def lathe(b, c, prof, mat, bone, axis=(0, 0, 1), k=20):
    """Solid of revolution about axis. prof: (height, radius)."""
    ax = unit(axis); u = unit(np.cross(ax, (.1, 1, .2))); w = np.cross(ax, u)
    return solid([[np.asarray(c)+ax*h+(u*np.cos(a)+w*np.sin(a))*r for a in np.arange(k)*2*np.pi/k] for h, r in prof], mat, bone)
def locks(b, spec, mat, H, c, **kw):
    """Hair from rows of (root, mid, tip, width, thickness) in head units; mid is pushed out to keep volume."""
    out = []
    for i, (r, m, t, w, th) in enumerate(spec):
        r, m, t = (np.array(x, float) for x in (r, m, t)); out.append(lock([b.hp(*r), b.hp(*(r*.35+m*.65+(0, .05, 0))), b.hp(*m), b.hp(*t)], w*H, th*H, mat[i % len(mat)] if isinstance(mat, list) else mat, None, 'Head', center=c, steps=10, **{**dict(peak=.45, root=.6), **kw}))
    return out

def maren():
    b = Build(1.80, shoulder=.97, hip=1.05, girth=.90, waist=.90, leg=1.0, arm=.95, bust=.85, chest=.93, neck=.88, hand=.92); m = Model(); k = b.k; H = b.headh; c = b.hp(0, .5, -.04)
    skin = Mat('#b57a56'); navy = Mat('#1f3a4c'); deep = Mat('#15252f'); teal = Mat('#12c8c0'); wht = Mat('#eef0e6'); hair = Mat('#cfd6de', HAIR); hair2 = Mat('#aeb8c6', HAIR); shaved = Mat('#8c95a3'); rope = Mat('#e0a65a'); met = Mat('#c9d2d6', 1.)
    m.add(b.head_part(skin, .93, cheek=1.2, nose=.92, lips=1.35, fine=True), b.neck_part(skin), b.ears(skin))
    # sleeveless rash guard with a bare midriff line, suit peeled to the waist
    def tm(y, a): return teal if (62 < a < 118 or 242 < a < 298) else (wht if 1.392 < y < 1.404 else navy)
    m.add(b.torso(1.0, 1.44, skin, 0), b.torso(1.135, 1.47, tm, .008, cuts=(1.15, 1.392, 1.404), steps=22)); m.add(torus(v3(0, 1.462, -.012)*k, .062*k, .010*k, teal, weights='UpperChest', squash=1.6))
    m.add(b.torso(.845, 1.035, navy, .008), b.sleeve(-.02, 1.02, skin, 0, steps=24)); m.add(b.sleeve(-.07, .09, lambda t, a: teal if t > .072 else navy, .007, cuts=(.072,), steps=9))
    roll = b.skirt(1.075, .985, .030, deep, .020, (0, 360), 36, .016, 5, chains=6, name='SwayCoatR', segs=1); m.add(roll, solid([b.torso_ring(y, o) for y, o in ((1.055, .018), (1.062, .040), (1.085, .044), (1.10, .018))], deep, b.torso_w))
    # the tied sleeves
    kn = v3(.045, 1.045, .145)*k; m.add(ball(kn, v3(.034, .028, .024)*k, deep, 'Hips'))
    for i, (x, L) in enumerate(((.03, .30), (-.05, .24))):
        pts = [kn, kn+v3(x*.6, -.10, .035)*k, kn+v3(x*1.1, -L*.75, .03)*k, kn+v3(x*1.3, -L, .015)*k]; W = sway_chain(b, f'SwayTie{i}', [pts[0], pts[2], pts[3]], 'Hips'); m.add(tube(pts, np.array([(.018, .012), (.030, .014), (.033, .014), (.030, .010)])*k, lambda t, a: teal if t > .86 else deep, W, k=12, steps=12, cuts=(.86,)))
    m.add(b.trouser(-.10, .97, lambda t, a: teal if (70 < a < 105 and .06 < t < .84) or .46 < t < .475 or .555 < t < .57 else (deep if .475 < t < .555 else navy), lambda t: .007, cuts=(.06, .46, .475, .555, .57, .84), k=22)); m.add(b.trouser(.84, 1.02, lambda t, a: wht if t < .865 else deep, .016, cuts=(.865,), steps=8), b.shoe(deep, teal, .97, 1.1))
    for s in (1, -1): m.add(box((.016*k, .07*k, .05*k), met, .2, 'LeftUpperLeg' if s > 0 else 'RightUpperLeg').xf(t=v3(s*.196, .84, .01)*k))
    # dive gloves, arm wrap, tooth necklace
    m.add(b.hand_parts(skin, deep)); m.add(b.sleeve(.66, 1.02, lambda t, a: teal if t < .69 else (wht if .80 < t < .815 else deep), .008, cuts=(.69, .80, .815), steps=10)); W = b.arm_w()
    for t in (.30, .35, .40): m.add(b.sleeve(t, t+.03, wht, .006, steps=3, side=False))
    m.add(tube([b.torso_ring(y, .012, 32)[i] for y, i in ((1.45, 5), (1.41, 3), (1.375, 0), (1.41, -3), (1.45, -5))], [.0035*k]*5, rope, 'UpperChest', k=6, steps=16)); m.add(lock([v3(0, 1.375, .123)*k, v3(0, 1.36, .130)*k, v3(0, 1.34, .134)*k, v3(0, 1.325, .130)*k], .018*k, .007*k, wht, (0, 0, 1), 'UpperChest', 7))
    # hair: shaved right side, swept over to the left, long braid
    m.add(b.scalp(shaved, line=.50, back=-.50, off=.022)); R = []
    for i, z in enumerate((.20, .10, -.02, -.14, -.26, -.36)): R.append(((-.14, .99-.02*i, z), (.20, 1.12-.015*i, z+.05), (.42, .66-.05*i, z*.9+.06), .26, .07))
    for i, z in enumerate((.26, .16, .04, -.1, -.24)): R.append(((-.02, 1.0, z), (.30, 1.06, z+.08), (.455, .46-.05*i, z*.8+.05), .22, .06))
    m.add(locks(b, R, [hair, hair2], H, c)); m.add(locks(b, [((-.10, 1.0, .18), (-.02, 1.05, .46), (.13, .60, .44), .24, .06), ((-.05, 1.0, .16), (.16, 1.0, .46), (.31, .40, .37), .22, .06), ((.02, 1.0, .12), (.28, .95, .40), (.42, .26, .24), .19, .05), ((-.12, .99, .15), (-.12, 1.02, .42), (-.10, .74, .42), .15, .05)], hair, H, c))
    for i, a in enumerate(np.linspace(-.28, .36, 6)): m.add(locks(b, [((a, .95, -.25), (a*1.15+.05, .72, -.56), (.14+a*.15, .22, -.44), .22, .07)], [hair, hair2][i % 2], H, c, root=.9))
    top = b.hp(.14, .24, -.46); pl, W, P = braid(b, [top, top+v3(.02, -.02, -.06)*k, top+v3(.02, -.28, -.15)*k, top+v3(.0, -.62, -.08)*k], .034*k, [hair, hair2], 'SwayBraid', n=11); m.add(pl); m.add(torus(top+v3(0, -.01, -.005)*k, .030*k, .010*k, teal, weights='Head', axis=(0, 1, .2), squash=1.6)); e = P[-1]
    m.add(torus(P[-4], .017*k, .007*k, teal, weights=W, squash=2), lock([e, e-v3(0, .03, 0)*k, e-v3(0, .06, .01)*k, e-v3(0, .10, 0)*k], .035*k, .02*k, hair2, (0, 0, -1), W, 7))
    # dive mask pushed up on her head
    for s in (1, -1): m.add(lathe(b, b.hp(.165*s, .84, .40), [(-.004*k, .030*k), (.014*k, .036*k), (.020*k, .034*k), (.021*k, .027*k)], deep, 'Head', axis=(.25*s, .45, 1)), lathe(b, b.hp(.168*s, .846, .41), [(.006*k, .028*k), (.018*k, .027*k), (.020*k, .02*k)], Mat('#7ff0ea', 1., .1), 'Head', axis=(.25*s, .45, 1)))
    m.add(tube([b.hp(x, y, z) for x, y, z in ((.28, .82, .34), (.42, .80, .12), (.43, .76, -.2), (.22, .70, -.52), (0, .68, -.57), (-.22, .70, -.52), (-.42, .76, -.2), (-.41, .80, .12), (-.28, .82, .34))], [(.012*k, .005*k)]*9, deep, 'Head', k=8, steps=40, up=(0, 1, 0)), box((.035*k, .014*k, .016*k), deep, .2, 'Head').xf(t=b.hp(0, .84, .44)))
    face = dict(w=.195, h=.132, iris='#18b8b0', dark='#0a4a52', light='#9ff5ea', browc='#9aa4b2', shade='#80492f', brow=13, browy=1.0, tilt=.17, fem=1, lash='#1a1216', lip='#9a4a40', over=f'<path d="M700 590 l58 14 M706 606 l44 11" stroke="#12c8c0" stroke-width="7" stroke-linecap="round"/>')
    return b, m, face

def bram():
    b = Build(1.95, shoulder=1.24, hip=1.08, girth=1.18, arm=1.20, leg=1.06, chest=1.12, waist=1.14, head=.96, hand=1.18, neck=1.25); m = Model(); k = b.k; H = b.headh; c = b.hp(0, .5, -.04)
    skin = Mat('#eab893'); grn = Mat('#4f9a34'); dk = Mat('#35682a'); brn = Mat('#6b4a33'); brn2 = Mat('#4a3426'); cream = Mat('#ece0c0'); st = Mat('#a9b0ad', 1.); st2 = Mat('#77807c', 1.); rust = Mat('#b5653a', 1.); hair = Mat('#9a4424', HAIR); hair2 = Mat('#7d341d', HAIR); pnt = Mat('#4b4a3c')
    m.add(b.head_part(skin, 1.12, cheek=.8, nose=1.25, chin=1.3, brow=1.5, fine=True), b.neck_part(skin), b.ears(skin))
    m.add(b.torso(1.0, 1.465, lambda y, a: dk if (y*26) % 1 < .18 or (a % 30) < 4 else grn, .012, steps=60, k=60)); m.add(b.torso(.845, 1.05, pnt, .010))
    m.add(b.sleeve(-.07, .50, lambda t, a: dk if (t*13) % 1 < .18 else grn, lambda t: .014+.006*smooth(t, .2, .45), steps=40), b.sleeve(.46, .56, lambda t, a: cream, .026, steps=6), b.sleeve(.5, 1.02, skin, 0))
    # welded chest plate, held by harness straps
    def pm(y, a): a = (a+180) % 360-180; return rust if (a < -20 and y < 1.27) else (st2 if 1.262 < y < 1.275 or -23 < a < -18 else st)
    G = [b.torso_ring(y, .040+.018*smooth(y, 1.14, 1.28), 26, np.radians(-62), np.radians(62), 2.6) for y in np.unique(np.r_[np.linspace(1.14, 1.42, 14), 1.262, 1.275])]; ys = np.unique(np.r_[np.linspace(1.14, 1.42, 14), 1.262, 1.275]); m.add(shell(G, .016*k, lambda i, j: pm((ys[i]+ys[i+1])/2, -62+(j+.5)*124/25), b.torso_w, out=(0, 1.28*k, 0)))
    for x, y in ((.13, 1.40), (-.13, 1.40), (.12, 1.17), (-.12, 1.17), (-.05, 1.30), (.02, 1.22)):
        g = b.torso_ring(y, .058, 90, n=2.6); p = g[np.argmin(np.abs(g[:, 0]-x*k)+(g[:, 2] < 0)*9)]; m.add(lathe(b, p, [(-.006*k, .010*k), (.004*k, .010*k), (.007*k, .006*k)], st2, b.torso_w, k=8))
    m.add(b.strap(1.27, 1.5, .05, brn, .030), b.strap(1.27, -1.5, .05, brn, .026)); m.add(solid([b.torso_ring(y, o) for y, o in ((1.0, .012), (1.006, .028), (1.055, .028), (1.06, .012))], brn2, b.torso_w), box(v3(.07, .055, .018)*k, st, .2, 'Hips').xf(t=v3(0, 1.03, b.torso_at(1.03)[1]+.03)*k))
    # big left pauldron of mismatched plates, right shoulder pad
    S = b.p('LeftUpperArm'); mats = [st, rust, st2]
    for i, (r, o) in enumerate(((.150, .030), (.132, -.030), (.114, -.085))):
        m.add(shell([[S+np.array([np.sin(e)*np.cos(t)*r+.015, np.cos(e)*r+o, np.sin(e)*np.sin(t)*r])*k for t in np.linspace(0, 2*np.pi, 22, endpoint=False)] for e in np.linspace(.02, 1.2, 8)], .014*k, lambda q, j, i=i: st2 if q == 6 else mats[i], 'LeftUpperArm', closed=True, out=S))
    SR = S*[-1, 1, 1]; m.add(shell([[SR+np.array([np.sin(e)*np.cos(t)*.118-.008, np.cos(e)*.118+.01, np.sin(e)*np.sin(t)*.118])*k for t in np.linspace(0, 2*np.pi, 20, endpoint=False)] for e in np.linspace(.02, 1.1, 7)], .012*k, lambda q, j: brn2 if q == 5 else brn, 'RightUpperArm', closed=True, out=SR))
    m.add([p for p in b.sleeve(.66, .96, lambda t, a: st2 if t < .69 or t > .93 else st, lambda t: .018, cuts=(.69, .93), steps=8, side=False, n=2.4)]) if False else None
    m.add(b.sleeve(.66, .96, lambda t, a: st2 if t < .69 or t > .93 else (rust if 150 < a < 250 else st), .016, cuts=(.69, .93), steps=8, n=2.4)); m.add(b.hand_parts(skin, brn))
    # trousers, patches, boots, one greave
    m.add(b.trouser(-.10, .90, lambda t, a: brn if (.42 < t < .58 and (a < 60 or a > 300)) else pnt, lambda t: .014+.014*smooth(t, .4, .8), cuts=(.42, .58), k=22)); m.add(b.trouser(.70, 1.02, lambda t, a: cream if t < .725 else brn2, lambda t: .040-.014*smooth(t, .8, 1), cuts=(.725,), steps=9), b.shoe(brn2, Mat('#2c2018'), 1.14, 1.4))
    gr = b.trouser(.55, .92, lambda t, a: st2 if t < .575 or t > .9 else st, .040, cuts=(.575, .9), steps=9, side=False, n=2.5); m.add(gr)
    # apron tails and orchard scarf
    m.add(b.skirt(1.03, .60, .05, lambda y, d: brn2 if y < .62 else brn, .030, (-50, 50), 20, .012, chains=3, name='SwayCoatA', cuts=(.62,))); m.add(torus(v3(0, 1.462, -.008)*k, .092*k, .026*k, cream, weights='UpperChest', squash=.9, axis=(0, 1, .18)), torus(v3(0, 1.435, .004)*k, .104*k, .024*k, cream, weights='UpperChest', squash=.9, axis=(0, 1, .25)))
    kn = v3(.07, 1.42, .135)*k
    for i, (x, L) in enumerate(((.05, .20), (-.01, .15))): pts = [kn, kn+v3(x*.6, -.06, .05)*k, kn+v3(x, -L*.7, .05)*k, kn+v3(x*1.1, -L, .045)*k]; m.add(tube(pts, np.array([(.014, .012), (.030, .012), (.034, .011), (.036, .006)])*k, cream, sway_chain(b, f'SwayScarf{i}', [pts[0], pts[2], pts[3]], 'UpperChest'), k=10, steps=10))
    # swept-back hair and full beard
    m.add(b.scalp(hair2, line=.52, back=-.50, off=.03)); R = []
    for i, x in enumerate(np.linspace(-.27, .27, 7)): j = (i*37 % 5)/5; R.append(((x, .77-.9*x*x, .32-.5*x*x), (x*1.25+.03*j, 1.13+.08*j-.7*x*x, .16+.1*j), (x*1.35+.05, 1.0-.5*x*x, -.48), .23, .09))
    for i, x in enumerate(np.linspace(-.33, .33, 7)): R.append(((x, .98-1.2*x*x, .0), (x*1.25, .98-x*x, -.42), (x*1.05, .34, -.56), .22, .08))
    for s in (1, -1): R += [((.33*s, .74, .18), (.45*s, .72, -.05), (.42*s, .42, -.38), .18, .06), ((.36*s, .62, .15), (.46*s, .52, -.05), (.42*s, .28, -.28), .16, .05), ((.345*s, .60, .16), (.40*s, .48, .12), (.375*s, .26, .12), .13, .05)]
    m.add(locks(b, R, [hair, hair, hair2], H, c, root=.35)); B = []
    for i, a in enumerate(np.radians(np.linspace(-78, 78, 13))):
        sn, co = np.sin(a), np.cos(a); B.append(((sn*.345, .22+.13*abs(sn)**2, co*.33+.02), (sn*.37, .06+.12*abs(sn)**2, co*.37+.04), (sn*.22, -.12+.12*abs(sn), co*.30+.06), .16, .08))
    for i, a in enumerate(np.radians(np.linspace(-50, 50, 8))): sn, co = np.sin(a), np.cos(a); B.append(((sn*.30, .125, co*.35), (sn*.30, .0, co*.39+.03), (sn*.13, -.19, co*.25+.09), .15, .08))
    for s in (1, -1): B += [((.015*s, .262, .395), (.09*s, .262, .43), (.19*s, .17, .36), .095, .06)]
    m.add(locks(b, B, [hair, hair2], H, b.hp(0, .3, 0), root=.9, blend=.35))
    face = dict(w=.165, h=.100, iris='#5f9a3c', dark='#26401c', light='#c6e88f', browc='#7d341d', shade='#b9785a', brow=24, browy=1.12, tilt=.04, irisw=.95, ey=.44, over=''.join(f'<circle cx="{x}" cy="{y}" r="5" fill="#c98a68"/>' for x, y in ((420, 648), (442, 634), (462, 652), (562, 652), (584, 634), (606, 648))))
    return b, m, face

def samira():
    b = Build(1.60, shoulder=.90, hip=1.02, girth=.90, waist=.86, arm=.90, leg=.95, bust=.55, chest=.92, neck=.84, hand=.92, head=1.09); m = Model(); k = b.k; H = b.headh; c = b.hp(0, .5, -.04)
    skin = Mat('#d29a6c'); cor = Mat('#ff4f5e'); org = Mat('#ff8a3c'); plum = Mat('#3b2244'); pl2 = Mat('#55305c'); cream = Mat('#fbe9d2'); gold = Mat('#e8b04a', 1.); hair = Mat('#3a2230', HAIR); hair2 = Mat('#4c2c3c', HAIR); glass = Mat('#ffb46a', 1., .35); blk = Mat('#231628')
    m.add(b.head_part(skin, .92, cheek=.8, nose=.85, lips=1.25, fine=True), b.neck_part(skin), b.ears(skin))
    m.add(b.torso(1.0, 1.462, lambda y, a: cream if a < 24 or a > 336 else pl2, .006, k=40), b.torso(.845, 1.05, plum, .008)); m.add(b.trouser(-.10, .30, plum, lambda t: .012+.016*smooth(t, 0, .3)), b.trouser(.2, .80, blk, .002)); m.add(b.trouser(.62, 1.02, lambda t, a: gold if t < .64 or .80 < t < .815 else pl2, lambda t: .016, cuts=(.64, .80, .815), steps=12), b.shoe(pl2, gold, .95, 1.25))
    # layered coat: fitted body, two flared tails
    gap = lambda y: 24+16*smooth(y, 1.28, 1.44)+8*smooth(y, 1.10, 1.02)
    m.add(b.jacket(1.055, 1.462, lambda y, a: (org if a < gap(y)+13 or a > 347-gap(y) else cor), .018, gap, .010, inner=org, k=44)); m.add(b.skirt(1.07, .36, .26, lambda y, d: gold if y < .385 else (org if .42 < y < .47 else cor), .018, (26, 334), 56, .010, chains=10, cuts=(.385, .42, .47), inner=org, wave=.012, segs=3)); m.add(b.skirt(1.075, .70, .17, lambda y, d: gold if y < .72 else plum, .034, (44, 316), 48, .009, chains=8, name='SwayCoatU', cuts=(.72,), inner=pl2, hem=lambda d: 1-.22*np.cos(np.radians(d))))
    m.add(solid([b.torso_ring(y, o) for y, o in ((1.055, .020), (1.06, .040), (1.10, .040), (1.105, .020))], blk, b.torso_w), lathe(b, v3(0, 1.08, b.torso_at(1.08)[1]+.03)*k, [(0, .026*k), (.012*k, .026*k), (.016*k, .018*k)], gold, 'Hips'))
    for i, x in enumerate((-.145, -.11, .125)): m.add(lathe(b, v3(x, 1.04, .06+.02*i)*k, [(-.03*k, .013*k), (.02*k, .013*k), (.03*k, .007*k), (.042*k, .007*k)], [glass, cor, glass][i], 'Hips', axis=(0, 1, 0), k=10))
    # wide sleeves with turned cuffs
    m.add(b.sleeve(-.07, .84, lambda t, a: gold if .765 < t < .78 else (org if t > .78 else cor), lambda t: .012+.030*smooth(t, .35, .84), cuts=(.765, .78)), b.sleeve(.7, 1.02, blk, .004)); m.add(b.hand_parts(skin, blk))
    m.add(solid([ring(v3(0, y, z)*k, v3(1, 0, 0), v3(0, 0, 1), np.array(r)*k, 2, 28) for y, z, r in ((1.42, .0, (.10, .09, .10, .09)), (1.445, .006, (.125, .125, .125, .105)), (1.485, .006, (.120, .125, .120, .105)), (1.505, .0, (.085, .09, .085, .08)))], plum, 'UpperChest')); kn = v3(-.05, 1.44, .12)*k
    for i, (x, L) in enumerate(((-.05, .26), (.01, .20))): pts = [kn, kn+v3(x*.6, -.07, .05)*k, kn+v3(x, -L*.7, .04)*k, kn+v3(x*1.1, -L, .03)*k]; m.add(tube(pts, np.array([(.014, .012), (.026, .012), (.032, .011), (.036, .006)])*k, lambda t, a: gold if t > .9 else plum, sway_chain(b, f'SwayScarf{i}', [pts[0], pts[2], pts[3]], 'UpperChest'), k=10, steps=10, cuts=(.9,)))
    # curls: fat corkscrew locks
    m.add(b.scalp(hair, line=.50, back=-.66, off=.05)); rg = np.random.default_rng(11)
    def curl(root, out, L, r, turns, mt, tip=.25):
        root = np.asarray(root, float); d = unit(out); side = unit(np.cross(d, (0, 1, .01))); up = np.cross(side, d); pts = []; n = int(10*turns)+4; ph = rg.uniform(0, 6.28)
        ax = unit(d*.45+v3(0, -1, 0)); s2 = unit(np.cross(ax, d)); u2 = np.cross(s2, ax)
        for q in np.linspace(0, 1, n): a = ph+q*turns*2*np.pi; rr = r*(.25+.75*np.sin(min(1, q*2.2)*np.pi/2))*(1-.35*q); pts.append(root+d*r*1.2*np.sin(min(1, q*2)*np.pi/2)+ax*L*q+(s2*np.cos(a)+u2*np.sin(a))*rr)
        R = np.r_[np.linspace(.6, 1, 3), np.ones(n-6), np.linspace(.95, tip, 3)]*r*.62; return tube(pts, R, mt, 'Head', k=6, steps=int(n*1.1))
    cnt = 0
    for i in range(150):
        y = 1-2*(i+.5)/150; a = i*2.399963; rr = np.sqrt(1-y*y); d = v3(rr*np.sin(a), y, rr*np.cos(a))
        if y < -.35 or (d[2] > .25 and y < .42): continue
        p = b.skull(d, .03); m.add(curl(p, d+v3(0, .15, 0), (.24+.16*(d[2] < .1)+.1*rg.random())*H*(1.5 if y < .15 else 1), .062*H*rg.uniform(.85, 1.25), rg.uniform(1.1, 1.7), hair if rg.random() < .6 else hair2)); cnt += 1
    for x, L in ((-.27, .36), (-.15, .25), (-.03, .22), (.10, .26), (.22, .32), (.31, .42), (-.34, .46)): m.add(curl(b.hp(x, .84-.4*x*x, .37-.55*x*x), v3(x, .25, 1), L*H, .058*H, 1.3, hair))
    # round goggles on the forehead
    for s in (1, -1): ax = (.32*s, .42, 1); q = b.hp(.155*s, .825, .475); m.add(lathe(b, q, [(-.03*k, .030*k), (.012*k, .036*k), (.018*k, .036*k), (.020*k, .029*k)], gold, 'Head', axis=ax), lathe(b, q, [(.0, .029*k), (.016*k, .029*k), (.021*k, .018*k)], glass, 'Head', axis=ax))
    m.add(tube([b.hp(x, y, z) for x, y, z in ((.30, .80, .40), (.50, .80, .12), (.50, .78, -.25), (.25, .76, -.62), (0, .75, -.66), (-.25, .76, -.62), (-.50, .78, -.25), (-.50, .80, .12), (-.30, .80, .40))], [(.011*k, .005*k)]*9, blk, 'Head', k=8, steps=40, up=(0, 1, 0)))
    m.add(b.both(lathe(b, b.hp(.40, .27, -.03), [(-.02*k, .003*k), (-.01*k, .010*k), (.004*k, .007*k), (.014*k, .002*k)], glass, 'Head', axis=(0, 1, 0), k=6)))
    face = dict(w=.220, h=.172, iris='#ff7a3c', dark='#7a1f28', light='#ffd58a', browc='#3a2230', shade='#a0603f', brow=12, browy=.92, tilt=.10, fem=1, blush='#ff6a5a', ex=.172, ey=.41, mouth=.95, over='<circle cx="640" cy="700" r="6" fill="#4a2030"/>')
    return b, m, face

def ovi():
    b, m, f = ivo(dict(skin='#f0dcd8', ink='#eceaf4', ink2='#d3cfe2', yel='#8a5cff', wht='#2a2438', tee='#3a3350', hair='#eeecf6', bleach='#8a5cff', rub='#4a3a78', gry='#a79fc4', strap='#5a4a90')); sw = lambda n: n.replace('Left', '§').replace('Right', 'Left').replace('§', 'Right'); P = []
    for p in m.parts:
        q = p.mirrored(sw)
        if p.surface == 'face': q.uv = np.where(p.uv[:, :1] > .002, np.c_[1-p.uv[:, 0], p.uv[:, 1]], p.uv)
        P.append(q)
    m.parts = P; import enemies
    m.add(enemies.mask(b, Mat('#2b2142'), .33, .74, off=.030, wrap=66, eye=Mat('#f4f0ff', 0, 0, .2), eyes=((-.165, .45, 14), (.165, .45, -14)), esize=(.24, .085)))
    m.add(enemies.crack(b, [b.hp(.20, .73, .375), b.hp(.16, .63, .405), b.hp(.22, .56, .385), b.hp(.19, .50, .40)], 'Head', .004)); f.update(iris='#8a5cff', iris2='#8a5cff', dark='#3b2080', light='#d8c8ff', browc='#c9c4dc', shade='#b895a8', lash='#3a3050'); return b, m, f

def thole():
    b = Build(1.84, shoulder=1.06, girth=1.0, leg=.98, waist=1.04, neck=1.0, head=.96); m = Model(); k = b.k; H = b.headh; c = b.hp(0, .5, -.04)
    skin = Mat('#e6c3ad'); g1 = Mat('#5b5e6b'); g2 = Mat('#474a56'); sh = Mat('#f4f2ee'); tie = Mat('#8a5cff'); blk = Mat('#1e1e26'); hair = Mat('#b9bcc6', HAIR); hair2 = Mat('#9a9eab', HAIR); sil = Mat('#dfe0ea', 1.); lin = Mat('#6d4fc4')
    m.add(b.head_part(skin, 1.04, cheek=1.5, nose=1.25, lips=.7, chin=1.3, brow=1.4, fine=True), b.neck_part(skin), b.ears(skin)); m.add(b.torso(1.0, 1.462, sh, .006), b.torso(.845, 1.05, g2, .010)); m.add(b.trouser(-.10, .99, g2, lambda t: .012+.012*smooth(t, .3, .9)), b.shoe(blk, blk, 1.02, .9), b.trouser(.93, 1.03, blk, .008, steps=4))
    m.add(b.torso(1.03, 1.36, lambda y, a: g1, .012)); m.add(torus(v3(0, 1.472, -.010)*k, .064*k, .012*k, sh, weights='UpperChest', squash=1.9, axis=(0, 1, .12)))
    m.add(tube([v3(0, 1.455, .070)*k, v3(0, 1.43, .100)*k, v3(0, 1.34, .140)*k, v3(0, 1.20, .135)*k], [(.014*k, .009), (.017*k, .010), (.026*k, .006), (.030*k, .005)], tie, b.torso_w, k=8, steps=12))
    gap = lambda y: 4+26*smooth(y, 1.16, 1.44); m.add(b.jacket(.99, 1.462, lambda y, a: g2 if (a < gap(y)+15 or a > 345-gap(y)) and y > 1.15 else g1, .024, gap, .012, inner=g2, k=48)); m.add(b.skirt(1.02, .86, .045, g1, .024, (6, 354), 40, .010, chains=6, segs=1, name='SwayCoatJ', inner=g2))
    for y in (1.13, 1.07): m.add(lathe(b, v3(.015, y, b.torso_at(y)[1]+.030)*k, [(0, .008*k), (.006*k, .008*k), (.008*k, .004*k)], sil, b.torso_w, k=10))
    m.add(lathe(b, v3(.10, 1.36, .135)*k, [(0, .016*k), (.005*k, .016*k), (.007*k, .01*k)], sil, 'UpperChest', axis=(.3, 0, 1)), box(v3(.05, .016, .01)*k, sh, .2, 'UpperChest').xf(rot((0, 1, 0), 30), v3(.105, 1.31, .135)*k))
    m.add(b.sleeve(-.07, .93, lambda t, a: g2 if .84 < t < .86 else blk, lambda t: .022+.008*smooth(t, .5, .9), cuts=(.84, .86)), b.sleeve(.9, 1.0, sh, .014, steps=4), b.hand_parts(sh, sh))
    # overcoat worn on the shoulders
    G = []; ys = np.linspace(0, 1, 14); an = np.radians(np.linspace(52, 308, 44))
    m.add(b.skirt(1.452, .42, .17, lambda y, d: g2 if y < .46 else blk, .050, (48, 312), 46, .014, 16, chains=9, name='SwayCape', parent='UpperChest', inner=lin, cuts=(.46,), segs=4)); m.add(b.jacket(1.40, 1.475, blk, lambda y: .052-.02*smooth(y, 1.44, 1.475), 50, .014, inner=lin))
    pass
    m.add(b.scalp(hair2, line=.58, back=-.55, off=.03)); R = []
    for i, x in enumerate(np.linspace(-.28, .28, 9)): j = (i*37 % 5)/5; R.append(((x, .80-1.1*x*x, .31-.6*x*x), (x*1.2+.05*j, 1.07+.07*j-.8*x*x, .10+.08*j), (x*1.2, .92-.5*x*x, -.46), .18, .06))
    for i, x in enumerate(np.linspace(-.33, .33, 8)): R.append(((x, .95-1.2*x*x, -.05), (x*1.2, .92-x*x, -.45), (x*1.0, .28, -.50), .19, .06))
    for s in (1, -1): R += [((.34*s, .72, .16), (.43*s, .68, -.08), (.40*s, .36, -.36), .17, .05), ((.345*s, .60, .17), (.42*s, .5, .0), (.385*s, .26, -.2), .14, .04), ((.35*s, .55, .17), (.375*s, .42, .14), (.34*s, .25, .17), .09, .03)]
    m.add(locks(b, R, [hair, hair2], H, c, root=.35)); B = []
    for s in (1, -1): B += [((.01*s, .262, .392), (.07*s, .268, .412), (.155*s, .205, .365), .060, .035)]
    for x in (-.05, 0, .05): B.append(((x, .115, .375), (x*.9, .05, .385), (x*.3, -.05, .345), .085, .04))
    m.add(locks(b, B, hair2, H, b.hp(0, .3, 0), root=.8, blend=.3))
    wr = '#b98a78'; face = dict(w=.170, h=.088, iris='#8f8ab8', dark='#3a3458', light='#d5cff0', browc='#8d909c', shade=wr, brow=17, browy=1.25, tilt=.06, irisw=.9, ey=.44, under=f'<g stroke="{wr}" stroke-width="5" fill="none" stroke-linecap="round"><path d="M392 720 Q380 760 392 800 M632 720 Q644 760 632 800 M270 590 Q320 606 372 594 M754 590 Q704 606 652 594 M440 330 Q512 318 584 330 M456 296 Q512 286 568 296"/></g>')
    return b, m, face
def hair_sway(b, m, sectors=9):
    """Gives rigid hair its own spring bones: locks are grouped by where their tips hang, roots stay fixed to the head."""
    H = b.headh; o = b.head_origin(); G = {}
    for p in m.parts:
        if p.W != 'Head' or p.strand is None or p.mats[0].metal != HAIR: continue
        P, k = p.strand; r, t = (P[0]-o)/H, (P[-1]-o)/H
        if r[1] < .45 and r[2] > .12: continue          # beards and moustaches follow the jaw
        az = np.degrees(np.arctan2(t[0], t[2]+.04)) % 360; G.setdefault(('T', int(az//90)) if t[1] > .80 else ('S', int(az/360*sectors)), []).append(p)
    for (kind, i), ps in sorted(G.items()):
        at = lambda q: np.mean([p.strand[0][int(round(q*(len(p.strand[0])-1)))] for p in ps], axis=0); n = f'SwayHair{kind}{i}'
        b.add_bone(n+'_0', at(.30), 'Head'); b.add_bone(n+'_1', at(.68), n+'_0')
        for p in ps:
            P, k = p.strand; u = np.r_[np.repeat(np.linspace(0, 1, len(P)), k), 0, 1]; w = smooth(u, .18, .62); x = smooth(u, .52, .92)
            p.W = [{a: c for a, c in (('Head', 1-e), (n+'_0', e*(1-f)), (n+'_1', e*f)) if c > 1e-3} for e, f in zip(w, x)]
def _swaying(fn, sectors):
    def make(): b, m, f = fn(); hair_sway(b, m, sectors); return b, m, f
    return make
CAST = {k: _swaying(f, n) for k, f, n in (('ivo', ivo, 9), ('maren', maren, 9), ('bram', bram, 8), ('samira', samira, 12), ('ovi', ovi, 9), ('thole', thole, 8))}
WEAPON = {'ivo': 'sword', 'maren': 'lance', 'bram': 'axe', 'samira': 'magic', 'ovi': 'sword', 'thole': 'magic'}
PALETTE = {  # accent, body, steel, wrap
    'ivo': ('#ffd400', '#2b2c38', '#c9cedb', '#16161d'), 'maren': ('#12c8c0', '#33505c', '#dfe8ec', '#f0ead8'), 'bram': ('#5fbf3a', '#6d4a2f', '#c3c8c4', '#d8c79c'),
    'samira': ('#ff4f5e', '#7a3b2a', '#ffb46a', '#3b2740'), 'ovi': ('#8a5cff', '#e9e7f2', '#d9d2ff', '#4a3a78'), 'thole': ('#8a5cff', '#4a4c58', '#dfe0ea', '#f4f2ee')}
D = dict
# Poses used only for art: (pose, expression, camera yaw, height, distance, fov, roll, x shift, sun)
ELIN = {
  'portrait': (D(h=(0, -.02, 0), hr=(10, 0, 3), s=(4, 4, 2), hd=(-6, -2, 8), r=(.10, -.42, .85, .50), rw=(.5, .8, .1), l=(-.06, -.48, .85, .52), lw=(-.5, .8, .1), lf=(.07, .02, 0, 4, 0), rf=(-.07, -.02, 0, -2, 0), g=(.5, .5)), 'neutral', -14, .96, 1.75, 24, -2, .0, -30),
  'splash': (D(h=(0, .02, .05), hr=(18, 6, 0), s=(-10, -8, 4), hd=(-8, -12, 8), r=(-.55, -.22, .85, .96), rw=(0, .9, .3), l=(.72, -.45, -.35, .9), lw=(.3, .2, .9), lf=(.08, .16, .0, 8, 20), rf=(-.07, -.20, .04, -10, 56), g=(.05, .1)), 'smile', 24, .72, 1.75, 42, -7, .05, -45)}
ART = {'ivo': {
  'portrait': (D(h=(0, -.03, 0), hr=(-24, -2, 3), s=(-6, 2, -4), hd=(-6, 3, -7), r=(-.50, -.25, .62, .58), rw=(-.35, .78, -.58), l=(.35, -.70, .55, .60), lw=(-.6, .6, .5), lf=(.13, .10, 0, 14, 0), rf=(-.13, -.14, 0, -34, 0), g=(1, .5)), 'smile', -14, 1.43, 2.35, 24, 3, .02, -30),
  'splash': (D(h=(0, -.26, .22), hr=(20, 16, 0), s=(38, 16, -4), hd=(-4, 10, -8), r=(.55, -.28, .80, .96), rw=(.86, -.22, .46), l=(.55, .1, -.9, .88), lw=(0, .9, .3), lf=(.10, .55, 0, 2, 0), rf=(-.12, -.42, 0, -36, 46), g=(1, .2)), 'angry', -30, 1.02, 2.15, 42, -10, .12, -45)},
 'maren': {
  'portrait': (D(h=(0, -.03, 0), hr=(22, -2, -4), s=(2, 0, 5), hd=(10, -3, 6), r=(-.62, -.20, .45, .56), rw=(-.10, .98, .10), l=(.62, -.62, .12, .50), lw=(-.5, .0, .8), lf=(.13, .02, 0, 30, 0), rf=(-.13, .05, 0, -6, 0), g=(1, .9)), 'smile', 14, 1.44, 2.35, 24, -3, .0, 30),
  'splash': (D(h=(0, -.22, .30), hr=(-34, 14, 0), s=(28, 14, 4), hd=(-6, 2, 4), r=(-.10, .05, 1, .92), rw=(.24, .10, .97), l=(.8, .0, -.6, .9), lw=(0, .9, .3), lf=(.08, .62, 0, 2, 0), rf=(-.12, -.42, 0, -56, 44), g=(1, .1)), 'shout', 34, 1.08, 2.2, 42, 9, -.05, 50)},
 'bram': {
  'portrait': (D(h=(0, -.02, 0), hr=(-16, 0, 0), s=(-2, 2, 0), hd=(-4, 4, 3), r=(-.44, -.30, .58, .46), rw=(-.35, .76, -.55), l=(.40, -.55, .70, .50), lw=(-.9, .3, .3), lf=(.17, .05, 0, 20, 0), rf=(-.17, -.04, 0, -24, 0), g=(1, .5)), 'smile', -12, 1.55, 2.7, 24, 0, .0, -30),
  'splash': (D(h=(0, -.10, .10), hr=(-36, 4, 0), s=(-20, 2, 0), hd=(-10, 6, 0), r=(-.35, .72, .30, .80), rw=(-.35, .50, -.80), lo=(1, -.27), lf=(.16, .44, 0, 6, 0), rf=(-.18, -.34, 0, -46, 30), g=(1, 1)), 'shout', -6, 1.35, 2.7, 42, 6, .0, -40)},
 'samira': {
  'portrait': (D(h=(0, -.02, 0), hr=(20, -1, 4), s=(2, 0, -5), hd=(8, 2, -8), r=(-.30, -.20, .90, .46), rw=(-.95, .25, .1), l=(.18, .28, .75, .52), lw=(-.3, .9, .2), lf=(.10, .05, 0, 26, 0), rf=(-.10, .0, 0, -6, 0), g=(.1, .55)), 'smile', 12, 1.28, 2.15, 24, 2, .0, 30),
  'splash': (D(h=(0, -.06, .06), hr=(-14, 4, 0), s=(4, 6, 0), hd=(2, 0, -6), r=(-.12, .04, 1, .93), rw=(.55, .83, .0), l=(.85, .30, -.25, .92), lw=(.1, .5, .8), lf=(.09, .34, 0, 6, 0), rf=(-.11, -.26, 0, -40, 40), g=(0, .05)), 'shout', -26, 1.02, 2.1, 42, -7, .05, -45)},
 'ovi': {
  'portrait': (D(h=(0, -.02, 0), hr=(20, -2, -2), s=(4, 0, 3), hd=(8, 6, 5), r=(-.62, -.25, .55, .56), rw=(-.30, .93, .20), l=(.28, -.95, .06, .96), lf=(.12, .04, 0, 22, 0), rf=(-.12, .02, 0, -8, 0), g=(1, .3)), 'neutral', 12, 1.43, 2.35, 24, -3, .0, 30),
  'splash': (D(h=(0, -.24, .2), hr=(-20, 14, 0), s=(-16, 10, 0), hd=(-8, 8, 6), r=(-.85, .25, .30, .95), rw=(-.80, .45, .35), l=(.15, -.15, .95, .55), lw=(0, .9, .3), lf=(.10, .50, 0, 2, 0), rf=(-.12, -.40, 0, -46, 44), g=(1, .1)), 'angry', 24, 1.05, 2.15, 42, 8, -.1, 45)},
 'thole': {
  'portrait': (D(h=(0, -.01, 0), hr=(-16, -2, 0), s=(-2, -2, 0), hd=(-6, 2, 0), r=(.10, -.48, .86, .46), rw=(.5, .8, .2), l=(.06, -.66, .62, .48), lw=(-.9, .2, .3), lf=(.11, .04, 0, 16, 0), rf=(-.11, -.03, 0, -20, 0), g=(.5, .5)), 'neutral', -12, 1.50, 2.4, 24, 0, .0, -30),
  'splash': (D(h=(0, -.02, 0), hr=(10, -4, 0), s=(0, -6, 0), hd=(6, 8, 0), r=(-.60, .10, .80, .92), rw=(-.95, .25, .05), l=(.28, -.9, -.2, .9), lf=(.11, .10, 0, 16, 0), rf=(-.11, -.06, 0, -20, 0), g=(0, .6)), 'angry', 20, 1.20, 2.3, 42, 6, -.1, 40)}}
ART['elin'] = ELIN; PALETTE_ART = {'elin': '#8a5cff'}
