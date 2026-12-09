"""Offline reference-layout and package guards; collision/rendering tests are in Godot."""
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class ForestDataTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = json.loads((ROOT / 'assets/world/forest_layout.json').read_text())

    def test_layout_is_bounded_and_dense_by_design(self):
        self.assertEqual(self.data['schema'], 1)
        self.assertEqual(self.data['seed'], 731914)
        self.assertGreaterEqual(self.data['tree_budget'], 1000)
        self.assertLessEqual(self.data['tree_budget'], 3000)
        self.assertGreaterEqual(self.data['tree_spacing'], 3.0)
        self.assertGreater(self.data['tree_path_margin'], 0.8)
        self.assertEqual(self.data['chunk_size'], 24)

    def test_all_seven_routes_join_the_main_trail_network(self):
        routes = self.data['routes']
        self.assertEqual(len(routes), 7)
        reached = {0}
        vertices = [{tuple(point) for point in r['points']} for r in routes]
        while True:
            expanded = reached | {i for i in range(len(routes)) if any(vertices[i] & vertices[j] for j in reached)}
            if reached == expanded:
                break
            reached = expanded
        self.assertEqual(len(reached), len(routes), 'No isolated path islands')

    def test_clearings_preserve_existing_encounter_locations(self):
        centers = {tuple(c['center']) for c in self.data['clearings']}
        self.assertTrue({(-3, -31), (4, -43), (-4, -58), (3, -75)} <= centers)
        for clearing in self.data['clearings']:
            self.assertGreaterEqual(clearing['radius'], 6.0)
        self.assertIn('Woodcutters camp', {c['name'] for c in self.data['clearings']})
        self.assertIn('Herb glade', {c['name'] for c in self.data['clearings']})

    def test_authored_points_stay_within_the_playable_rectangle(self):
        x0, x1, z0, z1 = self.data['bounds']
        for route in self.data['routes']:
            self.assertGreaterEqual(route['width'], 2.0)
            for x, z in route['points']:
                self.assertTrue(x0 + 3 < x < x1 - 3)
                self.assertTrue(z0 + 3 < z < z1 - 3)

    def test_reference_is_preserved_but_not_in_game_assets(self):
        path = ROOT / 'docs/reference/forest-template.jpg'
        self.assertTrue(path.exists())
        self.assertGreater(path.stat().st_size, 1000)
        self.assertFalse((ROOT / 'assets/world/forest-template.jpg').exists())

    def test_shared_layout_ships_but_reference_and_tests_do_not(self):
        spec = importlib.util.spec_from_file_location('forest_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = list(module.runtime_files())
        self.assertIn(ROOT / 'assets/world/forest_layout.json', files)
        self.assertIn(ROOT / 'scripts/dense_forest.gd', files)
        self.assertNotIn(ROOT / 'docs/reference/forest-template.jpg', files)
        self.assertNotIn(ROOT / 'tests/test_forest_layout.gd', files)
