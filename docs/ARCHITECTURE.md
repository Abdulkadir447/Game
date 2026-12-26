# Architecture — Aether Isle

Everything lives in `scripts/game/` (38 GDScript files) and is preloaded
explicitly — there are **no `class_name` declarations** and no
editor-imported resources, so the project parses and runs from a fresh clone
with zero import side-effects.

**v3 visual layer.** The old low-spec budget is gone; the game now ships a
full art pipeline, all procedural and generated in-repo:

- `textures/` — 18 baked PBR sets (albedo + normal + roughness each) made
  by `tools/gen_textures.py` (numpy/PIL): grass, forest floor, dirt, sand,
  rock, snow, wood, plaster, roof tiles, cobble, bark, leaves, linen,
  leather, metal, lava, dressed stone, canvas — seamless, 1024².
- `scripts/game/shaders/` — 6 custom spatial shaders: terrain splat
  (vertex-colour RGBA weights → 5 PBR layers + slope rock + macro
  variation + wet shoreline), animated water (dual-wave normals, fresnel,
  foam), wind-swaying foliage (vertex-colour sway weight), character
  (tinted base PBR + rim light + hit-flash uniform), portal rune swirl,
  waving banner cloth.
- `materials.gd` — cached material foundry (terrain/water/foliage/pbr/
  character/portal/banner/glow), headless-safe.
- `meshkit.gd` — procedural mesh foundry: lathe-turned limbs, faceted
  boulders, layered pines, canopy oaks, bushes, grass tufts, ferns,
  flowers, plus cached textured box/cylinder instances.
- `rig.gd` — the character foundry. Articulated humanoid rigs (male and
  female build proportions, joint tree hips→spine→chest→neck→head,
  shoulders/elbows/hands, legs/knees/feet) with pose/gait/attack/stagger/
  block/death animation functions; a quadruped wolf with gait + lunge; a
  spider; and a weapon forge (sword, greatsword, daggers, mace, bow,
  staff, holy staff, shield, axe — tier glows, origin at the grip).
- `appearances.gd` — the look bible: skin tones, hair colours/styles per
  gender, per-class outfits, 9 villager looks, 6 enemy looks (incl. wolf/
  spider kinds) → cfg dicts for the rig.
- `animator.gd` — procedural animation driver node: blends gait/attack/
  stagger/block/death poses each frame + idle breathing; works on humanoids,
  wolves and spiders.

Character creation offers **male/female** body type plus skin/hair choices
with a live rotating A-pose SubViewport preview; the Status window renders
the player's **entire body in an A-pose** in its own SubViewport
(`Rig.pose_apose`), rebuilt each time the window opens.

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
| `island_world.gd` | Chunk streaming (64 m chunks, 48×48 quads, world-space UVs + hand-computed tangents, per-vertex splat weights, PBR terrain shader, trimesh collision ring), village & landmark construction, layered flora multimeshes (mixed pine/oak species, ferns, flowers, tufts, dual rocks), NPCs/enemy spawners/interactables placement, baked 256² map image, discovery & boundary checks |
| `buildings.gd` / `decor.gd` | v3 architecture from textured PBR primitives: timber-framed plaster houses with tile roofs, chimneys, glowing windows, furnished interiors; temple with eternal flame; forge with glowing coals; palisade with pennants; rune waystones. decor.gd is now a thin facade over MeshKit/Materials (same public API) |
| `day_night.gd` | v3: ACES tonemapping, glow, aerial fog that thickens at dawn/dusk, warm sun with dual-cascade shadows, cool moon arc at night, dawn/dusk sky gradients, exposure shaping — all from `Game.time_minutes` |
| `player.gd` | First-person controller with **animated arms** (v3: two forearm rigs with fists — jab/cross/hook punches, slash/smash/stab weapon swings, bow draw, casts, block guard, stow/draw flourish, sway, bob, landing dip) over a full rigged body (male/female build, class outfit, weapon in hand). Combo/heavy, block+parry window, dodge, slide, swim, stealth, stamina, abilities Q/E/R, buffs, levels, serialisation. Owns the Status-window A-pose mannequin API (show_mannequin/refresh_mannequin) |
| `enemy.gd` / `enemy_spawner.gd` | FSM AI (idle/patrol/chase/windup/recover/stagger/dead), pack alert, kiting, heavy slams with telegraphs, boss volleys + adds, taunt/stun/slow/burn. v3: every enemy is a rigged, animated model from the appearance bible (humanoids with weapons, wolves with gait+lunge, spiders), hit stagger, animated death collapse. Distance-LOD activation |
| `npc.gd` | Villagers as fully modelled, animated people (per-NPC look, role props, walk cycle, idle breathing), quest markers (!/?/…), greetings, services |
| `interactable.gd` | v3 visuals: banded oak chests with glowing locks, faceted glowing crystals, shrines with rune glow, campfire with flame cones + light, waystones with portal-shader runes, ore veins, herb sparkles |
| `projectile.gd` | v3: fletched arrows and layered magic bolts with light + spark trail; ray + swept-sphere hit detection, splash, burn/slow payloads |
| `fx.gd` | Self-freeing VFX: damage numbers (capped at 24), glowing billboard motes (was cubes), slash arcs, telegraphs, level pillars, shader-aware hit flash |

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

## Renderer notes (hard-won — do not regress)

The v3 visual rework surfaced several Godot 4.3 `gl_compatibility` traps that
are invisible to headless tests and to every CPU-side introspection API. They
are documented here because each one produced a *silently* broken world.

- **Never set `MeshInstance3D.custom_aabb` on terrain chunks.** Terrain
  vertices are stored in absolute world coordinates and every chunk node sits
  at the world origin, so the culling box Godot derives from the vertices is
  already correct. A hand-written `custom_aabb` in chunk-local space told the
  renderer the geometry was at z = 0..64 while it actually sat at
  z = 1536..1600, so every chunk near the player was frustum-culled and the
  island rendered as bare ocean.
- **Never re-base decor onto a chunk-local origin.** `_localize()` subtracts
  the chunk origin from MultiMesh transforms; with world-space geometry that
  throws every tree ~1.5 km away and the monster forest renders completely
  empty. It is now a deliberate no-op.
- **The ground must not cast shadows.** A terrain chunk is one huge, nearly
  flat surface lit at a grazing angle, so it shadows itself into a solid black
  sheet. `cast_shadow` is off for terrain.
- **`TONE_MAPPER_FILMIC` corrupts hues under GL Compatibility.** It shifted the
  blue sky to violet and the green forest floor to mauve. Tonemapping is
  `TONE_MAPPER_LINEAR`; glow and colour adjustment are off for the same reason.
- **`fog_aerial_perspective` must stay 0** — any higher value blends distant
  ground towards the horizon colour and, from a raised camera, the whole island
  reads as if it were flooded.
- **Leave `ProceduralSkyMaterial`'s `radiance_size`, `sun_angle_max` and
  `sun_curve` at engine defaults**, and keep the v2 sky constants. Deeper, more
  saturated blues rendered violet towards the sun.
- **Biome splat weights must be normalised.** `_splat_at()` computes forest /
  dirt / sand / rock independently, so they can sum past 1.0; blending without
  normalising summed the colours and made the forest floor render reddish.
- **A `ShaderMaterial` on the terrain mesh needs `render_mode cull_disabled;`.**
  The chunk mesh is built by hand and its winding does not present a front face
  to an above-ground camera. The old `StandardMaterial3D` set
  `cull_mode = CULL_DISABLED`, so this never showed; the moment any shader
  material was used — even a six-line flat magenta one — the entire island
  vanished and the ocean showed through ("flooded world"). Supplying UV and
  tangent arrays is also required, but was NOT the cause of the invisibility.
- **Do not set `NORMAL_MAP` in the terrain shader.** That advice still holds:
  tangents are supplied now, but the albedo detail tiling carries the surface
  relief and the risk is not worth it.

## Terrain generation (v3 — techniques from `skills/blender/skills/blender-environment-kits`)

The island is generated in `world_gen.gd` from a pure, deterministic function so
`tests/test_world_gen_logic.py` can mirror it line-for-line in Python. The
algorithms are ported from the installed environment-kits terrain skill (its
Python scripts could not be run here — there is no Blender in the sandbox — so
they were re-implemented in GDScript):

- **Multi-scale landform stack** (`landforms`): continental fBm at ~900 m,
  rolling hills at ~220 m, a **ridged multifractal** (`ridged_fbm`, the skill's
  `--type ridged`, 5 octaves) for real ridge lines and mountain ranges, and
  medium ground detail at tens of metres. Relief scales in with distance from
  the shore (`inland_mask`), so the coast stays a gentle plain.
- **Thermal erosion** (`_erode_heightfield`): the skill's `_erode` — anything
  steeper than the **33° talus angle** sheds `excess × 0.25 × 0.25` to each
  lower neighbour, 14 passes, over a **129×129** grid (the skill's recommended
  `2^n+1` size). Valleys fill in, slopes relax, crests sharpen. The grid is
  bilinearly sampled and blended in by `inland_mask`, so the authored coastline
  is untouched. Built once in `build_world()` behind the loading screen.
- **Sub-grid detail** (`fine_detail`): 6 m and 16 m fBm added *after* erosion,
  because the 40 m grid cannot carry it and erosion would smear it flat.
- **Flatten play areas** (the skill's `--flatten X Y R`): the beginner village
  sits in a 320 m radius plain where relief is damped back to gentle rolling
  ground and blended with a smoothstep. Without this the first pass put the
  village on a 50 m mountainside.
- **Slope/height driven material** (`_splat_at` + `shaders/terrain.gdshader`):
  the skill's `_material` rules — rock above **35°**, scree taking over with
  altitude, snow above 72% of peak height that slides off slopes steeper than
  **40°** — every boundary broken up with noise. `COLOR` carries the splat
  *weights* (R forest floor, G dirt, B sand, A rock) and the shader blends the
  real PBR sets from them in world space, with macro breakup and two close-up
  detail bands. **This shader was written in v3 but never actually wired up —
  the ground was rendering as an untextured vertex-colour sheet, which is most
  of why it read as "flat with just bumps".** Enabling it raised measured ground
  colour variation from 25 distinct values (stdev 2.6) to 74 (stdev 12.8).
  Curvature still gives cheap valley darkening / crest lightening.
- **Slope- and height-limited scatter** (the skill's `scatter.py`): no tree or
  ground cover is placed outside its slope/height range, and enemies re-roll a
  spawn that lands on a cliff.

Measured effect: a 64 m chunk in the forest near the village now carries
**~8.6 m of relief (p90 ~21 m)** where the old field gave well under a metre.
`tests/test_world_gen_logic.py` mirrors all of it and asserts relief, a gentle
walkable village, and >95% walkable ground; `--smoke-test` re-checks relief on
the shipped GDScript.

## Character meshes (v3)

`rig.gd` builds every humanoid procedurally: a pivot tree of `Node3D` joints
with **lathe-turned** body parts parented to them — there is no sculpted mesh
and no skeleton/skinning anywhere in the project. Two bugs made the status
preview look wrong, both fixed:

- **Skin was drawn with the character shader and the `linen` PBR set.** That
  albedo is near-white, so every face blew out into a featureless white egg.
  `Materials.skin()` already existed for exactly this (its own comment says so)
  but `rig.gd` never called it. Skin now uses `Materials.skin()`.
- **Pauldrons were a bare `SphereMesh` per shoulder**, which read as two grey
  balls stuck on the body. They are now a shaped, flattened cap with a rim.
- **The class tabard was one flat box covering the entire chest** — the "blue
  plank" look. It is now a narrow shaped panel hanging chest to mid-thigh, front
  and back, with a belt band.

The rest of the body was rebuilt for the same reason: anatomical torso (waist
tuck, ribcage, pectoral mass, trapezius yoke, deltoid caps) instead of three
narrow lathes with gaps; limbs with bicep/calf swell and joint mass instead of
straight tubes; and a head whose eyes, nose, mouth, brows, ears and cheekbones
are sized to actually read at portrait distance.

## Performance budget

- Renderer: `gl_compatibility`, 60 fps cap, shadows off by default, short far
  plane (180–420 m by setting).
- Terrain: one build per frame from a nearest-first queue, unload radius+1,
  2 401-vertex chunks (48×48 quads), no LODs, no floating origin (documented:
  island is ±2 560 m, float32 precision is fine). The eroded height grid
  (129×129, 14 thermal passes) is built once in `build_world()`.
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
