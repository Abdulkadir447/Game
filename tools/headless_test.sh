#!/usr/bin/env bash
# Run on a PC with Godot 4.3, Python 3 and Pillow installed.
# Usage: GODOT=/path/to/Godot ./tools/headless_test.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOG_DIR="$(mktemp -d)"
trap 'rm -rf "$LOG_DIR"' EXIT

# Godot may return zero after a script error: scan EVERY engine invocation.
run_godot() {
  local label="$1"; shift
  local status=0
  echo "== $label =="
  "$GODOT" "$@" > "$LOG_DIR/godot.log" 2>&1 || status=$?
  cat "$LOG_DIR/godot.log"
  if [[ "$status" -ne 0 ]] || grep -qE 'SCRIPT ERROR|^ERROR:|Parse Error:' "$LOG_DIR/godot.log"; then
    echo "FAILED: $label (exit $status)"; exit 1
  fi
}

echo "== 1. Project checker (no Godot needed) =="
# Known upstream addon findings are not game-file failures. Unexpected checker
# exceptions and invocation failures must still fail the suite.
status=0
python3 skills/awesome-godot/godot-nodes-scenes/scripts/check_godot_project.py . --max-issues 0 > "$LOG_DIR/checker.log" 2>&1 || status=$?
if [[ "$status" -gt 1 ]] || ! grep -q '^Summary:' "$LOG_DIR/checker.log"; then
  cat "$LOG_DIR/checker.log"; exit 1
fi
if grep -E '^(ERROR|WARNING)' "$LOG_DIR/checker.log" | grep -v 'addons/' > "$LOG_DIR/game-issues.log"; then
  cat "$LOG_DIR/game-issues.log"; exit 1
fi
echo "No game-file checker issues (upstream addon findings filtered)."

echo "== 2. Offline asset integrity (Python/Pillow) =="
python3 -m unittest discover -s tests -p 'test_*.py'
run_godot "3. Version" --headless --version
if ! grep -qE '^4\.3\.' "$LOG_DIR/godot.log"; then
  echo "Godot 4.3 exactly is required."; exit 1
fi
run_godot "4. Import" --headless --path . --import
run_godot "5. Compile check" --headless --path . --script res://tests/check_scripts_compile.gd
run_godot "6. Project tests" --headless --path . --script res://tests/test_runner.gd
run_godot "7. Asset/terrain/audio integration" --headless --path . --script res://tests/test_assets.gd
run_godot "8. Controller test" --headless --path . --script res://tests/test_character_controller.gd -- res://scenes/Player.tscn
run_godot "9. Main scene smoke test" --headless --path . --quit-after 180 res://scenes/Main.tscn
run_godot "10. Combat room / Director / multitouch" --headless --path . --script res://tests/test_combat_room.gd
run_godot "11. Pickup / interaction / completion / migration" --headless --path . --script res://tests/test_prototype_loop.gd
run_godot "12. Preserved 2D courtyard smoke test" --headless --path . --quit-after 180 res://scenes/LifeCourtyard.tscn
run_godot "13. Pixel effect lifecycle / pause / cleanup" --headless --path . --script res://tests/test_pixel_effect.gd
run_godot "14. Deterministic life rules / save / debt" --headless --path . --script res://tests/test_life_run.gd
run_godot "15. Life courtyard touch / judgment / reincarnation" --headless --path . --script res://tests/test_life_courtyard.gd
run_godot "16. PC mouse / keyboard / scaled viewport" --headless --path . --script res://tests/test_desktop_controls.gd
run_godot "17. 3D refuge / controls / combat / reincarnation (requires display)" --path . --script res://tests/test_refuge_3d.gd
run_godot "18. Default 3D scene smoke test" --path . --script res://tests/smoke_default.gd
run_godot "19. Village / forest / animation / contract / checkpoint (requires display)" --path . --script res://tests/test_village_demo.gd
run_godot "20. Reference forest data / deterministic clearings and paths" --headless --path . --script res://tests/test_forest_layout.gd
run_godot "21. Era foundation / death-only Judge contract and permanent identity history" --headless --path . --script res://tests/test_era_foundation.gd
run_godot "22. Product A / optional academy, luck and persistent population selection" --headless --path . --script res://tests/test_product_a.gd
echo "TEST SUITE PASSED"
