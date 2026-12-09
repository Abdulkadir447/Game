# Items2–4: native structural creation, atomic baskets and acquisition stop

## Scope

- Deterministic **structural-only** R1–R8 diagnostics in the actual creator UI:
  code, field, 1-based line and exact offending text (JSON-quoted).
- Exact authoring/hash locks, `rules-only` and `default-applied` source records,
  third-round verbatim default, one free pre-first-death reopening that voids
  the prior record. Every record has `semantic_approval=false`.
- Shared `quote(contents)` / quote-only `commit(quote)`: all-line eligibility,
  content-hash basket IDs, stale rejection, all-or-nothing validation and write,
  first-receipt idempotency, spend → remainder expiry → debt application.
- Player-scoped pending survives death/rebirth/load, resolves FIFO before new
  draws, cap3 rolled pending with durable owed unrolled admission requests.
  One request/draw per extra body; no repeated free draws.
- **Eight is playtest admission only; forty remains the launch pool minimum.**
  Both `launch_ready()` and source-packager `--launch` refuse the eight-power pool.

See [implementation, UI controls and limitations](../../CREATION_BLOCK.md).
The creator bank starts at0; legacy coins/rewards cannot fund it. Tests explicitly
use engine-funded fixtures. Structural review is not semantic approval, tokenizer
certification, PG certification or completed final Judge/lifetime settlement.

## Final validated revision

Runtime/metadata revision **`5de90e1e72870de78818f7cc158e85ef9f5acf21`**.
[Workflow48333407935](https://github.com/Abdulkadir447/Game/actions/runs/48333407935)
completed successfully: Godot job **148407765642**, Blender job **148407764704**.
Evidence-only documentation commits after this revision do not change runtime files.

- Python **225 passed** locally; CI Python step also passed.
- **74 Godot scripts compile, zero broken**.
- Creation domain **51 passed /0 failed**; rendered creation scene **24/0**.
- Eight-power domain **423/0**, rendered power scene **29/0**.
- Native v1 runtime **53/0**, native v1 scene **48/0**, village **139/0**.
- Full workflow passed, including GL resource cleanup; not merely assertions.

## Validation files

- `final-engine-results.json`: exact tested commit, workflow/job identities and
  engine summary. Software OpenGL is real renderer validation, not target-hardware
  performance evidence. Blender regression is the existing prop kit, not humans.
- `python-tests.log`: local full Python discovery (225 tests).
- `v1-review.jpg` / `v1-commit.jpg`: review-sized derivatives of actual renderer
  captures, decoded from that job's check annotations. No generated artwork.
  The review frame shows an R5 missing-clause rejection; the commit frame shows
  the displayed quote's receipt. These are automated engine fixtures, not model
  output or legitimate player funding. Original PNGs/logs remain in the CI artifact.
- `source-package.json`: refreshed development/source ZIP inventory, size and SHA.
  This package is Godot4.3 source, **not an EXE/APK or a launch certification**.

Coverage includes byte-identical failed-commit state/balances, all failures from
multiple invalid lines, save-sink failure, duplicate commit/no second write,
quote expiry exactly at the boundary, debt+free-draw eligibility/atomicity,
player pending across real death/rebirth/reload, legacy pending migration,
and malformed command refusal without state mutation. The accepted saved-focus
refill rejection fixture remains intact; failure evidence from item1 is retained
under `../power-tranche/`, not replaced by this report.

### Failed runs retained, not relabelled green

1. `48329603478` / `0804603`: reserved Godot identifier `trait` in the structural
   reviewer caused a compile cascade. Renamed to `trait_value`. Exact failure
   annotations: `initial-engine-results.json`.
2. `48330309508` / `0e56464`: domain/scene assertions passed (48 creation,
   22 creation-scene), but two generated GL textures leaked on teardown, so the
   workflow failed. Later render-frame waits/capture cleanup were validated in
   green workflows. Exact failure annotations: `second-engine-results.json`.

## Acquisition: all three failed, then stopped

`acquisition.json` retains the actual commands, exit codes and complete failure
text from the single prescribed ordered attempt:

1. Explicit-file `hf download`: TLS EOF (exit1).
2. `ollama pull tinyllama:1.1b-chat-v1-q4_K_M`: CLI absent (exit127); official CLI
   bootstrap also failed at release-assets TLS/curl35. The model registry itself
   was not reached successfully.
3. ModelScope explicit-file candidate: TLS EOF (exit1); mirror availability was
   not established.

**No fourth source, no mock substitute, no acquired GGUF, no inference.**
There is no weight size/SHA or raw model response, and no 50-call run, p95 or
parse-success measurement. **Transport unverified, quality unmeasured.**
Hosted calls0. No production humans, era naming or B1 work was started.
