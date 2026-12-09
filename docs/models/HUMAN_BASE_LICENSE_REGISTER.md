# Human-base acquisition and licence register

Reviewed **3 December 2026**. These are fetched source/reference assets, **not completed runtime characters**. Individual paths, pinned commits, byte sizes, Git blob IDs and SHA-256 checksums are in [`reference_assets/humans/manifest.json`](../../reference_assets/humans/manifest.json). Re-fetch: `python3 tools/fetch_cc0_bases.py` (GitHub CLI, cloud-side only).

## Source / licence / commercial use / attribution

| Material fetched | Source and evidence | Licence | Commercial / redistribution | Attribution | Runtime status |
|---|---|---|---|---|---|
| Blender Studio Human Base Meshes v1.4.1-derived female and male neutral mannequins, two GLBs | [Official bundle listing](https://www.blender.org/download/demo-files/#assets): “49 MB – CC0”; [pinned derivative source/licence](https://github.com/doodersrage/castcut/blob/f6b89a513ee1280d15d5927e2e8b18d85ed5c51f/public/pose-3d/LICENSE.md). Local licence: `reference_assets/humans/blender-studio-derived/LICENSE.md`. | CC0-1.0, including the derivative author's changes | Permitted under the stated dedication; not a warranty of third-party rights | Not required; voluntarily credit Blender Studio/community and Castcut derivative author | Reference only, no scene replacement |
| MPFB2/MakeHuman shared core `base.obj` | [Pinned core asset](https://github.com/makehumancommunity/mpfb2/blob/3dd4b202ab5c2f1ac47e391d89302e0258ca3803/src/mpfb/data/3dobjs/base.obj); [official split-licence statement](https://static.makehumancommunity.org/about/license.html); local `mpfb/LICENSE.ASSETS.md` and `mpfb/LICENSE.md` | CC0-1.0 **core asset** | Permitted under CC0; optional community packs are NOT covered by this verification | Not required; voluntary MakeHuman/MPFB credit | Reference only; raw anatomy is not PG-costumed game content |
| MPFB code licence notice, fetched for separation/evidence | Local `mpfb/LICENSE.CODE.md` (notice only; addon code not vendored) | GPL-3.0, not CC0 | GPL conditions apply if addon code is distributed | Preserve applicable GPL notices/source obligations | No MPFB addon or runtime code shipped |

**Primary bundle limitation:** the complete Blender Studio `.blend` ZIP has **not** been downloaded. The official listing was checked, and two separately CC0-licensed derivatives were downloaded from pinned GitHub blobs. The sandbox's allowed outbound binary-download hosts do not include Blender's download/mirror host. Do not relabel these derivatives as the original quad-editable bundle. This is partial source acquisition, not completion of the full human pipeline.

The derivative notice documents subdivision/decimation, a 19-bone auto-rig, flattened mannequin anatomy and neutral materials. That provenance is retained; it does not prove animation quality or production rig fitness.

## Actual structural audit

Machine evidence: [`human-base-audit.json`](../validation/resolved-v1/human-base-audit.json).

- Each derived GLB: 15,913 position-accessor vertices summed across body/eyes, one 19-joint skin, triangle primitives, **zero animations and zero face morph targets**. No quad-dominant source topology claim.
- MPFB OBJ: **19,158 vertices / 18,486 faces, all quads**, 21,334 UV entries. UV presence is not nonoverlap certification.
- A-pose, normalized uniform scale, nonoverlapping UVs, PG clothing, retargeting/deformation, four face blends and final `chr_[band]_[id]_[variant]` exports remain required. These are source files, so upstream names were preserved rather than falsely marking them as final exports.
- Production targets remain ≤2K textures, <40k crowd / <90k hero geometry. The vertex counts above are not a full production validation, performance benchmark or finished crowd export.

## Quarantine / runtime replacement scope

`reference_assets/.gdignore` keeps these work-in-progress sources out of Godot import. The clean package builder only includes `assets/`, `autoload/`, `scenes/`, `scripts/` and selected documents; it does **not** ship `reference_assets/` or the MPFB notices as a runtime dependency. No new dependency is installed on the user's PC.

**Runtime replacements performed: none.** Existing stylised humans, children/elders, goblins/slimes, first-person hands, forest, buildings and sword remain as they were. Their upload provenance and unverified rights are described in [REPLACEMENT](REPLACEMENT.md) and [ARCHIVE_REPLACEMENT](ARCHIVE_REPLACEMENT.md). This CC0 acquisition does not clear any old archive, creature, vegetation, building, sword, texture or animation licence.

The old assets remain usable as labelled development placeholders, but are **not cleared for public commercial distribution** by this register. A public-release rights gate still needs exact per-asset evidence or replacements. This gate does not prevent developing the verified human sources. Neither SMPL-X noncommercial assets nor Mixamo redistribution-restricted content was added.

Nine authored identities and 491 generated draft profiles are preserved. Neither three base meshes nor 500 profile records imply 500 distinct rigged people, voices, finished behaviours or trained agents.
