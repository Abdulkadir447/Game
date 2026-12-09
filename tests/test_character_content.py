"""User source preservation, deterministic profile content, and unapproved review boundary."""
import collections
import hashlib
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
CONTENT = ROOT / 'assets/characters'


class CharacterContentTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalogue = json.loads((CONTENT / 'trait_catalogue.json').read_text())
        cls.roster = json.loads((CONTENT / 'initial_roster.json').read_text())
        cls.config = json.loads((ROOT / 'assets/rules/character_creation.json').read_text())

    def test_every_number_preserved_without_deduplication(self):
        traits = self.catalogue['traits']
        source = (CONTENT / 'traits.user.txt').read_text().splitlines()
        self.assertEqual(len(traits), 1000)
        self.assertEqual([t['source_index'] for t in traits], list(range(1, 1001)))
        self.assertEqual([t['id'] for t in traits], [f'trait_{i:04}' for i in range(1, 1001)])
        self.assertEqual([t['label'] for t in traits], source)
        self.assertEqual(len(set(source)), 984)
        self.assertEqual(self.catalogue['source_sha256'], hashlib.sha256((CONTENT / 'traits.user.txt').read_bytes()).hexdigest())

    def test_source_block_anchors_and_multiword_entries(self):
        labels = [t['label'] for t in self.catalogue['traits']]
        self.assertEqual(labels[::100], ['honest', 'courteous', 'conscientious', 'forthright', 'veracious',
                                         'guileless', 'truth-loving', 'truth-telling', 'honest-minded', 'honest-hearted'])
        self.assertEqual(labels[680], 'socially adept')
        self.assertEqual(labels[730], 'on schedule')
        self.assertEqual(labels[744], 'bona fide')
        self.assertEqual(labels[999], 'fickle-hearted')
        self.assertEqual(collections.Counter(labels)['loyal-hearted'], 2)

    def test_no_hidden_morality_or_prices(self):
        self.assertIsNone(self.catalogue['scoring_weights'])
        self.assertFalse(self.catalogue['semantic_rules_approved'])
        self.assertIsNone(self.config['faith_weights'])
        self.assertIsNone(self.config['semantic_opposite_pairs'])
        self.assertFalse(self.config['automatic_moral_classification'])
        self.assertFalse(self.config['review_policy']['approved'])
        for trait in self.catalogue['traits']:
            self.assertEqual(set(trait), {'id', 'source_index', 'label'})

    def test_review_draft_is_concrete_but_not_approved(self):
        policy = self.config['review_policy']
        self.assertFalse(policy['approved'])
        self.assertEqual([c['id'] for c in policy['criteria']], [f'D{i}' for i in range(1, 9)])
        self.assertTrue(all(c['rule'] for c in policy['criteria']))
        self.assertTrue((ROOT / self.config['review_draft_document']).exists())

    def test_500_named_persistent_profiles_not_fixture_slots(self):
        people = self.roster['profiles']
        self.assertEqual(len(people), 500)
        self.assertEqual(len({p['id'] for p in people}), 500)
        self.assertEqual(len({p['name'] for p in people}), 500)
        self.assertEqual(sum(p['content_state'] == 'generated' for p in people), 491)
        self.assertEqual(sum(p['content_state'] == 'authored' for p in people), 9)
        self.assertFalse(self.roster['unique_models'])
        self.assertFalse(self.roster['trained_npc_models'])
        for p in people:
            self.assertTrue(p['biography'] and p['goals'] and p['schedule'] and p['relationships'])
            self.assertNotIn('Synthetic fixture', p['name'])

    def test_all_traits_referenced_and_relationships_resolve(self):
        ids = {p['id'] for p in self.roster['profiles']}
        used = set()
        digest = hashlib.sha256((CONTENT / 'trait_catalogue.json').read_bytes()).hexdigest()
        for person in self.roster['profiles']:
            self.assertEqual(person['trait_catalogue_hash'], digest)
            for item in person['traits']:
                used.add(item['trait_id'])
                self.assertTrue(item['context'])
            for relationship in person['relationships']:
                self.assertIn(relationship['entity_id'], ids)
                self.assertNotEqual(relationship['entity_id'], person['id'])
        self.assertEqual(used, {t['id'] for t in self.catalogue['traits']})

    def test_existing_children_and_identity_preserved(self):
        people = {p['id']: p for p in self.roster['profiles']}
        self.assertEqual(people['Nia']['age'], 11)
        self.assertEqual(people['Ben']['appearance']['kind'], 'child')
        self.assertEqual(people['Nia']['occupation'], 'student')
        self.assertEqual(people['Orin']['appearance']['kind'], 'elder')
        self.assertTrue(all(p['age'] >= 18 for p in people.values() if p['content_state'] == 'generated'))

    def test_content_generator_reproduces_checked_in_files(self):
        spec = importlib.util.spec_from_file_location('character_generator', ROOT / 'tools/build_character_content.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        catalogue, roster = module.build()
        self.assertEqual(catalogue, self.catalogue)
        self.assertEqual(roster, self.roster)

    def test_runtime_package_includes_content_and_forms_not_tests(self):
        spec = importlib.util.spec_from_file_location('character_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = set(module.runtime_files())
        for name in ['scripts/character_creator.gd', 'scripts/trait_catalogue.gd',
                     'scripts/character_creator_panel.gd', 'scripts/character_directory_panel.gd',
                     'assets/characters/trait_catalogue.json', 'assets/characters/initial_roster.json']:
            self.assertIn(ROOT / name, files)
        self.assertNotIn(ROOT / 'tests/test_character_creation.gd', files)

    def test_all_profile_placements_use_existing_clearing_space(self):
        for person in self.roster['profiles']:
            if person['content_state'] != 'generated':
                continue
            x, _, z = person['position']
            home = person['home']
            cx, cz, radius = {'linden': (0, 8, 7), 'woodcutters': (34, -68, 8), 'herb_glade': (-29, -48, 6)}[home]
            self.assertLessEqual((x - cx) ** 2 + (z - cz) ** 2, radius ** 2)
