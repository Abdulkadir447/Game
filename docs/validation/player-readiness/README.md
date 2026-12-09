# Player-readiness corrections (after accepted ce3e3bd)

## Current human-session gate (supersedes the earlier free-play handoff)

User-accepted delivery `9829094`, runtime green at `6aff266`, remains the session
build. **No new build or runtime/budget change for this protocol update.**
Follow the [six-stage35-minute protocol](HUMAN_PLAYTEST.md), record in the
[blank report](SESSION_REPORT_TEMPLATE.md), and measure [settlement bytes](SETTLEMENT_BYTES.md).
Cold start3m → creation7m → Extra5m → play10m → death/manual6m → spend/rebirth/reload4m.
No coaching beyond controls/stage prompts; no mid-session fixes. Prefer a scorer
other than the player; otherwise blind self-score, disclosing any prior total exposure.
Record the player's prediction and own explanation before revealing the computed award.

Every stage needs actual clock/elapsed time, verbatim confusion and error strings,
and progress-blocking status. At settlement retain journal bytes **and full request
bytes as tested by the unchanged16KiB model guard**, plus the fit/over-budget flag.
The manual1MiB success rate must not be mistaken for model compatibility. Measure
all events and metadata, never a selected slice. Unknown bytes stay unknown.

The session passes only on rebirth without an unrecoverable block and none of the
specified failure conditions. Unexplained settlement block, uncoded basket refusal,
save corruption, cap overflow in a normal35-minute life, or inability to explain
one's own score fails the gate. The last is a **feedback failure, not player blame**.
One real result, reviewed, then B1 only if passed; failures become the next block,
and incomplete evidence never counts as passing. **No human session result yet.**
Transport remains closed; production humans, era naming and the50-call run unstarted.

## Runtime changes and regression scope

- Positive settlement **repays debt first**, then credits only the remainder to
  the bank. The existing netting arithmetic is now explicit and documented in
  the death, manual and quote UI. Native tests create debt4 from a validated
  per-act manual unit receipt, then test awards0/2/4/6/−2. In particular6→debt0,
  bank2. They also test atomic write failure, duplicate credit and save replay.
  Existing mixed-basket debt blocking/free-draw tests remain unchanged.
- Manual form has a persistent **PASSIVITY OUT OF SCOPE** notice: the eligible-
  opportunity penalty clock is not wired; opportunity records are context only,
  and scorers must not invent penalties. This notice is not overwritten by
  validation feedback. No passivity input/penalty is synthesized. The approved
  rubric remains unchanged; invented penalty kinds fail the shared verifier.
- Journal capacity is now **1,024 events per body**. All events retain their
  contemporaneous definition stamps; overflow remains a settlement-blocking fault.
  Native tests fill exactly1,024, prepare the entire manual request, then prove
  event1,025 faults and blocks preparation.
- A second, previously latent bound was the model transport's16KiB request guard.
  That frozen model limit and contract/hash remain **unchanged**. Offline manual
  preparation/scoring/replay now explicitly uses a bounded1MiB byte budget with
  the **same request/response schema and the same arithmetic/citation validator**.
  This is an offline transport budget extension, not a model context claim or a
  sliced/partial-life award. The private subprocess input cap is8MiB to allow the
  request, response and audit copies on replay. Python tests score/replay all1,024
  acts and verify an actual >512KiB packet via the CLI. Oversized manual input
  still fails closed; very large event details can hit the byte bound before the
  event cap. No production unbounded-journal claim.
- The two-line pre-work guard is retained, advanced to user-verified `ce3e3bd`.
  A reopened older workspace now refuses even if it contains the older087c37d.

## Transport closed for this cycle

Exact final authorized probes are retained under
[follow-up-transport](../manual-life/follow-up-transport/).

- `curl -I https://files.pythonhosted.org`: HTTP/2 **404** at the host root,
  curl0. This establishes an HTTPS answer, not absence of files on that host.
- `curl -s "https://pypi.org/search/?q=gguf"`: curl0, HTML **Client Challenge**,
  not package results. No package name, weight file or small GGUF was discovered.

These are not empty responses and not proof that PyPI packages contain no weights.
They supply no usable authorized acquisition lead. No challenge bypass, guessed
package source, extra acquisition retry or inference attempt. **Transport closed
for the rest of this cycle.** Weights/model/hosted calls remain0.

## Human playtest gate

The next result must be **one actual human,35 minutes in the six prescribed stages,
eight-power eligible pool, manual settlement, no staging teleports**. No agent run substitutes for it.
See [playtest handoff](HUMAN_PLAYTEST.md). Recruitment and human play have not
happened in this sandbox. B1 faction simulation waits for that run's result.
Production humans, era naming and the50-call run remain unstarted.

## Verified results

Runtime `6aff26684d6bf18c241e54c0a41748d604c3ddff` is green in
[workflow48409667612](https://github.com/Abdulkadir447/Game/actions/runs/48409667612):
Godot job148681483071, Blender job148681483712.

- Python **249/0**; native creation bank **91/0** (includes the five debt-repayment
  cases, atomic failed writes, duplicates and replay); recorder **11/0** (includes
  actual1,024-event manual preparation and1,025th-event refusal).
- Funded manual scene **49/0**, including the persistent passivity/repayment
  notice on both forms. Existing pending-model internal-life scene **15/0**.
- **79 scripts checked,0 broken**. Existing atomic focus-refill fixture and
  historical failed annotations remain untouched.
- [final-engine-results.json](final-engine-results.json) retains exact summaries;
  [life-result.json](life-result.json) is the complete engine-generated manual
  report decoded losslessly from CI annotations, still explicitly an authored
  scripted reference, not a human session. Source assertions and the green native
  suite—not the shorter life report—prove6-against4 repayment and the1,024 boundary.
- Pause menu and manual form show journal usage/cap. Overflow shows an explicit
  live settlement-blocked warning; no partial-life award or silent truncation.

The updated source ZIP is built with `tools/package_android_project.py`; its
external [source-package.json](source-package.json) records the hash/integrity.
This is not an APK/EXE or bundled Python runtime. Human-playtest evidence is still
**pending**; no result file has been invented for it.
