#!/usr/bin/env python3
"""Private local-process bridge to the unchanged edenvale-judge-v1 adapter.

No hosted fallback or reference scoring. No endpoint/model => pending, zero credit.
Godot supplies bounded engine journals; this does not certify whole-life coverage.
"""
import argparse
import copy
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from edenvale_judge.adapter import (JudgeAdapter, LocalOpenAIBackend, make_request,
                                   assess, validate_request, INTERFACE)
from edenvale_judge.rules import RuleError, canonical, digest


class RecordingLocalBackend(LocalOpenAIBackend):
    def __init__(self):
        super().__init__()
        self.response = None

    def complete(self, request):
        self.response = super().complete(request)
        return self.response


def evaluate(envelope, backend=None):
    """backend injection is for unit tests only; CLI always uses the real local backend."""
    backend = backend if backend is not None else RecordingLocalBackend()
    base = {'interface_version': INTERFACE, 'provisional': True,
            'authority': 'local_provisional', 'award': 0}
    try:
        if not isinstance(envelope, dict) or envelope.get('schema') != 1:
            raise RuleError('invalid_life_envelope')
        if envelope.get('coverage') not in ('engine_journals_only', 'live-instrumented-v2'):
            raise RuleError('unknown_evidence_coverage')
        if envelope.get('coverage') == 'live-instrumented-v2':
            gate = envelope.get('coverage_gate', {})
            if (gate.get('ok') is not True or gate.get('missing_sources') != []
                    or gate.get('unreviewed') != [] or gate.get('dropped') != 0):
                raise RuleError('recorder_coverage_gate_failed')
        # An action without a contemporaneous structural definition is not
        # retroactively attributed to whatever text exists at death.
        if any(e.get('definition_version') == 0 and e.get('scorable')
               for e in envelope.get('events', [])):
            raise RuleError('unreviewed_action_in_life')
        definitions = envelope.get('definitions')
        events = copy.deepcopy(envelope.get('events'))
        if not definitions:
            raise RuleError('no_structural_definition')
        for event in events:
            if event.get('definition_version') == 0 and not event.get('scorable'):
                event['definition_version'] = 1  # non-scoring engine setup record
        request = make_request(envelope.get('body_id'), definitions, events,
                               envelope.get('outcome'))
        result = JudgeAdapter(backend).evaluate(request)
        # Elapsed wall time is diagnostics only, not part of the settlement seal.
        result.pop('elapsed_seconds', None)
        packet = {**base, 'body_id': request['body_id'], 'request': request,
                  'response': getattr(backend, 'response', None), 'result': result,
                  'coverage': envelope['coverage']}
        if result['status'] == 'provisional' and result['provisional'] is True:
            packet['award'] = result['assessment']['total_score']
        packet['packet_hash'] = digest(packet)
        return packet
    except (RuleError, TypeError, ValueError, AttributeError):
        # These are engine-envelope failures, not model behaviour.
        return {**base, 'body_id': envelope.get('body_id') if isinstance(envelope, dict) else None,
                'result': {'status': 'pending', 'provisional': True,
                           'reason': str(sys.exception()) if isinstance(sys.exception(), RuleError)
                           else 'invalid_life_envelope'}}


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
        validate_request(request)
        if (packet['interface_version'] != INTERFACE or packet['body_id'] != request['body_id']
                or packet['provisional'] is not True or packet['authority'] != 'local_provisional'
                or packet['coverage'] not in ('engine_journals_only', 'live-instrumented-v2')
                or result['status'] != 'provisional' or result['provisional'] is not True
                or result['authority'] != 'local_provisional'
                or result['language_model_backend'] is not True
                or result['request_hash'] != request['request_hash']):
            return False
        computed = assess(packet['response'], request)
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
        if args.input.stat().st_size > 512 * 1024:
            raise ValueError('oversize')
        value = json.loads(args.input.read_text())
        result = {'verified': verify(value)} if args.verify else evaluate(value)
    except (OSError, ValueError, TypeError):
        result = {'verified': False} if args.verify else {
            'provisional': True, 'award': 0,
            'result': {'status': 'pending', 'provisional': True, 'reason': 'invalid_bridge_input'}}
    args.output.write_text(json.dumps(result, ensure_ascii=False))


if __name__ == '__main__':
    main()
