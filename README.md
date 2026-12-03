# Ash & Echo — 2D Reincarnation Prototype

A small, offline, PG **Godot 4.3** game about deeds that outlive their author.

**Live → make a choice → face the hunt → die → receive judgment → spend Faith
Points → reincarnate → meet people who remember your old life, but not your soul.**

This is the bounded authored **systems prototype**, not the eventual massive
open-world RPG. No 3D, live models, paid API, GPU inference or keys are required.
Optional OpenRouter dialogue is future work and is not installed.

## Play

### Android / source ZIP

1. Extract **KanoDash-Prototype.zip** into a new folder.
2. In **Godot 4.3 Android**, choose **Import Existing Project** and select the
   extracted `KanoDash-Prototype/project.godot`.
3. Let resource import finish, then Run Project in landscape. No keyboard needed.

The ZIP is Godot source, **not an APK**. It excludes all editor addons and caches.
You can build it with Python only:

```bash
python3 tools/package_android_project.py
```

### Git checkout / PC

Use branch **`arena/af0fa675-game`**, import `project.godot` in Godot **4.3**, then
Run Project. The default is `scenes/LifeCourtyard.tscn`. Do not assume that opening
it in the user's installed 4.7.2 constitutes a tested engine migration.

## What is playable

- **Three authored NPCs:** Mira (quiet, kind), Tavi (mischievous, kind), Orin
  (cold, loyal), with different voices and fact-dependent responses.
- An **optional academy lesson**, one finite food cache to share or steal,
  a **visible sword pickup**, and a beacon achievement.
- **Three escalating wardens**, telegraphed attacks, sword combat and a limited
  **Echo Pulse**: three charges/life, six-second cooldown, real damage and stagger.
- Death by combat or deliberate return at the shrine, followed by an **itemized,
  deterministic judgment**. Negative scores and persistent debt are supported.
- **Immediate Faith spending:** optional power purchase, then Beggar, Artisan
  or Noble body selection. Different starting equipment/health; positive leftovers
  expire. Unaffordable options are disabled, and a free body prevents softlocks.
- **One era transition after achievement AND death**; early death stays in the
  same era. The food cache, academy research and beacon survive reincarnation.
- **World memory without soul recognition**, a reachable completion panel,
  continued exploration, confirmed world reset, and **one local save slot**.
- Six multitouch actions, scrollable menus, Notes, pause/focus-loss handling and
  keyboard fallback.

Full walkthrough, positive and negative routes, exact prototype rulebook, save
semantics, scope boundaries and validation notes:
**[docs/2D_PROTOTYPE.md](docs/2D_PROTOTYPE.md)**.

## Controls

| Action | Phone | Keyboard |
|---|---|---|
| Move | Hold < / > | A/D or arrows |
| Jump | Jump | Space/W/up |
| Talk / examine / equip | Use | E |
| Sword | Sword | J |
| Echo Pulse | Pulse | K |
| Pause / save / new world | Menu | Esc/P |
| Rules and world memory | Notes | Click Notes |

**Menus scroll.** Swipe or use the mouse wheel to reach lower dialogue/body
choices. There is no time limit on judgment spending.

## Art

Original pixel hero, terrain, NPCs, props and synthesized audio are included.
The courtyard reuses the existing controller/art and three MIT-licensed exports
from **[patch-gg/pixelfx](https://github.com/patch-gg/pixelfx)** for sword, pickup
and impact feedback. The effects are baked SpriteFrames—no JS runs in Godot.
Their LICENSE/NOTICE and pinned source revision are in `assets/vfx/pixelfx/`.
They are explicitly excluded from the original assets' CC0 dedication.

- [Asset guide and original pack](docs/ASSETS.md)
- `python3 tools/make_courtyard_art.py` — rebuild original NPC/prop sprites (Pillow).
- `python3 tools/import_pixelfx.py /path/to/pinned/pixelfx` — rebuild effects
  (Node + Pillow authoring only; no downloads performed by the script).

The historical [asset gallery](docs/ASSET_PREVIEW.html) depicts the original
platformer, **not an in-engine screenshot of this prototype**.

## Tests and honest verification

[Offline 2D prototype CI](https://github.com/Abdulkadir447/Game/actions/workflows/prototype.yml)
installs exact **Godot 4.3** on a GitHub runner, builds a clean addon-free source
package, imports it and runs compile, rulebook, courtyard, legacy combat and
pixel-effect integration tests **headlessly**. Each runner counts failures,
exits nonzero, and is checked for engine error logs. Artifacts contain logs and
the phone-import ZIP. Consult the current run before relying on a green result.

Local commands after import:

```bash
godot --headless --path . --script res://tests/test_life_run.gd
godot --headless --path . --script res://tests/test_life_courtyard.gd
# Offline Python data/assets/package checks (requires Pillow):
python3 -m unittest discover -s tests -p 'test_*.py'
```

`tools/headless_test.sh` is the broader checkout suite. It additionally visits
optional vendored editor scripts, whose compatibility is distinct from the clean
game package. The sandbox cannot itself download the Godot binary. Static/grammar
checks are not runtime proof, and a headless pass is not a visual/audio/phone or
human-fun test. No new Android playtest has yet been reported.

## Project layout

```
scenes/LifeCourtyard.tscn    Default playable life-loop scene
scripts/life_run.gd         Deterministic events, rules, bodies, memory and save replay
scripts/life_courtyard.gd   Spatial interactions, combat, menus and world presentation
scripts/life_hud.gd         Touch actions and scrollable dialogue/spending controls
scripts/player.gd           Existing shared movement/animation controller
scripts/room_enemy.gd       Existing telegraph/strike/recovery enemy FSM
scripts/pixel_effect.gd     Presentation-only one-shot SpriteFrames
assets/courtyard/          Original NPCs and beacon
assets/vfx/pixelfx/        Pinned MIT effect sheets and notices
```

## Preserved experiments and tools

- `scenes/CombatRoom.tscn`: previous equip → guardian → exit slice; see
  [historical instructions](docs/COMBAT_SLICE.md). Its save is separate.
- `scenes/Main.tscn`: original coin/stomp platformer. Open separately; its old UI
  has not been adapted to the new small viewport.
- `addons/`: Phantom Camera, Dialogic, ProtonScatter and **Godot MCP Enhanced
  0.41.2** are retained but **disabled**. None owns a gameplay system. The MCP
  companion server is not installed/connected by this project; see
  [setup and compatibility limits](docs/MCP_ENHANCED.md).
- [Windows import recovery](docs/WINDOWS_EDITOR_RECOVERY.md) covers old local
  UID-only autoload and import errors. The audio autoload now loads streams at
  runtime rather than preloading unimported WAVs while the editor first scans.
- [Active skills policy v2](skills/SKILLS_ACTIVE.md),
  [installed-source manifest](skills/SKILLS_MANIFEST.md), [tools history](docs/TOOLS.md).
  Skills target 4.7; the game uses 4.3 APIs. 3D/Blender documentation is historical,
  not the current implementation direction.

## PC input / blank-screen troubleshooting

Gameplay buttons now accept **mouse clicks** as well as touch; this explicitly
uses Godot's mouse-to-touch emulation. Hold a movement button to move, release
to stop. **Begin / Return / Cancel** are pinned outside scrolling story text.
Sword requires the rack pickup; unavailable Sword, Use and Pulse actions now
show an explanation instead of silently doing nothing.

If the PC shows **only blue with no HUD or menu**, that is not a confirmed
rendering fix: send a screenshot and the **first red Debugger error**, plus the
Godot version. Use **Run Project (F5)**, not Run Current Scene (F6) on the bare
Player scene. The default must be `LifeCourtyard.tscn`. If your local project has
old plugin/UID changes, test the addon-free ZIP in a fresh folder without
overwriting your local work. The verified engine target remains **4.3**.

The new desktop regression test dispatches actual mouse and J-key events at a
1280×720 window size, checks the hero's projected position and activates UI via
clicks. These checks still do **not** constitute rendered PC screenshots or a
reproduction of an unidentified local startup error.
