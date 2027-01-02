#!/usr/bin/env python3
"""GODOT=/path/to/godot python3 tools/characters/art.py [ids...]   portraits, face crops, cut-ins and splash art.
Renders the real models, then lays graphic shapes behind them as SVG."""
import sys, os, json, subprocess, tempfile, base64
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import heroes, faces
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..')); GODOT = os.environ.get('GODOT', 'godot'); PROJECT = os.environ.get('PROJECT', ROOT)
def render(jobs):
    f = tempfile.mktemp('.json'); json.dump(jobs, open(f, 'w'))
    subprocess.run(['xvfb-run', '-a', GODOT, '--path', PROJECT, '--rendering-method', 'gl_compatibility', '--audio-driver', 'Dummy', '--fixed-fps', '60', '--script', os.path.join(PROJECT, 'art_render.gd') if PROJECT != ROOT else 'res://tools/characters/art_render.gd', '--', f], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
def uri(p): return 'data:image/png;base64,'+base64.b64encode(open(p, 'rb').read()).decode()
def halftone(i, c, x, y, w, h, ang, step=26, r0=11):
    o = ''
    n = int(w/step); m = int(h/step)
    for a in range(2, n):
        for b in range(m):
            r = r0*(1-a/n)**.8*(.55+.45*(b/m)); o += f'<circle cx="{a*step+(b%2)*step/2:.0f}" cy="{b*step:.0f}" r="{r:.1f}"/>' if r > .8 else ''
    return f'<g transform="translate({x} {y}) rotate({ang})" fill="{c}">{o}</g>'
def splash_svg(img, acc, ink, W=1920, H=1080):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<path d="M-40 {H*.80} L{W*.30} {H*.16} L{W*.37} {H*.27} L{W*.82} {H*-.04} L{W*1.03} {H*.10} L{W*.86} {H*.44} L{W*.95} {H*.52} L{W*.60} {H*.98} L{W*.50} {H*.86} L{W*.10} {H*1.05}Z" fill="{ink}"/>
<path d="M-40 {H*.70} L{W*.33} {H*.21} L{W*.39} {H*.33} L{W*.80} {H*.02} L{W*.99} {H*.12} L{W*.80} {H*.45} L{W*.90} {H*.53} L{W*.59} {H*.90} L{W*.50} {H*.78} L{W*.06} {H*.98}Z" fill="{acc}"/>
{halftone(0, ink, W*.50, H*.20, W*.42, H*.42, -22)}
<path d="M{W*.02} {H*.90} L{W*.97} {H*.19} L{W*.985} {H*.215} L{W*.05} {H*.965}Z" fill="#fff"/>
<path d="M{W*.00} {H*.86} L{W*.62} {H*.40} L{W*.625} {H*.415} L{W*.005} {H*.885}Z" fill="{ink}"/>
<filter id="s"><feMorphology in="SourceAlpha" operator="dilate" radius="7" result="a"/><feFlood flood-color="#fff"/><feComposite in2="a" operator="in" result="o"/><feMerge><feMergeNode in="o"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<image href="{uri(img)}" x="0" y="0" width="{W}" height="{H}" filter="url(#s)"/></svg>'''
def cutin_svg(img, acc, ink, W=1920, H=440):
    import random; rg = random.Random(4); L = ''.join(f'<path d="M{x} {y} l{rg.randint(200, 900)} 0 l0 {t} l-{rg.randint(200, 700)} 0Z" fill="{rg.choice([acc, "#fff", ink])}" opacity="{rg.uniform(.35, .9):.2f}"/>' for x, y, t in [(rg.randint(-200, W), rg.randint(0, H), rg.randint(2, 9)) for _ in range(46)])
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><clipPath id="c"><path d="M0 {H*.24} L{W} {H*.03} L{W} {H*.78} L0 {H*.97}Z"/></clipPath>
<path d="M0 {H*.19} L{W} {H*-.02} L{W} {H*.83} L0 {H*1.02}Z" fill="#fff"/><g clip-path="url(#c)"><rect width="{W}" height="{H}" fill="{acc}"/>{L}<image href="{uri(img)}" x="0" y="0" width="{W}" height="{H}"/></g></svg>'''
def main(ids):
    jobs = []; t = tempfile.mkdtemp()
    for c in ids:
        base = f'res://assets/characters/{c}/{c}.tscn'
        for kind, (w, h) in (('portrait', (1200, 1500)), ('splash', (1920, 1080))):
            _, ex, yaw, y, dist, fov, roll, x, sun = heroes.ART[c][kind][:9]; jobs.append(dict(scene=base, clip='art_'+kind, expr=ex, yaw=yaw, y=y, dist=dist, fov=fov, roll=roll, x=x, sun=sun, w=w, h=h, out=f'{t}/{c}_{kind}.png', weapon='none' if kind == 'portrait' and heroes.WEAPON.get(c) == 'magic' else heroes.WEAPON.get(c, 'magic' if c == 'elin' else 'none')))
        yaw = heroes.ART[c]['portrait'][2]; sun = heroes.ART[c]['portrait'][8]
        jobs.append(dict(scene=base, clip='art_portrait', expr='neutral', yaw=yaw, y=.10, x=0, el=-2, on_head=True, dist=1.5, fov=16, roll=3, sun=sun, w=640, h=640, out=f'{t}/{c}_face.png', weapon='none'))
        jobs.append(dict(scene=base, clip='art_portrait', expr='angry', yaw=yaw*.5-4, y=.085, x=0, el=0, on_head=True, dist=1.2, fov=5.2, roll=5, sun=sun, w=1920, h=440, out=f'{t}/{c}_cut.png', weapon='none'))
    subprocess.run([GODOT, '--headless', '--path', PROJECT, '--import'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(3) as ex: list(ex.map(render, [jobs[i:i+4] for i in range(0, len(jobs), 4)]))
    out = []
    for c in ids:
        d = f'{ROOT}/assets/splash/{c}'; os.makedirs(d, exist_ok=True); acc = {**{i: p[0] for i, p in heroes.PALETTE.items()}, **heroes.PALETTE_ART}[c]; ink = heroes.ART[c].get('ink', '#14131c')
        Image.open(f'{t}/{c}_portrait.png').save(f'{d}/portrait.png'); Image.open(f'{t}/{c}_face.png').save(f'{d}/face.png')
        out += [(splash_svg(f'{t}/{c}_splash.png', acc, ink), f'{d}/splash.png', 1920, 1080), (cutin_svg(f'{t}/{c}_cut.png', acc, ink), f'{d}/cutin.png', 1920, 440)]
    faces.rasterise(out)
if __name__ == '__main__': main(sys.argv[1:] or list(heroes.ART))
