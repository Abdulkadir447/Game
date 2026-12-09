import copy
import json
import unittest
import subprocess
import sys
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

    def test_launch_command_refuses_eight_before_packaging(self):
        result = subprocess.run([sys.executable, str(ROOT / 'tools/package_android_project.py'), '--launch'], capture_output=True, text=True)
        self.assertEqual(result.returncode, 2)
        self.assertIn('Launch blocked', result.stderr)

    def test_machine_authority_distinguishes_launch_and_admission(self):
        luck = json.loads((ROOT / 'assets/rules/rulebook_v1.json').read_text())['luck']
        self.assertEqual(luck['minimum_built_tested_setting_fit_pool'], 40)
        self.assertEqual(luck['minimum_launch_pool'], 40)
        self.assertEqual(luck['playtest_admission_minimum'], 8)
        self.assertEqual(luck['maximum_pending_per_player'], 3)
