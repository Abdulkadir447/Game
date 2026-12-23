extends SceneTree

## Headless test for Persistence — needs Godot 4.3.
## Run: godot --headless --path . --script res://tests/test_persistence.gd

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var p: Persistence = Persistence.new()

	# Record deltas
	p.record_delta(0, "contract:01", null, "active")
	p.record_delta(0, "contract:01", "active", "completed")
	p.record_delta(1, "death", null, "(10, 0, 20)")

	assert_eq(p.get_delta_count(), 3, "three deltas recorded")
	assert_eq(p.delta_records[0].size(), 2, "chunk 0 has 2 deltas")
	assert_eq(p.delta_records[1].size(), 1, "chunk 1 has 1 delta")

	# Append events
	p.append_event("death", {"pos": Vector3(0, 0, 0)})
	p.append_event("rebirth", {"pos": Vector3(5, 0, 5)})

	assert_eq(p.get_event_count(), 2, "two events logged")
	assert_eq(p.event_log[0]["seq"], 0, "first event seq 0")
	assert_eq(p.event_log[1]["seq"], 1, "second event seq 1")

	# Budget check
	assert_eq(p.check_budget(512.0), true, "exactly at budget is OK")
	assert_eq(p.check_budget(512.1), false, "over budget fails")
	assert_eq(p.check_budget(100.0), true, "under budget passes")

	# Dirty flag
	assert_eq(p.save_dirty, false, "starts clean")
	p.record_delta(0, "test", null, "value")
	assert_eq(p.save_dirty, true, "dirty after delta")

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])
