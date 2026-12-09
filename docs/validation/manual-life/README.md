> Historical accepted funded run below. For post-acceptance debt repayment
> regressions, the explicit passivity exclusion,1,024-event manual capacity and
> final authorized transport probes, see [player-readiness](../player-readiness/README.md).
> The earlier256-event limit described below is not the current runtime limit.

# Offline manual settlement and funded real-scene loop

Verified runtime: `265eb3240193a0f80ed189d9bcb03f49ed2f7253`.
[Workflow 48404828571](https://github.com/Abdulkadir447/Game/actions/runs/48404828571)
passed: Godot 4.3 job148664095880 and Blender regression job148664095457.
Manual scene: **47 passed, 0 failed**. Existing internal-life pending/refusal scene:
**15 passed, 0 failed**. Local Python suite: **246 passed**.

## What the actual engine did

No starting balance or settlement packet was injected. The test stages the player
near authored stations, then invokes actual controls, gameplay operations, UI,
Python bridge, bank, quote/commit and rebirth/save paths. Staging teleports are not
scored as movement; movement evidence comes from input/physics. This is a scripted
integration run, not an unscripted human playtest or a semantic-quality result.

| Stage | Observed result |
|---|---|
| Creation | Common-band draft, two traits, native deterministic structural review. `rules-only`, not semantic approval. |
| Play | Real sword wind-up/contact, input-driven withdrawal, return contact completing optional lesson, Orin conversation, resource gathering and native power preparation. |
| Recorder gate | Positive life: no missing sources, no dropped events, **zero unreviewed scorable acts**. Recorded academy2, combat4, life3, opportunity5, power1, practice4, spatial2, world2. FirstHunt was bound but had no activity in this life. |
| Death/manual form | Shared frozen `edenvale-judge-v1` request. Each scorable act has its own fidelity, stakes and exact citation. Blank citation was rejected without bank mutation or a durable write. |
| Positive settlement | Explicit per-act authored plan yielded **10 provisional Faith** through the shared arithmetic/citation verifier. Scorer identity, timestamp and `kind=assistant-authored-reference` persisted. Source `manual`; language-model backend false. |
| Paid basket | Common band8 + second personality1 = **9 spent**. Remaining **1 expired**. Bank0. Duplicate settlement/commit made no second credit or write. |
| Banded rebirth | Life1→2, **common** purchased entitlement consumed, HUD updated. Band and audit survived cross-validated reload. Neutral prototype body stats remain; this does not establish complete band-specific meshes/stats. |
| Second life/debt | Contradictory definition and two cited sword swings at fidelity−2 each yielded **−4**, producing debt4 (not an entered lump penalty). Zero unreviewed acts. |
| Debt basket | Mixed paid/free basket refused atomically with `debt_blocks_purchase`; free draw remained eligible. Free poverty body+original draw then committed; debt4 retained, no repeated/third draw. |
| Final rebirth/reload | Life2→3, poverty-band birth, debt4, both manual settlements and baskets replayed successfully. Save error empty. |

[life-result.json](life-result.json) is the complete engine-produced report,
including frozen requests/responses, scorer metadata, per-act assessments, receipts,
coverage and every assertion. [internal-life-result.json](internal-life-result.json)
retains the existing missing-model pending/refusal test. Reports were decoded
losslessly from compressed CI check annotations. Raw reports also reside in CI
artifacts. [final-engine-results.json](final-engine-results.json) records the exact
engine summary. No earlier failed run is relabelled successful.

## Recorder and source boundaries

- Spatial, combat, world, opportunity, life/hunt, academy/practice and powers feed
  live journals with the definition version present **when each act occurs**.
  Boundary flushes happen before definitions change/death. Fractional context is
  fixed-decimal text before hashing, avoiding cross-runtime/save float drift;
  stakes, scores and prices remain integer domain fields.
- Scorable version0 stays0 and blocks settlement. Missing hooks, legacy capture
  gaps and capacity overflow also block, before model/manual scoring. The bound
  is256 events per body; excess is a loud settlement fault, not silent truncation.
  Old saves do not acquire later definitions for unrecorded historical acts.
- The gate verifies instrumentation/attribution for this bounded prototype, not
  omniscient evidence, semantic correctness or a production whole-world recorder.
  Opportunity/threat/passivity context is retained; no invented idle/travel tax.
  This run does not implement the full eligible-opportunity passivity clock.
- The death UI exposes three explicitly separate choices: legacy test economy,
  local provisional model adapter, and **manual provisional**. No automatic source
  fallback. Legacy coins never fund the v1 bank.
- The manual form has no total-award field. Every scorable act requires fidelity,
  stakes, definition clause and exact citation. The backend derives arithmetic,
  then uses the same frozen adapter/citation validator as the local model path.
  Missing/duplicate/invented acts, uncited acts, stale hashes, invalid multipliers,
  metadata errors and tampered replay fail closed. Identity and timezone-bearing
  timestamp are audit metadata, not authenticated identity/clock guarantees.
- The retained plan at `tests/fixtures/manual_reference_plan.json` is explicitly
  **assistant-authored**, not independent human ground truth. The actual settled
  reference remains in the full report for future comparison. A production human
  can select `human` in the form; no such independent scoring happened here.

## Failed runs retained

- `initial-engine-results.json`:48400633980, recorder widening exposed reload drift.
- `second-engine-results.json`:48402611613, initial funded integration failed.
- `third-engine-results.json`:48402866514, withdrawal/contact and manual packet
  acceptance failed; **no funded-loop claim** for that revision.
- Fixes: context decimal normalization before hash/save, corrected actual retreat
  input setup, fresh timestamp per form, journal binding after power-runtime sync,
  explicit stationary interaction/threat context. The green run above is the
  first verified complete funded manual loop.

Earlier exact saved-focus atomicity fixture and reserved-identifier parser
cascade evidence in the existing creation/character validation folders remain
unchanged.

## Remaining transport diagnostics (after funded loop)

Exact commands/output are in [transport](transport/):

1. `env | grep -i -E 'proxy|pip|index'`: **empty** (grep status1, no matches).
2. `pip config list -v`: only attempted configuration-file locations; no configured
   index, proxy or override. Pip's installed built-in default is exactly
   **`https://pypi.org/simple`**, obtained from `pip._internal.models.index.PyPI.simple_url`.
3. Additional `curl -vI https://pypi.org` against that default index host: direct
   TCP443 → TLS1.3, public GlobalSign certificate verified → HTTP/2 200, curl0.
   No explicit proxy variables or HTTP CONNECT appeared. This establishes the
   observable pip-host egress path, not the absence of transparent filtering.

No alternate index/proxy mechanism was revealed. Earlier HF/ModelScope TLS EOF
and Ollama bootstrap failure remain environmental acquisition blockers, not
model-quality failures or proof of a CA defect. **Environment limitation closed
for this block; no fourth weights source or further acquisition retry.** Raw
remote Date headers/engine clocks are retained verbatim, not used as session-date
authority. Diagnosis summary: [transport/diagnosis.json](transport/diagnosis.json).

Weights/inference/model calls0; hosted calls0; no50-call run, production-human
scoring, era naming or B1. Eight powers still admit playtest only; forty required
before launch. Permanent pre-work ancestor assertion is in `tools/pre_work.sh`,
`AGENTS.md` and CI; positive and missing-ancestor refusal regression tests pass.
