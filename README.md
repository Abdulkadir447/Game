# Aether Isle

A complete, single-player fantasy RPG for **Godot 4.3**, built to run on a
**4 GB RAM / 1.10 GHz** machine (OpenGL Compatibility renderer, 30 fps cap,
procedural visuals and audio — no asset downloads, no plugins, no accounts).

You wash ashore on Ashen Isle — a hand-tuned, deterministically generated
island of **15.0 km²** — and walk into Oakheart village. Six classes, ten
quests, eleven named NPCs, six enemy species, a day/night cycle with day-arc
lighting, synthesized sound effects and music, a full status sheet styled
after classic manhwa status windows, and an Ashen Warden waiting on the
Watcher's Peak.

## Play in three steps

1. Download **Godot 4.3-stable** (standard build, no .NET):
   <https://godotengine.org/download/archive/4.3-stable/>
2. Open this folder in the Godot Project Manager (import `project.godot`).
3. Press **F5**.

Everything is built in code on first boot; the title menu appears over a
live fly-over of Oakheart. First boot synthesizes the audio bank (a second or
two on slow machines).

## Verify from the command line

```bash
# headless smoke test: compiles every script, builds the world, starts a
# game, walks the player, exercises combat/quests/equip/save-load, opens
# every UI screen, talks to an NPC, trades, casts an ability, flies a
# projectile and skips day→night — exits 0/1
godot --headless --path . -- --smoke-test
```

CI runs exactly this on GitHub's runners (see `.github/workflows/prototype.yml`),
plus pure-Python logic-mirror tests for the RPG maths, inventory, quest and
world-generation models:

```bash
for t in tests/test_*.py; do python3 "$t"; done   # 74 tests, stdlib only
```

## Where things are

| Path | What it is |
| --- | --- |
| `project.godot` | Godot 4.3 project entry (Compatibility renderer, 1280×720 canvas stretch, 30 fps cap) |
| `scenes/Main.tscn` | Single scene root; everything else is built in code |
| `scripts/game/` | The whole game — 31 GDScript files (~9 500 lines), see `docs/ARCHITECTURE.md` |
| `tests/` | Python mirror tests of every pure-logic model (74 assertions) + legacy phase tests from the earlier prototype track |
| `docs/HOW_TO_PLAY.md` | Controls, systems, tips |
| `docs/ARCHITECTURE.md` | Layer map, data flow, performance budget |
| `docs/validation/` | Validation notes from the earlier prototype track (kept for history) |

## Design pillars

- **Terrain.** 64 m chunks at 48×48 quads with a PBR splat shader driven by
  slope and height — rock on steep faces, snow on the peaks — over a generated,
  thermally eroded height field. The beginner village stays a gentle meadow.
- **Cheap to run.** One chunk build per frame, enemies frozen beyond 150 m,
  at most 3 fully simulated enemies per region, capped damage numbers, no
  dynamic shadows by default, synthesized 22 kHz mono audio.
- **Deterministic world.** Seed `20261223`; integer-hash noise mirrored
  line-for-line in Python tests; the island's land area is numerically
  verified at **15.00 km²**.
- **Pure-logic core, tested.** `data.gd`, `rpg.gd`, `inventory_model.gd`,
  `quest_model.gd`, `world_gen.gd` and `save_load.gd` contain all game rules
  and are mirrored by 74 passing Python tests run in CI.
- **No hidden dependencies.** No addons, no downloaded assets, no network at
  runtime. The save file is plain JSON in `user://`.

Made for the floor spec. Have a good voyage.
