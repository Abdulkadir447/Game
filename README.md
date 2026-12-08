# Edenvale — The First Hunt

An **offline first-person PC demo** in **Godot 4.3 Compatibility**:
explore **Linden Vale**, meet children, adults and elders, then hunt beginner
**slimes and orcs in Bramblewood**. Return to the village for a contract reward
and a clear demo ending.

## Play

1. Import `project.godot` in Godot **4.3**, let import finish, then **F5**.
2. Choose **Enter Linden Vale**. Start with your blade already equipped.
3. Walk north and talk to **Ranger Imani** at the gate with **E**.
4. Accept the contract, clear the four forest encounters, then return to Imani.

**WASD/arrows** move, **mouse** looks, **Space** jumps, **left mouse/J** sword,
**right mouse/K** Echo, **E** talk/use, **Esc/P** pause/release mouse.
No on-screen gameplay buttons. Settings includes view-only controls, sensitivity,
FOV and invert-Y. No Node, Blender, API key or runtime network dependency.

The supplied ZIP is **Godot source, not a standalone EXE/APK or web build**.
[Complete demo walkthrough, saving and limitations](docs/3D_PROTOTYPE.md).

## Included

- Ten village cottages, two camp huts, market, well, fields and timber gate.
- Dense, spatially instanced forest surrounding the clearing, with winding paths,
  western/eastern loops, an outer ridge trail and a woodcutters' camp.
- Nine named villagers, including two playing children and two elders.
- Supplied skinned human/creature models, fitted human rig, imported creature clips.
- Supplied trees, rocks and plants; mesh-derived first-person hands.
- First-person arm/wrist sword arcs with contact timing and recovery, not idle wobble.
- Four authored beginner encounters, wall-aware hits, finite Echo, safe village.
- Contract objective → hunt → return → 12-coin/Trailkeeper completion reward.
- Separate validated checkpoint, replay confirmation, optional judgment/rebirth.
- Existing deterministic Faith/debt/body rules and earlier 2D/3D scenes preserved.

This uses stylized supplied models and a compact playable slice, not a finished
RPG, town simulation, mocap showcase, full inventory economy or open world.
[Research, scope and acceptance criteria](docs/DEMO_DESIGN.md).

## Earlier scenes and tools

- `scenes/Refuge3D.tscn`: preserved beacon/warden prototype;
  [original guide](docs/REFUGE_PROTOTYPE.md).
- `scenes/LifeCourtyard.tscn`, `scenes/CombatRoom.tscn`, `scenes/Main.tscn`:
  preserved 2D work. Their saves are separate from the demo.
- [Blender/bpy cloud asset recipe](docs/BLENDER_PIPELINE.md).
- [Free assistant-side toolkit and all 37 acquisition decisions](docs/FREE_AGENT_TOOLKIT.md).
  These tools are not game runtime dependencies and require no user-PC setup.

`python3 tools/package_android_project.py` retains the historical command/file
name but packages clean **Godot source**, not Android. Packaging excludes editor
addons, tests, tooling, node_modules, caches and credentials. Engine CI uses the
clean package for actual Godot 4.3 compile, physics, controls, life-loop and demo
checks; Linux renderer checks are not a physical Windows playtest.

## Supplied model replacement

Characters, hands, enemies, trees, rocks and vegetation now use selected working
copies from the `Added Models` upload. **No ZIP, sword or building asset is tracked
in that upload**; those missing replacements cannot be swapped yet.
[Exact replacement map, rigging method, source provenance and exceptions](docs/models/REPLACEMENT.md).
Original upload licenses/credits still need preserving before public release.

## Village / forest reference rebuild

The supplied overhead reference now guides the playable layout: a clustered
village clearing surrounded by dense forest, winding connected trails, combat
glades and a smaller eastern camp clearing. The main camera is still first-person.
[Layout, performance approach and reference scope](docs/FOREST_REFERENCE.md).

## Eight-ZIP model upload

The now-accessible `dc667cce` (**Added the folders**) upload was audited: eight
archives, 433 members. Nine selected working copies replace cottage/well/market/
bench visuals, add edge props and replace the held sword. The current demo uses
22 curated GLBs; whole packs are not bundled.
[Exact archive selection and rights caveat](docs/models/ARCHIVE_REPLACEMENT.md).

## Reincarnation systems foundation (not yet the active gameplay loop)

The authoritative [systems rulebook](docs/SYSTEMS_RULEBOOK.md) records the user's
mechanics map and clarifications: ordinary coins coexist with Faith, rebirth uses
the world's current era, and a future OpenRouter Judge is an outside observer—not
a third-person camera. New opt-in domain modules provide an identity/event ledger,
death-only rubric evaluation, Faith expiry/debt and replay validation. Missing
prices, weights, eras and traits remain explicitly unconfigured.

The village still runs the preserved **legacy prototype** rules; it has not been
represented as the complete new design. No OpenRouter calls, 500 trained LoRAs,
voice input, new trait catalogue or destructive save migration are added.
