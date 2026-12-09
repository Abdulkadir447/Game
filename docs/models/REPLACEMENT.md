# Edenvale — supplied art replacement

> **Historical first upload report.** The later `dc667cce` eight-ZIP upload is
> now accessible and supplies buildings, props and the sword previously missing.
> See [current archive replacements](ARCHIVE_REPLACEMENT.md). The 13 models below
> remain active alongside nine new selected GLBs (22 total).


The active first-person village/forest demo now uses **13 curated GLB working
copies** (10,037,700 bytes total) from the user's `Added Models` upload.
Source revision: `ea84f7591074111546ac52a497e27607aa1cbae1`.

## Actually replaced

| Demo element | Supplied source / processing |
|---|---|
| Nine village residents | `Character Base by madtrollstudio - qbDLeTtb8K.glb`, normalized to 1.72 m, fitted 15-joint skin, new idle/walk/attack/hit/defeat clips and opaque skin/clothing/boot/hair materials |
| Child/elder/adult variations | Same supplied human mesh; scaled children, gray hair on elders, different tunic colors. These are not separately authored child anatomy or elder meshes. |
| First-person forearms/hands | Geometry extracted from the supplied human mesh; original triangles/normals transformed to the existing arm/wrist viewmodel rig, not rigid block hands |
| Slimes | `Green Blob.glb`, using supplied skin and Idle/Walk/Bite_Front/HitRecieve/Death motions |
| Former goblin visuals | `Orc.glb`, using supplied skin and Idle/Walk/Punch/HitReact/Death motions; accurately described as orcs on screen |
| Broadleaf trees / pines | `Tree.glb` / `Pine.glb`, meter-height fitting and simple retained trunk collision |
| Rocks / pebbles | `Rock Medium.glb` / `Pebble Round.glb` |
| Bushes / ferns / grass / mushrooms | `Bush with Flowers.glb`, `Fern.glb`, `Grass.glb`, `Mushroom.glb` |

The human is an original fitted-rig derivative of the supplied mesh, prepared with
`tools/prepare_supplied_models.py`. This uses deterministic direct glTF processing,
not a claimed Blender auto-rig or motion-capture service. Skin weights are normalized;
clips rotate multiple bones. Pose-fit/weight quality still merits iteration for
high-angle movements; this is not a promise of production-quality deformation.
The A-pose topology was inspected in a projection before fitting the skeleton.
The separate existing bpy cloud kit is not how these working copies were produced.

Colored materials count as a deliberate low-poly appearance, not a missing
texture. Existing embedded foliage textures are retained. New human colors are
material regions, **not hand-painted image textures or a claim of UV painting**.

## Explicitly not replaced yet

**No ZIP, 7z or RAR is tracked anywhere in the pushed source revision. There is
also no supplied sword or building model in that revision.**

Therefore the first-person sword, six cottages, market/well/benches, terrain,
fences, training dummy, board and shrine retain their existing authored geometry.
Spell/hit effects and the HUD are also retained. No claim is made that every
polygon in the game was replaced. The raw library has many unrelated creatures;
these are not placed randomly just to consume every uploaded file.

If ZIPs exist under `C:\\Users\\abdul\\Documents\\Game\\Game\\models` locally, Git's
existing `*.zip` ignore rule may have excluded them. Upload those archives directly
in chat, or force-add only the intended archive with `git add -f models/<file>.zip`
and push this same branch. Do not force-add the whole folder or disable all ignore
rules: that can accidentally include caches/exports. A safe archive inventory
and extraction must precede using future ZIP contents; none has been extracted now.

## What stays stable

- PC first-person, Godot **4.3 Compatibility**, no gameplay touch buttons or runtime network.
- Movement, health, wind-up/contact/recovery timing, Echo costs, healing, four encounter
  locations, contract reward and validated checkpoint rules.
- Civilian/child protection. Imported art is a child of the gameplay collision body,
  not new combat targets or a reason to change physics dimensions unpredictably.
- Original encounter IDs (`goblin_1`, `goblin_2`) remain in the journal for save
  compatibility; the visible species is now explicitly an orc, not mislabeled art.
- Older 2D/refuge source scenes and save locations remain intact.

**Edenvale** is the visible game/menu/HUD title. Godot's internal project name stays
unchanged so its existing `user://` folder and settings remain reachable. No data
migration or deletion is needed. The user's editor-saved 4.7 feature tag was restored
to the pinned 4.3 target, and accidentally device-filtered legacy key events were
made device-independent again after a regression test caught the mismatch.

## Source isolation and licensing

- Original uploaded GLBs/PNGs remain unchanged in Git under `models/`.
  A `.gdignore` keeps the entire raw library out of Godot import scanning.
- Only approved working copies under `assets/models/edenvale/` enter the clean
  gameplay ZIP. No extra 174 MiB raw library or agent tools are bundled.
- `PROVENANCE.json` records source revision, source SHA-256, working-copy SHA-256
  and whether geometry was copied, rigged/recolored or extracted.
- These supplied meshes **are not covered by the project's original-art CC0
  dedication**. Original model/texture permissions and credits are still not supplied;
  preserve that distinction before a public/commercial release. No license is invented.

## Verification

Run offline integrity/skin/packaging tests with Python/Pillow, and real Godot 4.3
integration in `.github/workflows/prototype.yml`. Tests check normalized skin weights,
valid joint indices/unit rotation quaternions, genuine bone channels, extracted-arm
winding, selected-copy provenance, package isolation, and the unchanged gameplay
loop. Real engine tests sample a skinned shoulder bone rather than passing because
an obsolete hidden block puppet still exists.

Actual rendered review captures and final run details are recorded separately in
`docs/validation/` after CI finishes. Metadata tests alone do not approve visuals.
