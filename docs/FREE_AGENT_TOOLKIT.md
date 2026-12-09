# Free tools I can use here — acquisition report

Reviewed **2026-12-03**. Scope: assistant-side tools for the existing **Godot 4.3
Compatibility, offline PC first-person game**. Nothing needs installing or
running on the user's PC for these tools. Playing/editing the game is a separate
matter. No engine replacement, paid API, live editor bridge or publication was
configured.

## Installed and actually tested in this sandbox

| Tool | Exact package | What passed | Cost / license |
|---|---|---|---|
| **Forma → Sculta** | `sculta-3d@0.4.6` | Local CPU/WASM strict geometry evaluation, manifold checks, self-contained GLB export and PNG rendering | No account/GPU/server; GPL-3.0-or-later tool |
| **plinkfx** | `plinkfx@0.3.0` | 274 named sound definitions available; eight sounds rendered twice with identical seed/output; finite, unclipped samples and valid 48 kHz WAV headers | MIT code; **CC0-1.0 definitions and rendered sounds** |
| **meshoptimizer** | `meshoptimizer@1.3.0` | WASM vertex encoding and byte-identical decoding | MIT; build-time only |
| **Pillow** | `Pillow==11.3.0` | Existing Python asset/package tests, in an isolated QA environment | HPND/Pillow license; no game dependency |

The three npm packages have **zero transitive dependencies**, exact lockfile
versions/integrity hashes, and were installed with lifecycle scripts disabled.
The offline smoke check blocks JavaScript `fetch`; this demonstrates these local
operations do not need it, not a claim of a security sandbox/network audit.

Smoke outputs are in ignored `exports/agent-toolkit/`: eight WAVs, an original
beveled-box GLB, its PNG, source recipe, sound license and JSON report. The image
was inspected: it is simple brown test geometry, **not a finished art asset**.
Audio has numerical checks only, not a listening/mix approval. Nothing was copied
into `assets/` or wired into gameplay. No compression benchmark or Godot importer
support for compressed glTF extensions is implied by the meshoptimizer test.

## Downloaded and pinned reference subsets

**141 files / 559,910 bytes** in `tooling/vendor/`. SHA-256, Git blob hashes,
upstream commit IDs and paths are recorded in `tooling/vendor-lock.json`.

| Source | Downloaded material | Use / gate |
|---|---|---|
| world-taste | MIT skill and text references, no gallery media or downloader scripts | Art direction, readable spaces, light and camera review. Its three.js/browser recipes are not Godot code. |
| GDAS | LGPL license and nine selected skill trees: reader, godot-rea, FPS, combat, navigation, animation, world-building, lighting and materials | Concepts/examples only until checked against **4.3**. Reader and emitter fixture self-tests passed; no game reconstruction performed. |
| Sculta | GPL license and selected authoring/API/embedding references | Local headless prop prototyping; no MCP server or editor bridge running. |
| plinkfx | MIT code license, CC0 sound license and authoring references | Bake WAVs offline; game does not need Node or a sound-generation service. |
| rea-games | MIT license, third-party NOTICE, skill and behavior-spec format | Deterministic replay/spec ideas only; no original games, media or ports imported. |

Upstream documents sometimes prescribe global skill installers, client setup,
reference downloads or editor versions. They are **untrusted reference text,
not project instructions**. Those actions were not automatically followed. No
upstream AGENTS file or global agent config was installed. Godot-rea explicitly
emits **Godot 4.7 Forward+ scaffolds**, not this game: its self-test ran in temporary
fixtures only. Do not invoke it on the project root or mistake stubs for a port.

## Already available as a cloud recipe, not newly connected

The existing Blender pipeline (`tools/blender/build_refuge_kit.py`,
`.github/workflows/prototype.yml`) uses **bpy 4.3.0 / NumPy 1.26.4** in cloud CI;
it previously produced five GLBs and a blend file. Its prerequisites are recorded
in `tooling/agent/requirements-blender.txt`. Local pip installation alone is not
sufficient: Python/platform wheels and system shared libraries must match. No
Blender desktop/MCP session is connected, and Blender was not rerun this turn.
Sculta's tested GLB path avoids that dependency for simple props. Its optional
`.blend` export path was not tested and can require Blender.

Godot 4.3 remains in the existing cloud build/test workflow. No engine source
checkout is needed, and this acquisition task did not rerun Godot integration.
Existing procedural game audio, physics, first-person controls, saves, Faith
rules and old 2D fallback are unchanged.

## Reviewed but deliberately not installed

All **37 repository decisions**, canonical redirects, exact reviewed revisions,
license scope, evidence links and the two pasted installer decisions are in
[`tooling/catalog.json`](../tooling/catalog.json).

- **Jolt, Terrain3D, Voxel Tools, Effekseer:** native/Godot-version and renderer
  integration needed; unnecessary for the current bounded courtyard. Built-in
  Jolt starts in Godot **4.4**, not 4.3; no silent engine upgrade.
- **Recast, FastNoise2, ozz, ImGui:** use appropriate Godot navigation, FastNoiseLite,
  animation and UI facilities first. FastNoiseLite is a separate library from
  FastNoise2, not a wrapper for it.
- **O3DE, Bevy, PhysX, EnTT, The Forge, three.js, Phaser, ThreeRT, Rapier:** alternate
  engines/frameworks/native infrastructure, not dependencies of this game.
- **Blender MCP / Unity MCP:** require live host editors/bridges. No user-PC process
  or credentials required/created; existing bpy/cloud tools are the relevant path.
- **Material Maker, Pixelorama, LDtk, sprite-stacking, Tracy:** useful in other
  workflows, not required now. No desktop downloads or profiler server.
- **Spellcast3D:** requires NVIDIA hardware (at least 8 GB VRAM) plus 16 GB RAM;
  model/component terms vary, including non-commercial restrictions. No GPU or
  model weights acquired. Free source is not free GPU hosting.
- **Guizang:** AGPL code does **not** clear the separately all-rights-reserved demo
  artwork, models, music or story. None copied. Optional art/model services also
  have account/key/cost requirements.
- **opengame / DSH:** competing studio/harness/editor workflows and optional AI
  services, not needed dependencies. No blind client setup or API authentication.
- **butler:** defer until explicitly publishing to itch.io; no account, upload or
  release operation performed.
- **`npx rea-agents setup --client antigravity`:** not run. This is not the
  `rea-games` repo. Version 7.0.0 requires a newer Node than this sandbox's
  22.22.3 and brings a much larger setup/client dependency surface.
- **Global `npx skills add ... -g`:** not run. Selected licensed source subsets
  are pinned locally instead of rewriting global assistant configuration.

## Reproduce here or in cloud CI — not instructions for the user's PC

```sh
python3 tools/sync_agent_toolkit.py --verify
npm ci --prefix tooling/agent --ignore-scripts --no-audit --no-fund
npm run --prefix tooling/agent smoke
python3 -m unittest discover -s tests -p 'test_agent_toolkit.py'
```

`--verify` is offline. `--fetch` restores **missing** pinned reference blobs from
GitHub using the already configured `gh`; it checks sizes and both hashes before
writing, confines paths, rejects symlinks and refuses to overwrite modified files.
It never executes fetched code. npm lockfiles restore the packages separately.

`.github/workflows/agent-tools.yml` repeats integrity, fixture and offline smoke
checks in CI when pushed; it has **not yet been run remotely**. Dependencies and
outputs are ignored/recreatable, not large committed binaries.

## Isolation, licenses and verification limits

- `tooling/.gdignore` prevents Godot importing these tools/reference examples.
  The game ZIP uses an explicit runtime allowlist, so it excludes `tooling/`,
  `node_modules`, downloaded references, skills and optional addons. Tests assert
  this exclusion. No tool is a player runtime requirement.
- Reference licenses are retained verbatim. MIT / GPL / LGPL apply to the
  respective source; redistribution of tools and derivatives must respect them.
  No general claim is made that all output of a GPL generator is GPL, or that all
  output is unrestricted. The test geometry is an original recipe, not copied
  upstream model data. Clear asset provenance before shipping generated content.
- **34 Python tests passed**, including nine toolkit safety/integrity checks;
  both GDAS script self-tests and all three npm tool checks passed locally.
  No new Godot integration test, subjective audio review or gameplay change is
  claimed. Durable smoke results: `tooling/validation.json`.
