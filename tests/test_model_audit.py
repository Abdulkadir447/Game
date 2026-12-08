"""Synthetic GLB tests; no model checkout, graphics runtime or network needed."""
import importlib.util
import json
from pathlib import Path
import struct
import unittest

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location('model_audit', ROOT / 'tools/audit_models.py')
AUDIT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(AUDIT)


def glb(document, binary=b''):
    text = json.dumps(document).encode()
    text += b' ' * (-len(text) % 4)
    chunks = struct.pack('<II', len(text), 0x4E4F534A) + text
    if binary:
        binary += b'\0' * (-len(binary) % 4)
        chunks += struct.pack('<II', len(binary), 0x004E4942) + binary
    return struct.pack('<4sII', b'glTF', 2, 12 + len(chunks)) + chunks


class ModelAuditTests(unittest.TestCase):
    def test_valid_glb_parses_without_loading_any_plugins(self):
        document = {'asset': {'version': '2.0'}, 'nodes': []}
        parsed, count = AUDIT.parse_glb(glb(document, b'test'))
        self.assertEqual(parsed, document)
        self.assertEqual(count, 4)

    def test_truncated_and_wrong_headers_are_rejected(self):
        valid = glb({'asset': {'version': '2.0'}})
        for data in [b'', valid[:-1], b'xxxx' + valid[4:], valid[:4] + struct.pack('<I', 1) + valid[8:]]:
            with self.subTest(data=data[:12]), self.assertRaises(ValueError):
                AUDIT.parse_glb(data)

    def test_invalid_chunk_alignment_and_bounds_rejected(self):
        valid = bytearray(glb({'asset': {'version': '2.0'}}))
        struct.pack_into('<I', valid, 12, 999999)
        with self.assertRaises(ValueError):
            AUDIT.parse_glb(valid)

    def test_named_colored_material_is_not_treated_as_missing_texture(self):
        doc = {'materials': [{'name': 'Leaf', 'pbrMetallicRoughness': {'baseColorFactor': [0.2, 0.6, 0.1, 1]}}]}
        result = AUDIT.inspect('models/test.glb', glb(doc), set())
        self.assertEqual(result['appearance_classification'], 'named-color-materials-no-images')
        self.assertEqual(result['images'], 0)
        self.assertEqual(result['missing_external_uris'], [])

    def test_generic_material_is_flagged_for_review_not_claimed_broken(self):
        result = AUDIT.inspect('models/test.glb', glb({'materials': [{'name': 'DefaultMaterial'}]}), set())
        self.assertEqual(result['appearance_classification'], 'generic-material-review-needed')

    def test_external_resources_are_resolved_without_fetching(self):
        doc = {'images': [{'uri': 'leaf%20color.png'}, {'uri': 'absent.png'}, {'uri': '../secret.png'}, {'uri': 'https://example.com/image.png'}]}
        result = AUDIT.inspect('models/test.glb', glb(doc), {'models/leaf color.png'})
        self.assertEqual(result['missing_external_uris'], ['absent.png'])
        self.assertEqual(len(result['unsafe_external_uris_not_fetched']), 2)

    def test_detects_rig_animation_uvs_and_triangle_count(self):
        doc = {
            'skins': [{'joints': [0, 1]}],
            'accessors': [{'count': 12}, {'count': 6}, {'count': 2, 'min': [0], 'max': [1.5]}],
            'meshes': [{'primitives': [{'indices': 1, 'attributes': {'POSITION': 0, 'JOINTS_0': 0, 'WEIGHTS_0': 0, 'TEXCOORD_0': 0}}]}],
            'animations': [{'name': 'Walk', 'channels': [{}], 'samplers': [{'input': 2, 'output': 0}]}],
        }
        result = AUDIT.inspect('models/test.glb', glb(doc), set())
        self.assertEqual(result['skins'], 1)
        self.assertEqual(result['weighted_primitives'], 1)
        self.assertEqual(result['uv_primitives'], 1)
        self.assertEqual(result['triangles_before_instancing'], 2)
        self.assertEqual(result['clips'][0]['duration_seconds_from_accessor_bounds'], 1.5)
