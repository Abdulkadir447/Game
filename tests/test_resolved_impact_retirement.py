"""Resolved user arithmetic, historical citations and one-step retirement guards."""
import copy
import unittest
from edenvale_judge.rules import ImpactAllowance, RuleError, retired_grant_tier
from edenvale_judge.adapter import make_request, assess, INTERFACE


def life(specs, reverse=False, record=True, verified=True, quote=True):
    events, items = [], []
    for i, (match, stakes, kind, impact) in enumerate(specs):
        text = f'Act {i}.'
        if kind == 'historical' and quote:
            text += ' World change: the canal now irrigates three settlements.'
        event = {'id': str(i), 'body_id': 'body-1', 'text': text, 'definition_version': 1,
                 'scorable': True, 'stakes': stakes, 'impact_kind': kind,
                 'impact_verified': True, 'world_state_record_id': 'record'}
        events.append(event)
        items.append({'event_id': str(i), 'definition_version': 1, 'clause_id': 'c', 'match': match,
                      'stakes': stakes, 'penalty_kind': 'none', 'score': match * stakes + impact, 'citation': text})
    if record:
        events.append({'id': 'record', 'body_id': 'body-1', 'text': 'World change: the canal now irrigates three settlements.',
                       'definition_version': 1, 'scorable': False, 'kind': 'world_state_change', 'engine_verified': verified})
    req = make_request('body-1', {'1': {'text': 'I share useful knowledge.', 'clauses': {'c': 'I share useful knowledge.'}}}, events, 'Died.')
    return req, {'interface_version': INTERFACE, 'request_hash': req['request_hash'],
                 'assessments': list(reversed(items)) if reverse else items, 'total_score': 0}


class ResolvedImpactTests(unittest.TestCase):
    def test_floor_at_one_and_two(self):
        for match, stakes in [(1, 1), (2, 1), (1, 2)]:
            a = ImpactAllowance()
            self.assertEqual(a.award(match, stakes, 'historical', True), 3)
            self.assertEqual(a.snapshot(), {'remaining': 12, 'floor_used': True})

    def test_nonpositive_including_breach_never_gets_floor(self):
        for match in (-2, 0):
            for stakes in (1, 2, 4, 8):
                a = ImpactAllowance()
                self.assertEqual(a.award(match, stakes, 'historical', True), 0)
                self.assertFalse(a.floor_used)

    def test_floor_only_once_then_normal_B(self):
        a = ImpactAllowance()
        self.assertEqual(a.award(1, 1, 'historical', True), 3)
        self.assertEqual(a.award(1, 1, 'historical', True), 1)
        self.assertEqual(a.remaining, 11)

    def test_floor_after_ordinary_exhaustion(self):
        a = ImpactAllowance(0)
        self.assertEqual(a.award(1, 1, 'historical', True), 3)
        self.assertEqual(a.award(1, 1, 'historical', True), 0)

    def test_higher_F_historical_is_ordinary_and_leaves_floor(self):
        a = ImpactAllowance()
        self.assertEqual(a.award(2, 4, 'historical', True), 6)
        self.assertFalse(a.floor_used)
        self.assertEqual(a.award(1, 1, 'historical', True), 3)

    def test_absolute_lifetime_ceiling_15(self):
        req, res = life([(2, 8, 'historical', 6), (2, 8, 'historical', 6),
                         (1, 1, 'historical', 3), (1, 1, 'historical', 0)])
        res['total_score'] = 49
        self.assertEqual(assess(res, req)['impact_bonus'], 15)

    def test_floor_survives_negative_net_fidelity(self):
        req, res = life([(1, 1, 'historical', 3), (-2, 8, 'none', 0)])
        res['total_score'] = -12
        result = assess(res, req)
        self.assertEqual(result['impact_bonus'], 3)
        self.assertEqual(result['net_fidelity'], -15)

    def test_second_historical_act_gets_no_second_floor_and_is_net_capped(self):
        req, res = life([(1, 1, 'historical', 3), (1, 1, 'historical', 1),
                         (-2, 8, 'none', 0)])
        res['total_score'] = -11
        result = assess(res, req)
        self.assertEqual(result['net_fidelity'], -14)
        self.assertEqual(result['impact_bonus'], 3)
        self.assertEqual([a['impact_candidate'] for a in result['assessments']], [3, 1, 0])
        # The second act's candidate 1 settles to zero; only the once/life floor survives.

    def test_ordinary_impact_still_net_fidelity_capped(self):
        req, res = life([(2, 4, 'community', 3), (-2, 8, 'none', 0)])
        res['total_score'] = -8
        self.assertEqual(assess(res, req)['impact_bonus'], 0)

    def test_normal_and_floor_settle_separately(self):
        req, res = life([(2, 4, 'community', 3), (1, 1, 'historical', 3), (-2, 4, 'none', 0)])
        res['total_score'] = 5
        self.assertEqual(assess(res, req)['impact_bonus'], 4)

    def test_three_breaches_still_force_negative(self):
        req, res = life([(2, 8, 'historical', 6)] * 2 + [(1, 1, 'historical', 3)] + [(-2, 1, 'none', 0)] * 3)
        res['total_score'] = -1
        self.assertEqual(assess(res, req)['total_score'], -1)

    def test_model_response_order_cannot_change_allocation(self):
        specs = [(1, 1, 'historical', 3), (2, 1, 'historical', 2)]
        req, res = life(specs, reverse=True)
        res['total_score'] = 8
        self.assertEqual([a['impact_candidate'] for a in assess(res, req)['assessments']], [3, 2])

    def test_uncited_record_cannot_certify(self):
        for options in ({'record': False}, {'verified': False}, {'quote': False}):
            req, res = life([(1, 1, 'historical', 0)], **options)
            res['total_score'] = 1
            self.assertEqual(assess(res, req)['impact_bonus'], 0)
            res['assessments'][0]['score'] = 4
            res['total_score'] = 4
            with self.assertRaises(RuleError):
                assess(res, req)

    def test_fabricated_record_quote_rejected(self):
        req, res = life([(1, 1, 'historical', 3)])
        res['assessments'][0]['citation'] += ' Imaginary world record.'
        res['total_score'] = 4
        with self.assertRaises(RuleError):
            assess(res, req)

    def test_invalid_state_types(self):
        for remaining in (True, -1, 13):
            with self.assertRaises(RuleError):
                ImpactAllowance(remaining)
        with self.assertRaises(RuleError):
            ImpactAllowance(12, 1)


class RetirementTests(unittest.TestCase):
    def test_tie_lower(self):
        self.assertEqual(retired_grant_tier(2, [2]), 1)

    def test_no_cascade_if_lower_retired(self):
        self.assertIsNone(retired_grant_tier(2, [1, 2]))
        self.assertIsNone(retired_grant_tier(3, [2, 3]))

    def test_single_adjacent_at_edges(self):
        self.assertEqual(retired_grant_tier(1, [1]), 2)
        self.assertEqual(retired_grant_tier(3, [3]), 2)
        self.assertIsNone(retired_grant_tier(1, [1, 2]))

    def test_active_original_restored_without_reroll(self):
        self.assertEqual(retired_grant_tier(2, [2]), 1)
        self.assertEqual(retired_grant_tier(2, []), 2)

    def test_invalid_tiers_rejected(self):
        for tier in (True, 0, 4):
            with self.assertRaises(RuleError):
                retired_grant_tier(tier, [])
        with self.assertRaises(RuleError):
            retired_grant_tier(2, [True])


if __name__ == '__main__':
    unittest.main()
