# Recovering a fresh Windows editor import

The reported log came from **Godot 4.7.2**. This repository is still pinned to
**4.3**; no engine migration has been performed or verified. If 4.7.2 is now the
intended target, confirm that separately before changing the version policy.

## What the log establishes

- All seven `AudioManager` WAV preloads failed to resolve through Godot's resource
  loader. The repository files are present and pass Python PCM/WAV validation.
  A subsequent clean GitHub Actions Godot 4.3 import reproduced this bootstrap
  ordering issue. The audio autoload now keeps file paths and loads WAV streams
  at runtime, instead of preloading them during the first editor scan. The actual
  WAVs and sound playback are retained, not removed to hide errors.
- Two UID-only autoload references could not resolve. The tracked project has
  only the two path-based game autoloads below, so the local project or a plugin
  registration differs. The unknown UIDs do not identify their intended files.
- The older Dialogic name label `_set` hook lacked its unhandled-property return.
  A local compatibility patch adds an explicit `bool` signature and `return false`.
  It is still a deferred addon; patching it is not adopting Dialogic for the game.
- Missing `AudioManager` / `GameState` identifiers are consistent with failed
  autoload creation. Fix the startup/import errors first, then recheck them.
- Most listed addon UID warnings explicitly fall back to a text path. They are
  not equivalent to the fatal pathless autoload errors.
- `Task 'reimport' already exists` indicates overlapping reimport work; the log
  alone does not identify which process/plugin initiated it.
- `[MCP] Listening on port 9090` proves a local listener started, not that an MCP
  client connected or that Arena can access the computer.

## Recovery steps (on the Windows computer)

1. **Close all Godot editor/game instances** for this project. Pull this branch's
   update without discarding local changes. If Git reports a conflict, stop and
   resolve it rather than using a forced reset.
2. Back up your local `project.godot`. With a text editor, check its `[autoload]`
   section. The two game entries should be:

   ```ini
   [autoload]
   GameState="*res://autoload/game_state.gd"
   AudioManager="*res://autoload/audio_manager.gd"
   ```

   Do not guess paths for the two unknown UIDs. Inspect any additional UID-only
   entries and identify their owner; remove them only if they belong to an addon
   you are intentionally disabling. If unclear, share just the `[autoload]`
   section, **not any keys or tokens**.
3. For a clean baseline, set `[editor_plugins]` to
   `enabled=PackedStringArray()` temporarily. Do not enable Dialogic, Phantom
   Camera or ProtonScatter for this room. Keep MCP disabled during initial
   recovery to avoid editor automation triggering additional imports.
4. Move the generated `.godot` cache out of the project (not `project.godot` or
   the source assets). This preserves it instead of deleting it. For example,
   in **PowerShell at the directory containing `project.godot`**:

   ```powershell
   if (Test-Path -LiteralPath '.godot') {
       $backup = Join-Path $env:TEMP ('KanoDash-cache-' + [guid]::NewGuid().ToString('N'))
       Move-Item -LiteralPath '.godot' -Destination $backup
       Write-Host "Saved old editor cache to $backup"
   }
   ```

   This directory is import/editor data, not the room's `user://` progress save.
   Leave any per-asset `.import` sidecars alone initially; Godot can regenerate
   the missing generated cache. Do not commit generated caches or MCP keys.
5. Run **one headless import** and let it finish before opening a GUI editor.
   Set the executable path to the actual installed Godot binary; the example
   below is a placeholder, not a detected executable:

   ```powershell
   $Godot = 'C:\path\to\Godot.exe'
   & $Godot --headless --version
   & $Godot --headless --path . --editor --import 2>&1 | Tee-Object -FilePath import.log
   ```

   The supported target remains Godot 4.3. If diagnosing with 4.7.2, label that
   result accordingly; it does not validate 4.3 or approve a migration. Godot
   may return zero after script errors, so inspect the log as well as exit code.
6. Reopen the project only after import exits. If WAV errors persist, share the
   **new import log** (especially the first WAV/import failure) and confirm the
   seven `assets/audio/*.wav` files exist locally. Later identifier failures can
   be secondary. Do not hide them by removing the audio autoload.
7. Once the clean project imports, run the room. MCP activation/connection is a
   separate editor-tool check; do not re-enable every addon at once. The full
   shell test harness intentionally requires **4.3 exactly**. These recovery
   instructions do not change that requirement.

For an additional `Error at (179, 1): Not all code paths return a value`, include
**the script filename** shown in Godot's script editor or debugger. A bare line
number cannot identify a function across the project. The logged Dialogic error
was at its line 18, not line 179; do not assume they are the same error.

## Validation limits

The Dialogic patch and configuration guards are statically checked here; WAV
contents were checked with Python's standard `wave` module. No Godot binary is
available in this sandbox. No import, plugin activation, playback, remote MCP
connection or behavior on the user's computer has been verified here.

Update: the new default is `LifeCourtyard.tscn`; the old combat room remains
separately available. See `2D_PROTOTYPE.md` for current play and CI checks.
