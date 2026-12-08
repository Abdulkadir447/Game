#!/usr/bin/env python3
"""Read-only GLB intake audit. Reads local files or pinned Git blobs, no import/execution.

No Blender/Godot dependency; source assets are never rewritten. The audit is not
an engine import, visual review, skin-weight inspection, or license clearance.
"""
import argparse
import collections
import hashlib
import json
from pathlib import Path, PurePosixPath
import struct
import subprocess
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]


def parse_glb(data):
    if len(data) < 20:
        raise ValueError('Truncated GLB header')
    magic, version, length = struct.unpack_from('<4sII', data)
    if magic != b'glTF' or version != 2 or length != len(data):
        raise ValueError('Invalid GLB 2 header or declared length')
    chunks, offset = [], 12
    while offset < length:
        if offset + 8 > length:
            raise ValueError('Truncated chunk header')
        size, kind = struct.unpack_from('<II', data, offset)
        offset += 8
        if size % 4 or offset + size > length:
            raise ValueError('Invalid chunk bounds/alignment')
        chunks.append((kind, data[offset:offset + size]))
        offset += size
    if not chunks or chunks[0][0] != 0x4E4F534A:
        raise ValueError('First chunk must be JSON')
    doc = json.loads(chunks[0][1])
    return doc, sum(len(body) for kind, body in chunks if kind == 0x004E4942)


def inspect(path, data, available):
    doc, binary_size = parse_glb(data)
    accessors = doc.get('accessors', [])
    primitives = [p for mesh in doc.get('meshes', []) for p in mesh['primitives']]
    images = doc.get('images', [])
    external, missing, unsafe = [], [], []
    for resource in images + doc.get('buffers', []):
        uri = resource.get('uri')
        if not uri or uri.startswith('data:'):
            continue
        external.append(uri)
        decoded = unquote(uri)
        target = PurePosixPath(decoded)
        if urlsplit(decoded).scheme or target.is_absolute() or '..' in target.parts or '\\' in decoded:
            unsafe.append(uri)
        elif str(PurePosixPath(path).parent / target) not in available:
            missing.append(uri)
    materials = []
    for material in doc.get('materials', []):
        pbr = material.get('pbrMetallicRoughness', {})
        materials.append({
            'name': material.get('name', ''),
            'base_color_factor': pbr.get('baseColorFactor', [1, 1, 1, 1]),
            'base_color_texture': 'baseColorTexture' in pbr,
            'metallic': pbr.get('metallicFactor', 1),
            'roughness': pbr.get('roughnessFactor', 1),
            'alpha_mode': material.get('alphaMode', 'OPAQUE'),
        })
    skins = doc.get('skins', [])
    clips = []
    for animation in doc.get('animations', []):
        times = [accessors[s['input']] for s in animation.get('samplers', [])]
        clips.append({'name': animation.get('name', ''), 'channels': len(animation.get('channels', [])),
                      'duration_seconds_from_accessor_bounds': max((a.get('max', [0])[0] for a in times), default=0) - min((a.get('min', [0])[0] for a in times), default=0)})
    texture_refs = sum(m['base_color_texture'] for m in materials)
    if missing or unsafe:
        appearance = 'unresolved-external-resource'
    elif images:
        appearance = 'images-present'
    elif materials and any(m['name'] not in ['', 'DefaultMaterial', 'Material'] for m in materials):
        appearance = 'named-color-materials-no-images'
    else:
        appearance = 'generic-material-review-needed'
    triangle_count = 0
    for p in primitives:
        count = accessors[p['indices']]['count'] if 'indices' in p else accessors[p['attributes']['POSITION']]['count']
        if p.get('mode', 4) == 4:
            triangle_count += count // 3
        elif p.get('mode', 4) in [5, 6]:
            triangle_count += max(0, count - 2)
    return {
        'path': path, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest(),
        'generator': doc.get('asset', {}).get('generator', ''),
        'meshes': len(doc.get('meshes', [])), 'primitives': len(primitives),
        'triangles_before_instancing': triangle_count,
        'skins': len(skins), 'joint_counts': [len(s.get('joints', [])) for s in skins],
        'weighted_primitives': sum('JOINTS_0' in p['attributes'] and 'WEIGHTS_0' in p['attributes'] for p in primitives),
        'clips': clips, 'materials': materials,
        'images': len(images), 'embedded_images': sum('bufferView' in im or im.get('uri', '').startswith('data:') for im in images),
        'base_color_texture_materials': texture_refs,
        'uv_primitives': sum('TEXCOORD_0' in p['attributes'] for p in primitives),
        'vertex_color_primitives': sum('COLOR_0' in p['attributes'] for p in primitives),
        'external_uris': external, 'missing_external_uris': missing, 'unsafe_external_uris_not_fetched': unsafe,
        'required_extensions': doc.get('extensionsRequired', []),
        'binary_chunk_bytes': binary_size, 'appearance_classification': appearance,
    }


def audit(revision):
    commit = subprocess.check_output(['git', 'rev-parse', '--verify', revision + '^{commit}'], cwd=ROOT, text=True).strip()
    listing = subprocess.check_output(['git', 'ls-tree', '-rzl', commit, '--', 'models'], cwd=ROOT)
    records = []
    for record in listing.split(b'\0'):
        if record:
            meta, path = record.split(b'\t', 1)
            mode, kind, sha, size = meta.decode().split()
            records.append((path.decode(), sha, int(size)))
    available = {path for path, _, _ in records}
    results, errors = [], []
    for path, sha, size in records:
        if not path.lower().endswith('.glb'):
            continue
        if size > 32 * 1024 * 1024:
            errors.append({'path': path, 'error': 'Exceeds 32 MiB per-file audit limit'})
            continue
        data = subprocess.check_output(['git', 'cat-file', 'blob', sha], cwd=ROOT)
        try:
            result = inspect(path, data, available)
            result['git_blob_sha'] = sha
            results.append(result)
        except (ValueError, IndexError, KeyError, struct.error) as error:
            errors.append({'path': path, 'error': str(error)})
    by_sha = collections.defaultdict(list)
    for path, sha, _ in records:
        by_sha[sha].append(path)
    return {'schema': 1, 'source_commit': commit,
            'scope': 'Read-only metadata audit of pinned Git blobs; no 182 MB source checkout, engine import or source modification.',
            'summary': {'files': len(records), 'total_bytes': sum(size for _, _, size in records),
                        'extensions': dict(collections.Counter(PurePosixPath(p).suffix.lower() for p, _, _ in records)),
                        'valid_glb_headers_and_json': len(results), 'glb_errors': len(errors),
                        'with_skins': sum(r['skins'] > 0 for r in results),
                        'with_animation_clips': sum(bool(r['clips']) for r in results),
                        'appearance': dict(collections.Counter(r['appearance_classification'] for r in results)),
                        'missing_external_resources': sum(bool(r['missing_external_uris']) for r in results)},
            'identical_file_groups': [paths for paths in by_sha.values() if len(paths) > 1],
            'assets': results, 'errors': errors,
            'limits': ['Metadata only: no guarantee of Godot/Blender compatibility, visual quality or animation deformation.',
                       'No image file is not the same as no appearance; glTF factors and vertex colors can be intentional.',
                       'No asset license/author documentation was supplied in models; obtain provenance before release.',
                       'Existing rigs/clips are detected, not newly created or visually approved.']}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--ref', required=True, help='Commit/ref to inspect, resolved to an immutable commit')
    parser.add_argument('--output', default='docs/models/intake.json')
    args = parser.parse_args()
    report = audit(args.ref)
    path = ROOT / args.output
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(report['summary'], indent=2))
    return 1 if report['errors'] else 0


if __name__ == '__main__':
    raise SystemExit(main())
