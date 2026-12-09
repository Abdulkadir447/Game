# The First Hunt — demo scope and research

## What makes this a demo?

Valve describes demos as a small playable portion that demonstrates core mechanics
and leaves players wanting more. Its guidance emphasizes quality, a length balanced
against revealing everything, and describing only the features actually present:
[Steamworks: Demos](https://partner.steamgames.com/doc/store/application/demos).
There is no universal duration requirement in that guidance. This project is not
published on Steam and has no Steam SDK/account dependency.

Applied design decisions (our choices, not claims from the source):

1. **Short introduction and immediate agency.** Start equipped in a safe village;
   no need to solve the older prototype's beacon prerequisite chain to fight.
2. **A complete loop.** Talk → accept contract → practice → venture into forest →
   clear two slimes and two goblins → return → claim reward → explicit ending.
3. **Contrast.** A warm, inhabited village versus a cooler, quieter forest. A timber
   gate and readable trail communicate safety and risk without loading screens.
4. **Learn through action.** Straw dummy, slow slime tells, then goblin club attacks.
   Wind-up/contact/recovery matter; damage does not happen on mouse-down.
5. **A reason to return.** Healing, conversations, a named ranger and a reward at
   the start location. Children and elders make the place more than a quest kiosk.
6. **A bounded promise.** The old pass is visibly closed. Future regions, crafting,
   full schedules, crowds, advanced AI and a larger story are not playable here.
7. **Replay and continuity.** A separate validated checkpoint, explicit replay
   confirmation, finite Echo, optional judgment/rebirth with existing Faith rules.

Target: a compact first session, roughly **5–10 minutes as a design estimate**,
not a measured playtest result or content guarantee. Wanderers can take longer.

## Art direction

- **World:** Linden Vale market square and Bramblewood's beginner trail.
- **Time:** mild late afternoon; warm directional sunlight, pale sky, light distance fog.
- **Camera:** eye-height first-person, no forced head bob/camera shake.
- **Style:** original stylized low-poly architecture and articulated puppet characters.
  Simple, intentionally non-photorealistic art; not purchased or generated AAA humans.
- **Village landmarks:** six timber/plaster cottages with pitched roofs and windows,
  well, striped market awning, produce, benches, garden rows, fences, gate and board.
- **Life:** nine named residents: two children playing a route, two gray-haired elders,
  ranger, shopkeeper, woodworker, farmer and another walking villager. Adults vary in
  clothing. Dialogue is authored; no LLM, runtime API, voice generation or hidden cost.
- **Forest:** deterministic planted trees, rocks, grass multimesh, four authored
  clearings, visible end boundary. Fixed seed ensures reproducibility, not an infinite world.

No external photographs or game screenshots were bundled; all environment and
character geometry is authored in `demo_world.gd` / `demo_actor.gd`. No claim of
reference-photo collection, mocap, skinned character animation, navmesh or a live
Blender connection. Existing optional bpy prop pipeline remains separate.

## Animation and combat acceptance criteria

- AnimationPlayer clips animate shoulder, elbow/wrist, hips, legs, knees and head.
- Visible first-person arm plus attached hand/sword traverse an authored arc;
  two slash clips include anticipation, contact and recovery (0.68-second cycle).
- Sword contact at 0.27 seconds; aim, reach, height and wall occlusion checked then.
  One nearest hostile can take one hit per sword swing. No damage to civilians.
- Slimes squash/stretch and hop. Goblins walk with articulated legs/arms, raise a
  club before contact, react to hits and fold down on defeat. Enemies are not rigid
  sliding boxes. Defeat animation plays before the model disappears.
- Enemy wind-up contact at 0.5 seconds, followed by recovery. Distance and safe-zone
  checks at contact let a player step back. Damaged enemies are interrupted.
- Leash prevents pursuing the player into the village. No civilian combat system.
- Health, hit flash, crosshair, sound and contract count communicate results.
- Echo costs one of the existing finite charges and has a six-second cooldown;
  it does not require a network service or change Faith/body prices.

## Rewards, persistence and life rules

A completed contract grants **12 demo coins and a Trailkeeper completion badge**
(displayed in the ending). No shop/inventory economy is claimed. Coins are not Faith.
Only the pre-existing Faith actions (such as Orin's study) affect judgment score.
Forest death records its own reason; existing debt/expiry/body affordability remain.
NPCs remember deeds, never identify a reincarnated soul. The old 2D and refuge
scenes/saves remain separate and can still be run directly.

The checkpoint stores only validated event journals, not trusted reward counters.
Position and partial enemy damage do not persist: return to the village on load;
uncleared enemies restart healthy. Completed encounters and paid-out rewards persist.
This is a small, deterministic demo, not a full economy/simulation or finished RPG.
