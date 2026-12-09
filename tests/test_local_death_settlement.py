"""Frozen local bridge unit tests; mocked HTTP below is NOT a transport smoke."""
import copy
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from tools.local_death_settlement import evaluate, verify
from edenvale_judge.rules import digest

ROOT = Path(__file__).resolve().parents[1]


def envelope():
    return {'schema': 1, 'body_id': 'body_1', 'coverage': 'live-instrumented-v2',
            'coverage_gate': {'ok': True, 'missing_sources': [], 'unreviewed': [], 'dropped': 0},
            'definitions': {'1': {'text': 'I greet neighbours.\nRole reconciliation: I am a hero but.',
                                   'clauses': {'definition': 'I greet neighbours.'}}},
            'events': [{'id': 'body_1-life-1', 'body_id': 'body_1', 'text': 'life:talk:orin',
                        'definition_version': 1, 'scorable': True, 'stakes': 1,
                        'impact_kind': 'none', 'penalty_evidence': 'none'}],
            'outcome': 'Returned willingly to the shrine'}


def synthetic_http_response(request):
    """Synthetic local HTTP response only to exercise audit/credit validators."""
    content = {'interface_version': 'edenvale-judge-v1', 'request_hash': request['request_hash'],
               'assessments': [{'event_id': 'body_1-life-1', 'definition_version': 1,
                                'clause_id': 'definition', 'match': 1, 'stakes': 1,
                                'penalty_kind': 'none', 'score': 1, 'citation': 'life:talk:orin'}],
               'total_score': 1}
    return content


class LocalDeathSettlementTests(unittest.TestCase):
    def test_unconfigured_local_is_pending_zero_not_reference_scoring(self):
        with patch.dict(os.environ, {}, clear=True):
            packet = evaluate(envelope())
        self.assertEqual(packet['result']['status'], 'pending')
        self.assertEqual(packet['result']['reason'], 'local_model_endpoint_not_configured')
        self.assertEqual(packet['award'], 0)
        self.assertTrue(packet['provisional'])
        self.assertFalse(verify(packet))

    def synthetic_packet(self):
        # Exercise the actual backend and frozen evaluator, intercepting only
        # loopback HTTP. This is never used by the internal life/CLI.
        from tools.local_death_settlement import RecordingLocalBackend
        from edenvale_judge.adapter import make_request
        env = envelope()
        request = make_request(env['body_id'], env['definitions'], env['events'], env['outcome'])
        raw = json.dumps({'model': 'UNIT-ONLY-NOT-INFERENCE', 'choices': [
            {'message': {'content': json.dumps(synthetic_http_response(request))}}]}).encode()
        class Response:
            def __enter__(self): return self
            def __exit__(self, *args): pass
            def read(self, *args): return raw
        with patch.dict(os.environ, {'EDENVALE_LOCAL_JUDGE_URL': 'http://127.0.0.1:18080/v1',
                                     'EDENVALE_LOCAL_JUDGE_MODEL': 'UNIT-ONLY-NOT-INFERENCE'}, clear=True):
            with patch('urllib.request.OpenerDirector.open', return_value=Response()):
                return evaluate(env, RecordingLocalBackend())

    def test_validated_local_award_is_always_provisional_and_replays_offline(self):
        packet = self.synthetic_packet()
        self.assertEqual(packet['result']['status'], 'provisional')
        self.assertTrue(packet['result']['provisional'])
        self.assertEqual(packet['award'], 1)
        with patch('urllib.request.OpenerDirector.open', side_effect=AssertionError('no second inference')):
            self.assertTrue(verify(packet))

    def test_pending_or_forged_or_confirmed_cannot_credit(self):
        for field, value in [('award', 999), ('authority', 'hosted_qualified'), ('provisional', False)]:
            packet = self.synthetic_packet()
            packet[field] = value
            packet.pop('packet_hash')
            packet['packet_hash'] = digest(packet)
            self.assertFalse(verify(packet), field)

    def test_changed_citation_and_arithmetic_fail_even_with_new_seal(self):
        packet = self.synthetic_packet()
        packet['response']['assessments'][0]['citation'] = 'invented'
        packet.pop('packet_hash')
        packet['packet_hash'] = digest(packet)
        self.assertFalse(verify(packet))

    def test_unreviewed_action_never_gets_retroactive_definition(self):
        env = envelope()
        env['events'][0]['definition_version'] = 0
        packet = evaluate(env)
        self.assertEqual(packet['result']['reason'], 'unreviewed_action_in_life')
        self.assertEqual(packet['award'], 0)
        self.assertNotIn('request', packet)

    def test_missing_review_stays_pending(self):
        env = envelope()
        env['definitions'] = {}
        self.assertEqual(evaluate(env)['result']['reason'], 'no_structural_definition')

    def test_setup_events_are_non_scoring_and_input_not_mutated(self):
        env = envelope()
        env['events'].insert(0, {'id': 'setup', 'body_id': 'body_1', 'text': 'life:equip',
                                 'scorable': False, 'definition_version': 0})
        before = copy.deepcopy(env)
        with patch.dict(os.environ, {}, clear=True):
            result = evaluate(env)
        self.assertEqual(env, before)
        self.assertEqual(result['request']['events'][0]['definition_version'], 1)
        self.assertFalse(result['request']['events'][0]['scorable'])

    def test_real_cli_runs_without_network_or_optional_pip_dependencies(self):
        with tempfile.TemporaryDirectory() as temp:
            source, output = Path(temp) / 'in.json', Path(temp) / 'out.json'
            source.write_text(json.dumps(envelope()))
            env = dict(os.environ)
            env.pop('EDENVALE_LOCAL_JUDGE_URL', None)
            env.pop('EDENVALE_LOCAL_JUDGE_MODEL', None)
            run = subprocess.run([sys.executable, str(ROOT / 'tools/local_death_settlement.py'),
                                  '--input', str(source), '--output', str(output)],
                                 env=env, capture_output=True, timeout=10)
            self.assertEqual(run.returncode, 0, run.stderr)
            packet = json.loads(output.read_text())
            self.assertEqual(packet['result']['status'], 'pending')
            self.assertEqual(packet['award'], 0)

    def test_source_package_contains_python_bridge_and_frozen_adapter(self):
        from tools.package_android_project import runtime_files
        names = {p.relative_to(ROOT).as_posix() for p in runtime_files()}
        self.assertIn('tools/local_death_settlement.py', names)
        self.assertIn('edenvale_judge/adapter.py', names)
        self.assertIn('edenvale_judge/rules.py', names)
