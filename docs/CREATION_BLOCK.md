# Structural review, atomic creation baskets and acquisition

This block implements structural-only R1–R8 review. It does **not** certify natural
language meaning, PG expression, the tokenizer envelope or a Judge's assessment.
Every record explicitly stores `semantic_approval: false`.

## Review authoring and exact diagnostics

Pause → This body / character & traits → Structural review / R1–R8.
The creator is scrollable; diagnostics are a read-only, scrollable text field.
Each rejection has `code`, `field`, **1-based line**, and the **exact offending
text**, displayed JSON-quoted (including whitespace). Missing content has `""`
as its zero-length insertion anchor rather than an invented quotation.
Trait line numbers address the selected-trait list; definition/background lines
address those text fields. Source-number IDs and repeated entries remain intact.

| Code | Deterministic check |
|---|---|
|R1|Definition suffix beyond2048 Unicode characters; suffix and starting line reported|
|R2|Selected trait rows after the eighth|
|R3|Fewer than two selected traits; insertion anchor reported|
|R4|Exact case-normalised vague labels: chaotic, unpredictable, mysterious, complex, random|
|R5|Presence only: no nonempty definition line beginning `Role reconciliation:`; does not judge whether the clause reconciles anything|
|R6|An explicit mismatched band tag, or an explicitly enumerated station marker above the proposed purchased band|
|R7|Repeated spelling or collision in the explicit versioned synonym groups|
|R8|A declared physical label without a `selected-band: nonempty reason` entry|

Example definition:

```
I tell the truth to friends.
Role reconciliation: My definition states how I choose to meet public expectations.
```

Band-neutral background text is permitted without a tag. An optional tagged background line can be `[poverty] Village apprentice.`. Physical
reasons use the UI field `trait_0691=poverty: ordinary build, no extra stats;`.
The proposed band is still subject to the basket's price/era/debt checks. A review
record alone does not buy it. Physical labels do not inflate the personality
premium or create physical stats. The two-trait review minimum does not change
the approved marginal-price table: two personality traits cost1 even in poverty;
debt cannot silently waive that paid line. A free extra draw remains available.

The complete finite marker/synonym/physical-label vocabulary is versioned in
`assets/rules/structural_review_v1.json` and hashed into `rules_version_hash`.
This is deliberately a **structural grammar and finite lexicon**, not a semantic
classifier or claim that arbitrary disguised background claims can be understood.
R5 is **presence-not-quality**. For example, `Role reconciliation: I am a hero but.`
passes R5 even though it explains nothing. A pass does not establish reconciliation
quality, coherence or honesty.

A differently worded reconciliation must use the explicit marker; no moral
opposite pairs or role-alignment scoring were invented.

### Approval, default and reopening

Pass records exact UTF-8 definition hash, full authoring-envelope hash, catalogue
IDs, body/role/band, structural rules hash, canonical rulebook hash and source
**`rules-only`**. No semantic approval is written. Review submissions/rejections
persist on the player record; editing/resubmitting does not reset the count.

On the third rejection for missing reconciliation, the engine retains the exact
submitted traits, inserts the approved clause verbatim and shows the approved
notice verbatim. The resulting record's source is **`default-applied`**, never
`rules-only`. The default cannot launder R1–R4/R6–R8, or an insertion that exceeds
the length cap: those still need repair. This retains the rulebook's existing
safety restriction on the default; no substitute personality is invented.

`Re-open once / free` archives and voids the prior record immediately. It can be
used once before the player's **first** death; neither death nor a new body resets
that allowance. Combat death and the actual menu death path both close it. The
record stores the role label/reference with scoring_axis=false; the future Judge
cannot infer extra duties from the default. NPCs do not receive these private
creation records.

## Shared Quote and commit

`CreationBasket.quote(contents)` is the only basket price function. It returns
the issued object, including `lines[]`, `total`, `debtAfter`, `eligible[]` with
per-line reason codes, and transaction bindings. `commit(quote)` accepts no price,
funding, debt or basket arguments other than that exact quote. It invokes that
same quote function for revalidation. Save replay uses the same quote/commit
planner, not a second price formula.

- Basket ID = canonical hash of the exact contents, including the subject body ID.
- An edited contents ID is rejected outright. Modified/unissued quote objects,
  changed authority/state and stale bindings cannot be committed.
- Each line is validated; all line failures are returned. Any failure means zero
  durable writes, zero balance changes and no consumed draw. The `eligible` entry
  for a free draw stays true even when a paid line is blocked by debt. Requote a
  draw-only basket to commit it without the rejected purchase.
- One basket per body; the same committed ID always returns its original receipt,
  including after quote expiry, a later death or save reload. No second write.
- Quote validity is60s of monotonic process time; **now >= expires_at** is expired.
  Only explicit Quote refresh can issue a replacement; commit cannot refresh one.
- Logical order is spend → expire the entire positive remainder → retain/apply
  debtAfter. The completed image is durably written **once**, atomically replacing
  the checkpoint, before live state adoption. This avoids a crash window between
  spending, expiry and debt. Failure to write adopts nothing.
- Body-band and first-tier built-power purchase lines are supported; unbuilt powers,
  unsupported upgrades, tier skips and unknown line kinds are rejected, not sold
  as placeholders. Paid power entitlements feed native activation ownership.
- Old demo coins and old fixed Faith rewards **cannot fund** this bank. Live bank
  begins at0; tests explicitly inject engine-funded balances and are labelled
  fixtures. The local frozen adapter is now connected provisionally at death; no configured
  model means pending/zero credit. Final qualified lifetime settlement remains
  unfinished. See `validation/internal-life/README.md` for the actual run and breaks.

The UI shows a compact quote (ID, line costs, individual eligibility/reasons,
expiry, total and debtAfter), then commits the displayed object. It does not
recalculate a different purchase price or accept player-entered costs. The bank,
review journal and player luck are written together under `player_creation`.
The existing original `v1_luck` section is cross-checked, not independently trusted.
Feature stamp3 requires the player record; optional world fields remain optional.

## Player-scoped pending and the two different pool gates

**Eight is playtest admission; forty remains the launch pool minimum.**
`V1Luck.launch_ready()` and `package_android_project.py --launch` fail at eight.
Ordinary development/source packaging is not a launch certification.

Luck state is owned by the single player record, outside the per-body creator.
The body ID on a receipt identifies its origin, not a container destroyed at death.
Death/rebirth never clears the receipt/command/holding arrays. Old-body pending
resolves FIFO before new draws; when granted it belongs to the player and feeds
the current body's native activation ownership. A full replay of the accepted
revision3 hash migrates with an explicit migration command, preserving the exact
old seed/tier/original pool receipt; no silent reroll or reset.

At most **three committed pending grants per player** are admitted. If full, a
new extra body's entitlement is saved as an **unrolled admission request** in the
same player journal, not silently discarded or misrepresented as a rolled grant.
The HUD distinguishes admission waiting. On a pool rebuild, old committed pending
resolves first, then owed unrolled requests are admitted FIFO, then a new request.
There is still one request/draw per extra body; repeated visits never add retries.
This distinction keeps rebirth nonblocking without exceeding the rolled-pending
cap or losing a dead body's owed draw. Unrolled requests are inspectable in the
saved command journal; their origin/seed is immutable on replay.

## Original prescribed acquisition — stopped after three failures

The original attempts below are retained as history, not diagnosed as three
independent host failures. A subsequent authorised TLS diagnosis, same-order retry,
pip fallback installation and actual internal life are recorded in
[the internal run report](validation/internal-life/README.md).

Executed in order using real tools, with complete command/failure text in
`validation/creation-block/acquisition.json`:

1. `hf download TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf`
   — Hugging Face TLS EOF, exit1. Explicit repository/filename; no GitHub release
   or fourth-source weight substitute.
2. `ollama pull tinyllama:1.1b-chat-v1-q4_K_M` — CLI unavailable, exit127. An
   official Ollama CLI bootstrap also failed at the redirected release-assets
   host (curl35). This is a tool-availability failure, **not** a claim that the
   Ollama model registry or model itself was tested successfully.
3. ModelScope single-file downloader for the explicit mirror candidate —
   ModelScope TLS EOF, exit1. Mirror availability could not be established.

**All three failed. Acquisition stopped; no fourth weights source, no stub.**
No GGUF was acquired, so there is no file size/SHA, no raw model response, no50-call
measurement, no p95 and no parse-success result. **Transport unverified, quality
unmeasured.** Hosted/model calls remain0. Nothing was installed on the user's PC.

No production humans, era naming or B1 work was started in this block.
