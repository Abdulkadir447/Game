"""Design decisions are explicit; TBDs must never turn into hidden game defaults."""
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class EraRulesTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rules = json.loads((ROOT / 'assets/rules/era_foundation.json').read_text())

    def test_established_name_engine_and_nonnegotiables(self):
        game = self.rules['game']
        self.assertEqual(game['name'], 'Edenvale')
        self.assertEqual(game['engine'], 'Godot 4.3')
        self.assertEqual(game['perspective'], 'first_person')
        self.assertEqual(game['rating'], 'PG')
        self.assertFalse(self.rules['confirmed']['npc_soul_recognition'])
        self.assertTrue(self.rules['confirmed']['faith_players_only'])

    def test_user_clarifications_are_recorded_without_changing_camera(self):
        self.assertTrue(self.rules['confirmed']['ordinary_coins_exist'])
        self.assertTrue(self.rules['confirmed']['rebirth_uses_current_world_era'])
        self.assertTrue(self.rules['confirmed']['world_advances_without_player'])
        self.assertTrue(self.rules['confirmed']['era_crossing_requires_death'])
        self.assertTrue(self.rules['confirmed']['judge_is_external_observer_not_camera'])
        self.assertEqual(self.rules['roles'], ['hero', 'villain', 'extra'])
        self.assertTrue(self.rules['confirmed']['all_roles_may_buy_cheats'])

    def test_no_invented_numbers_traits_or_eras(self):
        self.assertTrue(self.rules['unresolved'])
        self.assertTrue(all(value is None for value in self.rules['unresolved'].values()))
        self.assertEqual(self.rules['status'], 'awaiting_user_rulebook_values')
        self.assertTrue(self.rules['confirmed']['positive_faith_expires_on_rebirth'])
        self.assertTrue(self.rules['confirmed']['negative_faith_is_debt'])

    def test_openrouter_is_planned_without_calls_or_secrets(self):
        judge = self.rules['judge']
        self.assertEqual(judge['provider'], 'openrouter')
        self.assertTrue(judge['free_model_requested'])
        self.assertIsNone(judge['model_id'])
        self.assertFalse(judge['network_enabled'])
        self.assertNotIn('api_key', judge)
        source = (ROOT / 'scripts/judge_contract.gd').read_text()
        self.assertNotIn('HTTPRequest.new', source)
        self.assertNotIn('HTTPClient.new', source)
        self.assertNotIn('api_key', source)

    def test_clean_package_contains_foundation_but_not_test_rules(self):
        spec = importlib.util.spec_from_file_location('era_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = set(module.runtime_files())
        for name in ['scripts/era_ledger.gd', 'scripts/judge_contract.gd',
                     'assets/rules/era_foundation.json', 'docs/SYSTEMS_RULEBOOK.md']:
            self.assertIn(ROOT / name, files)
        self.assertNotIn(ROOT / 'tests/test_era_foundation.gd', files)
        self.assertFalse(any(p.suffix == '.zip' for p in files))
