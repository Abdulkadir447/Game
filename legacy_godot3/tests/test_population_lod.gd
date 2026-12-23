extends SceneTree

## Headless test for PopulationLOD — needs Godot 4.3.
## Run: godot --headless --path . --script res://tests/test_population_lod.gd

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var lod: PopulationLOD = PopulationLOD.new()

	# Register 3 NPCs at different distances
	lod.register_profile("npc1", Vector3(5.0, 0.0, 5.0), [])
	lod.register_profile("npc2", Vector3(50.0, 0.0, 50.0), [])
	lod.register_profile("npc3", Vector3(200.0, 0.0, 200.0), [])

	# Player at origin
	lod.set_player_position(Vector3(0.0, 0.0, 0.0))

	assert_eq(lod.get_active_count(), 1, "only npc1 active at origin")
	assert_eq("npc1" in lod.active_npcs, true, "npc1 in active")
	assert_eq("npc2" in lod.simulated_npcs, true, "npc2 in simulated")
	assert_eq("npc3" in lod.virtual_npcs, true, "npc3 in virtual")

	# Move player away - all should become virtual
	lod.set_player_position(Vector3(500.0, 0.0, 500.0))
	assert_eq(lod.get_active_count(), 0, "no active when far away")
	assert_eq("npc1" in lod.virtual_npcs, true, "npc1 demoted to virtual")

	# Move back - npc1 should promote back to active
	lod.set_player_position(Vector3(0.0, 0.0, 0.0))
	assert_eq("npc1" in lod.active_npcs, true, "npc1 promoted back to active")

	# State preserved across demote/promote
	lod.active_npcs["npc1"]["state"]["custom"] = "data"
	lod.set_player_position(Vector3(500.0, 0.0, 500.0))
	lod.set_player_position(Vector3(0.0, 0.0, 0.0))
	assert_eq(lod.active_npcs["npc1"]["state"].has("custom"), true, "state preserved")
	assert_eq(lod.active_npcs["npc1"]["state"]["custom"], "data", "state value correct")

	# Active cap: register 10 NPCs near player
	var lod2: PopulationLOD = PopulationLOD.new()
	for i in range(10):
		lod2.register_profile("npc%d" % i, Vector3(float(i * 3), 0.0, 0.0), [])
	lod2.set_player_position(Vector3(0.0, 0.0, 0.0))
	assert_eq(lod2.get_active_count() <= 6, true, "active cap at 6")

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])
