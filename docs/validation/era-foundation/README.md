# Era / Judge foundation validation

Tested revision: `8a5c38c7691836edca7cb2c9fb69f357b38620ab`.
Successful Godot 4.3 and Blender CI:
<https://github.com/Abdulkadir447/Game/actions/runs/48154427688>.

## Results

- **73 new real-Godot domain checks**, 0 failures.
- **69 Python checks**, including five configuration/package checks.
- **46 GDScripts compiled**, 0 broken.
- Retained regression results: 113 village, 31 forest layout, 56 LifeRun,
  30 courtyard, 50 refuge, 16 desktop controls, 51 prototype loop, 37 combat;
  pixel effect lifecycle 0 failures. Separate Blender job succeeded.

The new checks cover role eligibility; configured-only prices; no Faith spending
while alive; unconfigured Judge remaining pending; frozen evidence while the world
continues; old/new body IDs; current-world-era rebirth; same-era rebirth if the world
has not advanced; rejected invented/stale/partial judgments; no double payment;
positive Faith expiry; debt offset/repayment; no extra moral-history purchase gates;
public-history privacy boundaries; multi-life replay; corrupt history rejection;
JSON save/load; active-history rollback refusal; and recording beyond the legacy
2,000-event cap.

All prices, criterion bands, definition IDs and new-era IDs inside the test are
**synthetic fixtures**, not approved game rules. Current unresolved production
configuration remains null. The approved-rubric/catalogue constructor is a trusted
application boundary, not a player/model API for submitting arbitrary prices.

## Scope and honest limits

This is an **opt-in domain foundation**, not an activated replacement of the village
life loop. No existing saves were migrated or deleted, and the coin contract,
models, first-person camera and old gameplay remain intact. Legacy scoring remains
legacy scoring; it is not presented as the new Judge's rubric.

No API calls, credentials, hosted model, inference performance, voice recognition,
trained LoRAs, trait-review UI, power library, NPC witness database, automatic event
hooks or new era simulation have been implemented or tested. Judge validation
checks structure, evidence IDs and fixed scoring bands; it does not prove a live
model's judgment quality, resistance to semantic manipulation or PG output.

The ledger uses a full JSON snapshot plus replay checks and atomic rename, not
production infinite storage or anti-cheat signatures. Hash links detect inconsistent
saved records but cannot prevent an offline attacker from rewriting/re-hashing a
whole history. Callers must record and save events. Segmentation, backups, crash
recovery, rule-version migration and provider outage/retry UX remain future work.

Gameplay screenshots were still captured as a regression; visuals did not change.
CI's static software-OpenGL forest sample was 691.39 ms/frame for 40 frames. It is
slow, not a target-PC GPU benchmark or evidence of a performance improvement.

The authoritative scope/decisions/open questions are in `../../SYSTEMS_RULEBOOK.md`.
