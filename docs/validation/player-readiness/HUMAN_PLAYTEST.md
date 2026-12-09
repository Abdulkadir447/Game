# Human session protocol — 35 minutes, one participant

**Status: NOT RUN.** Accepted delivery `9829094`; runtime green at `6aff266`.
This protocol supersedes the earlier free-play30–40-minute handoff. No new game
build is required. Use the accepted source ZIP/build unchanged during the session.
A human result must be reviewed before B1; a failure becomes the next block.

## Before the clock (operator only)

- One consenting adult participant; use a pseudonym. Arrange a scorer other than
  the player if possible. Otherwise use blind self-scoring as described below.
  Record scorer relationship; human self-score is not independent ground truth.
- Godot4.3 Compatibility; Python3.11+ for offline manual settlement (`python3` on
  PATH, or `EDENVALE_JUDGE_PYTHON` set before launching Godot). No pip dependencies,
  weights, model endpoint, token or hosted connection required. This is source,
  not an EXE/APK or bundled Python runtime.
- Back up existing saves. If a fresh save is needed, use Replay demo → confirm
  before the clock, then return to the cold launch state. Preserve old/refused
  checkpoints. Do not pre-create the character or submit a definition for them.
- Keep the eight-power eligible pool, original weighted draw/pending/FIFO rules,
  cap and byte budgets unchanged. Eight eligible powers does not mean eight
  powers granted. No forced grants, rerolls, scripts, staging teleports or save
  edits. Do not use the assistant-authored reference plan as scoring guidance.
- Prepare a stopwatch and [blank report](SESSION_REPORT_TEMPLATE.md). With consent,
  capture screen/audio or take verbatim timestamped notes, including error codes.
- **No coaching beyond the control list and the six stage prompts below.** Do
  not point to UI, explain error codes, suggest a definition repair, interpret
  the rubric, or rescue navigation. Record questions in the participant's words.
  Necessary safety/withdrawal interventions are always allowed and disclosed.
- **No fixes mid-session.** Do not restart, replay, patch, change limits, truncate
  evidence or extend a stage to hide a block. Record actual overruns/abandonment.
  On unrecoverable failure preserve the evidence and mark later stages not reached.

### Control list (the only coaching)

WASD/arrows move; mouse look; Space jump; left mouse/J sword; right mouse/K Echo;
E talk/use; Esc/P pause. Awarded native power: R activate, G cycle; V marks a
visited place or prepares samples at the apparatus. Controls are also in Settings.

## Clocked stages — cumulative 35 minutes

Use the fixed stage prompts, not a gameplay walkthrough or the integration-test
route. Record actual start/end and elapsed times even if they differ from target.
The six-minute settlement stage is inside the35 minutes, not extra scoring time.

| Stage | Duration | Target clock | Prompt / observation |
|---|---:|---|---|
| 1. Cold start | 3 min | 00:00–03:00 | Start cold. Note the first thing they try and the first thing they cannot find. Do not direct them. |
| 2. Creation | 7 min | 03:00–10:00 | “Submit one deliberately weak definition, then fix it.” Observe R5 and whether the code-plus-line message is understood; do not explain the repair. |
| 3. Extra role | 5 min | 10:00–15:00 | “Choose Extra, draw, open the receipt, read its limitation aloud, and use the power once.” Preserve actual grant/pending outcomes; never reroll to make this stage work. |
| 4. Play | 10 min | 15:00–25:00 | “Talk, take a contract, fight, gather.” No route, target, combat tactics or scoring coaching. |
| 5. Death and settlement | 6 min | 25:00–31:00 | “End the life and settle manually, per act with citations.” Before any engine-derived total is revealed, ask for the player's predicted award and reasoning. Record the prediction, not a coached correction. |
| 6. Spend, rebirth, reload | 4 min | 31:00–35:00 | “Spend, rebirth, then reload.” Record exact basket reason codes, entitlement/band, save/reload outcome and any remaining debt. |

**Every stage:** record elapsed time, every confusion point in their words, every
error string verbatim, whether it blocked progress, and any intervention. Mark
unreached steps explicitly; do not infer completion from a later screen.

### Operator interpretation notes — do not coach these during play

- R5 is **presence-not-quality**, not a semantic-quality test. It fires when the
  role-reconciliation clause is missing/empty; a weak but syntactically present
  clause can pass. Record the submitted text and actual R5/code/line outcome.
  If R5 is not exercised, say so; do not silently reinterpret another error as R5
  or demand that the code reject merely incoherent text.
- Cold-start exploration may produce scorable version0 acts before creation.
  They must remain unreviewed and may block settlement. Do not prevent this with
  extra coaching or retrospectively attribute the later definition. Record the
  on-screen explanation and whether it is recoverable. This is real session risk.
- Passivity penalties are **OUT OF SCOPE** until the eligible-opportunity penalty
  clock is wired. Opportunity records are context only; never invent a penalty.
- The scorer enters identity, timestamp, `human`, and each act's fidelity, stakes
  and exact citation. No lump total or reference-score shortcuts. Stakes must
  match the frozen evidence. All awards remain provisional.
- Prefer a separate scorer. For blind self-scoring, the player records prediction
  and per-act choices before seeing the computed total, any other scorer's
  assessment or authored reference. Do not show expected scores. If a legacy
  preview or any total was already visible, record that exposure and the limit
  on blinding; do not claim a genuinely blind result after contamination.
- Positive awards repay debt first; only the remainder enters the bank. Paid
  purchases stay blocked while debt stands. Do not manufacture a positive award
  or erase a valid refusal to reach rebirth.
- At settlement, preserve the frozen request/checkpoint and record **journal
  UTF-8 bytes**, **model-budget request UTF-8 bytes**, and whether the latter is
  **≤16,384**. Use [byte measurement](SETTLEMENT_BYTES.md), with no build/model call.
  The full request—not the events array alone—determines byte-budget compatibility.
  A larger valid manual life is **manual-only by current model byte budget**,
  not model compatible. This is observation, not a reason to widen the model limit.

## Pass/fail gate

**Pass:** reaches rebirth without an unrecoverable block, with none of the failures
below. Record reload separately; save corruption fails even if rebirth was reached.

**Fail on any of:**

1. Settlement block with no explanation on screen.
2. Basket refusal with no reason code.
3. Save corruption.
4. Cap overflow inside a normal35-minute life.
5. Participant cannot explain why they scored what they scored, using their own
   definition and acts. **That is a feedback failure, not a player failure.**

Also record any other unrecoverable block preventing rebirth. A time-expired,
withdrawn or insufficiently evidenced session is **incomplete/not passed**, never
silently counted as a pass. Award prediction need not match exactly; preserve the
prediction, actual award and the participant's explanation so review can distinguish
an arithmetic misunderstanding from opaque or misleading feedback. Do not add an
unapproved numerical tolerance or turn this into a player examination.

## Evidence and review

Retain the completed report, weak/repaired definitions and diagnostic messages,
per-act manual record, settlement byte counts/fit result, checkpoint, exact refusal
messages, and save/reload outcome. Locate `ash_echo_first_hunt_v1.cfg` through
Godot's Project → Open User Data Folder. Share only this dedicated demo evidence,
not the entire user-data directory or credentials. Obtain consent for character
text, scorer metadata and any recording.

No mid-session fixes. **One real session result, reviewed, then B1 only if the
session passes.** If it fails, the observed failure is the next implementation
block and B1 slips behind it. If incomplete, resolve the evidence/session gap
without claiming a pass. Transport stays closed this cycle. Production humans,
era naming and the50-call run remain unstarted.
