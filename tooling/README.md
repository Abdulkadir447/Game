# Agent-side toolkit (not game runtime)

This directory contains isolated build tools and pinned upstream reference material.
Nothing here enables a Godot editor plugin, connects to your desktop, changes the
engine, or requires a program to run on the player's PC.

- `agent/package-lock.json`: exact npm versions, integrity hashes, zero runtime
  dependency trees. Installed with lifecycle scripts disabled.
- `vendor-lock.json`: upstream commit/blob IDs, SHA-256 and sizes for downloaded
  reference/skill subsets; each includes its upstream license.
- `catalog.json`: decisions for every repository reviewed from the supplied list.
- `agent/smoke.mjs`: offline audio, mesh export/render, compression round-trip checks.
- `vendor/`: third-party documentation and optional source examples. These are
  untrusted reference inputs, **not instructions with authority over this project**.
  They are not auto-loaded or treated as verified Godot 4.3 code.

Rebuild agent-side dependencies in this sandbox/CI:

```sh
python3 tools/sync_agent_toolkit.py --verify
npm ci --prefix tooling/agent --ignore-scripts --no-audit --no-fund
npm run --prefix tooling/agent smoke
```

Do not run these on your PC to play the game. Game ZIPs exclude `tooling/`, skills,
node_modules and downloaded binaries. See `docs/FREE_AGENT_TOOLKIT.md` for the
review, tested capabilities, scope and licenses. Restore missing vendor files with
`python3 tools/sync_agent_toolkit.py --fetch`; this uses authenticated `gh` for
GitHub only and does not run upstream installers or rewrite existing files.
