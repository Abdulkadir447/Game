"""Section A decisions, honest completion reporting and clean package guards."""
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class ProductARulesTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec = json.loads((ROOT / 'assets/rules/product_a.json').read_text())

    def test_only_supplied_sections_are_defined(self):
        self.assertEqual(self.spec['received_sections'], ['A', 'B'])
        self.assertEqual(self.spec['rules_authority'], 'assets/rules/rulebook_v1.json')
        self.assertIn('approved_rulebook_v1_memos', self.spec['additional_design_sources'])
        self.assertEqual(set(self.spec['items']), {f'A{i}' for i in range(1, 13)})
        self.assertTrue(all(i['implemented'] and i['remaining'] for i in self.spec['items'].values()))

    def test_user_clarifications_override_old_ambiguities(self):
        d = self.spec['decisions']
        self.assertEqual(d['role_selection'], 'every_new_body_including_same_era')
        self.assertEqual(d['death_judge'], 'qualified_hosted_production_demo_local_after_cutoff')
        self.assertTrue(d['full_loop_requires_internet'])
        self.assertIn('assistant_acquired_cc0_reference_bases', d['human_visuals'])
        self.assertEqual(d['demo_local_cutoff'], '2026-12-23')
        self.assertEqual(d['camera'], 'first_person_only')
        self.assertEqual(d['rating'], 'PG')
        era = json.loads((ROOT / 'assets/rules/era_foundation.json').read_text())
        self.assertTrue(era['confirmed']['role_selection_every_body'])
        self.assertTrue(era['judge']['required_for_full_loop'])
        self.assertNotIn('same_era_role_reselection', era['unresolved'])

    def test_no_fabricated_chance_population_or_full_open_world_claim(self):
        self.assertEqual(self.spec['decisions']['initial_authored_character_target'], 500)
        self.assertTrue(all(v is None for v in self.spec['unconfigured'].values()))
        self.assertEqual(self.spec['items']['A1']['status'], 'partial')
        self.assertEqual(self.spec['items']['A9']['status'], 'partial_reference_assets_acquired')
        self.assertEqual(self.spec['items']['A11']['status'], 'partial')

    def test_package_ships_product_state_and_guide_not_fixtures(self):
        spec = importlib.util.spec_from_file_location('product_a_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = set(module.runtime_files())
        for name in ['scripts/academy_start.gd', 'scripts/character_roster.gd',
                     'assets/rules/product_a.json', 'docs/PRODUCT_A.md']:
            self.assertIn(ROOT / name, files)
        self.assertNotIn(ROOT / 'tests/test_product_a.gd', files)
        self.assertFalse(any('/tests/' in str(p) for p in files))
