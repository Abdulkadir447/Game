# Extending the current first-person 3D game

The default game is already **3D, first-person PC**, using Godot 4.3 Compatibility.
Old 2D scenes are retained as fallbacks, not the current development target.
No new desktop editor, paid generator or runtime service is necessary.

## Assistant-side asset paths

1. **Simple hard-surface props:** isolated Sculta CPU/WASM tool. GLB/PNG export
   smoke-tested; examples and limits in [Free agent toolkit](FREE_AGENT_TOOLKIT.md).
2. **Detailed props / Blender authoring:** existing
   `tools/blender/build_refuge_kit.py` cloud bpy recipe. See
   [Blender pipeline](BLENDER_PIPELINE.md). A Blender MCP connection is not needed.
3. **Sound:** bake deterministic plinkfx WAV files here; code MIT, sounds CC0.
   Do not add Node, a web service or account requirements to the game.
4. **Characters/animation:** use Blender/glTF and Godot AnimationPlayer/AnimationTree
   when required. No new rig, animation set or retargeting has been implemented.

## Asset integration checklist (separate from tool installation)

- Use original or explicitly licensed source. A repository's code license does
  not automatically license demo artwork or model weights. Retain provenance.
- Work in a generated asset directory, never overwrite an authored scene blindly.
- Keep meter scale, applied transforms, simple materials, and a consistent glTF
  coordinate conversion. Validate orientation using the actual Godot 4.3 import.
- Check topology, triangle counts, normals, collision shape and readability from
  the eye-height first-person camera. Export success is not visual approval.
- Copy approved assets to `assets/` deliberately and rerun real engine tests.
  Current toolkit smoke assets are **not** integrated into gameplay.
- Do not change input, saves, NPC memory, Faith rules, zero-budget/offline behavior,
  renderer or engine version while replacing a prop.

[3D prototype](3D_PROTOTYPE.md) documents the existing courtyard and controls.
[Tools](TOOLS.md) distinguishes build-time tools from disabled optional addons.
