#!/usr/bin/env python3
"""Generate all 2D art + audio for Kano Dash (zero-budget, no AI APIs).

Follows the installed skills:
- EL4CTEO godot-2d: pixel art, Nearest filter, integer-friendly sizes
- godot-tilemap: tiles.png atlas for TileMapLayer/TileSet
- godot-animation / GDAS godot-2d-animation: AnimatedSprite2D sheets
- godot-audio / scenario-godot-audio: SFX + looping music WAVs

Run:  python3 tools/generate_assets.py
Output: assets/sprites/, assets/tiles/, assets/background/, assets/audio/
All art is original pixel art drawn in code (CC0). Re-run anytime.
"""
import math
import os
import struct
import wave

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
ASSETS = os.path.join(ROOT, "assets")

# Palette (bright, readable at small sizes)
BLUE = (52, 140, 255, 255)
BLUE_DARK = (30, 90, 200, 255)
SKIN = (255, 205, 150, 255)
HAIR = (90, 50, 20, 255)
WHITE = (255, 255, 255, 255)
BLACK = (30, 30, 40, 255)
GREEN = (60, 200, 90, 255)
GREEN_DARK = (35, 140, 60, 255)
GOLD = (255, 200, 40, 255)
GOLD_DARK = (220, 150, 10, 255)
BROWN = (140, 95, 55, 255)
BROWN_DARK = (100, 65, 35, 255)
GRASS = (70, 190, 80, 255)
GRASS_DARK = (45, 150, 55, 255)
DIRT = (150, 105, 60, 255)
WOOD = (170, 120, 65, 255)
WOOD_DARK = (120, 80, 40, 255)
STONE = (140, 145, 155, 255)
STONE_DARK = (100, 105, 115, 255)
RED = (230, 60, 60, 255)
POLE = (110, 80, 50, 255)


def save(img, *parts):
    path = os.path.join(ASSETS, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("  ", os.path.relpath(path, ROOT), img.size)


def draw_player_frame(leg_offset, arm_up=False, bob=0):
    """32x48 hero: blue hoodie, skin face, dark legs."""
    img = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    y = bob
    # Alternate the lifted leg, keeping the support shoe at the floor.
    left_lift = max(0, leg_offset) * 4
    right_lift = max(0, -leg_offset) * 4
    for x, lift in [(9, left_lift), (18, right_lift)]:
        d.rectangle([x, 36 + y, x + 5, 44 + y - lift], fill=BLACK)
        d.rectangle([x - 1, 44 + y - lift, x + 6, min(47, 47 + y - lift)], fill=HAIR)
    # Body (blue hoodie)
    d.rectangle([7, 20 + y, 25, 37 + y], fill=BLUE)
    d.rectangle([7, 20 + y, 25, 24 + y], fill=BLUE_DARK)
    # Arms
    if arm_up:
        d.rectangle([3, 8 + y, 7, 22 + y], fill=BLUE)
        d.rectangle([25, 8 + y, 29, 22 + y], fill=BLUE)
        d.rectangle([3, 5 + y, 7, 9 + y], fill=SKIN)
        d.rectangle([25, 5 + y, 29, 9 + y], fill=SKIN)
    else:
        d.rectangle([3, 22 + y, 7, 34 + y], fill=BLUE)
        d.rectangle([25, 22 + y, 29, 34 + y], fill=BLUE)
        d.rectangle([3, 34 + y, 7, 37 + y], fill=SKIN)
        d.rectangle([25, 34 + y, 29, 37 + y], fill=SKIN)
    # Head (skin + hair cap + eye)
    d.rectangle([8, 6 + y, 24, 21 + y], fill=SKIN)
    d.rectangle([8, 6 + y, 24, 11 + y], fill=HAIR)
    d.rectangle([19, 13 + y, 22, 16 + y], fill=BLACK)
    return img


def draw_slime(squashed=False):
    """32x32 slime: green dome, dark eyes, highlight."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if squashed:
        d.ellipse([3, 14, 29, 30], fill=GREEN)
        d.ellipse([8, 16, 14, 22], fill=WHITE)
        d.rectangle([9, 20, 12, 24], fill=BLACK)
        d.rectangle([20, 20, 23, 24], fill=BLACK)
    else:
        d.ellipse([4, 6, 28, 30], fill=GREEN)
        d.ellipse([9, 8, 15, 14], fill=WHITE)
        d.rectangle([10, 14, 13, 18], fill=BLACK)
        d.rectangle([19, 14, 22, 18], fill=BLACK)
        d.rectangle([4, 26, 28, 30], fill=GREEN_DARK)
    return img


def draw_coin_frame(width):
    """16x16 coin at given width (spin illusion)."""
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if width >= 12:
        d.ellipse([1, 1, 15, 15], fill=GOLD)
        d.ellipse([3, 3, 13, 13], fill=GOLD_DARK)
        d.ellipse([5, 5, 11, 11], fill=GOLD)
        d.rectangle([7, 5, 9, 11], fill=GOLD_DARK)
    elif width >= 6:
        d.ellipse([4, 1, 12, 15], fill=GOLD)
        d.ellipse([5, 3, 11, 13], fill=GOLD_DARK)
    else:
        d.rectangle([6, 2, 10, 14], fill=GOLD)
    return img


def draw_flag():
    """32x64 goal flag: pole + red flag."""
    img = Image.new("RGBA", (32, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([4, 4, 7, 62], fill=POLE)
    d.polygon([(7, 6), (28, 12), (7, 20)], fill=RED)
    d.polygon([(7, 20), (24, 26), (7, 32)], fill=RED)
    d.ellipse([2, 0, 9, 7], fill=GOLD)
    return img


def draw_blade():
    """Shared source with the standalone stdlib-only generator."""
    from make_blade import rgba_pixels
    return Image.frombytes("RGBA", (16, 24), rgba_pixels())


def draw_tiles():
    """128x128 atlas, 4x4 tiles of 32px. Used tiles: (0,0) grass, (1,0) dirt,
    (2,0) wood, (3,0) stone. Rest transparent."""
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Grass top: green strip + dirt below
    d.rectangle([0, 0, 31, 31], fill=DIRT)
    d.rectangle([0, 0, 31, 9], fill=GRASS)
    d.rectangle([0, 9, 31, 11], fill=GRASS_DARK)
    for x, y in [(4, 16), (18, 20), (26, 14), (10, 26), (22, 28)]:
        d.rectangle([x, y, x + 3, y + 2], fill=BROWN_DARK)
    # Dirt
    d.rectangle([32, 0, 63, 31], fill=DIRT)
    for x, y in [(36, 6), (48, 12), (56, 22), (40, 24), (52, 4)]:
        d.rectangle([x, y, x + 4, y + 3], fill=BROWN_DARK)
    # Wood platform: planks
    d.rectangle([64, 0, 95, 31], fill=WOOD)
    d.rectangle([64, 10, 95, 12], fill=WOOD_DARK)
    d.rectangle([64, 21, 95, 23], fill=WOOD_DARK)
    d.rectangle([78, 0, 80, 31], fill=WOOD_DARK)
    # Stone brick
    d.rectangle([96, 0, 127, 31], fill=STONE)
    d.rectangle([96, 10, 127, 12], fill=STONE_DARK)
    d.rectangle([96, 21, 127, 23], fill=STONE_DARK)
    d.rectangle([110, 0, 112, 10], fill=STONE_DARK)
    d.rectangle([102, 12, 104, 21], fill=STONE_DARK)
    d.rectangle([118, 23, 120, 31], fill=STONE_DARK)
    return img


def draw_sky():
    img = Image.new("RGBA", (1152, 648), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    top = (70, 140, 230)
    bottom = (170, 220, 255)
    for y in range(648):
        t = y / 648
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        d.line([(0, y), (1152, y)], fill=c)
    # Sun
    d.ellipse([980, 60, 1060, 140], fill=(255, 230, 120, 255))
    return img


def draw_hills():
    img = Image.new("RGBA", (1600, 300), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [(0, 300), (0, 180), (300, 60), (600, 180), (900, 40),
           (1200, 170), (1600, 180), (1600, 300)]
    d.polygon(pts, fill=(110, 190, 110, 220))
    return img


def draw_clouds():
    img = Image.new("RGBA", (1200, 200), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for cx in [80, 400, 720, 1020]:
        d.ellipse([cx, 80, cx + 120, 140], fill=(255, 255, 255, 230))
        d.ellipse([cx + 40, 60, cx + 160, 120], fill=(255, 255, 255, 230))
    return img


# --- Audio (16-bit PCM WAV, 22050 Hz) ---------------------------------------

RATE = 22050


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
    print("  ", os.path.relpath(path, ROOT), f"{len(samples)/RATE:.2f}s")


def sweep(f0, f1, dur, vol=0.5, square=False):
    n = int(RATE * dur)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        phase += 2 * math.pi * f / RATE
        s = math.sin(phase)
        if square:
            s = 1.0 if s >= 0 else -1.0
        out.append(s * vol * (1 - t))
    return out


def two_tones(fa, fb, note_dur, vol=0.5):
    n = int(RATE * note_dur * 2)
    out, phase = [], 0.0
    for i in range(n):
        f = fa if i < n // 2 else fb
        phase += 2 * math.pi * f / RATE
        out.append(math.sin(phase) * vol * 0.8)
    return out


def arpeggio(freqs, note_dur, vol=0.5):
    per = int(RATE * note_dur)
    out, phase = [], 0.0
    for i in range(per * len(freqs)):
        f = freqs[min(i // per, len(freqs) - 1)]
        phase += 2 * math.pi * f / RATE
        out.append(math.sin(phase) * vol * 0.8)
    return out


def music_loop():
    """8s chiptune loop: square lead + sine bass, seamless (ends silent)."""
    bpm = 120
    beat = 60.0 / bpm  # 0.5s
    melody = [523, 659, 784, 659, 587, 698, 880, 698,
              523, 659, 784, 1046, 880, 784, 659, 587]
    bass = [131, 131, 196, 196, 175, 175, 262, 262,
            131, 131, 196, 196, 262, 262, 196, 196]
    total = int(RATE * beat * len(melody))
    out = [0.0] * total
    for idx, (fm, fb) in enumerate(zip(melody, bass)):
        start = int(idx * beat * RATE)
        # Lead: square, short envelope
        n = int(beat * RATE * 0.9)
        phase = 0.0
        for i in range(n):
            phase += 2 * math.pi * fm / RATE
            s = 1.0 if math.sin(phase) >= 0 else -1.0
            out[start + i] += s * 0.18 * (1 - i / n * 0.5)
        # Bass: sine, full beat
        n2 = int(beat * RATE)
        phase = 0.0
        for i in range(n2):
            phase += 2 * math.pi * fb / RATE
            out[start + i] += math.sin(phase) * 0.25 * (1 - i / n2 * 0.3)
    # Fade last 50ms to zero for a clean loop point
    fade = int(RATE * 0.05)
    for i in range(fade):
        out[total - fade + i] *= (1 - i / fade)
    return out


def main():
    print("Sprites:")
    idle = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    idle.paste(draw_player_frame(0, bob=0), (0, 0))
    idle.paste(draw_player_frame(0, bob=1), (32, 0))
    save(idle, "sprites", "player_idle.png")

    run = Image.new("RGBA", (128, 48), (0, 0, 0, 0))
    for i, leg in enumerate([1, 0, -1, 0]):
        run.paste(draw_player_frame(leg, bob=[0, 1, 0, 0][i]), (i * 32, 0))
    save(run, "sprites", "player_run.png")
    save(draw_player_frame(0, arm_up=True), "sprites", "player_jump.png")

    slime = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    slime.paste(draw_slime(False), (0, 0))
    slime.paste(draw_slime(True), (32, 0))
    save(slime, "sprites", "slime.png")

    coin = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    for i, w in enumerate([14, 8, 4, 8]):
        coin.paste(draw_coin_frame(w), (i * 16, 0))
    save(coin, "sprites", "coin.png")
    save(draw_flag(), "sprites", "flag.png")
    save(draw_blade(), "sprites", "rust_blade.png")

    print("Tiles + background:")
    save(draw_tiles(), "tiles", "tiles.png")
    save(draw_sky(), "background", "sky.png")
    save(draw_hills(), "background", "hills.png")
    save(draw_clouds(), "background", "clouds.png")

    print("Audio:")
    a = os.path.join(ASSETS, "audio")
    write_wav(os.path.join(a, "jump.wav"), sweep(280, 620, 0.16))
    write_wav(os.path.join(a, "coin.wav"), two_tones(880, 1320, 0.07))
    write_wav(os.path.join(a, "stomp.wav"), sweep(220, 70, 0.16, 0.6))
    write_wav(os.path.join(a, "hurt.wav"), sweep(320, 110, 0.22, 0.55, square=True))
    write_wav(os.path.join(a, "win.wav"), arpeggio([523, 659, 784, 1046], 0.11))
    write_wav(os.path.join(a, "click.wav"), sweep(600, 600, 0.05, 0.4))
    write_wav(os.path.join(a, "music_loop.wav"), music_loop())
    print("Done. All assets are original code-drawn art (CC0).")


if __name__ == "__main__":
    main()
    from generate_resources import main as generate_resources
    generate_resources()
