"""Small mesh toolkit: lofts, shells, bevelled boxes, hair locks. numpy only.

Space: metres, Y up, model faces +Z, character's left is +X.
"""
import numpy as np

def v3(*a): return np.array(a, float)
def unit(v):
    v = np.asarray(v, float); n = np.linalg.norm(v, axis=-1, keepdims=True)
    return v / np.maximum(n, 1e-9)
def smooth(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t*t*(3-2*t)
def hexc(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16)/255 for i in (0, 2, 4)])
def mixc(a, b, t): return tuple(np.asarray(a)*(1-t)+np.asarray(b)*t)
def rot(axis, deg):
    a = unit(axis); t = np.radians(deg); K = np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]])
    return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K

def interp(ts, xs, ys):
    """Monotone cubic (pchip-like) interpolation of columns."""
    xs = np.asarray(xs, float); ys = np.asarray(ys, float); ts = np.asarray(ts, float)
    one = ys.ndim == 1
    if one: ys = ys[:, None]
    if len(xs) == 1: out = np.repeat(ys, len(ts), 0); return out[:, 0] if one else out
    h = np.diff(xs)[:, None]; d = np.diff(ys, axis=0)/np.maximum(h, 1e-9)
    m = np.zeros_like(ys); m[0] = d[0]; m[-1] = d[-1]
    if len(xs) > 2:
        w1 = 2*h[1:]+h[:-1]; w2 = h[1:]+2*h[:-1]; ok = d[:-1]*d[1:] > 0
        with np.errstate(all='ignore'):
            hm = (w1+w2)/(w1/d[:-1]+w2/d[1:])
        m[1:-1] = np.where(ok, hm, 0)
    i = np.clip(np.searchsorted(xs, ts, side='right')-1, 0, len(xs)-2)
    t = ((ts-xs[i])/h[i, 0])[:, None]; t = np.clip(t, 0, 1)
    H = h[i]
    out = (2*t**3-3*t**2+1)*ys[i]+(t**3-2*t**2+t)*H*m[i]+(-2*t**3+3*t**2)*ys[i+1]+(t**3-t**2)*H*m[i+1]
    return out[:, 0] if one else out

class Mat:
    """Surface look baked into vertices. metal: sharp highlight, emit: glow, line: outline width."""
    def __init__(s, c, metal=0., emit=0., line=1.):
        s.c = tuple(hexc(c)) if isinstance(c, str) else tuple(c); s.metal = metal; s.emit = emit; s.line = line
    def key(s): return (*s.c, s.metal, s.emit, s.line)

class Part:
    def __init__(s, V, F, mats, weights=None, N=None, uv=None, surface='body', shade=None):
        s.V = np.asarray(V, float); s.F = np.asarray(F, int)
        s.mats = [mats]*len(s.F) if isinstance(mats, Mat) else list(mats)
        s.N = N; s.uv = uv; s.surface = surface
        s.W = weights            # callable(V)->list[dict] | str bone | list[dict]
        s.strand = None          # (centre line, ring size) of a lock or tube, for hair_sway
        s.shade = shade          # per-vertex colour multiplier (n,) or (n,3)
    def normals(s):
        if s.N is not None: return s.N
        a, b, c = (s.V[s.F[:, i]] for i in range(3))
        fn = np.cross(b-a, c-a); n = np.zeros_like(s.V)
        for i in range(3): np.add.at(n, s.F[:, i], fn)
        # weld by position so seams shade smoothly
        key = np.round(s.V, 5); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel()
        acc = np.zeros((inv.max()+1, 3)); np.add.at(acc, inv, n); return unit(acc[inv])
    def xf(s, R=None, t=None, scale=None):
        n = s.normals() if s.N is not None else None
        if scale is not None:
            s.V = s.V*np.asarray(scale)
            if np.prod(np.broadcast_to(scale, 3)) < 0: s.F = s.F[:, ::-1]
        if R is not None:
            s.V = s.V@R.T
            if n is not None: s.N = n@R.T
        if t is not None: s.V = s.V+np.asarray(t)
        return s
    def mirrored(s, swap):
        """Mirror across X; swap(bone)->bone maps names."""
        p = Part(s.V*[-1, 1, 1], s.F[:, ::-1], s.mats, None, None if s.N is None else s.N*[-1, 1, 1], s.uv, s.surface, s.shade)
        if s.strand: p.strand = (s.strand[0]*[-1, 1, 1], s.strand[1])
        W = s.W
        if isinstance(W, str): p.W = swap(W)
        elif callable(W): p.W = lambda V: [{swap(k): x for k, x in d.items()} for d in W(V*[-1, 1, 1])]
        elif W is not None: p.W = [{swap(k): x for k, x in d.items()} for d in W]
        return p

def grid_faces(m, k, closed, flip=False):
    F = []; q = []
    kk = k if closed else k-1
    for i in range(m-1):
        for j in range(kk):
            a = i*k+j; b = i*k+(j+1) % k; c = a+k; d = b+k
            F += [(a, b, d), (a, d, c)]; q += [(i, j)]*2
    F = np.array(F, int).reshape(-1, 3)
    return (F[:, ::-1] if flip else F), q

def volume_sign(V, F):
    a, b, c = (V[F[:, i]] for i in range(3)); return np.einsum('ij,ij->i', a-V.mean(0), np.cross(b-V.mean(0), c-V.mean(0))).sum()

def solid(rings, mat, weights=None, cap=True, shade=None, **kw):
    """Closed rings (m,k,3) to a capped tube. mat: Mat or f(i,j)->Mat on quads."""
    R = np.asarray(rings, float); m, k, _ = R.shape
    V = R.reshape(-1, 3); F, q = grid_faces(m, k, True)
    mats = [mat(i, j) for i, j in q] if callable(mat) else [mat]*len(F)
    if cap:
        V = np.vstack([V, R[0].mean(0), R[-1].mean(0)]); a, b = m*k, m*k+1
        caps = [(a, (j+1) % k, j) for j in range(k)]+[(b, (m-1)*k+j, (m-1)*k+(j+1) % k) for j in range(k)]
        mats += [(mat(0, j) if callable(mat) else mat) for j in range(k)]+[(mat(m-2, j) if callable(mat) else mat) for j in range(k)]
        F = np.vstack([F, caps])
    if volume_sign(V, F) < 0: F = F[:, ::-1]
    if shade is not None and cap: shade = np.concatenate([np.asarray(shade).reshape(m*k), [1, 1]])
    return Part(V, F, mats, weights, shade=shade, **kw)

def shell(grid, thick, mat, weights=None, inner=None, closed=False, out=None, **kw):
    """Cloth: an (m,k,3) grid given thickness. out: a point the outside faces away from."""
    G = np.asarray(grid, float); m, k, _ = G.shape
    V = G.reshape(-1, 3); F, q = grid_faces(m, k, closed)
    p = Part(V, F, Mat('#ffffff')); n = p.normals()
    ref = V.mean(0) if out is None else np.asarray(out)
    if np.einsum('ij,ij->i', n, V-ref).sum() < 0: F = F[:, ::-1]; n = -n
    Vi = V-n*(np.asarray(thick).reshape(-1, 1) if np.ndim(thick) else thick); N0 = len(V)
    mo = [mat(i, j) for i, j in q] if callable(mat) else [mat]*len(F)
    mi = [inner]*len(F) if inner is not None else mo
    edges = {}
    for f in F:
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])): edges[(a, b)] = 1
    rim = [(a, b) for (a, b) in edges if (b, a) not in edges]
    Fr = []
    for a, b in rim: Fr += [(b, a, a+N0), (b, a+N0, b+N0)]
    em = mo[0]; fl = {}
    for f, mm in zip(F, mo):
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])): fl[(a, b)] = mm
    mr = [fl[e] for e in rim for _ in (0, 1)]
    return Part(np.vstack([V, Vi]), np.vstack([F, F[:, ::-1]+N0]+([np.array(Fr)] if Fr else [])), mo+mi+mr, weights, **kw)

def ring(c, right, front, r, n=2.0, k=20, a0=0., a1=None):
    """Super-ellipse ring. r = scalar | (side, front) | (left, front, right, back). Angle 0 = front, 90 = left(+right vec)."""
    r = np.atleast_1d(np.asarray(r, float))
    if len(r) == 1: r = np.repeat(r, 4)
    elif len(r) == 2: r = r[[0, 1, 0, 1]]
    a = np.linspace(a0, a1, k) if a1 is not None else np.arange(k)*2*np.pi/k
    s, co = np.sin(a), np.cos(a)
    rs = np.where(s >= 0, r[0], r[2]); rf = np.where(co >= 0, r[1], r[3])
    x = np.sign(s)*np.abs(s)**(2/n)*rs; z = np.sign(co)*np.abs(co)**(2/n)*rf
    return np.asarray(c)+x[:, None]*right+z[:, None]*front

def frames(P, up):
    P = np.asarray(P, float); T = unit(np.gradient(P, axis=0)); up = np.asarray(up, float)
    U = np.broadcast_to(up, P.shape); S = unit(np.cross(U, T)); F = unit(np.cross(T, S)); return T, S, F

def tube(path, radii, mat, weights=None, k=12, up=(0, 0, 1), n=2.0, steps=None, cuts=(), ts=None, **kw):
    """Loft along a path. path (p,3), radii per path point. cuts: extra t (0..1) where a colour edge falls.
    mat may be f(t, angle_deg)->Mat"""
    path = np.asarray(path, float); radii = np.asarray(radii, float)
    if radii.ndim == 1: radii = radii[:, None]
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; d /= d[-1]
    if ts is not None: d = np.asarray(ts, float)
    t = np.linspace(0, 1, steps or max(6, len(path)*3)); t = np.unique(np.round(np.r_[t, d, cuts], 5))
    P = interp(t, d, path); R = interp(t, d, radii)
    T, S, Fr = frames(P, up)
    rings = [ring(P[i], S[i], Fr[i], R[i], n, k) for i in range(len(t))]
    mm = (lambda i, j: mat((t[i]+t[i+1])/2, (j+.5)*360/k)) if callable(mat) else mat
    p = solid(rings, mm, weights, **kw); p.strand = (P, k); return p

def box(size, mat, bevel=.15, weights=None, taper=1., k=None):
    """Chamfered box centred on origin. taper scales the +Y end."""
    sx, sy, sz = np.asarray(size, float)/2; b = bevel*min(sx, sy, sz)*2
    def rr(y, x, z, c):
        return [(x-c, y, z), (x, y, z-c), (x, y, -z+c), (x-c, y, -z), (-x+c, y, -z), (-x, y, -z+c), (-x, y, z-c), (-x+c, y, z)]
    b = min(b, sx*.49, sy*.49, sz*.49); t = taper
    R = [rr(-sy, sx-b, sz-b, b*.5), rr(-sy+b, sx, sz, b), rr(sy-b, sx*t, sz*t, b*t), rr(sy, sx*t-b*t, sz*t-b*t, b*.5*t)]
    return solid(R, mat, weights)

def ball(c, r, mat, weights=None, k=14, m=9, cuts=None):
    r = np.broadcast_to(r, 3); a = np.linspace(.02, np.pi-.02, m)
    R = [[(c[0]+r[0]*np.sin(t)*np.sin(p), c[1]+r[1]*np.cos(t), c[2]+r[2]*np.sin(t)*np.cos(p)) for p in np.arange(k)*2*np.pi/k] for t in a]
    return solid(R, mat, weights)

def torus(c, R, r, mat, axis=(0, 1, 0), weights=None, k=20, j=8, squash=1.):
    ax = unit(axis); a = unit(np.cross(ax, (0.3, .1, 1))); b = np.cross(ax, a); V = []; F = []
    for i in range(k):
        th = 2*np.pi*i/k; d = a*np.cos(th)+b*np.sin(th)
        for q in range(j):
            ph = 2*np.pi*q/j; V.append(np.asarray(c)+d*(R+r*np.cos(ph))+ax*r*squash*np.sin(ph))
    for i in range(k):
        for q in range(j):
            A = i*j+q; B = i*j+(q+1) % j; C = ((i+1) % k)*j+q; D = ((i+1) % k)*j+(q+1) % j
            F += [(A, C, D), (A, D, B)]
    p = Part(V, F, mat, weights)
    n = p.normals(); cen = p.V-np.asarray(c); cen = cen-np.outer(cen@ax, ax); 
    if np.einsum('ij,ij->i', n, p.V-(np.asarray(c)+unit(cen)*R)).sum() < 0: p.F = p.F[:, ::-1]
    return p

def bezier(pts, n):
    pts = np.asarray(pts, float); t = np.linspace(0, 1, n)[:, None]
    while len(pts) > 1 and pts.ndim == 2: 
        pts = np.repeat(pts[None], n, 0) if pts.ndim == 2 else pts
    P = pts
    while P.shape[1] > 1: P = P[:, :-1]*(1-t[:, :, None])+P[:, 1:]*t[:, :, None]
    return P[:, 0]

def lock(path, width, thick, mat, out, weights=None, steps=9, tip=.02, root=.75, peak=.35, center=None, blend=.82, ridge=1., shade=None, raw=False):
    """Hair lock / spike: flattened tapering loft. out: the outward direction or a centre via `center`."""
    P = np.asarray(path, float) if raw else bezier(path, steps); steps = len(P); t = np.linspace(0, 1, steps)
    w = width*np.where(t < peak, root+(1-root)*np.sin(t/peak*np.pi/2), np.maximum(np.cos((t-peak)/(1-peak)*np.pi/2), 0)**.8*(1-tip)+tip)
    h = thick*np.clip(w/width, .08, 1)
    T = unit(np.gradient(P, axis=0))
    U = unit(P-np.asarray(center)) if center is not None else np.broadcast_to(unit(out), P.shape)
    S = unit(np.cross(U, T)); O = unit(np.cross(T, S)); R = []
    prof = [(-1, 0), (-.62, .62*ridge), (0, 1*ridge), (.62, .62*ridge), (1, 0), (.5, -.45), (-.5, -.45)]
    for i in range(steps): R.append([P[i]+S[i]*a*w[i]/2+O[i]*b*h[i] for a, b in prof])
    p = solid(R, mat, weights)
    if center is not None and blend > 0:
        n = p.normals(); p.N = unit(n*(1-blend)+unit(p.V-np.asarray(center))*blend)
    p.strand = (P, 7); return p

def chain(bones, pts, blend):
    """Weights along a joint chain. bones[i] spans pts[i]..pts[i+1]; blend: half-width in metres at each inner joint."""
    pts = np.asarray(pts, float); seg = np.linalg.norm(np.diff(pts, axis=0), axis=1); cum = np.r_[0, np.cumsum(seg)]
    bl = np.broadcast_to(blend, max(len(bones)-1, 1))
    def W(V):
        best = np.full(len(V), 1e9); s = np.zeros(len(V))
        for i in range(len(seg)):
            d = (pts[i+1]-pts[i])/max(seg[i], 1e-9); u = (V-pts[i])@d
            lo = -1e9 if i == 0 else 0; hi = 1e9 if i == len(seg)-1 else seg[i]
            uc = np.clip(u, lo, hi); dist = np.linalg.norm(V-pts[i]-np.outer(uc, d), axis=1)
            m = dist < best-1e-9; best[m] = dist[m]; s[m] = cum[i]+uc[m]
        w = np.zeros((len(V), len(bones))); rem = np.ones(len(V))
        for i in range(len(bones)-1):
            k = smooth(s, cum[i+1]-bl[i], cum[i+1]+bl[i]); w[:, i] = rem*(1-k); rem = rem*k
        w[:, -1] = rem
        return [{b: x for b, x in zip(bones, r) if x > 1e-3} for r in w]
    return W

class Model:
    def __init__(s): s.parts = []
    def add(s, *ps):
        for p in ps:
            if isinstance(p, (list, tuple)): s.add(*p)
            else: s.parts.append(p)
        return ps[0] if len(ps) == 1 else ps
    def bake(s, bone_index=None):
        """-> {surface: dict(pos,nrm,col,uv,uv2,joints,weights,idx)}"""
        out = {}
        for p in s.parts:
            N = p.normals(); nV = len(p.V)
            if bone_index is not None:
                W = p.W(p.V) if callable(p.W) else ([{p.W: 1.}]*nV if isinstance(p.W, str) else p.W)
                J = np.zeros((nV, 4), int); Wt = np.zeros((nV, 4))
                for i, d in enumerate(W):
                    it = sorted(d.items(), key=lambda x: -x[1])[:4]; tot = sum(x for _, x in it)
                    for q, (b, x) in enumerate(it): J[i, q] = bone_index[b]; Wt[i, q] = x/tot
            keys = {}; remap = {}; src = []; mk = []; idx = []
            for f, mat in zip(p.F, p.mats):
                mid = keys.setdefault(mat.key(), len(keys))
                for a in f:
                    r = remap.get((a, mid))
                    if r is None: r = remap[(a, mid)] = len(src); src.append(a); mk.append(mat.key())
                    idx.append(r)
            src = np.array(src); mk = np.array(mk); o = out.setdefault(p.surface, {k: [] for k in ('pos', 'nrm', 'col', 'uv', 'uv2', 'joints', 'weights', 'idx')})
            base = sum(len(x) for x in o['pos'])
            col = mk[:, :3].copy()
            if p.shade is not None:
                sh = np.asarray(p.shade, float); sh = sh[:, None] if sh.ndim == 1 else sh; col = np.clip(col*sh[src], 0, 1)
            o['pos'].append(p.V[src]); o['nrm'].append(N[src]); o['col'].append(np.c_[col, np.clip(mk[:, 5]/2, 0, 1)])
            o['uv'].append(p.uv[src] if p.uv is not None else np.zeros((len(src), 2)))
            o['uv2'].append(mk[:, 3:5])
            if bone_index is not None: o['joints'].append(J[src]); o['weights'].append(Wt[src])
            o['idx'].append(np.array(idx)+base)
        return {k: {a: np.concatenate(b) for a, b in o.items() if b} for k, o in out.items()}
