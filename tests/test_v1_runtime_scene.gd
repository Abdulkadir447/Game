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
	for _frame in range(3):
		await physics_frame
	room.set_physics_process(false)
	check(room.extra_luck.snapshot()["receipts"].is_empty(), "unselected role gets no roll")
	room.choose("start_role:extra")
	room.power_bench.sync_grants(room.extra_luck, room.run.life)
	var receipt: Dictionary = room.extra_luck.receipt_for("body_1")
	check(not receipt.is_empty(), "actual role selection commits guaranteed extra roll")
	check(receipt["status"] == "pending" or PowerRuntime.catalogue().has(receipt["power_id"]), "real pool awards only a built native power")
	check(room.status.text.contains("Luck: pending T") if receipt["status"] == "pending" else room.power_bench.runtime.owned.has(receipt["power_id"]), "native grant or pending state reaches actual gameplay")
	room.choose("extra_luck")
	check(room.title.text.contains("SAVED DRAW") and room.story.text.contains("seed %d" % int(receipt["seed"])), "saved receipt readable in game menu")
	if receipt["status"] == "granted":
		check(room.story.text.contains("Limitation:") and room.story.text.contains("cooldown") and room.story.text.contains("focus"), "awarded power costs/cooldown/limitation declared before use")
	await _capture(room, "demo-v1-luck.png")
	room.choose("close")
	check(not room.paused and room.run.phase == "alive", "pending never blocks ordinary play")
	room.choose("academy_enroll")
	check(room.academy_start.membership == "enrolled", "pending never blocks academy choice")
	var path: String = "user://test_v1_runtime_scene.cfg"
	check(room.write_checkpoint(path) == OK, "actual checkpoint saves draw journal")
	var before: Dictionary = room.extra_luck.snapshot()
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.extra_luck.snapshot() == before and room.demo_save_error.is_empty(), "real save reload preserves exact seed/tier/pool")
	room.choose("start_role:extra")
	room.choose("extra_luck")
	check(room.extra_luck.snapshot() == before, "menu visits and repeated role selection cannot reroll")
	room.choose("character_creator")
	var editor: CharacterCreatorPanel = room.character_editor
	editor._name.text = "Aren"
	editor._definition.text = "Honest with friends, patient under pressure."
	editor.add_trait("trait_0001")
	editor.add_trait("trait_0002")
	editor.add_trait("trait_0003")
	check(editor._quote.text.contains("Common 10") and editor._quote.text.contains("Physical premium 0"), "native v1 prices shown in actual creator")
	check(editor._quote.text.contains("QUOTE ONLY") and editor._quote.text.contains("cannot fund v1"), "price quote does not mis-spend old coins or Faith")
	for i in range(4, 10):
		editor.add_trait("trait_%04d" % i)
	check(editor._selected.size() == 8 and editor._feedback.text.contains("eight"), "real editor refuses ninth selected trait")
	editor._definition.text = "x".repeat(2049)
	editor._save()
	check(room.character_creator.current()["draft"].is_empty(), "overlength UI draft not saved")
	editor._definition.text = "Honest with friends, patient under pressure."
	editor._save()
	check(room.character_creator.current()["draft"]["traits"].size() == 8, "valid eight-trait draft saved through real menu")
	var life_journal: Array = room.run.journal.duplicate()
	room.choose("academy_practice")
	check(room.academy_practice.stage(1) == "not_started", "opening lesson menu grants no training")
	room.choose("practice_start")
	check(not room.paused and room.academy_practice.stage(1) == "first_contact", "manual lesson starts and releases controls")
	room.player.position = Vector3(-4.7, 0.1, -10.9)
	room.player.rotation = Vector3.ZERO
	room.look_pitch = 0
	room.attack_cooldown = 0
	check(room.attack(), "real player sword attack starts lesson contact")
	room._physics_process(0.28)
	check(room.academy_practice.stage(1) == "retreat", "real sword contact, not menu, advances lesson")
	await _capture(room, "demo-v1-practice.png")
	check(not room.attack(), "actual swing recovery prevents attack spam")
	room._physics_process(0.41)
	room.player.position = Vector3(-4.7, 0.1, -8.5)
	room.paused = true
	room._tick_academy_practice(true)
	check(room.academy_practice.stage(1) == "retreat", "paused movement cannot count as training")
	room.paused = false
	Input.action_press("refuge_back")
	room._physics_process(0.05)
	Input.action_release("refuge_back")
	check(room.academy_practice.stage(1) == "return_contact", "manual movement out of range advances withdrawal")
	room.player.position = Vector3(-4.7, 0.1, -10.9)
	room.attack()
	room._physics_process(0.28)
	check(room.academy_practice.stage(1) == "complete", "returning aimed sword contact completes real lesson")
	check(Array(room.run.journal) == life_journal, "lesson adds no Faith, stat, power or legacy-score event")
	room.write_checkpoint(path)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.academy_practice.stage(1) == "complete", "actual checkpoint retains manual lesson")
	room.choose("die")
	check(room.run.phase == "judgment" and room.story.text.contains("Saved extra") if receipt["status"] == "granted" else room.story.text.contains("PENDING T"), "draw state visible at actual reincarnation menu")
	room.choose("body:wanderer")
	check(room.run.life == 2 and room.run.phase == "alive" and room.academy_start.role.is_empty(), "pending does not block real rebirth or fresh role")
	check(room.academy_practice.stage(2) == "not_started", "new body is not auto-trained by past lesson")
	check(room.extra_luck.receipt_for("body_1") == receipt, "old pending receipt survives rebirth")
	room.choose("start_role:hero")
	check(room.extra_luck.receipt_for("body_2").is_empty(), "hero does not receive extra roll")
	check(room.write_checkpoint(path) == OK, "multibody draw history saved")
	var config := ConfigFile.new()
	config.load(path)
	var invalid: Dictionary = config.get_value("demo", "v1_luck")
	invalid["receipts"][0]["seed"] = int(receipt["seed"]) + 1
	config.set_value("demo", "v1_luck", invalid)
	config.save(path)
	before = room.extra_luck.snapshot()
	var old_run = room.run
	var old_creator = room.character_creator
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.extra_luck.snapshot() == before and room.run == old_run and room.character_creator == old_creator, "corrupt luck rejects whole load atomically")
	check(room.demo_save_error.contains("luck"), "corrupt roll reported, not rerolled")
	check(FileAccess.get_file_as_bytes(room.refused_save_backup) == FileAccess.get_file_as_bytes(path), "refused checkpoint backed up byte-for-byte before replacement")
	check(room.demo_save_error.contains("v1_features=3") and room.demo_save_error.contains("Backup:"), "refusal UI includes stamp, reason and backup path")
	check(room.write_checkpoint(path) == ERR_INVALID_DATA, "direct checkpoint write cannot bypass refusal")
	DirAccess.remove_absolute(room.refused_save_backup)
	check(room._backup_before_replay() and FileAccess.get_file_as_bytes(room.refused_save_backup) == FileAccess.get_file_as_bytes(path), "replay re-secures a missing refused-save backup before allowing replacement")
	var verify := ConfigFile.new()
	verify.load(path)
	check(verify.get_value("demo", "v1_luck") == invalid, "bad checkpoint file preserved")
	room.demo_save_error = ""
	room.write_checkpoint(path)
	config.load(path)
	for optional: String in ["simulation_clock", "simulation", "simulation_pressure", "population"]:
		if config.has_section_key("demo", optional):
			config.erase_section_key("demo", optional)
	config.save(path)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.run.life == 2, "valid feature stamp loads with absent optional fields")
	config.erase_section_key("demo", "v1_luck")
	config.save(path)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.contains("metadata"), "removing luck from a marked v1 save is corruption, not legacy migration")
	room.demo_save_error = ""
	config.erase_section_key("demo", "player_creation")
	config.erase_section_key("demo", "v1_powers")
	config.erase_section_key("demo", "v1_features")
	config.erase_section_key("demo", "academy_practice")
	config.save(path)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.run.life == 2, "pre-luck checkpoint still loads without invented past rolls")
	room.choose("die")
	room.choose("body:wanderer")
	room.choose("start_role:extra")
	check(not room.extra_luck.receipt_for("body_3").is_empty(), "later extra body receives its own logged roll")
	var after: Dictionary = room.extra_luck.snapshot()
	room.choose("reset")
	check(room.extra_luck.snapshot()["receipts"].is_empty() and not after["receipts"].is_empty(), "only explicit replay clears luck history")
	DirAccess.remove_absolute(path)
	# Real attacks exercise asynchronous audio and bound particle tweens. Let
	# finite effects finish before tearing down the scene and audio mixer.
	await create_timer(1.0).timeout
	room.queue_free()
	for _frame in range(8):
		await process_frame
	print("V1 A scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _capture(room: Node, filename: String) -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = room.get_viewport().get_texture().get_image()
	check(image.get_width() == 1280 and image.get_height() == 720, "full viewport renderer capture " + filename)
	check(image.save_png("res://" + filename) == OK, "real renderer capture " + filename)
