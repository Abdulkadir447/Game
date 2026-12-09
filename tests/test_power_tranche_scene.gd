extends SceneTree
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func _run() -> void:
	var room = load("res://scenes/VillageDemo.tscn").instantiate()
	room.persistence = false
	root.add_child(room)
	for i in range(4):
		await physics_frame
	room.set_physics_process(false)
	room.choose("start_role:hero")
	room.choose("close")
	room.player.position = Vector3(-10, 0.1, 14.1)
	room.player.rotation = Vector3.ZERO
	room.look_pitch = -0.12
	room._camera_update()
	for i in range(3):
		await physics_frame
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var bench: PowerWorkbench = room.power_bench
	check(bench.runtime.owned.is_empty(), "no power fixtures leak into ordinary hero gameplay")
	var catalogue: Dictionary = PowerRuntime.catalogue()
	var unchanged: Array = room.run.journal.duplicate()
	for id: String in catalogue:
		# Explicit fixture ownership for effect tests only; production takes V1Luck holdings.
		for node: Node3D in bench.effects.get_children():
			node.hide()
		bench.runtime = PowerRuntime.new()
		bench.runtime.grant(id, int(catalogue[id]["tier"]))
		bench.selected = 0
		bench.held = true
		bench.visited_marks = [Vector3(-9, 0, 14), Vector3(-8, 0, 14)]
		var children_before: int = bench.effects.get_child_count()
		var fuel_before: int = bench.fuel
		var chalk_before: int = bench.chalk
		var temperature_before: float = bench.temperature
		var context: Dictionary = bench.context_for(room.camera, room.player, true, false)
		check(context["thin_surface"] == true, id + " actual camera ray hits prepared apparatus")
		var result: Dictionary = bench.activate(room.camera, room.player, true, false)
		check(result.get("ok") == true and bench.effects.get_child_count() == children_before + 1 and bench.last_effect["id"] == id, id + " native admission produces actual scene effect")
		if id == "wick_spark":
			check(bench.fuel == fuel_before - 1 and bench.effects.get_child(-1).get_child(0) is OmniLight3D, "wick consumes real fuel and adds working local light")
		elif id == "chalk_edge":
			check(bench.chalk == chalk_before - 1, "straightedge consumes real chalk")
		elif id == "cool_palm":
			check(bench.temperature == temperature_before - 5 and bench.temperature >= 20, "ordinary object cools five degrees, never freezes")
		elif id == "compare_lens":
			check(bench.effects.get_child(-1).get_child_count() == 2, "comparison enlarges both actual visible sample meshes")
		elif id == "sample_glint":
			check(bench.effects.get_child(-1).get_child(0).scale.x == 2.5, "glint magnifies actual visible sample mesh")
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	check(room.get_viewport().get_texture().get_image().save_png("res://demo-v1-powers.png") == OK, "actual power-bench rendered capture")
	check(Array(room.run.journal) == unchanged and room.hunt.defeated.is_empty(), "support powers neither solo hunt nor award Faith/research")
	bench.tick(31, room.camera)
	await process_frame
	check(bench.effects.get_child_count() == 0, "all temporary scene effects expire at declared finite durations")
	check(room.controls_text().contains("R —") and room.controls_text().contains("V —"), "new first-person controls documented in Settings")
	# Restore ordinary ownership before checkpoint: fixture grants are never persisted.
	bench.runtime = PowerRuntime.new()
	bench.chalk = 2
	bench.fuel = 2
	bench.temperature = 35
	var path: String = "user://test_native_powers.cfg"
	check(room.write_checkpoint(path) == OK, "ordinary game saves native power state")
	var cfg := ConfigFile.new()
	cfg.load(path)
	var before: Dictionary = bench.snapshot()
	var forged: Dictionary = cfg.get_value("demo", "v1_powers")
	forged["runtime"]["owned"] = {"compare_lens": 1}
	cfg.set_value("demo", "v1_powers", forged)
	cfg.save(path)
	var old_run = room.run
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.contains("power") and room.run == old_run and bench.snapshot() == before, "forged ownership refuses whole checkpoint atomically")
	check(FileAccess.get_file_as_bytes(path) == FileAccess.get_file_as_bytes(room.refused_save_backup), "forged ownership save backed up before any adoption")
	DirAccess.remove_absolute(path)
	await create_timer(0.3).timeout
	room.queue_free()
	for i in range(8):
		await process_frame
	print("Eight power scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
