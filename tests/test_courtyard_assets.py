"""Offline 2D delivery checks. Engine behavior is tested separately in GDScript."""
import ast
import importlib.util
from pathlib import Path
import re
import tempfile
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


class CourtyardAssetTests(unittest.TestCase):
    def test_original_npcs_are_distinct_rgba_silhouettes(self):
        pixels = []
        for name in ['mira', 'tavi', 'orin']:
            with Image.open(ROOT / f'assets/courtyard/{name}.png') as image:
                self.assertEqual(image.size, (20, 28))
                self.assertEqual(image.mode, 'RGBA')
                self.assertEqual(image.getchannel('A').getextrema(), (0, 255))
                pixels.append(image.tobytes())
        self.assertEqual(len(set(pixels)), 3)

    def test_original_art_rebuild_is_exact(self):
        spec = importlib.util.spec_from_file_location('courtyard_art', ROOT / 'tools/make_courtyard_art.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        with tempfile.TemporaryDirectory() as temp:
            module.ROOT = Path(temp)
            module.build()
            for path in module.ROOT.glob('*.png'):
                self.assertEqual(path.read_bytes(), (ROOT / 'assets/courtyard' / path.name).read_bytes())

    def test_shipped_rulebook_matches_visible_tuning(self):
        model = (ROOT / 'scripts/life_run.gd').read_text()
        rules = ast.literal_eval(re.search(r'const RULES: Dictionary = (\{[^\n]+\})', model).group(1))
        self.assertEqual(rules, {'share': 3, 'steal': -4, 'study': 2, 'beacon': 5, 'guard': 1, 'empty_life': -2})
        costs = ast.literal_eval(re.search(r'const BODIES: Dictionary = (\{[^\n]+\})', model).group(1))
        self.assertEqual(costs, {'wanderer': 0, 'artisan': 3, 'noble': 7})
        self.assertIn('run/main_scene="res://scenes/LifeCourtyard.tscn"', (ROOT / 'project.godot').read_text())
        for name in ['life_run', 'life_courtyard', 'life_hud']:
            source = (ROOT / 'scripts' / (name + '.gd')).read_text()
            self.assertNotIn('HTTPRequest.new', source)
            self.assertNotIn('api_key', source)


if __name__ == '__main__':
    unittest.main()
