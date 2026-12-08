#!/usr/bin/env python3
"""Audit eight pinned user ZIPs and build a small, deterministic static GLB subset.

No archive extraction to arbitrary paths, downloaded scripts, or source edits.
Fetch SOURCE with git first; runtime/CI need only the curated generated GLBs.
"""
import copy
import hashlib
import io
import json
import math
from pathlib import Path, PurePosixPath
import stat
import subprocess
import zipfile

from prepare_supplied_models import Builder, accessor, decode, encode

ROOT = Path(__file__).resolve().parents[1]
SOURCE = 'dc667cce6f146db99720e099975117f581f26fb5'
OUT = ROOT / 'assets/models/archive'
SELECTED = {
    'cottage_a.glb': ('Medieval Village Pack-glb.zip', 'Fantasy House-BH2XHWUNmF.glb', 6.1, [6.6, 6.0]),
    'cottage_b.glb': ('Medieval Village Pack-glb.zip', 'Fantasy House-dcPho4SUA3.glb', 6.1, [6.6, 6.0]),
    'well.glb': ('Medieval Village Pack-glb.zip', 'Well.glb', 3.3, [2.8, 2.8]),
    'market.glb': ('Medieval Village Pack-glb.zip', 'Market Stand.glb', 2.8, [3.6, 2.2]),
    'bench.glb': ('Medieval Village Pack-glb.zip', 'Bench.glb', 1.0, [2.5, 1.0]),
    'barrel.glb': ('Medieval Village Pack-glb.zip', 'Barrel.glb', 0.9, [0.8, 0.8]),
    'crate.glb': ('Medieval Village Pack-glb.zip', 'Crate.glb', 0.8, [0.9, 0.9]),
    'cart.glb': ('Medieval Village Pack-glb.zip', 'Cart.glb', 1.8, [2.0, 3.0]),
    'sword.glb': ('Ultimate RPG Items Bundle-glb.zip', 'Sword.glb', 0.92, None),
}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def audit_zip(raw):
    z = zipfile.ZipFile(io.BytesIO(raw))
    names = set()
    total = 0
    for info in z.infolist():
        name = info.filename
        path = PurePosixPath(name)
        if path.is_absolute() or '..' in path.parts or '\\' in name or ':' in name:
            raise ValueError('Unsafe archive path: ' + name)
        if name in names or stat.S_ISLNK(info.external_attr >> 16):
            raise ValueError('Duplicate or symlink archive member: ' + name)
        names.add(name)
        total += info.file_size
        if info.file_size > 128 * 1024**2 or total > 512 * 1024**2:
            raise ValueError('Archive size budget exceeded')
        if info.flag_bits & 1:
            raise ValueError('Encrypted member')
    if z.testzip() is not None:
        raise ValueError('Archive CRC failed')
    return z


def rotate(q, v):
    x, y, z, w = q
    # Quaternion rotation; these static source transforms have positive uniform scales.
    t = (2 * (y*v[2] - z*v[1]), 2 * (z*v[0] - x*v[2]), 2 * (x*v[1] - y*v[0]))
    return (v[0] + w*t[0] + y*t[2] - z*t[1],
            v[1] + w*t[1] + z*t[0] - x*t[2],
            v[2] + w*t[2] + x*t[1] - y*t[0])


def transformed(node, point, normal=False):
    if 'matrix' in node:
        raise ValueError('Unreviewed matrix transform')
    scale = node.get('scale', [1, 1, 1])
    if not (scale[0] > 0 and max(scale) - min(scale) < 1e-5):
        raise ValueError('Unreviewed nonuniform/negative scale')
    value = rotate(node.get('rotation', [0, 0, 0, 1]), tuple(v * scale[i] for i, v in enumerate(point)))
    return value if normal else tuple(value[i] + node.get('translation', [0, 0, 0])[i] for i in range(3))


def prepare(raw, height, footprint, sword=False):
    doc, binary = decode(raw)
    if doc.get('skins') or doc.get('animations') or doc.get('images') or doc.get('textures'):
        raise ValueError('Selection requires a self-contained static material-only model')
    primitives = []

    def visit(index, ancestors):
        node = doc['nodes'][index]
        chain = [node] + ancestors
        if 'mesh' in node:
            for primitive in doc['meshes'][node['mesh']]['primitives']:
                if primitive.get('mode', 4) != 4:
                    raise ValueError('Not a triangle mesh')
                attrs = primitive['attributes']
                points = accessor(doc, binary, attrs['POSITION'])
                normals = accessor(doc, binary, attrs['NORMAL'])
                for transform in chain:
                    points = [transformed(transform, v) for v in points]
                    normals = [transformed(transform, v, True) for v in normals]
                primitives.append((primitive, points, normals))
        for child in node.get('children', []):
            visit(child, chain)

    for index in doc['scenes'][doc.get('scene', 0)]['nodes']:
        visit(index, [])
    all_points = [v for _, points, _ in primitives for v in points]
    low = [min(v[i] for v in all_points) for i in range(3)]
    high = [max(v[i] for v in all_points) for i in range(3)]
    size = [high[i] - low[i] for i in range(3)]
    ratio = height / size[1]
    if footprint:
        ratio = min(ratio, footprint[0] / size[0], footprint[1] / size[2])
    center = [(low[0]+high[0])/2, low[1], (low[2]+high[2])/2]
    if sword:
        # Put the held origin at the actual wooden grip midpoint, not the pommel.
        grip = [v for p, points, _ in primitives if doc['materials'][p['material']]['name'] == 'DarkWood' for v in points]
        center[1] = (min(v[1] for v in grip) + max(v[1] for v in grip)) / 2
    build = Builder()
    build.doc['asset']['generator'] = 'Edenvale pinned ZIP subset: source transforms baked, meters, grounded/grip origin'
    build.doc['materials'] = copy.deepcopy(doc['materials'])
    for material in build.doc['materials']:
        pbr = material.setdefault('pbrMetallicRoughness', {})
        metal = sword and 'steel' in material.get('name', '').lower()
        pbr['metallicFactor'] = 0.35 if metal else 0.0
        pbr['roughnessFactor'] = 0.5 if metal else 0.9
    output = []
    for primitive, points, normals in primitives:
        attrs = {'POSITION': build.add([tuple((v[i]-center[i])*ratio for i in range(3)) for v in points], 'VEC3', bounds=True),
                 'NORMAL': build.add([tuple(x / math.sqrt(sum(n*n for n in v)) for x in v) for v in normals], 'VEC3')}
        result = {'attributes': attrs, 'material': primitive['material'], 'mode': 4}
        if 'indices' in primitive:
            indices = accessor(doc, binary, primitive['indices'])
            result['indices'] = build.add(indices, 'SCALAR', 5125)
        output.append(result)
    build.doc['meshes'] = [{'name': 'ArchiveSelection', 'primitives': output}]
    build.doc['nodes'] = [{'name': 'SuppliedSword' if sword else 'SuppliedVillageProp', 'mesh': 0}]
    build.doc['scenes'] = [{'nodes': [0]}]
    build.doc['scene'] = 0
    return build.save()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    paths = subprocess.check_output(['git', 'ls-tree', '-r', '--name-only', SOURCE, 'models'], cwd=ROOT).decode().splitlines()
    archives = {}
    audit = {'source_revision': SOURCE, 'rights': 'User-supplied; no license/credit files found. Permissions must be confirmed before public distribution.', 'archives': []}
    for path in paths:
        if not path.endswith('.zip'):
            continue
        raw = subprocess.check_output(['git', 'show', SOURCE + ':' + path], cwd=ROOT)
        z = audit_zip(raw)
        archives[Path(path).name] = z
        licenses = [n for n in z.namelist() if any(w in n.lower() for w in ['license', 'readme', 'credit', 'copyright'])]
        audit['archives'].append({'path': path, 'sha256': sha(raw), 'bytes': len(raw), 'members': len(z.infolist()), 'expanded_bytes': sum(i.file_size for i in z.infolist()), 'crc': 'passed', 'license_files': licenses, 'files': z.namelist()})
    assert len(archives) == 8
    report = {'source_revision': SOURCE, 'rights': audit['rights'], 'operation': 'Source transforms baked; uniform meter scaling; base centered on ground except sword grip origin; matte material working copies. No new textures invented.', 'files': []}
    for output, (archive, member, height, footprint) in SELECTED.items():
        raw = archives[archive].read(member)
        data = prepare(raw, height, footprint, output == 'sword.glb')
        (OUT / output).write_bytes(data)
        report['files'].append({'file': output, 'archive': 'models/' + archive, 'member': member, 'source_sha256': sha(raw), 'output_sha256': sha(data), 'bytes': len(data), 'target_height': height, 'max_footprint': footprint})
    (OUT / 'PROVENANCE.json').write_text(json.dumps(report, indent=2) + '\n')
    (ROOT / 'docs/models/ARCHIVE_INTAKE.json').write_text(json.dumps(audit, indent=2) + '\n')
    print('Audited 8 archives; prepared', len(SELECTED), 'selected models')


if __name__ == '__main__':
    main()
