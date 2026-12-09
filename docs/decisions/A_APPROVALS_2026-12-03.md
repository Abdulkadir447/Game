# A-section decisions accepted from the user's latest instructions

Date: 2026-12-03. This records **design authorisation**, not completed implementation.
It supersedes conflicting older role/luck/debt/default-review proposals. Draft values
are kept separately in `../proposals/A_FAITH_PURCHASE_POWER_DRAFT_V1.md`.

## Review / definition

- Checklist approved with purchased-band background constraint, an in-definition
  role-reconciliation clause when mismatched, and exact-text/rulebook-hash approval.
- Any edit voids approval and reopens review. Three rejection rounds, then a recorded
  reviewer default. Definition length must have a hard cap; the cap/default wording
  themselves were not supplied, so the proposal labels them for approval.
- **Only the definition scores. Role never scores.** Role is title/world reaction.
- Definition silent on role behaviour: no role penalty. Explicit definition claim:
  evaluate that claim. Declared mismatches are legal; do not correct kind villains.

## Faith and purchases

- Draft numerical tables; do not auto-approve numbers.
- Fidelity × stakes, with capped separate world-impact bonus ≤fidelity component.
- Losses for definition breach, unclaused contradiction, unavailable-body-knowledge
  meta-gaming, power cost violations and long passive stretches without defining decisions.
- No defining act →0; repeated breach →debt. Outstanding debt limits rebirth to poverty
  and blocks cheat purchase. This is a newly authorised restriction, not a past-role ban.
- Positive remainder expires at spend. Ordinary coins remain separate from Faith.
- Per-act Judge score must cite a log line; discard/retry uncited scores. Temperature 0.
- Band price plus per-trait premium, increasing from the fourth trait onward.
- Tier-2 upgrade needs payment + use threshold. Tier-3 needs payment + research/creation.
- Every acquired power has one persistent checkable limitation. No tier-1 power can
  resolve a scene alone. All three roles may purchase under the same points/debt rules.
- Knowledge (facts/languages/recipes/maps/theory/tactics) free; embodiment paid.
  Muscle memory, physique, cultivation, titles, contacts, wealth and artifacts need
  paid carry-forward. At most two carry slots per rebirth, price rising by tier.

## Extra luck

- 100% receive one draw: 60% weak T1 /30% strong T1 /9% T2 /1% T3.
- Odds visible before roll; strength exactly as rolled. Weak T1 barely functional,
  once per scene with visible cost.
- Only built/tested, tier/setting-tagged powers; demo pool ≥40. No era/player duplicates.
- Engine-seeded weighted draw, committed seed/pool version logged, no reroll.
  Judge receives result, never produces it.
- Finite-pool exhaustion, duplicate identity granularity and debt/free-grant interaction
  need explicit implementation proposals; do not silently change the approved odds.

## Human assets

- Authorised to fetch/verify Blender Studio human structural bases, MakeHuman/MPFB
  variation resources and synthetic generated skin/face textures; log exact licences.
- No blanket asset/export/tool-code licence assumption. Restricted SMPL-X, Mixamo
  characters or scan samples are not automatically accepted; verify each exact package.
- Quad-dominant source topology, scale, A-pose, non-overlapping UVs, textures ≤2K,
  crowd bodies <40k tris, hero bodies <90k, ≥4 facial blend shapes;
  `chr_[band]_[id]_[variant]` naming.
- Ship licence register: source, licence, commercial status, attribution and date pulled.
  Temporary models may remain while that register is cleaned.

## Minimum / recommended / target hardware

| | Minimum | Recommended | Target |
|---|---|---|---|
| CPU | Ryzen5 5600 /i5-12400 | Ryzen7 7800X3D | 9800X3D class |
| RAM |32GB|64GB|64GB|
| GPU |RTX3060 12GB|RTX4070 Ti Super16GB|4090/5090|
| NVMe |60GB|100GB|100GB|
| Graphics |1080p30 medium-low, FSR/DLSS quality target|1440p60 high|1440p90+ or4K60|
| Total active NPC cap |4|12|24|
| Proposed local model budget |7B Q4_K_M|14B Q4|27B Q5|

Hosted Judge at every tier. No CPU-only inference below recommended. Minimum VRAM
budget includes roughly4.5GB weights and1GB adapters, but real profiling must also
include KV cache, runtime/workspace, scene and textures. Store500 profiles on disk;
never load the whole profile roster into RAM. Minimum1080p30 at cap4 is a slice floor,
not ship target. These are targets/instructions, not measured performance results.

## Judge selection and service

- Test two candidates, each free, exact model ID, ≥32k context, reliable structured
  JSON, temperature0 and fixed seed; p95<8s, JSON success>99% across200 test calls.
- Require no training-on-inputs or verified enabled opt-out. A provider listing
  structured output/seed does not by itself certify actual support or reproducibility.
- Accepted primary needs three qualifying pinned model fallbacks. No paid/random fallback.
- Unavailable →pending, three backoff retries, then local provisional assessment.
  No default award; hosted confirmation remains authoritative.
- Server proxy only. Secret-store provider key, short-lived session token, per-session
  rate limit, request hashes not evidence/prompt bodies in operational logs. No keys in chat.
- Payload: definition/rulebook versions, action-log slice, outcome. Return scores by
  approved axes with citations. Role is not an axis.

None of these decisions blocks unrelated work. Numerical proposals and honest screening
reports are the immediate deliverable, not a claim that A1–A12 are now complete.
