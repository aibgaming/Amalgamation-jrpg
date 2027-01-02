"""Draws the face texture sheets as SVG: 12 tiles, 4x3. The shader takes the part above the nostrils (eyes, brows) from one tile
and the part below (mouth) from another, so blinking, looking and talking combine with any expression.
Coordinates match the head UVs (x+.5, .95-y in head units). The face itself stays clean: fine lash lines, a nose-tip shadow, a thin mouth."""
import json, subprocess, os, tempfile
S = 1024; COLS, ROWS = 4, 3; PX = 768
#        0          1        2       3         4        5        6       7         8         9        10       11
EYES = ['neutral', 'angry', 'hurt', 'closed', 'smile', 'shout', 'half', 'look_l', 'look_r', 'smirk', 'wide', 'sad']
MOUTH = ['neutral', 'angry', 'hurt', 'closed', 'smile', 'shout', 'neutral', 'ah', 'oh', 'smirk', 'ee', 'sad']
X = lambda x: (x+.5)*S
Y = lambda y: (.95-y)*S
def P(*pts): return ' '.join(f'{X(x):.1f} {Y(y):.1f}' for x, y in pts)

def grad(i, stops, r=None): return f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1">'+''.join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)+'</linearGradient>'

def eye(f, e, side):
    """One eye, drawn with the outer corner towards +x; the caller mirrors it. side: +1 or -1, for glances.
    An almond with a fine tapered lash line; the lids cut into a large iris at top and bottom."""
    w, h = f['w']*S, f['h']*S; iris, dark, light = f['iris'], f['dark'], f['light']; lash = f.get('lash', '#1c1620'); skin = f['shade']; fem = f.get('fem', 0); sl = f.get('slant', .16); o = ''; cid = f'e{EYES.index(e)}{"a" if side > 0 else "b"}'
    up = {'angry': .80, 'hurt': .62, 'closed': 0, 'smile': .82, 'shout': 1.06, 'half': .42, 'smirk': .76, 'wide': 1.16, 'sad': .84}.get(e, 1.)*f.get('lid', 1.); lo = {'angry': .88, 'hurt': .80, 'smile': .74, 'smirk': .84, 'wide': 1.05}.get(e, 1.)
    bot = h*.46*lo; top = bot-(bot+h*.52)*up; xi, xo = -w*.50, w*.50; yi = h*.20; yo = -h*sl+(bot*.35+h*sl)*(1-min(up, 1))
    # brow: a thin stroke, widest near the nose, sitting close to the eye
    bw = f.get('brow', 9); by = -h*.52-f.get('gap', .040)*S; ang = {'angry': .17, 'hurt': -.15, 'smile': -.02, 'shout': .13, 'smirk': .06 if side > 0 else -.07, 'wide': -.05, 'sad': -.15}.get(e, f.get('browtilt', .04))*w; dy = {'angry': h*.20, 'hurt': h*.05, 'closed': h*.10, 'shout': h*.02, 'smirk': -h*.14 if side < 0 else h*.10, 'wide': -h*.18}.get(e, 0)
    a, b, c = (xi-w*.02, by+dy+ang), (w*.16, by+dy-h*.10-ang*.35), (xo*1.20, by+dy+h*.10-ang*.55)
    o += f'<path d="M{a[0]:.1f} {a[1]-bw*.5:.1f} Q{b[0]-w*.16:.1f} {b[1]-bw*.45:.1f} {b[0]:.1f} {b[1]-bw*.40:.1f} T{c[0]:.1f} {c[1]:.1f} Q{b[0]+w*.14:.1f} {b[1]+bw*.50:.1f} {b[0]-w*.04:.1f} {b[1]+bw*.62:.1f} T{a[0]+3:.1f} {a[1]+bw*.5:.1f}Z" fill="{f["browc"]}"/>'
    wing = .09+.05*fem; th = h*(.115+.035*fem)*f.get('lashw', 1.)
    if e == 'closed':
        o += f'<path d="M{xi:.1f} {h*.24:.1f} Q{-w*.08:.1f} {h*.50:.1f} {xo:.1f} {h*.14:.1f} L{xo+w*wing:.1f} {h*.04:.1f} Q{w*.18:.1f} {h*.60:.1f} {-w*.10:.1f} {h*.52:.1f} Q{xi*.7:.1f} {h*.44:.1f} {xi:.1f} {h*.24:.1f}Z" fill="{lash}"/>'
        if fem: o += f'<path d="M{w*.34:.1f} {h*.33:.1f} l{w*.13:.1f} {h*.10:.1f} l{-w*.04:.1f} {-h*.17:.1f}Z" fill="{lash}"/>'
        return o+f'<path d="M{xi*.6:.1f} {h*.06:.1f} Q0 {h*.16:.1f} {xo*.7:.1f} {-h*.04:.1f}" fill="none" stroke="{skin}" stroke-width="3" stroke-linecap="round"/>'
    px = -w*.10; lid = f'M{xi:.1f} {yi:.1f} C{xi*.86:.1f} {yi+(top-yi)*.62:.1f} {px-w*.20:.1f} {top:.1f} {px:.1f} {top:.1f} C{w*.18:.1f} {top:.1f} {w*.38:.1f} {top+(yo-top)*.46:.1f} {xo:.1f} {yo:.1f}'
    shape = lid+f' C{w*.46:.1f} {bot*.62:.1f} {w*.26:.1f} {bot:.1f} {w*.04:.1f} {bot:.1f} C{-w*.22:.1f} {bot:.1f} {-w*.38:.1f} {bot*.86:.1f} {xi:.1f} {yi:.1f}Z'
    o += f'<clipPath id="{cid}"><path d="{shape}"/></clipPath>'+grad('g'+cid, ((0, dark, 1), (.42, iris, 1), (1, light, 1)))+f'<path d="{shape}" fill="{f.get("white", "#f7f4f4")}"/><g clip-path="url(#{cid})">'
    ih = h*.60; ir = ih*f.get('irisw', .84); gaze = {'look_l': w*.15, 'look_r': -w*.15}.get(e, 0)*side; ix, iy = -w*.015+gaze, -h*.085
    if e in ('shout', 'wide', 'hurt'): ir *= .88; ih *= .88
    o += f'<ellipse cx="{ix:.1f}" cy="{iy:.1f}" rx="{ir:.1f}" ry="{ih:.1f}" fill="{dark}"/><ellipse cx="{ix:.1f}" cy="{iy:.1f}" rx="{ir*.88:.1f}" ry="{ih*.90:.1f}" fill="url(#g{cid})"/><ellipse cx="{ix:.1f}" cy="{iy-ih*.02:.1f}" rx="{ir*.34:.1f}" ry="{ih*.40:.1f}" fill="{dark}"/><ellipse cx="{ix:.1f}" cy="{iy-ih*.02:.1f}" rx="{ir*.24:.1f}" ry="{ih*.30:.1f}" fill="#0e0a12"/>'
    o += f'<path d="M{ix-ir*.60:.1f} {iy+ih*.38:.1f} Q{ix:.1f} {iy+ih*1.02:.1f} {ix+ir*.60:.1f} {iy+ih*.38:.1f} Q{ix:.1f} {iy+ih*.70:.1f} {ix-ir*.60:.1f} {iy+ih*.38:.1f}Z" fill="{light}" opacity=".75"/>'
    o += f'<path d="{lid} L{xo:.1f} {yo+h*.10:.1f} C{w*.36:.1f} {top+(yo-top)*.46+h*.20:.1f} {w*.18:.1f} {top+h*.24:.1f} {px:.1f} {top+h*.24:.1f} C{px-w*.18:.1f} {top+h*.22:.1f} {xi*.84:.1f} {yi+(top-yi)*.5+h*.14:.1f} {xi:.1f} {yi:.1f}Z" fill="#4a3a66" opacity=".38"/></g>'     # the lid's shadow
    o += f'<ellipse cx="{ix-ir*.40:.1f}" cy="{iy-ih*.34:.1f}" rx="{ir*.22:.1f}" ry="{ih*.20:.1f}" fill="#fff" clip-path="url(#{cid})"/><ellipse cx="{ix+ir*.40:.1f}" cy="{iy+ih*.40:.1f}" rx="{ir*.10:.1f}" ry="{ih*.09:.1f}" fill="#fff" opacity=".9" clip-path="url(#{cid})"/>'
    # upper lash line: hair thin at the nose, fullest past the middle, a short point at the outer corner
    o += f'<path d="M{xi-w*.015:.1f} {yi+h*.03:.1f} C{xi*.88:.1f} {yi+(top-yi)*.66-th*.10:.1f} {px-w*.20:.1f} {top-th*.55:.1f} {px:.1f} {top-th*.62:.1f} C{w*.20:.1f} {top-th*.80:.1f} {w*.42:.1f} {top+(yo-top)*.40-th*.95:.1f} {xo+w*wing:.1f} {yo-h*(.05+.05*fem):.1f} L{xo:.1f} {yo+h*.10:.1f} C{w*.38:.1f} {top+(yo-top)*.50+th*.35:.1f} {w*.18:.1f} {top+th*.38:.1f} {px:.1f} {top+th*.34:.1f} C{px-w*.19:.1f} {top+th*.26:.1f} {xi*.86:.1f} {yi+(top-yi)*.60+th*.10:.1f} {xi-w*.015:.1f} {yi+h*.03:.1f}Z" fill="{lash}"/>'
    if fem:
        for q, l in ((.30, .8), (.42, 1.)): x0 = w*q; y0 = top+(yo-top)*((q+.1)/.6)**1.6-th*.5; o += f'<path d="M{x0-w*.05:.1f} {y0-h*.01:.1f} L{x0+w*.10*l:.1f} {y0-h*.15*l:.1f} L{x0+w*.04:.1f} {y0+h*.05:.1f}Z" fill="{lash}"/>'
    o += f'<path d="M{xo*.96:.1f} {yo+h*.14:.1f} C{w*.44:.1f} {bot*.70:.1f} {w*.28:.1f} {bot*1.02:.1f} {w*.02:.1f} {bot*1.03:.1f}" fill="none" stroke="{lash}" stroke-width="{2.4+1.0*fem:.1f}" stroke-linecap="round" opacity=".85"/><path d="M{w*.02:.1f} {bot*1.03:.1f} Q{-w*.24:.1f} {bot*1.03:.1f} {xi*.80:.1f} {bot*.74:.1f}" fill="none" stroke="{f.get("line", skin)}" stroke-width="2" opacity=".55" stroke-linecap="round"/>'
    return o+f'<path d="M{xi*.60:.1f} {top-h*.06-th*.5:.1f} Q{w*.10:.1f} {top-h*.20-th*.6:.1f} {xo*.92:.1f} {yo-h*.24-th*.3:.1f}" fill="none" stroke="{f.get("line", skin)}" stroke-opacity=".6" stroke-width="2.6" stroke-linecap="round"/>'

def mouth(f, e):
    """A thin closed line with a hint of lower lip; small shapes for the open ones."""
    c = f.get('mline', '#6d3038'); sh = f['shade']; tint = f.get('lip'); W = f.get('mouth', 1.)*.060; y = f.get('my', .128); q = lambda p, k, r: f'M{P(p)} Q{P(k, r)}'
    low = f'<path d="M{P((-.024, y-.028))} Q{P((0, y-.022), (.024, y-.028))} Q{P((0, y-.040), (-.024, y-.028))}Z" fill="{sh}" opacity=".55"/>'
    def line(a, m, b, w=4.6): return (f'<path d="M{P(a)} Q{P((a[0]*.4, m+.013), (0, m+.007))} Q{P((b[0]*.4, m+.013), b)} Q{P((0, m-.030), a)}Z" fill="{tint}" opacity=".50"/>' if tint else '')+f'<path d="M{P(a)} Q{P((a[0]*.45, m), (0, m-.002))} T{P(b)}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round"/>'
    if e in ('neutral', 'closed'): return low+line((-W, y+.001), y, (W, y+.001))
    if e == 'smile': return low+line((-W*1.12, y+.012), y-.005, (W*1.12, y+.012))
    if e == 'smirk': return low+line((-W*.9, y-.002), y-.001, (W*1.2, y+.016))
    if e == 'sad': return low+line((-W*.85, y-.007), y+.003, (W*.85, y-.007))
    a, b, w, s, teeth = {'angry': (.011, .016, .80, -.004, 1), 'hurt': (.007, .020, .66, -.004, 0), 'shout': (.018, .052, .92, .002, 1), 'ah': (.007, .028, .72, .003, 1), 'oh': (.009, .022, .40, 0, 0), 'ee': (.007, .014, .86, .005, 1)}[e]; w = W*w; n = e+str(int(W*1e4))
    d = f'M{P((-w, y+s))} C{P((-w*.6, y+a), (-w*.3, y+a), (0, y+a*.9))} C{P((w*.3, y+a), (w*.6, y+a), (w, y+s))} C{P((w*.86, y-b*.7), (w*.50, y-b), (0, y-b))} C{P((-w*.50, y-b), (-w*.86, y-b*.7), (-w, y+s))}Z'
    o = f'<clipPath id="m{n}"><path d="{d}"/></clipPath><path d="{d}" fill="#6a2430"/><g clip-path="url(#m{n})">'
    if teeth: o += f'<path d="M{P((-w, y+a+.01), (w, y+a+.01), (w*.9, y+a-.011), (-w*.9, y+a-.011))}Z" fill="#fbf7f5"/>'
    if b > .025: o += f'<ellipse cx="{X(0)}" cy="{Y(y-b-.004):.1f}" rx="{w*.62*S:.1f}" ry="{b*.55*S:.1f}" fill="#c9606a"/>'
    return o+f'</g><path d="{d}" fill="none" stroke="{c}" stroke-width="3.6" stroke-linejoin="round"/>'+f'<path d="M{P((-.020, y-b-.018))} Q{P((0, y-b-.013), (.020, y-b-.018))} Q{P((0, y-b-.028), (-.020, y-b-.018))}Z" fill="{sh}" opacity=".5"/>'

def planes(f):
    """What every tile shares: a small shadow under the nose tip, a little colour on the cheeks, the fringe's shadow."""
    sh = f['shade']; n = f.get('nose', 1.); ny = f.get('ny', .222); o = ''
    o += f'<path d="M{P((-.016*n, ny-.006), (.004, ny-.003), (.021*n, ny-.004), (.011, ny-.019), (-.004, ny-.021))}Z" fill="{sh}" opacity=".85" stroke="{sh}" stroke-width="3" stroke-linejoin="round"/>'
    o += f'<path d="M{P((.006, ny+.066))} Q{P((.015, ny+.030), (.022*n, ny+.002))} L{P((.008, ny+.004))}Z" fill="{sh}" opacity=".34"/>'
    if f.get('fringe'):      # zigzag shadow under the fringe
        y = f['fringe']; rg = [(.37, .030), (.27, -.030), (.21, .035), (.13, -.022), (.05, .030), (-.03, -.034), (-.10, .026), (-.19, -.026), (-.25, .030), (-.31, -.030), (-.37, .020)]; o += f'<path d="M{P((-.5, .94), (.5, .94), (.5, y+.03))} L{P(*[(x, y+d) for x, d in rg], (-.5, y+.03))}Z" fill="{sh}" opacity=".55"/>'
    return o

def tile(f, i):
    ex, ey = f.get('ex', .168), f.get('ey', .405); e = EYES[i]; o = planes(f)+f.get('under', '')
    if f.get('blush'): o += f'<radialGradient id="bl"><stop offset="0" stop-color="{f["blush"]}" stop-opacity=".34"/><stop offset="1" stop-color="{f["blush"]}" stop-opacity="0"/></radialGradient>'+''.join(f'<ellipse cx="{X(s*.205):.0f}" cy="{Y(.285):.0f}" rx="78" ry="44" fill="url(#bl)"/>' for s in (-1, 1))
    o += f'<g transform="translate({X(ex)} {Y(ey)})">{eye(f, e, 1)}</g><g transform="translate({X(-ex)} {Y(ey)}) scale(-1 1)">{eye({**f, "iris": f.get("iris2", f["iris"]), "light": f.get("light2", f["light"]), "dark": f.get("dark2", f["dark"])}, e, -1)}</g>'
    return o+mouth(f, MOUTH[i])+f.get('over', '')

def sheet(f, px=PX):
    o = ''.join(f'<svg x="{(i%COLS)*px}" y="{(i//COLS)*px}" width="{px}" height="{px}" viewBox="0 0 {S} {S}">{tile(f, i)}</svg>' for i in range(COLS*ROWS))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{COLS*px}" height="{ROWS*px}">{o}</svg>'
def job(f, out, px=PX): return (sheet(f, px), out, COLS*px, ROWS*px)

def rasterise(jobs):
    """jobs: [(svg, out png, w, h)] drawn with headless Chromium, transparent background."""
    d = tempfile.mkdtemp(); L = []
    for i, (svg, out, w, h) in enumerate(jobs):
        p = f'{d}/{i}.html'; open(p, 'w').write(f'<body style="margin:0;background:transparent">{svg}</body>'); L.append([p, os.path.abspath(out), w, h])
    open(d+'/j.json', 'w').write(json.dumps(L))
    js = "const{chromium}=require('playwright');(async()=>{const b=await chromium.launch();for(const[p,o,w,h]of require(process.argv[2])){const g=await b.newPage({viewport:{width:w,height:h}});await g.goto('file://'+p);await g.screenshot({path:o,omitBackground:true});await g.close()}await b.close()})()"
    open(d+'/r.js', 'w').write(js); subprocess.run(['node', d+'/r.js', d+'/j.json'], check=True)
