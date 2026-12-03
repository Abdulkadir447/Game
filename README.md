# Kano Dash — Godot 4 Starter Platformer 🎮

A complete, playable Godot 4 game — rewritten to follow the installed
**Godot agent skills as the source of truth** (see
[`skills/SKILLS_MANIFEST.md`](skills/SKILLS_MANIFEST.md)). Zero-budget:
no paid API keys, no NVIDIA GPU, no downloaded asset packs. Original
pixel-art characters, tile maps, parallax backgrounds, sound effects and music
are included and wired into the game. See [the asset guide](docs/ASSETS.md)
and [animated art/audio preview](docs/ASSET_PREVIEW.html).

> **2D or 3D?** This starter is 2D because it runs anywhere and
> uses a lightweight original asset pack. See
> [`docs/EXTENDING_3D.md`](docs/EXTENDING_3D.md) for the free
> Blender → Godot 3D workflow.

## Direction: build the 2D game before 3D

The agreed target is now a **2D death → judgment → reincarnation prototype**,
with authored NPCs and persistent consequences. That systems loop is **not yet
implemented**; the combat room below is a foundation experiment, not the full
prototype. See [scope, current progress and pixelfx art direction](docs/2D_PROTOTYPE.md).
Three MIT-licensed effects from `patch-gg/pixelfx` now provide sword, pickup and
hit feedback, using baked sprite sheets and no runtime JS or additional plugin.

## Current milestone: playable one-room prototype

The default **CombatRoom.tscn** now has a complete bounded loop:
**pick up the Rust Blade → fight the guardian → inspect the aftermath → use the
open arch → completion screen → Play Again**. Phone controls include **Use**;
no external keyboard is needed. Equipment and contextual prompts are visible.
The original platformer remains separately available at `scenes/Main.tscn`.

**Phone import:** extract `KanoDash-Prototype.zip` into a new folder, import its
`project.godot` in **Godot 4.3 Android**, and Run Project. This is source, not an APK.
Create that ZIP locally with `python3 tools/package_android_project.py`.
See **[prototype instructions, saves and validation limits](docs/COMBAT_SLICE.md)**.
The active policy is **[skills/SKILLS_ACTIVE.md](skills/SKILLS_ACTIVE.md)** v2.
The user tested the earlier attack room on Android; the new interaction loop
still needs Godot/runtime/device verification.

## ▶️ Run it (on your PC)

1. Install **Godot 4.3** (the pinned target) (free, from [godotengine.org](https://godotengine.org/download)).
2. Clone this repo, then in Godot: **Import** → select the folder
   containing `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project).

### Controls

| Action | Keys |
|---|---|
| Run | `A` / `D` or `←` / `→` |
| Jump (hold for higher) | `Space` / `W` / `↑` |
| Interact / pick up / leave | `E` or touch **Use** |
| Sword attack / dodge | `J` / `K` or touch **Hit** / **Dodge** |
| Pause | `Esc` / `P` |
| Restart | `R` |

**Original platformer only** (`Main.tscn`): stomp slimes from above (+25), grab coins (+10), reach the flag.
3 lives — falling in a pit or touching a slime from the side costs one.
Best score/time is saved automatically.

## 🧪 Test it (skill-based, run on your PC)

Godot is not installed in the Arena sandbox (binary download blocked) —
your PC can. The suite below follows the installed skills and gives
a **real exit code** (Godot exits 0 even after script errors, so the
log is scanned too):

```bash
chmod +x tools/headless_test.sh
./tools/headless_test.sh
# or: GODOT=/path/to/Godot ./tools/headless_test.sh
```

It runs, in order: `check_godot_project.py` (Python-only, also runs
in the sandbox — **no game-file issues**; upstream addon findings filtered),
asset integrity checks (requires Pillow), import,
`check_scripts_compile.gd`, `test_runner.gd`,
`test_assets.gd` (animations, audio, tile physics, pause),
`test_character_controller.gd`, `test_combat_room.gd`, the new
`test_prototype_loop.gd`, and scene smoke runs with log scans.
Godot runtime tests still need to be run locally.
Paste any failure back into Arena and it gets fixed.

## 🤖 Skills installed (`skills/`)

Start from **`skills/router/SKILL.md`** — it detects the engine from
`project.godot`, reads the pinned version (4.3; skills target 4.7, so
only APIs common to both are used), and loads the minimal skill set.

| Folder | Source | Highlights for this game |
|---|---|---|
| `skills/router/` | awesome-gamedev-agent-skills | Engine/task dispatcher |
| `skills/awesome-godot/` (16) | same | 2D movement, GDScript, nodes/scenes, signals/groups, physics, UI, audio, headless testing, tilemap… |
| `skills/gdas-godot/` (10) | Game-Dev-Agentic-Skills | CharacterBody2D expert controller, autoload architecture, camera, audio, collection loop |
| `skills/fetasty/` | fetasty/godot-skills | Best practices + deprecated-API table |
| `skills/scenario-godot/` (4) | scenario-labs/skills | Architecture, audio, gameplay, 2D |
| `skills/godotprompter/`, `skills/el4cteo-godot/`, `skills/donchitos-godot/`, `skills/blender/`, `skills/godogen/` | see manifest | 2D essentials, 4.7 exact-API, specialist agents, Blender workflows, task executor |

Full research notes — including corrected repo names
(`GD-Agentic-Skills` doesn't exist; it's `Game-Dev-Agentic-Skills`),
skills you were missing (Donchitos, GodotPrompter, EL4CTEO), and
repos researched but **not** installed (paid/GPU tools like godogen's
asset stage, GameFactory-3A, AstraForge, aigccat) — are in
[`skills/SKILLS_MANIFEST.md`](skills/SKILLS_MANIFEST.md).

## 🗂️ Project structure (skill-compliant)

```
project.godot            Pinned to 4.3, [autoload] GameState + AudioManager,
                         input map, physics layers, physics interpolation
autoload/
  game_state.gd          Cross-scene state + event bus (score/lives/time/best)
  audio_manager.gd       Preloaded WAV SFX, looped music, named audio buses
assets/                  Original sprites, tile atlas, backgrounds, WAVs + resources
default_bus_layout.tres Music/SFX -> Master bus layout
scenes/                  Small single-purpose scenes (composition, per skill)
  Main.tscn              Root: Main + LevelBuilder + Player + HUD
  Player.tscn            CharacterBody2D, camera, jump particles, floor snap
  Coin.tscn / Enemy.tscn / Goal.tscn
scripts/
  main.gd                State machine; parent connects level signals
  player.gd              get_gravity(), one move_and_slide(), coyote/buffer
  level_builder.gd       Platforms/coins/enemies/goal/background from tables
  coin.gd                Emits collected(value: int) upward (signals skill)
  enemy.gd / goal.gd     Patrol + stomp / finish flag
  hud.gd                 Control + CanvasLayer, anchors/containers, focus
tests/                   Skill test assets (compile check, runner, controller)
tools/                   headless_test.sh/.gd — run on your PC
skills/                  Installed SKILL.md libraries (.gdignore'd from Godot)
docs/EXTENDING_3D.md     Blender -> GLB workflow + free asset sources
```

### Key skill rules applied

- **Movement:** `velocity += get_gravity() * delta`, one
  `move_and_slide()` per `_physics_process()`, results read after the
  call, teleport only for respawn (`godot-2d-movement`)
- **Architecture:** autoloads for cross-scene services, small composed
  scenes, `@onready` cached refs, `preload → instantiate → add_child`
  (`godot-nodes-scenes`, `godot-autoload-architecture`)
- **Signals:** children emit typed values upward; parent connects with
  Callables; groups for broadcast (`godot-signals-groups`)
- **UI:** `Control` under `CanvasLayer`, anchors/containers, theme
  overrides, focus neighbours (`godot-ui-control`)
- **Testing:** `SceneTree._initialize()` runners returning `true`,
  real exit codes, log scanning (`godot-gdscript-headless-testing`)

### Redesign the level in 60 seconds

Edit the tables at the top of `scripts/level_builder.gd`
(`platforms`, `coin_positions`, `enemy_patrols`). The comment there
explains jump-reach limits (max height ≈112px, max gap ≈200px).

## 🧩 Addons installed (`addons/`)

Phantom Camera (smooth camera), Dialogic (dialogue), ProtonScatter
(3D prop scattering) — retained on disk but **disabled** in `project.godot`
under the active v2 policy. None owns a core system.
**Godot MCP Enhanced 0.41.2** is also installed in
`addons/godot_mcp_server/`, disabled because Godot 4.3 compatibility is unverified.
See [provenance and setup limits](docs/MCP_ENHANCED.md). Full historical status for
all 15 researched tools (LimboAI, Terrain3D, Voxel, Effekseer,
GodotSteam + built-in equivalents like Jolt/Recast/FastNoiseLite)
is in [`docs/TOOLS.md`](docs/TOOLS.md).

## 🆓 Zero-budget asset pipeline

| Need | Free source / tool |
|---|---|
| 3D models | **Blender**, Quaternius, Poly Pizza, Kenney → export `.glb` |
| Textures | Poly Haven, ambientCG, **Material Maker** (local) |
| 2D sprites | Kenney, OpenGameArt, itch.io free packs |
| SFX / music | Kenney Audio, Freesound, Soniss GDC bundles |

## 🗺️ Next steps

1. Run `./tools/headless_test.sh` on your PC — confirm all green.
2. Change one thing (speed, jump, level layout) and re-run the tests.
3. Edit the original art generator or level tables; see `docs/ASSETS.md`.
4. Go 3D via `docs/EXTENDING_3D.md` — the signal/autoload patterns
   carry straight over to `CharacterBody3D` / `Area3D`.

Happy building! 🚀
