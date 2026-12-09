# Godot tools and agent-side toolkit

Current target: **Godot 4.3 Compatibility, PC first-person, offline**. The old
2D scenes remain a fallback. Do not upgrade the engine or enable optional plugins
as a side effect of acquiring tools.

For the newly reviewed 37 repositories, exact versions, licenses and actual local
checks, see [Free agent toolkit](FREE_AGENT_TOOLKIT.md) and
[`tooling/catalog.json`](../tooling/catalog.json). No user-PC setup is required.

## Available build-time tools

- **Sculta (formerly Forma) 0.4.6:** isolated CPU/WASM prop generation, GLB and PNG
  export tested. GPL tool, not a game dependency.
- **plinkfx 0.3.0:** isolated offline WAV generation tested. MIT code / CC0 sounds.
- **meshoptimizer 1.3.0:** isolated encode/decode check passed. No new compressed
  glTF extension integration or performance improvement is claimed.
- **bpy 4.3.0:** existing cloud asset recipe; not a live Blender connection.
  See [Blender pipeline](BLENDER_PIPELINE.md).

## Existing optional addon source (disabled, not bundled in gameplay ZIP)

These predate this toolkit acquisition. Source on disk is not proof of version
compatibility, live connection or integration.

| Addon | Source version | Status |
|---|---|---|
| Phantom Camera | v0.8.2.3 | Disabled. Current first-person camera uses native Godot nodes; no plugin required. |
| Dialogic | 2.0-alpha-16 | Disabled/deferred. Existing dialogue does not depend on it. Local `_set` return-signature compatibility patch retained; no blanket 4.7.2 compatibility claim. |
| ProtonScatter | 4.2.0 source | Disabled/deferred. Historical upstream preset-scene checker warnings remain isolated from game packaging. |
| Godot MCP Enhanced | 0.41.2, `a0801fd91876` | Disabled; 4.3 unverified. Companion server not installed, no editor connection. See [status](MCP_ENHANCED.md). |

No Terrain3D, LimboAI, Voxel Tools or Effekseer native binary was installed or
activated. They need a separate, tested match for Godot minor version, renderer,
OS and architecture if a future feature justifies them. Do not download an
arbitrary latest binary or ask the user to install an editor tool unnecessarily.

## Godot facilities to use first

| External tool | Applicable project facility / boundary |
|---|---|
| Jolt Physics | Built-in Jolt begins with **Godot 4.4**. This 4.3 project retains GodotPhysics3D; a compatible extension would be a separate integration. |
| Recast | Godot navigation APIs (NavigationServer3D / NavigationAgent3D). Current simple pursuit is not a new navmesh implementation. |
| FastNoise2 | Godot FastNoiseLite can cover future procedural-noise needs. It is a **separate library**, not based on FastNoise2. |
| ozz-animation | Godot AnimationPlayer / AnimationTree and glTF pipeline; no C++ library integration needed. |
| ImGui | Godot Control nodes/debugger for UI; no native integration needed. |
| Tracy | Profile with Godot before adding native instrumentation. |

Material Maker / Pixelorama / LDtk are standalone editors, not required Godot
addons. The Forge, O3DE, Bevy and browser engines are alternative stacks, not
required downloads. Free/open-source code can still require hardware, cloud
costs, service accounts, build tools or separately licensed assets.
