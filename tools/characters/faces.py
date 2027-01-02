"""Draws the face texture sheets as SVG: 12 tiles, 4x3. The shader takes the part above the nostrils (eyes, brows) from one tile
and the part below (mouth) from another, so blinking, looking and talking combine with any expression.
Coordinates match the head UVs (x+.5, .95-y in head units). Nose, cheeks and lips are painted as hard-edged planes."""
import json, subprocess, os, tempfile
S = 1024; COLS, ROWS = 4, 3; PX = 768
#        0          1        2       3         4        5        6       7         8         9        10       11
EYES = ['neutral', 'angry', 'hurt', 'closed', 'smile', 'shout', 'half', 'look_l', 'look_r', 'smirk', 'wide', 'sad']
MOUTH = ['neutral', 'angry', 'hurt', 'closed', 'smile', 'shout', 'neutral', 'ah', 'oh', 'smirk', 'ee', 'sad']
X = lambda x: (x+.5)*S
Y = lambda y: (.95-y)*S
def P(*pts): return ' '.join(f'{X(x):.1f} {Y(y):.1f}' for x, y in pts)

def eye(f, e, side):
    """One eye, drawn with the outer corner towards +x; the caller mirrors it. side: +1 or -1, for glances."""
    w, h = f['w']*S*1.04, f['h']*S*f.get('open', .92); iris, dark, light = f['iris'], f['dark'], f['light']; lash = f.get('lash', '#15121a'); tilt = f.get('tilt', .12)+.05; skin = f['shade']; fem = f.get('fem', 0); o = ''
    up = {'angry': .74, 'hurt': .60, 'closed': 0, 'smile': .78, 'shout': 1.06, 'half': .34, 'smirk': .68, 'wide': 1.16, 'sad': .74}.get(e, f.get('lid', .84)); lo = {'angry': .82, 'hurt': .78, 'smile': .62, 'smirk': .74, 'half': .92, 'wide': 1.08}.get(e, 1.)
    xi, xo = -w*.53, w*.50; yi, yo = h*.20, -h*(.04+tilt)+(1-min(up, 1))*h*.22; top = -h*.60*up+(1-min(up, 1))*h*.16; bot = h*.44*lo; px = -w*.10
    # brow: a tapered blade with a hard arch
    bw = f.get('brow', 13)*1.12; by = -h*f.get('browy', 1.06)*1.02-4; ang = {'angry': .40, 'hurt': -.30, 'closed': -.02, 'smile': -.06, 'shout': .26, 'smirk': .12 if side > 0 else -.16, 'wide': -.14, 'sad': -.34}.get(e, .07); dy = {'angry': h*.20, 'hurt': h*.02, 'closed': h*.07, 'smile': -h*.05, 'shout': -h*.02, 'smirk': -h*.16 if side < 0 else h*.10, 'wide': -h*.24, 'sad': 0}.get(e, 0)
    b0 = (xi-w*.03, by+dy+ang*h*.9); b1 = (w*.20, by+dy-h*.20-ang*h*.22); b2 = (xo*1.24, by+dy+h*.02-ang*h*.5)
    o += f'<path d="M{b0[0]:.1f} {b0[1]-bw*.55:.1f} L{b1[0]:.1f} {b1[1]-bw*.62:.1f} L{b2[0]:.1f} {b2[1]:.1f} L{b1[0]-w*.03:.1f} {b1[1]+bw*.50:.1f} L{b0[0]+5:.1f} {b0[1]+bw*.72:.1f}Z" fill="{f["browc"]}" stroke="{f["browc"]}" stroke-width="2" stroke-linejoin="round"/>'
    # socket plane between brow and lid
    o += f'<path d="M{xi-w*.04:.1f} {yi-h*.12:.1f} L{xi+w*.10:.1f} {by+h*.44:.1f} L{px:.1f} {min(top, -h*.30)-h*.16:.1f} Q{w*.25:.1f} {min(top, -h*.3)-h*.12:.1f} {xo*1.05:.1f} {yo-h*.20:.1f} L{xo:.1f} {yo:.1f} Q{w*.2:.1f} {top:.1f} {px:.1f} {top:.1f} Q{xi*.8:.1f} {top*.6:.1f} {xi:.1f} {yi:.1f}Z" fill="{skin}" opacity=".36"/>'
    wing = .17+.08*fem
    if e == 'closed':
        o += f'<path d="M{xi:.1f} {h*.20:.1f} Q{-w*.05:.1f} {h*.50:.1f} {xo:.1f} {h*.08:.1f} L{xo+w*wing:.1f} {-h*.04:.1f} L{xo+w*.02:.1f} {h*.20:.1f} Q{-w*.02:.1f} {h*.70:.1f} {xi:.1f} {h*.20:.1f}Z" fill="{lash}"/>'
        for q in range(1+2*fem): o += f'<path d="M{xo*(.50+.2*q):.1f} {h*(.38-.10*q):.1f} l{w*.12:.1f} {h*.12:.1f} l{-w*.01:.1f} {-h*.17:.1f}Z" fill="{lash}"/>'
        return o
    lid = f'M{xi:.1f} {yi:.1f} Q{xi*.80:.1f} {top*.72:.1f} {px:.1f} {top:.1f} Q{w*.26:.1f} {top*1.02:.1f} {xo:.1f} {yo:.1f}'; shape = lid+f' Q{w*.44:.1f} {bot*.80:.1f} {w*.20:.1f} {bot:.1f} Q{-w*.22:.1f} {bot*1.14:.1f} {xi:.1f} {yi:.1f}Z'
    cid = f'c{EYES.index(e)}{"a" if side > 0 else "b"}'
    o += f'<clipPath id="{cid}"><path d="{shape}"/></clipPath><path d="{shape}" fill="{f.get("white", "#fbf8f6")}"/><g clip-path="url(#{cid})">'
    ir, ih = h*.465*f.get('irisw', 1.), h*.545; gaze = {'look_l': w*.17, 'look_r': -w*.17}.get(e, 0)*side; ix, iy = -w*.03+gaze, -h*.06
    if e in ('hurt', 'shout', 'wide'): ir *= .84; ih *= .84
    o += f'<ellipse cx="{ix:.1f}" cy="{iy:.1f}" rx="{ir:.1f}" ry="{ih:.1f}" fill="{dark}"/><ellipse cx="{ix:.1f}" cy="{iy+ih*.05:.1f}" rx="{ir*.84:.1f}" ry="{ih*.84:.1f}" fill="{iris}"/>'
    o += f'<path d="M{ix-ir*.84:.1f} {iy+ih*.02:.1f} A{ir*.84:.1f} {ih*.88:.1f} 0 0 1 {ix+ir*.84:.1f} {iy+ih*.02:.1f} L{ix+ir*.30:.1f} {iy+ih*.16:.1f} L{ix-ir*.30:.1f} {iy+ih*.16:.1f}Z" fill="{dark}" opacity=".72"/>'
    o += f'<path d="M{ix-ir*.62:.1f} {iy+ih*.42:.1f} L{ix:.1f} {iy+ih*.30:.1f} L{ix+ir*.62:.1f} {iy+ih*.42:.1f} Q{ix:.1f} {iy+ih*.98:.1f} {ix-ir*.62:.1f} {iy+ih*.42:.1f}Z" fill="{light}"/><ellipse cx="{ix:.1f}" cy="{iy:.1f}" rx="{ir*.30:.1f}" ry="{ih*.36:.1f}" fill="#0d0a12"/>'
    o += f'<path d="{lid} L{xo:.1f} {yo+h*.20:.1f} Q{w*.24:.1f} {top+h*.24:.1f} {px:.1f} {top+h*.23:.1f} Q{xi*.7:.1f} {top*.7+h*.20:.1f} {xi:.1f} {yi+h*.06:.1f}Z" fill="#5a4a7c" opacity=".50"/></g>'
    o += f'<path d="M{ix-ir*.72:.1f} {iy-ih*.30:.1f} L{ix-ir*.30:.1f} {iy-ih*.62:.1f} L{ix-ir*.10:.1f} {iy-ih*.28:.1f} L{ix-ir*.46:.1f} {iy-ih*.08:.1f}Z" fill="#fff" clip-path="url(#{cid})"/><circle cx="{ix+ir*.44:.1f}" cy="{iy+ih*.36:.1f}" r="{ir*.12:.1f}" fill="#fff" clip-path="url(#{cid})"/>'
    # upper lash: a blade that thickens outwards and ends in a point
    th = h*(.16+.05*fem)
    o += f'<path d="M{xi-w*.05:.1f} {yi+h*.07:.1f} Q{xi*.84:.1f} {top*.74-th*.55:.1f} {px:.1f} {top-th*.80:.1f} Q{w*.28:.1f} {top*1.02-th*1.05:.1f} {xo+w*wing:.1f} {yo-h*(.15+.07*fem):.1f} L{xo+w*.035:.1f} {yo+h*.15:.1f} Q{w*.30:.1f} {top*.98+th*.30:.1f} {px:.1f} {top+th*.10:.1f} Q{xi*.74:.1f} {top*.68+th*.1:.1f} {xi-w*.05:.1f} {yi+h*.07:.1f}Z" fill="{lash}"/>'
    if fem: o += f'<path d="M{xo*.80:.1f} {yo-h*.12:.1f} L{xo+w*.25:.1f} {yo-h*.36:.1f} L{xo*1.02:.1f} {yo-h*.02:.1f}Z" fill="{lash}"/>'
    o += f'<path d="M{xo*.98:.1f} {yo+h*.14:.1f} Q{w*.42:.1f} {bot*.84:.1f} {w*.18:.1f} {bot*1.02:.1f} L{-w*.06:.1f} {bot*1.10:.1f} L{w*.20:.1f} {bot*1.14:.1f} Q{w*.46:.1f} {bot*.96:.1f} {xo*.98:.1f} {yo+h*.14:.1f}Z" fill="{lash}"/><path d="M{xi-w*.05:.1f} {yi+h*.07:.1f} L{xi+w*.10:.1f} {yi+h*.13:.1f} L{xi+w*.03:.1f} {yi:.1f}Z" fill="{lash}"/>'
    cy = -h*.18*max(0, up-.3); o += f'<path d="M{xi*.72:.1f} {top-th*.9+cy*.5:.1f} Q{w*.16:.1f} {top-th*1.3+cy:.1f} {xo*.96:.1f} {yo-h*.34:.1f}" fill="none" stroke="{f.get("line", "#3a1620")}" stroke-opacity=".55" stroke-width="{h*.04:.1f}" stroke-linecap="round"/>'
    return o

def mouth(f, e):
    """Upper lip in shadow, lower lip lit, a hard line between them, and a shadow under the lower lip."""
    c = f.get('line', '#3a1620'); sh = f['shade']; up = f.get('lip', sh); op = .95 if f.get('lip') else .55; W = f.get('mouth', 1.)*.076; y = .197
    sub = f'<path d="M{P((-.040, .146), (0, .139), (.040, .146), (.020, .126), (-.020, .126))}Z" fill="{sh}" opacity=".60"/>'
    def lips(pts, drop=.026, rise=.020, bow=.006, lowop=1.):
        """pts: mouth line from left to right."""
        L, M, R = pts[0], pts[len(pts)//2], pts[-1]; q = [(L[0]*.45, M[1]+rise), (-.008, M[1]+rise-.001), (0, M[1]+rise-bow), (.008, M[1]+rise-.001), (R[0]*.45, M[1]+rise)]; d = [(R[0]*.55, M[1]-drop*.86), (0, M[1]-drop), (L[0]*.55, M[1]-drop*.86)]
        return f'<path d="M{P(L, *q, R, *reversed(pts))}Z" fill="{up}" opacity="{op}" stroke="{up}" stroke-width="3" stroke-linejoin="round"/><path d="M{P(*pts, *d)}Z" fill="{up}" opacity="{op*.62*lowop:.2f}"/><path d="M{P((-.016, M[1]-drop*.34), (.012, M[1]-drop*.30), (.008, M[1]-drop*.58), (-.012, M[1]-drop*.58))}Z" fill="#fff" opacity=".42"/>'
    def line(pts, w=7): return f'<path d="M{P(pts[0])} L{P(*pts[1:])}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
    def corner(x, y, s): return f'<path d="M{P((x, y), (x+.013*s, y+.010), (x+.006*s, y-.006))}Z" fill="{c}"/>'
    if e in ('neutral', 'closed'): p = [(-W, y+.001), (-W*.45, y+.001), (0, y-.003), (W*.45, y+.001), (W, y+.002)]; return sub+lips(p)+line(p)+corner(W, y+.002, .7)+corner(-W, y+.001, -.7)
    if e == 'smile': p = [(-W*1.18, y+.014), (-W*.55, y), (0, y-.006), (W*.55, y), (W*1.20, y+.016)]; return sub+lips(p, .024, .018)+line(p)+corner(W*1.20, y+.016, 1.2)+corner(-W*1.18, y+.014, -1.2)
    if e == 'smirk': p = [(-W*.95, y-.003), (-W*.4, y-.003), (0, y-.002), (W*.6, y+.005), (W*1.24, y+.021)]; return sub+lips(p, .024, .019)+line(p)+corner(W*1.24, y+.021, 1.5)
    if e == 'sad': p = [(-W*.9, y-.012), (-W*.4, y-.001), (0, y+.001), (W*.4, y-.001), (W*.9, y-.012)]; return sub+lips(p)+line(p)
    a, b, tt, tng = {'angry': (.016, .020, 1, 0), 'hurt': (.010, .026, 1, 0), 'shout': (.030, .066, 1, 1), 'ah': (.010, .034, 1, 1), 'oh': (.016, .034, 0, 0), 'ee': (.010, .022, 1, 0)}[e]; w = W*{'angry': .95, 'hurt': .86, 'shout': 1.12, 'ah': .86, 'oh': .52, 'ee': 1.10}[e]; s = {'angry': -.008, 'hurt': -.006, 'ee': .008}.get(e, .004)
    o = f'M{P((-w, y+s), (-w*.55, y+a), (w*.55, y+a), (w, y+s), (w*.62, y-b), (-w*.62, y-b))}Z'; lw = lambda q, d: (q[0]*1.10, q[1]+d)
    out = sub.replace('opacity', f'transform="translate(0 {max(0, b-.026)*S:.0f})" opacity')+f'<path d="M{P((-w*1.07, y+s), (-w*.50, y+a+.017), (-.008, y+a+.018), (0, y+a+.012), (.008, y+a+.018), (w*.50, y+a+.017), (w*1.07, y+s), (w*.66, y-b-.020), (-w*.66, y-b-.020))}Z" fill="{up}" opacity="{op}"/><path d="{o}" fill="#5c1426" stroke="{c}" stroke-width="6" stroke-linejoin="round"/>'
    if tt: out += f'<path d="M{P((-w*.86, y+s*.9), (-w*.5, y+a-.003), (w*.5, y+a-.003), (w*.86, y+s*.9), (w*.62, y+a-.020), (-w*.62, y+a-.020))}Z" fill="#fff"/>'
    if e in ('angry', 'ee'): out += f'<path d="M{P((-w*.58, y-b+.003), (w*.58, y-b+.003), (w*.70, y-b+.016), (-w*.70, y-b+.016))}Z" fill="#f1e6ea"/>'
    if tng: out += f'<path d="M{P((-w*.46, y-b+.003), (0, y-b+.026), (w*.46, y-b+.003))}Z" fill="#d8596a" stroke="#d8596a" stroke-width="6" stroke-linejoin="round"/>'
    return out

def planes(f):
    """Nose, cheek and jaw shadows, the same in every tile."""
    sh = f['shade']; c = f.get('line', '#3a1620'); n = f.get('nose', 1.); hi = f.get('shine', '#ffffff'); ch = f.get('hollow', .34); o = ''
    o += f'<path d="M{P((.030, .500), (.020, .450), (.017, .392), (.030, .350), (.056*n, .322), (.052*n, .302), (.020, .296), (.010, .330), (.006, .392), (.008, .450))}Z" fill="{sh}" opacity=".62"/>'          # shaded side of the bridge
    o += f'<path d="M{P((-.050*n, .304), (-.024, .312), (0, .304), (.024, .312), (.052*n, .304), (.030, .290), (0, .282), (-.030, .290))}Z" fill="{sh}" opacity=".80"/>'                                    # under the tip
    o += f'<path d="M{P((-.036*n, .306), (-.018, .302), (-.024, .296))}Z M{P((.036*n, .306), (.018, .302), (.024, .296))}Z" fill="{c}" opacity=".85"/><path d="M{P((.054*n, .326))} Q{P((.066*n, .310), (.050*n, .298))}" fill="none" stroke="{c}" stroke-opacity=".70" stroke-width="5" stroke-linecap="round"/><path d="M{P((-.053*n, .320))} Q{P((-.062*n, .309), (-.049*n, .299))}" fill="none" stroke="{c}" stroke-opacity=".45" stroke-width="4" stroke-linecap="round"/>'
    o += f'<path d="M{P((-.010, .352), (.004, .356), (.006, .334), (-.008, .332))}Z M{P((-.008, .47), (.001, .47), (.000, .385), (-.006, .385))}Z" fill="{hi}" opacity=".50"/>'
    for s in (1, -1): o += f'<path d="M{P((.420*s, .400), (.318*s, .318), (.232*s, .232), (.214*s, .160), (.262*s, .120), (.420*s, .100))}Z" fill="{sh}" opacity="{ch*(1 if s > 0 else .55):.2f}"/><path d="M{P((.205*s, .345), (.300*s, .372), (.318*s, .352), (.232*s, .322))}Z" fill="{hi}" opacity=".16"/>'
    o += f'<path d="M{P((-.006, .262), (.007, .262), (.010, .226), (-.008, .226))}Z" fill="{sh}" opacity=".45"/><path d="M{P((-.060, .040), (0, .026), (.060, .040), (.110, .010), (-.110, .010))}Z" fill="{sh}" opacity=".45"/>'
    return o

def tile(f, i):
    ex, ey = f.get('ex', .168), f.get('ey', .425); e = EYES[i]; o = planes(f)+f.get('under', '')
    if f.get('blush'): o += ''.join(f'<path d="M{P((s*.150, .300), (s*.285, .322), (s*.275, .286), (s*.165, .272))}Z" fill="{f["blush"]}" opacity=".32"/>' for s in (-1, 1))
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
