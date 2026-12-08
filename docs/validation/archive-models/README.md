# Eight-ZIP model integration — actual validation

**Source upload:** `dc667cce6f146db99720e099975117f581f26fb5` — Added the folders.
**Tested revision:** `7ea869f2aa6b87e1ac688fcab9953c8ba34cea41`.
**Successful CI:** <https://github.com/Abdulkadir447/Game/actions/runs/48023388992>.

The source commit and the user's subsequent branch merge are now available.
All original ZIP/loose-model blobs remain unchanged in Git. The working tree
isolates the raw library using the existing skip-worktree/.gdignore convention;
only selected assets enter the clean runtime package. No branch was switched or
force-pushed to integrate the user's concurrent merge.

## Inventory and selected changes

- Audited all **eight archives**, **433 members**, including CRC checks and safe
  member-path/size checks. No license/readme/credit documents were present.
- Nine prepared GLBs, **1,249,008 bytes** total: two cottages, well, market,
  bench, barrel, crate, cart and sword. Existing 13 supplied working models remain.
- Actual world placements: 12 cottages (ten village, two scaled camp huts),
  well, market, two benches, three barrels, three crates and one cart.
- The held sword is the actual supplied mesh, grounded at its wooden grip rather
  than a procedural block stand-in. It is attached to the existing wrist rig;
  blade length is 0.92 m and combat contact/recovery timings are unchanged.
- The reference-inspired 2,014-tree layout and existing animated residents,
  slimes and orcs remain. No random new animals, monsters or dungeon encounters
  were added merely because the library includes them.

See `../../models/ARCHIVE_REPLACEMENT.md` and `../../models/ARCHIVE_INTAKE.json`
for selections, exact member names/hashes and the limitations of the import.
Processing is deterministic; a second complete local generation produced identical
working-copy and provenance hashes. The supplied static material-colored models
need no invented missing image textures. Original GLB transforms were baked into
meter-scale positions/normals with handedness preserved. House footprints remain
bounded, with simple separate colliders, not ornamental roof trimeshes.

## Tests

- **64 Python checks**, including seven new archive tests: inventory, hashes,
  meter bounds/grip origin, normals/indices/materials, unsafe ZIP paths/symlinks,
  handedness and clean packaging.
- **113 village checks**, including six new actual-engine checks for supplied
  prop placements, no remaining block sword, sword dimensions/origin and cottage
  scale/collision. Existing skinned animation, save, rewards, contract, trunk/path
  physics and combat timing checks passed.
- **31 forest-layout checks**, **43 compiled GDScripts / 0 broken**.
- Regression suites: LifeRun 56, courtyard 30, refuge 50, desktop controls 16,
  older prototype loop 51, combat room 37; pixel lifecycle 0 failures.
- Separate Blender prop-generation regression job passed; it did not generate the
  user-supplied meshes and is not claimed as an auto-rigging pass on these props.

## Actual screenshots, not generated mockups

The JPEGs here were transported from **real Godot 4.3 Compatibility/OpenGL** frames:

- `village.jpg`: supplied teal-roof timber cottages, well/benches/market, held sword.
- `forest.jpg`: supplied sword and the retained dense supplied forest / slime.
- `resident.jpg`, `goblin.jpg`: retained supplied resident and orc closeups.
- `overview.jpg`: main clearing, branch loops, surrounding woodland and camp.

First-person frames were rendered at 1280×720 and overview at 960×960. Review
JPEGs are smaller and compressed for transport, not original-resolution captures.
Visual inspection confirmed the imported buildings and sword are visibly present,
the blade points upward from its grip, and the forest layout is retained.
Overhead review hides labels/HUD and disables distance-culling only for that shot.

## Performance / rights limits

The CI software renderer averaged **920.90 ms/frame over 40 static forest frames**
(about 1.1 FPS). That is slow and not a GPU/Windows gaming-PC benchmark. Differences
from earlier CI samples do not establish an optimization speedup. No promise of
smooth target-PC performance or 60 FPS is made. Physical PC playtesting/profiling
is still required; instancing and simple collision alone do not prove a frame budget.

No license was supplied for the uploaded meshes. They are excluded from the
project's CC0 dedication; confirm source permissions/credits before public release.
The generated ZIP is **Godot 4.3 source**, not EXE/APK. Raw archives, development
reference images, addons, credentials, caches, tests and build tools are excluded
from the gameplay package (the existing small documented bpy prop script remains
part of the package's established allowlist).
