extends SceneTree

## Headless test for ChunkStreamer — needs Godot 4.3.
## Run: godot --headless --path . --script res://tests/test_chunk_streamer.gd

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var reg: ChunkRegistry = ChunkRegistry.new()
	var streamer: ChunkStreamer = ChunkStreamer.new()
	streamer.set_registry(reg)

	# Player at origin
	streamer.set_player_position(Vector3(0.0, 0.0, 0.0))

	# Chunks within load radius (2) should be loaded
	for cx in range(-2, 3):
		for cz in range(-2, 3):
			var cid: int = reg.get_chunk_id(cx, cz)
			assert_eq(streamer.is_chunk_loaded(cid), true, "chunk (%d,%d) should be loaded" % [cx, cz])

	# Chunks outside unload radius (3) should NOT be loaded
	var far_cid: int = reg.get_chunk_id(4, 0)
	assert_eq(streamer.is_chunk_loaded(far_cid), false, "chunk outside unload radius not loaded")

	assert_eq(streamer.get_loaded_count(), 25, "5x5 grid loaded")

	# Height clamp
	streamer.set_player_position(Vector3(0.0, 500.0, 0.0))
	assert_eq(streamer.player_position.y, 200.0, "clamps to HEIGHT_CLAMP")

	streamer.set_player_position(Vector3(0.0, -50.0, 0.0))
	assert_eq(streamer.player_position.y, -10.0, "clamps to HEIGHT_FLOOR")

	# Teleport
	streamer.set_player_position(Vector3(0.0, 0.0, 0.0))
	var origin_count: int = streamer.get_loaded_count()
	streamer.teleport(Vector3(500.0, 0.0, 0.0))

	var center: Vector2i = reg.world_to_chunk(500.0, 0.0)
	for cx in range(center.x - 2, center.x + 3):
		for cz in range(center.y - 2, center.y + 3):
			var cid: int = reg.get_chunk_id(cx, cz)
			assert_eq(streamer.is_chunk_loaded(cid), true, "dest chunk (%d,%d) loaded after teleport" % [cx, cz])

	# Origin chunks unloaded
	var origin_cid: int = reg.get_chunk_id(0, 0)
	assert_eq(streamer.is_chunk_loaded(origin_cid), false, "origin chunks unloaded after teleport")

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])
