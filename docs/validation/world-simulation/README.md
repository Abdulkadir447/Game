# Live world simulation — engine validation

Tested revision: **`fe89dd21c9208eda017e6e56a71e18b4f8039885`**.
Successful full workflow: https://github.com/Abdulkadir447/Game/actions/runs/48238337183

Exact **Godot 4.3 stable**, fresh clean-package import, headless domain tests,
Xvfb/software-OpenGL real 3D integration, retained gameplay regressions and Blender
validation all passed. This is engine CI, not a physical Windows-PC playtest.

## Results

| Suite | Passed | Failed |
|---|---:|---:|
| Python asset/data/package/design guards | 89 | 0 |
| **World simulation domain** | **77** | **0** |
| **World simulation real 3D integration** | **30** | **0** |
| Existing village integration | 139 | 0 |
| Section B era system | 76 | 0 |
| Era/Faith/Judge foundation | 73 | 0 |
| Product A domain | 64 | 0 |
| Forest layout | 31 | 0 |
| Legacy LifeRun | 56 | 0 |
| Courtyard | 30 | 0 |
| Combat room | 37 | 0 |
| Prototype loop | 51 | 0 |
| Refuge 3D | 50 | 0 |
| Desktop controls | 16 | 0 |
| GDScript compilation | 55 scripts | 0 broken |
| Pixel effect lifecycle | — | 0 failures |

## Actual rendered capture

![Live world chronicle in the real village renderer](chronicle.jpg)

This is an actual game-engine capture, **not AI-generated art or a mocked UI**.
The integration harness advanced thirteen world days through the real scene's
fixed-step method, after manually exercising its crystal experiment menus.
The image shows **14 findings / 3 communities / a prepared era transition**, still
in the first era while the player body lives. It is a controlled test state, not
footage of a human playing for thirteen days. Temporary stylised models remain.

The original rendered texture was **1280×720**. The committed review JPEG is
**768×432**, 39,675 bytes; SHA-256:
`d76d8d83e21e99811200cb221ec57bec3ea7c531e445d185030bc74d709c93a3`.
All 18 preview chunks, byte count and hash were verified before decoding; Pillow
fully loaded the JPEG. The engine also checks nonuniform rendered content in the
lower half (346 sampled colors), preventing a partial gray readback from passing.
The full-resolution PNG is included with the workflow's artifacts.

## Behavior exercised

- Adult NPC food/material work, consumption, tribute, experiments, funded adoption
  and community founding without player assistance; reproducibility/seed variation.
- Manual material/procedure selection through the actual workshop UI, stock costs,
  duplicate/invalid/remote-work rejection, action limits, cultivation yield and
  regeneration, ward/shelter effects and nonnegative bounded resource nodes.
- Real simulation evidence produces player/NPC achievements; no model speech or
  timer alone produces an era. No era jump or forced death in 100 autonomous days.
- The real scene's death UI consumes a prepared transition; immediate next death
  with no new achievement stays in the same era. New-body role choice is retained.
- Player-achievement pressure activation, pause clock, exact pressure target/clock
  persistence, safe zones and death reset; no automatic damage or Faith award.
- Resource-funded communities produce actual visual shelters in existing clearings.
- Exact command/JSON replay, future RNG continuation, identity-safe recent recall,
  old checkpoint/body compatibility and whole-load corruption refusal.
- Original tree layout remains **1,999 trees / 69 chunks / 136 mesh batches**.
  The original 24 selected supplied props plus two workstation crates are tested.

All new numeric criteria are explicitly **prototype sandbox tunings**, not approved
launch Faith prices, trait scoring, advancement criteria or difficulty balance.

## Known limits

Seven adult controllers are not 500 finished residents. Three sites and 45 possible
material-pair/procedure combinations are not fully emergent civilisation or arbitrary
invention. Work is strategic/day-step simulation; 3D workers use coarse steering,
not navmesh pathfinding or contact-validated harvesting. Community shelters are
visual markers, not completed interiors/population. The rival is an abstract power
and tribute actor, not a complete autonomous faction.

Legacy health/Faith/body UI remains; this is not final hosted Judge integration.
Era names correctly remain **pending the Judge**, not fabricated from the discarded
name list. Modern society, dimensions and unrestricted technology/magic are still
unfinished. Persistence is a small full-journal prototype, not production infinite
storage or authenticated anti-cheat.

Software-OpenGL forest timing was **723.89 ms/frame over 40 rendered frames**.
That is still a slow CI diagnostic, not a target-PC benchmark or an optimisation
claim. No performance conclusion is drawn from differences between CI runs.

Earlier development runs caught an outdated prop-count assertion and a preview
transport limit. Both were fixed. The full successful run above includes the new
source tests and complete integrity-checked capture, not just syntax validation.

[How to use the sandbox / architecture and saves](../../WORLD_SIMULATION.md).
Machine-readable result and delivered source-archive hash: [report.json](report.json).
