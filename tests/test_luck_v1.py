import unittest
from edenvale_judge.luck import LuckQueue
from edenvale_judge.rules import RuleError


def pool(retired=(), built=True, version='pool-1'):
    entries = [{'id': f'p{i:02}', 'tier': i % 3 + 1, 'strength': 'weak' if i % 2 else 'strong',
                'built': built, 'tested': True, 'setting_fit': True} for i in range(60)]
    return LuckQueue.pool(version, entries, retired)


def seed_for(tier):
    for seed in range(1000):
        roll = LuckQueue._index(seed, 'body', 'bucket', 100)
        if (tier == 2 and 90 <= roll < 99) or (tier == 3 and roll == 99):
            return seed
    raise AssertionError('no seed')


class LuckQueueTests(unittest.TestCase):
    def test_unbuilt_pool_pending_not_a_free_power(self):
        q = LuckQueue()
        receipt = q.draw('body', 'era', 0, pool(built=False))
        self.assertEqual(receipt['status'], 'pending')
        self.assertEqual(q.holdings, [])

    def test_original_tier_seed_and_pool_are_logged(self):
        q = LuckQueue(); seed = seed_for(2)
        r = q.draw('body', 'era', seed, pool([2]))
        self.assertEqual(r['original_rolled_tier'], 2)
        self.assertEqual(r['granted_tier'], 1)
        self.assertEqual(r['original_pool_version'], 'pool-1')
        self.assertEqual(r['seed'], seed)

    def test_pending_restores_original_tier_when_it_returns(self):
        q = LuckQueue(); seed = seed_for(2)
        r = q.draw('body', 'era', seed, pool([1, 2]))
        self.assertEqual(r['status'], 'pending')
        q.rebuild(pool(version='pool-2'))
        r = q.snapshot()['receipts'][0]
        self.assertEqual(r['granted_tier'], 2)
        self.assertEqual(r['original_rolled_tier'], 2)
        self.assertEqual(r['original_pool_version'], 'pool-1')
        self.assertEqual(r['resolved_pool_version'], 'pool-2')

    def test_existing_holders_keep_their_power(self):
        q = LuckQueue(); q.draw('body', 'era', seed_for(2), pool())
        before = q.snapshot()
        q.rebuild(pool([1, 2, 3], version='retired'))
        self.assertEqual(q.snapshot(), before)

    def test_no_reroll_no_duplicate_per_era(self):
        q = LuckQueue(); original = q.draw('body', 'era', 0, pool())
        self.assertEqual(q.draw('body', 'era', 0, pool()), original)
        with self.assertRaises(RuleError):
            q.draw('body', 'era', 1, pool())
        for i in range(150):
            q.draw(f'body-{i}', 'era', i, pool())
        ids = [h['power_id'] for h in q.holdings]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertTrue(any(r['status'] == 'pending' for r in q.receipts))

    def test_fifo_before_new_draw(self):
        q = LuckQueue()
        q.draw('first', 'era', 1, pool(built=False))
        q.draw('second', 'era', 2, pool(built=False))
        q.draw('new', 'era', 3, pool())
        self.assertEqual([h['body_id'] for h in q.holdings], ['first', 'second', 'new'])

    def test_no_cascade_even_when_other_tier_has_powers(self):
        q = LuckQueue()
        r = q.draw('body', 'era', seed_for(3), pool([2, 3]))
        self.assertEqual(r['status'], 'pending')
        self.assertEqual(r['pending_reason'], 'adjacent_tier_retired_no_cascade')

    def test_snapshot_cannot_mutate_holdings(self):
        q = LuckQueue(); q.draw('body', 'era', 0, pool())
        snapshot = q.snapshot(); snapshot['holdings'].clear()
        self.assertEqual(len(q.holdings), 1)


if __name__ == '__main__':
    unittest.main()
