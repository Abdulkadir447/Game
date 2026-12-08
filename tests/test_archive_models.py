"""Selected ZIP subset integrity, safe intake, meter bounds and runtime isolation."""
import hashlib
import importlib.util
import io
import json
import math
from pathlib import Path
import sys
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import prepare_archive_models as PREPARE
from prepare_supplied_models import decode, accessor

FOLDER = ROOT / 'assets/models/archive'


class ArchiveModelTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = json.loads((FOLDER / 'PROVENANCE.json').read_text())

    def test_all_eight_archives_were_inventoried_and_crc_checked(self):
        audit = json.loads((ROOT / 'docs/models/ARCHIVE_INTAKE.json').read_text())
        self.assertEqual(audit['source_revision'], PREPARE.SOURCE)
        self.assertEqual(len(audit['archives']), 8)
        self.assertEqual(sum(a['members'] for a in audit['archives']), 433)
        for entry in audit['archives']:
            self.assertEqual(entry['crc'], 'passed')
            self.assertEqual(entry['members'], len(entry['files']))
            self.assertEqual(entry['license_files'], [])
            self.assertEqual(len(entry['sha256']), 64)

    def test_nine_curated_models_match_recorded_hashes(self):
        self.assertEqual(len(self.report['files']), 9)
        self.assertIn('no license', self.report['rights'].lower())
        for entry in self.report['files']:
            raw = (FOLDER / entry['file']).read_bytes()
            self.assertEqual(hashlib.sha256(raw).hexdigest(), entry['output_sha256'])
            self.assertEqual(len(raw), entry['bytes'])
            self.assertTrue(entry['member'].endswith('.glb'))
            doc, _ = decode(raw)
            self.assertNotIn('animations', doc)
            self.assertNotIn('skins', doc)
            self.assertNotIn('textures', doc)
            self.assertTrue(all(n.get('translation', [0, 0, 0]) == [0, 0, 0] for n in doc['nodes']))

    def test_meter_scale_and_grounded_building_footprints(self):
        for entry in self.report['files']:
            doc, binary = decode((FOLDER / entry['file']).read_bytes())
            points = [v for mesh in doc['meshes'] for p in mesh['primitives'] for v in accessor(doc, binary, p['attributes']['POSITION'])]
            low = [min(v[k] for v in points) for k in range(3)]
            high = [max(v[k] for v in points) for k in range(3)]
            span = [high[k] - low[k] for k in range(3)]
            self.assertLessEqual(span[1], entry['target_height'] + 1e-5)
            self.assertGreater(span[1], 0.2)
            if entry['max_footprint']:
                self.assertAlmostEqual(low[1], 0.0, places=5)
                self.assertAlmostEqual(low[0], -high[0], places=5)
                self.assertAlmostEqual(low[2], -high[2], places=5)
                self.assertLessEqual(span[0], entry['max_footprint'][0] + 1e-5)
                self.assertLessEqual(span[2], entry['max_footprint'][1] + 1e-5)
            else:
                self.assertAlmostEqual(span[1], 0.92, places=5)
                self.assertLess(low[1], 0)
                self.assertGreater(high[1], 0.65)

    def test_normals_materials_and_indices_are_valid(self):
        for entry in self.report['files']:
            doc, binary = decode((FOLDER / entry['file']).read_bytes())
            for material in doc['materials']:
                self.assertEqual(material.get('alphaMode', 'OPAQUE'), 'OPAQUE')
                self.assertGreaterEqual(material['pbrMetallicRoughness']['roughnessFactor'], 0.5)
            for mesh in doc['meshes']:
                for p in mesh['primitives']:
                    vertices = accessor(doc, binary, p['attributes']['POSITION'])
                    normals = accessor(doc, binary, p['attributes']['NORMAL'])
                    self.assertEqual(len(vertices), len(normals))
                    for normal in normals:
                        self.assertAlmostEqual(sum(v*v for v in normal), 1, places=5)
                    for v in vertices:
                        self.assertTrue(all(math.isfinite(n) for n in v))
                    for (index,) in accessor(doc, binary, p['indices']):
                        self.assertLess(index, len(vertices))

    def test_safe_archive_audit_rejects_traversal_and_symlinks(self):
        for name in ['../sword.glb', '/absolute.glb', 'C:/asset.glb', 'dir\\evil.glb']:
            out = io.BytesIO()
            with zipfile.ZipFile(out, 'w') as z:
                z.writestr(name, b'not a model')
            with self.assertRaises(ValueError):
                PREPARE.audit_zip(out.getvalue())
        out = io.BytesIO()
        with zipfile.ZipFile(out, 'w') as z:
            info = zipfile.ZipInfo('link.glb')
            info.create_system = 3
            info.external_attr = 0o120777 << 16
            z.writestr(info, b'/tmp/target')
        with self.assertRaises(ValueError):
            PREPARE.audit_zip(out.getvalue())

    def test_source_z_up_conversion_preserves_handedness(self):
        x = PREPARE.rotate([-math.sqrt(0.5), 0, 0, math.sqrt(0.5)], (1, 0, 0))
        y = PREPARE.rotate([-math.sqrt(0.5), 0, 0, math.sqrt(0.5)], (0, 1, 0))
        z = PREPARE.rotate([-math.sqrt(0.5), 0, 0, math.sqrt(0.5)], (0, 0, 1))
        self.assertAlmostEqual(z[1], 1)
        cross = (x[1]*y[2]-x[2]*y[1], x[2]*y[0]-x[0]*y[2], x[0]*y[1]-x[1]*y[0])
        self.assertAlmostEqual(sum(cross[k]*z[k] for k in range(3)), 1)

    def test_clean_source_package_has_only_selected_models(self):
        spec = importlib.util.spec_from_file_location('archive_packager', ROOT / 'tools/package_android_project.py')
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        files = list(module.runtime_files())
        self.assertEqual(len([p for p in files if p.suffix == '.glb']), 22)
        self.assertFalse(any(p.suffix == '.zip' for p in files))
        self.assertIn(ROOT / 'docs/models/ARCHIVE_REPLACEMENT.md', files)
        self.assertIn('assets/models/archive/', (ROOT / 'assets/LICENSE.txt').read_text())
