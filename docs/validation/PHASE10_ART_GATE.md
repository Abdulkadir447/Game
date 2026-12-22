# Phase 10 — Art Gate

**Depends on:** Phase 9 complete
**Blocks:** Demo release

## Goal

Only now does anything look like anything. Materials, textures, real models, audio pass.

## Constraint

Frame time must stay within **20%** of the Phase 9 capture on the floor spec (4 GB / 1.10 GHz).

## Tasks

### 10.1 — Materials
Replace greybox flat colors with PBR materials. No material over 50 KB.

### 10.2 — Textures
Replace flat albedo with texture maps. No texture over 256 KB.

### 10.3 — Real models
Swap box/capsule placeholders with supplied GLB models from `assets/models/`.
No model over 50 KB.

### 10.4 — Audio pass
Add footstep, sword swing, ambient audio. No audio over 64 KB.

## Acceptance

| Criterion | Threshold |
|-----------|-----------|
| Frame time | Within 20% of Phase 9 capture |
| Model size | Each under 50 KB |
| Texture size | Each under 256 KB |
| Audio size | Each under 64 KB |

**Blocked by:** Godot must be fixed to run the profiler and measure frame time.
