"""Offline asset/provenance/package checks; engine behavior is tested separately."""
import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
import wave
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]


class DemoAssetTests(unittest.TestCase):
    def test_audio_is_pinned_cc0_pcm_with_matching_hashes(self):
        folder = ROOT / 'assets/audio/demo'
        provenance = json.loads((folder / 'PROVENANCE.json').read_text())
        self.assertEqual(provenance['license'], 'CC0-1.0')
        self.assertEqual(provenance['version'], '0.3.0')
        self.assertEqual(len(provenance['files']), 6)
        self.assertIn('CC0 1.0 Universal', (folder / 'LICENSE-SOUNDS.txt').read_text())
        for entry in provenance['files']:
            path = folder / entry['file']
            self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), entry['sha256'])
            with wave.open(str(path)) as audio:
                self.assertEqual(audio.getframerate(), 48000)
                self.assertEqual(audio.getnchannels(), 1)
                self.assertEqual(audio.getsampwidth(), 2)
                self.assertEqual(audio.getnframes(), entry['frames'])

    def test_demo_is_default_but_previous_3d_and_2d_scenes_are_preserved(self):
        project = (ROOT / 'project.godot').read_text()
        self.assertIn('run/main_scene="res://scenes/VillageDemo.tscn"', project)
        for name in ['VillageDemo', 'Refuge3D', 'LifeCourtyard', 'CombatRoom', 'Main']:
            self.assertTrue((ROOT / f'scenes/{name}.tscn').exists())
        self.assertIn('"4.3", "GL Compatibility"', project)
        self.assertIn('enabled=PackedStringArray()', project)
        self.assertIn('config/name="Ash & Echo — 3D Prototype"', project)  # Preserve user:// location

    def test_runtime_uses_no_network_or_build_tools(self):
        for name in ['demo_world', 'demo_actor', 'first_hunt', 'village_demo']:
            source = (ROOT / f'scripts/{name}.gd').read_text()
            for forbidden in ['HTTPRequest', 'OS.execute', 'node_modules', 'api_key', 'bpy', 'sculta-3d']:
                self.assertNotIn(forbidden, source)

    def test_clean_demo_package_contains_its_guides_and_license(self):
        spec = importlib.util.spec_from_file_location('demo_packager', ROOT / 'tools/package_android_project.py')
        packager = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(packager)
        with tempfile.TemporaryDirectory() as folder:
            with ZipFile(packager.build(Path(folder) / 'demo.zip')) as archive:
                self.assertIsNone(archive.testzip())
                prefix = 'KanoDash-Prototype/'
                for name in ['scenes/VillageDemo.tscn', 'scripts/demo_actor.gd', 'scripts/first_hunt.gd',
                             'assets/audio/demo/LICENSE-SOUNDS.txt', 'assets/audio/demo/PROVENANCE.json',
                             'docs/DEMO_DESIGN.md', 'docs/REFUGE_PROTOTYPE.md']:
                    self.assertIn(prefix + name, archive.namelist())
                readme = archive.read(prefix + 'README.md').decode()
                self.assertIn('DEMO_DESIGN', readme)
                self.assertIn('Godot source', readme)
                self.assertFalse(any('/tooling/' in path or '/node_modules/' in path for path in archive.namelist()))
