# Kano Dash: original 2D art and sound

This is a created asset pack, not a list of download suggestions. The game scenes
now use these files. No paid services, API keys, external asset packs or GPU are
needed. The art is deliberately simple, original pixel art drawn with Pillow;
the sound is synthesized locally using Python's standard library.

Open **[ASSET_PREVIEW.html](ASSET_PREVIEW.html)** in a browser for animated sprite
previews, a scrollable map illustration and playable audio. The map illustration
is **not** an in-engine screenshot; runtime camera/parallax/physics still need
verification in Godot on your PC.

## What was created

| Asset | Specification | Integration |
|---|---|---|
| Hero idle | 2 frames, 32×48 each | `Player.tscn`, idle on floor |
| Hero run | 4 distinct frames, 32×48 each | Velocity-driven run; one horizontal flip |
| Hero jump | 1 frame, 32×48 | Airborne pose, squash/stretch on takeoff/landing |
| Slime | 2 frames, 32×32 | `Enemy.tscn`, crawl + patrol |
| Coin | 4 frames, 16×16 | `Coin.tscn`, spinning sheet + independent bob |
| Rust Blade | Original 16×24 RGBA sprite | Rack pickup and equipped sword, `rust_blade.tres`; reproduce with `python3 tools/make_blade.py` |
| Finish flag | 32×64 | `Goal.tscn`, gentle wave |
| Terrain atlas | 128×128; four occupied 32×32 cells | Grass, dirt, timber, stone; all have World collision |
| Sky | 1152×648 | Full-viewport background texture |
| Hills | 1600×300 | Slow repeating parallax layer |
| Clouds | 1200×200 | Faster repeating parallax layer |
| Jump / coin / stomp / hurt / win / click | Mono, 16-bit PCM, 22050 Hz | Gameplay events → AudioManager → SFX bus |
| Music | 8-second chiptune, same WAV format | Loop during play; pauses with gameplay, stops at end |
| Map | 7 tile-aligned platforms, 17 coins, 2 slimes, finish | `LevelBuilder` populates `TileMapLayer` from tables |

The stone tile is available for extending the map; the current route uses grass,
dirt and wood. Floaters are 96px above the ground. The offline tests check
alignment and full-speed ballistic reach; these are not a substitute for a
playtest with coyote time and variable jump height.

## Skill-to-implementation trace

The installed skills are the implementation reference, with APIs restricted to
Godot **4.3**. Newer advice from 4.7-targeted skills is adapted, not copied blindly.

| Installed reference | Applied rule |
|---|---|
| `skills/awesome-godot/godot-tilemap/SKILL.md` | Separate external TileSet; collision polygons; `TileMapLayer.set_cell()` placement, no hand-encoded map bytes |
| `skills/awesome-godot/godot-animation/SKILL.md` | `AnimatedSprite2D` + shared external `SpriteFrames` resources |
| `skills/gdas-godot/godot-2d-animation/SKILL.md` | Drive animations from gameplay state; kill old squash tweens before replacing |
| `skills/el4cteo-godot/godot-2d/SKILL.md` | Nearest filtering and integer-sized pixel frames |
| `skills/awesome-godot/godot-audio/SKILL.md` | Named Music/SFX buses, overlapping effects, modest pitch variation |
| `skills/scenario-godot/scenario-godot-audio/SKILL.md` | Procedural tone approach and bus routing checks; no paid audio generation |
| `skills/awesome-godot/godot-signals-groups/SKILL.md` | Children emit gameplay events; Main owns scoring/audio connections |

Pixel sheets are bound into the scenes via inspectable `.tres` resources, so
Godot's inspector can show the animations without running a runtime builder.
The map's cells are built when the game runs; edit the `platforms`,
`coin_positions` and `enemy_patrols` tables in `scripts/level_builder.gd`.

## Rebuild

Python 3.10+ and Pillow are only needed to regenerate or test the assets, **not**
to run the Godot game. The generated PNGs, WAVs and resources are included.

```bash
python3 -m venv .venv
# Linux/macOS:
. .venv/bin/activate
# Windows PowerShell instead: .venv\Scripts\Activate.ps1
python -m pip install -r tools/requirements-assets.txt
python tools/generate_assets.py
python tools/make_asset_gallery.py
python -m unittest discover -s tests -p 'test_*.py'
```

- `tools/generate_assets.py`: draws the artwork and synthesizes the WAVs, then
  calls `tools/generate_resources.py` for animation and tile resources.
- `tools/generate_resources.py`: can also run alone to rebuild `.tres` resources.
- `tools/make_asset_gallery.py`: rebuilds the self-contained browser preview from
  the asset files and current platform/coin tables. Decorative character and
  enemy placements in this illustration are illustrative.

## Validation

Offline checks cover dimensions, alpha transparency, distinct run frames, WAV
format/length, resource paths/IDs, solid tile collision definitions and map jump
geometry. GDScript syntax was checked with `gdparse` (not the Godot compiler).
The project checker reports no game-file issues; existing upstream addon
findings are separate.

On your PC, run `./tools/headless_test.sh`. This includes the new
`tests/test_assets.gd` integration test: it loads the scene, verifies SpriteFrames,
audio buses and music looping, drops the player onto actual tile collision for
90 physics frames, and checks gameplay pausing. **These engine tests have not
been run in the sandbox because Godot is not installed here.** For a visual
check, open the project and press F5; optionally run with `--debug-collisions`.

## License

The original art and audio in `assets/` are dedicated to the public domain under
CC0 (see `assets/LICENSE.txt`). Third-party skills and addons retain their
respective upstream licenses. No third-party artwork or recordings were copied
into this asset pack.

## Third-party pixel effects

`assets/vfx/pixelfx/` contains three baked MIT-licensed effects from
[patch-gg/pixelfx](https://github.com/patch-gg/pixelfx), not original CC0 assets.
See its LICENSE, NOTICE.md and UPSTREAM.json, and
[the 2D prototype direction](2D_PROTOTYPE.md) for integration and rebuild details.
No stock actor art or gallery fonts are included.
