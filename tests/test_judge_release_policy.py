from datetime import date
import unittest
from edenvale_judge.release_policy import judge_mode
from edenvale_judge.rules import RuleError


class ReleasePolicyTests(unittest.TestCase):
    def test_cutoff_is_23_december_not_assumed_sprint(self):
        for day in (3, 22, 23):
            self.assertEqual(judge_mode(date(2026, 12, day)), 'pending_hosted_qualification')
        self.assertEqual(judge_mode(date(2026, 12, 24)), 'local_provisional_demo_isolated_save')

    def test_production_never_silently_falls_back(self):
        self.assertEqual(judge_mode(date(2027, 1, 1), release='production'), 'pending_hosted_launch_gate')

    def test_verified_session_is_not_qualification(self):
        self.assertEqual(judge_mode(date(2026, 12, 24), verified_session=True), 'pending_hosted_qualification')

    def test_qualified_hosted_needs_session(self):
        self.assertEqual(judge_mode(date(2026, 12, 24), verified_session=True, qualified_hosted=True), 'hosted_qualified')
        self.assertNotEqual(judge_mode(date(2026, 12, 3), qualified_hosted=True), 'hosted_qualified')

    def test_invalid_inputs(self):
        with self.assertRaises(RuleError):
            judge_mode('2026-12-24')
        with self.assertRaises(RuleError):
            judge_mode(date(2026, 12, 24), release='other')
