# Ash & Echo — The First Refuge (3D prototype)

A small **PC first-person, offline, deterministic, low-poly 3D** reincarnation RPG prototype.
The default scene is now `scenes/Refuge3D.tscn`. The original 2D courtyard and
combat experiments remain available, but they are not the default game.

## Open and play

1. Extract the source ZIP into a **fresh folder**. Do not mix it with an old
   checkout containing Dialogic/editor addons. The clean ZIP excludes addons.
2. Import `project.godot` with **Godot 4.3**, Compatibility renderer.
3. Let the first import finish, then press **F5 / Run Project**.
4. Click **Begin this life**. The mouse is captured for first-person look.
   Press **Esc** to pause and release it. Losing window focus also pauses.

This is Godot source, **not an EXE, APK or web build**. Newer engine versions and
physical mobile devices have not been validated. No API key is needed.

| Action | PC binding |
|---|---|
| Move / strafe | WASD or arrows, relative to your view |
| Look | Mouse movement |
| Jump | Space |
| Sword | Left mouse or J |
| Echo Pulse | Right mouse or K |
| Talk / examine / equip | E |
| Pause, save, memory, reset | Esc or P |

There are **no on-screen gameplay buttons**. The HUD contains status, crosshair,
context prompt and notices only. Press **Esc → Settings → View keyboard & mouse
controls** for bindings, generated from the actual InputMap. Bindings are
view-only, not rebindable yet. Menus support clicking and Tab/Enter navigation.
Esc from Controls returns to Settings; Esc from Settings returns to pause.
Resume captures the cursor again. Mouse movement/clicks in menus do not attack.

Settings also offers mouse sensitivity (0.5–5), invert vertical look, and FOV
(60–100 degrees). Changes apply immediately and are saved independently at
`user://ash_echo_pc_settings_v1.cfg`; New World does not reset these preferences.
Your aim follows the mouse, not movement: A/D strafe without turning your view.
W is forward, not jump. Sword hits use your horizontal viewing direction.

## A complete short route

- **Orin**, north-west under the academy arcade: Use, then study (+2 Faith).
- **Blade rack**, next to Orin: Use to equip the visible sword. Attacking before
  this explains the missing equipment instead of silently doing nothing.
- **Mira / food cache**, west: share (+3) or steal (-4), or leave it alone.
- **Tavi**, east: advice on the three-charge Echo power.
- **Beacon**, north: requires research and a blade. Lighting it grants +5 and
  starts three escalating wardens. Fight or run; you do not have to win.
- **Shrine**, north-east: end the current life, or restore health outside a hunt.
- **Judgment** itemises recorded deeds and previous debt. Spend immediately on
  next-life Echo (2) and one body: Beggar (0), Artisan (3), Noble (7).
- Enter the next life. Talk to an NPC. They remember the former person's deeds
  **without recognising your soul**. This completes the prototype loop.

The academy and beacon are optional: an empty life scores -2; stealing and dying
is a valid negative/debt route. No moral alignment locks body choices—only
available Faith does. Unspent positive Faith expires after body selection; debt
carries. Artisan starts armed; Noble has 4 HP instead of 3. A purchased Echo
power is active in the next life, not a permanent unlock.

## Combat / world behaviour

- Sword: 1 damage, 0.4-second cooldown, 2.8-metre range, forward-facing cone.
- Echo: 2 damage within 5 metres, stagger, 3 charges per life, 6-second cooldown.
  The first life has a trial Echo; later lives must buy it at judgment.
- Wardens: 2 / 3 / 4 HP, approach directly, attack nearby on a cooldown.
  Simple pursuit is **not** navigation-mesh pathfinding; they can pass through
  scenery. Player, ground, walls and solid props do use 3D collision.
- Guard victories score +1 each, capped at 3. The beacon is once per world;
  research is once per era; the food cache is once per world.
- Only lighting the beacon **and then dying** advances the era.
- World models are original procedural geometric placeholders. No imported
  character rigs, high-detail assets, voiceover or generative AI are used.

## Saving and old scenes

3D journal: `user://ash_echo_3d_v1.cfg`. The 2D save is separate and is not
migrated or overwritten. Interactions, purchases, combat damage/victories and
pause save through the existing replay-validated `LifeRun` model. A malformed
save is preserved until an explicit New World reset. A local storage error is
shown; do not assume progress was written if it reports a failure.

Reload starts at the courtyard entrance, not the exact saved position. A living
warden returns at full health; defeated wardens remain defeated. Pulse cooldown,
charges, choices and world memory persist. Menu → New world requires confirmation
and erases only the 3D save. Cancel returns to gameplay.

To run the preserved 2D game, open `scenes/LifeCourtyard.tscn` and use F6. Its
320×180 pixel UI is unchanged; the 3D scene selects 1280×720 at startup. Older
platformer and combat scenes are also still in `scenes/`.

## Validation and limits

`tests/test_refuge_3d.gd` uses real Godot 3D floor physics and injected mouse/key
events to exercise movement, jumping, interaction, equipment, combat, judgment,
Faith purchases, reincarnation, world memory and validated save replay. The
existing domain/2D tests remain enabled. `tests/capture_refuge_3d.gd` renders a
real gameplay frame under software OpenGL/Xvfb, rejects a flat world-area image,
and saves `refuge-3d.png` in CI artifacts for visual inspection.

The 3D suites run with Compatibility OpenGL under Xvfb: the 4.3 dummy
headless backend can emit null-mesh errors and is not the production renderer.
All engine error logs remain strict failures.

These checks do not prove physical PC/GPU/phone compatibility or that the game
is fun. This is a bounded playable 3D prototype, not the full emergent RPG:
no open world, multiplayer, 500 NPCs, player-created abilities, AI dialogue,
free-orbit camera, sophisticated enemy navigation or animation system yet.

If startup fails, report the **first red error, filename, Godot version**, and a
screenshot. The new 3D game does not depend on Dialogic. Keep a fresh addon-free
copy when investigating failures from an older full repository checkout.

## Blender script

The source ZIP includes `tools/blender/build_refuge_kit.py` and
`docs/BLENDER_PIPELINE.md`. Run the script in Blender 4.3+ to produce an editable
.blend and five original GLB props. It is a separate asset kit, **not** a live
Blender connection or automatic replacement of the current Godot blockout.
