extends SceneTree
## Smoke test (godot-gdscript-headless-testing skill):
## loads the main scene, checks the level built, quits with exit code.
## Run on your PC:
##   godot --headless --path . --script tools/headless_test.gd
## NOTE: _initialize() (not _init) — root joins the tree on frame 1.

func _initialize() -> void:
	await process_frame
	var packed: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: could not load Main.tscn")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var player: Node = main.get_node_or_null("Player")
	var coins: int = get_nodes_in_group("coin").size()
	var enemies: int = get_nodes_in_group("enemy").size()
	var goals: int = get_nodes_in_group("goal").size()
	print("player: ", player != null)
	print("coins: ", coins)
	print("enemies: ", enemies)
	print("goals: ", goals)

	if player != null and coins >= 10 and enemies >= 1 and goals == 1:
		print("HEADLESS TEST PASSED ✅")
		quit(0)
	else:
		push_error("FAIL: level did not build as expected")
		quit(1)
