#!/usr/bin/env python3
"""Create a self-contained art/audio review page; this is NOT a Godot screenshot."""
import base64
import html
import io
import re
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def data(path):
    mime = 'audio/wav' if path.suffix == '.wav' else 'image/png'
    return f'data:{mime};base64,' + base64.b64encode(path.read_bytes()).decode()


def main():
    assets = ROOT / 'assets'
    level = (ROOT / 'scripts/level_builder.gd').read_text()
    map_image = Image.open(assets / 'background/sky.png').resize((4224, 840))
    hills = Image.open(assets / 'background/hills.png')
    clouds = Image.open(assets / 'background/clouds.png')
    for x in range(0, 4224, 1600):
        map_image.alpha_composite(hills, (x, 330))
    for x in range(0, 4224, 1200):
        map_image.alpha_composite(clouds, (x, 70))
    atlas = Image.open(assets / 'tiles/tiles.png')
    for match in re.findall(r'\bRect2\(([^)]+)\)', level):
        if len(match.split(',')) != 4:
            continue
        x, y, w, h = [int(v.strip().replace('GROUND_TOP', '600')) for v in match.split(',')]
        for row in range(h // 32):
            col = 2 if h == 32 else (0 if row == 0 else 1)
            tile = atlas.crop((col * 32, 0, col * 32 + 32, 32))
            for dx in range(0, w, 32):
                map_image.alpha_composite(tile, (x + dx + 128, y))
    coin_block = level.split('var coin_positions:')[1].split('# x,')[0]
    coin = Image.open(assets / 'sprites/coin.png').crop((0, 0, 16, 16))
    for x, y in re.findall(r'Vector2\((\d+), (\d+)\)', coin_block):
        map_image.alpha_composite(coin, (int(x) + 120, int(y) - 8))
    player = Image.open(assets / 'sprites/player_idle.png').crop((0, 0, 32, 48))
    map_image.alpha_composite(player, (100 + 128 - 16, 552))
    slime = Image.open(assets / 'sprites/slime.png').crop((0, 0, 32, 32))
    for x in [1400, 2500]:
        map_image.alpha_composite(slime, (x + 112, 568))
    map_image.alpha_composite(Image.open(assets / 'sprites/flag.png'), (3850 + 112, 536))
    buffer = io.BytesIO()
    map_image.save(buffer, format='PNG')
    map_url = 'data:image/png;base64,' + base64.b64encode(buffer.getvalue()).decode()
    cards = []
    for label, filename, fw, fh, count, duration in [
        ('Hero · idle', 'player_idle', 32, 48, 2, 0.5),
        ('Hero · run', 'player_run', 32, 48, 4, 0.4),
        ('Hero · jump', 'player_jump', 32, 48, 1, 1),
        ('Slime · crawl', 'slime', 32, 32, 2, 0.66),
        ('Coin · spin', 'coin', 16, 16, 4, 0.5),
        ('Finish flag', 'flag', 32, 64, 1, 1),
    ]:
        url = data(assets / f'sprites/{filename}.png')
        animation = f'animation:sheet {duration}s steps({count}) infinite;' if count > 1 else ''
        cards.append(f'<article><div class="stage"><div style="width:{fw*3}px;height:{fh*3}px;background:url({url});background-size:{fw*count*3}px {fh*3}px;--end:-{fw*count*3}px;{animation}"></div></div><h3>{label}</h3><p>{fw} × {fh} px · {count} frames</p></article>')
    audio_cards = []
    for name in ['music_loop', 'jump', 'coin', 'stomp', 'hurt', 'win', 'click']:
        audio_cards.append(f'<article><h3>{html.escape(name.replace("_", " ").title())}</h3><audio controls preload="none" {"loop" if name == "music_loop" else ""} src="{data(assets / f"audio/{name}.wav")}"></audio></article>')
    text = '''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Kano Dash · Art & Sound</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#111b24;color:#edf4e8;font:16px/1.6 system-ui,sans-serif}main{max-width:1180px;margin:auto;padding:48px 24px}header{border-bottom:1px solid #33434b;padding-bottom:24px}.eyebrow{color:#b8e96d;text-transform:uppercase;letter-spacing:.18em;font-size:12px;font-weight:700}h1{font-size:clamp(36px,7vw,68px);line-height:1.1;margin:16px 0}h2{margin-top:48px;font-size:28px}h3{margin:12px 0 0}p{color:#acbbc4;margin:8px 0 16px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:16px}article{padding:20px;background:#1a2933;border:1px solid #30434d;border-radius:12px}.stage{height:200px;display:flex;align-items:center;justify-content:center;background:#233a43;border-radius:8px}img,.stage div{image-rendering:pixelated}.map{overflow:auto;border-radius:12px;border:1px solid #52665e}.map img{display:block;width:2112px;max-width:none}.tiles{width:384px;max-width:100%;background:#233a43;border-radius:10px}audio{width:100%;margin-top:16px}code{color:#d0eda9}footer{margin-top:40px;border-top:1px solid #33434b;padding-top:24px;color:#acbbc4}@keyframes sheet{to{background-position:var(--end) 0}}@media(prefers-reduced-motion:reduce){.stage div{animation:none!important}}
</style><main><header><div class="eyebrow">Kano Dash / Original asset pack 01</div><h1>A world, pixel by pixel.</h1><p>Original character art, tiled terrain, layered scenery and synthesized audio. Created locally with Python, Pillow and WAV synthesis. No paid services or asset keys.</p></header>
<h2>The route</h2><p>Scroll across the full map. This is an asset/layout illustration, not an in-engine screenshot. The Godot game uses the same textures and platform tables, with parallax scenery.</p><div class="map"><img alt="Side-scrolling map with seven platforms, coins, two slimes, hero and finish flag" src="MAP_URL"></div>
<h2>The cast & collectibles</h2><p>Live sprite-sheet previews at 3× scale, nearest-neighbor rendering.</p><section class="grid">SPRITES</section>
<h2>The building blocks</h2><p>32px grass, dirt, timber and stone tiles. The TileSet includes World-layer collision polygons for all four tiles.</p><img class="tiles" alt="Four terrain tiles in a transparent atlas" src="TILES_URL">
<h2>The sound</h2><p>Six short effects and an eight-second chiptune loop. Playback is manual; music repeats while enabled.</p><section class="grid">AUDIO</section>
<footer><strong>Built from the installed skill patterns</strong><p>godot-tilemap · godot-animation · GDAS godot-2d-animation · EL4CTEO godot-2d · godot-audio · scenario-godot-audio</p><p>Open project.godot in Godot 4.3 and press F5 to run. Rebuild assets: <code>python3 tools/generate_assets.py</code>. The art and audio under assets/ are dedicated to the public domain under CC0; third-party skills and addons retain their licenses.</p></footer></main></html>'''
    text = text.replace('MAP_URL', map_url).replace('SPRITES', ''.join(cards)).replace('TILES_URL', data(assets / 'tiles/tiles.png')).replace('AUDIO', ''.join(audio_cards))
    (ROOT / 'docs/ASSET_PREVIEW.html').write_text(text)
    print('Wrote docs/ASSET_PREVIEW.html')


if __name__ == '__main__':
    main()
