# Ash & Echo — The First Refuge

An **offline PC first-person 3D reincarnation RPG prototype** in Godot 4.3
(Compatibility renderer). Make choices, fight wardens, die, face an auditable
judgment, spend Faith on a new body, and return to a world that remembers the
dead without recognising your soul.

**3D is now the default**, following the change in direction. The old 2D
courtyard and combat prototypes remain intact as fallbacks.

## Play

1. Import `project.godot` in **Godot 4.3**, wait for import, then press **F5**.
2. Click **Begin this life**.
3. **WASD/arrows** move/strafe, **mouse** looks, **Space** jumps, **E** interacts.
   **Left mouse/J** attacks; **right mouse/K** uses Echo Pulse; **Esc/P** pauses
   and releases the cursor. There are **no on-screen gameplay buttons**.
   **Esc → Settings → View keyboard & mouse controls** lists the bindings.
   Settings also saves sensitivity, invert-Y and field of view.
4. Speak to **Orin** in the north-west academy, study, equip at the blade rack,
   then visit the beacon to the north. Sharing or stealing the food is optional.
5. Die in combat or use the shrine. Spend Faith at judgment, choose a body,
   then meet an NPC again to see persistent world memory.

For a clean import without optional editor addons:

```sh
python3 tools/package_android_project.py
```

Extract `exports/KanoDash-Prototype.zip` into a fresh folder and import its
`project.godot`. The historical packaging command/filename is retained; this is
**Godot source, not an APK, EXE or web build**. No API key or network service is
needed. Newer Godot versions and physical mobile devices are not validated.

**[Full 3D controls, route, rules, saving and limitations →](docs/3D_PROTOTYPE.md)**

## What's playable

- True 3D CharacterBody movement, gravity, jump and solid courtyard collisions.
- Eye-height first-person camera, mouse look, a sword viewmodel and labelled landmarks.
- PC settings and a controls reference, separate from the world save.
- Three authored NPCs, optional academy, food choice, blade pickup, beacon hunt.
- Directional sword damage and charged/cooldown AoE Echo Pulse.
- Deterministic Faith accounting, debt, immediate spending and reincarnation.
- Body benefits, persistent deeds, and achievement-plus-death era advancement.
- Separate replay-validated local 3D save and confirmed world reset.

World geometry is original procedural placeholder art. Enemy pursuit is basic,
not navmesh pathfinding. No free-orbit camera, rigged animation, open world,
multiplayer, runtime AI or arbitrary player-created techniques yet.

## Validation

GitHub Actions imports a **clean addon-free package** with exact Godot 4.3,
compiles game/test scripts and runs domain, 2D regression and 3D integration
suites. The 3D suite injects real keyboard/mouse events and checks physics,
combat, judgment, reincarnation and saves. A separate **non-headless** software
OpenGL/Xvfb pass captures a gameplay screenshot and checks that the world area
is not flat. Logs and screenshot are retained as CI artifacts.

Local Python checks (Pillow required):

```sh
python3 -m unittest discover -s tests -p 'test_*.py'
```

For engine suites with a local Godot 4.3 installation and graphical session
(or wrap the command with `xvfb-run -a` on a Linux software-rendering host):

```sh
GODOT=/path/to/godot ./tools/headless_test.sh
```

Headless tests and software-rendered CI are not a substitute for actual device
usability/GPU testing. If startup fails, send the **first red error + filename**,
Godot version and a screenshot. The default 3D scene does not use Dialogic.
Optional vendored editor addons are outside gameplay-package compatibility.

## Repository map

```text
scenes/Refuge3D.tscn       Default 3D game
scripts/refuge_3d.gd       3D world, player, combat and UI
scripts/life_run.gd        Shared deterministic rules, journal and save validation
scenes/LifeCourtyard.tscn  Preserved 2D reincarnation prototype (F6 to run)
scenes/CombatRoom.tscn     Preserved 2D combat experiment
scenes/Main.tscn           Original platformer
assets/vfx/pixelfx/        MIT 2D effect sheets, license and notices
tests/                    Offline, engine and rendered-capture checks
```

Historical 2D documentation: [2D prototype](docs/2D_PROTOTYPE.md).
Third-party code retains its original licenses. Pixelfx sheets derive from
[patch-gg/pixelfx](https://github.com/patch-gg/pixelfx); see their pinned notices.
These sheets remain in the 2D fallback, not a 3D asset conversion.

## Blender asset generation

The original `bpy` prop-kit script is included at
`tools/blender/build_refuge_kit.py`. It creates five GLBs and an editable .blend
without clearing your scene. See [Blender run instructions](docs/BLENDER_PIPELINE.md).
These are optional art-kit exports, not automatically installed game replacements.

[Current skill plan](skills/SKILLS_ACTIVE.md) · [Applied guidance / remaining gaps](docs/SKILL_USAGE_PC.md).

## Assistant-side free toolkit

Sculta (Forma), plinkfx and meshoptimizer are pinned and smoke-tested in an
isolated build-time folder. Selected licensed reference subsets are downloaded;
all 37 reviewed repository decisions are documented. **No tool needs running on
your PC, and none is a game runtime dependency.** See
[the acquisition report](docs/FREE_AGENT_TOOLKIT.md) for what is installed,
reference-only, deferred, and actually tested.
