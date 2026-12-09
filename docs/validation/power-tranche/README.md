> **Historical evidence:** This records the accepted item1 revision only. Its body-scoped pending wording is superseded: pending is now player-scoped across death, capped at three rolled grants; owed unrolled requests persist FIFO. Eight replaces only playtest admission, not the forty-power launch minimum. Items2–4 and current evidence are in [the creation block](../creation-block/README.md).

# Native eight-power tranche and refused-save validation

**Runtime revision:** `f89ee42f221c20e19d4829b9a085b2a7063a06c8`.
**Full workflow:** https://github.com/Abdulkadir447/Game/actions/runs/48322700110

- Godot job **148369261984**: success, exact Godot4.3 import/compile,
  native and software-OpenGL scene checks, renderer captures and source ZIP.
- Blender regression job **148369262851**: success. Existing prop-kit validation,
  not production-human work.
- **423 power-domain checks**, including300 fixed-seed production-pool draws;
  **29 actual rendered power-scene checks**.
- Existing native v1 runtime **53/0**; integrated v1 scene **48/0**.
- **70 scripts compile, zero broken**. Existing regression suites also pass.
- Python **221/221**, locally and in CI. `python-tests.log` is the local run.

`final-engine-results.json` records job URLs/status and the actual CI summary.
The initial two failed runs are preserved separately:

1. `48319248738`, `b913fbb`: eight JSON roundtrip atomicity assertions compared
   nested numeric variants instead of their canonical representation; actual
   refusal and atomicity were subsequently split and both pass. Power-scene
   immediate teardown also leaked two generated GL label textures.
2. `48320175101`, `176dafd`: all415 power checks and29 scene checks passed;
   the optional-field test attempted to erase an already absent optional key,
   emitting a Godot error. The fixture now checks presence before erasing it.

Later hardening adds malformed-context rejection, finite replay clocks,
explicit pre-activation cost/limitation UI, body-reset cleanup, and a hash-verified
backup required even before an explicit Replay replacement. All are in the final
validated runtime. No failed run is presented as a successful delivery.

## Actual images (not generated artwork)

- `v1-powers.jpg`: decoded from9 final-job annotation chunks. Actual first-person
  renderer at the village apparatus, with two enlarged real sample meshes and
  their distinct visible markings. This developer effect test explicitly grants
  fixture ownership to exercise all eight effects; production hero selection
  does not receive these fixtures. Tests verify no fixture grants persist.
- `v1-luck.jpg`: decoded from10 final-job chunks. Actual extra-role draw awards
  sample glint at T1; HUD shows focus and the scrollable receipt menu declares
  effect, persistent limitation, cost, cooldown and scene-use cap before activation.

Both images were opened and visually inspected. The earlier sample capture
clipped the enlarged samples; corrected placement/front-facing markings are in
this final capture. Full1280×720 PNGs and engine logs remain in the workflow
artifact. The committed JPEGs are review-sized derivatives, not performance data.
Software-OpenGL cloud timings are not target-hardware FPS evidence.

## Acceptance coverage

- Six T1/ two T2 native support powers, real target-admission/effects and saved
  focus/cooldown/use counts. Exact-tier ownership; T2 implementations never
  appear in T1 candidate lists or accept T1 grants. No free research, Faith,
  encounter completion, damage or living targets.
- Other proposal catalogue rows remain ineligible. Eight published implementations
  replace the forty-power admission gate; T3 and exhausted buckets stay pending.
- Once/body admission and immutable original draw receipts remain intact. The
  explicit pending cap3/body does not invent repeated free draws; current maximum
  is already one. FIFO/replay/no-era-duplicate/retirement regression tests pass.
- Refused checkpoint copied before ConfigFile parsing. Stamp/reason/path displayed;
  direct write blocked; absent/deleted backup must be re-secured before Replay.
  Refusal backup compared byte-for-byte with the original. Required metadata
  removal fails; valid feature stamp with absent optional fields loads.
- Added historical regression: first certified low-F historical act gets floor3;
  second historical act has ordinary candidate1, not another floor; after later
  breaches make net fidelity negative, the second act settles to0, while only
  the once/life floor3 remains.

## Explicitly not completed in this tranche

Rules-only semantic review/default/source receipts, the shared quote/atomic
creation commit, and the prescribed HF→Ollama→ModelScope acquisition/one real
transport smoke remain the next ordered blocks. No inference is claimed, and no
model-acquisition failure is inferred from the unrelated local Godot download
failure. Hosted calls remain0. No production humans, era naming or B1 work began.
This is not all-A completion or approval for external playtesting before those
remaining blocks land.
