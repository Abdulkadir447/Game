# Edenvale — eight ZIP intake and selected replacements

Source upload: **`dc667cce6f146db99720e099975117f581f26fb5` — Added the folders**.
The commit became accessible after earlier GitHub queries returned not found.
It really contains all eight archives. Earlier statements that no archives or
sword/building assets were available apply only to the older `ea84f75` upload.

## Audited all eight; imported only a small subset

| Archive | Members | Purpose / current decision |
|---|---:|---|
| Animals.undefined-glb.zip | 64 | Animal library inventoried; no new wildlife AI or pets added |
| Crystal Pack-glb.zip | 28 | Crystal props available for future magic/ruins; not scattered into this demo |
| Medieval Village Pack-glb.zip | 39 | Two cottage variants, well, market stand, bench, barrel, crate and cart selected |
| Modular Dungeons Pack-glb.zip | 27 | Dungeon pieces available; no dungeon or untested collision maze added |
| Stylized Nature MegaKit.undefined-glb.zip | 68 | Nature alternatives inventoried; current supplied forest kept rather than duplicating textures |
| Ultimate Fantasy RTS-glb.zip | 107 | Larger structures inventoried; no oversized RTS castle or new town promised |
| Ultimate Monsters Bundle-glb.zip | 45 | Future creatures inventoried; current animated slime/orc encounters retained |
| Ultimate RPG Items Bundle-glb.zip | 55 | `Sword.glb` replaces the first-person block sword |

**433 archive members** in total. Full member names, archive sizes/hashes and CRC
results: `ARCHIVE_INTAKE.json` in the repository. None of the ZIPs contains a
license/credit/readme file. Unknown rights remain unknown: these are user-supplied
assets, **not project CC0**, and need source permissions/credits before public release.
Embedded material names are not proof of a license. No external code was executed.

## What changed in the playable demo

- All **12** existing house placements now use two supplied Medieval Village cottage
  meshes: ten in the main village and two scaled-down ones at the woodcutters' camp.
- Supplied well, market stand and two benches replace procedural geometry.
- One cart, three barrels and three crates dress village/camp edges, away from
  resident routes and the hunt trail. No new inventory or loot interaction is implied.
- Supplied sword is fitted to a **0.92 m length**, with the origin at its actual
  wooden grip. It remains attached to the existing animated wrist; wind-up/contact/
  recovery, reach and damage are unchanged. There is no invented sword skeletal rig.
- Existing supplied human/arms, slime/orc animations and 2,014-tree forest remain.
- Fences, shrine, signs, terrain, training dummy, fields, UI and spell effects are
  still authored geometry/effects. Building interiors are not implemented.

## Processing and reproducibility

Only **nine** new GLB working copies under `assets/models/archive/` enter gameplay,
bringing the selected model count to 22. `PROVENANCE.json` records original archive
member and output hashes. The full ~144 MB compressed upload is not copied into
the runtime. The user's later merge brought the original ZIPs and loose models
into this branch's Git history unchanged; raw files remain isolated from import
and are not duplicated in the clean gameplay package.

Recreate locally from the pinned source objects:

```sh
git fetch origin dc667cce6f146db99720e099975117f581f26fb5
python3 tools/prepare_archive_models.py
```

The script inventories/CRC-checks all archives in memory, rejects traversal,
symlink, duplicate, encrypted or oversized entries and reads only selected member
bytes. It bakes existing positive-uniform source transforms (including Z-up to
Y-up) into positions and normals; centers/grounds and uniformly scales props in
meters; places sword origin at grip; retains triangle topology and material colors.
Architecture uses matte working materials, with restrained metallic sword surfaces.
The selected sources are material-colored, **not missing texture files**. No texture
painting or external shader is claimed. Source archives remain unchanged.

Simple authored building/prop colliders are separate from decorative meshes.
Cottage footprints stay within the previous 6.6 × 6.0 m wall footprint and retain
solid unbuilt interiors. Camp huts keep the existing 0.55 scale. No per-triangle
roof collision is created. Path/trunk physics and existing combat/save tests still
run against the actual Godot renderer.

See `docs/validation/archive-models/` in the repository for real engine captures
and the final tested revision. The forest's slow CPU/software-renderer caveat
still applies; this asset swap does not establish target-PC performance.
