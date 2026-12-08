"""Validate selected working copies and fitted human skin without a graphics runtime."""
import hashlib
import importlib.util
import json
import math
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location('prepare_models', ROOT / 'tools/prepare_supplied_models.py')
PREPARE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PREPARE)
FOLDER = ROOT / 'assets/models/edenvale'


class SuppliedModelTests(unittest.TestCase):
    def test_working_copies_match_provenance(self):
        report = json.loads((FOLDER / 'PROVENANCE.json').read_text())
        self.assertEqual(len(report['files']), 13)
        for entry in report['files']:
            data = (FOLDER / entry['file']).read_bytes()
            self.assertEqual(len(data), entry['bytes'])
            self.assertEqual(hashlib.sha256(data).hexdigest(), entry['output_sha256'])
            document, binary = PREPARE.decode(data)
            self.assertEqual(document['asset']['version'], '2.0')
            self.assertTrue(binary)
            if entry['operation'] == 'byte-identical supplied copy':
                self.assertEqual(entry['source_sha256'], entry['output_sha256'])

    def test_human_has_normalized_bounded_weights_and_valid_joint_indices(self):
        doc, binary = PREPARE.decode((FOLDER / 'human.glb').read_bytes())
        self.assertEqual(len(doc['skins']), 1)
        self.assertEqual(len(doc['skins'][0]['joints']), 15)
        attrs = doc['meshes'][0]['primitives'][0]['attributes']
        weights = PREPARE.accessor(doc, binary, attrs['WEIGHTS_0'])
        joints = PREPARE.accessor(doc, binary, attrs['JOINTS_0'])
        self.assertEqual(len(weights), len(joints))
        for weight, joint in zip(weights, joints):
            self.assertAlmostEqual(sum(weight), 1.0, places=5)
            self.assertTrue(all(math.isfinite(v) and 0 <= v <= 1 for v in weight))
            self.assertTrue(all(0 <= i < 15 for i in joint))
        positions = PREPARE.accessor(doc, binary, attrs['POSITION'])
        self.assertAlmostEqual(min(p[1] for p in positions), 0.0, places=4)
        self.assertAlmostEqual(max(p[1] for p in positions), 1.72, places=4)

    def test_human_clips_are_skinned_not_rigid_root_wobble(self):
        doc, binary = PREPARE.decode((FOLDER / 'human.glb').read_bytes())
        self.assertEqual({a['name'] for a in doc['animations']}, {'idle', 'walk', 'attack', 'hit', 'defeat'})
        for animation in doc['animations']:
            self.assertEqual(len(animation['channels']), 15)
            for sampler in animation['samplers']:
                for quaternion in PREPARE.accessor(doc, binary, sampler['output']):
                    self.assertAlmostEqual(sum(v * v for v in quaternion), 1.0, places=5)
        self.assertEqual({m['name'] for m in doc['materials']}, {'Skin', 'Tunic', 'Trousers', 'Boots', 'Hair'})
        self.assertTrue(all(m['pbrMetallicRoughness']['metallicFactor'] == 0 for m in doc['materials']))

    def test_first_person_arms_are_supplied_mesh_extracts(self):
        for name in ['forearm', 'hand']:
            doc, binary = PREPARE.decode((FOLDER / (name + '.glb')).read_bytes())
            attrs = doc['meshes'][0]['primitives'][0]['attributes']
            vertices = PREPARE.accessor(doc, binary, attrs['POSITION'])
            self.assertGreater(len(vertices), 30)
            self.assertEqual(len(vertices) % 3, 0)
            self.assertNotIn('skins', doc)
        source = (ROOT / 'scripts/village_demo.gd').read_text()
        self.assertIn('SuppliedArt.FOREARM.instantiate()', source)
        self.assertIn('SuppliedArt.HAND.instantiate()', source)


    def test_arm_coordinate_conversion_preserves_outward_winding(self):
        for name in ['forearm', 'hand']:
            doc, binary = PREPARE.decode((FOLDER / (name + '.glb')).read_bytes())
            attributes = doc['meshes'][0]['primitives'][0]['attributes']
            vertices = PREPARE.accessor(doc, binary, attributes['POSITION'])
            normals = PREPARE.accessor(doc, binary, attributes['NORMAL'])
            for i in range(0, len(vertices), 3):
                u = PREPARE.sub(vertices[i + 1], vertices[i])
                v = PREPARE.sub(vertices[i + 2], vertices[i])
                cross = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0])
                dot = sum(cross[k] * sum(normals[j][k] for j in range(i, i+3)) for k in range(3))
                self.assertGreaterEqual(dot, -1e-9, 'Coordinate conversion must not turn the arm inside-out')

    def test_only_curated_models_ship_not_raw_library(self):
        self.assertTrue((ROOT / 'models/.gdignore').exists())
        spec = importlib.util.spec_from_file_location('model_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = list(module.runtime_files())
        self.assertFalse(any(p.relative_to(ROOT).parts[0] == 'models' for p in files))
        self.assertEqual(len([p for p in files if p.suffix == '.glb']), 13)
        self.assertIn('supplied', (ROOT / 'assets/LICENSE.txt').read_text().lower())
