# Player-readiness corrections (after accepted ce3e3bd)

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

The next result must be **one actual human, unscripted,30–40 minutes, eight powers,
manual settlement, no staging teleports**. No agent run substitutes for it.
See [playtest handoff](HUMAN_PLAYTEST.md). Recruitment and human play have not
happened in this sandbox. B1 faction simulation waits for that run's result.
Production humans, era naming and the50-call run remain unstarted.

Validation status: Python249/0 locally; native/scene CI pending for this revision.
