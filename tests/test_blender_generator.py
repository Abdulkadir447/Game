"""No-bpy helper tests; actual generation has a separate pinned bpy CI job."""
import importlib.util
import json
from pathlib import Path
import struct
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location('refuge_kit', ROOT / 'tools/blender/build_refuge_kit.py')
KIT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(KIT)


class BlenderGeneratorTests(unittest.TestCase):
    def test_glb_reader_validates_header_and_reads_json(self):
        blob = json.dumps({'asset': {'version': '2.0'}, 'meshes': []}).encode()
        blob += b' ' * (-len(blob) % 4)
        data = struct.pack('<4sIIII', b'glTF', 2, len(blob) + 20, len(blob), 0x4E4F534A) + blob
        with tempfile.TemporaryDirectory() as folder:
            target = Path(folder) / 'test.glb'
            target.write_bytes(data)
            self.assertEqual(KIT.read_glb(target)['asset']['version'], '2.0')
            target.write_bytes(b'BAD!' + data[4:])
            with self.assertRaises(AssertionError):
                KIT.read_glb(target)

    def test_pipeline_is_local_non_destructive_and_opt_in_for_overwrite(self):
        source = (ROOT / 'tools/blender/build_refuge_kit.py').read_text()
        self.assertNotIn('read_factory_settings(', source)
        self.assertNotIn('bpy.ops.object.delete(', source)
        self.assertNotIn('requests.', source)
        self.assertIn('overwrite=False', source)
        self.assertIn('use_active_scene=True', source)
        self.assertIn('bpy.data.libraries.write(', source)
