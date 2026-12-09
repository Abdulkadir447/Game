# Session report — blank template, NOT a result

Status: **NOT RUN**. Replace only with observed evidence; no invented participant,
quotes, timings, scores, compatibility values or outcome. Protocol: [35-minute
session](HUMAN_PLAYTEST.md). Byte method: [settlement bytes](SETTLEMENT_BYTES.md).

## Identity, build and blinding

- Session ID / participant pseudonym:
- Consent to retain checkpoint, character text, scorer metadata, notes/recording:
- Accepted game revision / ZIP SHA256:
- OS / hardware / Godot / Python versions:
- Fresh save or migration / evidence of pre-session setup:
- Session start / finish / interruptions / actual duration:
- Scorer pseudonym / separate from player or blind self-score:
- Scorer relationship / prior rubric or test-plan exposure:
- When prediction was recorded / when first computed total was seen:
- Any visible legacy preview or other contamination of blinding:
- Deviations, coaching, assistance, restarts, scripts, teleports or edits:
- Confirm no mid-session fixes (or disclose every deviation):

## Stage timing and evidence

Use actual clock values; do not force them to match the targets. Within each stage
append one row per confusion/error, preserving the participant's words verbatim.
Record no errors observed explicitly, rather than leaving unexplained blanks.

| Stage | Target | Actual start–end | Actual elapsed | Completed / blocked / not reached | Evidence reference |
|---|---|---|---|---|---|
| 1. Cold start | 00:00–03:00 (3m) | | | | |
| 2. Creation | 03:00–10:00 (7m) | | | | |
| 3. Extra role | 10:00–15:00 (5m) | | | | |
| 4. Play | 15:00–25:00 (10m) | | | | |
| 5. Death/manual settlement | 25:00–31:00 (6m) | | | | |
| 6. Spend/rebirth/reload | 31:00–35:00 (4m) | | | | |

| Stage / clock | Participant's exact words / confusion | Exact error string + code + line (if any) | Blocked progress? | Explanation visible? | Intervention / evidence |
|---|---|---|---|---|---|
| | | | | | |

### 1. Cold start

- First thing tried (timestamp):
- First thing they could not find (timestamp, exact words):
- Any scorable actions before structural approval / explained block later:

### 2. Creation

- Original deliberately weak definition (verbatim):
- Original role/traits/band:
- Exact diagnostic(s), including R5/code/field/line/message:
- Did R5 actually fire? If not, what happened (do not substitute another error)?
- Participant's interpretation of code-plus-line message (verbatim):
- Repaired definition (verbatim) / attempts / actual outcome:
- Structural source (rules-only/default-applied; not semantic approval):

### 3. Extra role

- Original draw/receipt ID / tier / power granted, pending or admission status:
- Receipt limitation read aloud (verbatim) / interpretation:
- Power-use attempt / actual result / exact refusal reason if any:
- No reroll or forced grant confirmed / deviations:

### 4. Play

- What they chose to talk to / contract / fight / gather (chronology, no inferred acts):
- Journal count / cap / overflow observations with timestamps:
- Opportunity/passivity observations (never invented penalty scores):

### 5. Death and settlement

- Death clock / natural or shrine / actual blocker:
- Player's **predicted award before computed total**:
- Player's reason from their own definition and acts (verbatim):
- Separate scorer or blind self-score / exposure limitations:
- Per-act fidelity/stakes/citations retained in evidence file:
- Could all acts be scored in the allotted six minutes? Actual duration / unfinished acts:
- Exact on-screen settlement errors and whether explained:
- Actual provisional award / difference from prediction:
- Player's explanation after seeing the result (verbatim, no correction/coaching):
- Can they say why they scored what they scored? Evidence for assessment:
- Debt before / repaid / debt after / bank remainder:
- Settlement checkpoint capture time / body ID / frozen request hash:
- Journal event count / journal UTF-8 bytes:
- Model-budget request UTF-8 bytes (canonical, excluding request_hash):
- Full request UTF-8 bytes (including request_hash):
- Fits unchanged16,384-byte model guard? Yes / no / unavailable (with reason):
- Manual-only by byte budget? / extraction or validation error:
- Measurement time / evidence file (post-session computation allowed):

### 6. Spend, rebirth, reload

- Basket lines / cost / spent / expired / debt:
- Every refusal's exact reason code / explanation / recoverability:
- Rebirth reached? Clock / life number / purchased band:
- Reload attempted / outcome / exact save warning / corruption evidence:

## Gate review — fill from evidence after the session

- Rebirth reached without an unrecoverable block? Yes / no / unknown:
- Unexplained on-screen settlement block? Yes / no / unknown:
- Basket refusal without reason code? Yes / no / unknown:
- Save corruption? Yes / no / unknown:
- Cap overflow in this normal35-minute life? Yes / no / unknown:
- Unable to explain own score from own definition/acts? Yes / no / unknown:
- Other unrecoverable block or material protocol deviation:
- Final classification: **PASS / FAIL / INCOMPLETE — not yet assigned**:
- Evidence-based reason / first failure clock / participant quote:
- Feedback failure diagnosis (not blame assigned to participant):
- Reviewer / review time:
- Human byte-budget compatibility counts: fit __ / measured __;
  over-budget __; unavailable/invalid __ (count each life once):
- If failed, next corrective block and B1 deferred:
- If incomplete, missing session/evidence and B1 deferred:
- If passed and reviewed, explicit B1 gate decision:

Evidence supplied (with retention consent):

- Checkpoint(s), unchanged originals / hash:
- Frozen request / byte measurement output:
- Diagnostics screenshots / recording / notes:
- Manual per-act receipt and scorer metadata:
- Save/reload evidence:

No actual human result has been recorded in this template. No factions work is
authorized by leaving it blank or by a green scripted CI run.
