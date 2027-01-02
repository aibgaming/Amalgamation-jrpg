#!/usr/bin/env python3
"""python3 tools/characters/build.py [ids...] [--weapons]   (re)build character models, clips, faces and scenes."""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import glb, heroes, faces, rig, clips, weapons
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
SCENE = '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://assets/characters/common/character_visual.gd" id="1"]
[ext_resource type="PackedScene" path="res://{d}/{i}.glb" id="2"]

[node name="{n}" type="Node3D"]
script = ExtResource("1")
model_id = "{i}"
default_weapon = "{w}"

[node name="Model" parent="." instance=ExtResource("2")]
transform = Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 0)
'''
def meta(cl): return {n: {'length': round(c.length, 3), 'loop': c.loop, 'hits': c.hits, 'cancel': c.cancel or round(c.length, 3), 'lunge': c.lunge} for n, c in cl.items()}
def export(rel, cid, model, skel, tracks, info, weapon):
    d = f'{ROOT}/{rel}'; os.makedirs(d, exist_ok=True); s = model.bake({b: i for i, (b, _, _) in enumerate(skel)})
    glb.write(f'{d}/{cid}.glb', s, skel, tracks, name=cid)
    json.dump(info, open(f'{d}/clips.json', 'w'), separators=(',', ':'), sort_keys=True)
    open(f'{d}/{cid}.tscn', 'w').write(SCENE.format(d=rel, i=cid, n=cid.title().replace('_', ''), w=weapon))
    print(cid, sum(len(o['idx'])//3 for o in s.values()), 'tris', len(skel), 'bones', len(tracks), 'clips', os.path.getsize(f'{d}/{cid}.glb')//1024, 'KB')
def hero(cid):
    b, m, f = heroes.CAST[cid](); s = rig.Solver(b); cl = clips.hero_clips(); cl.update({f'art_{n}': clips.Clip(.1, {**clips.STANCE['sword'], **p[0]}, []) for n, p in heroes.ART.get(cid, {}).items()}); rel = f'assets/characters/{cid}'
    export(rel, cid, m, b.skeleton(), {n: s.bake(c) for n, c in cl.items()}, meta(cl), heroes.WEAPON[cid])
    return (faces.sheet(f), f'{ROOT}/{rel}/face.png', 3072, 2048)
def folk_job(cid):
    import folk
    b, m, f = folk.elin() if cid == 'elin' else folk.FOLK[cid](); so = rig.Solver(b); cl = folk.folk_clips(); rel = 'assets/characters/'+('elin' if cid == 'elin' else 'townsfolk/'+cid)
    if cid == 'elin': cl.update({f'art_{n}': clips.Clip(.1, {**clips.STANCE['sword'], **p[0]}, []) for n, p in heroes.ART['elin'].items()})
    export(rel, cid, m, b.skeleton(), {n: so.bake(c) for n, c in cl.items()}, meta(cl), '')
    if cid != 'elin': os.remove(f'{ROOT}/{rel}/{cid}.tscn')
    q = 1 if cid == 'elin' else 2; return (faces.sheet(f).replace('width="3072" height="2048"', f'width="{3072//q}" height="{2048//q}" viewBox="0 0 3072 2048"', 1), f'{ROOT}/{rel}/face.png', 3072//q, 2048//q)
def all_weapons():
    d = f'{ROOT}/assets/characters/weapons'; os.makedirs(d, exist_ok=True)
    for cid, pal in heroes.PALETTE.items():
        for w, fn in weapons.ALL.items():
            for side in ((1, -1) if w == 'gauntlet' else (1,)):
                m = fn(*pal, **({'side': side} if w == 'gauntlet' else {})); glb.write(f"{d}/{w}{'_l' if side < 0 else ''}_{cid}.glb", m.bake(), name=w)
def one(c):
    import enemies, folk
    enemies.register()
    if c == 'elin' or c in folk.FOLK: return [folk_job(c)]
    return ([hero(c)] if c in heroes.CAST else [])+((enemies.build(c, export, meta) or []) if c in enemies.ALL else [])
if __name__ == '__main__':
    a = [x for x in sys.argv[1:] if x[0] != '-']
    import enemies, folk; enemies.register()
    from multiprocessing import Pool
    with Pool(4) as pool: jobs = [j for js in pool.map(one, [c for c in dict.fromkeys([*heroes.CAST, *enemies.ALL, 'elin', *folk.FOLK]) if not a or c in a], chunksize=1) for j in js]
    if '--weapons' in sys.argv or not a: all_weapons()
    if jobs: faces.rasterise(jobs)
