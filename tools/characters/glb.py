"""Minimal binary glTF writer: skinned or static mesh, skeleton, sampled animations."""
import json, struct, numpy as np

def write(path, surfaces, skel=None, clips=None, name='Model'):
    """skel: list of (bone, parent index, rest position global). clips: {name:(times, {bone:(quat Nx4 xyzw|None, pos Nx3|None)})}"""
    buf = bytearray(); views = []; acc = []
    def put(a, ctype, typ, target=None, mm=False, norm=False):
        a = np.ascontiguousarray(a)
        while len(buf) % 4: buf.append(0)
        v = {'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes}
        if target: v['target'] = target
        buf.extend(a.tobytes()); views.append(v)
        d = {'bufferView': len(views)-1, 'componentType': ctype, 'count': len(a), 'type': typ}
        if norm: d['normalized'] = True
        if mm: d['min'] = np.atleast_1d(a.min(0)).tolist(); d['max'] = np.atleast_1d(a.max(0)).tolist()
        acc.append(d); return len(acc)-1
    f4 = lambda x: np.asarray(x, '<f4')
    prims = []; mats = []
    for s, o in surfaces.items():
        col = o['col']  # sRGB on purpose: Godot keeps 8 bits, the shader decodes it
        at = {'POSITION': put(f4(o['pos']), 5126, 'VEC3', 34962, True), 'NORMAL': put(f4(o['nrm']), 5126, 'VEC3', 34962),
              'COLOR_0': put((col*65535+.5).astype('<u2'), 5123, 'VEC4', 34962, norm=True),
              'TEXCOORD_0': put(f4(o['uv']), 5126, 'VEC2', 34962), 'TEXCOORD_1': put(f4(o['uv2']), 5126, 'VEC2', 34962)}
        if skel: at['JOINTS_0'] = put(o['joints'].astype('<u2'), 5123, 'VEC4', 34962); at['WEIGHTS_0'] = put(f4(o['weights']), 5126, 'VEC4', 34962)
        mats.append({'name': s, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': 1}})
        prims.append({'attributes': at, 'indices': put(o['idx'].astype('<u4'), 5125, 'SCALAR', 34963), 'material': len(mats)-1})
    g = {'asset': {'version': '2.0', 'generator': 'amalgamation tools/characters'}, 'materials': mats, 'meshes': [{'name': name, 'primitives': prims}]}
    nodes = [{'name': 'Mesh', 'mesh': 0}]; roots = [0]
    if skel:
        off = 1
        for i, (b, p, pos) in enumerate(skel):
            loc = np.asarray(pos)-(np.asarray(skel[p][2]) if p >= 0 else 0)
            nodes.append({'name': b, 'translation': [round(float(x), 6) for x in loc]})
            if p >= 0: nodes[p+off].setdefault('children', []).append(i+off)
            else: roots.append(i+off)
        ibm = np.zeros((len(skel), 16), '<f4')
        for i, (_, _, pos) in enumerate(skel): m = np.eye(4); m[3, :3] = -np.asarray(pos); ibm[i] = m.ravel()
        g['skins'] = [{'joints': [i+off for i in range(len(skel))], 'inverseBindMatrices': put(ibm, 5126, 'MAT4'), 'skeleton': off}]
        nodes[0]['skin'] = 0
        if clips:
            idx = {b: i+off for i, (b, _, _) in enumerate(skel)}; g['animations'] = []
            tcache = {}
            for cn, (T, tracks) in clips.items():
                ch = []; sm = []
                def ti(t):
                    k = f4(t).tobytes()
                    if k not in tcache: tcache[k] = put(f4(t), 5126, 'SCALAR', mm=True)
                    return tcache[k]
                for b, (q, p) in tracks.items():
                    for a, kind in ((q, 'rotation'), (p, 'translation')):
                        if a is None: continue
                        a = np.asarray(a); t = T
                        if np.abs(a-a[0]).max() < 1e-4: a = a[:1]; t = T[:1]
                        sm.append({'input': ti(t), 'output': put(f4(a), 5126, 'VEC4' if kind == 'rotation' else 'VEC3'), 'interpolation': 'LINEAR'})
                        ch.append({'sampler': len(sm)-1, 'target': {'node': idx[b], 'path': kind}})
                g['animations'].append({'name': cn, 'channels': ch, 'samplers': sm})
    g.update(nodes=nodes, scenes=[{'nodes': roots}], scene=0, accessors=acc, bufferViews=views)
    while len(buf) % 4: buf.append(0)
    g['buffers'] = [{'byteLength': len(buf)}]
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' '*(-len(js) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28+len(js)+len(buf))); f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II', len(buf), 0x004E4942)); f.write(buf)
