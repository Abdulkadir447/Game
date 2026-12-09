#!/usr/bin/env python3
"""Private local-process bridge to the unchanged edenvale-judge-v1 adapter.

No hosted fallback. Local source without endpoint/model => pending, zero credit.
Manual source accepts explicit per-act scores only; never an automatic reference fallback.
Godot supplies bounded engine journals; this does not certify whole-life coverage.
"""
import argparse
import copy
from datetime import datetime
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from edenvale_judge.adapter import (JudgeAdapter, LocalOpenAIBackend, make_request,
                                   assess, validate_request, INTERFACE, ManualBackend, response_from_manual_rows, MODEL_REQUEST_BYTES, MANUAL_REQUEST_BYTES)
from edenvale_judge.rules import RuleError, canonical, digest


class RecordingLocalBackend(LocalOpenAIBackend):
    def __init__(self):
        super().__init__()
        self.response = None

    def complete(self, request):
        self.response = super().complete(request)
        return self.response


def compile_request(envelope, *, manual=False):
    if not isinstance(envelope, dict) or envelope.get('schema') != 1:
        raise RuleError('invalid_life_envelope')
    if envelope.get('coverage') != 'live-instrumented-v2':
        raise RuleError('recorder_upgrade_required')
    if envelope.get('coverage') == 'live-instrumented-v2':
        gate = envelope.get('coverage_gate', {})
        if (gate.get('ok') is not True or gate.get('missing_sources') != []
                or gate.get('unreviewed') != [] or gate.get('dropped') != 0):
            raise RuleError('recorder_coverage_gate_failed')
    if any(e.get('definition_version') == 0 and e.get('scorable') for e in envelope.get('events', [])):
        raise RuleError('unreviewed_action_in_life')
    definitions, events = envelope.get('definitions'), copy.deepcopy(envelope.get('events'))
    if not definitions:
        raise RuleError('no_structural_definition')
    for event in events:
        if event.get('definition_version') == 0 and not event.get('scorable'):
            event['definition_version'] = 1  # explicitly non-scoring setup context
    return make_request(envelope.get('body_id'), definitions, events, envelope.get('outcome'),
                        maximum_bytes=MANUAL_REQUEST_BYTES if manual else MODEL_REQUEST_BYTES)


def scorer_metadata(value):
    if (not isinstance(value, dict) or set(value) != {'identity', 'timestamp', 'kind'}
            or not isinstance(value['identity'], str) or not value['identity'].strip()
            or len(value['identity']) > 128 or value['kind'] not in ('human', 'assistant-authored-reference')):
        raise RuleError('manual_scorer_identity_required')
    try:
        stamp = datetime.fromisoformat(value['timestamp'].replace('Z', '+00:00'))
        if stamp.tzinfo is None:
            raise ValueError('timezone required')
    except (ValueError, TypeError, AttributeError):
        raise RuleError('manual_scorer_timestamp_requires_timezone') from None
    return copy.deepcopy(value)


def evaluate(envelope, backend=None):
    """The CLI has two explicit sources; no automatic local→manual fallback."""
    manual = envelope.get('manual') if isinstance(envelope, dict) else None
    base = {'interface_version': INTERFACE, 'provisional': True,
            'source': 'manual' if manual is not None else 'local',
            'authority': 'manual_provisional' if manual is not None else 'local_provisional', 'award': 0}
    try:
        request = compile_request(envelope, manual=manual is not None)
        if manual is not None:
            if envelope.get('coverage') != 'live-instrumented-v2':
                raise RuleError('manual_requires_widened_recorder')
            if not isinstance(manual, dict) or set(manual) != {'scorer', 'rows', 'request_hash'}:
                raise RuleError('invalid_manual_submission_no_lump_total')
            scorer = scorer_metadata(manual['scorer'])
            if manual['request_hash'] != request['request_hash']:
                raise RuleError('stale_manual_request')
            backend = ManualBackend(response_from_manual_rows(request, manual['rows']))
        else:
            backend = backend if backend is not None else RecordingLocalBackend()
        result = JudgeAdapter(backend).evaluate(request)
        result.pop('elapsed_seconds', None)
        packet = {**base, 'body_id': request['body_id'], 'request': request,
                  'response': getattr(backend, 'response', None), 'result': result,
                  'coverage': envelope['coverage']}
        if manual is not None:
            packet['scorer'] = scorer
            packet['coverage_gate'] = copy.deepcopy(envelope['coverage_gate'])
        if result['status'] == 'provisional' and result['provisional'] is True:
            packet['award'] = result['assessment']['total_score']
        packet['packet_hash'] = digest(packet)
        return packet
    except (RuleError, TypeError, ValueError, AttributeError) as exc:
        return {**base, 'body_id': envelope.get('body_id') if isinstance(envelope, dict) else None,
                'result': {'status': 'pending', 'provisional': True,
                           'reason': str(exc) if isinstance(exc, RuleError) else 'invalid_life_envelope'}}


def verify(packet):
    """Replay frozen arithmetic/citations without another inference call.

    Local audit integrity, not a signature or anti-cheat boundary.
    """
    try:
        sealed = dict(packet)
        seal = sealed.pop('packet_hash')
        if digest(sealed) != seal:
            return False
        request, result = packet['request'], packet['result']
        manual = packet.get('source') == 'manual'
        maximum_bytes = MANUAL_REQUEST_BYTES if manual else MODEL_REQUEST_BYTES
        validate_request(request, maximum_bytes=maximum_bytes)
        if (packet['interface_version'] != INTERFACE or packet['body_id'] != request['body_id']
                or packet['provisional'] is not True
                or packet['coverage'] not in ('engine_journals_only', 'live-instrumented-v2')
                or result['status'] != 'provisional' or result['provisional'] is not True
                or result['request_hash'] != request['request_hash']):
            return False
        authority = 'manual_provisional' if manual else 'local_provisional'
        if (packet['authority'] != authority or result['authority'] != authority
                or result['language_model_backend'] is not (not manual)):
            return False
        if manual:
            scorer_metadata(packet['scorer'])
            gate = packet['coverage_gate']
            if (packet['coverage'] != 'live-instrumented-v2' or result['backend'] != 'manual'
                    or gate.get('ok') is not True or gate.get('unreviewed') != []
                    or gate.get('missing_sources') != [] or gate.get('dropped') != 0):
                return False
        computed = assess(packet['response'], request, maximum_bytes=maximum_bytes)
        return (canonical(computed) == canonical(result['assessment'])
                and type(packet['award']) is int and packet['award'] == computed['total_score'])
    except (KeyError, TypeError, ValueError, RuleError):
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--input', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--verify', action='store_true')
    args = parser.parse_args()
    try:
        if args.input.stat().st_size > 8 * 1024 * 1024:
            raise ValueError('oversize')
        value = json.loads(args.input.read_text())
        if args.verify:
            result = {'verified': verify(value)}
        elif value.get('operation') == 'prepare':
            try:
                result = {'ok': True, 'request': compile_request(value, manual=True)}
            except RuleError as exc:
                result = {'ok': False, 'reason': str(exc)}
        else:
            result = evaluate(value)
    except (OSError, ValueError, TypeError):
        result = {'verified': False} if args.verify else {
            'provisional': True, 'award': 0,
            'result': {'status': 'pending', 'provisional': True, 'reason': 'invalid_bridge_input'}}
    args.output.write_text(json.dumps(result, ensure_ascii=False))


if __name__ == '__main__':
    main()
