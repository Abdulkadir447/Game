"""Offline integrity/safety checks. No network and no lifecycle scripts executed."""
import base64
import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location('sync_agent_toolkit', ROOT / 'tools/sync_agent_toolkit.py')
SYNC = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(SYNC)


class AgentToolkitTests(unittest.TestCase):
    def test_all_pinned_downloads_match_size_and_both_hashes(self):
        self.assertEqual(SYNC.sync(), 141)

    def test_every_requested_repository_has_an_explicit_decision_and_evidence(self):
        catalog = json.loads((ROOT / 'tooling/catalog.json').read_text())
        entries = catalog['entries']
        self.assertEqual(len(entries), 37)
        self.assertEqual(len({e['requested_repo'] for e in entries}), len(entries))
        for entry in entries:
            self.assertTrue(entry['decision'])
            self.assertTrue(entry['reason'])
            self.assertRegex(entry['reviewed_revision'], r'^[0-9a-f]{40}$')
            self.assertTrue(all(url.startswith('https://github.com/') for url in entry['evidence']))
        self.assertEqual({e['requested_repo'] for e in entries if e['decision'] == 'installed-tested'}, {
            'wrong-nebula/forma', 'maximilianfeix/plinkfx', 'zeux/meshoptimizer'})

    def test_runtime_dependencies_are_exact_zero_transitive_and_scripts_disabled(self):
        package = json.loads((ROOT / 'tooling/agent/package.json').read_text())
        lock = json.loads((ROOT / 'tooling/agent/package-lock.json').read_text())
        self.assertEqual(len(package['dependencies']), 3)
        self.assertEqual(len(lock['packages']), 4)
        self.assertTrue(package['private'])
        for name, version in package['dependencies'].items():
            self.assertRegex(version, r'^\d+\.\d+\.\d+$')
            entry = lock['packages']['node_modules/' + name]
            self.assertEqual(entry['version'], version)
            self.assertTrue(entry['integrity'].startswith('sha512-'))
            self.assertTrue(entry['resolved'].startswith('https://registry.npmjs.org/'))
            self.assertFalse(entry.get('hasInstallScript', False))
        workflow = (ROOT / '.github/workflows/agent-tools.yml').read_text()
        self.assertIn('--ignore-scripts', workflow)

    def test_paths_reject_traversal_absolute_and_external_destinations(self):
        for path in ['../outside', '/tmp/outside', 'scripts/game.gd', 'tooling/vendor/../../project.godot', 'tooling\\vendor\\bad']:
            with self.subTest(path=path), self.assertRaises(ValueError):
                SYNC.destination(ROOT, path)

    def test_paths_reject_symlink_escapes(self):
        with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as outside:
            root = Path(folder)
            (root / 'tooling').mkdir()
            (root / 'tooling/vendor').symlink_to(Path(outside), target_is_directory=True)
            with self.assertRaises(ValueError):
                SYNC.destination(root, 'tooling/vendor/test.txt')

    def test_modified_download_is_detected_and_not_overwritten(self):
        with tempfile.TemporaryDirectory() as folder:
            root, lock, entry = self.fixture(Path(folder))
            target = root / entry['destination']
            target.parent.mkdir(parents=True)
            target.write_bytes(b'user edit')
            with patch.object(subprocess, 'run') as network:
                with self.assertRaises(ValueError):
                    SYNC.sync(root, fetch=True, lock=lock)
                network.assert_not_called()
            self.assertEqual(target.read_bytes(), b'user edit')

    def test_fetches_only_verified_missing_blob(self):
        with tempfile.TemporaryDirectory() as folder:
            root, lock, entry = self.fixture(Path(folder))
            payload = json.dumps({'encoding': 'base64', 'size': entry['size'], 'content': base64.b64encode(b'hello\n').decode()})
            with patch.object(subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, payload)) as network:
                self.assertEqual(SYNC.sync(root, fetch=True, lock=lock), 1)
                self.assertEqual(network.call_args.args[0], ['gh', 'api', 'repos/owner/tool/git/blobs/' + entry['git_blob_sha']])
            self.assertEqual((root / entry['destination']).read_bytes(), b'hello\n')

    def test_bad_blob_is_rejected_before_writing(self):
        with tempfile.TemporaryDirectory() as folder:
            root, lock, entry = self.fixture(Path(folder))
            payload = json.dumps({'encoding': 'base64', 'size': entry['size'], 'content': base64.b64encode(b'wrong\n').decode()})
            with patch.object(subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, payload)):
                with self.assertRaises(ValueError):
                    SYNC.sync(root, fetch=True, lock=lock)
            self.assertFalse((root / entry['destination']).exists())

    def test_vendor_material_is_excluded_from_godot_and_game_package(self):
        self.assertTrue((ROOT / 'tooling/.gdignore').exists())
        spec = importlib.util.spec_from_file_location('package_game_for_toolkit_test', ROOT / 'tools/package_android_project.py')
        packager = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(packager)
        self.assertFalse(any('tooling' in path.relative_to(ROOT).parts for path in packager.runtime_files()))

    @staticmethod
    def fixture(root):
        data = b'hello\n'
        entry = {'repo': 'owner/tool', 'revision': 'a' * 40,
                 'git_blob_sha': hashlib.sha1(b'blob 6\0' + data).hexdigest(),
                 'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data),
                 'destination': 'tooling/vendor/test/file.txt'}
        lock = root / 'lock.json'
        lock.write_text(json.dumps({'schema': 1, 'files': [entry]}))
        return root, lock, entry
