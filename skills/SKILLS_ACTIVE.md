# SKILLS_ACTIVE.md — v2

Target: Godot 4.3 exactly · GDScript only · 2D · Compatibility · offline, zero API keys
Scope: 2D pixel action roguelike with a deterministic narrative director
Updated: 2026-12-03 · supersedes v1

Skills target 4.7. Treat their version claims as reference, never as proof of 4.3
compatibility. Flag before applying: typed dicts, `.uid` sidecars (4.4+);
`@abstract`, variadic params, `duplicate_deep()`, `scene_changed` (4.5+);
`pivot_offset_ratio`, `change_scene_to_node()` (4.6+); `offset_transform_*`,
`tween_await()`, directional one-way collision (4.7).

## 0. Order of operations

1. Load Tier 0, follow it.
2. Load all of Tier 1. Tier 1 is fully local — this is the gate.
3. Emit the section 6 table, then the one-line readiness summary, then execute the
   section 8 settings fix as the first change on disk.
4. Tier 1B arrives later and is non-blocking: load on arrival, never wait for it.
5. Tier 2 is per-task, never preloaded. Tier 3 needs an explicit trigger.

## 1. Tier 0

- skills/router/

## 2. Tier 1 — gate, all present locally

- skills/awesome-godot/godot-nodes-scenes/
- skills/gdas-godot/godot-autoload-architecture/
- skills/awesome-godot/godot-resources/
- skills/awesome-godot/godot-signals-groups/
- skills/awesome-godot/godot-gdscript/
- skills/donchitos-godot/agents/godot-specialist.md
- skills/donchitos-godot/agents/godot-gdscript-specialist.md
- skills/awesome-godot/godot-2d-movement/
- skills/gdas-godot/godot-characterbody-2d/
- skills/gdas-godot/godot-2d-physics/
- skills/awesome-godot/godot-physics/
- skills/el4cteo-godot/godot-input/
- skills/awesome-godot/godot-animation/
- skills/gdas-godot/godot-2d-animation/
- skills/el4cteo-godot/godot-game-feel/
- skills/awesome-godot/godot-tilemap/
- skills/gdas-godot/godot-camera-systems/
- skills/awesome-godot/godot-ui-control/
- skills/gdas-godot/godot-audio-systems/
- skills/awesome-godot/godot-audio/
- skills/gdas-godot/godot-debugging-profiling/
- skills/awesome-godot/godot-gdscript-headless-testing/
- skills/awesome-godot/godot-export/

## 3. Tier 1B — pending install, non-blocking

- skills/disciplines/game-feel/
- skills/disciplines/level-design/
- skills/disciplines/physics-tuning/
- skills/disciplines/performance-optimization/
- skills/disciplines/dialogue-systems/
- skills/disciplines/save-systems/
- skills/disciplines/ai-behavior-trees-utility-ai/
- skills/disciplines/game-ai/
- skills/disciplines/audio-design/
- skills/genres/roguelike/
- skills/genres/visual-novel/
- skills/workflows/prototyping/

## 4. Tier 2 — on demand

- skills/gdas-godot/godot-gdscript-mastery/
- skills/gdas-godot/godot-game-loop-collection/
- skills/scenario-godot/scenario-godot-2d/
- skills/scenario-godot/scenario-godot-architecture/
- skills/scenario-godot/scenario-godot-gameplay/
- skills/scenario-godot/scenario-godot-audio/
- skills/godotprompter/2d-essentials/
- skills/godotprompter/audio-system/
- skills/el4cteo-godot/godot-2d/
- skills/el4cteo-godot/godot-architecture/
- skills/el4cteo-godot/godot-ui/
- skills/el4cteo-godot/godot-testing-debug/
- skills/fetasty/godot/
- skills/fetasty/godot-gdscript/          (deprecated-API lookup only)
- skills/godogen/godot-task/
- skills/godogen/godogen/                 (orchestration prose; skip API stages)
- skills/gdas-godot/godot-agent-vision/
- skills/disciplines/input-systems/       [pending]
- skills/disciplines/camera-systems/      [pending]
- skills/disciplines/game-ui-ux/          [pending]
- skills/disciplines/create-game-assets/  [pending]
- skills/disciplines/procedural-gen/      [pending]
- skills/genres/rpg/                      [pending]
- skills/genres/platformer/               [pending]
- skills/workflows/game-jam/              [pending]

## 5. Tier 3 — explicit trigger only

- skills/awesome-godot/godot-shaders/ + donchitos shader specialist (after the slice runs, 2D only)
- Beehave — deferred. One enemy type gets a hand-rolled FSM; revisit at three enemy types.
- Dialogic — deferred until it is proven against the custom director.

## 6. Excluded — do not load

All skills/blender/**; awesome-godot/godot-3d-essentials; awesome-godot/godot-csharp;
awesome-godot/godot-multiplayer; donchitos csharp-specialist and gdextension-specialist;
ProtonScatter; Godogen Gemini/Tripo stages.

## 7. Canonical resolution table

| Topic | Canonical | Supplements only |
|---|---|---|
| GDScript | awesome-godot/godot-gdscript | el4cteo idioms, gdas mastery, fetasty deprecated API |
| Input | **el4cteo-godot/godot-input** | disciplines/input-systems |
| 2D physics | gdas-godot/godot-2d-physics | awesome-godot/godot-physics |
| Game feel | el4cteo-godot/godot-game-feel | disciplines/game-feel (promote on arrival) |
| Cameras | gdas-godot/godot-camera-systems | disciplines/camera-systems |
| UI | awesome-godot/godot-ui-control | el4cteo/godot-ui, disciplines/game-ui-ux |
| Audio | gdas-godot/godot-audio-systems | awesome audio, scenario audio, godotprompter audio, disciplines/audio-design |
| Animation | awesome-godot/godot-animation | gdas-godot/godot-2d-animation |
| Testing | awesome-godot/godot-gdscript-headless-testing | el4cteo/godot-testing-debug |

Note: `awesome-godot/godot-input` does not exist upstream. Do not cite it.

## 8. First change on disk — settings, before any feature

- `display/window/size/viewport_width = 320`, `viewport_height = 180`
- `display/window/size/window_width_override = 1280`, `height_override = 720`
- `display/window/stretch/mode = canvas_items`, `aspect = keep`
- `display/window/stretch/scale_mode = integer`
- `rendering/renderer/rendering_method = gl_compatibility`
- nearest filtering project-wide + texture import default
- `application/run/max_fps = 60`

Current state is 1152x648 base with aspect `expand` and no integer scale. Verify x6 at
1080p and x8 at 1440p. Integer scaling alone does not stop shimmer — camera and sprite
positions also need to land on whole pixels.

## 9. Director rules

Deterministic state machine, authored fragments, weighted picks, hard constraints,
serialised through a save system. Zero model calls. Zero network.

## 10. Change log

- v2: repointed input canonical to el4cteo (upstream gap); split Tier 1 into gate and
  pending; deferred Beehave and Dialogic; promoted the settings fix to first change.
