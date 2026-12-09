"""Approved rulebook v1, isolated from legacy demo economics.

Engine arithmetic is NOT local language-model inference. The resolved historical
floor is independent of the ordinary allowance and its net-fidelity settlement cap.
"""
import copy
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RULEBOOK_PATH = ROOT / 'assets/rules/rulebook_v1.json'


class RuleError(ValueError):
    pass


def canonical(value):
    return json.dumps(value, sort_keys=True, ensure_ascii=False, separators=(',', ':'), allow_nan=False)


def digest(value):
    return hashlib.sha256(canonical(value).encode()).hexdigest()


def load_rulebook():
    value = json.loads(RULEBOOK_PATH.read_text())
    if digest(value) != RULEBOOK_PATH.with_suffix('.sha256').read_text().strip():
        raise RuleError('rulebook_hash_mismatch')
    return value


def integer(value, minimum=None, maximum=None):
    if type(value) is not int or (minimum is not None and value < minimum) or (maximum is not None and value > maximum):
        raise RuleError('invalid_integer')
    return value


def trait_price(personality_count):
    rules = load_rulebook()['creation']
    integer(personality_count, 1, rules['maximum_traits'])
    return sum(rules['personality_trait_marginal_prices'][:personality_count])


def validate_definition(definition, personality_traits, physical_deviations, band_physical_facts, token_count, token_budget):
    """Token count must come from the selected tokenizer, never character estimates.

    Semantic claim/PG/reconciliation checks still require the reviewer. Physical
    facts are engine-entitled properties, not free-form player stat grants.
    """
    review = load_rulebook()['review']
    if not isinstance(definition, str) or not definition.strip() or len(definition) > review['maximum_definition_characters']:
        raise RuleError('definition_character_limit')
    if not isinstance(personality_traits, list) or not all(isinstance(x, str) and x for x in personality_traits):
        raise RuleError('invalid_personality_traits')
    if len(set(personality_traits)) != len(personality_traits):
        raise RuleError('duplicate_trait_id')
    trait_price(len(personality_traits))
    if not isinstance(physical_deviations, list) or not isinstance(band_physical_facts, list):
        raise RuleError('invalid_physical_envelope')
    if any(not isinstance(x, str) or x not in band_physical_facts for x in physical_deviations):
        raise RuleError('physical_claim_exceeds_band')
    integer(token_count, 1)
    integer(token_budget, 1)
    if token_count > token_budget:
        raise RuleError('definition_token_envelope')
    return {'valid_structurally': True, 'semantic_approval': False,
            'personality_premium': trait_price(len(personality_traits)), 'physical_premium': 0}


def body_price(band, personality_count, era_bands=(), sovereignty=False):
    rules = load_rulebook()['creation']
    if band not in rules['band_prices']:
        raise RuleError('unknown_band')
    if band in rules['era_gate_bands'] and band not in era_bands:
        raise RuleError('station_unavailable_in_era')
    if band == 'sovereign' and sovereignty is not True:
        raise RuleError('sovereignty_unavailable')
    return rules['band_prices'][band] + trait_price(personality_count)


def carry_price(tiers):
    rules = load_rulebook()['carry']
    if not isinstance(tiers, list) or len(tiers) > rules['maximum_slots']:
        raise RuleError('carry_slot_cap')
    total = 0
    for index, tier in enumerate(tiers):
        integer(tier, 1, 3)
        total += rules['slot_prices'][str(tier)][index]
    return total


def upgrade_price(current_tier, desired_tier, debt, meaningful_uses=0, distinct_scenes=0,
                  power_field=None, achievement=None):
    rules = load_rulebook()['cheats']
    integer(debt, 0)
    integer(current_tier, 0, 2)
    integer(desired_tier, 1, 3)
    if debt:
        raise RuleError('debt_blocks_purchase_or_upgrade')
    if desired_tier != current_tier + 1:
        raise RuleError('no_purchased_tier_skip')
    if desired_tier == 2:
        integer(meaningful_uses, 0)
        integer(distinct_scenes, 0)
        if meaningful_uses < rules['tier_2_meaningful_uses'] or distinct_scenes < rules['tier_2_distinct_scenes']:
            raise RuleError('use_gate_not_met')
    if desired_tier == 3:
        if (not isinstance(power_field, str) or not power_field or not isinstance(achievement, dict)
                or achievement.get('engine_certified') is not True
                or achievement.get('kind') not in ('research', 'creation')
                or achievement.get('field') != power_field):
            raise RuleError('same_field_certified_achievement_required')
    return rules['incremental_prices'][str(desired_tier)]


def free_draw_tier(rolled_tier, debt):
    integer(rolled_tier, 1, 3)
    integer(debt, 0)
    return rolled_tier  # Neither debt nor unpaid upgrade gates downgrade a free grant.


def quote_basket(band, personality_count, carry_tiers, cheat_costs, debt, era_bands=(), sovereignty=False):
    integer(debt, 0)
    if not isinstance(cheat_costs, list):
        raise RuleError('invalid_cheat_costs')
    for price in cheat_costs:
        integer(price, 1)
    # Costs must be quoted by trusted acquisition code, never a client claim.
    total = body_price(band, personality_count, era_bands, sovereignty) + carry_price(carry_tiers) + sum(cheat_costs)
    if debt and (band != 'poverty' or total != 0):
        raise RuleError('debt_allows_free_poverty_only')
    return {'band': band, 'personality_count': personality_count, 'carry_tiers': copy.deepcopy(carry_tiers),
            'cheat_costs': copy.deepcopy(cheat_costs), 'cost': total, 'rulebook_hash': digest(load_rulebook())}


class BasketLedger:
    """One atomic basket per settlement; failed purchase changes nothing."""
    def __init__(self, balance, debt=0):
        integer(balance, 0)
        integer(debt, 0)
        if balance and debt:
            raise RuleError('settle_debt_before_purchases')
        self.balance, self.debt, self.receipt = balance, debt, None

    def commit(self, trusted_quote):
        if self.receipt is not None:
            raise RuleError('basket_already_committed')
        if trusted_quote.get('rulebook_hash') != digest(load_rulebook()):
            raise RuleError('stale_quote')
        cost = integer(trusted_quote.get('cost'), 0)
        # The quote must originate from quote_basket in the trusted engine, not HTTP.
        if self.debt and (trusted_quote.get('band') != 'poverty' or cost):
            raise RuleError('debt_blocks_purchase')
        if cost > self.balance:
            raise RuleError('unaffordable')
        receipt = {'basket_hash': digest(trusted_quote), 'spent': cost,
                   'expired': self.balance - cost, 'debt_retained': self.debt}
        self.balance = 0
        self.receipt = receipt
        return copy.deepcopy(receipt)


class PassivityClock:
    def __init__(self):
        self.opportunities = set()
        self.unanswered_active_seconds = 0
        self.penalty = 0

    def offer(self, event_id):
        if not isinstance(event_id, str) or not event_id:
            raise RuleError('invalid_opportunity')
        self.opportunities.add(event_id)

    def close(self, event_id):
        self.opportunities.discard(event_id)

    def take(self, event_id):
        if event_id not in self.opportunities:
            raise RuleError('opportunity_not_available')
        self.opportunities.discard(event_id)
        self.unanswered_active_seconds = 0  # Already incurred life penalties remain.

    def tick(self, seconds, active_gameplay=True, reading=False):
        integer(seconds, 0)
        if not self.opportunities or active_gameplay is not True or reading is True:
            return 0
        self.unanswered_active_seconds += seconds
        interval = load_rulebook()['faith']['passivity']['interval_active_seconds']
        newly_due, self.unanswered_active_seconds = divmod(self.unanswered_active_seconds, interval)
        old = self.penalty
        self.penalty = min(load_rulebook()['faith']['passivity']['cap'], self.penalty + newly_due)
        return self.penalty - old

    def snapshot(self):
        return {'opportunities': sorted(self.opportunities), 'unanswered_active_seconds': self.unanswered_active_seconds,
                'penalty': self.penalty, 'rulebook_hash': digest(load_rulebook())}

    def restore(self, value):
        if not isinstance(value, dict) or value.get('rulebook_hash') != digest(load_rulebook()):
            raise RuleError('passivity_snapshot_policy')
        items = value.get('opportunities')
        if not isinstance(items, list) or any(not isinstance(x, str) or not x for x in items) or len(set(items)) != len(items):
            raise RuleError('passivity_snapshot_opportunities')
        seconds = integer(value.get('unanswered_active_seconds'), 0, 1199)
        penalty = integer(value.get('penalty'), 0, 6)
        self.opportunities, self.unanswered_active_seconds, self.penalty = set(items), seconds, penalty


class ImpactAllowance:
    """Per-life F/I/B accumulator; the one historical floor is outside normal B."""
    def __init__(self, remaining=12, floor_used=False):
        self.remaining = integer(remaining, 0, 12)
        if type(floor_used) is not bool:
            raise RuleError('invalid_floor_state')
        self.floor_used = floor_used

    def award(self, fidelity_base, stakes, impact_kind, world_state_cited=False):
        integer(fidelity_base)
        integer(stakes)
        if fidelity_base not in (-2, 0, 1, 2) or stakes not in (1, 2, 4, 8):
            raise RuleError('invalid_fidelity_stakes')
        if impact_kind not in ('none', 'local', 'community', 'historical'):
            raise RuleError('invalid_impact_kind')
        F = fidelity_base * stakes
        if F <= 0:
            return 0
        if impact_kind == 'historical' and world_state_cited is not True:
            return 0
        if impact_kind == 'historical' and F < 3 and not self.floor_used:
            self.floor_used = True
            return 3
        I = min(load_rulebook()['faith']['impact_raw'][impact_kind], F, self.remaining)
        self.remaining -= I
        return I

    def snapshot(self):
        return {'remaining': self.remaining, 'floor_used': self.floor_used}


def retired_grant_tier(original_rolled_tier, retired_tiers):
    """Pending grants only. Never apply retirement to an existing holder."""
    integer(original_rolled_tier, 1, 3)
    if any(type(t) is not int or t not in (1, 2, 3) for t in retired_tiers):
        raise RuleError('invalid_retired_tier')
    if original_rolled_tier not in retired_tiers:
        return original_rolled_tier
    adjacent = 2 if original_rolled_tier == 1 else original_rolled_tier - 1
    return adjacent if adjacent not in retired_tiers else None
