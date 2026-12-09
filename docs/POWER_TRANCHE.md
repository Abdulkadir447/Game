# Eight-power native playtest tranche

This tranche lowers only the playtest admission minimum to **eight built
implementations: six T1 and two T2**. Forty remains the binding launch pool minimum; it does not block admission of this eight-power tranche to playtest. Other proposal rows are not eligible. Engine validation
for this revision is tracked separately from the earlier runtime-A evidence.

| Power | Tier/bucket | Focus | Cooldown | Max uses in First Hunt | Effect duration |
|---|---|---:|---:|---:|---:|
| Trail dot | T1 weak |1|10s|1|12s|
| Sample glint | T1 weak |1|10s|1|5s|
| Hollow tap | T1 weak |1|10s|1|2s|
| Chalk edge | T1 strong |2|15s|2|10s|
| Wick spark | T1 strong |2|15s|2|15s|
| Cool palm | T1 strong |2|15s|2|5s feedback; cooling persists |
| Route link | T2 |4|25s|2|30s|
| Compare lens | T2 |4|25s|2|8s|

**Conservative initial-playtest tuning**, not additional Faith prices: 12 focus
per body, no regeneration. First Hunt is one scene: menus, save/load, walking away
and returning cannot reset its use cap. A new body starts a fresh allowance.
Cooldown clocks/effect duration advance only in unpaused gameplay. Temporary
visuals do not resume on load; spent focus, cooldown and use caps do.

## First-person use

The prepared apparatus is beside the existing village workshop, at (-10, 0.8, 12).
Settings lists **R** activate, **G** cycle awarded powers, **V** hold/replace the
prepared samples nearby or record a visited location elsewhere (last four).
No gameplay buttons and no free ownership menu are added. Production ownership
comes only from the actual saved extra draw; tests grant explicit fixtures.

Aim at a reachable solid surface for trail dot/straightedge. The straightedge
uses one of two real chalk pieces. Aim at the thin hollow apparatus for hollow
tap: its response says hollow, never identifies contents. Wick spark requires the
prepared dry wick and consumes one of two fuel portions, producing a temporary
local light. Cool palm reduces the ordinary prepared object's temperature by
5°C toward ambient20°C, with no freezing or damage. V holds the two prepared
samples; glint magnifies the first visible patterned mesh, compare lens magnifies
both (not hidden material properties). Route link makes up to four manually
visited marks visible; it does not find unknown routes. None targets living
creatures, damages encounters, completes the hunt, awards Faith or unlocks research.

All candidate-specific facts are derived by the scene, not definition text.
Activation admission is in `PowerRuntime`; effect execution/resources are in
`PowerWorkbench`. Snapshot replay verifies ownership against V1Luck holdings and
recomputes activation costs/use limits. This is local corruption checking, not a
signed or anti-cheat save format.

## Draws and pending

Weights stay60/30/9/1. T2 implementations can only enter a T2 candidate list and
require an exact T2 grant at activation. T3 remains pending. Same-era duplicate
powers are forbidden; exhaustion does not renormalise, substitute or reroll.
A body's existing receipt is returned unchanged. **Pending belongs to the player,
not the body:** death/rebirth does not remove it. At most three rolled pending
grants are admitted per player; later bodies retain durable unrolled admission
requests. On pool rebuild, old pending resolves FIFO before owed requests and
new draws. One request/draw per extra body remains; no repeated free draws. See
[creation block](CREATION_BLOCK.md) for replay and migration details. Retirement does not
reduce the published-built count or strip existing holdings.

## Save refusal

Every existing save is byte-copied to a unique preflight `.bak` **before parsing**.
Validation reads the copy; failed candidates are not adopted. On refusal the backup
is retained and the UI shows version/feature stamp, reason and backup path. Direct
checkpoint writes are also blocked until explicit replay. Valid preflight copies
are removed only after validation. Feature stamp3 additionally requires the player creation record; stamp2 requires
luck, practice and power journals; optional world clock/simulation/pressure/population may be absent.
Feature stamp1 continues to require luck/practice; incompatible rulebook-hash
journals are refused with a backup rather than silently rerolled/migrated.

## Tests

`test_power_tranche.gd`: eight exact implementations, all costs/limitations,
cooldowns/use caps, save replay, forged refill denial, T2-not-T1 grants and 300
seeded production-pool draws, dry-body admission.
`test_power_tranche_scene.gd`: actual apparatus raycasts/effects, consumed chalk/
fuel, light nodes, sample magnification, temperature change, no encounter/economy
completion, finite effect expiry, save refusal and byte-identical backup.
`test_v1_runtime_scene.gd`: real role/checkpoint/rebirth paths, refusal stamp/reason,
required metadata denial and optional-field loading.
