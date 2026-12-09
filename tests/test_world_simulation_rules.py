"""Bounded prototype tuning is not an approved production economy or fake civilisation."""
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class WorldSimulationRulesTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rules = json.loads((ROOT / 'assets/rules/world_simulation.json').read_text())
        cls.source = (ROOT / 'scripts/world_simulation.gd').read_text()

    def test_rules_are_explicitly_prototype_only(self):
        self.assertTrue(self.rules['prototype_only'])
        self.assertIn('NOT-LAUNCH', self.rules['version'])
        for key, value in self.rules.items():
            if key not in ['notes', 'version', 'prototype_only', 'prototype_pressure']:
                self.assertIs(type(value), int, key)
                self.assertGreater(value, 0, key)

    def test_local_runtime_never_calls_a_model_or_awards_faith(self):
        for token in ['HTTPRequest', 'HTTPClient', 'api_key', 'accept_judgment(', 'run.score', 'run.apply(']:
            self.assertNotIn(token, self.source)
        self.assertIn('pending_judge', self.source)
        self.assertNotIn('Age of Open Gates', self.source)

    def test_pressure_is_bounded_and_marked_prototype(self):
        pressure = self.rules['prototype_pressure']
        self.assertIn('PROTOTYPE', pressure['version'])
        self.assertGreater(pressure['max_attackers'], pressure['initial_attackers'])
        self.assertLessEqual(pressure['max_concurrent_attacks'], pressure['max_attackers'])
        self.assertGreater(pressure['attack_gap_seconds'], 0)

    def test_simulation_does_not_set_final_rulebook_values(self):
        base = json.loads((ROOT / 'assets/rules/era_foundation.json').read_text())
        for key in ['faith_prices', 'trait_scoring_rubric', 'world_advancement_triggers',
                    'post_achievement_threat_curve']:
            self.assertIsNone(base['unresolved'][key])
        eras = json.loads((ROOT / 'assets/rules/era_system.json').read_text())
        self.assertTrue(eras['prototype_enabled']['local_worker_resource_simulation'])
        self.assertFalse(eras['production_enabled']['autonomous_civilisation'])
        self.assertFalse(eras['production_enabled']['judge_era_naming'])

    def test_new_sites_use_reserved_clearings(self):
        layout = json.loads((ROOT / 'assets/world/forest_layout.json').read_text())
        centers = [entry['center'] for entry in layout['clearings']]
        for coordinate in [[34, -68], [-29, -48]]:
            self.assertIn(coordinate, centers)
        self.assertNotIn('tree_positions.clear', self.source)

    def test_simulator_and_guide_ship_without_test_fixtures(self):
        spec = importlib.util.spec_from_file_location('sim_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = set(module.runtime_files())
        for name in ['scripts/world_simulation.gd', 'assets/rules/world_simulation.json',
                     'docs/WORLD_SIMULATION.md']:
            self.assertIn(ROOT / name, files)
        self.assertNotIn(ROOT / 'tests/test_world_simulation.gd', files)
        self.assertFalse(any('models' == p.relative_to(ROOT).parts[0] for p in files))

    def test_engine_ci_covers_domain_and_real_scene(self):
        workflow = (ROOT / '.github/workflows/prototype.yml').read_text()
        self.assertIn('test_world_simulation test_product_a', workflow)
        self.assertRegex(workflow, r'for script in test_refuge_3d[^\n]*test_world_simulation_scene[^\n]*smoke_default')
        self.assertIn('demo-simulation.png', workflow)

    def test_scope_does_not_claim_unrestricted_invention_or_500_people(self):
        doc = (ROOT / 'docs/WORLD_SIMULATION.md').read_text()
        self.assertIn('45', doc)
        self.assertIn('Seven named adult workers', doc)
        self.assertIn('not fully emergent', doc)
        self.assertIn('not the approved final', doc)

    def test_capture_transport_has_integrity_metadata_and_notice_budget(self):
        workflow = (ROOT / '.github/workflows/prototype.yml').read_text()
        self.assertIn('simulation-preview-meta', workflow)
        self.assertIn('Publish remaining simulation capture chunks', workflow)
        self.assertIn('min(27000, len(encoded))', workflow)
        self.assertIn("hashlib.sha256(out.getvalue()).hexdigest()", workflow)
