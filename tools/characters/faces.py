"""Draws the anime face texture sheets as SVG. One 1024 px tile per expression, 3x2 per sheet:
neutral angry hurt / closed smile shout. Coordinates match the head UVs (x+.5, .95-y in head units)."""
import json, subprocess, sys, os, tempfile
EXPR = ['neutral', 'angry', 'hurt', 'closed', 'smile', 'shout']
S = 1024
X = lambda x: (x+.5)*S
Y = lambda y: (.95-y)*S

def eye(f, e):
    """Right half (+x) eye in local units; caller mirrors. Shapes in px around the eye centre."""
    w, h = f['w']*S, f['h']*S; iris, dark, light = f['iris'], f['dark'], f['light']; lash = f.get('lash', '#15121a'); tilt = f.get('tilt', .12); skin = f['shade']; fem = f.get('fem', 0)
    o = ''
    up = {'neutral': 1., 'angry': .80, 'hurt': .62, 'closed': 0, 'smile': .9, 'shout': 1.08}[e]; lo = {'angry': .9, 'hurt': .8, 'smile': .72}.get(e, 1.)
    xi, xo = -w*.5, w*.5; yi, yo = h*.10, -h*(.10+tilt)          # inner / outer corners
    top = -h*.56*up; bot = h*.50*lo
    brow_w = f.get('brow', 13); by = -h*f.get('browy', 1.06); bc = f['browc']
    ang = {'neutral': 0, 'angry': .34, 'hurt': -.26, 'closed': -.04, 'smile': -.08, 'shout': .22}[e]; dy = {'neutral': 0, 'angry': h*.20, 'hurt': -h*.02, 'closed': h*.1, 'smile': -h*.08, 'shout': -h*.02}[e]
    b0 = (xi-w*.02, by+dy+ang*h*.9); b1 = (xo*1.12, by+dy-h*.10-ang*h*.45); mx, my = (b0[0]+b1[0])/2, (b0[1]+b1[1])/2-h*.16
    o += f'<path d="M{b0[0]} {b0[1]-brow_w*.55} Q{mx} {my-brow_w*.7} {b1[0]} {b1[1]} Q{mx} {my+brow_w*.7} {b0[0]+4} {b0[1]+brow_w*.75} Z" fill="{bc}"/>'
    if e == 'closed':
        o += f'<path d="M{xi} {h*.14} Q0 {h*.46} {xo} {h*.02} L{xo+w*.10} {-h*.06} Q0 {h*.66} {xi} {h*.14}Z" fill="{lash}"/>'
        for k in range(2+fem): o += f'<path d="M{xo*(.62+.22*k)} {h*(.25-.09*k)} l{w*.11} {h*.10} l{-w*.02} {-h*.14}Z" fill="{lash}"/>'
        return o
    if e == 'hurt' and f.get('wince', True) and False: pass
    shape = f'M{xi} {yi} C{xi*.72} {top*1.02} {xo*.15} {top*1.32} {xo} {yo} C{xo*.92} {bot*.75} {xo*.35} {bot*1.18} {-w*.12} {bot} C{xi*.7} {bot*.86} {xi*.95} {yi+h*.16} {xi} {yi}Z'
    cid = f'c{abs(hash((str(f["iris"]), e)))%99999}'
    o += f'<clipPath id="{cid}"><path d="{shape}"/></clipPath><path d="{shape}" fill="{f.get("white", "#fbf8f6")}"/><g clip-path="url(#{cid})">'
    ir, ih = h*.40*f.get('irisw', 1.), h*.56; ix, iy = -w*.03, -h*.04
    if e in ('hurt', 'shout'): ir *= .88; ih *= .88
    o += f'<ellipse cx="{ix}" cy="{iy}" rx="{ir}" ry="{ih}" fill="{dark}"/><ellipse cx="{ix}" cy="{iy+ih*.06}" rx="{ir*.86}" ry="{ih*.86}" fill="{iris}"/>'
    o += f'<path d="M{ix-ir*.86} {iy} A{ir*.86} {ih*.9} 0 0 1 {ix+ir*.86} {iy} Q{ix} {iy+ih*.25} {ix-ir*.86} {iy}Z" fill="{dark}" opacity=".62"/>'
    o += f'<ellipse cx="{ix}" cy="{iy+ih*.55}" rx="{ir*.52}" ry="{ih*.28}" fill="{light}" opacity=".95"/><ellipse cx="{ix}" cy="{iy}" rx="{ir*.34}" ry="{ih*.40}" fill="#0d0a12"/>'
    o += f'<path d="M{xi} {yi-h*.1} C{xi*.72} {top*1.02} {xo*.15} {top*1.32} {xo} {yo} L{xo} {yo+h*.16} C{xo*.15} {top*1.32+h*.24} {xi*.72} {top*1.02+h*.22} {xi} {yi+h*.1}Z" fill="#6a5a86" opacity=".42"/></g>'
    o += f'<ellipse cx="{ix-ir*.42}" cy="{iy-ih*.42}" rx="{ir*.30}" ry="{ih*.24}" fill="#fff"/><circle cx="{ix+ir*.46}" cy="{iy+ih*.40}" r="{ir*.13}" fill="#fff" opacity=".9"/>'
    # upper lash: thick tapered stroke with a wing
    th = h*(.17+.05*fem)
    o += f'<path d="M{xi-w*.03} {yi+h*.03} C{xi*.78} {top*1.06-th*.5} {xo*.15} {top*1.34-th*.9} {xo+w*.04} {yo-h*.05} L{xo+w*(.15+.06*fem)} {yo-h*(.10+.12*fem)} L{xo+w*.02} {yo+h*.20} C{xo*.55} {top*.95} {xi*.3} {top*1.0} {xi-w*.03} {yi+h*.03}Z" fill="{lash}"/>'
    if fem: o += f'<path d="M{xo*.86} {yo-h*.02} l{w*.24} {-h*.02} l{-w*.17} {h*.14}Z" fill="{lash}"/>'
    o += f'<path d="M{xo*.86} {bot*.52} Q{xo*.45} {bot*1.14} {-w*.06} {bot*1.03}" fill="none" stroke="{lash}" stroke-width="{h*.045}" stroke-linecap="round"/>'
    o += f'<path d="M{xi*.62} {top*1.28-th*.5} Q{xo*.2} {top*1.62-th*.9} {xo*.98} {yo-h*.26}" fill="none" stroke="{skin}" stroke-width="{h*.045}" stroke-linecap="round"/>'
    return o

def mouth(f, e):
    x, y = X(0), Y(.198); c = '#3a1620'; sh = f['shade']; lw = 6; W = f.get('mouth', 1.)*S; lip = f.get('lip')
    o = f'<path d="M{x-.022*S} {y+24} Q{x} {y+31} {x+.022*S} {y+24}" stroke="{sh}" stroke-width="6" fill="none" stroke-linecap="round"/>'
    if e == 'neutral': o += f'<path d="M{x-.048*W} {y-1} Q{x-.01*W} {y+5} {x} {y+2} Q{x+.01*W} {y+5} {x+.050*W} {y-4}" stroke="{c}" stroke-width="{lw}" fill="none" stroke-linecap="round"/>'
    elif e == 'angry': o += f'<path d="M{x-.055*W} {y+10} Q{x} {y-12} {x+.055*W} {y+8} L{x+.045*W} {y+22} Q{x} {y+8} {x-.045*W} {y+24}Z" fill="#fff" stroke="{c}" stroke-width="{lw}" stroke-linejoin="round"/>'
    elif e == 'hurt': o += f'<path d="M{x-.05*W} {y+14} Q{x-.02*W} {y-12} {x+.05*W} {y+2} Q{x+.03*W} {y+30} {x-.05*W} {y+14}Z" fill="#7c2436" stroke="{c}" stroke-width="{lw}"/>'
    elif e == 'closed': o += f'<path d="M{x-.035*W} {y} L{x+.035*W} {y}" stroke="{c}" stroke-width="{lw}" stroke-linecap="round"/>'
    elif e == 'smile': o += f'<path d="M{x-.066*W} {y-10} Q{x} {y+20} {x+.070*W} {y-16}" stroke="{c}" stroke-width="{lw+1}" fill="none" stroke-linecap="round"/><path d="M{x+.064*W} {y-22} l12 10" stroke="{c}" stroke-width="5" stroke-linecap="round"/>'
    else: o += f'<path d="M{x-.072*W} {y-16} Q{x} {y-34} {x+.072*W} {y-18} Q{x+.06*W} {y+62} {x} {y+64} Q{x-.06*W} {y+62} {x-.072*W} {y-16}Z" fill="#6d1b2e" stroke="{c}" stroke-width="{lw}"/><path d="M{x-.062*W} {y-14} Q{x} {y-28} {x+.062*W} {y-16} L{x+.056*W} {y+2} Q{x} {y-10} {x-.056*W} {y+2}Z" fill="#fff"/><path d="M{x-.036*W} {y+46} Q{x} {y+20} {x+.036*W} {y+46} Q{x} {y+66} {x-.036*W} {y+46}Z" fill="#d8596a"/>'
    return o

def tile(f, e):
    ex, ey = f.get('ex', .168), f.get('ey', .425); o = f.get('under', '')
    if f.get('blush'): o += ''.join(f'<ellipse cx="{X(s*.215)}" cy="{Y(.305)}" rx="62" ry="26" fill="{f["blush"]}" opacity=".35"/>' for s in (-1, 1))
    o += f'<g transform="translate({X(ex)} {Y(ey)})">{eye(f, e)}</g><g transform="translate({X(-ex)} {Y(ey)}) scale(-1 1)">{eye({**f, "iris": f.get("iris2", f["iris"]), "light": f.get("light2", f["light"]), "dark": f.get("dark2", f["dark"])}, e)}</g>'
    o += f'<path d="M{X(.004)} {Y(.318)} l-13 9 l16 4Z" fill="{f["shade"]}"/>'
    return o+mouth(f, e)+f.get('over', '')

def sheet(f):
    o = ''
    for i, e in enumerate(EXPR): o += f'<svg x="{(i%3)*S}" y="{(i//3)*S}" width="{S}" height="{S}" viewBox="0 0 {S} {S}">{tile(f, e)}</svg>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{3*S}" height="{2*S}">{o}</svg>'

def rasterise(jobs):
    """jobs: [(svg, out png, w, h)] drawn with headless Chromium, transparent background."""
    d = tempfile.mkdtemp(); L = []
    for i, (svg, out, w, h) in enumerate(jobs):
        p = f'{d}/{i}.html'; open(p, 'w').write(f'<body style="margin:0;background:transparent">{svg}</body>'); L.append([p, os.path.abspath(out), w, h])
    open(d+'/j.json', 'w').write(json.dumps(L))
    js = "const{chromium}=require('playwright');(async()=>{const b=await chromium.launch();for(const[p,o,w,h]of require(process.argv[2])){const g=await b.newPage({viewport:{width:w,height:h}});await g.goto('file://'+p);await g.screenshot({path:o,omitBackground:true});await g.close()}await b.close()})()"
    open(d+'/r.js', 'w').write(js); subprocess.run(['node', d+'/r.js', d+'/j.json'], check=True)
