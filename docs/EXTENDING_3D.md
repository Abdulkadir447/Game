# Going 3D with Blender (free, zero-budget)

This starter is 2D on purpose. When you're ready for 3D, you don't
need any paid generator — Blender + Godot's built-in importer is
the whole pipeline.

## 1. Model in Blender

- Low-poly is your friend: fewer polygons = faster, and it matches
  free packs like Quaternius / Kenney.
- Apply scale/rotation (`Ctrl+A`) before exporting — Godot imports
  transforms as-is, and unapplied scale is the #1 cause of
  "my model is tiny/huge" bugs.
- Keep the model's forward axis consistent (Blender: `-Z` forward
  in glTF export settings; Godot expects `-Z` forward).

## 2. Export as GLB

`File → Export → glTF 2.0 (.glb)` → drag the file into Godot's
`res://assets/` folder. Godot imports it as a `PackedScene` —
instance it like any other scene.

## 3. Rig & animate (free)

- **Mixamo** (free with an Adobe account): upload your character,
  get humanoid rig + animations as FBX/GLB, retarget in Godot with
  a `BoneMap` + `AnimationTree`.
- Or animate in Blender itself (pose mode + NLA) and export the
  clips with the model.

## 4. Textures (free, local)

- **Poly Haven** / ambientCG: download a PBR set (BaseColor,
  Normal, Roughness), assign to a `StandardMaterial3D`.
- **Material Maker**: node-based, runs locally, exports seamless
  PBR maps — no cloud, no key.

## 5. What carries over from this 2D starter

| 2D (this repo) | 3D equivalent |
|---|---|
| `CharacterBody2D` + `move_and_slide()` | `CharacterBody3D` + `move_and_slide()` |
| `Area2D` pickups | `Area3D` pickups |
| Signals (`collected`, `stomped`) | Same signals, same pattern |
| `main.gd` state machine | Same state machine |
| `audio_manager.gd` procedural SFX | Same — or drop in Kenney/Freesound files |
| `save_manager.gd` best score | Same `ConfigFile` code |

The architecture doesn't change — only the node types do.

## Free asset sources (all no-cost)

- **Models:** Quaternius, Poly Pizza, Kenney, Godot Asset Library
- **Textures/HDRIs:** Poly Haven, ambientCG
- **Audio:** Kenney Audio, Freesound (check per-sound licence),
  Soniss GDC bundles (annual, royalty-free)
- **2D:** Kenney, OpenGameArt, itch.io free packs

> Skip for now (they need paid keys or an NVIDIA GPU):
> godogen (Gemini + Tripo keys), GameFactory-3A (Tripo/Meshy),
> AstraForge (8GB+ VRAM), GenMagic (credits), ai-texture (paid).
