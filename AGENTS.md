# AGENTS.md — Aether Isle repository guide for coding agents

## Skills (committed in `skills/`, restored from the pre-scrap tree)

Start at `skills/router/SKILL.md` — the master router detects the engine from
`project.godot`, reads the **pinned version first**, then loads the minimal
skill set. This project is pinned to **Godot 4.3** (`config/features` in
`project.godot`, GL Compatibility renderer, offline). v3: the earlier
4 GB RAM / 1.10 GHz floor-spec restriction was lifted by the user — full
quality rendering is the target now.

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

- Game: **Aether Isle v3** — first-person fantasy RPG, full visual rework.
  The game opens
  with a manhwa-style VR full-dive login (Solo Leveling "[ SYSTEM ]"
  blue holo + Overgeared Satisfy neural capsule), then a small beginner
  village inside a palisade; the rest of the island is monster forest.
  All game code in `scripts/game/` (31 files, preload-only, no
  `class_name`), scene root `scenes/Main.tscn`. v2 rules: 3 active
  skills + 1 passive per class, mage affinity roll (fire/water/earth/wind),
  tank parry (success keeps the skill ready, whiff = 8 s cooldown),
  hand-to-hand for every class (X), 10-slot bag with stacks of 5,
  monsters drop magic crystals keyed by (monster, rank). v3 art: baked
  PBR texture sets in `textures/` (generator: `tools/gen_textures.py`),
  6 spatial shaders in `scripts/game/shaders/`, and the procedural
  character foundry `rig.gd` (humanoid male/female builds + wolf + spider
  + weapon forge) with `appearances.gd` (look bible) and `animator.gd`
  (procedural gait/attack/breathing). Creation screen chooses male/female
  body type with a live A-pose preview; the Status window shows the
  entire body in an A-pose in a SubViewport. The old 4 GB/low-spec
  restrictions are REMOVED — shadows/ACES/glow/fog are on by default.
- Verification: `tests/*.py` logic mirrors (12 suites) +
  `godot --headless --path . -- --smoke-test` (in-engine integration test;
  CI runs both — `.github/workflows/prototype.yml`).
- Controls & systems: `docs/HOW_TO_PLAY.md`. Architecture: `docs/ARCHITECTURE.md`.
- Legacy Godot 3-era prototype relics are quarantined in `legacy_godot3/`.
- The agent-side toolkit (offline asset/audio/compression checks) lives in
  `tooling/` with its own workflow `.github/workflows/agent-tools.yml`.
