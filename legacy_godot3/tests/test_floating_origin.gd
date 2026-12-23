extends SceneTree

## Headless test for FloatingOrigin — needs Godot 4.3.
## Run: godot --headless --path . --script res://tests/test_floating_origin.gd

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var fo: FloatingOrigin = FloatingOrigin.new()

	# No rebase within threshold
	assert_eq(fo.maybe_rebase(Vector3(100.0, 0.0, 0.0)), false, "within threshold: no rebase")
	assert_eq(fo.maybe_rebase(Vector3(0.0, 1999.0, 0.0)), false, "1999m: no rebase")
	assert_eq(fo.rebase_count, 0, "rebase count stays 0")

	# Rebase fires beyond threshold
	assert_eq(fo.maybe_rebase(Vector3(2001.0, 0.0, 0.0)), true, "beyond threshold: rebase")
	assert_eq(fo.rebase_count, 1, "rebase count increments")
	assert_eq(fo.origin, Vector3(2001.0, 0.0, 0.0), "origin moves to player")

	# Subsequent positions near new origin don't rebase
	assert_eq(fo.maybe_rebase(Vector3(2100.0, 0.0, 0.0)), false, "near new origin: no rebase")
	assert_eq(fo.rebase_count, 1, "still only 1 rebase")

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])
