# Resolved v1 implementation evidence — 3 December 2026

## Result

**220 Python tests pass**, **200/200 reference fixtures scored**, including the
**20 formerly held historical cases**. No fixture is a language-model completion.

- Historical impact: nonpositive F gets0; certified0<F<3 gets3 once/life outside
  ordinary allowance/net-fidelity caps. Ordinary net-fidelity cap remains. Tested
  lifetime impact ceiling15, ordinary exhaustion, later acts, negative lifetime
  fidelity, three breaches, missing/fabricated world-state citations and reordered
  model assessments. Rulebook revision2 retains revision1 by its old hash.
- Retirement: one adjacent step/lower tie, no cascade, pending if selected adjacent
  retired. New independent seeded pending-luck queue logs original tier/seed/pool,
  resolves FIFO before new draws, suppresses same-era duplicates, leaves existing
  holdings unchanged, and refuses a pool with fewer than40built/tested active powers.
  Test powers are synthetic fixtures, not newly implemented game powers.
- Cutoff23December2026 covered by calendar-policy tests; production hosted gate
  never silently becomes local production authority.
- Godot creator/editor now enforces8selected traits/2048characters on new drafts;
  legacy broader drafts restore for editing, never truncated or relabelled approved.
  Five boundary/compatibility checks added to the existing engine-domain test script.

## Exact validation boundary

| Check | Current result |
|---|---|
| Complete Python suite |220passed,0failed (`unit-tests.txt`);99 prior tests+121new v1/harness/acquisition/policy tests |
| Reference suite |200matched,200scored,20historical scored,0held (`reference-engine-results.json`) |
| GDScript parser | `gdtoolkit4.3.4` parsed changed creator, panel and two domain test scripts successfully |
| Actual Godot4.3 engine/scene/render run for these edits | **Not run**; no installed engine binary. Previous linked CI remains historical evidence only |
| Fresh clean runtime source ZIP |179entries,10,511,948bytes; CRC/inclusion/quarantine checks passed (`source-package.json`) |
| PC target-hardware FPS/VRAM validation |Not performed; published hardware tiers remain targets |

Reproduce Python checks with Pillow11.3.0 available:

```
python3 -m unittest discover -s tests -p 'test_*.py'
python3 tools/run_local_judge_v1.py --reference --output .cache/resolved-reference.json
python3 tools/package_android_project.py
```

The source ZIP is `exports/KanoDash-Prototype.zip`, **not an EXE/APK or a claim of
new engine-tested gameplay**. Python Judge modules/reference bases are not secretly
runtime dependencies; the package still executes legacy Godot economics.

## Real model transport — explicitly incomplete

[Sanitized attempt record](transport-attempt.json).

1. Acquired llama.cpp source through the permitted GitHub source host, pinned to
   `2960eb2975da26f0d0b1e30cb6e09f25fe3dac0e` (`b7300`).
2. Built CPU-only `llama-server` with GNU12.2/CMake3.31.6/Ninja1.11.1.3, two build
   jobs, CUDA/CURL/tests/examples disabled. Build succeeded. Temporary binary is
   `.cache/local-judge-smoke/build/bin/llama-server`; caches are not distributed or
   persisted as project source. `--version` inherits the enclosing repository's
   Git description in this source-archive build; use the pinned source hash, not
   that incidental description, for provenance.
3. Tried a ~1.5B Q4_K_M GitHub-release mirror (candidate only, **weights not independently
   verified**). Both GitHub API and direct release download redirected to
   `release-assets.githubusercontent.com`; connection failed (EOF /curl35TLS failure).
   No weight bytes were received. Model licence/provenance and actual~1Bselection
   remain required before loading. No arbitrary mirror file is treated as trusted.
4. **No model was loaded and the requested one transport smoke did not run.**
   This is a download/network constraint, **not evidence a1Bmodel cannot fit4GB**.

| Measurement | Result |
|---|---|
| Required real transport smoke |**0/1 — blocked** |
| Real local inference requests /completions |0/0 |
| Hosted inference requests |0 |
| Model resident memory |Unmeasured |
| Model quality |No claim |
| p95 /JSON reliability |Unmeasured /unmeasured |

Do not use the200-request `--live-local` benchmark to satisfy the one-request
transport instruction. Once provenance-verified weights are available, run one
request via the default runner against llama-server using the unchanged frozen
`edenvale-judge-v1` schema. A single response, even if valid, cannot qualify quality,
p95orJSON reliability. Do not replace it with mocked HTTP or synthetic model weights.

## Asset acquisition

Seven pinned source/licence files downloaded and checksum-verified: MPFB quad base,
two Blender Studio-derived neutral mannequins, separate code/asset notices.
[Register](../../models/HUMAN_BASE_LICENSE_REGISTER.md) and
[structural audit](human-base-audit.json). Reference sources are outside runtime
assets, `.gdignore`-quarantined and excluded from the clean package.

The full primary Blender bundle was **not fetched**. No runtime body was replaced,
no original upload rights were cleared, and no animation/face/PG-costume/UV/scale
completion is asserted.

## Overall acceptance

**All A work is not complete.** [Exact matrix / remaining work](../../IMPLEMENTATION_STATUS.md).
This delivery resolves and tests the specified domain rules, tightens new creator
drafts, reconciles authority/status, and acquires verified reference bases. It does
not hide missing Godot integration, actual powers/agents/humans, the real smoke or
hosted qualification behind documentation or test-fixture counts.
