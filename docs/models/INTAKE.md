# Edenvale — supplied model intake

**Historical initial audit.** Selected models are now integrated; see
[replacement status and remaining missing files](REPLACEMENT.md). The numerical
source inventory below describes the unmodified upload, not the new working copies.

Inspected branch `arena/af0fa675-game`, uploaded commit
**`ea84f7591074111546ac52a497e27607aa1cbae1` — `Added Models`**.
The Windows path provided by the user maps to the repository's **`models/`**
directory; no access to the user's Windows filesystem was needed.

## Findings

| Item | Count |
|---|---:|
| Files under models/ | 222 |
| GLB files | 114 |
| PNG sidecar images | 108 |
| Source bytes | 182,564,355 (174.1 MiB) |
| GLBs passing header/chunk/JSON inspection | 114 |
| Models with skins and animation clips | 45 |
| Models containing images | 68 |
| Models with named color materials but no images | 45 |
| Models with a generic material needing appearance review | 1 |
| Unresolved external image/buffer references detected | 0 |
| Required glTF extensions declared | None |

This is a **read-only metadata audit**, not a visual review, full glTF validator,
Blender/Godot import or animation-deformation approval. No files were extracted
from a ZIP: the upload already contains loose GLBs and PNGs. The audit reads
pinned Git blobs one at a time so it doesn't duplicate the entire 174 MiB library
in the workspace or include it in a gameplay ZIP.

## Important texture distinction

**No PNG texture does not mean an untextured/broken asset.** Low-poly models can
use named material colors and vertex colors as their intended appearance. Of the
114 GLBs, 68 already contain image data, while 45 use named colored materials.
The latter should be visually checked before replacing their artwork. Their
material colors are stored in glTF's linear color space, so raw numerical values
are not a reliable appearance preview.

The trees and other foliage include embedded images. Many separately supplied PNGs
also repeat identical image bytes under different names; the audit records these
groups. Do not delete them or flatten filenames before import/testing: duplicate
image content does not imply duplicate geometry. No byte-identical GLBs were found.

## First rig/material candidate

**`Character Base by madtrollstudio - qbDLeTtb8K.glb`**:

- One mesh, **1,508 triangles** before instancing.
- UV coordinates present.
- No skins, joint weights or animation clips detected.
- One generic `DefaultMaterial` with gray base color, no image textures.

This is the clear candidate for original skin/clothing materials, rigging,
weighting and animation. The file's mesh needs a real visual inspection before
choosing bone placement or painting clothing/skin boundaries. UV presence alone
does not prove the existing UV layout is usable. No texture painting or rigging
has yet been done to this mesh. Keep this original untouched and put any edited
export under a separate approved game-asset path.

## Already-rigged examples — reuse rather than re-rig blindly

| File | Existing skin objects | Clips | Examples |
|---|---:|---:|---|
| `Orc.glb` | 2 | 14 | Idle, Walk, Run, Punch, Weapon, HitReact, Death |
| `Green Blob.glb` | 2 | 9 | Idle, Walk, Bite_Front, HitRecieve, Death |
| `Orc Enemy.glb` | 1 | 9 | Idle, Walk, Bite_Front, HitRecieve, Death |
| `Wizard.glb` | 2 | 9 | Idle, Walk, Bite_Front, HitRecieve, Death |

Multiple glTF skin objects are not necessarily separate independent skeletons.
Clip names carry the source prefix `CharacterArmature|`. Some names are unusual
for their displayed character (for example Bite_Front on Wizard), so inspect the
motion rather than assuming a name makes it a suitable combat clip. The models
have real joint/weight attributes; playback and deformation still need checking.
An Orc is not automatically a goblin: no filename-based species substitution
has been wired into the existing contract.

## Next integration gates

1. Preview the character base, Orc/Blob motions, and a representative textured
   tree in Blender/Godot. Check units, facing, origin, alpha cutouts and normals.
2. Preserve supplied colored materials when they look correct. Create original
   materials/textures only where needed, particularly the generic character base.
3. Rig/weight the human base after examining its pose, topology and UVs; export a
   test idle/walk before creating the full set. Existing creature rigs need review,
   not automatic replacement.
4. Normalize approved working copies and map clips deliberately to the demo's
   existing wind-up/contact/recovery gameplay timings. Do not edit the originals.
5. Integrate only a selected asset subset into `assets/`, not all 174 MiB. The current
   gameplay ZIP allowlist excludes raw `models/`; keep build-time sources out.
6. Retain Godot 4.3 until an explicit tested upgrade. The uploaded commit also
   contains a project.godot editor rewrite tagged **4.7**; that is not evidence the
   demo was upgraded or validated. This audit did not alter the engine settings.

## Rights/provenance

No license/readme accompanies the 222 model/image files in `models/`. The human
base filename credits **madtrollstudio**; this report does not assume ownership or
invent a license for it or the other assets. Before distributing derivative or
integrated assets, retain their original source/license or confirm the user has
the relevant permission. Locating and inspecting the upload is already complete;
this is not a request for the user to install any tool or re-export the library.

## Reproduce the audit here

```sh
python3 tools/audit_models.py \
  --ref ea84f7591074111546ac52a497e27607aa1cbae1
python3 -m unittest discover -s tests -p 'test_model_audit.py'
```

[Full per-model inventory](intake.json) includes source SHA-256/blob IDs, material
names/colors, skins, weighted primitives, all clip names/durations, image/URI
counts, triangle counts and duplicate-image groups. The tool never executes
source content, follows external URLs, loads editor plugins or changes agent/MCP
configuration. Seven synthetic parser/audit tests cover safe read-only handling.
