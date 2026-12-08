"""Offline guards for the requested settings and active-skill gate.

Scale checks are arithmetic, NOT rendered viewport/device verification.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class SliceSettingsTests(unittest.TestCase):
    def test_integer_settings(self):
        config = (ROOT / 'project.godot').read_text()
        for setting in [
            'config/features=PackedStringArray("4.3", "GL Compatibility")',
            'window/size/viewport_width=320', 'window/size/viewport_height=180',
            'window/size/window_width_override=1280', 'window/size/window_height_override=720',
            'window/stretch/mode="canvas_items"', 'window/stretch/aspect="keep"',
            'window/stretch/scale_mode="integer"', 'run/max_fps=60',
            'renderer/rendering_method="gl_compatibility"',
            'textures/canvas_textures/default_texture_filter=0',
            '2d/snap/snap_2d_transforms_to_pixel=true',
            '"mipmaps/generate": false',
        ]:
            self.assertIn(setting, config)
        for width, height, expected in [(1280, 720, 4), (1920, 1080, 6), (2560, 1440, 8)]:
            scale = min(width // 320, height // 180)
            self.assertEqual(scale, expected)
            self.assertEqual((320 * scale, 180 * scale), (width, height))

    def test_desktop_mouse_can_drive_touch_actions(self):
        config = (ROOT / 'project.godot').read_text()
        self.assertIn('pointing/emulate_touch_from_mouse=true', config)

    def test_local_tier_one_gate(self):
        active = (ROOT / 'skills/SKILLS_ACTIVE.md').read_text()
        tier = active.split('## 2. Tier 1 —')[1].split('## 3.')[0]
        paths = re.findall(r'^- (skills/\S+)', tier, re.MULTILINE)
        self.assertEqual(len(paths), 8)
        self.assertIn('skills/awesome-godot/godot-3d-essentials/', paths)
        self.assertIn('skills/el4cteo-godot/godot-input/', paths)
        for name in paths:
            path = ROOT / name
            if path.suffix != '.md':
                path /= 'SKILL.md'
            self.assertTrue(path.is_file(), str(path))

    def test_no_active_plugins(self):
        config = (ROOT / 'project.godot').read_text()
        self.assertIn('enabled=PackedStringArray()', config)
        self.assertIn('run/main_scene="res://scenes/VillageDemo.tscn"', config)
        self.assertTrue((ROOT / 'scenes/Main.tscn').exists(), 'original platformer retained')

    def test_game_autoloads_use_existing_paths_not_cache_only_uids(self):
        config = (ROOT / 'project.godot').read_text()
        section = config.split('[autoload]', 1)[1].split('[', 1)[0]
        entries = dict(re.findall(r'^(\w+)="\*?(res://[^"\n]+)"', section, re.MULTILINE))
        self.assertEqual(entries, {
            'GameState': 'res://autoload/game_state.gd',
            'AudioManager': 'res://autoload/audio_manager.gd',
        })
        self.assertNotIn('uid://', section)
        for target in entries.values():
            self.assertTrue((ROOT / target.removeprefix('res://')).is_file())

    def test_authored_fragment_ids_unique_and_positive_weights(self):
        ids = []
        for path in (ROOT / 'assets/narrative').glob('*.tres'):
            text = path.read_text()
            ids.append(re.search(r'^id = "([^"]+)"', text, re.MULTILINE).group(1))
            self.assertGreater(int(re.search(r'^weight = (\d+)', text, re.MULTILINE).group(1)), 0)
        self.assertEqual(len(ids), 3)
        self.assertEqual(len(set(ids)), 3)


if __name__ == '__main__':
    unittest.main()
