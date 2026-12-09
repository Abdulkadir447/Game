extends SceneTree
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + message)


func _run() -> void:
	var packed: PackedScene = load("res://scenes/VillageDemo.tscn")
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	for _i in range(3):
		await physics_frame
	room.set_physics_process(false)
	check(room.has_node("AcademyExterior"), "simulation preserves optional academy")
	var day: int = room.simulation.current_day()
	room._tick_simulation(20)
	check(room.simulation.current_day() == day, "paused menu does not advance world")
	room.choose("start_role:extra")
	room.close_menu()
	room.player.position = room.POINTS["Workshop"]
	check(room.nearest() == "Workshop", "workshop is reachable through normal E interaction")
	room.use_nearest()
	check(room.paused and room.title.text.contains("WORKSHOP"), "workshop exposes material-selection interaction")
	room.choose("sim_first:crystal")
	room.choose("sim_second:crystal")
	room.choose("sim_method:attune")
	check(room.simulation.status()["findings"].has("crystal+crystal/attune"), "actual UI performs resource-consuming experiment")
	check(room.run.score == 0, "manual experiment grants no invented Faith")
	room._tick_simulation(20)
	check(room.simulation.current_day() == 1, "active play advances NPC simulation at fixed step")
	check(room.ambush_director.status()["active"], "player's adopted invention activates prototype tactical pressure")
	check(room.simulation.status()["era_id"] == "primordial", "world stays in same era while player alive")
	room.ambush_director.tick(7)
	var path: String = "user://TEST_world_simulation_scene.cfg"
	check(room.write_checkpoint(path) == OK, "world and active pressure saved with legacy journals")
	var expected: Dictionary = room.simulation.snapshot()
	room.simulation = WorldSimulation.new(400)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.simulation.snapshot() == expected, "checkpoint restores exact simulated history")
	check(room.ambush_director.status()["active"] and room.ambush_director.status()["elapsed"] == 7, "active pressure target/clock persist without reset exploit")
	room.player.position = room.POINTS["Fieldwork"]
	room.choose("sim_gather:food")
	check(room.simulation.events().back()["kind"] == "gather", "fieldwork UI changes actual stock")
	room.player.position = Vector3(0, 0, 14)
	var before: Dictionary = room.simulation.snapshot()
	room.choose("sim_gather:food")
	check(room.simulation.snapshot() == before, "remote fieldwork menu injection cannot gather")
	room.close_menu()
	for _i in range(12):
		room._tick_simulation(20)
	check(room._simulation_visuals.size() > 0, "resource-funded new communities create actual 3D shelters")
	check(room.world_builder.layout.tree_positions.size() == 1999, "simulation does not remove authored dense forest")
	room._show_world_report()
	check(room.story.text.contains("Human power") and room.story.text.contains("PROTOTYPE"), "chronicle shows real state and prototype label")
	room.player.position = Vector3(0, 0.1, 14)
	room.player.rotation = Vector3.ZERO
	room._camera_update()
	room._update_hud()
	# Keep the real GL window entirely on the Xvfb desktop before readback;
	# off-desktop back-buffer pixels are undefined on some software drivers.
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	for _frame in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	var capture: Image = root.get_texture().get_image()
	check(capture != null and not capture.is_empty() and capture.save_png("res://demo-simulation.png") == OK, "real renderer captures live world chronicle")
	var bottom_colors: Dictionary = {}
	if capture != null:
		for y in range(capture.get_height() / 2, capture.get_height(), 24):
			for x in range(0, capture.get_width(), 24):
				bottom_colors[capture.get_pixel(x, y).to_html()] = true
	check(bottom_colors.size() > 8, "capture contains real rendered content below the fold, not an offscreen gray buffer")
	print("World simulation capture: window=%s position=%s texture=%s bottom_colors=%d" % [root.size, root.position, capture.get_size() if capture != null else Vector2i.ZERO, bottom_colors.size()])
	var world_era: String = room.simulation.status()["era_id"]
	room.choose("die")
	check(room.simulation.status()["era_id"] != world_era, "real death UI consumes prepared era transition")
	check(not room.ambush_director.status()["active"], "death cancels all tactical pressure")
	check(room.story.text.contains("Naming pending"), "no fixed label substituted for absent Judge")
	room.choose("body:wanderer")
	check(room.simulation.status()["body_number"] == room.run.life and room.simulation.status()["body_alive"], "rebirth synchronises the simulated world's current body")
	check(room.academy_start.role.is_empty(), "new body still chooses fresh role")
	var settled: String = room.simulation.status()["era_id"]
	room.choose("start_role:hero")
	room.choose("die")
	check(room.simulation.status()["era_id"] == settled, "immediate death without a new achievement stays same era")
	# Corrupt optional world metadata must not replace otherwise valid journals.
	check(room.write_checkpoint(path) == OK, "second checkpoint at judgment")
	var config := ConfigFile.new()
	config.load(path)
	var snapshot: Dictionary = config.get_value("demo", "simulation")
	snapshot["state_hash"] = "tampered"
	config.set_value("demo", "simulation", snapshot)
	config.save(path)
	before = room.simulation.snapshot()
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(not room.demo_save_error.is_empty() and room.simulation.snapshot() == before, "corrupt world checkpoint refused atomically")
	room.demo_save_error = ""
	room.choose("reset")
	check(room.simulation.current_day() == 0 and room._simulation_visuals.is_empty(), "explicit replay resets sim and derived visuals")
	# Older checkpoints start the new simulator at the existing body's phase.
	var old := ConfigFile.new()
	old.set_value("demo", "version", 1)
	# Use the real accepted journal instead of guessing a legacy event spelling.
	var legacy := LifeRun.new()
	legacy.apply("die")
	legacy.apply("body:wanderer")
	old.set_value("demo", "life_events", Array(legacy.journal))
	old.set_value("demo", "hunt_events", [])
	old.save(path)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.simulation.status()["body_number"] == legacy.life, "old checkpoint migration preserves existing life number")
	check(room.simulation.current_day() == 0, "old save does not fabricate unrecorded simulation history")
	DirAccess.remove_absolute(path)
	room.queue_free()
	for _i in range(3):
		await process_frame
	root.get_node("AudioManager").stop_all()
	print("World simulation scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
