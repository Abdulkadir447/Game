extends SceneTree

## Headless test for ChunkRegistry — needs Godot 4.3.
## Run: godot --headless --path . --script res://tests/test_chunk_registry.gd

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var reg: ChunkRegistry = ChunkRegistry.new()

	# Deterministic chunk IDs
	assert_eq(reg.get_chunk_id(0, 0), 0, "origin chunk is id 0")
	assert_eq(reg.get_chunk_id(1, 0), 1, "adjacent chunk is id 1")
	assert_eq(reg.get_chunk_id(0, 0), 0, "repeat call returns same id")
	assert_eq(reg.get_chunk_id(0, 1), 2, "different coord gets new id")
	assert_eq(reg.chunk_count(), 3, "three chunks assigned")

	# Bidirectional lookup
	var cid: int = reg.get_chunk_id(3, -2)
	assert_eq(reg.get_chunk_coord(cid), Vector2i(3, -2), "coord lookup round-trips")
	assert_eq(reg.get_chunk_coord(999), null, "unknown id returns null")

	# World ↔ chunk conversion
	assert_eq(reg.world_to_chunk(0.0, 0.0), Vector2i(0, 0), "origin maps to chunk 0,0")
	assert_eq(reg.world_to_chunk(64.0, 0.0), Vector2i(1, 0), "64m east is chunk 1,0")
	assert_eq(reg.world_to_chunk(-64.0, 0.0), Vector2i(-1, 0), "64m west is chunk -1,0")
	assert_eq(reg.chunk_to_world(0, 0), Vector3(32.0, 0.0, 32.0), "chunk 0,0 center is 32,0,32")

	# Clear resets
	reg.clear()
	assert_eq(reg.chunk_count(), 0, "clear resets count")
	assert_eq(reg.get_chunk_id(5, 5), 0, "clear restarts ids from 0")

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])
