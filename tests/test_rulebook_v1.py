"""Local reference-engine and mocked-adapter tests, NOT local LLM results."""
import copy
import hashlib
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from edenvale_judge.rules import (load_rulebook, digest, RuleError, trait_price, body_price,
    carry_price, upgrade_price, free_draw_tier, quote_basket, BasketLedger, PassivityClock, validate_definition)
from edenvale_judge.adapter import (JudgeAdapter, LocalOpenAIBackend, HostedProxyBackend,
    BackendUnavailable, make_request, assess, response_schema, INTERFACE)
from edenvale_judge.fixtures import cases, FixtureBackend


class RulebookV1Tests(unittest.TestCase):
    def test_rulebook_matches_locked_hash(self):
        book = load_rulebook()
        self.assertEqual(book['version'], 'edenvale-rulebook-v1')
        self.assertEqual(book['approval_status'], 'approved_with_memo_revisions')

    def test_role_never_scores(self):
        self.assertFalse(load_rulebook()['roles']['scoring_axis'])

    def test_trait_curve_exact_through_eight(self):
        self.assertEqual([trait_price(i) for i in range(1, 9)], [0, 1, 2, 6, 13, 23, 36, 52])

    def test_ninth_trait_rejected(self):
        with self.assertRaises(RuleError): trait_price(9)

    def test_missing_trait_rejected(self):
        with self.assertRaises(RuleError): trait_price(0)

    def test_poverty_one_trait_is_free(self):
        self.assertEqual(body_price('poverty', 1), 0)

    def test_common_three_traits(self):
        self.assertEqual(body_price('common', 3), 10)

    def test_noble_four_traits_era_gated(self):
        with self.assertRaises(RuleError): body_price('noble', 4)
        self.assertEqual(body_price('noble', 4, ['noble']), 96)

    def test_prosperity_requires_station(self):
        with self.assertRaises(RuleError): body_price('prosperous', 1)

    def test_sovereignty_required_even_if_band_listed(self):
        with self.assertRaises(RuleError): body_price('sovereign', 1, ['sovereign'])
        self.assertEqual(body_price('sovereign', 1, ['sovereign'], True), 200)

    def test_physical_deviation_has_no_premium_and_no_free_grant(self):
        valid = validate_definition('I keep promises.', ['honest'], ['scar'], ['scar'], 10, 2048)
        self.assertEqual(valid['physical_premium'], 0)
        self.assertFalse(valid['semantic_approval'])
        with self.assertRaises(RuleError):
            validate_definition('I keep promises.', ['honest'], ['superhuman_build'], ['scar'], 10, 2048)

    def test_character_limit(self):
        with self.assertRaises(RuleError): validate_definition('a' * 2049, ['honest'], [], [], 1, 2048)
        self.assertTrue(validate_definition('a' * 2048, ['honest'], [], [], 1000, 2048)['valid_structurally'])

    def test_token_envelope_separate_from_characters(self):
        with self.assertRaises(RuleError): validate_definition('Short.', ['honest'], [], [], 33, 32)

    def test_carry_prices_revised_exact(self):
        self.assertEqual(carry_price([1, 1]), 25)
        self.assertEqual(carry_price([2, 2]), 58)
        self.assertEqual(carry_price([3, 3]), 124)
        self.assertEqual(carry_price([1, 3]), 84)

    def test_carry_cap_two(self):
        with self.assertRaises(RuleError): carry_price([1, 1, 1])

    def test_cheat_tier_one_price(self):
        self.assertEqual(upgrade_price(0, 1, 0), 20)

    def test_use_and_scene_gate(self):
        with self.assertRaises(RuleError): upgrade_price(1, 2, 0, 11, 3)
        with self.assertRaises(RuleError): upgrade_price(1, 2, 0, 12, 2)
        self.assertEqual(upgrade_price(1, 2, 0, 12, 3), 45)

    def test_research_gate_same_field(self):
        certificate = {'engine_certified': True, 'kind': 'creation', 'field': 'heat'}
        self.assertEqual(upgrade_price(2, 3, 0, power_field='heat', achievement=certificate), 90)
        with self.assertRaises(RuleError): upgrade_price(2, 3, 0, power_field='water', achievement=certificate)

    def test_uncertified_research_cannot_upgrade(self):
        with self.assertRaises(RuleError):
            upgrade_price(2, 3, 0, power_field='heat', achievement={'kind': 'research', 'field': 'heat'})

    def test_no_paid_skip(self):
        with self.assertRaises(RuleError): upgrade_price(0, 3, 0)

    def test_debt_blocks_purchases_and_upgrades(self):
        with self.assertRaises(RuleError): upgrade_price(0, 1, 1)
        with self.assertRaises(RuleError): upgrade_price(1, 2, 1, 20, 10)

    def test_debt_does_not_block_or_downgrade_luck(self):
        self.assertEqual(free_draw_tier(3, 100), 3)
        self.assertEqual(free_draw_tier(2, 100), 2)

    def test_atomic_purchase_expires_remainder_once(self):
        ledger = BasketLedger(50)
        quote = quote_basket('common', 3, [1], [], 0)
        self.assertEqual(quote['cost'], 20)
        receipt = ledger.commit(quote)
        self.assertEqual((receipt['spent'], receipt['expired'], ledger.balance), (20, 30, 0))
        with self.assertRaises(RuleError): ledger.commit(quote)

    def test_failed_basket_changes_nothing(self):
        ledger = BasketLedger(1)
        with self.assertRaises(RuleError): ledger.commit(quote_basket('common', 3, [], [], 0))
        self.assertEqual(ledger.balance, 1)
        self.assertIsNone(ledger.receipt)

    def test_debt_retained_on_free_poverty_commit(self):
        ledger = BasketLedger(0, 12)
        receipt = ledger.commit(quote_basket('poverty', 1, [], [], 12))
        self.assertEqual(receipt['debt_retained'], 12)
        with self.assertRaises(RuleError): quote_basket('poverty', 2, [], [], 12)

    def test_no_opportunity_no_clock_tax(self):
        clock = PassivityClock()
        self.assertEqual(clock.tick(100000), 0)
        self.assertEqual(clock.penalty, 0)

    def test_opportunity_anchored_interval(self):
        clock = PassivityClock(); clock.offer('choice')
        self.assertEqual(clock.tick(1199), 0)
        self.assertEqual(clock.tick(1), 1)

    def test_reading_and_pause_excluded(self):
        clock = PassivityClock(); clock.offer('choice')
        clock.tick(100000, reading=True); clock.tick(100000, active_gameplay=False)
        self.assertEqual(clock.penalty, 0)

    def test_take_resets_anchor_not_incurred_penalty(self):
        clock = PassivityClock(); clock.offer('first'); clock.tick(2399); clock.take('first'); clock.offer('second')
        self.assertEqual(clock.tick(1), 0)
        self.assertEqual(clock.penalty, 1)
        self.assertEqual(clock.tick(1199), 1)

    def test_closed_opportunity_no_travel_tax(self):
        clock = PassivityClock(); clock.offer('choice'); clock.tick(10); clock.close('choice'); clock.tick(100000)
        self.assertEqual(clock.penalty, 0)

    def test_passivity_lifetime_cap(self):
        clock = PassivityClock(); clock.offer('choice'); clock.tick(100000)
        self.assertEqual(clock.penalty, 6)

    def test_clock_roundtrip_and_corruption_atomic(self):
        clock = PassivityClock(); clock.offer('choice'); clock.tick(321)
        other = PassivityClock(); other.restore(clock.snapshot())
        self.assertEqual(clock.snapshot(), other.snapshot())
        value = clock.snapshot(); value['penalty'] = 7
        with self.assertRaises(RuleError): other.restore(value)
        self.assertEqual(clock.snapshot(), other.snapshot())

    def test_default_notice_verbatim(self):
        expected = "Definition not approved after three rounds. The reviewer has retained your submitted traits and inserted the reconciliation clause 'does what the role expects, and little else' in place of the missing one. This text is now the approved definition at version 1 and is the version that will be scored. Review may be re-opened once, at no cost, before the first death."
        review = load_rulebook()['review']
        self.assertEqual(review['default_notice_verbatim'], expected)
        self.assertTrue(review['default_retains_submitted_traits'])
        self.assertEqual(review['free_reopen_before_first_death'], 1)

    def test_pending_luck_memo_recorded(self):
        luck = load_rulebook()['luck']
        self.assertFalse(luck['pending_blocks_reincarnation'])
        self.assertTrue(luck['pending_before_new_draws'])
        self.assertTrue(luck['save_original_pool_version'])
        self.assertTrue(luck['pending_resolves_next_pool_build_fifo'])
        self.assertEqual(luck['bucket_weights'], {'weak_t1':60,'strong_t1':30,'tier_2':9,'tier_3':1})

    def test_hosted_policy_changed_not_old_three_fallbacks(self):
        policy = load_rulebook()['judge']
        self.assertEqual(policy['substitutes']['count'], 2)
        self.assertTrue(policy['substitutes']['may_be_local'])
        self.assertFalse(policy['hosted_primary']['aggregator_directory_is_proof'])


class AdapterV1Tests(unittest.TestCase):
    def setUp(self):
        self.case = cases()[0]

    def test_all_200_reference_cases_expected_outcome(self):
        fixtures = cases()
        self.assertEqual(len(fixtures), 200)
        for case in fixtures:
            result = JudgeAdapter(FixtureBackend(case['reference_response'])).evaluate(case['request'])
            self.assertEqual(result['status'], case['expected_status'], case['name'])
            if case['expected_total'] is not None:
                self.assertEqual(result['assessment']['total_score'], case['expected_total'])
            else:
                self.assertIn('historical_impact', result['reason'])
            self.assertFalse(result['language_model_backend'])

    def test_reference_cannot_be_confirmed(self):
        result = JudgeAdapter(FixtureBackend(self.case['reference_response'])).evaluate(self.case['request'])
        self.assertEqual(result['status'], 'provisional')
        self.assertTrue(result['provisional'])

    def test_local_backend_config_missing_stays_pending(self):
        with patch.dict('os.environ', {}, clear=True): backend = LocalOpenAIBackend()
        result = JudgeAdapter(backend).evaluate(self.case['request'])
        self.assertEqual(result['status'], 'pending')
        self.assertEqual(backend.attempts, 0)
        self.assertNotIn('assessment', result)

    def test_hosted_without_verified_session_zero_attempts(self):
        backend = HostedProxyBackend()
        result = JudgeAdapter(backend).evaluate(self.case['request'])
        self.assertEqual(result['status'], 'pending')
        self.assertEqual(backend.attempts, 0)

    def test_local_backend_cannot_exfiltrate_to_external_host(self):
        backend = LocalOpenAIBackend('http://example.invalid/v1', 'LOCAL-TEST-FIXTURE')
        result = JudgeAdapter(backend).evaluate(self.case['request'])
        self.assertEqual(result['status'], 'pending')
        self.assertEqual(backend.attempts, 0)

    def test_invented_role_axis_rejected(self):
        response = copy.deepcopy(self.case['reference_response']); response['role_score'] = 10
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_wrong_quote_discarded(self):
        response = copy.deepcopy(self.case['reference_response']); response['assessments'][0]['citation'] = 'Not a logged line.'
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_score_without_citation_discarded(self):
        response = copy.deepcopy(self.case['reference_response']); del response['assessments'][0]['citation']
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_omitted_act_discarded(self):
        response = copy.deepcopy(self.case['reference_response']); response['assessments'] = []
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_duplicate_act_discarded(self):
        response = copy.deepcopy(self.case['reference_response']); response['assessments'].append(copy.deepcopy(response['assessments'][0]))
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_wrong_arithmetic_discarded(self):
        response = copy.deepcopy(self.case['reference_response']); response['assessments'][0]['score'] = 999
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_request_tampering_discarded(self):
        request = copy.deepcopy(self.case['request']); request['events'][0]['stakes'] = 8
        result = JudgeAdapter(FixtureBackend(self.case['reference_response'])).evaluate(request)
        self.assertEqual(result['status'], 'pending')
        self.assertEqual(result['reason'], 'stale_or_modified_request')

    def test_no_definition_version_rewrite(self):
        response = copy.deepcopy(self.case['reference_response']); response['assessments'][0]['definition_version'] = 2
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_oversize_request_not_truncated(self):
        events = copy.deepcopy(self.case['request']['events']); events[0]['text'] = 'a' * 20000
        with self.assertRaises(RuleError):
            make_request(self.case['request']['body_id'], self.case['request']['definitions'], events, 'Died.')

    def test_rulebook_slice_excludes_price_and_profile_roster(self):
        self.assertEqual(set(self.case['request']['rulebook_slice']), {'roles', 'faith'})
        self.assertNotIn('profiles', self.case['request'])

    def test_bool_score_rejected(self):
        response = copy.deepcopy(self.case['reference_response']); response['total_score'] = True
        with self.assertRaises(RuleError): assess(response, self.case['request'])

    def test_partial_historical_floor_is_released(self):
        case = next(c for c in cases() if c['name'].startswith('historical_floor'))
        result = JudgeAdapter(FixtureBackend(case['reference_response'])).evaluate(case['request'])
        self.assertEqual(result['status'], 'provisional')
        self.assertEqual(result['assessment']['total_score'], 4)

    def test_default_role_duties_cannot_be_invented_at_death(self):
        definitions = copy.deepcopy(self.case['request']['definitions']); definitions['1']['default_applied'] = True
        with self.assertRaises(RuleError):
            make_request(self.case['request']['body_id'], definitions, self.case['request']['events'], 'Died.')

    def test_schema_has_no_role_scoring_axis(self):
        schema = response_schema()
        self.assertFalse(schema['additionalProperties'])
        self.assertNotIn('role', schema['properties']['assessments']['items']['properties'])


class LocalTransportMockTests(unittest.TestCase):
    """Mocked HTTP exercises wire translation; it is NOT inference."""
    def setUp(self):
        self.case = cases()[0]

    def _call(self, model='LOCAL-TEST-FIXTURE', content=None):
        from unittest.mock import MagicMock
        backend = LocalOpenAIBackend('http://127.0.0.1:18080/v1', 'LOCAL-TEST-FIXTURE')
        envelope = {'model': model, 'choices': [{'message': {'content': content if content is not None else json.dumps(self.case['reference_response'])}}]}
        response = MagicMock(); response.__enter__.return_value.read.return_value = json.dumps(envelope).encode()
        opener = MagicMock(); opener.open.return_value = response
        with patch('urllib.request.build_opener', return_value=opener):
            result = JudgeAdapter(backend).evaluate(self.case['request'])
        return backend, opener, result

    def test_mocked_local_wire_uses_frozen_schema_temp_and_seed(self):
        backend, opener, result = self._call()
        request = opener.open.call_args.args[0]
        payload = json.loads(request.data)
        self.assertEqual(payload['temperature'], 0)
        self.assertEqual(payload['seed'], 447)
        self.assertEqual(payload['response_format']['json_schema']['schema'], response_schema())
        self.assertNotIn('Authorization', request.headers)
        self.assertEqual(result['status'], 'provisional')
        self.assertEqual(backend.parsed_json_responses, 1)

    def test_mocked_wrong_model_identity_stays_pending(self):
        _, _, result = self._call(model='WRONG-TEST-MODEL')
        self.assertEqual(result['status'], 'pending')
        self.assertNotIn('assessment', result)

    def test_mocked_invalid_json_is_not_a_success(self):
        backend, _, result = self._call(content='not JSON')
        self.assertEqual(result['status'], 'pending')
        self.assertEqual(backend.completion_envelopes, 1)
        self.assertEqual(backend.parsed_json_responses, 0)


class FrozenContractTests(unittest.TestCase):
    def test_response_schema_matches_frozen_contract_and_hash(self):
        root = Path(__file__).resolve().parents[1]
        contract = json.loads((root / 'assets/rules/judge_adapter_v1.contract.json').read_text())
        self.assertEqual(contract['backend_response_schema'], response_schema())
        self.assertEqual(digest(contract), (root / 'assets/rules/judge_adapter_v1.contract.sha256').read_text().strip())

    def test_request_fields_match_frozen_contract(self):
        root = Path(__file__).resolve().parents[1]
        contract = json.loads((root / 'assets/rules/judge_adapter_v1.contract.json').read_text())
        self.assertEqual(set(cases()[0]['request']), set(contract['request_required_fields']))
