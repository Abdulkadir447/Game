"""Section B decisions, explicitly not production balance or a hidden era ladder."""
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class EraSystemRulesTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rules = json.loads((ROOT / 'assets/rules/era_system.json').read_text())

    def test_achievement_and_player_death_are_both_required(self):
        self.assertEqual(self.rules['decisions']['world_era_gate'],
                         'qualifying_player_or_npc_achievement_then_current_player_body_death')
        self.assertEqual(self.rules['decisions']['death_without_achievement'], 'same_era_new_body')
        base = json.loads((ROOT / 'assets/rules/era_foundation.json').read_text())
        self.assertTrue(base['confirmed']['world_era_waits_for_current_player_death'])
        self.assertTrue(base['confirmed']['npc_achievement_can_prepare_transition'])

    def test_emergent_not_direct_or_hidden_ladder(self):
        decisions = self.rules['decisions']
        self.assertFalse(decisions['next_era_direct_selection'])
        self.assertTrue(decisions['indirect_influence'])
        self.assertEqual(decisions['discovery'], 'fully_emergent_from_world_player_npc_events')
        self.assertFalse(decisions['fixed_era_name_list'])
        self.assertFalse(decisions['fixed_era_count'])
        source = (ROOT / 'scripts/era_ledger.gd').read_text()
        self.assertNotIn('func advance_world(', source)

    def test_tactical_ai_not_ml_or_forced_death(self):
        decisions = self.rules['decisions']
        self.assertEqual(decisions['hostility'], 'tactical_encounter_director_not_live_ml')
        self.assertFalse(decisions['forced_death'])
        self.assertFalse(decisions['npc_soul_recognition'])
        self.assertEqual(decisions['presentation'], 'PG')
        source = (ROOT / 'scripts/ambush_director.gd').read_text()
        self.assertNotIn('HTTPRequest', source)
        self.assertNotIn('_hurt_player', source)

    def test_no_unapproved_launch_values_or_live_simulation_claims(self):
        self.assertTrue(all(value is None for value in self.rules['unconfigured'].values()))
        self.assertTrue(all(value is False for value in self.rules['production_enabled'].values()))

    def test_legacy_save_boundary_explicit(self):
        self.assertEqual(self.rules['save']['foundation_schema'], 2)
        self.assertEqual(self.rules['save']['foundation_schema_1'], 'refuse_requires_explicit_migration')
        self.assertEqual(self.rules['save']['legacy_village_checkpoint'], 'unchanged')

    def test_clean_package_includes_docs_and_domains_not_test_fixtures(self):
        spec = importlib.util.spec_from_file_location('b_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = set(module.runtime_files())
        for path in ['scripts/era_progression.gd', 'scripts/ambush_director.gd',
                     'assets/rules/era_system.json', 'docs/ERA_SYSTEM.md']:
            self.assertIn(ROOT / path, files)
        self.assertNotIn(ROOT / 'tests/test_era_system.gd', files)

    def test_judge_naming_is_selected_but_not_claimed_live(self):
        docs = (ROOT / 'docs/ERA_SYSTEM.md').read_text()
        self.assertEqual(self.rules['decisions']['era_naming'],
                         'judge_names_each_era_from_world_history')
        self.assertFalse(self.rules['production_enabled']['judge_era_naming'])
        self.assertIn('not yet implemented', docs)
        self.assertIn('superseded', docs)
        self.assertNotIn('Proposal: 12', docs)
        self.assertNotIn('Age of Open Gates', (ROOT / 'scripts/era_progression.gd').read_text())
        for index in range(1, 18):
            self.assertIn(f'| B{index} ', docs)
