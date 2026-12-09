# Installed Godot Skills — Manifest & Research Notes

Installed 2026-12-03 by cloning each upstream repo (shallow) and copying
only the skill files (`SKILL.md` + `references/` + `scripts/` + `assets/`)
into this repo. Upstream licences: Apache-2.0 (awesome-gamedev),
LGPL-3.0 (GDAS), MIT (fetasty, GodotPrompter, Donchitos, EL4CTEO,
Scenario). Source URLs below — check upstream for the latest version.

## How to use (router rule)

Start from `skills/router/SKILL.md`: it detects the engine from
`project.godot`, reads the **pinned version first**, then loads the
minimal skill set. This project is pinned to **Godot 4.3**
(`config/features` in `project.godot`). The installed skills target
**4.7** — per the router, existing projects keep their pinned version,
so the rewrite only uses APIs present in both 4.3 and 4.7
(e.g. `get_gravity()`, `TileMapLayer`, typed signals). APIs new in
4.4+ (typed dictionaries, `@abstract`) are **not** used.

## Installed

| Folder | Source repo | What it is |
|---|---|---|
| `skills/router/` | gamedev-skills/awesome-gamedev-agent-skills | Master router — engine/task dispatcher |
| `skills/awesome-godot/` (16) | same | godot-2d-movement, godot-gdscript, godot-nodes-scenes, godot-signals-groups, godot-physics, godot-ui-control, godot-audio, godot-gdscript-headless-testing, godot-tilemap, … + `check_godot_project.py` |
| `skills/gdas-godot/` (10) | thedivergentai/Game-Dev-Agentic-Skills | godot-characterbody-2d (expert_physics_2d.gd), godot-gdscript-mastery, godot-autoload-architecture, godot-camera-systems, godot-audio-systems, godot-game-loop-collection, godot-2d-physics, godot-debugging-profiling, godot-agent-vision, godot-2d-animation |
| `skills/fetasty/` | fetasty/godot-skills | godot + godot-gdscript: current best practices, deprecated-API table, module references |
| `skills/scenario-godot/` (4) | scenario-labs/skills | scenario-godot-architecture, -audio, -gameplay, -2d (+ references/scripts) |
| `skills/godotprompter/` | jame581/GodotPrompter | 2d-essentials, audio-system |
| `skills/el4cteo-godot/` (7) | EL4CTEO/godot-skills | Godot 4.7 exact-API: architecture, gdscript, game-feel, testing-debug, 2d, input, ui |
| `skills/donchitos-godot/` | Donchitos/Claude-Code-Game-Studios | Godot specialist agent definitions |
| `skills/blender/` (28) | EL4CTEO/blender-skills | Blender 5.3 workflows (for the 3D extension — you have Blender) |
| `skills/godogen/` | lovecodeworld/godogen | godogen orchestrator + godot-task executor (quirks, scene/script generation, test harness, doc_api). ⚠️ Its asset-generation stage needs Gemini + Tripo keys — the code/scene/test parts work without them |

## Research corrections (what was wrong in the earlier list)

- ❌ `thedivergentai/GD-Agentic-Skills` **does not exist**. Correct name:
  `thedivergentai/Game-Dev-Agentic-Skills` (installed above as GDAS).
- ✅ `fetasty/godot-skills` **does exist** (36★) — the direct API lookup
  failed earlier due to rate limiting; found via search. Installed.
- 🆕 **Missing skills found and installed** (not in your original list):
  - `Donchitos/Claude-Code-Game-Studios` (41k★, 49 agents / 75 skills) —
    the largest Godot agent studio; installed its Godot specialists.
  - `jame581/GodotPrompter` (1k★) — the "GodotPrompter" you mentioned;
    installed 2D + audio skills.
  - `EL4CTEO/godot-skills` + `EL4CTEO/blender-skills` (4.4k★) — 4.7
    exact-API skills; installed Godot subset + full Blender set.
  - Also seen (not installed, similar niche): alexmeckes/godot-claude-skills,
    Randroids-Dojo/Godot-Claude-Skills, vl4dt/godot-skills,
    edemaistre/godot-expert-skills, haxqer/godot-skill,
    hbilal9/godot-ai-skills, TheMarco/godot-game-skills.

## Researched but NOT installed as skills (not skill libraries)

| Repo | What it actually is | Why not installed |
|---|---|---|
| IvanSkainet/arena-agent ("arena-bridge") | Skainet Bridge: MCP/REST automation bridge for AI agents (Python, 36MB) | A bridge tool, not Godot knowledge. The headless-test workflow in `tools/` covers the same need without extra infra. Revisit if you want live editor control. |
| WojciechMichna/godot-agent-arena | Dockerized Godot + noVNC testbed for benchmarking browser agents | Test infrastructure, no SKILL.md knowledge. |
| JustInternetAI/AgentArena | Godot-native C++ framework for LLM NPCs (45MB) | Game-AI framework to *use in a game*, not a coding skill. |
| godot-fun/gai | An AI coding agent built *in* Godot (47MB) | An app, not a skill library. |
| OpenDCAI/GameFactory-3A | 3A asset-generation framework (Tripo/Meshy keys) | Paid APIs — skipped per zero-budget rule. |
| RainNameless/aigccat | Self-hosted 3D pipeline (200MB, Tripo/OpenAI) | Too large + paid backends. |
| Snodrod/AstraForge | Local AI 3D studio (needs 8GB+ NVIDIA VRAM) | Hardware you don't have. |
| aitexture/ai-texture, Vuena/vuena-assets-mcp, wakeofluna/godot-procedural-textures | Texture/model *tools* (MCP server, addons) | Tools, not skills. Free alternatives documented in `docs/EXTENDING_3D.md` (Poly Haven, Kenney, Quaternius, Material Maker). |

## Rewrite changelog (skills as source of truth)

| Skill rule | What changed |
|---|---|
| godot-2d-movement: `velocity += get_gravity() * delta`, one `move_and_slide()`, read `is_on_floor()` **after** | `player.gd` rewritten: no more `ProjectSettings` gravity hack; floor snap/stop-on-slope set; accel/friction via `move_toward` |
| godot-gdscript: type by default, `:=` only for static types | All scripts fully typed; `class_name` on every script |
| godot-nodes-scenes: autoloads in `project.godot`, `@onready`/`%UniqueName`, set state before `add_child` | New autoloads `GameState` + `AudioManager`; `Main` no longer owns score/lives/save; static-var restart hack removed |
| godot-signals-groups: child emits **values** upward, parent connects with Callable | `Coin.collected(value: int)` (was passing the node); `GameState` signal bus for score/lives |
| godot-ui-control: Control + CanvasLayer + anchors/containers + focus | `hud.gd` rebuilt with proper containers, theme overrides, `grab_focus()` |
| godot-gdscript-headless-testing: `SceneTree._initialize()`, tests return `true`, real exit code | `tools/headless_test.gd` fixed (was `_init` + `await`); new `tests/test_runner.gd` |
| fetasty deprecated table: no `yield`, no string `connect`, no `$Path` in `_process` | Verified: all connections are Callable-based; node refs cached in `@onready` |
| godot-nodes-scenes checker | `check_godot_project.py` installed and run (see README) |
