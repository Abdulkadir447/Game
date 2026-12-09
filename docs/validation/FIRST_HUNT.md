# The First Hunt — tested demo build

**Validated gameplay source:** `34b0f4c6734c3b1ef0ab01daa120372182468838`.

[Full successful Godot 4.3 + Blender CI run](https://github.com/Abdulkadir447/Game/actions/runs/47963775900).

- **38 Python checks passed**, including audio provenance, package isolation and retained scenes.
- **100 village-demo engine checks passed**: villagers/age variants, articulated clips,
  movement and pause, delayed sword contact, recovery, direction/wall filtering,
  enemy tells, safe village, civilian protection, contract/reward, journal checkpoints,
  corrupt-save preservation, healing, settings and replay.
- Retained engine suites: **50 refuge**, **56 life rules**, **30 courtyard**, **37 combat**,
  **51 old gameplay loop**, **16 desktop controls**, zero pixel-effect lifecycle failures.
- Default scene smoke and actual software-OpenGL rendering succeeded.
- Existing bpy cloud prop generation also passed; these separate props are not newly
  integrated into the village. No live Blender/MCP connection is claimed.

![Actual village gameplay](demo-village.jpg)

![Actual forest gameplay](demo-forest.jpg)

These are actual Godot viewport captures, not concept art. CI saved original
1280×720 PNGs; these 640×360 JPEG review copies were resized and transported in
small annotations because direct artifact downloads are restricted in the agent
sandbox. The forest and initial village exposure were manually reviewed. Sunlight,
weapon framing and prompt contrast were adjusted after that review.

## Delivered package

`AshEcho-TheFirstHunt-Demo.zip`, **724,872 bytes**.

SHA-256: `7022db405f7fb0e4c20098eba31fa56b8b7fb635b043a4831e774b6b5e71b594`.

The filename is friendly; the historical packaging tool still uses an internal
`KanoDash-Prototype/` root directory. Import **that folder's `project.godot`** in
Godot **4.3**, wait for import, press **F5**, choose **Enter Linden Vale**.
This is **Godot source, not a standalone Windows EXE, APK or browser build**.

No physical Windows-PC playtest, subjective audio mix review, mocap/skinned-human
animation, inventory economy or open-world NPC simulation is claimed. The compact
demo uses original low-poly articulated puppets, nine residents and four authored
forest encounters. See [demo design](../DEMO_DESIGN.md) for research and honest scope.

Machine-readable record: [first-hunt.json](first-hunt.json).
