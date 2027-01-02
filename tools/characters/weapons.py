"""Weapon models. Local space: blade along +Y, cutting edge towards +Z, origin at the grip."""
from geo import *
import numpy as np
def prof(outline, thick, mat, edge=None):
    """Blade from (y, back z, edge z) stations with a bevelled cutting edge."""
    R = []
    for y, zb, ze in outline:
        w = ze-zb; t = thick*min(1, w/.03+.1); R.append([(t*.55, y, zb), (t, y, zb+w*.25), (t*.9, y, zb+w*.62), (0, y, ze), (-t*.9, y, zb+w*.62), (-t, y, zb+w*.25), (-t*.55, y, zb)])
    return solid(R, (lambda i, j: edge if j in (2, 3) else mat) if edge else mat, None)
def rod(y0, y1, r, mat, k=10, r1=None): return tube([(0, y0, 0), (0, (y0+y1)/2, 0), (0, y1, 0)], [r, r, r1 or r], mat, None, k=k, steps=4)
def sword(c='#ffd400', body='#2b2c38', steel='#c9cedb', wrap='#16161d'):
    m = Model(); st, bd, cc, wr = Mat(steel, 1.), Mat(body), Mat(c, 0, .35), Mat(wrap)
    m.add(prof([(.10, -.020, .030), (.14, -.022, .034), (.50, -.022, .032), (.78, -.020, .032), (.88, -.016, .026), (.985, .004, .008)], .007, bd, st))
    m.add(rod(-.12, .085, .0155, wr)); 
    for i in range(7): m.add(torus((0, -.105+i*.027, 0), .0155, .0045, Mat('#3b3c4c') if i % 2 else cc, k=12, j=6))
    m.add(box((.050, .030, .088), bd, .25).xf(t=(0, .095, .004)), box((.054, .012, .092), cc, .2).xf(t=(0, .108, .004)), box((.034, .034, .04), bd, .25).xf(t=(0, -.135, 0)))
    P = [(.012, .11, -.020), (.016, .28, -.030), (-.016, .42, -.018), (.014, .58, -.028), (0, .74, -.018)]; m.add(tube(P, [.0045]*5, cc, None, k=8, steps=26))
    for y in (.20, .36, .52): m.add(box((.022, .018, .060), wr, .2).xf(t=(0, y, -.002)))
    m.tip = (0, .985, 0); return m
def lance(c='#12c8c0', body='#33505c', steel='#dfe8ec', wrap='#f0ead8'):
    m = Model(); st, bd, cc, wr = Mat(steel, 1.), Mat(body), Mat(c, 0, .35), Mat(wrap)
    m.add(rod(-.78, 1.02, .0145, bd, 10)); m.add(rod(-.10, .10, .0185, wr), rod(.40, .60, .0185, wr), rod(-.84, -.76, .021, cc, 10, .012), rod(.98, 1.08, .026, cc, 10))
    m.add(prof([(1.04, -.022, .022), (1.10, -.045, .045), (1.20, -.030, .030), (1.42, -.002, .002)], .010, st))
    for s in (1, -1): m.add(lock([(0, 1.13, .035*s), (0, 1.10, .085*s), (0, 1.03, .10*s), (0, .97, .088*s)], .030, .008, st, (1, 0, 0), None, 8))
    m.add(torus((0, 1.00, 0), .030, .008, wr, k=14, j=6)); m.add(tube([(0, .98, .03), (.03, .7, .05), (.01, .3, .035), (.0, .05, .03)], [.004]*4, wr, None, k=6, steps=16)); m.tip = (0, 1.42, 0); return m
def axe(c='#5fbf3a', body='#6d4a2f', steel='#c3c8c4', wrap='#d8c79c'):
    m = Model(); st, bd, cc, wr = Mat(steel, 1.), Mat(body), Mat(c, 0, .2), Mat(wrap); dk = Mat('#3a4038')
    m.add(tube([(0, -.42, .012), (0, -.2, -.006), (0, .2, 0), (0, .66, 0)], [(.017, .023), (.0155, .020), (.0155, .020), (.017, .022)], bd, None, k=10, steps=14)); m.add(rod(-.06, .07, .023, wr), rod(-.34, -.22, .023, wr), box((.04, .035, .05), dk, .25).xf(t=(0, -.43, .012)))
    R = []     # head, lofted along +Z
    for z, y0, y1, t in ((-.085, .50, .60, .026), (-.02, .49, .61, .032), (.05, .485, .615, .028), (.12, .44, .66, .018), (.20, .37, .72, .008), (.235, .36, .735, .0012)): R.append([(t, y0, z), (t, y1, z), (t*.5, y1+.004, z), (-t*.5, y1+.004, z), (-t, y1, z), (-t, y0, z), (-t*.5, y0-.004, z), (t*.5, y0-.004, z)])
    m.add(solid(R, lambda i, j: st if i >= 3 else (cc if i == 2 else dk), None)); m.add(box((.05, .11, .05), dk, .2).xf(t=(0, .55, -.10)), rod(.60, .70, .024, dk, 8)); m.tip = (0, .55, .235); return m
def gauntlet(c='#5fbf3a', body='#4a5148', steel='#b9bfb8', wrap='#2c2f2b', side=1):
    """Worn on the fist. Origin in the palm, +Y to the thumb, +Z to the knuckles."""
    m = Model(); st, bd, cc = Mat(steel, 1.), Mat(body), Mat(c, 0, .5); x = side
    m.add(box((.078, .125, .070), bd, .22).xf(t=(-.022*x, 0, .012)), box((.06, .118, .052), st, .25).xf(t=(-.008*x, 0, .060)))
    for i in range(4): m.add(box((.050, .024, .034), st, .28).xf(t=(-.004*x, -.045+.030*i, .092)))
    m.add(tube([(-.02*x, -.005, -.02), (-.03*x, -.005, -.10), (-.036*x, -.005, -.25)], [(.066, .060), (.060, .056), (.074, .068)], bd, None, k=14, steps=8)); m.add(torus((-.036*x, -.005, -.245), .070, .010, st, (0, 0, 1), k=18, j=6), torus((-.028*x, -.005, -.08), .058, .010, st, (0, 0, 1), k=18, j=6))
    m.add(box((.022, .050, .10), cc, .25).xf(t=(-.092*x, -.005, -.16)), box((.03, .075, .13), st, .25).xf(t=(-.083*x, -.005, -.16))); m.tip = (0, 0, .11); return m
def magic(c='#ff4f5e', body='#7a3b2a', steel='#ffb46a', wrap='#3b2740'):
    """Floating glass shards around the open hand."""
    m = Model(); g1, g2 = Mat(c, 1., .45), Mat(steel, 1., .55)
    def shard(L, w, mat): return solid([[(w*r*np.cos(a), y*L, w*.55*r*np.sin(a)) for a in np.arange(5)*2*np.pi/5] for y, r in ((-.5, .02), (-.18, 1.), (.1, .85), (.5, .02))], mat, None)
    rg = np.random.default_rng(3)
    for i in range(7):
        a = i*2*np.pi/7; r = .17+.02*(i % 2); m.add(shard(.17+.06*(i % 3), .024, g1 if i % 2 else g2).xf(rot((0, 0, 1), rg.uniform(-25, 25))@rot((1, 0, 0), rg.uniform(-20, 20)), (r*np.sin(a), .05*(i % 2)-.02, r*np.cos(a)+.03)))
    m.add(shard(.15, .034, g2).xf(t=(0, 0, .03))); m.tip = (0, 0, .1); return m
def sidearm(c='#ffd400', body='#2a2b36', steel='#aab0c0', wrap='#15151c'):
    """Grapple caster pistol for the left hand: aims along the knuckles (+Z), +Y up."""
    m = Model(); st, bd, cc = Mat(steel, 1.), Mat(body), Mat(c, 0, .4)
    m.add(box((.030, .110, .042), Mat(wrap), .25).xf(rot((1, 0, 0), 12), (0, -.01, 0)), box((.036, .050, .20), bd, .2).xf(t=(0, .065, .07)), box((.040, .018, .15), st, .2).xf(t=(0, .092, .06)), box((.016, .010, .12), cc, .2).xf(t=(0, .104, .06)))
    m.add(tube([(0, .062, .16), (0, .062, .21), (0, .062, .235)], [.013, .013, .017], st, None, k=10, up=(0, 1, 0), steps=4))
    for a in (90, 210, 330): d = rot((0, 0, 1), a)@v3(1, 0, 0); m.add(lock([v3(0, .062, .225)+d*.004, v3(0, .062, .27)+d*.012, v3(0, .062, .27)+d*.034, v3(0, .062, .235)+d*.036], .012, .006, cc, d, None, 6))
    m.tip = (0, .062, .27); return m
ALL = dict(sword=sword, lance=lance, axe=axe, gauntlet=gauntlet, magic=magic, sidearm=sidearm)
