# Section B validation — death-gated era / tactical foundations

Tested revision: **`59180389055c994be2af3f1cfb4ba8efeea7b7e8`**.
Full successful workflow: https://github.com/Abdulkadir447/Game/actions/runs/48170742196

Both exact-Godot-4.3 and Blender jobs succeeded. The game was packaged without
editor addons, freshly imported and tested headlessly. Real 3D regressions/captures
ran under Xvfb with software OpenGL, not Godot's dummy headless renderer.

| Suite | Passed | Failed |
|---|---:|---:|
| Python asset/data/package/design guards | 80 | 0 |
| **Section B era system** | **76** | **0** |
| Era/Faith/Judge foundation | 73 | 0 |
| Product A domain | 64 | 0 |
| Village 3D integration | 139 | 0 |
| Forest layout | 31 | 0 |
| LifeRun legacy | 56 | 0 |
| Courtyard | 30 | 0 |
| Combat room | 37 | 0 |
| Prototype loop | 51 | 0 |
| Refuge 3D | 50 | 0 |
| Desktop controls | 16 | 0 |
| GDScript compile checks | 52 scripts | 0 broken |
| Pixel effect lifecycle | — | 0 failures |

## New behavior covered

- A player/NPC's qualifying achievement **prepares**, never immediately advances,
  an era. The current player body's death is the whole-world gate.
- Death without achievement stays in the same era; new body may choose a fresh role.
- Conversation claims, missing/duplicate evidence, wrong humanity scope, wrong
  player body, stale-era evidence and unknown criteria cannot certify advancement.
- Research fixtures require both discovery and an improvement in humanity's standing.
- NPC-only achievements work, including preparation while Judge review is pending;
  no already-recorded death may be reused for a later achievement.
- Discovery/gate records, descriptor influence, compound death/transition replay,
  frozen Judge evidence, policy-pinned schema-2 JSON save/load, explicit schema-1
  refusal, and atomic corrupt-history rejection.
- Tactical lead/flank goals, approach completion, attack-gap/concurrency limits,
  finite escalation, empty encounters, safe zones, clock validation, snapshots/reset.
- Actual village adapter: current certified player achievement required; missing
  pressure policy rejected; pause freezes time; pressure ticks cause no direct
  damage; academy is safe; death clears active pressure. Legacy combat, protected
  civilians, checkpoint compatibility and fresh-role UI still pass.

All advancement/pressure fixtures are **TEST ONLY**, not approved launch values.

## What these results do NOT establish

- **Not 17/17 complete.** The village still uses legacy LifeRun, not EraLedger's
  death-gated advancement. Its beacon-era behavior is not the new B9 rule.
- No playable primordial slave society, modern civilisation, autonomous NPC hero,
  working invention/research/adoption simulation or truly emergent civilisation.
- A fact-derived ID/descriptor is not a generated era. Gate flags are not portals.
- The tactical adapter is opt-in and unconfigured by default. Active-pressure
  checkpoint integration and playtested production tuning remain unfinished.
- No guaranteed difficulty/fairness claim, live ML training, model calls, 500
  completed residents, realistic human replacements or hosted Judge integration.
- Foundation schema-1 snapshots need an explicit future migration; no destructive
  or silent migration was performed. Legacy village checkpoints remain unchanged.

The render retained **1,999 trees / 69 spatial chunks / 136 mesh batches**.
**896.60 ms/frame over 40 software-OpenGL frames** is a slow CI diagnostic, not a
player-PC benchmark or evidence of production performance. There is no new era
screenshot because no new playable era is claimed. Prior A captures remain in
`../product-a/`; the current run produced real captures in its workflow artifacts.

See [Section B decisions/status and unapproved 12-label proposal](../../ERA_SYSTEM.md).
Machine-readable result summary: [report.json](report.json).
