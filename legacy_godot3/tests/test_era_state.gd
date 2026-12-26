extends SceneTree

## Headless test for EraState — needs Godot 4.3.
## Run: godot --headless --path . --script res://tests/test_era_state.gd

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var era: EraState = EraState.new()

	# Deterministic seed
	assert_eq(era.get_seed() > 0, true, "seed is positive")

	# Deterministic chunk rebuild
	var r1: Dictionary = era.rebuild_chunk(0, 0, 1)
	var r2: Dictionary = era.rebuild_chunk(0, 0, 1)
	assert_eq(r1["buildings"], r2["buildings"], "same inputs → same buildings")
	assert_eq(r1["era"], r2["era"], "same era")

	# Different chunks different content
	var r3: Dictionary = era.rebuild_chunk(1, 0, 1)
	assert_eq(r1 == r3, false, "different chunks differ")

	# Era overrides
	era.set_era_overrides(1, {"faction": "valemen", "species": "human"})
	assert_eq(era.get_era_overrides(1), {"faction": "valemen", "species": "human"}, "overrides stored")
	assert_eq(era.get_era_overrides(2), {}, "unknown era empty")

	# Era delta tracking
	era.record_era_delta(1, 42, "death", null, "(10, 0, 20)")
	era.record_era_delta(1, 42, "contract", null, "active")
	era.record_era_delta(2, 42, "death", null, "(30, 0, 40)")
	assert_eq(era.get_delta_count_for_era(1), 2, "era 1 has 2 deltas")
	assert_eq(era.get_delta_count_for_era(2), 1, "era 2 has 1 delta")

	# Era transition
	assert_eq(era.get_current_era(), 1, "starts at era 1")
	era.transition_era(3)
	assert_eq(era.get_current_era(), 3, "transitioned to era 3")

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])
