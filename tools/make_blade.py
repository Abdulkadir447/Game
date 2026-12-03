#!/usr/bin/env python3
"""Rebuild the original 16x24 CC0 blade without Pillow or network access."""
from pathlib import Path
import struct
import zlib

WIDTH, HEIGHT = 16, 24


def rgba_pixels():
    pixels = bytearray(WIDTH * HEIGHT * 4)

    def rect(x0, y0, x1, y1, color):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                start = (y * WIDTH + x) * 4
                pixels[start:start + 4] = bytes(color)

    rect(7, 1, 8, 2, (100, 105, 115, 255))
    rect(6, 3, 9, 4, (100, 105, 115, 255))
    rect(5, 5, 10, 14, (100, 105, 115, 255))
    rect(7, 3, 7, 4, (255, 255, 255, 255))
    rect(6, 5, 8, 14, (255, 255, 255, 255))
    rect(3, 15, 12, 17, (220, 150, 10, 255))
    rect(4, 15, 11, 15, (255, 200, 40, 255))
    rect(6, 18, 8, 21, (90, 50, 20, 255))
    rect(5, 22, 9, 23, (255, 200, 40, 255))
    return bytes(pixels)


def write_png(path):
    def chunk(kind, body):
        return struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body) & 0xffffffff)

    data = rgba_pixels()
    rows = b''.join(b'\0' + data[y * WIDTH * 4:(y + 1) * WIDTH * 4] for y in range(HEIGHT))
    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', WIDTH, HEIGHT, 8, 6, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(rows)) + chunk(b'IEND', b'')
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


if __name__ == '__main__':
    write_png(Path(__file__).resolve().parents[1] / 'assets/sprites/rust_blade.png')
