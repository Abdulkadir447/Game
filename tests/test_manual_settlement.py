"""Offline manual source, never a model transport/quality measurement."""
import copy
import os
from unittest import TestCase
from unittest.mock import patch
from edenvale_judge.adapter import make_request, assess, response_from_manual_rows
from edenvale_judge.rules import RuleError, digest
from tools.local_death_settlement import evaluate, verify, compile_request


def envelope():
    value = {'schema': 1, 'body_id': 'body_1', 'coverage': 'live-instrumented-v2',
             'coverage_gate': {'ok': True, 'missing_sources': [], 'unreviewed': [], 'dropped': 0},
             'definitions': {'1': {'text': 'I greet neighbours.', 'clauses': {'definition': 'I greet neighbours.'}}},
             'events': [{'id': 'talk', 'body_id': 'body_1', 'text': 'life:talk:orin',
                         'definition_version': 1, 'scorable': True, 'stakes': 1,
                         'impact_kind': 'none', 'penalty_evidence': 'none'}],
             'outcome': 'Life ended'}
    request = compile_request(value)
    value['manual'] = {'request_hash': request['request_hash'],
                       'scorer': {'identity': 'UNIT / assistant-authored reference',
                                  'timestamp': '2026-12-03T12:00:00Z', 'kind': 'assistant-authored-reference'},
                       'rows': [{'event_id': 'talk', 'definition_version': 1, 'clause_id': 'definition',
                                 'match': 2, 'stakes': 1, 'penalty_kind': 'none', 'citation': 'life:talk:orin'}]}
    return value


class ManualSettlementTests(TestCase):
    def test_manual_same_frozen_request_and_response_no_network(self):
        value = envelope()
        with patch('urllib.request.OpenerDirector.open', side_effect=AssertionError('manual must not use network')):
            packet = evaluate(value)
            self.assertTrue(verify(packet))
        self.assertEqual(packet['source'], 'manual')
        self.assertTrue(packet['provisional'])
        self.assertFalse(packet['result']['language_model_backend'])
        self.assertEqual(packet['award'], 2)
        self.assertEqual(packet['scorer'], value['manual']['scorer'])
        self.assertEqual(packet['request'], compile_request(value))
        self.assertEqual(assess(packet['response'], packet['request']), packet['result']['assessment'])

    def test_every_scorable_act_requires_citation_even_zero_fidelity(self):
        value = envelope()
        value['manual']['rows'][0]['match'] = 0
        value['manual']['rows'][0]['citation'] = ''
        packet = evaluate(value)
        self.assertEqual(packet['award'], 0)
        self.assertEqual(packet['result']['reason'], 'missing_or_fabricated_citation')
        self.assertFalse(verify(packet))

    def test_missing_extra_duplicate_and_invented_acts_rejected(self):
        for rows in [[], envelope()['manual']['rows'] * 2,
                     [dict(envelope()['manual']['rows'][0], event_id='invented')]]:
            value = envelope()
            value['manual']['rows'] = rows
            self.assertEqual(evaluate(value)['result']['status'], 'pending')

    def test_scorer_enters_stakes_but_cannot_invent_a_multiplier(self):
        value = envelope()
        value['manual']['rows'][0]['stakes'] = 8
        self.assertEqual(evaluate(value)['result']['reason'], 'invalid_match_or_uncited_stakes')

    def test_no_lump_or_client_score_override(self):
        for key in ['total_score', 'award']:
            value = envelope()
            value['manual'][key] = 100
            self.assertEqual(evaluate(value)['result']['status'], 'pending')
        value = envelope()
        value['manual']['rows'][0]['score'] = 100
        self.assertEqual(evaluate(value)['result']['reason'], 'manual_per_act_fields_required_no_lump_total')

    def test_metadata_and_stale_request_required(self):
        for field, bad in [('identity', ''), ('timestamp', 'no date'), ('timestamp', '2026-12-03T12:00:00')]:
            value = envelope()
            value['manual']['scorer'][field] = bad
            self.assertEqual(evaluate(value)['result']['status'], 'pending')
        value = envelope()
        value['manual']['request_hash'] = 'stale'
        self.assertEqual(evaluate(value)['result']['reason'], 'stale_manual_request')

    def test_zero_unreviewed_and_source_gate_before_any_scoring(self):
        for key, bad in [('ok', False), ('unreviewed', ['missing-definition']),
                         ('missing_sources', ['world']), ('dropped', 1)]:
            value = envelope()
            value['coverage_gate'][key] = bad
            with patch('edenvale_judge.adapter.ManualBackend.complete', side_effect=AssertionError('must fail before scoring')):
                self.assertEqual(evaluate(value)['result']['reason'], 'recorder_coverage_gate_failed')
        value = envelope()
        value['coverage'] = 'engine_journals_only'
        self.assertEqual(evaluate(value)['result']['reason'], 'recorder_upgrade_required')

    def test_frozen_arithmetic_and_citations_also_checked_on_replay(self):
        for mutate in [lambda p: p['response']['assessments'][0].update(score=99),
                       lambda p: p['response']['assessments'][0].update(citation='invented'),
                       lambda p: p.update(award=99),
                       lambda p: p.update(provisional=False)]:
            packet = evaluate(envelope())
            mutate(packet)
            packet.pop('packet_hash')
            packet['packet_hash'] = digest(packet)
            self.assertFalse(verify(packet))

    def test_negative_fidelity_generates_real_debt_amount_not_a_lump(self):
        value = envelope()
        value['manual']['rows'][0]['match'] = -2
        packet = evaluate(value)
        self.assertTrue(verify(packet))
        self.assertEqual(packet['award'], -2)

    def test_human_identity_is_preserved_not_assumed_from_manual_source(self):
        value = envelope()
        value['manual']['scorer']['identity'] = 'Example human scorer / unit test only'
        value['manual']['scorer']['kind'] = 'human'
        packet = evaluate(value)
        self.assertEqual(packet['scorer'], value['manual']['scorer'])
        self.assertTrue(verify(packet))
