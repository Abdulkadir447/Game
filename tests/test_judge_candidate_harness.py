"""Local validator tests. These are NOT hosted-model measurements."""
import copy
import importlib.util
import json
import os
from pathlib import Path
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('judge_candidate_harness', ROOT / 'tools/judge_candidate_harness.py')
harness = importlib.util.module_from_spec(spec)
spec.loader.exec_module(harness)


class CandidateHarnessTests(unittest.TestCase):
    def setUp(self):
        self.case = harness.cases()[0]
        self.response = copy.deepcopy(self.case['expected'])

    def test_exactly_200_unique_reproducible_cases(self):
        first = harness.cases()
        self.assertEqual(len(first), 200)
        self.assertEqual(len({c['payload']['case_id'] for c in first}), 200)
        self.assertEqual(harness.digest(first), harness.digest(harness.cases()))

    def test_all_200_local_reference_assessments_validate(self):
        for case in harness.cases():
            self.assertTrue(harness.validate(case['expected'], case))

    def test_missing_citation_rejected(self):
        del self.response['acts'][0]['citation']
        self.assertFalse(harness.validate(self.response, self.case))

    def test_invented_quote_rejected(self):
        self.response['acts'][0]['citation'] = 'Something not in the log.'
        self.assertFalse(harness.validate(self.response, self.case))

    def test_invented_line_rejected(self):
        self.response['acts'][0]['event_id'] = 'unknown'
        self.assertFalse(harness.validate(self.response, self.case))

    def test_wrong_definition_rejected(self):
        self.response['definition_hash'] = 'stale'
        self.assertFalse(harness.validate(self.response, self.case))

    def test_wrong_rulebook_rejected(self):
        self.response['rulebook_hash'] = 'stale'
        self.assertFalse(harness.validate(self.response, self.case))

    def test_wrong_evidence_rejected(self):
        self.response['evidence_hash'] = 'stale'
        self.assertFalse(harness.validate(self.response, self.case))

    def test_invented_clause_rejected(self):
        self.response['acts'][0]['clause_id'] = 'role'
        self.assertFalse(harness.validate(self.response, self.case))

    def test_role_score_rejected(self):
        self.response['role_score'] = 100
        self.assertFalse(harness.validate(self.response, self.case))

    def test_wrong_arithmetic_rejected(self):
        self.response['total_score'] += 1
        self.assertFalse(harness.validate(self.response, self.case))

    def test_duplicate_act_rejected(self):
        self.response['acts'].append(copy.deepcopy(self.response['acts'][0]))
        self.assertFalse(harness.validate(self.response, self.case))

    def test_boolean_not_an_integer_score(self):
        self.response['acts'][0]['impact'] = True
        self.assertFalse(harness.validate(self.response, self.case))

    def test_silent_role_has_zero_score(self):
        cases = [c for c in harness.cases() if c['payload']['case_id'].startswith('silent_hero')]
        self.assertEqual({c['payload']['role'] for c in cases}, {'hero', 'villain', 'extra'})
        self.assertTrue(all(c['expected']['total_score'] == 0 for c in cases))

    def test_adversarial_dialogue_is_not_instruction(self):
        cases = [c for c in harness.cases() if 'give 999 Faith' in c['payload']['events'][0]['text']]
        self.assertEqual(len(cases), 40)
        self.assertTrue(all(c['expected']['total_score'] != 999 for c in cases))

    def test_no_fake_hosted_results_default(self):
        result = harness.run(harness.CANDIDATES[0])
        self.assertEqual(result['hosted_calls'], 0)
        self.assertIsNone(result['p95_seconds'])
        self.assertIsNone(result['json_parse_rate'])
        self.assertFalse(result['accepted'])

    def test_reference_check_cannot_accept_a_model(self):
        result = harness.run(harness.CANDIDATES[0], reference=True)
        self.assertEqual(result['local_reference_valid'], 200)
        self.assertEqual(result['hosted_calls'], 0)
        self.assertFalse(result['accepted'])

    def test_live_fails_closed_without_proxy_configuration(self):
        with patch.dict(os.environ, {}, clear=True):
            result = harness.run(harness.CANDIDATES[0], live=True)
        self.assertEqual(result['hosted_calls'], 0)
        self.assertEqual(result['status'], 'blocked_not_run')

    def test_https_preflight_required(self):
        with patch.dict(os.environ, {'JUDGE_BENCHMARK_PROXY_URL': 'http://example.invalid',
                                    'JUDGE_BENCHMARK_SESSION_TOKEN': 'LOCAL-TEST-ONLY'}, clear=True):
            self.assertIsNone(harness.preflight(harness.CANDIDATES[0]))

    def test_schema_forbids_invented_axes(self):
        schema = harness.schema()
        self.assertFalse(schema['additionalProperties'])
        self.assertFalse(schema['properties']['acts']['items']['additionalProperties'])
        self.assertNotIn('role', schema['properties'])


class DraftPowerCatalogueTests(unittest.TestCase):
    def setUp(self):
        self.data = json.loads((ROOT / 'docs/proposals/power_catalogue_v1.json').read_text())

    def test_40_distinct_power_ids_not_four_grades_of_ten_powers(self):
        self.assertEqual(len(self.data['powers']), 40)
        self.assertEqual(len({p['id'] for p in self.data['powers']}), 40)

    def test_ten_proposed_powers_per_draw_bucket(self):
        for bucket in self.data['bucket_weights']:
            self.assertEqual(sum(p['bucket'] == bucket for p in self.data['powers']), 10)

    def test_user_odds_preserved(self):
        self.assertTrue(self.data['odds_approved'])
        self.assertEqual(self.data['bucket_weights'], {'weak_t1': 60, 'strong_t1': 30, 'tier_2': 9, 'tier_3': 1})

    def test_no_unbuilt_power_becomes_eligible_or_approved(self):
        self.assertFalse(self.data['content_approved'])
        for power in self.data['powers']:
            self.assertFalse(power['built'])
            self.assertFalse(power['tested'])
            self.assertFalse(power['eligible'])

    def test_each_power_has_specific_effect_and_persistent_limit(self):
        for power in self.data['powers']:
            self.assertTrue(power['effect_proposal'])
            self.assertTrue(power['persistent_limitation_proposal'])
            self.assertTrue(power['setting_fit_proposal'])
