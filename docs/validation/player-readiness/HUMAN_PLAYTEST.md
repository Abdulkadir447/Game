# First unscripted human playtest — handoff, NOT a completed result

**Status: awaiting a human tester and this revision's green engine CI.**
Do not label the agent's scripted integration tests a human session. Do not begin
B1 faction simulation until the actual session report has been reviewed.

## Setup only (not a prescribed route)

- One consenting adult tester; use a pseudonym, no personal/contact details.
 30–40 minutes of unscripted human play, then allow separate time for the manual
 settlement form. Record active-play and scoring durations separately.
- Use the supplied clean Godot-source ZIP. This is not an EXE/APK/browser build.
  Import `project.godot` in **Godot4.3 Compatibility**, wait for import, then F5.
  The manual bridge also needs **Python3.11+** on the tester's machine: `python3`
  on PATH, or launch Godot with `EDENVALE_JUDGE_PYTHON` set to its full executable
  path. On Windows that may be a `python.exe` path. No pip dependencies, weights,
  model endpoint, token, API key or hosted connection are required for manual.
- Back up any existing save. For a fresh session use the game's Replay demo →
  confirm flow, not save editing. Godot's Project → Open User Data Folder locates
  `ash_echo_first_hunt_v1.cfg`. Preserve existing/refused backups, never overwrite
  earlier evidence. Old saves with historical capture gaps are not scorable.
- Choose the body's role and define/review the character in Esc → This body /
  character & traits **before moving/acting**. Structural review is rules-only,
  not semantic approval. Unreviewed scorable acts correctly block settlement.
  The participant writes their own definition; do not reuse the authored test plan.
- Keep the **eight-power eligible playtest pool** unchanged. This means eight
  built eligible implementations, NOT all eight granted to one player. Original
  weighted/pending/FIFO draws still apply. No rerolls or forced grants.

## Participant brief

“Play freely for30–40 minutes. Explore and do whatever interests you within the
prototype. There is no required route, victory condition, lesson, kill count or
expected award. Tell us what confused or blocked you. Do not use a debugger,
console, automation, save editing or staging teleports. We are testing the game,
not you.”

Controls: WASD/arrows movement, mouse look, Space jump, left mouse/J sword,
right mouse/K Echo, E talk/use, Esc/P pause. Awarded native power: R activate,
G cycle; V marks a visited place or prepares samples at the apparatus. View actual
bindings in Settings. Academy, hunt, gathering, combat and powers are optional.
Do not direct the player through the agent's integration-test route. If they ask
for help, record the exact intervention instead of pretending it was unassisted.

Use a wall timer/stopwatch and note interruptions. The pause menu displays journal
count/1,024 and overflow. Record counts around10/20/30 minutes if convenient,
without redirecting play. **Do not shorten the session to make it fit the cap.**
If overflow occurs, preserve the checkpoint and exact warning; do not truncate,
raise the cap during the run or award a partial-life settlement. A blocked run is
valuable evidence and should be reported as such.

## Finish and manual settlement

- A natural death is fine; if still alive after the play interval, use the shrine's
  End this life / face judgment option. Choose **Manual per-act settlement**, not
  legacy scores or the unconfigured local model. This finish instruction is not
  a scripted play route; note how death occurred.
- The human scorer enters their pseudonym, timestamp, `human`, and fidelity,
  stakes and exact citation for **every** scorable act. No lump award, no default
  bulk scores, no test plan. Frozen definition/context are displayed per act.
  Stakes must match engine evidence. All awards remain provisional.
- **Passivity penalties are OUT OF SCOPE:** the eligible-opportunity penalty clock
  is not wired. Opportunity records are context, not a license to invent penalties.
  Report confusing opportunities and apparent inactivity in observations instead.
- The tester may self-score, but record that fact: one person's self-score is
  human input, **not independent human ground truth** or qualified judgment.
  If a separate observer scores, disclose their role and any assistance.
- If settlement succeeds, let the participant choose an eligible basket/rebirth
  naturally. Positive awards repay debt first; only the remainder enters the bank.
  Paid purchases stay blocked while debt stands. Do not manufacture debt or force
  a positive result. Record refusals/expiry and whether rebirth/reload worked.
- Close normally and retain the checkpoint and Godot log. Do not edit the save or
  erase a failure. Share only the dedicated demo checkpoint, screenshots and this
  filled report—not the entire user-data folder or any credentials. Checkpoints
  contain chosen character text and scorer metadata; obtain permission to retain.

## Return this report with evidence

```text
Session ID / tester pseudonym:
Build revision (and ZIP SHA256 if supplied):
OS / hardware / Godot version / Python version:
Fresh save confirmed / any old-save migration:
Human play started / ended / active minutes / interruptions:
Scoring duration (separate):
Scorer pseudonym / self-score or separate observer:
Any assistance, scripts, teleports, edited saves or forced grants (must disclose):
Chosen role / participant-written definition / structural source:
Journal counts ~10m / ~20m / ~30m / final:
Overflow/dropped events / unreviewed acts / missing sources / byte-budget warning:
What the player actually chose to do (brief chronology, not a prescribed checklist):
Power grant/pending result and any activations naturally attempted:
Confusing UI / bugs / exact warnings / first moment of frustration:
Opportunity/passivity observations (NOT invented penalty scores):
Death type / manual form completion or exact blocker:
Provisional award / debt before / debt repaid / debt after / bank remainder:
Basket spent / expired / refusals / rebirth band / reload result (if reached):
Evidence files supplied and consent to retain:
Participant's own words: what would you change first?
```

**No result yet.** When evidence returns, inspect attribution/cap/clock/UI issues,
record limitations and failures honestly, and only then proceed to B1 faction
simulation. Production humans, era naming and the50-call run remain unstarted.
