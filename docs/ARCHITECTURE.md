# Architecture — Aether Isle

Everything lives in `scripts/game/` (31 GDScript files, ~9 500 lines) and is
preloaded explicitly — there are **no `class_name` declarations** and no
editor-imported resources, so the project parses and runs from a fresh clone
with zero import side-effects.

## Boot order

```
project.godot
├─ autoload AudioSys  (audio_sys.gd)  — synthesized PCM sfx + music, buses
├─ autoload Game      (game.gd)       — orchestrator: state machine, profile,
│                                       models, world flags, clock, autosave
└─ scene Main.tscn → main.gd          — menu backdrop world, game start /
                                        load / respawn flow, music switching,
                                        --smoke-test harness
```

`Game.state` is one of `menu · loading · playing · paused · dialogue · dead ·
victory`. The SceneTree is paused for every overlay; UI runs in
`PROCESS_MODE_ALWAYS`.

## Layers

**Pure logic (no engine nodes, mirrored by 74 Python tests in `tests/`)**

| File | Role |
| --- | --- |
| `data.gd` | All content tables: 6 classes (3 active skills + 1 passive each), abilities incl. mage affinity spells (fire/water/earth/wind), crystal items keyed by (monster, rank), enemies with ranks + crystal drops, 10 quests, 9 in-village NPCs, 4 landmarks, 3 waystones, rumours, grades |
| `rpg.gd` | Derived stats from the 7 attributes, XP curve, grades, damage / block / parry / dodge maths, upgrade costs |
| `inventory_model.gd` | v2 slot-based bag: exactly 10 slots, stacks of max 5 (crystals stack per monster+rank), quest pouch, equipment slots, gold, equip rules, consumables, starter kits, weapon upgrade chain, v1-save migration |
| `quest_model.gd` | Availability, progress hooks (talk/kill/gather/discover/upgrade), turn-ins, tracker lines, serialisation |
| `world_gen.gd` | Deterministic island: int-hash value noise, radial island + cape + bay + peak + lake + trails + landmark pads, biomes (v2: forest-dominant, grass skirt around the village), distance-from-village monster rings, scatter, fixed nodes. Seed 20261223; land area verified = 15.00 km² |
| `save_load.gd` | Versioned JSON save (atomic rename), SAVE_VERSION 2 with v1 migration accepted, validation, settings ConfigFile |
| `input_setup.gd` | Registers every input action in code |

**World & actors**

| File | Role |
| --- | --- |
| `island_world.gd` | Chunk streaming (64 m chunks, 8×8 quads, one shared vertex-colour material, trimesh collision ring), village & landmark construction, decor multimeshes, NPCs/enemy spawners/interactables placement, baked 128² map image, discovery & boundary checks |
| `buildings.gd` / `decor.gd` | Procedural buildings (enterable houses) and primitive-composite nature meshes |
| `day_night.gd` | Sun/moon arc, ProceduralSky + fog lerp from `Game.time_minutes` |
| `player.gd` | First-person-third-person hybrid controller: combo/heavy, block+parry window, dodge, roll, slide, swim, stealth, stamina, abilities Q/E/R, buffs, levels, serialisation |
| `enemy.gd` / `enemy_spawner.gd` | FSM AI (idle/patrol/chase/windup/recover/stagger/dead), pack alert, kiting, heavy slams with telegraphs, boss volleys + adds, taunt/stun/slow/burn, distance-LOD activation |
| `npc.gd` | Villagers: schedules-lite wandering, quest markers (!/?/…), greetings, services |
| `interactable.gd` | Chests, herbs, ore, fishing spots, campfires, shrines, waystones, signposts |
| `projectile.gd` | Manual-motion projectiles with ray + swept-sphere hit detection, splash, burn/slow payloads |
| `fx.gd` | Self-freeing VFX: damage numbers (capped at 24), bursts, slash arcs, telegraphs, level pillars |

**UI (CanvasLayer, absolute layout in a 1280×720 canvas_items canvas)**

| File | Role |
| --- | --- |
| `ui_theme.gd` | Gold-on-dark factories shared by every screen |
| `hud.gd` | Bars, buffs, minimap, quest tracker, hotbar with cooldowns, boss bar, toasts, area titles |
| `status_screen.gd` | The reference-image status sheet: double gold border, identity rows, seven-axis radar chart with grades, ATTRIBUTES / MAX GROWTH POTENTIAL / EQUIPMENT tabs |
| `inventory_screen.gd` / `quest_log_ui.gd` / `map_ui.gd` | Item actions, quest tracking, world map + waystone fast travel |
| `dialogue_ui.gd` / `shop_ui.gd` | Typewriter dialogue with quest offers/turn-ins and NPC services; buy/sell |
| `menus.gd` | Title, character creation (6 class cards), settings, pause, death, victory |
| `ui_root.gd` | Owns all screens, routes input (C/I/J/M/F/Esc), mouse capture, pause handling |

## Data flow

`main.gd` builds world → player → ui_root and registers them as `Game.main /
Game.world / Game.player / Game.ui`. Models live on `Game` so every layer
reaches the same truth; mutations emit signals (`stats_changed`,
`gold_changed`, `toast`, `quest_signal`, …) and the HUD/screens listen.
Quest hooks fire from gameplay events (`Game.register_kill`,
`Game.grant_item`, `Game.discover_landmark`, …) — nothing polls.

## Performance budget (4 GB RAM / 1.10 GHz)

- Renderer: `gl_compatibility`, `scaling_3d_scale` 0.75, 30 fps cap,
  shadows off by default, short far plane (180–420 m by setting).
- Terrain: one build per frame from a nearest-first queue, unload radius+1,
  81-vertex chunks, no LODs, no floating origin (documented: island is
  ±2 560 m, float32 precision is fine).
- Enemies: think every 0.15–0.35 s staggered; frozen beyond 150 m; spawners
  cap full simulation at 3 enemies, respawn timers are free.
- FX and audio: damage numbers capped at 24; sfx pool of 8 players;
  music loops 8 s synthesized @ 22 050 Hz mono.
- UI: no per-frame rebuilds — HUD polls small values; status/inventory/
  quest/map rebuild only on open, tab switch or `stats_changed`.

## Save format

`user://aether_isle_save_v1.json` — versioned dict: profile, player state
(class, level, xp, allocated points, ability ranks, hp/mp/stamina, position),
inventory + equipment + gold, quests, world flags (opened chests, gathered
nodes, dead bosses, discovered landmarks, attuned waystones), clock, kills,
deaths, playtime. Written atomically (`.tmp` + rename), validated on load.

## Verification

- `tests/test_*_logic.py` etc. mirror the pure-logic files line-for-line
  (74 assertions, stdlib Python, run in CI, plus 6 legacy phase mirrors).
- `godot --headless --path . -- --smoke-test` compiles every script inside
  the real engine, builds the world, starts a game, walks the player,
  verifies combat maths, quest hooks, the equip path and the save/load
  roundtrip (including the player-rebuild flow), opens the status /
  inventory / quest log / map screens, opens NPC dialogue, turns in a real
  quest, opens the shop, casts a real class ability, flies a projectile and
  skips day→night, then exits 0/1. CI runs this against Godot 4.3-stable on
  every push and commits the engine log to `ci-logs/last_smoke.log`.
- Headless notes: under `DisplayServer headless` (CI only) the dummy
  renderer is crash-prone for meshes created after startup, so `decor.gd`,
  `fx.gd`, streamed chunk visuals and enemy visuals degrade gracefully to
  logic-only stand-ins. On a real display none of these guards trigger.
