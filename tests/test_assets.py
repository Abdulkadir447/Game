#!/usr/bin/env python3
"""Offline asset checks. Run: python3 -m unittest discover -s tests -p 'test_*.py'."""
import re
import unittest
import wave
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


class AssetTests(unittest.TestCase):
    def test_png_dimensions(self):
        expected = {
            'sprites/player_idle.png': (64, 48), 'sprites/player_run.png': (128, 48),
            'sprites/player_jump.png': (32, 48), 'sprites/slime.png': (64, 32),
            'sprites/rust_blade.png': (16, 24),
            'sprites/coin.png': (64, 16), 'sprites/flag.png': (32, 64),
            'tiles/tiles.png': (128, 128), 'background/sky.png': (1152, 648),
            'background/hills.png': (1600, 300), 'background/clouds.png': (1200, 200),
        }
        for name, size in expected.items():
            with self.subTest(name=name), Image.open(ROOT / 'assets' / name) as image:
                self.assertEqual(image.size, size)
                self.assertEqual(image.mode, 'RGBA')

    def test_run_frames_are_all_distinct(self):
        with Image.open(ROOT / 'assets/sprites/player_run.png') as image:
            frames = [image.crop((x * 32, 0, (x + 1) * 32, 48)).tobytes() for x in range(4)]
        self.assertEqual(len(set(frames)), 4)

    def test_sprite_transparency(self):
        for path in (ROOT / 'assets/sprites').glob('*.png'):
            with Image.open(path) as image:
                self.assertEqual(image.getpixel((0, 0))[3], 0, path.name)
                self.assertIsNotNone(image.getbbox())

    def test_wav_format_and_loop_duration(self):
        paths = list((ROOT / 'assets/audio').glob('*.wav'))
        self.assertEqual(len(paths), 7)
        for path in paths:
            with self.subTest(name=path.name), wave.open(str(path)) as audio:
                self.assertEqual(audio.getnchannels(), 1)
                self.assertEqual(audio.getsampwidth(), 2)
                self.assertEqual(audio.getframerate(), 22050)
                self.assertGreater(audio.getnframes(), 0)
                if path.stem == 'music_loop':
                    self.assertEqual(audio.getnframes(), 8 * 22050)

    def test_game_resource_paths_and_ids(self):
        paths = [ROOT / 'project.godot', ROOT / 'default_bus_layout.tres']
        for folder in ['scenes', 'scripts', 'autoload', 'assets']:
            paths.extend(p for p in (ROOT / folder).rglob('*') if p.suffix in ['.gd', '.tscn', '.tres'])
        for path in paths:
            text = path.read_text()
            for target in re.findall(r'res://([^"\n]+)', text):
                self.assertTrue((ROOT / target).exists(), f'{path}: {target}')
            for kind in ['ExtResource', 'SubResource']:
                declared = set(re.findall(r'\[' + ('ext' if kind == 'ExtResource' else 'sub') + r'_resource[^\n]*id="([^"]+)"', text))
                used = set(re.findall(kind + r'\("([^"]+)"\)', text))
                self.assertTrue(used <= declared, f'{path}: undefined {kind}: {used - declared}')

    def test_tiles_have_collision_and_atlas_pixels(self):
        text = (ROOT / 'assets/tiles/world_tileset.tres').read_text()
        self.assertIn('physics_layer_0/collision_layer = 1', text)
        with Image.open(ROOT / 'assets/tiles/tiles.png') as image:
            for x in range(4):
                self.assertIn(f'{x}:0/0/physics_layer_0/polygon_0/points', text)
                self.assertEqual(image.crop((x * 32, 0, x * 32 + 32, 32)).getchannel('A').getextrema(), (255, 255))

    def test_map_is_tile_aligned_and_jumps_are_feasible(self):
        text = (ROOT / 'scripts/level_builder.gd').read_text()
        rects = [tuple(float(v.strip().replace('GROUND_TOP', '600')) for v in match.split(','))
                 for match in re.findall(r'\bRect2\(([^)]+)\)', text) if len(match.split(',')) == 4]
        self.assertEqual(len(rects), 7)
        for x, y, w, h in rects:
            self.assertEqual(x % 32, 0)
            self.assertEqual((y - 24) % 32, 0)
            self.assertEqual(w % 32, 0)
            self.assertEqual(h % 32, 0)
        # Ballistic reach at target platform height, assuming a full-speed jump.
        for (x, y, w, _), (nx, ny, _, _) in zip(rects, rects[1:]):
            gap = nx - (x + w)
            discriminant = 520 ** 2 + 2 * 1200 * (ny - y)
            self.assertGreater(discriminant, 0)
            flight = (520 + discriminant ** 0.5) / 1200
            self.assertLess(gap + 24, 260 * flight)


if __name__ == '__main__':
    unittest.main()
