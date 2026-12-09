#!/usr/bin/env python3
"""Offline data/package checks only. These do not execute GDScript or Godot."""
import importlib.util
import re
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]


def tool(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / 'tools' / (name + '.py'))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class PrototypeStaticTests(unittest.TestCase):
    def test_authored_equipment_and_ownership(self):
        data = (ROOT / 'assets/weapons/rust_blade.tres').read_text()
        for entry in ['damage = 1', 'reach = 38.0', 'cooldown = 0.35',
                      'display_name = "Rust Blade"', 'rust_blade.png']:
            self.assertIn(entry, data)
        scene = (ROOT / 'scenes/CombatRoom.tscn').read_text()
        self.assertIn('requires_weapon = true', scene)
        for name in ['BladePickup', 'Inscription', 'Exit']:
            self.assertIn(f'[node name="{name}"', scene)

    def test_interact_input_is_keyboard_and_multitouch_action(self):
        settings = (ROOT / 'project.godot').read_text()
        self.assertRegex(settings, r'interact=\{[^}]*"physical_keycode":69')
        hud = (ROOT / 'scripts/room_hud.gd').read_text()
        self.assertIn('"dodge", "interact"]', hud)
        self.assertIn('_touch_button("interact", "Use"', hud)
        harness = (ROOT / 'tools/headless_test.sh').read_text()
        self.assertIn('--headless --path . --script res://tests/test_prototype_loop.gd', harness)

    def test_blade_is_reproducible_without_pillow(self):
        blade = tool('make_blade')
        with tempfile.TemporaryDirectory() as folder:
            output = Path(folder) / 'blade.png'
            blade.write_png(output)
            self.assertEqual(output.read_bytes(), (ROOT / 'assets/sprites/rust_blade.png').read_bytes())
        self.assertEqual(len(blade.rgba_pixels()), 16 * 24 * 4)

    def test_android_source_zip_is_self_contained_and_clean(self):
        packager = tool('package_android_project')
        with tempfile.TemporaryDirectory() as folder:
            output = packager.build(Path(folder) / 'phone.zip')
            with ZipFile(output) as archive:
                self.assertIsNone(archive.testzip())
                prefix = 'KanoDash-Prototype/'
                names = set(archive.namelist())
                self.assertIn(prefix + 'project.godot', names)
                self.assertIn(prefix + 'assets/weapons/rust_blade.tres', names)
                self.assertIn(prefix + 'assets/sprites/rust_blade.png', names)
                self.assertIn(prefix + 'README.md', names)
                self.assertIn(prefix + 'scenes/Refuge3D.tscn', names)
                self.assertIn(prefix + 'scripts/refuge_3d.gd', names)
                self.assertIn('3D prototype', archive.read(prefix + 'README.md').decode())
                for name in names:
                    self.assertTrue(name.startswith(prefix))
                    parts = Path(name).parts
                    self.assertFalse({'addons', '.godot', '.git', '__pycache__', 'tests', 'skills'} & set(parts))
                    self.assertFalse(name.endswith(('.import', '.pyc')))
                    if name.endswith(('.gd', '.tres', '.tscn', '.godot')):
                        for target in re.findall(r'res://([^"\n]+)', archive.read(name).decode()):
                            self.assertIn(prefix + target, names, (name, target))
                project = archive.read(prefix + 'project.godot').decode()
                self.assertIn('enabled=PackedStringArray()', project)


if __name__ == '__main__':
    unittest.main()
