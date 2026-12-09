#!/usr/bin/env python3
"""Publish ONE existing Godot renderer capture within per-step annotation limits."""
import base64
import io
import os
from pathlib import Path
import sys
from PIL import Image


def publish(stem):
    if stem not in ('v1-luck', 'v1-practice', 'v1-powers', 'v1-review', 'v1-commit'):
        raise ValueError('unknown runtime capture')
    source = Path(os.environ['RUNNER_TEMP']) / 'game/KanoDash-Prototype' / f'demo-{stem}.png'
    original = Image.open(source).convert('RGB')
    for width, quality in [(768, 55), (640, 42), (576, 36), (480, 30)]:
        image = original.copy()
        image.thumbnail((width, width * 9 // 16))
        output = io.BytesIO()
        image.save(output, format='JPEG', quality=quality)
        encoded = base64.b64encode(output.getvalue()).decode()
        if len(encoded) <= (21000 if stem in ('v1-review', 'v1-commit') else 30000):
            break
    else:
        raise ValueError('capture exceeds ten annotations; original PNG remains in artifact')
    for start in range(0, len(encoded), 3000):
        print(f'::notice title={stem}-{start//3000:03d}::' + encoded[start:start+3000])


if __name__ == '__main__':
    publish(sys.argv[1])
