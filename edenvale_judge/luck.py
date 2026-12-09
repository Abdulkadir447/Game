"""Seeded v1 pending-grant domain. Not the legacy AcademyStart luck mechanism.

Only trusted engine-built/tested pool entries are accepted. No catalogue row here
implements a power. An empty/unbuilt pool queues grants rather than awarding one.
"""
import copy
from .rules import RuleError, digest, integer, retired_grant_tier


class LuckQueue:
    def __init__(self):
        self.receipts = []
        self.holdings = []

    @staticmethod
    def pool(version, entries, retired=()):
        if not isinstance(version, str) or not version or not isinstance(entries, list):
            raise RuleError('invalid_pool')
        retired = sorted(set(retired))
        for tier in retired:
            integer(tier, 1, 3)
        eligible, seen = [], set()
        for entry in entries:
            if not isinstance(entry, dict) or not isinstance(entry.get('id'), str) or not entry['id'] or entry['id'] in seen:
                raise RuleError('invalid_or_duplicate_pool_id')
            seen.add(entry['id'])
            integer(entry.get('tier'), 1, 3)
            if entry['tier'] == 1 and entry.get('strength') not in ('weak', 'strong'):
                raise RuleError('missing_t1_strength')
            if all(entry.get(key) is True for key in ('built', 'tested', 'setting_fit')):
                eligible.append(copy.deepcopy(entry))
        return {'version': version, 'entries': sorted(eligible, key=lambda e: e['id']), 'retired': retired}

    @staticmethod
    def _index(seed, body_id, salt, n):
        # Stable across Python versions, independent of global PRNG state.
        return int(digest([seed, body_id, salt]), 16) % n

    def _resolve(self, receipt, pool):
        if receipt['status'] == 'granted':
            return  # Retirement never strips existing holdings.
        tier = retired_grant_tier(receipt['original_rolled_tier'], pool['retired'])
        if tier is None:
            receipt['pending_reason'] = 'adjacent_tier_retired_no_cascade'
            return
        if sum(e['tier'] not in pool['retired'] for e in pool['entries']) < 40:
            receipt['pending_reason'] = 'fewer_than_40_built_tested_powers'
            return
        held = {h['power_id'] for h in self.holdings if h['era_id'] == receipt['era_id']}
        candidates = [e for e in pool['entries'] if e['tier'] == tier and e['id'] not in held]
        # A non-retired T1 draw keeps its weak/strong bucket. A retirement step
        # specifies a tier, not an invented second bucket roll.
        if tier == 1 and receipt['original_rolled_tier'] == 1:
            strength = 'weak' if receipt['bucket'] == 'weak_t1' else 'strong'
            candidates = [e for e in candidates if e['strength'] == strength]
        if not candidates:
            receipt['pending_reason'] = 'eligible_pool_exhausted'
            return
        choice = candidates[self._index(receipt['seed'], receipt['body_id'], 'power:' + digest(pool), len(candidates))]
        receipt.update(status='granted', power_id=choice['id'], granted_tier=tier,
                       resolved_pool_version=pool['version'], resolved_pool_hash=digest(pool))
        receipt.pop('pending_reason', None)
        self.holdings.append({'body_id': receipt['body_id'], 'era_id': receipt['era_id'],
                              'power_id': choice['id'], 'tier': tier})

    def rebuild(self, pool):
        # The public pool constructor is also the validation boundary.
        pool = self.pool(pool['version'], pool['entries'], pool['retired'])
        for receipt in self.receipts:
            self._resolve(receipt, pool)
        return copy.deepcopy(self.receipts)

    def draw(self, body_id, era_id, seed, pool):
        if not isinstance(body_id, str) or not body_id or not isinstance(era_id, str) or not era_id:
            raise RuleError('invalid_draw_identity')
        integer(seed, 0)
        pool = self.pool(pool['version'], pool['entries'], pool['retired'])
        for receipt in self.receipts:
            if receipt['body_id'] == body_id:
                if receipt['era_id'] != era_id or receipt['seed'] != seed:
                    raise RuleError('draw_already_logged_no_reroll')
                return copy.deepcopy(receipt)
        self.rebuild(pool)  # FIFO pending grants always precede a new draw.
        roll = self._index(seed, body_id, 'bucket', 100)
        bucket, tier = ('weak_t1', 1) if roll < 60 else ('strong_t1', 1) if roll < 90 else ('tier_2', 2) if roll < 99 else ('tier_3', 3)
        receipt = {'body_id': body_id, 'era_id': era_id, 'seed': seed, 'roll': roll,
                   'bucket': bucket, 'original_rolled_tier': tier,
                   'original_pool_version': pool['version'], 'original_pool_hash': digest(pool),
                   'status': 'pending'}
        self.receipts.append(receipt)
        self._resolve(receipt, pool)
        return copy.deepcopy(receipt)

    def snapshot(self):
        return copy.deepcopy({'receipts': self.receipts, 'holdings': self.holdings})
