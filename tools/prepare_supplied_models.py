#!/usr/bin/env python3
"""Create game-ready copies from pinned user-supplied GLBs; never edit models/.

Stdlib only. The human A-pose mesh receives an original fitted 15-joint skin,
normalized weights, opaque low-poly clothing/skin materials and five clips.
This is an initial fitted rig, not an automatic retarget of a downloaded rig.
"""
from pathlib import Path
import hashlib
import json
import math
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCE = 'ea84f7591074111546ac52a497e27607aa1cbae1'
OUT = ROOT / 'assets/models/edenvale'
SELECTED = {
    'slime.glb': 'Green Blob.glb', 'orc.glb': 'Orc.glb',
    'tree.glb': 'Tree.glb', 'pine.glb': 'Pine.glb',
    'bush.glb': 'Bush with Flowers.glb', 'fern.glb': 'Fern.glb',
    'rock.glb': 'Rock Medium.glb', 'pebble.glb': 'Pebble Round.glb',
    'mushroom.glb': 'Mushroom.glb', 'grass.glb': 'Grass.glb',
}
HUMAN = 'Character Base by madtrollstudio - qbDLeTtb8K.glb'


def source_bytes(name):
    return subprocess.check_output(['git', 'show', SOURCE + ':models/' + name], cwd=ROOT)


def decode(data):
    size = struct.unpack_from('<I', data, 12)[0]
    doc = json.loads(data[20:20 + size])
    offset = 20 + size
    size, kind = struct.unpack_from('<II', data, offset)
    assert kind == 0x004E4942
    return doc, data[offset + 8:offset + 8 + size]


def encode(doc, binary):
    text = json.dumps(doc, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    binary += b'\0' * (-len(binary) % 4)
    body = struct.pack('<II', len(text), 0x4E4F534A) + text
    body += struct.pack('<II', len(binary), 0x004E4942) + binary
    return struct.pack('<4sII', b'glTF', 2, 12 + len(body)) + body


def accessor(doc, binary, index):
    a = doc['accessors'][index]
    v = doc['bufferViews'][a['bufferView']]
    components = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
    fmt = {5126: 'f', 5123: 'H', 5125: 'I', 5121: 'B'}[a['componentType']]
    stride = struct.calcsize('<' + fmt * components)
    return [struct.unpack_from('<' + fmt * components, binary, v.get('byteOffset', 0) + a.get('byteOffset', 0) + i * v.get('byteStride', stride)) for i in range(a['count'])]


class Builder:
    def __init__(self):
        self.binary = bytearray()
        self.doc = {'asset': {'version': '2.0', 'generator': 'Edenvale fitted A-pose rig v1'},
                    'accessors': [], 'bufferViews': [], 'buffers': [], 'meshes': [], 'nodes': []}

    def add(self, values, shape, component=5126, bounds=False):
        start = len(self.binary)
        self.binary += b'\0' * (-start % 4)
        start = len(self.binary)
        fmt = {5126: 'f', 5123: 'H', 5125: 'I'}[component]
        for value in values:
            self.binary += struct.pack('<' + fmt * len(value), *value)
        v = len(self.doc['bufferViews'])
        self.doc['bufferViews'].append({'buffer': 0, 'byteOffset': start, 'byteLength': len(self.binary) - start})
        a = {'bufferView': v, 'componentType': component, 'count': len(values), 'type': shape}
        if bounds:
            a['min'] = [min(row[i] for row in values) for i in range(len(values[0]))]
            a['max'] = [max(row[i] for row in values) for i in range(len(values[0]))]
        self.doc['accessors'].append(a)
        return len(self.doc['accessors']) - 1

    def save(self):
        self.doc['buffers'] = [{'byteLength': len(self.binary)}]
        return encode(self.doc, self.binary)


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def segment_distance(p, a, b):
    v, q = sub(b, a), sub(p, a)
    t = max(0, min(1, sum(x * y for x, y in zip(q, v)) / max(1e-10, sum(x * x for x in v))))
    return math.sqrt(sum((p[i] - a[i] - t * v[i]) ** 2 for i in range(3)))


def quat(x=0, y=0, z=0):
    # XYZ Euler composed in quaternion form.
    cx, cy, cz = math.cos(x / 2), math.cos(y / 2), math.cos(z / 2)
    sx, sy, sz = math.sin(x / 2), math.sin(y / 2), math.sin(z / 2)
    return (sx * cy * cz - cx * sy * sz, cx * sy * cz + sx * cy * sz,
            cx * cy * sz - sx * sy * cz, cx * cy * cz + sx * sy * sz)


def human(data):
    src, binary = decode(data)
    p = src['meshes'][0]['primitives'][0]
    raw = accessor(src, binary, p['attributes']['POSITION'])
    y0, y1 = min(v[1] for v in raw), max(v[1] for v in raw)
    scale = 1.72 / (y1 - y0)
    zmid = (min(v[2] for v in raw) + max(v[2] for v in raw)) / 2
    vertices = [(x * scale, (y - y0) * scale, (z - zmid) * scale) for x, y, z in raw]
    normals = accessor(src, binary, p['attributes']['NORMAL'])
    uv = accessor(src, binary, p['attributes']['TEXCOORD_0'])
    indices = [v[0] for v in accessor(src, binary, p['indices'])]
    # Bone origins in normalized model space. Source pose visually inspected in projection.
    specs = [('Hips', -1, (0, .88, 0), (0, 1.09, 0)),
             ('Spine', 0, (0, 1.09, 0), (0, 1.36, 0)),
             ('Head', 1, (0, 1.44, 0), (0, 1.70, 0))]
    for side, sign in [('L', -1), ('R', 1)]:
        start = len(specs)
        specs += [('UpperArm' + side, 1, (sign * .19, 1.38, 0), (sign * .32, 1.12, 0)),
                  ('ForeArm' + side, start, (sign * .32, 1.12, 0), (sign * .44, .89, 0)),
                  ('Hand' + side, start + 1, (sign * .44, .89, 0), (sign * .47, .79, 0)),
                  ('Thigh' + side, 0, (sign * .105, .88, 0), (sign * .105, .46, 0)),
                  ('Shin' + side, start + 3, (sign * .105, .46, 0), (sign * .105, .12, 0)),
                  ('Foot' + side, start + 4, (sign * .105, .12, 0), (sign * .105, .05, -.13))]
    b = Builder()
    nodes = b.doc['nodes']
    for name, parent, origin, end in specs:
        pos = origin if parent < 0 else sub(origin, specs[parent][2])
        nodes.append({'name': name, 'translation': pos, 'children': []})
    for i, (_, parent, _, _) in enumerate(specs):
        if parent >= 0:
            nodes[parent]['children'].append(i)
    joint_values, weights = [], []
    for v in vertices:
        # Prevent nearby hands from attracting thigh vertices, and keep leg influences sided.
        x, y, z = v
        if y < .90 and abs(x) < .25:
            candidates = [i for i, s in enumerate(specs) if ('Thigh' in s[0] or 'Shin' in s[0] or 'Foot' in s[0] or s[0] == 'Hips') and (s[2][0] * x >= 0 or s[0] == 'Hips')]
        elif abs(x) > .235 and y > .75:
            candidates = [i for i, s in enumerate(specs) if ('Arm' in s[0] or 'Hand' in s[0]) and s[2][0] * x > 0]
        else:
            candidates = [i for i, s in enumerate(specs) if not ('Shin' in s[0] or 'Foot' in s[0] or 'Hand' in s[0])]
        nearest = sorted((segment_distance(v, specs[i][2], specs[i][3]), i) for i in candidates)[:2]
        values = [1 / max(.012, d) ** 4 for d, _ in nearest]
        total = sum(values)
        joint_values.append(tuple([i for _, i in nearest] + [0] * (4 - len(nearest))))
        weights.append(tuple([w / total for w in values] + [0] * (4 - len(values))))
    attributes = {'POSITION': b.add(vertices, 'VEC3', bounds=True), 'NORMAL': b.add(normals, 'VEC3'),
                  'TEXCOORD_0': b.add(uv, 'VEC2'), 'JOINTS_0': b.add(joint_values, 'VEC4', 5123),
                  'WEIGHTS_0': b.add(weights, 'VEC4')}
    colors = [('Skin', [.48, .28, .15, 1]), ('Tunic', [.09, .25, .22, 1]),
              ('Trousers', [.12, .15, .17, 1]), ('Boots', [.13, .075, .035, 1]),
              ('Hair', [.055, .032, .018, 1])]
    b.doc['materials'] = [{'name': name, 'pbrMetallicRoughness': {'baseColorFactor': color, 'metallicFactor': 0, 'roughnessFactor': .9}, 'doubleSided': False} for name, color in colors]
    groups = [[] for _ in colors]
    for k in range(0, len(indices), 3):
        face = indices[k:k + 3]
        x, y, z = (sum(vertices[i][axis] for i in face) / 3 for axis in range(3))
        material = 0
        if y < .18: material = 3
        elif y < .88 and abs(x) < .25: material = 2
        elif .84 <= y <= 1.43 and abs(x) < .30: material = 1
        elif y > 1.64 or (y > 1.52 and z > .025): material = 4
        groups[material] += [(i,) for i in face]
    b.doc['meshes'] = [{'name': 'SuppliedHuman', 'primitives': [{'attributes': attributes, 'indices': b.add(group, 'SCALAR', 5123), 'material': i} for i, group in enumerate(groups) if group]}]
    matrices = []
    for _, _, (x, y, z), _ in specs:
        matrices.append((1,0,0,0, 0,1,0,0, 0,0,1,0, -x,-y,-z,1))
    b.doc['skins'] = [{'name': 'EdenvaleHumanRig', 'joints': list(range(len(specs))), 'skeleton': 0, 'inverseBindMatrices': b.add(matrices, 'MAT4')}]
    mesh_node = len(nodes)
    nodes.append({'name': 'HumanMesh', 'mesh': 0, 'skin': 0})
    b.doc['scenes'] = [{'nodes': [0, mesh_node]}]
    b.doc['scene'] = 0
    b.doc['animations'] = []
    for clip, duration in [('idle', 2.4), ('walk', 1.0), ('attack', .8), ('hit', .8), ('defeat', .8)]:
        animation = {'name': clip, 'samplers': [], 'channels': []}
        times = [duration * i / 24 for i in range(25)]
        time_index = b.add([(t,) for t in times], 'SCALAR', bounds=True)
        for i, (name, _, _, _) in enumerate(specs):
            rotations = []
            for t in times:
                f = t / duration
                wave = math.sin(f * math.tau)
                side = -1 if name.endswith('L') else 1
                x = y = z = 0
                if 'UpperArm' in name: z = -side * .48
                if 'ForeArm' in name: x = -.08
                if clip == 'walk':
                    if 'Thigh' in name: x = side * .48 * wave
                    if 'Shin' in name: x = max(0, -side * wave) * .55
                    if 'UpperArm' in name: x = -side * .34 * wave
                elif clip == 'idle':
                    if name == 'Head': y = .07 * wave
                    if name == 'Spine': x = .025 * wave
                elif clip == 'attack':
                    phase = max(0, 1 - abs(f - .45) / .45)
                    if name == 'UpperArmR': x = -1.9 * phase
                    if name == 'ForeArmR': x = -.65 * phase
                    if name == 'Spine': y = .3 * math.sin(f * math.tau)
                elif clip == 'hit' and name == 'Spine':
                    x = -.25 * math.sin(f * math.pi)
                elif clip == 'defeat':
                    if name == 'Hips': x = 1.3 * f
                    if 'Thigh' in name: x = -.5 * f
                    if 'Shin' in name: x = .9 * f
                rotations.append(quat(x, y, z))
            output = b.add(rotations, 'VEC4')
            animation['channels'].append({'sampler': len(animation['samplers']), 'target': {'node': i, 'path': 'rotation'}})
            animation['samplers'].append({'input': time_index, 'output': output, 'interpolation': 'LINEAR'})
        b.doc['animations'].append(animation)
    return b.save()


def view_arm(data, part):
    """Extract supplied arm surface, not a new box. Preserve original normals/topology."""
    src, binary = decode(data)
    p = src['meshes'][0]['primitives'][0]
    raw = accessor(src, binary, p['attributes']['POSITION'])
    normals = accessor(src, binary, p['attributes']['NORMAL'])
    scale = 1.72 / (max(v[1] for v in raw) - min(v[1] for v in raw))
    y0 = min(v[1] for v in raw)
    zmid = (min(v[2] for v in raw) + max(v[2] for v in raw)) / 2
    positions = [(x * scale, (y - y0) * scale, (z - zmid) * scale) for x, y, z in raw]
    indices = [v[0] for v in accessor(src, binary, p['indices'])]
    origin = (.32, 1.12, 0) if part == 'forearm' else (.44, .89, 0)
    verts, norms = [], []
    for k in range(0, len(indices), 3):
        face = indices[k:k+3]
        cx, cy = (sum(positions[i][axis] for i in face) / 3 for axis in [0, 1])
        eligible = cx > .27 and .87 <= cy < 1.15 if part == 'forearm' else cx > .36 and .70 < cy < .90
        if not eligible:
            continue
        for i in face:
            x, y, z = sub(positions[i], origin)
            verts.append((x * .887 + y * .461, -z, -(x * .461 - y * .887)))
            x, y, z = normals[i]
            norms.append((x * .887 + y * .461, -z, -(x * .461 - y * .887)))
    assert len(verts) > 30
    b = Builder()
    attrs = {'POSITION': b.add(verts, 'VEC3', bounds=True), 'NORMAL': b.add(norms, 'VEC3')}
    b.doc['materials'] = [{'name': 'Skin', 'pbrMetallicRoughness': {'baseColorFactor': [.48, .28, .15, 1], 'metallicFactor': 0, 'roughnessFactor': .9}}]
    b.doc['meshes'] = [{'primitives': [{'attributes': attrs, 'material': 0}]}]
    b.doc['nodes'] = [{'name': 'Supplied' + part.title(), 'mesh': 0}]
    b.doc['scenes'] = [{'nodes': [0]}]
    b.doc['scene'] = 0
    return b.save()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    records = []
    for output, source in {**SELECTED, 'human.glb': HUMAN, 'forearm.glb': HUMAN, 'hand.glb': HUMAN}.items():
        original = source_bytes(source)
        result = human(original) if output == 'human.glb' else (view_arm(original, output[:-4]) if output in ['forearm.glb', 'hand.glb'] else original)
        (OUT / output).write_bytes(result)
        records.append({'file': output, 'source': 'models/' + source, 'source_revision': SOURCE,
                        'source_sha256': hashlib.sha256(original).hexdigest(),
                        'output_sha256': hashlib.sha256(result).hexdigest(), 'bytes': len(result),
                        'operation': ('normalized original fitted rig / original opaque color materials / original clips' if output == 'human.glb' else ('extracted original arm surface / viewmodel coordinate conversion' if output in ['forearm.glb', 'hand.glb'] else 'byte-identical supplied copy'))})
    (OUT / 'PROVENANCE.json').write_text(json.dumps({'schema': 1, 'rights': 'User-supplied assets; original licenses not provided. Do not label as original project CC0. Source credits/permissions still required before public release.', 'missing': ['No ZIP archive, sword or building model in source commit'], 'files': records}, indent=2) + '\n')
    print(f'Prepared {len(records)} working GLBs, {sum(r["bytes"] for r in records):,} bytes; source models untouched.')


if __name__ == '__main__':
    main()
