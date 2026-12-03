# Godot MCP Enhanced addon

Installed at the user's request on 2026-12-03.

- Source: https://github.com/wgt19861219/godot-mcp-enhanced
- Pinned revision: `a0801fd918766d2e0d4faf119e54827debcc37d5`
- Addon version: **0.41.2** (`plugin.cfg`)
- Location: `addons/godot_mcp_server/`
- Status: **installed, disabled, not engine-tested**

All 36 files in the upstream `addons/godot_mcp_server/` subtree are copied
unchanged. Upstream's root `LICENSE` and `THIRD_PARTY_NOTICES.md` are included
alongside `UPSTREAM.json`, which records provenance and SHA-256 file hashes.
The upstream license is MIT with its supplied acknowledgements; the third-party
notice also discloses an unresolved license question concerning two server-side
TypeScript modules. Those modules are not part of this addon-only installation.
Keep the supplied notices when redistributing.

## Godot 4.3 compatibility is unverified

This project remains pinned to **Godot 4.3 exactly**. Upstream's English README
advertises a Godot 4.5–4.7 compatibility matrix and lists "tested 4.6+" in its
requirements. Neither establishes support for 4.3. No compatible older release
has been established here. Installation is not a claim of 4.3 compatibility.

`project.godot` retains `enabled=PackedStringArray()`. The addon has not been
enabled, instantiated or connected, and no game autoload or runtime bridge was
added. No game code, engine settings or existing addon was changed. This follows
`skills/SKILLS_ACTIVE.md` v2: newer-version guidance is not 4.3 proof, and plugins
do not own core game systems. The applied skill is `godot-nodes-scenes` for
project/plugin registration and preserving the existing scene/autoload setup.

## What is and is not installed

This is only the **Godot editor plugin**, not the companion Node.js MCP server,
its npm dependencies, GUT, a model, or an Arena connector. No installer or
upstream setup script was executed; no user/client configuration was generated.
Copying the addon does not give this Arena session editor control or bypass its
network restrictions. The gameplay remains offline and has no model calls.

For future setup on your own computer:

1. Validate this pinned addon against Godot 4.3 in a disposable project copy
   before using it in your working project. Do not silently upgrade the game.
2. Only after that validation, enable **MCP Server** under Project → Project
   Settings → Plugins. If Godot reports an error, leave it disabled and retain
   the log. Do not treat the plugin checkbox as a compatibility test result.
3. Separately install/configure the matching companion server with an
   MCP-capable client following the upstream documentation. Upstream lists
   Node.js >=18. This addon-only change has not verified the server setup or
   Android support, and it does not include companion server installation.
4. Treat it as a powerful local editing tool: the upstream WebSocket listener
   binds to `127.0.0.1`. Do not expose it through a public tunnel. The companion
   server has its own network behavior; upstream documents an update check
   (`GODOT_MCP_UPDATE_CHECK=false` disables the automatic startup check) and
   opt-in telemetry/vision features. No companion server was run here.

The phone-import ZIP generator intentionally excludes **all addons**, including
this one. To obtain this editor plugin, use this repository branch rather than
the small gameplay-only ZIP.

## Validation

- Byte-for-byte SHA-256 comparison against the pinned upstream subtree.
- License/notices checked against the source copies.
- Two upstream files retain a blank line at EOF (`command_handler.gd` and
  `commands/command_helpers.gd`); preserved for byte-identical provenance.
- Plugin entry script, local preload paths, project settings and unchanged
  gameplay files checked statically.
- Godot import, compilation, plugin activation, connection and Android behavior
  **not verified**: no Godot binary is installed in this sandbox.

The existing headless compile runner visits addon scripts too; a future 4.3
suite run can therefore expose addon incompatibilities even while the plugin is
disabled. Such failures must be reported as compatibility findings, not hidden
or counted as successful validation.
