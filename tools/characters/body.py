"""Humanoid skeleton and reusable body/clothing builders shared by heroes and humanoid enemies."""
import numpy as np
from geo import *

class Build:
    """Proportions in metres for a 1.78 m reference, then scaled by height/1.78."""
    def __init__(s, height=1.78, shoulder=1., hip=1., girth=1., arm=1., leg=1., bust=0., waist=1., head=1., hand=1., chest=1., neck=1., armlen=1.):
        s.h = height; s.k = height/1.78; s.__dict__.update(shoulder=shoulder, hip=hip, girth=girth, arm=arm, leg=leg, bust=bust, waist=waist, head=head, hand=hand, chest=chest, neck=neck, armlen=armlen)
        k = s.k; s.headh = .245*head*(k**.5)
        d = unit(v3(np.cos(np.radians(52)), -np.sin(np.radians(52)), 0)); s.armdir = d
        sh = v3(.168*shoulder, 1.435, -.01); ua = .285*armlen; la = .255*armlen
        el = sh+d*ua; wr = el+d*la; hx = .092*hip
        J = {'Root': ((0, 0, 0), None), 'Hips': ((0, .985, 0), 'Root'), 'Spine': ((0, 1.07, 0), 'Hips'), 'Chest': ((0, 1.19, 0), 'Spine'),
             'UpperChest': ((0, 1.31, -.005), 'Chest'), 'Neck': ((0, 1.465, -.015), 'UpperChest'), 'Head': ((0, 1.55, 0), 'Neck')}
        for S, m in (('Left', 1), ('Right', -1)):
            f = lambda p: (p[0]*m, p[1], p[2])
            J[S+'Shoulder'] = (f((.035, 1.42, 0)), 'UpperChest'); J[S+'UpperArm'] = (f(sh), S+'Shoulder'); J[S+'LowerArm'] = (f(el), S+'UpperArm'); J[S+'Hand'] = (f(wr), S+'LowerArm')
            kn = wr+d*.092*hand; J[S+'Fingers'] = (f(kn), S+'Hand'); J[S+'FingersTip'] = (f(kn+d*.042*hand), S+'Fingers'); J[S+'Thumb'] = (f(wr+d*.03*hand+v3(0, 0, .03)*hand), S+'Hand')
            pc = wr+d*.085*hand+s.palm()*.03*hand
            J['Weapon'+S[0]] = (f(pc), S+'Hand')
            J[S+'UpperLeg'] = (f((hx, .945, 0)), 'Hips'); J[S+'LowerLeg'] = (f((hx*1.02, .515, .012)), S+'UpperLeg'); J[S+'Foot'] = (f((hx*1.05, .085, -.015)), S+'LowerLeg'); J[S+'Toes'] = (f((hx*1.08, .025, .115)), S+'Foot')
        s.J = {b: (np.array(p, float)*k, q) for b, (p, q) in J.items()}
        s.wrist = s.J['LeftHand'][0]; s.elbow = s.J['LeftLowerArm'][0]; s.sh = s.J['LeftUpperArm'][0]
    def palm(s): d = s.armdir; return v3(d[1], -d[0], 0)     # left palm faces the body
    def add_bone(s, name, pos, parent): s.J[name] = (np.asarray(pos, float), parent)
    def skeleton(s):
        names = list(s.J); return [(b, names.index(s.J[b][1]) if s.J[b][1] else -1, s.J[b][0]) for b in names]
    def index(s): return {b: i for i, b in enumerate(s.J)}
    def p(s, b): return s.J[b][0]
    # ---- torso ---------------------------------------------------------
    TORSO = np.array([  # y, half width, front, back, centre z
        (.845, .060, .060, .065, 0), (.875, .135, .085, .095, 0), (.94, .160, .096, .118, -.004), (1.01, .150, .092, .103, 0), (1.10, .124, .086, .082, .002), (1.20, .137, .100, .086, .002),
        (1.30, .160, .116, .100, -.002), (1.38, .166, .106, .106, -.008), (1.43, .140, .080, .092, -.012), (1.462, .088, .060, .070, -.014), (1.49, .060, .054, .056, -.012)])
    def torso_at(s, y):
        """Parameters at reference height y."""
        r = interp([y], s.TORSO[:, 0], s.TORSO[:, 1:])[0].copy(); g = s.girth
        hipw = smooth(y, 1.06, .98); wa = np.exp(-((y-1.10)/.07)**2); ch = smooth(y, 1.14, 1.30)*(1-smooth(y, 1.44, 1.47))
        r[0] *= 1+(s.hip-1)*hipw+(s.waist-1)*wa+(s.shoulder*.5+s.chest*.5-1)*ch
        for i in (1, 2): r[i] *= 1+(s.hip-1)*hipw*.6+(s.waist-1)*wa+(s.chest-1)*ch
        r[0:3] *= g; return r
    def torso_ring(s, y, off=0., k=32, a0=0., a1=None, n=2.25, dz=0.):
        w, f, b, cz = s.torso_at(y); off = np.broadcast_to(off, 4) if np.ndim(off) else np.array([off]*4)
        R = ring((0, y, cz+dz), v3(1, 0, 0), v3(0, 0, 1), (w+off[0], f+off[1], w+off[2], b+off[3]), n, k, a0, a1)
        if s.bust:
            for sx in (-1, 1):
                d = np.exp(-(((R[:, 0]-sx*.066)/.052)**2+((y-1.285)/.052)**2))*(R[:, 2] > 0); R[:, 2] += d*.052*s.bust
        return R*s.k
    def torso_w(s, V):
        y = V[:, 1]/s.k; bones = ['Hips', 'Spine', 'Chest', 'UpperChest', 'Neck']; br = [1.06, 1.18, 1.30, 1.475]; bl = [.05, .05, .05, .02]; out = []
        ks = [smooth(y, b-w, b+w) for b, w in zip(br, bl)]
        for i in range(len(V)):
            rem = 1.; d = {}
            for j, b in enumerate(bones[:-1]): d[b] = rem*(1-ks[j][i]); rem *= ks[j][i]
            d[bones[-1]] = rem; out.append({a: x for a, x in d.items() if x > 1e-3})
        return out
    def torso(s, y0, y1, mat, off=0., k=32, cuts=(), steps=18, n=2.25):
        ys = np.unique(np.r_[np.linspace(y0, y1, steps), cuts]); o = off if callable(off) else (lambda y: off)
        mm = (lambda i, j: mat((ys[i]+ys[i+1])/2, (j+.5)*360/k)) if callable(mat) else mat
        return solid([s.torso_ring(y, o(y), k, n=n) for y in ys], mm, s.torso_w)
    def jacket(s, y0, y1, mat, off, gap, thick=.012, k=40, cuts=(), inner=None, steps=16, n=2.25, weights=None):
        """Open-front torso garment. gap(y)-> half opening in degrees."""
        ys = np.unique(np.r_[np.linspace(y0, y1, steps), cuts]); o = off if callable(off) else (lambda y: off); g = gap if callable(gap) else (lambda y: gap)
        G = [s.torso_ring(y, o(y), k, np.radians(g(y)), np.radians(360-g(y)), n) for y in ys]
        mm = (lambda i, j: mat((ys[i]+ys[i+1])/2, g(ys[i])+(j+.5)*(360-2*g(ys[i]))/(k-1))) if callable(mat) else mat
        return shell(G, thick*s.k, mm, weights or s.torso_w, inner=inner, out=(0, (y0+y1)/2*s.k, 0))
    def skirt(s, y0, y1, flare, mat, off=.02, a=(0, 360), k=40, thick=.01, steps=12, chains=8, name='SwayCoat', cuts=(), inner=None, wave=.0, parent='Hips', segs=2, hem=None):
        """Coat tail / skirt from y0 (top) down to y1 with its own swaying bones."""
        ys = np.unique(np.r_[np.linspace(y1, y0, steps), cuts])[::-1]; a0, a1 = np.radians(a[0]), np.radians(a[1]); full = a[1]-a[0] >= 360; G = []
        top = s.torso_ring(y0, off, k, a0, a1, 2.1) if not full else s.torso_ring(y0, off, k, n=2.1); an = np.linspace(a0, a1, k) if not full else np.arange(k)*2*np.pi/k
        dirs = np.c_[np.sin(an), 0*an, np.cos(an)]
        for y in ys:
            t = (y0-y)/(y0-y1); yy = y if hem is None else y0-(y0-y)*(hem(np.degrees(an)))
            r = top+dirs*((flare*t**.85+wave*t*np.cos(an*9))*s.k)[:, None] if wave else top+dirs*(flare*t**.85)*s.k
            r = r.copy(); r[:, 1] = yy*s.k; G.append(r)
        cs = []
        for c in range(chains):
            th = a0+(a1-a0)*((c+.5)/chains); d = v3(np.sin(th), 0, np.cos(th)); w, f, b, cz = s.torso_at(y0); r0 = np.hypot(np.sin(th)*w, np.cos(th)*(f if np.cos(th) > 0 else b))+off
            prev = parent; pts = []
            for q in range(segs+1):
                t = q/segs; pos = (d*(r0+flare*t**.85)+v3(0, y0-(y0-y1)*t, cz))*s.k; pts.append(pos); nm = f'{name}{c}_{q}'; s.add_bone(nm, pos, prev); prev = nm
            cs.append((th, pts))
        def W(V):
            out = []; th = np.arctan2(V[:, 0], V[:, 2]); ths = np.array([c[0] for c in cs])
            for v, t in zip(V, th):
                dd = np.abs((t-ths+np.pi) % (2*np.pi)-np.pi); i, j = (np.argsort(dd)[:2] if len(ths) > 1 else (0, 0)); wi = dd[j]/(dd[i]+dd[j]+1e-9); wi = wi if dd[i]+dd[j] < 2*np.pi/max(chains, 3)*1.6 else 1.
                d = {}; u = np.clip((y0*s.k-v[1])/((y0-y1)*s.k), 0, 1)
                top_k = smooth(u, 0., .22)
                d[parent] = 1-top_k
                for c, w in ((i, wi), (j, 1-wi)):
                    x = u*segs; q = min(int(x), segs-1); fr = x-q; lo = f'{name}{c}_{q}'; b2 = f'{name}{c}_{q+1}' if q+1 < segs else lo; m = smooth(fr, .55, 1.25) 
                    d[lo] = d.get(lo, 0)+top_k*w*(1-m); d[b2] = d.get(b2, 0)+top_k*w*m
                out.append({a: x for a, x in d.items() if x > 1e-3})
            return out
        mm = (lambda i, j: mat((ys[i]+ys[i+1])/2, np.degrees(an[min(j, k-1)]))) if callable(mat) else mat
        return shell(G, thick*s.k, mm, W, inner=inner, closed=full, out=(0, (y0+y1)/2*s.k, 0))
    def strap(s, y0, slope, width, mat, off=.045, n=48, lo=1.0, hi=1.475, dz=0.):
        """Band lying on the torso in a tilted plane: y = y0 - slope*x."""
        pts = []
        for a in np.arange(n)*2*np.pi/n:
            y = y0
            for _ in range(25):
                r = s.torso_ring(np.clip(y, lo, hi), off*(.55+.45*smooth(y, 1.06, 1.16)), 72)/s.k; d = v3(np.sin(a), 0, np.cos(a)); i = np.argmax((r-[0, y, 0])@d-0*a); y = .5*y+.5*np.clip(y0-slope*r[i][0], lo, hi)
            pts.append((v3(r[i][0], y, r[i][2]+dz), d))
        P = np.array([p for p, _ in pts]); T = unit(np.roll(P, -1, 0)-np.roll(P, 1, 0)); O = unit(P-[0, 1.25, 0]); O = unit(O-T*np.einsum('ij,ij->i', O, T)[:, None]); B = np.cross(T, O); R = []
        for p, o, b in zip(P, O, B): R.append(np.array([p+b*width/2, p+o*.009+b*width*.44, p+o*.009-b*width*.44, p-b*width/2])*s.k)
        R.append(R[0]); return solid(R, mat, s.torso_w, cap=False)
    # ---- limbs ---------------------------------------------------------
    def both(s, *parts):
        sw = lambda b: b.replace('Left', '§').replace('Right', 'Left').replace('§', 'Right') if b.startswith(('Left', 'Right')) else ({'WeaponL': 'WeaponR', 'WeaponR': 'WeaponL'}.get(b, b.replace('SwayL', 'SwayR')))
        return list(parts)+[p.mirrored(sw) for p in parts]
    def arm_w(s): return chain(['LeftUpperArm', 'LeftLowerArm', 'LeftHand'], [s.sh, s.elbow, s.wrist, s.wrist+s.armdir*.1*s.k], [.055*s.k, .02*s.k])
    # t along shoulder->wrist; radii (side, front)
    ARM = np.array([(-.07, .022, .030), (-.045, .040, .047), (.0, .052, .057), (.12, .054, .057), (.25, .048, .052), (.40, .043, .047), (.52, .041, .041), (.60, .043, .044), (.72, .041, .041), (.88, .031, .032), (1., .025, .029)])
    def sleeve(s, t0, t1, mat, off=0., cuts=(), k=16, steps=18, n=2., side=True, weights=None):
        """Left arm/sleeve between t0..t1 (0 shoulder, 1 wrist). off: number or f(t)."""
        ts = np.unique(np.r_[np.linspace(t0, t1, steps), cuts]); L = s.wrist-s.sh; d = s.armdir; fr = v3(0, 0, 1); rt = np.cross(d, fr)*-1; o = off if callable(off) else (lambda t: off); R = []
        for t in ts:
            r = interp([t], s.ARM[:, 0], s.ARM[:, 1:])[0]*s.arm*s.girth+o(t); R.append(ring(s.sh+L*t, rt, fr, r*s.k, n, k))
        mm = (lambda i, j: mat((ts[i]+ts[i+1])/2, (j+.5)*360/k)) if callable(mat) else mat
        p = solid(R, mm, weights or s.arm_w()); return s.both(p) if side else p
    LEG = np.array([(-.10, .050, .055, .060), (-.06, .078, .078, .088), (0., .088, .088, .098), (.10, .086, .088, .094), (.25, .077, .080, .080), (.40, .063, .066, .066), (.50, .054, .060, .054), (.56, .052, .054, .058), (.66, .054, .049, .068), (.78, .046, .042, .055), (.92, .035, .035, .040), (1., .034, .036, .038)])
    def leg_w(s):
        a = [s.p('LeftUpperLeg'), s.p('LeftLowerLeg'), s.p('LeftFoot')]; return chain(['LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot'], a+[a[2]-v3(0, .09*s.k, 0)], [.07*s.k, .025*s.k])
    def trouser(s, t0, t1, mat, off=0., cuts=(), k=18, steps=20, side=True, n=2., weights=None):
        ts = np.unique(np.r_[np.linspace(t0, t1, steps), cuts]); A, K, B = s.p('LeftUpperLeg'), s.p('LeftLowerLeg'), s.p('LeftFoot'); o = off if callable(off) else (lambda t: off); R = []
        for t in ts:
            r = interp([t], s.LEG[:, 0], s.LEG[:, 1:])[0]*s.leg*s.girth+o(t); c = interp([t], [-.1, 0, .5, 1.], [A+(A-K)*.2, A, K, B])[0]
            R.append(ring(c, v3(1, 0, 0), v3(0, 0, 1), np.array([r[0], r[1], r[0], r[2]])*s.k, n, k))
        mm = (lambda i, j: mat((ts[i]+ts[i+1])/2, (j+.5)*360/k)) if callable(mat) else mat
        p = solid(R, mm, weights or s.leg_w()); return s.both(p) if side else p
    def shoe(s, mat, sole, size=1., chunky=1., heel=0., side=True):
        """Boot foot with a separate sole."""
        k = s.k*size; F = s.p('LeftFoot'); x = F[0]; kk = 18; zs = [(-.085, .020, .050), (-.075, .036, .085), (-.04, .042, .125), (.0, .044, .125), (.05, .046, .092), (.10, .051, .070), (.15, .050, .056), (.185, .040, .044), (.205, .020, .026)]
        def W(V):
            t = smooth((V[:, 2]-F[2])/k, .085, .145); return [{'LeftFoot': 1-a, 'LeftToes': a} if a > 0 else {'LeftFoot': 1.} for a in t]
        sol = .022*chunky; z = np.array(zs); q = np.linspace(-.085, .205, 15); I = interp(q, z[:, 0], z[:, 1:]); R = []; S = []
        for zz, (w, h) in zip(q, I):
            w *= 1+.12*(chunky-1); th = np.arange(kk)*2*np.pi/kk; c, sn = np.cos(th), np.sin(th)
            yy = np.where(c > 0, sol+h*np.abs(c)**.8, sol*.9); R.append(np.c_[x+np.sign(sn)*np.abs(sn)**.8*w*k, yy*k, np.full(kk, F[2]+zz*k)])
        up = solid(R, mat, W)
        for zz, (w, h) in zip(q, I):
            w = w*(1+.12*(chunky-1))+.005*chunky; tr = .012*max(0, (zz-.13)/.07); bev = .25
            S.append(np.array([(x-w*k, (sol*.35+tr)*k, 0), (x-w*.86*k, tr*k, 0), (x+w*.86*k, tr*k, 0), (x+w*k, (sol*.35+tr)*k, 0), (x+w*k, sol*1.35*k, 0), (x+w*.9*k, sol*1.6*k, 0), (x-w*.9*k, sol*1.6*k, 0), (x-w*k, sol*1.35*k, 0)])+[0, 0, F[2]+(zz*1.03)*k])
        so = solid(S, sole, W); return s.both(up, so) if side else [up, so]
    def hand_parts(s, mat, glove=None, side=True, size=1., tip=None):
        """Left hand, relaxed curl. glove: Mat for palm, mat for finger skin."""
        k = s.k*s.hand*size; d = s.armdir; p = s.palm(); f = v3(0, 0, 1); W0 = s.wrist; palm = glove or mat; tip = tip or mat
        R = []
        for t, w, h in ((-.012, .022, .020), (.012, .026, .019), (.045, .038, .018), (.08, .041, .017), (.096, .038, .013)): R.append(ring(W0+d*t*k+p*.002*k, f, -p, (w*k, h*k), 2.5, 12))
        out = [solid(R, palm, 'LeftHand')]; kn = s.p('LeftFingers'); K2 = s.p('LeftFingersTip')
        for i, (off, L) in enumerate(((.029, .070), (.010, .078), (-.009, .072), (-.027, .058))):
            b = W0+d*.086*k+f*off*k; c1 = unit(d+p*.28); c2 = unit(d+p*.75); m = b+c1*L*.5*k; e = m+c2*L*.52*k; r = .0105*(1 if i < 3 else .88)*k
            pts = [b-d*.012*k, b, m, m+(e-m)*.5, e]; 
            def WW(V, b=b, m=m): u = (V-b)@d/k; t = smooth(u, .0, .012); q = smooth(u, .030, .046); return [{'LeftHand': 1-a, 'LeftFingers': a*(1-c), 'LeftFingersTip': a*c} for a, c in zip(t, q)]
            out.append(tube(pts, [r, r*1.05, r, r*.95, r*.55], (lambda t, a: palm if t < .42 else tip) if glove else mat, WW, k=8, up=f, steps=9, cuts=(.42,)))
        b = W0+d*.022*k+f*.022*k; m = b+unit(d*.6+f*.75+p*.3)*.038*k; e = m+unit(d*.95+f*.25+p*.25)*.036*k
        out.append(tube([b-f*.01*k, b, m, e], [.012*k, .0145*k, .012*k, .006*k], mat, 'LeftThumb', k=8, up=p, steps=8))
        return s.both(*out) if side else out
    def neck_part(s, mat, r=1.):
        g = s.neck*s.girth**.5*r; R = [ring(v3(0, y, z)*s.k, v3(1, 0, 0), v3(0, 0, 1), np.array([w, f, w, b])*g*s.k, 2, 16) for y, z, w, f, b in ((1.42, -.014, .062, .05, .06), (1.46, -.012, .050, .046, .052), (1.50, -.008, .046, .044, .048), (1.56, 0, .046, .046, .050), (1.60, .0, .044, .036, .048))]
        return solid(R, mat, chain(['UpperChest', 'Neck', 'Head'], [s.p('UpperChest'), s.p('Neck'), s.p('Head'), s.p('Head')+v3(0, .1, 0)], [.02*s.k, .02*s.k]))
    # ---- head ----------------------------------------------------------
    HEAD = np.array([  # y, half width, front, back  (units of head height, chin = 0)
        (0., .038, .268, -.130), (.012, .078, .300, -.100), (.04, .126, .322, -.040), (.08, .176, .332, .030), (.13, .226, .335, .120), (.19, .271, .334, .215), (.25, .301, .331, .290), (.32, .320, .330, .355), (.42, .334, .328, .410),
        (.52, .350, .336, .445), (.62, .366, .350, .462), (.72, .370, .350, .460), (.82, .345, .314, .420), (.90, .285, .250, .345), (.955, .205, .175, .250), (.99, .100, .085, .125), (1., .02, .02, .03)])
    def face_at(s, deg, y, off=0.):
        """Point on the face (head units) at an angle from straight ahead, pushed out by `off`; roots beards on the skin."""
        w, f, _ = interp([y], s.HEAD[:, 0], s.HEAD[:, 1:])[0]; a = np.radians(deg); z = np.sign(np.cos(a))*abs(np.cos(a))**.86*(f if abs(deg) <= 90 else .30); return np.sin(a)*(w+off), y, z+np.cos(a)*off
    def head_part(s, mat, jaw=1., nose=1., chin=1., fine=False):
        """Face with UVs. UV covers x -0.5..0.5, y -0.05..0.95 of head height. Smooth planes with a small pointed nose; eyes, nose shadow
        and mouth are painted. jaw widens the lower face, chin makes it squarer, nose scales the tip."""
        H = s.headh; o = s.head_origin(); T = s.HEAD; R = []; G = lambda u, c, w: np.exp(-((u-c)/w)**2)
        ys = np.unique(np.round(np.r_[np.linspace(0, 1, 40), np.linspace(0, .40, 48 if fine else 24)], 4)); k = 72 if fine else 56; a = np.arange(k)*2*np.pi/k; a = a-.34*np.sin(a)     # more columns in front
        for y in ys:
            w, f, b = interp([y], T[:, 0], T[:, 1:])[0]; w *= 1+(jaw-1)*(1-smooth(y, .22, .42)); w *= 1+(chin-1)*(1-smooth(y, .02, .14))
            sn, c = np.sin(a), np.cos(a); zf = np.sign(c)*np.abs(c)**.86*f; zb = -np.abs(c)*b; r = np.c_[sn*w, np.full(k, y), np.where(c >= 0, zf, zb if b > 0 else np.abs(c)*-b)]; x = np.abs(r[:, 0]); d = 0*x
            if y < .5:
                ridge = interp([y], [.17, .196, .212, .226, .30, .38, .46], [0, .006, .046, .066, .034, .004, 0])[0]*nose; d = d+ridge*np.maximum(0, 1-x/interp([y], [.19, .222, .30, .46], [.034, .034, .040, .060])[0])**1.1
                d = d-.016*G(x, .165, .09)*G(y, .41, .055)+G(x, 0, .05)*(.007*G(y, .140, .010)+.006*G(y, .108, .010)-.006*G(y, .085, .012))*(y < .2)
            r[:, 2] += d*(c > 0); R.append(r)
        p = solid(np.array(R), mat, 'Head'); uv = np.c_[p.V[:, 0]+.5, .95-p.V[:, 1]]
        z = p.V[:, 2]; side = np.where(p.V[:, 0] > 0, .999, .001); uv[z < .02, 0] = side[z < .02]; uv[z < -.12, 1] = .001; p.uv = uv; p.surface = 'face'     # sides and back use the sheet's empty edge
        # shaded as one smooth form, so light makes a single clean shape across the cheek
        cen = v3(0, .5, -.05); n = p.normals(); sph = unit((p.V-cen)*[1.25, .55, 1]); m = smooth(p.V[:, 2], -.05, .15)[:, None]*(1-.55*smooth(-n[:, 1:2], .5, .9)); p.N = unit(n*(1-m)+sph*m)
        p.xf(scale=H, t=o); return p
    def head_origin(s): return s.p('Head')+v3(0, -.012*s.k, .012*s.k)
    def hp(s, x, y, z): return s.head_origin()+np.array([x, y, z], float)*s.headh
    def ears(s, mat):
        H = s.headh; c = s.hp(.338, .36, -.05); R = []
        for a, r in ((0, .3), (.3, .9), (.6, 1.), (1, .55)): R.append([c+np.array([a*.07, np.cos(t)*.088*r+.02*a, np.sin(t)*.05*r-.055*a])*H for t in np.arange(10)*2*np.pi/10])
        return s.both(solid(R, mat, 'Head'))
    def skull(s, d, off=0.):
        """Point on the scalp ellipsoid in direction d (+Y up), pushed out by off (head units)."""
        d = unit(d); rad = np.array([.392, .47, .385 if d[2] > 0 else .485]); t = 1/np.linalg.norm(d/rad); return s.hp(*(np.array([0, .55, -.0])+d*(t+off)))
    def scalp(s, mat, line=.28, back=-.62, off=.035, k=40, temple=-.1, sharp=3.):
        """Hair cap down to a hairline: front height `line`, back height `back` (direction y)."""
        R = []
        for q in np.linspace(0, 1, 12):
            r = []
            for a in np.arange(k)*2*np.pi/k:
                f = (np.cos(a)+1)/2; lo = back+(temple-back)*smooth(f, .30, .52)+(line-temple)*smooth(f, .60, .85); e = np.pi/2-(np.pi/2-np.arcsin(lo))*q; r.append(s.skull((np.cos(e)*np.sin(a), np.sin(e), np.cos(e)*np.cos(a)), off*(1-.5*max(0, q-.85)/.15)))
            R.append(r)
        p = shell(R, .01*s.k, mat, 'Head', closed=True, out=s.hp(0, .5, 0)); return p
    def hair_field(s, mat, n, length, width, thick, seed=1, whorl=(0, .9, -.45), y_min=-.45, front_cut=.35, lift=.10, droop=.5, jitter=.25, tipout=.12, weights='Head', outw=1., hang=1., skip=None):
        """Scatter overlapping locks over the back and sides of the scalp, flowing out from a whorl."""
        rg = np.random.default_rng(seed); wh = unit(whorl); parts = []; cen = s.hp(0, .5, -.04); H = s.headh
        L = length if callable(length) else (lambda d: length); WW = width if callable(width) else (lambda d: width)
        pts = []
        for i in range(n*3):
            y = 1-2*(i+.5)/(n*3); a = i*2.399963; r = np.sqrt(1-y*y); d = v3(r*np.sin(a), y, r*np.cos(a))
            if y < y_min or (d[2] > front_cut and y < .55) : continue
            pts.append(d)
        pts.sort(key=lambda d: d@wh)       # outermost first so upper layers cover
        for d in pts:
            d = unit(d+rg.normal(0, .06, 3)); flow = unit(d-wh*(d@wh)*1.0 if abs(d@wh) < .98 else unit(rg.normal(0, 1, 3))); flow = unit(flow*(1-droop)+v3(0, -1, 0)*droop+rg.normal(0, jitter, 3)); flow = flow-d*(flow@d); flow = unit(flow)
            l = L(d)*rg.uniform(.8, 1.2); p0 = s.skull(d, -.01); up = lift*rg.uniform(.6, 1.3)
            p1 = s.skull(unit(d+flow*l*.45), up); d2 = unit(d+flow*l*.9); p2 = s.skull(d2, up*.8); p3 = s.skull(d2, up*.5)+(flow*l*.45*outw+d2*tipout*rg.uniform(.3, 1.5)+v3(0, -1, 0)*.12*l*hang)*H
            if skip and skip(*((p3-s.hp(0, 0, 0))/H)): continue
            parts.append(lock([p0, p1, p2, p3], WW(d)*H*rg.uniform(.8, 1.15), thick*H, mat(d) if callable(mat) else mat, None, weights, center=cen, steps=8))
        return parts
