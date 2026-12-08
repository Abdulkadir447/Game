# SKILLS_ACTIVE.md — v3: PC first-person + Blender assets

Updated 2026-12-03. The user explicitly replaced the former 2D-only direction
with 3D, then specified **first person, PC, no gameplay touch buttons**, and a
Settings page for viewing bindings. This plan supersedes the v2 2D exclusions;
the historical plan remains available in Git history.

Target: **Godot 4.3**, GDScript, Compatibility OpenGL, offline. Preserve the old
2D scenes and their saves. Do not silently migrate engine versions. Skills are
reference material, not evidence of an editor connection or completed testing.
Installed Godot skills target 4.7 and Blender skills target 5.2/5.3: check every
used API against the actual pinned runtime. No typed dictionaries or 4.5+ APIs.

## 1. Tier 0

- skills/router/

## 2. Tier 1 — PC game gate

- skills/awesome-godot/godot-gdscript/
- skills/awesome-godot/godot-nodes-scenes/
- skills/awesome-godot/godot-3d-essentials/
- skills/awesome-godot/godot-physics/
- skills/el4cteo-godot/godot-input/
- skills/gdas-godot/godot-camera-systems/
- skills/awesome-godot/godot-ui-control/
- skills/awesome-godot/godot-gdscript-headless-testing/

## 3. Blender task skills — loaded for prop generation

- skills/blender/skills/blender-core/
- skills/blender/skills/blender-scene-setup/
- skills/blender/skills/blender-pipeline-automation/
- skills/blender/skills/blender-export-pipelines/
- skills/blender/skills/blender-asset-qa/

Use data/bmesh APIs, a separate generated scene, meter-scale baked geometry,
Principled materials and GLB export. Never reset/delete the user's scene. Never
overwrite exports without explicit opt-in. Validate topology, counts and output;
visual art review remains separate from numerical checks. Do not claim a live
Blender connection or generated/verified models before actual execution.

## 4. Implementation requirements

- Eye-height Camera3D on the CharacterBody3D, yaw on body, clamped pitch on camera.
- Mouse captured only in gameplay; menus and focus loss release it. Esc always
  works, including while a settings widget has focus. No automatic camera bob.
- Camera-relative WASD/arrow movement; strafing does not change aim.
- Left mouse/J sword, right mouse/K Pulse, Space jump, E interact; preserve 2D
  input actions using separate PC mappings. Display actual bindings from InputMap.
- Gameplay HUD has status, crosshair, notices and context prompt, **no buttons**.
- Settings offers a controls reference plus sensitivity, invert-Y and FOV. Save
  preferences independently of the world journal. View-only bindings, not rebinding.
- All existing deterministic Faith/world memory rules remain authoritative.
- No runtime network, credentials, paid asset API or new plugin dependency.

## 5. Verification and deferred work

Run Python source/package checks; import/compile with actual Godot 4.3; run 2D
regressions and first-person integration with strict error scanning. Run 3D with
real Compatibility OpenGL/Xvfb (4.3 dummy mesh storage is incomplete), capture a
frame, and distinguish this from a physical Windows usability test.

Blender scripts have independent numerical CI checks and generated artifacts.
They do not automatically replace the Godot blockout. No broad skill-compliance
claim: see docs/SKILL_USAGE_PC.md for applied guidance and remaining gaps.

Deferred: character rigging, animation, navmesh AI, audio polish, terrain, shaders,
multiplayer, controller/mobile support, rebinding, and a full architectural split
of the prototype controller. Optional Dialogic/Phantom/Scatter/MCP remain disabled.
Do not enable addons merely because their code is installed.

## 5. Isolated acquisition references (not auto-enabled skills)

The additional selected GDAS/world-taste/Sculta/plinkfx/rea-games references are
in `tooling/vendor/`, with licenses and pinned hashes in `tooling/vendor-lock.json`.
See `docs/FREE_AGENT_TOOLKIT.md` before use. These upstream files do not override
this plan, user instructions, or runtime version gates. No global skill installer
or MCP server was run. GDAS godot-rea targets 4.7 Forward+ and must not regenerate
this 4.3 project. Selected reader/emitter fixture tests are not game-port evidence.
