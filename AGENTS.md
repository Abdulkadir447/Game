# AGENTS.md — Aether Isle repository guide for coding agents

## Skills (committed in `skills/`, restored from the pre-scrap tree)

Start at `skills/router/SKILL.md` — the master router detects the engine from
`project.godot`, reads the **pinned version first**, then loads the minimal
skill set. This project is pinned to **Godot 4.3** (`config/features` in
`project.godot`, GL Compatibility renderer, offline, floor spec 4 GB RAM /
1.10 GHz CPU).

Installed skill families (see `skills/SKILLS_MANIFEST.md` for provenance,
`skills/SKILLS_ACTIVE.md` for the priority tiers):

- `skills/router/` — engine/task dispatcher (awesome-gamedev-agent-skills)
- `skills/awesome-godot/` — 16 skills incl. `godot-gdscript-headless-testing`
- `skills/gdas-godot/` — 10 skills incl. `godot-agent-vision` (screenshots/visual QA)
- `skills/blender/` — 28 Blender skills (incl. terrain/environment kits)
- `skills/fetasty/`, `skills/el4cteo-godot/`, `skills/scenario-godot/`,
  `skills/godotprompter/`, `skills/donchitos-godot/`, `skills/godogen/`

The installed skills were authored for Godot 4.7 / Blender 5.x — per the
router, **existing projects keep their pinned version**: only use APIs that
exist in Godot 4.3 (no typed dictionaries, no 4.4+ APIs).

ECC (affaan-m/ECC) additionally lives in `.claude/` — local agent tooling
only, gitignored by design, never committed.

## Project facts

- Game: **Aether Isle** — complete fantasy RPG, all game code in
  `scripts/game/` (31 files, preload-only, no `class_name`), scene root
  `scenes/Main.tscn`.
- Verification: `tests/*.py` logic mirrors (12 suites) +
  `godot --headless --path . -- --smoke-test` (in-engine integration test;
  CI runs both — `.github/workflows/prototype.yml`).
- Controls & systems: `docs/HOW_TO_PLAY.md`. Architecture: `docs/ARCHITECTURE.md`.
- Legacy Godot 3-era prototype relics are quarantined in `legacy_godot3/`.
- The agent-side toolkit (offline asset/audio/compression checks) lives in
  `tooling/` with its own workflow `.github/workflows/agent-tools.yml`.
