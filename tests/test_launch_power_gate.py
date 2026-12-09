import copy
import json
import unittest
from tools.package_android_project import launch_pool_ready, ROOT


class LaunchGateTests(unittest.TestCase):
    def test_real_eight_pool_cannot_launch(self):
        self.assertFalse(launch_pool_ready())

    def test_forty_must_be_unique_and_built(self):
        entry = json.loads((ROOT / 'assets/rules/eligible_powers_v1.json').read_text())['entries'][0]
        entries = [dict(copy.deepcopy(entry), id=f'TEST-ONLY-{i}') for i in range(40)]
        self.assertTrue(launch_pool_ready({'entries': entries}))
        entries[-1]['built'] = False
        self.assertFalse(launch_pool_ready({'entries': entries}))
        entries[-1]['built'] = True
        entries[-1]['id'] = entries[0]['id']
        self.assertFalse(launch_pool_ready({'entries': entries}))
