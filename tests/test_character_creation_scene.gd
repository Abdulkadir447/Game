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
	var room = load("res://scenes/VillageDemo.tscn").instantiate()
	room.persistence = false
	root.add_child(room)
	for _frame in range(3):
		await physics_frame
	room.set_physics_process(false)
	check(room.population.report()["registered"] == 500, "default scene registers all 500 profiles")
	check(room.villagers.size() == 9, "existing nine bodies preserved, not replaced by 500 expensive nodes")
	room.choose("character_creator")
	check(not room.character_editor.visible and room.title.text.contains("CHOOSE"), "choose role before defining body")
	room.choose("start_role:hero")
	room.choose("character_creator")
	var editor: CharacterCreatorPanel = room.character_editor
	check(editor.visible and room.paused, "real creator opens as paused menu")
	check((editor.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a == 1.0, "creator uses opaque readable surface above gameplay HUD")
	check(editor._available.item_count == 1000, "all 1,000 descriptors accessible in UI")
	editor._search.text = "impulsive"
	editor._search.text_changed.emit(editor._search.text)
	check(editor._available.item_count == 2, "UI preserves source-numbered exact duplicates")
	editor._name.text = "Aren of Linden"
	editor._background.text = "A local traveller, not a claim to purchased powers."
	editor._definition.text = "Curious about materials; honest with friends."
	editor.add_trait("trait_0001")
	editor.add_trait("trait_0009")
	editor._contexts["trait_0001"] = "With friends."
	editor._save()
	check(not editor.visible and room.character_creator.current()["draft"]["name"] == "Aren of Linden", "UI saves real per-body draft")
	check(room.character_creator.current()["review"].is_empty(), "saving never fakes AI approval")
	check(room.run.score == 0 and room.hunt.coins == 0, "character authoring creates no Faith or ordinary money")
	var path: String = "user://TEST_characters_scene.cfg"
	check(room.write_checkpoint(path) == OK, "500 profiles and character definition saved atomically")
	var expected: Dictionary = room.character_creator.snapshot()
	room.character_creator = CharacterCreator.new()
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.character_creator.snapshot() == expected, "per-body definitions restore exactly")
	check(room.population.report()["registered"] == 500, "full roster survives checkpoint")
	room.choose("character_directory")
	check(room.character_directory.visible and room.paused, "500-character directory opens in real scene")
	room.character_directory.show_profile("npc_0010")
	check(room.character_directory._details.text.contains("Adara Ashbrook") and room.character_directory._details.text.contains("CONTEXTUAL TRAITS"), "directory shows actual generated identity and personality")
	room.close_menu()
	check(not room.character_directory.visible and not room.paused, "closing menu releases directory and resumes gameplay")
	room.player.position = Vector3(34, 0.1, -68)
	room._tick_regional_characters(1.0)
	check(room._regional_bodies.size() == 2, "explicit prototype budget streams two nearby identities")
	var id: String = room._regional_bodies.keys()[0]
	var actor: DemoActor = room._regional_bodies[id]
	check(actor.actor_name == room.population.profile(id)["name"], "live reused body is bound to persistent identity")
	room.player.position = actor.position + Vector3(0, 0.1, 0)
	var health: int = actor.health
	room._resolve_sword()
	check(actor.health == health, "generated civilians are not attack targets")
	room.use_nearest()
	check(room.population.memories(id).size() == 1, "normal E interaction records that identity's witness memory")
	room.close_menu()
	room._clear_regional_characters()
	check(room.population.memories(id).size() == 1 and room.population.report()["registered"] == 500, "unloading visual body never deletes personality or memory")
	room.choose("die")
	room.choose("body:wanderer")
	check(room.character_creator.current_body() == 2 and room.character_creator.current()["draft"].is_empty() and room.academy_start.role.is_empty(), "real same-era rebirth creates fresh role/definition")
	check(room.character_creator.snapshot()["entries"]["body_1"]["draft"]["name"] == "Aren of Linden", "old definition retained as private history, not overwritten")
	room.choose("start_role:villain")
	check(room.character_creator.current()["role"] == "villain", "past hero does not restrict new villain role")
	room.choose("character_creator")
	editor._name.text = "Different body"
	editor._definition.text = "A patient traveller with a new purpose."
	editor.add_trait("trait_0005")
	editor._save()
	check(room.character_creator.current()["draft"]["traits"] == ["trait_0005"], "old trait selection does not leak into new body")
	room.write_checkpoint(path)
	var config := ConfigFile.new()
	config.load(path)
	var bad: Dictionary = config.get_value("demo", "characters")
	bad["entries"]["body_2"]["draft"]["traits"] = ["trait_invalid"]
	config.set_value("demo", "characters", bad)
	config.save(path)
	expected = room.character_creator.snapshot()
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(not room.demo_save_error.is_empty() and room.character_creator.snapshot() == expected, "invalid trait checkpoint refused without partial replacement")
	room.demo_save_error = ""
	room.choose("character_creator")
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	check(image != null and not image.is_empty() and image.save_png("res://demo-characters.png") == OK, "actual character creator renderer capture")
	check(editor.get_global_rect().end.y <= 720 and editor.get_global_rect().end.x <= 1280, "creator fits 720p viewport")
	room.close_menu()
	room.choose("reset")
	check(room.character_creator.current_body() == 1 and room.character_creator.current()["draft"].is_empty(), "explicit replay resets player book, not the source catalogue")
	check(room.population.report()["registered"] == 500, "explicit replay does not delete the initial character roster")
	DirAccess.remove_absolute(path)
	room.queue_free()
	for _frame in range(3):
		await process_frame
	root.get_node("AudioManager").stop_all()
	print("Character creation scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
