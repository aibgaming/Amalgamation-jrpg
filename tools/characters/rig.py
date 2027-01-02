"""Pose solver: turns sparse, readable keys into baked bone tracks (two-legged characters).

Channels (all relative to the reference 1.78 m body; x left, y up, z forward; yaw + turns left, pitch + leans forward, roll + leans right)
  h  hips offset (x,y,z)           hr hips (yaw,pitch,roll)        s  torso relative to hips (yaw,pitch,roll)
  hd head, relative to the world   r/l hand: direction from the shoulder in chest space + reach 0..1
  rw/lw weapon (or thumb) direction in chest space                 lo (weight, offset) left hand on the right weapon
  rf/lf foot (x, z, lift, yaw, heel lift)                          g  (right, left) grip 0..1
  fl whole body (flip pitch, spin yaw, tilt roll) about the hips   rp/lp elbow hints
"""
import numpy as np
from geo import unit, interp, v3, smooth
FPS = 30
def ry(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rx(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def rz(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def eul(e): return ry(e[0])@rx(e[1])@rz(e[2])
def frame(a, b):
    a = unit(a); b = np.asarray(b, float); b = b-a*(a@b); n = np.linalg.norm(b)
    if n < 1e-5: b = np.cross(a, (0.31, .2, .9)); n = np.linalg.norm(b)
    b = b/n; return np.column_stack([a, b, np.cross(a, b)])
def axang(ax, ang): 
    a = unit(ax); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3)+np.sin(ang)*K+(1-np.cos(ang))*K@K
def quat(M):
    t = np.trace(M)
    if t > 0: s = np.sqrt(t+1)*2; q = [(M[2, 1]-M[1, 2])/s, (M[0, 2]-M[2, 0])/s, (M[1, 0]-M[0, 1])/s, s/4]
    else:
        i = int(np.argmax(np.diag(M))); j, k = (i+1) % 3, (i+2) % 3; s = np.sqrt(max(1+M[i, i]-M[j, j]-M[k, k], 1e-12))*2; q = [0]*4
        q[i] = s/4; q[3] = (M[k, j]-M[j, k])/s; q[j] = (M[j, i]+M[i, j])/s; q[k] = (M[k, i]+M[i, k])/s
    q = np.array(q); return q/np.linalg.norm(q)

DEFAULT = dict(h=(0, 0, 0), hr=(0, 0, 0), s=(0, 0, 0), hd=(0, 0, 0), r=(-.28, -.95, .06, .96), l=(.28, -.95, .06, .96), rw=(.25, -.1, 1), lw=(-.25, -.1, 1), lo=(0, 0), rf=(-.10, 0, 0, -8, 0), lf=(.10, 0, 0, 8, 0), g=(.25, .25), fl=(0, 0, 0), rp=(-.5, -.5, -.8), lp=(.5, -.5, -.8))
UNIT = {'rw', 'lw', 'rp', 'lp'}

class Clip:
    def __init__(s, length, base, keys, loop=False, hits=(), cancel=None, lunge=0., hold=False, breathe=0., post=None):
        s.length = length; s.base = {**DEFAULT, **base}; s.keys = keys; s.loop = loop; s.hits = [list(h) for h in hits]; s.cancel = cancel; s.lunge = lunge; s.hold = hold; s.breathe = breathe; s.post = post
    def sample(s, n=None):
        n = n or max(2, int(round(s.length*FPS))+1); T = np.linspace(0, s.length, n); out = {}
        for c, d in s.base.items():
            ks = [(t, k[c]) for t, k in s.keys if c in k]
            if not ks: out[c] = np.repeat(np.array(d, float)[None], n, 0); continue
            if ks[0][0] > 1e-6: ks = [(0, d)]+ks
            if s.loop: 
                if ks[-1][0] < s.length-1e-6: ks.append((s.length, ks[0][1]))
            elif not s.hold and ks[-1][0] < s.length-1e-6: ks.append((s.length, d))
            x = np.array([k[0] for k in ks]); y = np.array([k[1] for k in ks], float)
            if c in UNIT: y = unit(y)
            if c in 'rl': y = np.c_[unit(y[:, :3]), y[:, 3]]
            if s.loop and len(ks) > 2:    # wrap for continuous tangents
                x = np.r_[x[-2]-s.length, x, x[1]+s.length]; y = np.vstack([y[-2], y, y[1]])
            v = interp(T, x, y)
            if c in UNIT: v = unit(v)
            if c in 'rl': v[:, :3] = unit(v[:, :3])
            out[c] = v
        if s.breathe:
            w = 2*np.pi*T/s.length; out['s'][:, 1] += s.breathe*np.sin(w)*1.3; out['h'][:, 1] += s.breathe*.004*np.sin(w-.6); out['r'][:, 1] += .012*s.breathe*np.sin(w-.8); out['l'][:, 1] += .012*s.breathe*np.sin(w-.8); out['hd'][:, 1] -= s.breathe*.6*np.sin(w-.4)
        if s.post: s.post(T, out)
        return T, out

class Solver:
    def __init__(s, b):
        s.b = b; J = {n: p for n, (p, q) in b.J.items()}; s.J = J; s.par = {n: q for n, (p, q) in b.J.items()}; s.names = list(b.J)
        s.k = b.k; s.off = {n: J[n]-(J[s.par[n]] if s.par[n] else 0) for n in J}
        s.ua = np.linalg.norm(s.off['LeftLowerArm']); s.la = np.linalg.norm(s.off['LeftHand']); s.ul = np.linalg.norm(s.off['LeftLowerLeg']); s.ll = np.linalg.norm(s.off['LeftFoot'])
        s.coat = sorted({n.rsplit('_', 1)[0] for n in J if n.startswith('SwayCoat')})
    def limb(s, S, H, a, b, pole):
        v = H-S; d = np.linalg.norm(v); d2 = np.clip(d, abs(a-b)+.02, (a+b)*.9985); u = v/max(d, 1e-6); H = S+u*d2
        x = (a*a-b*b+d2*d2)/(2*d2); y = np.sqrt(max(a*a-x*x, 0)); p = pole-u*(pole@u); p = unit(p) if np.linalg.norm(p) > 1e-4 else unit(np.cross(u, (1, 0, 0)))
        return S+u*x+p*y, H, p
    def pose(s, P):
        k = s.k; G = {}; X = {}; G['Root'] = np.eye(3); X['Root'] = np.zeros(3)
        Hr = eul(P['hr']); hp = s.J['Hips']+P['h']*k
        # feet first so the pelvis can drop to keep them planted
        feet = {}
        for S, c in (('Left', 'lf'), ('Right', 'rf')):
            fx, fz, lift, yaw, heel = P[c]; R = ry(yaw); ank = s.J[S+'Foot'].copy(); ball = s.J[S+'Toes'].copy(); rel = ank-np.array([ball[0], 0, ball[2]])
            base = np.array([fx, lift, fz])*k; bo = R@np.array([0, 0, ball[2]-ank[2]]); Rp = R@rx(heel); feet[S] = (base+bo+Rp@rel, Rp, R@rx(heel*.35 if heel > 0 else heel), R)
        for _ in range(3):
            for S in feet:
                hj = hp+Hr@s.off[S+'UpperLeg']; v = feet[S][0]-hj; d = np.linalg.norm(v); m = (s.ul+s.ll)*.995
                if d > m: hz = np.hypot(v[0], v[2]); hp = hp+np.array([0, (v[1]+np.sqrt(max(m*m-hz*hz, .01))), 0])*np.array([0, 1, 0]) if hz < m else hp+v*(1-m/d)
        G['Hips'] = Hr; X['Hips'] = hp
        cum = Hr; prev = 'Hips'
        for n, f in (('Spine', .28), ('Chest', .34), ('UpperChest', .38)):
            cum = cum@eul(P['s']*f); G[n] = cum; X[n] = X[prev]+G[prev]@s.off[n]; prev = n
        C = G['UpperChest']; hd = eul(P['hd']); q0 = C.T@hd; ang = np.arccos(np.clip((np.trace(q0)-1)/2, -1, 1)); ax = np.array([q0[2, 1]-q0[1, 2], q0[0, 2]-q0[2, 0], q0[1, 0]-q0[0, 1]])
        ang = min(ang, 1.25); half = C@axang(ax, ang*.4) if ang > 1e-4 else C; G['Neck'] = half; X['Neck'] = X['UpperChest']+C@s.off['Neck']; G['Head'] = C@axang(ax, ang) if ang > 1e-4 else C; X['Head'] = X['Neck']+half@s.off['Head']
        grip = None
        for S, c, m in (('Right', 'r', -1), ('Left', 'l', 1)):
            d = P[c][:3]; reach = P[c][3]
            lift = max(0, d[1]+.15)*26; fwd = d[2]*9-d[0]*m*-4
            Gs = C@rz(lift*m)@ry(-fwd*m*1.0)
            sh = S+'Shoulder'; X[sh] = X['UpperChest']+C@s.off[sh]; G[sh] = Gs; A = X[sh]+Gs@s.off[S+'UpperArm']; A0 = X[sh]+C@s.off[S+'UpperArm']
            pole = C@P[c+'p']; w = C@P[c+'w']; L = s.ua+s.la; H = A0+C@d*reach*L
            d0 = s.b.armdir*[m, 1, 1]; palm0 = s.b.palm()*[m, 1, 1]; f0 = np.column_stack([d0, [0, 0, 1], np.cross(d0, [0, 0, 1])]); po = s.off['Weapon'+S[0]]
            def hand(E, H, w):
                fo = unit(H-E); ca = np.clip(fo@w, -1, 1); an = np.arccos(ca); o = w-fo*ca
                o = unit(o) if np.linalg.norm(o) > .05 else unit(C@np.array([0, 1, .2])-fo*(fo@(C@np.array([0, 1, .2])))); ph = np.clip(an, np.radians(52), np.radians(125)); t = fo*np.cos(ph)+o*np.sin(ph)
                f = unit(fo-t*(fo@t)); return np.column_stack([f, t, np.cross(f, t)])@f0.T, f
            lw = P['lo'][0] if c == 'l' else 0
            if lw > .01 and grip is not None:
                gp, gw = grip; tgt = gp+gw*P['lo'][1]*k; H2 = H.copy(); ww = unit(w*(1-lw)+gw*lw)
                for _ in range(4):
                    E, He, p = s.limb(A, H2, s.ua, s.la, pole); Rh, _ = hand(E, He, ww); H2 = H*(1-lw)+(tgt-Rh@po)*lw
                w = ww; H = H2
            E, H, p = s.limb(A, H, s.ua, s.la, pole); Rh, f = hand(E, H, w)
            pd = np.array([0, 0, -1.]); Ru = frame(E-A, p)@frame(d0, pd).T; Rl = frame(H-E, p)@frame(d0, pd).T
            # share the wrist twist with the forearm
            fo = unit(H-E); t1 = Rh@np.array([0, 0, 1.]); t0 = Rl@np.array([0, 0, 1.]); t1 = t1-fo*(fo@t1); t0 = t0-fo*(fo@t0); tw = np.arctan2(fo@np.cross(t0, t1), t0@t1); Rl = axang(fo, np.clip(tw, -2.4, 2.4)*.55)@Rl
            G[S+'UpperArm'] = Ru; X[S+'UpperArm'] = A; G[S+'LowerArm'] = Rl; X[S+'LowerArm'] = E; G[S+'Hand'] = Rh; X[S+'Hand'] = H
            wn = 'Weapon'+S[0]; X[wn] = H+Rh@po; e = f-w*(f@w); e = unit(e) if np.linalg.norm(e) > .05 else unit(C[:, 1]); G[wn] = np.column_stack([np.cross(w, e), w, e])
            if c == 'r': grip = (X[wn], w)
            # curl: bends towards the palm about the thumb axis
            gr = P['g'][0 if c == 'r' else 1]; axl = np.cross(d0, palm0); F1 = axang(axl, np.radians(-18+92*gr)); F2 = axang(axl, np.radians(-20+75*gr)); par = S+'Hand'
            G[S+'Fingers'] = Rh@F1; X[S+'Fingers'] = H+Rh@s.off[S+'Fingers']; G[S+'FingersTip'] = Rh@F1@F2; X[S+'FingersTip'] = X[S+'Fingers']+G[S+'Fingers']@s.off[S+'FingersTip']
            G[S+'Thumb'] = Rh@axang(d0*m, np.radians(-45*gr)); X[S+'Thumb'] = H+Rh@s.off[S+'Thumb']
        for S, m in (('Left', 1), ('Right', -1)):
            hj = X['Hips']+Hr@s.off[S+'UpperLeg']; ank, Rf, Rt, Ry = feet[S]; pole = unit(Ry@np.array([.06*m, 0, 1.])*1.+Hr@np.array([.12*m, 0, .5])); kn, ank, p = s.limb(hj, ank, s.ul, s.ll, pole)
            r1 = s.off[S+'LowerLeg']; r2 = s.off[S+'Foot']; f = np.array([0, 0, 1.])
            G[S+'UpperLeg'] = frame(kn-hj, p)@frame(r1, f).T; X[S+'UpperLeg'] = hj; G[S+'LowerLeg'] = frame(ank-kn, p)@frame(r2, f).T; X[S+'LowerLeg'] = kn
            G[S+'Foot'] = Rf; X[S+'Foot'] = ank; G[S+'Toes'] = Rt; X[S+'Toes'] = ank+Rf@s.off[S+'Toes']
        # coat panels are pushed out by the thighs
        for c in s.coat:
            n0 = c+'_0'; o = s.J[n0]-s.J['Hips']; dc = unit(np.array([o[0], 0, o[2]])); tilt = 0
            for S, m in (('Left', 1), ('Right', -1)):
                side = smooth(dc[0]*m, -.35, .35); t = Hr.T@unit(X[S+'LowerLeg']-X[S+'UpperLeg']); hz = np.array([t[0], 0, t[2]]); tilt = max(tilt, np.degrees(np.arctan2(np.linalg.norm(hz), -t[1]))*max(0, unit(hz)@dc)*side)
            tilt = np.clip(tilt, 0, getattr(s.b, 'coat_max', 100)); ax = np.cross([0, 1, 0], dc); ang = np.radians(min(tilt*getattr(s.b, 'coat_push', .9), 90 if not hasattr(s.b, 'coat_push') else 80)); R = Hr@axang(ax, -ang); G[n0] = R; X[n0] = X['Hips']+Hr@s.off[n0]
            if getattr(s.b, 'coat_knee', False): G[c+'_1'] = R; G[c+'_2'] = R@axang(ax, ang*smooth(tilt, 45, 75))      # a long robe drops again past the knees
        fl = P['fl']
        if np.abs(fl).max() > .01:
            M = ry(fl[1])@rx(fl[0])@rz(fl[2]); c0 = X['Hips'].copy()
            for n in G:
                if n != 'Root': G[n] = M@G[n]
        return G, X['Hips']
    def bake(s, clip):
        T, ch = clip.sample(); Q = {}; hips = []; n = len(T)
        for i in range(n):
            G, hp = s.pose({c: v[i] for c, v in ch.items()}); hips.append(hp-s.J['Root'])
            for b in G:
                if b == 'Root': continue
                M = G.get(s.par[b], np.eye(3)).T@G[b]; Q.setdefault(b, []).append(quat(M))
        tr = {}
        for b, q in Q.items():
            q = np.array(q)
            for i in range(1, n):
                if q[i]@q[i-1] < 0: q[i] = -q[i]
            tr[b] = (q, None)
        tr['Hips'] = (tr['Hips'][0], np.array(hips)); return T, tr
