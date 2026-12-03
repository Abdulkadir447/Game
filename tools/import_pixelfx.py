#!/usr/bin/env python3
"""Bake three pinned pixelfx effects into native-resolution Godot SpriteFrames.

Usage: python tools/import_pixelfx.py /path/to/pixelfx-checkout
Requires Node >=18 and Pillow for authoring ONLY. Never downloads or runs npm.
The external checkout must be the reviewed revision. No JS runs in the game.
"""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
REVISION = '5294518ce7c72e48b6100a744596e0acf57f2826'
EFFECTS = {'slash': ('melee/sword-slash', 50),
           'pickup': ('pickups/collect-burst', 20),
           'impact': ('impacts/blunt-hit', 40)}


def build(source):
    revision = subprocess.check_output(['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True).strip()
    if revision != REVISION:
        raise ValueError(f'Expected pinned pixelfx {REVISION}, got {revision}')
    # A matching HEAD alone does not establish that the renderer is unchanged.
    if subprocess.check_output(['git', '-C', str(source), 'status', '--porcelain', '--untracked-files=no'], text=True).strip():
        raise ValueError('Use an unmodified upstream checkout')
    output = ROOT / 'assets/vfx/pixelfx'
    output.mkdir(parents=True, exist_ok=True)
    records = {}
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['node', str(source / 'tools/render.mjs'),
                        *(item[0] for item in EFFECTS.values()), '--sheet', '--no-actor',
                        '--seed', '447', '--fps', '20', '--out', tmp], check=True)
        for name, (effect, playback_fps) in EFFECTS.items():
            stem = effect.split('/')[-1]
            folder = Path(tmp) / effect
            info = json.loads((folder / (stem + '.json')).read_text())
            frames = info['frames']
            meta = info['meta']['pixelfx']
            with Image.open(folder / (stem + '.png')) as image:
                # Bake the half-size pixel grid. Runtime nodes stay scale=1.
                image.resize((image.width // 2, image.height // 2), Image.Resampling.NEAREST).save(output / (name + '.png'))
            count = len(frames)
            lines = [f'[gd_resource type="SpriteFrames" load_steps={count + 2} format=3]', '',
                     f'[ext_resource type="Texture2D" path="res://assets/vfx/pixelfx/{name}.png" id="1"]', '']
            for index, entry in enumerate(frames):
                rect = entry['frame']
                assert all(rect[key] % 2 == 0 for key in ['x', 'y', 'w', 'h'])
                region = ', '.join(str(rect[key] // 2) for key in ['x', 'y', 'w', 'h'])
                lines += [f'[sub_resource type="AtlasTexture" id="Frame{index}"]',
                          'atlas = ExtResource("1")', f'region = Rect2({region})', '']
            lines += ['[resource]', 'animations = [{', '"frames": [']
            lines += [f'{{"duration": 1.0, "texture": SubResource("Frame{i}")}}' + (',' if i < count - 1 else '') for i in range(count)]
            lines += [f'], "loop": false, "name": &"play", "speed": {float(playback_fps)}', '}]', '']
            (output / (name + '_frames.tres')).write_text('\n'.join(lines))
            records[name] = {'effect': effect, 'frame_count': count,
                             'frame_size': [v // 2 for v in meta['frameSize']],
                             'pivot': [v // 2 for v in meta['pivot']],
                             'source_fps': 20, 'playback_fps': playback_fps,
                             'png_sha256': hashlib.sha256((output / (name + '.png')).read_bytes()).hexdigest()}
    for notice in ['LICENSE', 'NOTICE.md']:
        shutil.copyfile(source / notice, output / notice)
    (output / 'UPSTREAM.json').write_text(json.dumps({
        'repository': 'https://github.com/patch-gg/pixelfx', 'commit': REVISION,
        'license': 'MIT; see LICENSE and NOTICE.md, not covered by assets/LICENSE.txt',
        'render': {'seed': 447, 'fps': 20, 'actor': False, 'resize': 'half, nearest'},
        'effects': records,
    }, indent=2) + '\n')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    build(Path(sys.argv[1]).resolve())
