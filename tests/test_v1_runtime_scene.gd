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
	var receipt: Dictionary = room.extra_luck.receipt_for("body_1")
	check(not receipt.is_empty() and receipt["status"] == "pending", "actual role selection commits guaranteed extra roll")
	check(room.extra_luck.snapshot()["holdings"].is_empty(), "empty real pool gives no fake award")
	check(room.status.text.contains("Luck: pending T"), "pending visible in real HUD")
	room.choose("extra_luck")
	check(room.title.text.contains("SAVED DRAW") and room.story.text.contains("seed %d" % int(receipt["seed"])), "saved receipt readable in game menu")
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
	room.choose("die")
	check(room.story.text.contains("PENDING T") and room.run.phase == "judgment", "pending visible at actual reincarnation menu")
	room.choose("body:wanderer")
	check(room.run.life == 2 and room.run.phase == "alive" and room.academy_start.role.is_empty(), "pending does not block real rebirth or fresh role")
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
	var verify := ConfigFile.new()
	verify.load(path)
	check(verify.get_value("demo", "v1_luck") == invalid, "bad checkpoint file preserved")
	room.demo_save_error = ""
	room.write_checkpoint(path)
	config.load(path)
	config.erase_section_key("demo", "v1_luck")
	config.save(path)
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.run.life == 2, "pre-luck checkpoint still loads without invented past rolls")
	room.choose("die")
	room.choose("body:wanderer")
	room.choose("start_role:extra")
	check(room.extra_luck.receipt_for("body_3")["status"] == "pending", "later extra body receives its own logged roll")
	var after: Dictionary = room.extra_luck.snapshot()
	room.choose("reset")
	check(room.extra_luck.snapshot()["receipts"].is_empty() and not after["receipts"].is_empty(), "only explicit replay clears luck history")
	DirAccess.remove_absolute(path)
	room.queue_free()
	for _frame in range(3):
		await process_frame
	print("V1 A scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
