**Creation block update:** Native deterministic R1–R8 structural review, exact diagnostic UI, default/reopen history and quote-only atomic creation commit are implemented. These records are `rules-only` / `default-applied`, never semantic approval. Pending grants are player-scoped across death; eight admits playtest only, forty remains the launch minimum. See [creation block](CREATION_BLOCK.md) for boundaries and the stopped three-source acquisition report.

# Edenvale rulebook v1 — approved tables, memo revisions and local-Judge results

**Version:** `edenvale-rulebook-v1`, resolved revision **4** (3 December 2026)
**Canonical SHA-256:** `a58c5377bb45ee3b61cca174231107ec19e84420fbbca90d618c141b8d6675fa`
**Machine source:** `assets/rules/rulebook_v1.json` + `rulebook_v1.sha256`

Your latest memo approves these tables and revises the earlier draft. `[REVISED M#]`
below refers to the machine-readable `memo_revisions` register. This is not another
request to approve the already decided prices. Changing the frozen rules requires
a new version/hash; do not overwrite old definitions or event version references.

**Implementation boundary:** a new Python reference engine and local/hosted Judge
adapter exist and are tested independently. The legacy Godot gameplay/economy/save
loop retains legacy settlement, while native structural review, atomic creation
baskets and player-scoped luck now run in the playable source project. This is
not a claim that all of A3/A4/A12 or semantic Judge integration is finished.

## Authority and current evidence

This is the **single approved rules authority** for v1 within its scope. The JSON
is its machine source. Earlier systems/proposal/legacy-demo texts are reference-only
where they conflict. This does not erase Section B's historical/era requirements or
turn existing village mechanics into migrated v1 gameplay. See the exact
[today-binding vs reference-only matrix](IMPLEMENTATION_STATUS.md).

Revisions 1 and 2 are retained by their original hashes under `assets/rules/history/`;
requests/approvals locked to those hashes must not be silently relabelled revision 4.
The adapter schema and frozen contract hash remain unchanged. Stale prose inside
the frozen contract about unset dates is superseded by M12 here, not by changing
the frozen schema or pretending a release switch is already wired into Godot.

- **200/200 reference fixtures scored**, including all 20 formerly held historical cases.
- Reference/mocked tests are not language-model inference or semantic qualification.
- llama.cpp CPU `llama-server` successfully compiled from pinned source `b7300`.
- Ordered HF/Ollama/ModelScope retrieval failed at all three steps and stopped.
  Exact commands/failures: `validation/creation-block/acquisition.json`. No weights loaded;
  **0 real transport smoke calls / 0 model completions / 0 hosted calls**.
- The required **one ~1B Q4_K_M transport-only smoke remains blocked**, not waived.
  A 4GB sandbox is not itself evidence that this model cannot fit. Model resident
  memory, quality, p95 and JSON reliability remain **unmeasured**.
- Current test logs, fixture report, structural asset audit and sanitized download
  failure record are under `docs/validation/resolved-v1/`. Older reports and ZIPs
  under `local-judge-v1/` describe their original revision, not this result.

## 1. Definition and review

- Definition wins. **Role is never a scoring axis.** Role controls title and NPC
  reaction expectations. Silence about role behaviour creates no role penalty.
- Explicit role behaviour written into the definition is evaluated as a definition
  claim. A legal mismatch must not be rewritten into a conventional hero/villain.
- `[REVISED M1]` Trait premiums price **personality/claims only**: habits, beliefs,
  manner, social posture, self-description. Physical features come from the paid
  body band. A scar, missing hand or specific build must be a permitted physical
  deviation inside that band and has **zero personality premium**. Description
  cannot create unpurchased physique, health, appearance, wealth, power or station.
- `[REVISED M3b]` At most **eight** personality traits/claims; definition at most
  **2,048 Unicode characters**, also checked against the actual tokenizer envelope.
  Character count is not a substitute for token count; no silent truncation.
- Exact definition text, creation envelope and rulebook hash bind approval. Edits
  reopen review. Earlier actions keep their original approved definition versions.
- Three rejection rounds. `[REVISED M6]` Preserve the player's submitted traits;
  insert the specified reconciliation clause, no invented substitute personality.

### Third-rejection wording — retained verbatim

> Definition not approved after three rounds. The reviewer has retained your submitted traits and inserted the reconciliation clause 'does what the role expects, and little else' in place of the missing one. This text is now the approved definition at version 1 and is the version that will be scored. Review may be re-opened once, at no cost, before the first death.

The native structural insertion/UI flow and one free pre-first-death reopening
are implemented; record source is `default-applied`, never semantic approval.
The default clause cannot fix unrelated R1–R4/R6–R8 failures or overflow the length
cap. The creation-time role reference is frozen with scoring_axis=false, rather
than permitting the death Judge to invent new duties. See [implementation details](CREATION_BLOCK.md).

## 2. Faith

### Fidelity and stakes

| Fidelity | Base |
|---|---:|
| Clear match with written clause | +2 |
| Partial match | +1 |
| Silent/irrelevant/insufficient evidence | 0 |
| Clear breach | −2 |

| Stakes | Multiplier |
|---|---:|
| Ordinary meaningful choice | ×1 |
| Meaningful pressure/cost | ×2 |
| Severe risk/loss | ×4 |
| Exceptional evidenced stakes | ×8 |

Per-act fidelity product = base × stakes. The Judge must return per-act scores and
exact log-line citations. Engine validates bindings, score arithmetic, claim IDs,
log quotes and complete scorable-act coverage. Uncited/invalid responses apply
**nothing**, not a partial award. Role is absent from the response scoring axes.

### Impact

| Verified outcome | Raw bonus |
|---|---:|
| None | 0 |
| Lasting local | +1 |
| Lasting community | +3 |
| Historical | +6, subject to revised historical rule |

`[RESOLVED M10]` For each act, **F = fidelity base × stakes**, and **B** is the
remaining *ordinary* lifetime impact allowance, initially 12:

1. **F ≤ 0 ⇒ I = 0**, including breaches. No historical exception for nonpositive F.
2. Otherwise ordinary **I = min(table value, F, B)**; decrement B by that I.
3. For a **certified historical** act with **0 < F < 3**, once per life **I = 3**
   instead. This floor does not draw B and overrides the per-act, lifetime allowance
   and net-lifetime-fidelity bounds. Later historical acts use ordinary rules/B.
4. At settlement, ordinary impact still obeys `min(ordinary I sum, max(0, sum F))`.
   Add the once-per-life exceptional floor separately. Absolute possible impact
   ceiling is therefore **15**, not 12; total Faith also includes fidelity/losses.
5. The Judge must cite an **actual included engine-verified world-state change**.
   A claim of historic significance, `impact_verified` alone, or an uncited record
   does not certify historical impact. The frozen citation field quotes the exact
   act text, including the world-record text; `world_state_record_id` references
   the included non-scorable `world_state_change` event (`engine_verified: true`).
   These are engine-supplied records, not a model's self-certification.
6. Allocate B/floor in immutable engine event order, not model response order.

Examples: certified F=1 ⇒ I=3 once; next certified F=1 ⇒ min(6,1,B).
F=−8 ⇒ I=0 even with a historical record. Exhausting B does not suppress an unused
floor. Later breaches may reduce ordinary impact via net fidelity, but do not
remove the historical exception; three distinct breaches still force negative settlement.

### Losses and death states

| Item | Approved loss / treatment |
|---|---|
| Breach | Already in fidelity; no duplicate fine |
| Unclaused contradiction | −2 per decision, no duplicate breach fine |
| Proven unavailable-knowledge meta-gaming | −4 |
| Declared power-cost/limitation violation | −6 |
| Passivity | −1 per20 eligible active minutes; lifetime cap−6 |
| Three independent clear breaches | Force negative settlement |
| No defining act | Award0; existing debt unchanged |

`[REVISED M2a]` Passivity is **opportunity-anchored**, not a general game clock.
The reference clock starts with an available unanswered defining opportunity,
counts eligible active gameplay only, and resets its unspent interval when an
opportunity is taken. Already incurred penalties remain. Travel with no available
opportunity, pause, reading, menus, loading, helplessness and judgment waiting do not
accrue time. Save/restore preserves the opportunity, remainder and incurred cap.

## 3. Body/background and trait prices

| Band | Faith |
|---|---:|
| Poverty | 0 |
| Common | 8 |
| Comfortable | 20 |
| Prosperous | 45 |
| Noble | 90 |
| Sovereign | 200 |

`[REVISED M3a]` **Prosperous and above require the current era to have the station.**
Sovereign additionally requires sovereignty. A primordial era cannot sell a duke.
A background remains inside the purchased era-valid band; no moral/past-role surcharge.

| Personality trait number | Marginal price | Cumulative premium |
|---|---:|---:|
|1|0|0|
|2|1|1|
|3|1|2|
|4|4|6|
|5|7|13|
|6|10|23|
|7|13|36|
|8|16|52|

Common+3 traits=10; Noble+4=96 when that station exists. No ninth trait.

Basket: validate everything, commit once atomically, expire unused positive remainder.
Failed/invalid/unaffordable baskets spend nothing. Ordinary coins are not Faith.
Debt allows the free poverty start, prevents paid purchases/upgrades/carry, and is
not cleared by a zero award.

## 4. Cheats and carry-forward

| Cheat purchase | Incremental Faith | Gate |
|---|---:|---|
| Acquire T1 |20|Built/tested, setting fit, recorded persistent limitation and cost|
| Upgrade1→2|45|12 meaningful paid uses across≥3 scenes|
| Upgrade2→3|90|Certified research/creation achievement **in the power's field** `[REVISED M4]`|

No purchased tier skip. No T1 power resolves a whole scene alone. A rolled T2/T3
starts at that tier without downgrade, still with limitation/cost. `[REVISED M8]`
Debt suppresses purchases and upgrades **only**, not the extra's free draw.

Knowledge (facts, languages, recipes, maps, theory, tactics) is free/slotless.
Embodiment/resource payloads are paid, with at most two bounded slots.

| Payload tier | Slot1 | Slot2 |
|---|---:|---:|
|T1|10|15|
|T2|24|34|
|T3|50|74|

All three rows `[REVISED M5]`. Titles/contacts require in-world continuity, never
NPC soul recognition. A known recipe does not recreate muscles, cultivation or materials.

## 5. Luck and pending grants

100% of extras receive one committed engine draw: **60% weakT1 /30% strongT1 /9% T2
/1% T3**. Odds visible; seed/pool-version logged; no reroll or era/player duplicates.
Only built/tested setting-fit entries qualify. `[REVISED M13]` The first playtest
tranche is eight powers: six T1 and two T2. Forty remains the launch pool minimum, not
the current playtest admission gate. The eight native implementations are described in
[Power tranche](POWER_TRANCHE.md); all other proposals remain ineligible. At most
three committed pending grants are held **per player**, not per body. Pending
persists across death and rebirth, resolving FIFO before new draws. Additional
body entitlements wait as durable unrolled admission requests when the cap is full;
one request/draw per extra body remains unchanged, with no repeated free draws.

`[REVISED M7]` Pending grant:

1. Visible at reincarnation and **does not block rebirth**.
2. Resolves FIFO on the next pool build before new draws are served.
3. Save retains original pool version/committed roll across builds.
4. `[RESOLVED M11]` Retired tier moves **one adjacent step only**, lower on an
   equidistant tie (T2→T1; edge T1→T2, T3→T2). If that selected adjacent tier is also
   retired, return to pending under exhaustion. **No cascade and no reroll.**
5. Log the **original rolled tier** as well as original seed/pool, so unresolved
   pending grants can use the original tier if it returns. Retirement changes the
   eligible pool only: existing holders retain their granted holdings.

`scripts/v1_luck.gd` implements the native seeded receipts, original rolls,
FIFO pending resolution, retirement and duplicate suppression, with checkpoint
replay and real game menus. `edenvale_judge/luck.py` remains an independent tested
reference. Neither enables the rest of the proposal catalogue. Legacy
`AcademyStart` uniform test policies are superseded as rules, not rewritten saves.

## 6. Judge interface and release policy

`[REVISED M9]` One qualified hosted primary plus **two substitutes**, which may be
local and provisional. Particle-1 remains provisional, benchmark only after a verified
session. Nemotron remains rejected absent compliant upstream terms/opt-out. Hosted
calls remain0; no new candidate qualification is asserted.

Primary bar unchanged: free pinned identity,≥32k context, temp0/fixed seed,200 tests,
p95<8s, JSON success>99%. Privacy evidence must be the **upstream provider's own
contractual zero-retention terms or documented opt-out**, not an aggregator directory.
Use a bounded rulebook/evidence slice; do not fill the model's whole advertised context.

Frozen boundary: `edenvale-judge-v1`, in `assets/rules/judge_adapter_v1.contract.json`.
Native local OpenAI-compatible service and hosted-secret proxy implement the same
`complete(request)` contract behind `JudgeAdapter.evaluate(request)`:

- Request binds body, exact definition-version map, rulebook version/hash, evidence
  slice/hash, outcome, temperature/seed and request hash.
- Response returns exactly cited per-act axes/scores and total; engine recomputes.
- Result is `pending`, `provisional` or (qualified hosted only) `confirmed`.
- Missing local endpoint, invalid JSON, fabricated evidence, stale versions, incorrect
  math stays pending with no award.
- Local calls are loopback-only native/server calls, not browser calls to sandbox
  localhost. Hosted calls use HTTPS secret proxy/session, not a provider key in game.
- Test backend is explicitly `synthetic_fixture_NOT_language_model`; it cannot gain
  hosted confirmation authority. Mocked HTTP tests are labelled mocks.

The native Python adapter is **not yet a Godot bridge, packaged process, deployed
proxy, authenticated service, retry queue or running LLM**. Those are tracked separately.
Weight/tokenizer integrity and actual token counts still need a selected model runtime.

`[RESOLVED M12]` Cutoff: **23 December 2026**. After that date, if no verified
hosted session exists, the demo ships local; hosted qualification remains a
**production launch gate**. `release_policy.py` tests this calendar decision but is
not a Godot release toggle or an installed model. Demo-local saves must be isolated
from production; provisional results never silently become hosted confirmation.
Three retries/backoff then local-provisional fallback remain required in the final
scheduler. Pending never means a default award. Hosted calls stay zero until a
verified session and the applicable qualification/privacy gates are present.

## Reproduce what actually ran

Python standard library only for the reference/test tools:

```
python3 -m unittest discover -s tests -p 'test_rulebook_v1.py'
python3 -m unittest discover -s tests -p 'test_judge_candidate_harness.py'
python3 tools/run_local_judge_v1.py --reference --output .cache/reference-v1.json
python3 tools/run_local_judge_v1.py --output .cache/local-probe-v1.json
```

The required transport test is **one request**, not the 200-request `--live-local`
benchmark. Once verified weights are available and llama-server is running:

```
EDENVALE_LOCAL_JUDGE_URL=http://127.0.0.1:18080/v1 \
EDENVALE_LOCAL_JUDGE_MODEL=edenvale-transport-only \
python3 tools/run_local_judge_v1.py --output .cache/one-real-transport.json
```

Do not substitute a fixture backend, synthetic/random model weights or mocked HTTP
for that test. A single successful response cannot measure p95/JSON reliability or
qualify Judge quality. Never paste provider keys or session credentials into chat.
