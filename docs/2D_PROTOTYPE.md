# Ash & Echo — complete bounded 2D systems prototype

**Godot 4.3 · GDScript · Compatibility · offline · PG · landscape touch controls**

The new default scene is `scenes/LifeCourtyard.tscn`. This is the authored,
deterministic option-A prototype, not the eventual open-world/AI game or a
15–30-minute polished commercial demo. It is a small side-view courtyard with a
playable life → consequence → death → judgment → spending → reincarnation loop.
No 3D migration or engine version change has been made. Godot 4.7.2 compatibility
is not claimed merely because that version is installed on the user's PC.

## Import on a phone or PC

Extract **KanoDash-Prototype.zip** to a new folder. In Godot **4.3**, Import
Existing Project and select its `KanoDash-Prototype/project.godot`, then Run
Project. This ZIP contains source, not an APK. It intentionally excludes editor
addons, generated import caches, keys and training/model dependencies. Allow the
first resource import to finish before running. For a Git checkout, use branch
`arena/af0fa675-game`. Never overwrite a locally modified project blindly.

The older `scenes/CombatRoom.tscn` and `scenes/Main.tscn` remain separate
experiments. The courtyard uses its own save slot; it does not migrate or erase
their checkpoints. If the editor reports old UID-only autoload errors, see
`docs/WINDOWS_EDITOR_RECOVERY.md`.

## Playthrough: positive route (about 5–10 minutes)

1. Read the opening card and tap **Begin this life**. All menus scroll; swipe or
   use a mouse wheel to reach choices below the story text.
2. Approach **Orin** at the academy. Tap **Use** / E and **Study beacon craft**.
   You can instead decline and walk out. Research earns +2 once per era.
3. Meet **Mira**, then examine the **cache** beside her. Share the food (+3),
   take it (-4), or leave it. The cache is shared by the whole world, so a new
   body does not refill it. Speak to Mira again for a same-life memory callback.
4. Take the **Rust Blade** from the rack. Meet **Tavi**, who explains Echo Pulse.
5. Walk east to the **beacon**, examine it and choose to light it (+5). This
   requires the blade and academy research. It permanently establishes a refuge.
   **The era has not advanced yet: the achievement must be followed by death.**
6. Three successive **wardens** hunt you, with 2, 3 and 4 HP. Their red telegraph
   lasts 0.65 s before striking; move/jump away or use Pulse to stagger them.
   Sword hits deal 1 damage with a 0.35 s cooldown. Each defeated warden grants
   +1 Faith, capped at three. Fighting them is optional: reaching the shrine and
   accepting death after the achievement also advances the era.
7. Fall to a warden, or reach the **shrine** at the far right and willingly end
   the life. The itemized **Judgment** shows all deeds, previous debt and available
   points. There is no AI grading or hidden personality modifier.
8. Optionally buy **Echo Pulse** for 2, then commit to an affordable body. Scroll
   to see all body choices. Positive leftovers expire immediately upon selection.
9. Enter the new life. Body, health and starting equipment change; the old body
   is gone. The **Refuge Era** opens only if the former life lit the beacon.
10. Talk to Mira, Tavi or Orin again. They remember the former person's deeds,
    but see **you as a stranger**, not as the same soul. Choose **See prototype
    result** to reach the completion panel. Continue exploring or start another
    life afterward. Menu → New World requires an explicit erase confirmation.

## Negative route

For a quick negative case, take the food (-4), then return willingly at the
shrine without other deeds. Judgment offers no unaffordable bodies. Select the
free Beggar: **debt -4 carries forward**, the era stays Primordial, and Mira
remembers the robbery without identifying you. Even a life with no meaningful
deed scores -2, preventing idle death from creating free points. Repeated
empty lives increase debt rather than banking a reward. Talking alone is not a
scoring deed.

## Written prototype rulebook (tuning defaults, not final lore)

| Recorded deed | Faith | Repeat boundary |
|---|---:|---|
| Share the food | +3 | One cache choice per world |
| Steal the food | -4 | Same cache; mutually exclusive with sharing |
| Preserve academy research | +2 | Once per era across all bodies |
| Light the refuge beacon | +5 | Once per world |
| Defeat a warden | +1 | Three per life; no reward before hunt |
| No meaningful deeds | -2 | On death if no scoring deed occurred |

`available = max(0, life_score + incoming_debt - purchases)`.
Debt carried is `min(0, life_score + incoming_debt)`. Thus positive deeds repay
old debt first. On committing to a body, its cost is consumed and **every
unspent positive point expires**; only debt survives. No positive savings bank.
The spending screen has no timer, but the world is paused and cannot be resumed
until a body is chosen (or the world is explicitly erased).

| Reincarnation | Cost | Applied background |
|---|---:|---|
| Beggar | 0 | Three HP; no starting blade |
| Artisan's child | 3 | Three HP; starts with Rust Blade |
| Noble heir | 7 | Four HP; no starting blade |
| Echo Pulse (buy before body) | 2 | Power retained for the next life only |

First-life Echo Pulse is a **trial grant** so the cheat can be tested without a
previous life. It deals 2 damage and staggers a warden within 76 world pixels,
uses one of **three non-recharging charges per life**, and has a **six-second
cooldown**. Resting cannot refill it. Later bodies only get it when purchased at
judgment. This is one authored power, not the eventual randomized cheat database.
The label/body tiers and scores are explicit prototype tuning, not a claim that
the final reincarnation economy or personality review has been decided.

## Controls / usability

| Action | Phone | Keyboard |
|---|---|---|
| Move | Hold < / > | A/D or arrows |
| Jump | Jump | Space/W/up |
| Talk / examine / pick up | Use | E |
| Sword | Sword | J |
| Echo Pulse | Pulse | K |
| Pause / save / new world | Menu | Esc/P |
| Memory and full rules | Notes | Click Notes |

Six native TouchScreenButtons support simultaneous held movement plus another
action. Regular Buttons/ScrollContainers handle dialogue and spending. Menus,
judgment and focus loss freeze gameplay and release held actions. No physical
keyboard is needed. Dim action buttons indicate unavailable equipment/power or
no nearby target. Rest at the shrine heals to the body's maximum, but is
unavailable during a hunt. Portrait orientation is not the target.

## Architecture and persistence

- `LifeRun` owns accepted domain events, rulebook, body costs, consequences and
  state transitions. `LifeCourtyard` owns spatial proximity, combat and visuals.
  `LifeHUD` emits choices to the parent; it does not change domain scores.
- Three authored voices: Mira (quiet, kind), Tavi (mischievous, kind), Orin (cold,
  loyal). Dialogue is selected by explicit facts and past actions, not live models.
- The world's food state, research and beacon survive across lives. A previous-life
  summary provides the memory callback; it does not reveal a soul ID to NPCs.
  One major objective supports one era transition in this slice, not an endless
  era generator. Completion is available after either a positive or negative life.
- One save: `user://kano_lives_v1.cfg`. Accepted event strings are replayed into a
  candidate model; types, count, ordering, body affordability and cooldown bounds
  are validated before replacing the live model. Scores are recomputed, never
  loaded as authoritative totals. This is integrity checking, not an anti-cheat
  security boundary against a person editing their own local save.
- Saves write a same-directory temporary file and rename it. Failures are shown.
  On load, spatial position returns to the academy and a surviving warden returns
  at full health. Accepted deeds, remaining player health, equipment, power charges,
  cooldown, debt and defeated wardens persist. Partial damage to the active warden
  is not saved. This conservative checkpoint policy prevents reload healing or
  power replenishment. Time does not elapse while the game is closed.
- Invalid saves are not silently overwritten: the run starts unsaved and asks for
  an explicit New World confirmation before replacing them. Normal autosave is
  every four active seconds and at accepted choices, damage and menu/focus changes.
- The journal is capped at 2,000 events; this is a short prototype, not a scalable
  archival world database. Start a new world after extended testing.

## Art and skills

The existing controller, original hero/terrain/slime/audio and MIT pixelfx sheets
are reused. New original NPC silhouettes distinguish a hood, scarf and scholar's
hat, with an academy shelf, cache, weapon rack, beacon and shrine. New source art
is reproducible with `python3 tools/make_courtyard_art.py` (Pillow authoring only).
All game assets are included; no tools are needed merely to run them.

`patch-gg/pixelfx` is an effects library, not a character/environment pack. Its
pinned sprite exports in `assets/vfx/pixelfx/` provide sword slash, collection and
impact feedback, with upstream MIT LICENSE/NOTICE and provenance. They are NOT
covered by the original assets' CC0 dedication. No Patch gallery font is shipped.
`tools/import_pixelfx.py` rebuilds them from a clean external pinned checkout.

Applied canonical guidance: resources as shared immutable equipment data;
child signals/parent rule ownership; EL4CTEO action-map/touch input; native UI
Controls/Containers; animation via SpriteFrames; headless runners with watchdogs
and log scanning. Skills target 4.7; only 4.3 APIs are used here. No shaders,
VirtualJoystick, typed dictionaries, .uid sidecars or new core plugins. Pending
save/dialogue discipline skills remain non-blocking; this is a custom bounded
implementation of the requested loop, not an installed AI narrative framework.

## Acceptance and verification

`tests/test_life_run.gd` tests rulebook totals, positive/negative paths, immediate
spending, overspend rejection, debt, research/cache/beacon anti-farming, body
backgrounds, era/death ordering, memory, finite power, save round-trips and invalid
save rejection without live mutation. `tests/test_life_courtyard.gd` exercises
actual scene wiring, native Use touch, combat power, judgment UI, spending,
reincarnation, world-memory dialogue, completion, save reload and reset.

Run after importing, using Godot 4.3 and **--headless**:

```bash
godot --headless --path . --script res://tests/test_life_run.gd
godot --headless --path . --script res://tests/test_life_courtyard.gd
```

`.github/workflows/prototype.yml` installs exact Godot 4.3 on a GitHub runner,
builds an addon-free gameplay package, imports it and runs compile/integration
checks. This is distinct from the full checkout's optional editor-addon
compatibility. CI uploads the phone ZIP and logs. The sandbox cannot download the
engine release binary itself. Read CI results before claiming engine verification.
A headless pass does not verify phone comfort, rendering, sound mix, fun, or a
stranger's ability to explain the loop. Those still require human playtesting.

## Explicitly outside this deliverable

3D/first-person conversion, live Qwen/OpenRouter, LoRA training, a model Judge,
voice cloning, 500 NPCs, an open world, procedural history, NPC-generated era
advancement, character-definition review, arbitrary user-created skills, a full
cheat database, multiplayer and monetization. No API key is requested or stored.
A future optional dialogue service must not gain score/world mutation authority.

## Desktop controls follow-up

PC mouse clicks are explicitly converted to touch for the six gameplay buttons.
The Begin/Return/Cancel action remains visible outside the scrolling story.
Unarmed attacks and unavailable Use/Pulse actions now explain the prerequisite.
`test_desktop_controls.gd` adds actual mouse/key dispatch and camera-projection
checks at 1280×720 (the earlier tests forced 320×180). A blue-only display without
any HUD still needs the local screenshot/first error; projection checks alone
cannot establish the cause of that report. Run the project with F5, not the bare
Player scene, and retain the 4.3 target until a version migration is approved.
