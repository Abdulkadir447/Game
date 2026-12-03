"""Offline pixelfx export integrity, NOT engine/runtime or visual proof."""
import hashlib
import json
from pathlib import Path
import re
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
FX = ROOT / 'assets/vfx/pixelfx'


class PixelFXTests(unittest.TestCase):
    def test_provenance_and_license_exception(self):
        data = json.loads((FX / 'UPSTREAM.json').read_text())
        self.assertEqual(data['commit'], '5294518ce7c72e48b6100a744596e0acf57f2826')
        self.assertEqual(set(data['effects']), {'slash', 'pickup', 'impact'})
        self.assertIn('MIT License', (FX / 'LICENSE').read_text())
        self.assertIn('Hugo Duprez', (FX / 'NOTICE.md').read_text())
        self.assertIn('NOT covered', (ROOT / 'assets/LICENSE.txt').read_text())

    def test_sheets_and_non_looping_frames(self):
        data = json.loads((FX / 'UPSTREAM.json').read_text())
        for name, info in data['effects'].items():
            with self.subTest(effect=name):
                image_path = FX / (name + '.png')
                self.assertEqual(hashlib.sha256(image_path.read_bytes()).hexdigest(), info['png_sha256'])
                resource = (FX / (name + '_frames.tres')).read_text()
                rects = re.findall(r'region = Rect2\((\d+), (\d+), (\d+), (\d+)\)', resource)
                self.assertEqual(len(rects), info['frame_count'])
                self.assertIn('"loop": false', resource)
                self.assertIn(f'"speed": {float(info["playback_fps"])}', resource)
                with Image.open(image_path) as image:
                    self.assertEqual(image.mode, 'RGBA')
                    self.assertEqual(image.getchannel('A').getextrema()[0], 0)
                    self.assertGreater(image.getchannel('A').getextrema()[1], 0)
                    for x, y, w, h in rects:
                        x, y, w, h = map(int, (x, y, w, h))
                        self.assertEqual([w, h], info['frame_size'])
                        self.assertLessEqual(x + w, image.width)
                        self.assertLessEqual(y + h, image.height)


if __name__ == '__main__':
    unittest.main()
