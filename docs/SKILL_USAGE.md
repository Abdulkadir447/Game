# Skill & Tool Audit — what actually runs in this sandbox

Audited 2026-12-25. The sandbox has **no Blender binary and no Godot binary**,
and outbound network is restricted to `github.com`, `registry.npmjs.org`,
`pypi.org`, `files.pythonhosted.org`. This file records, per installed skill
family, whether it can actually be *executed* here or only its *algorithms*
ported, and which skills apply to UI/UX, characters, monsters and environment.

## 1. ECC — is it a UI/UX manager?

**No.** ECC is `affaan-m/ECC`, "The agent harness performance optimization
system … for Claude Code, Codex, Opencode, Cursor and beyond." It is **agent
tooling** (skills/instincts/memory/security for the coding agent itself), not
a game or UI framework. It lives in `.claude/`, is gitignored by design, and
is not present in this workspace. It ships no UI manager and no game-UI skill.
The "trashy interface" is the **game's own UI** in `scripts/game/ui_theme.gd`
+ `ui_root.gd` + `menus.gd` — a UI problem to fix with Godot UI skills, not an
ECC problem.

## 2. What the attached reference images are (programmatic colour profile)

This session has no vision, so images were profiled by colour/brightness/
saturation statistics rather than viewed. The 15 attachments fall into four
groups; each maps to skills below.

| Group | Evidence | Likely content |
|---|---|---|
| Game screenshots | `Screenshot_20261203-030629.png` (720×1440, dark, vivid blue), `Screenshot_20261216-173039.png` (720×1440, dark, green-tinted) | Existing game capture / target look |
| UI mockups | `936e52f1…`, `f8b17e15…`, `21e2e5b4…`, `6871c959…` (square/landscape, near-grey, low saturation, white+grey palette) | Interface / HUD reference art |
| Character & monster concepts | `4ba813fc…`, `a1660ecd…`, `292485ac…`, `b57f2f36…`, `d1b89394…`, `f77a266e…`, `5f7d197c…` (portrait, skin-tone / tan / grey-brown in palette) | Body/monster silhouettes & armour refs |
| Environment & mood | `1083608360359610053.jpg` (vivid green), `2535c9da…`, `fb771872…` (dark vivid blue), `431e1f0f…` (brown landscape) | Terrain, lighting, night/mage mood |

The user will add monster reference images in a follow-up; they belong to the
character/monster concept group.

## 3. Skills that run with **zero external requirements**

These are pure reference/knowledge skills — no binary, no key, no network.
They are authoritative for **Godot 4.3** (the router keeps the project pinned;
4.4+-only APIs such as typed dictionaries are avoided).

**UI / UX (directly answers "the interface looks trashy")**
- `skills/el4cteo-godot/godot-ui` — Control nodes, Containers, Themes, focus
  navigation, HUD over 3D, world-space UI. **Primary UI reference.**
- `skills/awesome-godot/godot-ui-control` — anchors, size flags, StyleBox,
  stretch settings, headless layout check.
- `skills/fetasty/godot/references/modules/ui.md` — current-API lookup.
- `skills/el4cteo-godot/godot-game-feel` — UI juice/feedback (press/hover
  transforms, damage numbers) so the UI feels alive, not flat.

**Game systems & architecture**
- `skills/el4cteo-godot/godot-architecture`, `godot-gdscript`, `godot-input`,
  `godot-testing-debug`
- `skills/awesome-godot/godot-gdscript`, `godot-nodes-scenes`,
  `godot-3d-essentials`, `godot-physics`, `godot-signals-groups`,
  `godot-resources`, `godot-shaders`, `godot-audio`, `godot-tilemap`
- `skills/gdas-godot/godot-gdscript-mastery`, `godot-autoload-architecture`,
  `godot-camera-systems`, `godot-audio-systems`, `godot-game-loop-collection`,
  `godot-debugging-profiling`
- `skills/scenario-godot/*` (architecture, audio, gameplay)
- `skills/router/` — the master dispatcher; start here.

## 4. Skills/tools that run with a small install (pypi/npmjs allowed)

| Tool | Skill | How it runs | Verified |
|---|---|---|---|
| **godot-agent-vision** | `skills/gdas-godot/godot-agent-vision` | `pip install pillow mss` (both already installable; `mss` installed) | ✅ |
| **Sculta** | `tooling/vendor/sculta` | `npx -y sculta-3d eval …` — pure-Rust WASM, no GPU, exports `.glb`/`.png` | ✅ ran, 35 ms |
| **plinkfx** | `tooling/vendor/plinkfx` | `npx -y plinkfx` — sound effects as code, no AI, no network | ✅ ran |

**godot-agent-vision** is the key UI/UX addition: it is a host-side screenshot
+ **Taste Receptor Atlas (~237 receptors × 0–2)** covering hierarchy,
contrast, typography, affordance, space, colour, icon, composition, light/FX,
motion-tells, anti-slop and originality. It scores UI screenshots numerically
so "looks trashy" becomes a ranked, fixable list instead of vibes. It does
**not** ship a game Autoload and must not leave `.gdskills/` committed.

**Sculta** generates watertight 3D meshes from a compact pipe language
(`box`, `sphere`, `revolve`, `loft`, `tube`, `gear`, …) and exports GLB —
directly usable for monster/prop geometry without Blender.

## 5. Skills that **cannot run here** (external requirement)

| Skill family | Requirement | Possible here? |
|---|---|---|
| `skills/blender/*` (28 skills) | Blender binary + `bpy` | ❌ No Blender. **Algorithms may be ported** to GDScript (this is how the terrain skill was used — `terrain.py` algorithms ported to `world_gen.gd`). |
| `skills/godogen` asset stage | Gemini + Tripo API keys | ❌ No keys. Code/scene/test parts work without them. |
| `tooling/vendor/world-taste`, `sculta`(MCP mode) | Blender bridge / MCP server | MCP mode ❌; WASM CLI mode ✅ (see above) |
| `tooling/vendor/rea-games` | reverse-engineering harness | Reference only; needs the target game artifacts. |

## 6. Recommendation

1. **UI overhaul** — use `godot-ui`, `godot-ui-control`, `godot-game-feel` for
   the redesign, and `godot-agent-vision` to score every screen and produce a
   ranked fix list. This is the direct answer to "the interface is trashy".
2. **Monsters** — once monster reference images arrive, build them in the
   existing `rig.gd` procedural foundry, using **Sculta** to generate hard
   body geometry (helmets, armour plates, claws, fangs) as GLB that the
   foundry can instance; use `blender-hardsurface-modeling`/`blender-sculpting`
   *algorithms* as guidance (ported, not executed).
3. **Environment** — keep porting `blender-environment-kits` algorithms (as
   already done for terrain); they need no Blender at runtime.
