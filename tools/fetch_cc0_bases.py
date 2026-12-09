#!/usr/bin/env python3
"""Fetch pinned reference bases through GitHub API, with per-file checksums.

Only assets/licence notices are copied, not GPL addon code. Reference-only:
these meshes are not automatically imported into the PG runtime.
"""
import base64
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCES = [
    ('makehumancommunity/mpfb2', '3dd4b202ab5c2f1ac47e391d89302e0258ca3803', [
        ('src/mpfb/data/3dobjs/base.obj', 'mpfb/base.obj'),
        ('LICENSE.ASSETS.md', 'mpfb/LICENSE.ASSETS.md'),
        ('LICENSE.CODE.md', 'mpfb/LICENSE.CODE.md'),
        ('LICENSE.md', 'mpfb/LICENSE.md')]),
    ('doodersrage/castcut', 'f6b89a513ee1280d15d5927e2e8b18d85ed5c51f', [
        ('public/pose-3d/body-female.glb', 'blender-studio-derived/body-female.glb'),
        ('public/pose-3d/body-male.glb', 'blender-studio-derived/body-male.glb'),
        ('public/pose-3d/LICENSE.md', 'blender-studio-derived/LICENSE.md')]),
]


def fetch():
    rows = []
    for repo, commit, files in SOURCES:
        tree = json.loads(subprocess.check_output(['gh', 'api', f'repos/{repo}/git/trees/{commit}?recursive=1']))
        entries = {e['path']: e for e in tree['tree']}
        for source, destination in files:
            entry = entries[source]
            blob = json.loads(subprocess.check_output(['gh', 'api', f'repos/{repo}/git/blobs/{entry["sha"]}']))
            data = base64.b64decode(blob['content'])
            assert len(data) == entry['size']
            assert hashlib.sha1(f'blob {len(data)}\0'.encode() + data).hexdigest() == entry['sha']
            path = ROOT / 'reference_assets/humans' / destination
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            rows.append({'path': str(path.relative_to(ROOT)), 'source': f'https://github.com/{repo}/blob/{commit}/{source}',
                         'commit': commit, 'git_blob': entry['sha'], 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest(),
                         'retrieved_date': '2026-12-03', 'runtime_use': False})
    out = ROOT / 'reference_assets/humans/manifest.json'
    out.write_text(json.dumps(rows, indent=2) + '\n')
    print(f'Fetched {len(rows)} pinned files; reference only, not runtime assets.')


if __name__ == '__main__':
    fetch()
