# Edenvale supplied-model build — validation

Tested code: **`5ca5de0`**. [Successful Godot 4.3 + Blender CI](https://github.com/Abdulkadir447/Game/actions/runs/48012607298).

- **51 Python checks passed**: selected-copy provenance, skin weights/joints,
  unit rotation keys, arm winding, source audit and package isolation included.
- **102 demo integration checks passed** against real Godot Compatibility rendering.
  The walk test samples the imported character's shoulder bone; no hidden block
  puppet is used to make it pass. Creature forward-axis mapping is also asserted.
- **40 GDScripts compiled, zero broken.**
- Retained life, refuge, desktop-input, old-loop, combat and effect checks passed.
- Existing separate bpy prop job also passed; it did not create these GLBs. The
  supplied-human fitted skin/clips use the deterministic glTF preparation tool.

![Actual Edenvale village with supplied residents and hands](village.jpg)

![Actual forest with supplied vegetation and slime](forest.jpg)

![Actual supplied human](resident.jpg)

![Actual supplied Orc; legacy capture filename is goblin.jpg](goblin.jpg)

These are real game viewport captures, not generated illustrations. PNG originals
were 1280×720 in CI; resized/compressed JPEG review copies were transported through
check annotations. Initial review caught hand winding, low hand placement and the
creatures' +Z front versus the controller's -Z. Those were corrected and retested.

The human is a fitted-rig derivative of the supplied A-pose mesh with new opaque
color materials, not a production mocap/retargeting claim. Hands use extracted
supplied geometry; the sword remains the original because its replacement wasn't
uploaded. Buildings are also unchanged. [Exact scope and missing ZIP instructions](../../models/REPLACEMENT.md).

## Delivered package

**`Edenvale-SuppliedModels-Demo.zip`** — **9,992,889 bytes**.

SHA-256: `eb231d0e273238aee3ea9703f8f881e5403dd9730c9b1a8300ec3bf9415d0f5b`.

Extract into a fresh directory and import `KanoDash-Prototype/project.godot` in
**Godot 4.3**, wait for import, then F5. The internal folder name is historical;
the game window/menu/HUD are Edenvale. This is **Godot source, not an EXE/APK/web
build**. No Blender/Node/API setup is needed to play in Godot.

The original 174 MiB model library, tool dependencies and optional editor addons
are excluded. Only 13 selected working GLBs are bundled. Original model licensing
has not been supplied and is not invented by this project. No physical Windows-PC
playtest, subjective audio mix approval or fully production-polished deformation
is claimed. See [machine-readable results](report.json).
