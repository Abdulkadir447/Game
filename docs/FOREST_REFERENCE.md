# Edenvale — reference-inspired village and dense woodland

> **Asset update:** after this layout was validated, upload `dc667cce` became
> accessible. Village/camp cottages, well, market, benches and sword now use the
> [selected ZIP assets](models/ARCHIVE_REPLACEMENT.md); the forest topology and
> earlier test evidence below remain applicable to the layout, not the new art.


## Source and intent

The user supplied `1083608360359610053.jpg`: an overhead image of dense woodland
cut by pale winding footpaths, a main settlement clearing, several small glades,
and a second clearing reached by branching routes. A reference copy is preserved
at `docs/reference/forest-template.jpg` for development comparison only; **it is
not shipped as a game texture or included in the gameplay ZIP**. Its copyright is
not relabeled as project CC0.

This is a **playable 3D layout adaptation**, not a pixel-perfect reproduction of
the image, a painting placed under the camera, or a promise of a full open world.
The default camera remains PC first-person. An overhead camera is used only by
the automated review capture; no player camera or controls were replaced.

Latest commits were checked before work: the newest uploaded source was the
existing supplied-model integration at `71ff378`. There were no newer archive or
building/sword model uploads at that point.

## How the reference becomes a level

- **Central village clearing:** ten cottages in several groups, well, market,
  benches, fields and branching lanes. Existing resident/contract/shrine positions
  remain usable. Sefu's route moves to the eastern fields.
- **Woodland all around the clearing:** the bounded demo footprint expands to
  160 × 196 meters, including a substantial southern wooded fringe rather than
  making the village the bottom edge of a north-only arena.
- **Curving hunt trail:** the old straight dirt strip is replaced by a sampled
  Catmull–Rom ribbon through the existing four encounter clearings.
- **Western herb loop:** a narrower side route through a quiet herb glade, reconnecting
  with the hunt trail instead of being an unrelated disconnected path.
- **Eastern loop and woodcutters' camp:** a secondary clearing with two small huts
  and log stacks, inspired by the image's smaller settlement. This is scenery and
  exploration space, **not a newly promised quest, occupied town or loot system**.
- **Outer ridge path:** an eastern route runs around a woodland mass and rejoins
  at the old pass. Signposts make the branches legible on foot.
- **Six reserved forest glades:** four combat spaces plus two quiet exploration
  clearings. Tree planting cannot overwrite these or the village meadow.
- **Finite boundary:** visible wooded slopes/edge barriers and the closed old pass.
  The outside ridges are background forms, not newly traversable mountain terrain.

The supplied human, Orc, Blob, tree and foliage working copies remain in use.
No replacement sword or building pack was found, so the previously authored
architecture and sword are retained; there is no claim that new uploaded buildings
were used. No monsters, rewards, combat reach, checkpoint format or Faith rules
were changed for the forest layout.

## Data and rendering

`assets/world/forest_layout.json` is the shared authored source for seed, bounds,
village ellipse, clearing radii, seven connected routes and a **2,600-tree hard
budget**. This is a maximum, not a promise that exactly that many are planted.

`ForestLayout` smooths paths first, then reserves their actual sampled geometry.
A jittered seeded grid adds varied tree heights/yaws and small vacancies. It does
not spawn trees indefinitely or use runtime networking. A trunk-free margin extends
at least 1.05 m beyond each trail edge, and combat clearings reserve additional space.

`DenseForest` groups the supplied tree/pine meshes into **24-meter spatial chunks**
and MultiMesh batches. Materials, textures and geometry are shared. It does not
instantiate thousands of full imported scene hierarchies. Trunk collisions use
simple cylinders grouped per chunk, not leaf-level triangle collision. Chunked
batches can be culled; a 145-meter range bounds forest draw distance in gameplay.

This is instancing/culling, **not a claim of mesh decimation, streaming, measured
memory savings, automatic navmesh generation or guaranteed 60 FPS**. The real
software-OpenGL review capture records a short rendered frame-time sample. Treat
that as this CI machine's static view, not a representative Windows-PC benchmark.
The existing simple enemy pursuit is retained; fight inside the reserved glades
rather than expecting sophisticated crowd navigation through every trunk.

## Validation and review

- Python checks verify route connectivity, data bounds/budget, original encounter
  clearings, and reference/package isolation.
- Headless Godot checks verify actual seeded planting density, regeneration
  determinism, clearings and smoothed path reservation.
- Real Godot physics checks probe tree collision and sample the forest route
  centers for obstructions, in addition to the existing demo gameplay suite.
- Actual first-person village/forest and square overhead captures are saved by
  `tests/capture_village_demo.gd`. The overhead image disables distance culling and
  HUD labels only for review; gameplay keeps its normal first-person settings.

See the current report under `docs/validation/forest-reference/` for the tested
revision, **actual** tree/batch counts, screenshots and measured CI timing. An image
that merely renders is not proof every target PC is fast enough; physical Windows
playtesting and tuning remain separate.
