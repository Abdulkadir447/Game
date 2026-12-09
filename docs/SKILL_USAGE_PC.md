# PC first-person / bpy skill usage record

This records guidance consulted for this revision, not a claim that every
installed skill, example script or recommended workflow was used.

| Skill | Applied here | Evidence / limit |
|---|---|---|
| router | Re-route for PC first-person input, UI and Blender prop pipeline | `skills/SKILLS_ACTIVE.md` v3 replaces the obsolete 2D-only gate |
| godot-gdscript | Typed 4.3-compatible callbacks and settings values | Compile suite; skill examples with 4.4+ typed dictionaries not copied |
| godot-nodes-scenes | Player owns eye camera, camera owns sword viewmodel; safe queue_free | Still one prototype controller; full scene/component split deferred |
| godot-3d-essentials | Single current camera, runtime sun/environment, Compatibility materials | Real OpenGL capture; no unsupported glow/post-effect requirement |
| godot-physics | Existing CharacterBody3D, capsule, solid courtyard, one move_and_slide per tick | Physics integration; simple enemy pursuit remains non-navmesh |
| godot-input | Physical-key actions, mouse look, gameplay unhandled input, capture/release, live binding labels | Dedicated PC actions preserve 2D bindings; no rebinding/gamepad/mobile |
| godot-camera-systems | Eye-height first-person rig, clamped pitch, no follow lag or forced bob | Automated yaw/pitch and camera-relative movement checks; feel unverified on user's PC |
| godot-ui-control | CanvasLayer, native Controls/containers, focus, settings sliders and readable binding page | Menu fit and navigation checks; limited to scaled 16:9 UI |
| godot-gdscript-headless-testing | Deferred runners, watchdog, assertions, non-zero exit and strict engine error scan | 3D uses real OpenGL under Xvfb because of dummy backend limitations |
| blender-core / scene-setup | bpy/bmesh data API; generated scene/collections; meter scale; preserve existing work | No live editor connection; installed skill's 5.x APIs avoided |
| blender-pipeline-automation / export-pipelines | Repeatable CLI, explicit overwrite, selected active-scene GLBs, separate .blend library | `tools/blender/build_refuge_kit.py`; script does not auto-install models in game |
| blender-asset-qa | Closed/manifold parts, positive volumes, non-degenerate triangles, unit scale, triangle budget and GLB re-read | Custom numerical checks, not the entire upstream QA tool or a completed visual art review |

Not used for this revision: Blender character/rigging/animation/texture/simulation
skills, 2D tilemap and sprite art workflows, paid asset generation, or optional
runtime addons. Existing 2D work is retained rather than rebuilt.
