#!/usr/bin/env python3
"""Local Judge v1 diagnostics. --reference is NOT language-model inference.

Default probes one synthetic request and fails closed without a configured local
model server. --live-local attempts the synthetic suite against an explicitly
configured loopback OpenAI-compatible server. No downloads or hosted calls.
"""
import argparse
import glob
import importlib.util
import json
import math
import os
from pathlib import Path
import shutil
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from edenvale_judge.adapter import JudgeAdapter, LocalOpenAIBackend
from edenvale_judge.fixtures import FixtureBackend, cases
from edenvale_judge.rules import digest, load_rulebook


def diagnostics():
    return {'runner_commands_present': {name: bool(shutil.which(name)) for name in ['ollama', 'llama-server', 'llama-cli']},
            'python_runtime_packages_present': {name: bool(importlib.util.find_spec(name)) for name in ['llama_cpp', 'torch', 'transformers']},
            'nvidia_device_present': bool(glob.glob('/dev/nvidia*')),
            'endpoint_configured': bool(os.environ.get('EDENVALE_LOCAL_JUDGE_URL')),
            'model_id_configured': bool(os.environ.get('EDENVALE_LOCAL_JUDGE_MODEL')),
            'bundled_model_weights': False}


def run(reference=False, live=False):
    fixtures = cases()
    report = {'interface_version': 'edenvale-judge-v1', 'rulebook_version': 'edenvale-rulebook-v1',
              'rulebook_hash': digest(load_rulebook()), 'fixture_count': len(fixtures),
              'fixture_manifest_hash': digest([f['request'] for f in fixtures]),
              'hosted_calls': 0, 'local_model_http_attempts': 0, 'local_model_completed_responses': 0,
              'local_model_p95_seconds': None, 'local_model_json_success': None,
              'model_identity_verified': False, 'qualified_primary': False,
              'gameplay_integrated': False, 'diagnostics': diagnostics()}
    if reference:
        matched, scored, holds = 0, 0, 0
        for fixture in fixtures:
            result = JudgeAdapter(FixtureBackend(fixture['reference_response'])).evaluate(fixture['request'])
            okay = result['status'] == fixture['expected_status']
            if fixture['expected_total'] is not None:
                okay = okay and result.get('assessment', {}).get('total_score') == fixture['expected_total']
                scored += int(okay)
            else:
                okay = okay and result.get('reason') == 'historical_impact_formula_requires_clarification'
                holds += int(okay)
            matched += int(okay)
        report.update(status='reference_engine_only_NOT_LOCAL_LLM',
                      reference_cases_matched=matched, reference_cases_scored=scored,
                      reference_historical_cases_scored=sum(f['name'].startswith('historical_floor') for f in fixtures),
                      reference_historical_cases_held=holds)
        return report
    backend = LocalOpenAIBackend()
    first = JudgeAdapter(backend).evaluate(fixtures[0]['request'])
    report['local_model_http_attempts'] = backend.attempts
    report['local_model_completed_responses'] = backend.completion_envelopes
    if first['status'] == 'pending' and backend.attempts == 0:
        report.update(status='blocked_local_model_not_run', reason=first['reason'])
        return report
    if not live:
        report.update(status='single_local_probe_unqualified', first_response_status=first['status'],
                      first_response_reason=first.get('reason'))
        return report
    rows = [{'request_hash': fixtures[0]['request']['request_hash'], 'status': first['status'],
             'seconds': first['elapsed_seconds'], 'expected_result': first.get('assessment', {}).get('total_score') == fixtures[0]['expected_total']}]
    for fixture in fixtures[1:]:
        result = JudgeAdapter(backend).evaluate(fixture['request'])
        expected = result['status'] == fixture['expected_status']
        if fixture['expected_total'] is not None:
            expected = expected and result.get('assessment', {}).get('total_score') == fixture['expected_total']
        rows.append({'request_hash': fixture['request']['request_hash'], 'status': result['status'],
                     'seconds': result['elapsed_seconds'], 'expected_result': expected})
    # Include failures in the denominator; semantic holds are separate from JSON parsing.
    report.update(status='local_synthetic_smoke_run_unqualified', local_model_http_attempts=backend.attempts,
                  local_model_completed_responses=backend.completion_envelopes,
                  local_model_json_success=backend.parsed_json_responses / len(fixtures), synthetic_expected_results=sum(r['expected_result'] for r in rows),
                  local_model_p95_seconds=sorted(r['seconds'] for r in rows)[math.ceil(.95 * len(rows)) - 1],
                  samples=rows)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--reference', action='store_true')
    mode.add_argument('--live-local', action='store_true')
    parser.add_argument('--output', type=Path, default=Path('.cache/local-judge-v1.json'))
    args = parser.parse_args()
    report = run(reference=args.reference, live=args.live_local)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps({k:v for k,v in report.items() if k != 'samples'}, indent=2))


if __name__ == '__main__':
    main()
