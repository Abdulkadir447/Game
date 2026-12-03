# 2D first: reincarnation prototype direction

## Confirmed direction

Stay in **2D** until a coherent playable prototype exists; do not begin a 3D
conversion. The goal is not merely a better-looking guardian attack demo. The
zero-budget deterministic systems route (A) is selected. Optional OpenRouter
NPC dialogue is later work, not a requirement to play or a scoring authority.
No API integration or secret configuration is included in this change.
Godot remains pinned to 4.3 pending explicit approval of a version change.

## What a proper 2D prototype must eventually demonstrate

A compact, legible space with three authored NPCs and repeatable interaction;
a meaningful recorded action; a functional limited cheat power; death;
an itemized deterministic judgment (including a negative outcome); immediate
Faith Point spending; a changed body/background; and persistent consequences
that NPCs remember without identifying the new body as the same soul.
Menus, movement, touch input, save/load and retry must form one usable loop.
No 500-NPC scale, photorealism, 3D, multiplayer or mandatory model service.

These are **acceptance targets, not a list of shipped features**. The current
CombatRoom remains the existing equipment/combat experiment. The reincarnation
loop, three NPCs, scoring rulebook and spending UI have NOT been implemented.
Faith costs, judgment weights and positive-points/debt policy require an explicit
prototype rulebook rather than being presented as previously agreed numbers.

## First foundation change: pixelfx feedback

User reference resolved to https://github.com/patch-gg/pixelfx (not `pixlefx`).
This is a procedural **effects** library, not a full tileset, character or NPC
art pack. Three baked effects now integrate into CombatRoom:

- `melee/sword-slash`: replaces the rectangular debug swing, mirrored by facing.
- `pickups/collect-burst`: appears when the Rust Blade is actually collected.
- `impacts/blunt-hit`: appears on confirmed enemy hits and player damage, not misses.

The source revision is pinned in `assets/vfx/pixelfx/UPSTREAM.json`. Original
MIT license/notices are supplied; this directory is explicitly excluded from the
original-assets CC0 dedication. No Patch font is distributed. Source JS, browser
runtime, npm dependencies and third-party Godot ports are not installed.

Frames were rendered without stock actors, at seed 447 and 20 fps, then baked at
half resolution using nearest-neighbor for this room's pixel scale. Runtime
sprites use native pixel dimensions and integer pivots/positions. Slash and
impact playback is accelerated to fit the existing combat pacing. Effects have
no collision, damage authority, RNG or save-state effect. They can overlap,
freeze with room pause and free themselves when their non-looping clip ends.
No shaders, time-scale changes, camera shake or screen-wide flash added.
This first pass does not add a full wind-up/recovery character animation system.

## Rebuild and verification

Use a clean external checkout of the pinned upstream revision, Node >=18 and
Python/Pillow, then:

```bash
python3 tools/import_pixelfx.py /path/to/pixelfx
```

The importer checks revision and tracked modifications before running upstream's
renderer. It requires a reviewed external source checkout, does not download
anything or run npm, and never executes as part of the game. Baked PNG and
SpriteFrames are included, so the game needs none of these authoring tools.

`tests/test_pixelfx.py` checks hashes, transparency, atlas rectangles, frame counts
and one-shot metadata. `tests/test_pixel_effect.gd` supplies a headless lifecycle,
mirroring, pause and cleanup test. The existing package self-containment test
checks that resource paths and licenses are shipped in the phone source ZIP.

Static checks are not runtime proof. The exported slash contact preview was
inspected outside Godot, but placement, readability, phone performance and timing
in the actual scene have not been verified: no Godot binary is available here.
The prior Windows import errors also still require a clean local import; see
`docs/WINDOWS_EDITOR_RECOVERY.md`. No claim that this update resolves those errors.

## Next implementation milestone

Build the authored 2D social/death/reincarnation loop above, preserving reusable
controller/art code but not mistaking the current guardian objective for that
loop. Establish the deterministic rulebook and world-event/save schema first;
then connect dialogue, judgment, spending, new body and remembered consequences.
Do not spend the next milestone adding more combat particles instead of systems.
