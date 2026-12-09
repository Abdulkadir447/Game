import hashlib
import json
from pathlib import Path
import unittest
from tools.package_android_project import runtime_files

ROOT = Path(__file__).resolve().parents[1]


class CC0AcquisitionTests(unittest.TestCase):
    def test_all_pinned_source_files_match_manifest(self):
        rows = json.loads((ROOT / 'reference_assets/humans/manifest.json').read_text())
        self.assertEqual(len(rows), 7)
        for row in rows:
            data = (ROOT / row['path']).read_bytes()
            self.assertEqual(len(data), row['bytes'])
            self.assertEqual(hashlib.sha256(data).hexdigest(), row['sha256'])
            self.assertEqual(hashlib.sha1(f'blob {len(data)}\0'.encode() + data).hexdigest(), row['git_blob'])
            self.assertFalse(row['runtime_use'])
            self.assertIn(row['commit'], row['source'])

    def test_reference_sources_never_enter_runtime_package(self):
        self.assertTrue((ROOT / 'reference_assets/.gdignore').exists())
        self.assertFalse(any('reference_assets' in path.parts for path in runtime_files()))

    def test_code_and_asset_notices_are_separate(self):
        notices = ROOT / 'reference_assets/humans/mpfb'
        self.assertIn('CC0', (notices / 'LICENSE.ASSETS.md').read_text())
        self.assertIn('GNU GENERAL PUBLIC LICENSE', (notices / 'LICENSE.CODE.md').read_text())
        self.assertTrue((ROOT / 'reference_assets/humans/blender-studio-derived/LICENSE.md').exists())

    def test_raw_sources_are_not_marked_production_ready(self):
        rows = json.loads((ROOT / 'docs/validation/resolved-v1/human-base-audit.json').read_text())
        self.assertEqual(len(rows), 3)
        for row in rows:
            self.assertFalse(row['runtime_ready'])
            self.assertIn('minimum_four_face_blends', row['fails'])

    def test_package_contains_single_rules_authority_guide(self):
        files = set(runtime_files())
        for path in ('docs/RULEBOOK_V1.md', 'docs/IMPLEMENTATION_STATUS.md', 'assets/rules/rulebook_v1.json'):
            self.assertIn(ROOT / path, files)


if __name__ == '__main__':
    unittest.main()
