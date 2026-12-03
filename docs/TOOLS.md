# Godot Tools & Addons — Install Status (15 repos researched)

Researched 2026-12-03. These are **tools/addons/libraries, not
`SKILL.md` skills** — so they install differently from `skills/`.
Godot addons go in `addons/` and are enabled in `project.godot`
under `[editor_plugins]`. GDExtension addons ship as **release zips**
containing prebuilt binaries — download those on your PC (the Arena
sandbox blocks release-asset downloads, same as the Godot binary).

## Installed into this repo (`addons/`, disabled under v2)

| Addon | Version installed | Godot req. | For this game |
|---|---|---|---|
| **Phantom Camera** (`ramokz/phantom-camera`) | v0.8.2.3 | 4.2+ ✅ (current v0.12 needs 4.4+) | Smooth follow/zoom camera for 2D+3D. **Use it:** replace/augment the `Camera2D` in `Player.tscn` with a `PhantomCamera2D`. |
| **Dialogic** (`dialogic-godot/dialogic`) | 2.0-alpha-16 | 4.2+ ✅ (current needs 4.5+) | Visual dialogue / visual novels / RPG conversations. Add a `Dialogic` node + timeline when you want NPC talk. |
| **ProtonScatter** (`HungryProton/scatter`) | 4.2.0 (main) | Godot 4 ✅ | Procedural prop scattering. **3D only** — for the 3D extension, not the current 2D level. |
| **Godot MCP Enhanced** (`wgt19861219/godot-mcp-enhanced`) | 0.41.2, pinned `a0801fd91876` | **4.3 unverified**; upstream advertises 4.5–4.7 tests | Editor MCP bridge, installed on request and left disabled. Companion server not installed. See [setup/status](MCP_ENHANCED.md). |

> ⚠️ Checker note: `check_godot_project.py` reports 8 errors inside
> `addons/proton_scatter/.../load_preset.tscn` (upstream bug: signal
> connections to dynamically-created preset buttons; Godot drops
> them harmlessly). **Game files outside `addons/` are clean (0 errors).**
> `tools/headless_test.sh` filters the checker to game files.

## 📥 Install on your PC via release zip (GDExtension — needs binaries)

Download the zip for **your Godot version + OS**, unzip into
`addons/`, enable in Project → Plugins. Match the Godot version —
a 4.6 binary will not load in 4.3.

| Tool | Repo | Release to download | Notes |
|---|---|---|---|
| **LimboAI** | `limbonaut/limboai` | Releases → `limboai+vX.Y.Z.gdextension-4.x.zip` (pick your Godot minor) | Behavior trees + state machines for enemies/NPCs. Replaces hand-written patrol AI in `enemy.gd` when you want complex brains. |
| **Terrain3D** | `TokisanGames/Terrain3D` | Releases → `Terrain3D_v1.1.0-stable.zip` (43MB) | Editable 3D terrain. **3D only** — for the 3D extension. |
| **Voxel Tools** | `Zylann/godot_voxel` | Releases → platform zip (`godot.windows.editor.x86_64.zip` etc.) | Voxel worlds (Minecraft-style). **3D only**, heavy. |
| **Effekseer** | `effekseer/EffekseerForGodot4` (the Godot 4 addon; `effekseer/Effekseer` is the upstream C++ lib) | Releases → Godot 4 zip | GPU particle VFX editor. For 2D, built-in `CPUParticles2D` (already used) covers most needs. |
| **GodotSteam** | `GodotSteam/GodotSteam` → **moved to Codeberg**: `codeberg.org/godotsteam/godotsteam` | Codeberg releases | Steam achievements/lobbies/overlay. Only needed when you actually ship on Steam. |

## 🧰 Libraries with Godot built-in equivalents (no install needed)

| Library | Repo | Godot equivalent |
|---|---|---|
| **Jolt Physics** | `jrouwe/JoltPhysics` | Godot **4.6+**: Project Settings → Physics → 3D → Physics Engine = Jolt (built-in). 2D physics is unchanged. N/A for this 4.3 2D project. |
| **Recast Navigation** | `recastnavigation/recastnavigation` | Godot `NavigationServer2D/3D` uses Recast internally. Use `NavigationAgent2D` — no install. |
| **FastNoise2** | `Auburn/FastNoise2` | Godot `FastNoiseLite` resource (based on FastNoise2) — use it directly for procedural levels. |
| **meshoptimizer** | `zeux/meshoptimizer` | Godot's mesh importer uses meshoptimizer internally for compression. No install. |
| **ozz-animation** | `guillaumeblanc/ozz-animation` | For custom engines. Godot: `AnimationPlayer` / `AnimationTree` / `BoneMap`. No install. |

## 🚫 Not installed (standalone apps / custom engines)

| Tool | Repo | Why not in this repo |
|---|---|---|
| **Material Maker** | `RodZill4/material-maker` (858MB) | Standalone Godot *app* for procedural textures, not an addon. Download separately when texturing 3D (see `docs/EXTENDING_3D.md`). |
| **The Forge** | `ConfettiFX/The-Forge` (2.4GB) | Cross-platform **custom engine framework** — replaces Godot entirely. Incompatible with a Godot project. |

## Local compatibility patch

`Dialogic` alpha-16's `Modules/Text/node_name_label.gd` now declares the `_set`
hook's `bool` signature and returns `false` for unhandled properties. This fixes
the missing return path reported by the user on Godot 4.7.2 without adopting
newer engine APIs. Dialogic remains disabled/deferred. This is a local patch to
the vendored addon, not a new upstream release or proof of engine compatibility.
See [Windows import recovery](WINDOWS_EDITOR_RECOVERY.md) for the separate WAV
and UID-only autoload errors from that log.

## Version policy

This project is pinned to **Godot 4.3**. Addon versions above were
chosen as the last releases supporting 4.3 (Phantom v0.8.2.3,
Dialogic alpha-16). Upgrading the project to 4.5+/4.6+ later unlocks
the current addon versions and built-in Jolt — do that as a separate,
tested step, not silently.
