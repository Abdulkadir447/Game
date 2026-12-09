# Historical one-room combat prototype

> The default project scene is now `LifeCourtyard.tscn`. These instructions
> describe the preserved `CombatRoom.tscn` experiment, not the new default.
> See [the current 2D prototype](2D_PROTOTYPE.md).

**Godot 4.3 exactly · GDScript · 2D Compatibility · fully offline.**

The default scene is `scenes/CombatRoom.tscn`. It extends the existing player,
controller, tiles, slime and audio rather than replacing them. The old platformer
is still at `scenes/Main.tscn`; its old scoring/stomp rules do not apply here.

## Android: import and play

1. Extract **KanoDash-Prototype.zip** into a **new folder** on your phone. This is
   Godot source, **not an APK**. No addons or extra downloads are needed to play.
2. In the Godot **4.3 Android editor**, Import Existing Project, select the
   extracted `KanoDash-Prototype/project.godot`, and Import & Edit.
3. Run Project in landscape. Do not create a new empty project.
4. If an earlier checkpoint shows the cleared room or completion screen, tap
   **Retry / Play Again** to experience the new pickup from the beginning.

### Complete loop

- **Equip:** move right to the gold blade on its rack. The guardian waits until
  you collect it. When the prompt appears, tap **Use**. The blade disappears from
  the rack, appears in your hand, and the equipment line says **Rust Blade**.
  Attacking without a weapon cannot damage anything.
- **Inspect:** approach the stone inscription in the middle and tap **Use** to
  read a short combat hint. This is repeatable, optional and does not pause time.
- **Fight:** defeat the three-HP guardian. **Hit** attacks in your facing direction
  within 38 world pixels, once per 0.35 seconds. Your blade visibly tilts during
  the strike. The guardian flashes red for 0.65 seconds before striking, then
  recovers for 0.85 seconds. Jump away or **Dodge** the strike. There is no contact
  or stomp damage in this room. You have three HP.
- **Aftermath:** a deterministic authored reaction changes the text and palette;
  the arch opens. You can still **move, jump and inspect**. Combat is disabled.
- **Leave:** walk to the right-hand arch and tap **Use** when prompted. A
  **Room complete** screen reports damage and dodges. **Play Again** resets the
  checkpoint, health, equipment, pickup and encounter. Dying also offers replay.

### Controls

| Action | Phone | Keyboard fallback |
|---|---|---|
| Move | Hold `<` / `>` | A/D, arrows |
| Jump | Jump; hold/release for height | Space/W/up |
| Interact with nearest usable object | **Use** | E |
| Sword attack | Hit | J |
| Dodge | Dodge | K |
| Pause/resume | Top Pause/Resume button | Esc/P |
| Fresh run | Retry, or Play Again on result screen | R |

Six native `TouchScreenButton` actions allow simultaneous movement plus another
finger's action. Dim Use means nothing is in range; dim Hit/Dodge means combat is
inactive. Pause, focus loss and terminal screens release held actions. Losing app
focus pauses gameplay. Dodge is a 0.18-second horizontal invulnerable burst with a
0.75-second cooldown. Physical comfort, cutouts and responsiveness of this new
six-button layout still need Android testing.

## Data, interaction and Director

- `RoomWeapon` is a small shared, read-only-by-convention Resource. The authored
  `assets/weapons/rust_blade.tres` supplies its name, damage, reach, cooldown and
  original texture to both pickup and player. This is **one equipment slot**, not
  an inventory, loot generator, crafting system or weapon selection menu.
- `RoomInteractable` is a reusable proximity-checked explicit-use point. The room
  chooses the closest available point, and wires its typed signal to game rules.
  Weapon and exit are one-shot; the inscription is repeatable. Walking past a
  point or attacking it does not activate it.
- State flow: **PREPARE → FIGHT → AFTERMATH → COMPLETE**, or **FIGHT → FAILED**.
  Existing numeric FIGHT/AFTERMATH/FAILED save values remain stable.
- Victory hard-filters three authored fragments, then uses a private seeded RNG
  for a weighted pick: `scarred` weight 1; `untouched` weight 3 only at zero damage;
  `dancer` weight 2 only after a dodge. Equal facts, seed and ordered fragments
  choose the same result on the pinned engine. Leaving never rerolls it.
- No network/model calls, APIs, keys, extra engine dependencies or core plugins.
  Beehave and Dialogic remain deferred; one enemy uses the existing small FSM.

## Saves and replay

`user://kano_room_checkpoint.cfg` stores only cleared aftermath/completion, not
mid-fight position or combat. Schema **2** includes weapon ownership, Director
state, damage/dodge facts, seed and selected fragment ID. Relaunch restores the
chosen reaction and equipment without rerolling; a completed run restores its
result screen. Retry removes the checkpoint before reloading. A reset failure
leaves the current room intact and displays an error; a save failure is reported
but does not prevent finishing the current run.

Old schema **1** AFTERMATH saves from the attack slice migrate into an equipped,
walkable aftermath with the exit unlocked. Unknown/malformed schemas, missing
weapon ownership and unknown/ineligible fragments are rejected **before** live
state changes. Checkpoints assume this single authored weapon. Full inventory
and arbitrary world-state persistence are deliberately outside this prototype.

## Skills and 4.3 compatibility

Applied canonicals: `godot-resources` (authored equipment),
`godot-signals-groups` (child emits, parent owns rules), EL4CTEO `godot-input`
(action map), `godot-ui-control` (HUD/result UI), and
`godot-gdscript-headless-testing` (isolated saves, watchdog, exit code/log scans).
See `skills/SKILLS_ACTIVE.md` v2. These skills target 4.7; this implementation
uses 4.3 APIs, not typed dictionaries, `duplicate_deep`, `.uid` sidecars,
VirtualJoystick or newer Control transforms. Dialogue/save discipline skills
remain pending and non-blocking; this is the bounded custom Director contract.

Settings remain 320×180 / 1280×720 override, `canvas_items`, `keep`, integer
scaling, Compatibility, nearest filtering, no mipmaps and 60 FPS. The room's
camera is disabled and render transforms snap to pixels. Physics remains float.
Configuration tests check 1080p ×6 and 1440p ×8 arithmetic; actual scaling,
shimmer, phone layout and audio mix have **not** been visually verified here.
The old platformer has not been re-laid-out for the 320×180 base.

## Verification and rebuild

```bash
# Godot 4.3 + Python/Pillow installed locally; all engine checks are headless.
GODOT=/path/to/Godot ./tools/headless_test.sh
# Focused new test, after Godot import:
godot --headless --path . --script res://tests/test_prototype_loop.gd
# Build phone-import source ZIP with Python stdlib only:
python3 tools/package_android_project.py
# Rebuild just the new original sword sprite, no Pillow needed:
python3 tools/make_blade.py
```

The original room runner covers movement, multitouch, attack range/cooldown,
dodge, pause, FSM, damage/death, deterministic filtering and save round-trips.
The new loop runner additionally covers unarmed rejection, touch pickup,
proximity/one-shot use, inscription, locked exit, walkable aftermath, exit,
completion restore, replay reset and v1 migration. Both use isolated save paths
and watchdogs, and the harness scans every engine invocation for errors.

**Verification limits:** the user tested the earlier attack room in Godot Android.
The new pickup/interaction/completion loop has **not** yet been engine- or
device-tested: no Godot binary is available in this sandbox. Python tests,
GDScript grammar parsing and the static project checker are not engine compilation
or runtime proof. Import this update in Godot 4.3 and report any debugger error.

Sandbox checks for this update (2026-12-03): **15 Python tests passed**;
`gdtoolkit 4.3.4` grammar parsing passed for game/autoload/test GDScripts; shell
syntax passed. Static project checker: **zero game-file findings**, eight existing
ProtonScatter scene-connection errors in the disabled addon (excluded from the
phone ZIP). These results are static checks only; the headless Godot suite is
still unrun. Pillow and the parser are validation tools, not game dependencies.
