"""The playable cast. Each function returns (Build, Model, face style)."""
from body import *
from geo import *
HAIR = .5      # Mat.metal value the shader treats as hair shine

def ivo():
    b = Build(1.76, shoulder=.98, girth=.95, leg=.97, waist=.96); m = Model(); k = b.k
    skin = Mat('#f3cdb2'); ink = Mat('#1b1b24'); ink2 = Mat('#2a2a37'); yel = Mat('#ffd400'); wht = Mat('#ecebe6'); tee = Mat('#34343f'); hair = Mat('#20202b', HAIR); bleach = Mat('#f2e3b0', HAIR); met = Mat('#b9bcc8', 1.); rub = Mat('#101016'); gry = Mat('#4b4c5b')
    m.add(b.head_part(skin), b.neck_part(skin), b.ears(skin))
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
    m.add(b.strap(1.24, -1.35, .042, Mat('#4a4c60'), .044))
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
    m.add(torus(b.hp(.385, .31, -.05), .012*k, .003*k, Mat('#ffd400', 1.), (1, 0, 0), 'Head', 12, 6))
    face = dict(w=.205, h=.120, iris='#e0a800', dark='#6b3b00', light='#ffe978', browc='#1b1a22', shade='#c98a74', brow=15, browy=1.02, tilt=.14)
    return b, m, face
CAST = {'ivo': ivo}
WEAPON = {'ivo': 'sword', 'maren': 'lance', 'bram': 'axe', 'samira': 'magic', 'ovi': 'sword', 'thole': 'magic'}
PALETTE = {  # accent, body, steel, wrap
    'ivo': ('#ffd400', '#2b2c38', '#c9cedb', '#16161d'), 'maren': ('#12c8c0', '#33505c', '#dfe8ec', '#f0ead8'), 'bram': ('#5fbf3a', '#6d4a2f', '#c3c8c4', '#d8c79c'),
    'samira': ('#ff4f5e', '#7a3b2a', '#ffb46a', '#3b2740'), 'ovi': ('#8a5cff', '#e9e7f2', '#d9d2ff', '#4a3a78'), 'thole': ('#8a5cff', '#4a4c58', '#dfe0ea', '#f4f2ee')}
D = dict
# Poses used only for art: (pose, expression, camera yaw, height, distance, fov, roll, x shift, sun)
ART = {'ivo': {
  'portrait': (D(h=(0, -.03, 0), hr=(-24, -2, 3), s=(-6, 2, -4), hd=(-6, 3, -7), r=(-.50, -.25, .62, .58), rw=(-.35, .78, -.58), l=(.35, -.70, .55, .60), lw=(-.6, .6, .5), lf=(.13, .10, 0, 14, 0), rf=(-.13, -.14, 0, -34, 0), g=(1, .5)), 'smile', -14, 1.43, 2.35, 24, 3, .02, -30),
  'splash': (D(h=(0, -.26, .22), hr=(20, 16, 0), s=(38, 16, -4), hd=(-4, 10, -8), r=(.55, -.28, .80, .96), rw=(.86, -.22, .46), l=(.55, .1, -.9, .88), lw=(0, .9, .3), lf=(.10, .55, 0, 2, 0), rf=(-.12, -.42, 0, -36, 46), g=(1, .2)), 'angry', -30, 1.02, 2.15, 42, -10, .12, -45)}}
