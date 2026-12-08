# Dense forest reference rebuild — validation

Tested revision: `87554a50848ae41637dd0e484be0f135418f56fa`.
Successful engine run: <https://github.com/Abdulkadir447/Game/actions/runs/48016302043>.
The prior gameplay revision `0e62d83` also passed; `87554a5` corrects only the
workflow path for publishing the already-generated overhead review frame.

## Actual engine results

- **2,014 supplied trees**, **69 spatial chunks**, **134 MultiMesh batches**.
  Batches are mesh instances, not a promise of exactly 134 GPU draw calls: meshes
  can have several material surfaces and shadows require additional passes.
- **107 village/demo checks**, including actual bone animation, creature facing,
  save/contract/combat regressions, tree trunk collision and sampled forest-path
  obstruction probes.
- **31 seeded forest-layout checks**, including density, bounds, exclusion zones,
  smoothed path reservation, instance array consistency and repeatability.
- **57 Python tests**, including six new forest data/package checks.
- **43 GDScripts compiled, 0 broken**.
- Existing suites: LifeRun 56, courtyard 30, refuge 50, desktop 16,
  older prototype loop 51, combat room 37; pixel effect lifecycle 0 failures.
- Blender prop-generation regression job also passed. The supplied trees are
  still the supplied GLBs; this job does not imply they were generated in Blender.

## Visual evidence

`village.jpg` and `forest.jpg` are actual Godot 4.3 Compatibility/OpenGL frames
rendered at 1280×720 on CI, then reduced/compressed solely for review transport.
The resident and orc closeups use that same actual-engine capture pipeline.
These are not AI-generated image mockups or offline mesh projections.

`overview.jpg` is an actual overhead Godot frame of the rebuilt level, originally
rendered at 960×960. HUD/world labels and forest distance-culling are disabled
only for this review shot. The normal game remains first-person, with its HUD
and gameplay draw-distance limit. Compare it with the development reference at
`../../reference/forest-template.jpg`: main village clearing, branching organic
paths, smaller camp clearing, dense surrounding woodland. It is a playable layout
adaptation, not a pixel-exact reproduction or a coastal-world implementation.

## Performance limitation — not a finished optimization claim

The reviewed static forest view averaged **1,122.05 ms/frame** across 40 actual
software-OpenGL rendered frames on that CI machine (roughly 0.9 FPS). That is slow.
It is **not a representative GPU benchmark** and must not be advertised as smooth
playable performance or 60 FPS. A physical Windows/GPU playtest has not been done.

The previous smaller intermediate layout (1,398 trees) measured 966.92 ms/frame
with blended foliage. The final layout has more trees and different foliage
materials, so those two measurements do **not** isolate or prove a material-change
speedup. Alpha-cutout working material copies remove glass-like leaf blending;
spatial batching shares mesh/material resources, but neither is sufficient proof
that this map meets a performance target. More profiling/LOD work may be needed.

## Scope / packaging

Runtime topology is in `assets/world/forest_layout.json`; reference rights are
not relabeled, and the original reference image is excluded from the gameplay ZIP.
No uploaded sword/buildings were found, so existing authored versions remain.
The two camp huts add exploration scenery, not a new inhabited quest hub.

`exports/Edenvale-DenseForest-Demo.zip` is the clean **Godot 4.3 source project**, not
a Windows executable or APK. Existing save paths, first-person controls and the
older 2D/refuge fallbacks remain unchanged. Raw model library, tests, development
reference image, addons, caches and credentials are not part of that source ZIP.
