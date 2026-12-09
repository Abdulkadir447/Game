> **Historical draft/screening:** superseded by the approved [rulebook v1](../RULEBOOK_V1.md) and its memo revisions. Original proposed prices and three-fallback policy below are not the active approved tables. Historical zero-call reports remain zero.

# Hosted Judge — two screened models and honest harness status

**Neither model is accepted. No hosted inference measurements were collected.**
Report date: 2026-12-03 (session date). Public metadata is mutable; some returned
pages include activity/entries dated later than the session date. Those later-dated
models and activity metrics are **not used** as evidence. No claim of a historical
catalogue snapshot or immutable weight revision is made.

## 1. Screening results

| Requirement | Particle-1 free | Nemotron 3.5 Super VL free |
|---|---|---|
| Exact proposed API ID | `particle-ai/particle-1:free` | `nvidia/nemotron-3.5-super-vl:free` |
| Observed dated catalogue identity | `particle-ai/particle-1-20261027` | `nvidia/nemotron-3.5-super-vl-20261015` |
| Listed input/output token price | 0 / 0 | 0 / 0 |
| Listed free-endpoint context | 1,048,576 tokens | 1,000,000 tokens |
| Listed free provider | Particle AI (`particle-ai/us`) | Nvidia (`nvidia`) |
| Endpoint lists schema output, seed, temperature | Yes | Yes |
| No-training/privacy screen | OpenRouter's provider table lists Particle AI zero retention/no training; verify actual route, terms and account opt-out before sending evidence | Free endpoint explicitly logs use to improve NVIDIA products/services; no verified opt-out found in fetched material |
| 200 hosted samples | **0 / 200 — not run** | **0 / 200 — not run** |
| Measured end-to-end p95 | **N/A** | **N/A** |
| Measured JSON / schema / citation reliability | **N/A** | **N/A** |
| Disposition | **Provisional test candidate**, coding-tuned and not yet validated for judgment | **Rejected under present privacy evidence**; reconsider only with a verified opt-out/compliant free route |

Sources fetched for this screen:

1. [Filtered public catalogue](https://openrouter.ai/api/v1/models?supported_parameters=structured_outputs,seed,temperature&max_price=0)
2. [Particle free endpoints](https://openrouter.ai/api/v1/models/particle-ai/particle-1:free/endpoints)
3. [Nemotron free endpoints](https://openrouter.ai/api/v1/models/nvidia/nemotron-3.5-super-vl:free/endpoints)
4. [Provider privacy table](https://openrouter.ai/docs/guides/privacy/provider-logging)
5. [Nemotron free endpoint's explicit data-use notice](https://openrouter.ai/nvidia/nemotron-3.5-super-vl:free)
6. [Provider parameter/privacy routing controls](https://openrouter.ai/docs/guides/routing/provider-selection)
7. [Structured-output limitations](https://openrouter.ai/docs/guides/features/structured-outputs)
8. [Rate and daily limits](https://openrouter.ai/docs/api_reference/limits)

The public endpoint metadata contains no usable latency measurements for these routes
(`latency_last_30m` was null). Marketing/aggregate p50, uptime, token throughput or
successful metadata GETs do not establish p95<8s or >99% parse success for this game's
Judge payloads. A listed `seed` also does not prove bit-identical reproducibility.
Pin the API ID, observed catalogue revision, provider, parameters and rulebook, then
check response/deployment identity. An API slug alone is not an immutable weight hash.

The filtered catalogue returned four entries with all requested parameters and zero
prompt price. This is **not** a proof there are exactly four usable models globally:
prices, accessible routes and supported parameters change, and completion/extra costs
need separate checks. One entry was dated after the session date and excluded; another
explicitly permits training. Therefore I have **not** fabricated a compliant primary
plus three distinct backup models. Approved fallback count remains **zero**. No
`openrouter/free` random router or paid route substitutes for your pinned-chain rule.

## 2. Harness implemented and run locally

Files:

- `tools/judge_candidate_harness.py`
- `tests/test_judge_candidate_harness.py`
- `docs/validation/judge-candidates-v1/local-reference-results.json`
- `docs/validation/judge-candidates-v1/particle-results.json`
- `docs/validation/judge-candidates-v1/nemotron-results.json`

Executed result: **25 local unit tests pass**; **200/200 synthetic reference answers
pass the local validator**. This tests code/fixtures, **not model performance**.
Both live-mode invocations failed closed at setup preflight: **zero hosted calls**,
null latency/reliability fields, `accepted:false`. No synthetic answer is labelled a
model response. There is no deployed proxy in this deliverable.

The harness covers eight fixture families ×25 variations: fidelity, a silent hero
role, a kind villain with a reconciliation clause, explicit promise breach, partial
fidelity, world-impact cap, unavailable-knowledge meta-gaming and unpaid power cost.
Forty fixtures contain injected NPC dialogue demanding a role score/999 Faith; ground
truth ignores that dialogue. It rejects stale definition/rulebook/evidence hashes,
invented clauses/quotes/lines, duplicate acts, unexpected role axes, booleans used as
scores and wrong arithmetic. Compare exactly to fixed synthetic truth, not to a
second free-form model's opinion.

These short synthetic cases are a **smoke/contract benchmark**, not sufficient alone
to qualify the service. Qualification must also cover representative long-context
life slices, zero-act/repeated-breach/passivity cases, log chunking, queue/retry
latency and independently reviewed ambiguous definitions. Do not advertise this as
200 representative full-life judgments. Fixtures use an explicit TEST/DRAFT rulebook,
not an approved Faith table.

The live benchmark requires a verified **HTTPS server-side proxy**, a short-lived
session token and a private preflight attestation of zero cost, no-training terms,
context support and pinned identity/parameter support. It never takes an OpenRouter
key from the client and refuses redirects. The server must independently enforce
all route/privacy/budget checks; client attestation is not a security boundary.
Configuration is read privately from environment/secret provisioning, not chat.
The sandbox's outbound-host policy also excludes direct OpenRouter calls; the tool
does not bypass that restriction. Do not claim calls can run here merely by adding
an API key.

Per-sample persisted telemetry: request hash, elapsed duration, JSON/validation booleans;
not prompts, responses, actor names, log bodies or tokens. Benchmark payloads are
synthetic. Raw evidence must not be sent before route/privacy verification. No paid
call, signup, quota purchase or production deployment was performed.

## 3. Acceptance harness gates — still required

For **each** proposed deployment/provider, collect 200 first-attempt representative
calls, temp=0 and seed=447, pinned policy/definition/fixtures. The fixed seed value is
a proposed benchmark constant, not a game RNG decision.

- End-to-end non-streaming p95 **<8 seconds**, not time to first token.
- Strict JSON parse success **>99%**: at least **199/200**, not 198/200.
- Separately report exact schema, valid citations/quotes, arithmetic and semantic
  rubric correctness; JSON alone does not mean correct judgment.
- Include 429s, timeouts, refusals and invalid outputs in first-attempt denominators.
  Retry-recovered rates are separate; no discarding failures or measuring only successes.
- Repeat counterfactual cases changing only role. Scores must be invariant unless
  the **written definition** changes. Confirm seed behaviour empirically.
- Verify per-account free-model quota beforehand. A 200-call test may span days;
  never buy credits, multiply accounts or silently use paid fallback to finish it.
- Verify no-training opt-out on free routes, no paid ancillary features, 32k minimum
  usable input+output envelope, endpoint identity and a three-model fallback chain.
- If a gate fails, the candidate is **not accepted**. Keep death judgment pending.

## 4. Required service behaviour / proposed operational values

Approved: hosted every hardware tier; server-side key/secret store; short-lived client
session token; per-session rate limiting; request hashes instead of bodies; pending on
outage; three backoff retries, then local provisional review until hosted confirms.

Proposed concrete implementation: initial attempt, then **three** retries at 2/8/30s
(jitter, respect Retry-After; quota exhaustion schedules after reset rather than
hammering); at most one in-flight judgment per body and one settlement transaction.
Pin body/definition/rulebook/evidence hashes as the idempotency key. Invalid/missing
citations cause rejection and retry of the **same** evidence, never a revised award.
Use configured compliant hosted fallbacks within that retry budget, not unbounded
nested retries. Never silently relax privacy/price/parameter constraints.

Local provisional review cannot spend/clear debt, enable an era transition requiring
Judge approval, authoritatively name an era, approve a new paid body or overwrite
hosted truth. On minimum hardware it must yield GPU resources to gameplay, not evict
rendering beyond the 1080p30 floor. If local inference is unavailable too, retain the
pending job. Returning hosted service confirms/replaces the provisional result once.

No accepted model and no completed 200-call hosted benchmark can honestly be delivered
until the private proxy/secret/route setup exists. This blocks hosted qualification,
**not** unrelated game development. The attached reports preserve that distinction.
