# UI Analysis — Aether Isle v3 (read 2026-12-25)

Complete read of every UI screen in `scripts/game/` (~3,700 lines, 11 files).
This is the code that the "interface looks trashy" concern points at, and the
baseline for the upcoming UI overhaul. Findings are cross-referenced against
the Godot UI skills in `skills/el4cteo-godot/godot-ui`,
`skills/awesome-godot/godot-ui-control` and `skills/el4cteo-godot/godot-game-feel`.

## Structure — what exists

| File | Lines | Role |
|---|---|---|
| `ui_theme.gd` | 152 | Palette + StyleBox factory (`panel_box`, `holo_box`, `button`, `bar`, `boxed_label`, `dimmer`). Dark purple-black `PANEL_BG(0.075,0.062,0.1)`, gold `GOLD(0.847,0.71,0.42)`, cyan `CYAN(0.45,0.85,1.0)` for VR login. |
| `ui_root.gd` | 267 | `CanvasLayer` (layer 10) owning all screens + input routing. Screen state machine, world pause behind overlays, mouse capture (CAPTURED in play / VISIBLE in menus). |
| `hud.gd` | 397 | In-game HUD: HP/MP/STAM bars, XP bar, gold+clock, minimap, quest tracker, crosshair, hotbar (6 slots + 3 potions), prompt, area title, toasts, boss bar, damage flash. Custom `MinimapView._draw()`. |
| `menus.gd` | 1018 | VR boot login (typing terminal + progress + `[SYSTEM]` welcome), main menu, character creation (name/age/body/skin/hair/style/class + live 3D SubViewport preview), mage affinity roll, settings, pause, death, victory. |
| `status_screen.gd` | 585 | Status window: double gold frame, identity column, 7-axis radar (`RadarChart._draw()`), full-body A-pose SubViewport (drag to rotate), combat numbers, ATTRIBUTES/POTENTIAL/EQUIPMENT tabs. |
| `inventory_screen.gd` | 275 | 5×2 slot grid, quest pouch, detail pane (use/equip/drop), footer. |
| `dialogue_ui.gd` | 281 | Dialogue panel + typewriter text + choices; quest flows, shop/smith/temple/inn/trainer services. |
| `map_ui.gd` | 151 | Island map canvas, landmarks, player, waystones, fast-travel list. Custom `MapCanvas._draw()`. |
| `quest_log_ui.gd` | 178 | Quest journal: Active/Completed tabs, ItemList, objectives + rewards. |
| `shop_ui.gd` | 163 | Buy/sell panel (for-sale + belongings lists), merchant + smith modes. |
| `buildings.gd` | 532 | Village buildings / NPC placement (not a screen, but builds interactive nodes). |

## Screens inventory

1. **Boot / VR login** — black void, typing `AETHER OS` terminal, ProgressBar,
   `[ SYSTEM ]` holographic welcome, Enter button. Skip on any key/click.
2. **Main menu** — title, `[ SYSTEM ]` line, New Game / Continue / Settings / Quit.
3. **Character creation** — identity row, MALE/FEMALE body, skin swatches,
   hair colour swatches, hair styles, 3×2 class cards, live 3D A-pose preview
   (SubViewport), detail panel, Begin / Back. Mage affinity roll overlay.
4. **Settings** — render scale, view distance, shadows, fps cap, music/sfx
   volume, mouse sensitivity. Apply & Back.
5. **HUD** — bars, minimap, quest tracker, hotbar, prompt, boss bar, toasts.
6. **Status** — radar + body + tabs.
7. **Inventory** — 10-slot grid + detail.
8. **Dialogue** — typewriter + choices.
9. **Map** — canvas + fast travel.
10. **Quest log** — list + detail.
11. **Shop** — buy/sell.
12. **Pause / Death / Victory** — overlay menus.

## Diagnosis — why it reads as "trashy" (code evidence)

These are the concrete, fixable issues. Each is grounded in the code above and
matches a rule from the UI skills.

1. **Everything is absolute positioning on a fixed 1280×720 canvas.** Every
   screen sets `position = Vector2.ZERO; size = Vector2(1280, 720)` and lays
   children out with hardcoded `position`/`size` (e.g. HUD bars at `(18,618)`,
   minimap at `(1120,36)`, hotbar slots at `(428 + i*72, 648)`). `ui_theme.gd`
   even documents "All screens use absolute positioning on the fixed 1280x720
   canvas". The skills are explicit: *use Containers to do layout, set size
   flags, anchor top-level panels*. Absolute layout cannot adapt to window
   size and is the #1 reason a UI feels rigid and cheap.

2. **No `Theme` resource — every control is a pile of per-node overrides.**
   Controls are built by `Theme2.button()` / `Theme2.label()` calling
   `add_theme_*_override` individually. The skills recommend *one `Theme`
   resource* set project-wide, with `theme_type_variation` for variants,
   rather than scattered overrides.

3. **No focus navigation at all.** No `focus_mode = FOCUS_ALL`, no
   `grab_focus()`, no `focus_neighbor_*`. The skills require every interactive
   control to be navigable by keyboard/gamepad — currently only mouse works,
   and there is no visible focus outline.

4. **No UI juice / feedback.** No hover/press transforms, no tweened button
   feedback, no animated bar fills. `godot-game-feel` covers UI juice (press
   0.92 scale, hover 1.05, offset transforms). The HUD is entirely static.

5. **Bars are plain `ColorRect`s with no polish.** `Theme2.bar()` builds a flat
   `ColorRect` fill with no glow, no smooth fill animation, no border depth.
   `set_bar()` just sets `size`. Reads as flat rectangles.

6. **Flat palette, no elevation hierarchy.** Panels are near-identical
   purple-black; there is no visual hierarchy between a modal overlay, a panel
   and a button. No gradients, no depth, no shadow on most surfaces (the
   status window's `gold_frame` has a shadow, but the HUD and most screens do
   not).

7. **No accessibility.** No `accessibility_name`, no screen-reader support,
   which the skills list as required (4.5+ AccessKit).

8. **Inner-class scope smell.** `RadarChart`, `MapCanvas` and `MinimapView` are
   inner classes that must repeat `preload(...)` because inner classes don't
   see outer scope. Works, but signals the screens weren't refactored into
   separate files/scenes.

## What is already good (keep)

- **Coherent manhwa VRMMO identity** — gold + cyan + dark panel palette is
  intentional and matches the Solo Leveling / Overgeared login references.
- **The VR boot sequence** is genuinely atmospheric (typewriter terminal,
  `[ SYSTEM ]` window, progress bar). This is the strongest screen.
- **Live 3D A-pose preview** in creation and status is a real differentiator.
- **All game systems are wired** — every screen is functional (bars update per
  frame, hotbar shows cooldowns, inventory/shop/quests all work). The logic
  is solid; only the presentation layer is the problem.
- **Screen state machine + input routing** in `ui_root.gd` is clean and
  correct (pause, mouse capture, Esc handling).

## Overhaul plan (when approved)

1. **Introduce a real `Theme` resource** + convert `ui_theme.gd` helpers to
   use it; add `theme_type_variation` for button/danger/variant states.
2. **Re-layout with Containers** — anchor panels to edges, use
   `MarginContainer`/`VBoxContainer`/`GridContainer` + size flags instead of
   absolute coordinates. Keep the 1280×720 design canvas but let it stretch.
3. **Add focus navigation** — `focus_mode = FOCUS_ALL`, `grab_focus()` on
   open, visible focus outlines, Esc/arrows work everywhere.
4. **Add UI juice** from `godot-game-feel` — tweened button press/hover,
   animated bar fills, toast entry/exit animations.
5. **Elevate the palette** — depth/elevation tiers, gradient panels, glow on
   key elements (bars, buttons, the `[ SYSTEM ]` windows), keep the gold/cyan
   identity.
6. **Score every screen with `godot-agent-vision`** (Taste Receptor Atlas) to
   rank and verify the fixes numerically rather than by vibe.

## Monster reference images (received this turn)

13 images profiled by colour/brightness/saturation (no vision in this session).
They fall into the same character/monster-concept group as before: portrait
aspect, skin-tone / tan / grey-brown palettes (e.g. `4ba813fc`, `a1660ecd`,
`292485ac`, `b57f2f36`, `d1b89394`, `f77a266e`, `5f7d197c`), plus dark
vivid-blue mood shots (`2535c9da`, `fb771872`) and grey/muted UI-like
references (`21e2e5b4`, `936e52f1`, `6871c959`, `f8b17e15`, `431e1f0f`).
These are the references for the **monster build** task, to be added via the
`rig.gd` procedural foundry + **Sculta** (verified working, `npx -y sculta-3d`)
for hard body geometry.
