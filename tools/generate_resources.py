#!/usr/bin/env python3
"""Build Godot 4.3 text resources without requiring the editor.

SpriteFrames follow godot-animation; TileSet follows godot-tilemap.
Tile placement is handled by TileMapLayer.set_cell(), never encoded manually.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def make_frames(name, animations):
    textures = list(dict.fromkeys(a[1] for a in animations))
    count = sum(a[2] for a in animations)
    lines = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(textures) + count} format=3]', '']
    for i, path in enumerate(textures):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/{path}.png" id="{i + 1}"]')
    entries = []
    for anim, path, frames, width, height, fps, loop in animations:
        refs = []
        for i in range(frames):
            identifier = f'{anim}_{i}'
            lines.extend(['', f'[sub_resource type="AtlasTexture" id="{identifier}"]',
                          f'atlas = ExtResource("{textures.index(path) + 1}")',
                          f'region = Rect2({i * width}, 0, {width}, {height})'])
            refs.append('{"duration": 1.0, "texture": SubResource("' + identifier + '")}')
        entries.append('{\n"frames": [' + ', '.join(refs) + '],\n' +
                       f'"loop": {str(loop).lower()},\n"name": &"{anim}",\n"speed": {fps}\n' + '}')
    lines.extend(['', '[resource]', 'animations = [' + ',\n'.join(entries) + ']', ''])
    (ROOT / f'assets/sprites/{name}_frames.tres').write_text('\n'.join(lines))


def main():
    make_frames('player', [
        ('idle', 'player_idle', 2, 32, 48, 4.0, True),
        ('run', 'player_run', 4, 32, 48, 10.0, True),
        ('jump', 'player_jump', 1, 32, 48, 1.0, False),
    ])
    make_frames('slime', [('crawl', 'slime', 2, 32, 32, 3.0, True)])
    make_frames('coin', [('spin', 'coin', 4, 16, 16, 8.0, True)])
    lines = ['[gd_resource type="TileSet" load_steps=3 format=3]', '',
             '[ext_resource type="Texture2D" path="res://assets/tiles/tiles.png" id="1"]', '',
             '[sub_resource type="TileSetAtlasSource" id="Atlas"]',
             'texture = ExtResource("1")', 'texture_region_size = Vector2i(32, 32)']
    for x in range(4):
        lines.extend([f'{x}:0/0 = 0', f'{x}:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)'])
    lines.extend(['', '[resource]', 'tile_size = Vector2i(32, 32)',
                  'physics_layer_0/collision_layer = 1', 'physics_layer_0/collision_mask = 0',
                  'sources/0 = SubResource("Atlas")', ''])
    (ROOT / 'assets/tiles/world_tileset.tres').write_text('\n'.join(lines))
    print('Generated SpriteFrames (player/slime/coin) and collidable world TileSet.')


if __name__ == '__main__':
    main()
