#!/usr/bin/env python3
"""Original CC0 2D courtyard/NPC props. Pillow authoring only, no downloads."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / 'assets/courtyard'


def build():
    ROOT.mkdir(parents=True, exist_ok=True)
    for name, coat, skin, hair, hat in [
        ('mira', '#6f9a83', '#b87b55', '#302d34', 'hood'),
        ('tavi', '#c99756', '#d4a06d', '#4b3034', 'scarf'),
        ('orin', '#758daf', '#a87350', '#c9c7b0', 'hat'),
    ]:
        image = Image.new('RGBA', (20, 28))
        d = ImageDraw.Draw(image)
        d.rectangle((5, 24, 8, 27), fill='#202833')
        d.rectangle((12, 24, 15, 27), fill='#202833')
        d.rectangle((4, 13, 15, 24), fill=coat)
        d.rectangle((2, 15, 4, 22), fill=skin)
        d.rectangle((16, 15, 18, 22), fill=skin)
        d.rectangle((6, 3, 14, 12), fill=skin)
        d.rectangle((5, 2, 15, 6), fill=hair)
        d.point((9, 8), fill='#202833')
        d.point((13, 8), fill='#202833')
        d.line((9, 11, 12, 11), fill='#633d40')
        d.rectangle((5, 22, 15, 23), fill='#dec290')
        d.line((7, 14, 7, 20), fill='#c0b895')
        if hat == 'hood':
            d.line((5, 3, 3, 12), fill=coat, width=3)
            d.line((15, 3, 17, 12), fill=coat, width=3)
        elif hat == 'scarf':
            d.rectangle((5, 12, 16, 14), fill='#b95657')
            d.rectangle((14, 14, 17, 18), fill='#b95657')
        else:
            d.rectangle((3, 2, 17, 4), fill='#38465e')
            d.rectangle((7, 0, 14, 2), fill='#38465e')
        image.save(ROOT / (name + '.png'))
    image = Image.new('RGBA', (32, 40))
    d = ImageDraw.Draw(image)
    d.rectangle((8, 4, 23, 33), fill='#384551')
    d.polygon([(8, 4), (14, 0), (23, 4)], fill='#68787b')
    d.rectangle((5, 33, 26, 38), fill='#52636a')
    for y in (10, 17, 24):
        d.line((12, y, 20, y), fill='#94b2a0', width=2)
    image.save(ROOT / 'beacon.png')


if __name__ == '__main__':
    build()
