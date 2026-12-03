# One-room combat / Director slice

**Target: Godot 4.3 exactly, GDScript, Compatibility, offline.**

The existing platformer is retained at `scenes/Main.tscn`. The default launch scene
is now `scenes/CombatRoom.tscn`: one static room, one slime guardian, basic attack,
dodge, HUD, and a deterministic authored aftermath. There is no new movement
controller, procedural dungeon, model integration, shader system or AI plugin.

## Play on Android without a keyboard

Import `project.godot` into the Godot **4.3 Android editor**, then Run Project.
The room starts immediately; on-screen controls are always visible during combat:

- `<` / `>`: hold to move; `Jump`: hold/release using the existing jump controller.
- `Hit`: attack in the facing direction, within 38 world pixels; 0.35-second cooldown.
- `Dodge`: 0.18-second horizontal burst with invulnerability, 0.75-second cooldown.
- Hold movement and tap another action with a second finger: these are native
  `TouchScreenButton` actions, not single-pointer menu buttons.
- The slime turns red for 0.65 seconds before striking; jump away or dodge.
- Both combatants have three HP. No contact or stomp damage in this room.
- `Pause` / `Resume` and `Retry` are tappable menu buttons. Losing app focus releases
  actions and pauses combat. Clearing/losing the room releases and hides action buttons.
- Desktop fallback: A/D or arrows, Space/W/up, J attack, K dodge, Esc/P pause, R retry.

The Android orientation setting requests landscape. Controls are inset eight base
pixels; physical comfort, cutout behavior, and touch responsiveness need testing on
an actual phone. This is an editor-run project, not a built APK.

## What reacts after the fight

`RoomDirector` moves from FIGHT to AFTERMATH (or FAILED on player death).
On victory it filters three authored `.tres` fragments by hard constraints, then
uses a private seeded `RandomNumberGenerator` for a weighted pick:

- `scarred`: eligible in any victory, weight 1.
- `untouched`: only when damage taken is zero, weight 3.
- `dancer`: only when at least one dodge was used, weight 2.

Identical seed, facts and ordered fragment list produce the same pick on the pinned
engine. The selected text appears, the room palette changes and the arch collider
opens. The single-room slice ends there: no next room is generated.

Only the AFTERMATH checkpoint is persisted, in `user://kano_room_checkpoint.cfg`.
It stores schema version, Director state, damage/dodge facts, seed and selected ID.
Relaunching restores the chosen aftermath without rerolling. Retry removes this
checkpoint and resets the encounter. Mid-fight state is intentionally not saved.
Bad/unknown checkpoint schemas or unknown/ineligible fragments are rejected before
changing live Director state. Save failure is displayed in the HUD.

The dialogue/save discipline skills remain pending and non-blocking. This is a
bounded custom implementation based on the user's Director contract and the loaded
Resource/GDScript/state-machine guidance, not a substitute for those missing skills.

## Skill and version decisions

See `skills/SKILLS_ACTIVE.md` v2 for the canonical sources. Core systems use no
plugins. Existing editor addons remain in the repo but are disabled, including
Dialogic and ProtonScatter. Beehave remains deferred.

The viewport is 320x180, with a 1280x720 override; `canvas_items`, `keep`, integer
scaling, nearest texture filtering and a 60 FPS cap. Godot 4.x texture filtering is
owned by CanvasItem/project settings, not a Godot 3 PNG-import filter checkbox.
Texture import defaults disable mipmap generation and use lossless compression.
The room has no moving camera; render transforms snap to pixels while physics
positions remain floating-point. The reused sprite art is displayed at half size.

The settings request x6 at 1920x1080 and x8 at 2560x1440. Offline tests verify the
configuration and arithmetic only. Engine-rendered scaling and scrolling/shimmer
have **not** been visually verified. The preserved platformer is not re-laid-out
for the smaller base viewport in this slice.

## Verification

```bash
# Requires Godot 4.3, Python and Pillow; no network during verification.
GODOT=/path/to/Godot ./tools/headless_test.sh
# Or, after importing the project:
godot --headless --path . --script res://tests/test_combat_room.gd
```

The room runner covers floor collision, multitouch action injection, releases,
attack range/cooldown, dodge invulnerability/cooldown, pause, telegraph/recovery,
damage, death, hard constraints, deterministic selection, save round-trip,
invalid-save rejection and aftermath gate opening. Its save path is isolated from
the real checkpoint. A watchdog exits nonzero on a stalled test.

Godot is not installed in the agent sandbox, so these engine checks are supplied
but **not executed here**. Python asset/configuration tests, GDScript grammar parsing
and the static project checker can run here; they do not prove engine compilation,
physical input behavior, performance or a correct visual/audio mix.
