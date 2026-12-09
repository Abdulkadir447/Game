# Edenvale — The First Hunt (playable 3D demo)

> **Character authoring update:** all 1,000 supplied trait entries are installed.
> Choose a role, then use Pause → This body / character & traits to write a draft.
> Pause → Character directory browses 500 persistent profiles (nine original,
> 491 generated drafts), not 500 unique models or trained NPC AIs.
> [Creator guide and limits](CHARACTERS_A2.md) ·
> [Review checklist awaiting approval](CHARACTER_REVIEW_DRAFT.md).
> The hosted semantic review is not connected; saving is not approval.

> **New live world sandbox:** adult NPCs now gather resources, experiment, adopt
> improvements and fund communities while you explore. Use **E** at the Workshop
> or Fieldwork stations, and read the Board/Pause chronicle. The displayed world
> era changes only after a qualifying simulated achievement **and your body's
> death**. [World simulation guide and limits](WORLD_SIMULATION.md).
> This remains a local prototype; the required future hosted Judge is not connected.

> **Updated start:** fresh bodies begin at Linden Academy with optional role/
> attendance choices. Old saves retain village entry. Hunt completion is now a
> contract receipt, not a final ending. See [Section A status](PRODUCT_A.md) for
> exact implemented/unfinished scope and required hosted-Judge clarification.


The earlier 3D prototype has grown into **Linden Vale village + Bramblewood**.
Default scene: `scenes/VillageDemo.tscn`, Godot **4.3 Compatibility**, first-person
PC, offline. The old `scenes/Refuge3D.tscn` is preserved; its original walkthrough
is in [Refuge prototype](REFUGE_PROTOTYPE.md).

## Open and play

1. Extract the supplied **Edenvale source ZIP** into a fresh folder. Do not mix with
   an older source folder containing editor addons.
2. Import its `project.godot` using **Godot 4.3**, wait for asset import, then **F5**.
3. Choose a role or explore first, then leave the optional academy. Walk north into Linden Vale.
4. Talk to **Ranger Imani** near the timber gate with **E** and accept the contract.
5. Optionally try the straw dummy west of the gate. Walk into Bramblewood.
6. Clear **two slimes**, then **two orcs**, along the main trail. Watch enemy
   wind-up and step back; strike while they recover. Don't just hold the button.
7. Return to Imani and claim **12 coins + Trailkeeper**. The contract receipt
   records completion; you can continue exploring or replay from pause.

**This ZIP is Godot source, not a standalone EXE, APK or web build.** No Node,
Blender, agent toolkit, API key or network service is needed to play in Godot.
A Windows executable/physical PC playtest is not implied by Linux engine CI.

Offline **manual settlement additionally requires Python3.11+**: `python3` on
PATH, or `EDENVALE_JUDGE_PYTHON` set to the Python executable before launching
Godot. No extra pip packages or model weights are needed for manual scoring.
Passivity penalties are explicitly out of scope until the eligible-opportunity
penalty clock is wired. For the next unscripted human session, use the
[playtest handoff](validation/player-readiness/HUMAN_PLAYTEST.md); no human result
has been claimed by the scripted engine tests.

## Controls

| Action | Binding |
|---|---|
| Move / strafe | WASD / arrows |
| Look | Mouse |
| Jump | Space |
| Sword | Left mouse / J |
| Echo Pulse | Right mouse / K |
| Talk / use | E near a villager, contract board or shrine |
| Pause / release mouse | Esc / P |

No gameplay touch buttons. Esc → Settings → View keyboard & mouse controls shows
actual view-only bindings. Sensitivity, FOV and invert-Y apply immediately and
save independently. Losing focus pauses. There is no forced camera bob/shake.

## Things to try

- Watch **Nia and Ben** race safely in the square; talk to them without combat.
- Meet **Orin and Edda**, the elders, plus Mira, Tavi, Sefu and Lale.
- Talk to **Mira** for a free meal when hurt. Meals restore health, not Echo charges.
- Study with **Orin** for the existing once-per-era +2 Faith.
- Watch the orc's club rise; move out of its reach before contact.
- Use finite Echo to interrupt several monsters. Damage cannot pass through walls.
- Visit the optional village **shrine** for judgment and rebirth. Deeds persist;
  NPCs do not recognize the new body as the same soul. Coins are not Faith.
- Visit the sealed old pass. Beyond it is outside this demo's playable scope.

## Save / replay

`user://ash_echo_first_hunt_v1.cfg` stores validated life and hunt journals.
Loading returns you to the village. Cleared encounters and reward persist;
position, enemy partial health and NPC route timing do not. Bad checkpoints are
preserved with a warning until you explicitly choose **Replay demo → confirm**.
The internal project name stays unchanged to preserve Godot's user-data folder;
the window displays the new demo title. Old refuge `ash_echo_3d_v1.cfg` and 2D saves
are not touched. Settings retain their
existing separate file. Godot's user-data folder is OS-specific.

## Honest limits

Supplied stylized low-poly skinned characters, not photorealistic or
motion-captured humans. The human base uses a new fitted rig; creatures retain
their supplied motions. See [replacement details](models/REPLACEMENT.md). Nine residents follow simple authored roles
and routes; the separate seven-adult worker sandbox runs resource/research decisions. The other generated profiles are not fully simulated economy agents. Four authored beginner encounters,
no respawning farm, no loot inventory/shop/crafting, house interiors, multiplayer,
voice acting or future region. Demo coins/badge are a completion reward only.
Sound is baked CC0 plinkfx audio; no generative service at runtime.

See [demo research and design](DEMO_DESIGN.md) for scope and animation timings.

## Dense forest layout

The forest now surrounds the settlement and has curved connected trails rather
than a straight open strip. Follow signposts for the herb loop, woodcutters' camp
and outer ridge. The beginner contract still uses the same four encounter glades.
Ten cottages and two camp huts are scenery; house interiors and a new camp quest
are not included. See [reference-inspired layout](FOREST_REFERENCE.md).

## Selected archive architecture / sword

The eight-ZIP `Added the folders` upload is now available. Cottages, well, market,
benches and the held sword use selected supplied models; barrels, crates and a cart
dress the edges. Combat timings and house interiors are unchanged (interiors remain
closed). See [archive replacements](models/ARCHIVE_REPLACEMENT.md). The clean source
ZIP carries only selected assets, not the entire archive library.
