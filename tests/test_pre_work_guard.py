"""The cheap pre-work assertion must refuse an initial/reopened clone."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class PreWorkGuardTests(unittest.TestCase):
    def test_verified_ancestor_exists_on_current_branch(self):
        result = subprocess.run(['bash', str(ROOT / 'tools/pre_work.sh')], cwd=ROOT, capture_output=True)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_missing_verified_object_fails_loudly_not_like_new_work(self):
        with tempfile.TemporaryDirectory() as temp:
            subprocess.run(['git', 'init', '-q', temp], check=True, capture_output=True)
            result = subprocess.run(['bash', str(ROOT / 'tools/pre_work.sh')], cwd=temp, capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn('STOP:', result.stderr)
