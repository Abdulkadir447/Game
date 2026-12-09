# Project test runner (godot-gdscript-headless-testing skill, Pattern 1).
# Run on your PC:
#   godot --headless --path . --import
#   godot --headless --path . --script res://tests/test_runner.gd
# Exit 0 = all passed, 1 = a failure (details on stderr).
extends SceneTree

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run_tests.call_deferred()


func _run_tests() -> void:
	for t: String in ["test_main_scene_loads", "test_level_builds", "test_input_actions_exist"]:
		if not bool(call(t)):
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func test_main_scene_loads() -> bool:
	var packed: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	assert_eq(packed != null, true, "Main.tscn loads")
	return true


func test_level_builds() -> bool:
	var packed: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	if packed == null:
		return false
	var main: Node = packed.instantiate()
	root.add_child(main)
	# _ready() runs when added; groups are populated by LevelBuilder.
	assert_eq(main.get_node_or_null("Player") != null, true, "player exists")
	assert_eq(get_nodes_in_group("coin").size() >= 10, true, "coins built")
	assert_eq(get_nodes_in_group("enemy").size() >= 1, true, "enemies built")
	assert_eq(get_nodes_in_group("goal").size(), 1, "goal built")
	main.queue_free()
	return true


func test_input_actions_exist() -> bool:
	for action: String in ["move_left", "move_right", "jump", "pause_game", "restart_game"]:
		assert_eq(InputMap.has_action(action), true, "input action " + action)
	return true
