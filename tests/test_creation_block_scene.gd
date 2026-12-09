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
	for i in range(3):
		await physics_frame
	room.set_physics_process(false)
	room.choose("start_role:extra")
	room.choose("character_creator")
	var editor: CharacterCreatorPanel = room.character_editor
	editor._name.text = "Aren"
	editor._background.text = ""
	editor._definition.text = "I tell the truth to friends."
	editor.add_trait("trait_0150")
	editor.add_trait("trait_0005")
	editor._review()
	check(editor._feedback.text.contains("R4 / traits line 1 / \"chaotic\"") and editor._feedback.text.contains("R5"), "UI shows code, field, line and exact offending trait text")
	await capture_feedback(room, editor, "demo-v1-review.png")
	editor.remove_trait("trait_0150")
	editor.add_trait("trait_0001")
	editor._review()
	editor._review()
	var record: Dictionary = room.structural_review.current(1)["approval"]
	check(record.get("source") == "default-applied" and not record.get("semantic_approval", true), "actual third-round UI applies default with distinct source, no semantic claim")
	check(editor._feedback.text.contains(V1Rulebook.rules()["review"]["default_notice_verbatim"]), "UI displays default notice verbatim")
	editor._reopen()
	check(room.structural_review.current(1)["approval"].is_empty() and room.structural_review.current(1)["voided"].size() == 1, "actual free reopen voids prior default record")
	editor._definition.text = "I tell the truth to friends.\nRole reconciliation: I choose how to meet public expectations."
	editor._review()
	record = room.structural_review.current(1)["approval"]
	check(record.get("source") == "rules-only" and not record.get("semantic_approval", true), "actual structural pass stores rules-only, never semantic approval")
	editor._reopen()
	check(editor._feedback.text.contains("unavailable"), "UI refuses second free reopen")
	var initial: Dictionary = room.creation_basket.snapshot()
	initial["balance"] = 10 # Explicit engine-funded TEST fixture, never legacy Faith/coins.
	check(room.creation_basket.restore(initial), "scene test funds only isolated v1 bank")
	var path: String = "user://test_creation_block_scene.cfg"
	room.creation_save_path = path
	room.persistence = true
	editor._quote_basket()
	var issued: Dictionary = editor._last_quote
	check(issued["total"] == 1 and issued["failures"].is_empty(), "actual creator quotes reviewed poverty+two traits using shared function")
	editor._commit_basket()
	room.persistence = false
	check(room.creation_basket.snapshot()["balance"] == 0 and room.creation_basket.snapshot()["receipts"].size() == 1, "actual UI commit records one receipt and expires balance")
	await capture_feedback(room, editor, "demo-v1-commit.png")
	var config := ConfigFile.new()
	check(config.load(path) == OK, "single transaction wrote real checkpoint")
	var player: Dictionary = config.get_value("demo", "player_creation")
	check(player["owner"] == "player" and player["basket"]["balance"] == 0 and player["review"]["bodies"]["1"]["approval"]["source"] == "rules-only", "durable player record contains review/source/bank")
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	editor._commit_basket()
	check(FileAccess.get_file_as_bytes(path) == file_before, "double UI commit returns original receipt without rewriting save")
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	check(room.demo_save_error.is_empty() and room.structural_review.current(1)["approval"]["source"] == "rules-only" and room.creation_basket.snapshot()["receipts"].size() == 1, "review, voided record and atomic receipt reload together")
	# Explicit deterministic production-pool T3 fixture remains pending across actual death.
	var seed_value: int = 0
	while V1Luck._number(seed_value, "body_1", "bucket", 100) != 99:
		seed_value += 1
	room.extra_luck = V1Luck.new()
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/eligible_powers_v1.json"))
	room.extra_luck.rebuild(pool)
	room.extra_luck.draw("body_1", "era_1", seed_value)
	room._bind_creation_services()
	room.power_bench.runtime = PowerRuntime.new()
	var pending: Dictionary = room.extra_luck.receipt_for("body_1")
	check(pending["status"] == "pending", "real production T3 fixture pending")
	room.choose("die")
	room.choose("body:wanderer")
	check(room.run.life == 2 and room.extra_luck.receipt_for("body_1") == pending, "pending grant survives actual death/rebirth on player, not dead-body lifecycle")
	check(room.write_checkpoint(path) == OK, "pending saved after originating body's death")
	config.load(path)
	player = config.get_value("demo", "player_creation")
	check(player["luck"]["receipts"][0] == pending and player["owner"] == "player", "disk contains original dead-body receipt in player record")
	room.persistence = true
	room._load_demo(path)
	room.persistence = false
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	check(room.demo_save_error.is_empty() and room.extra_luck.receipt_for("body_1") == pending, "pending grant survives checkpoint reload after death")
	pool["retired"] = [3] # Approved one-step retirement resolves original T3 at exact T2.
	pool["version"] = "TEST-ONLY-retirement-real-eight"
	room.extra_luck.rebuild(pool)
	var resolved: Dictionary = room.extra_luck.receipt_for("body_1")
	check(resolved["status"] == "granted" and resolved["original_rolled_tier"] == 3 and resolved["granted_tier"] == 2, "original pending resolves under approved retirement without reroll")
	room.choose("start_role:extra")
	check(room.extra_luck.snapshot()["holdings"][0]["body_id"] == "body_1", "old player's pending resolved before new body's draw")
	room.power_bench.sync_grants(room.extra_luck, room.run.life)
	check(room.power_bench.runtime.owned.has(resolved["power_id"]), "resolved old-body grant is usable by current player body, not lost on dead body")
	check(not room.structural_review.reopen(1), "actual first death disables free reopening")
	DirAccess.remove_absolute(path)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	room.queue_free()
	for i in range(8):
		await process_frame
	print("Creation block scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func capture_feedback(room: Node, editor: CharacterCreatorPanel, filename: String) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	for i in range(4):
		await process_frame
	var scroll: ScrollContainer = editor._feedback.get_parent().get_parent()
	scroll.scroll_vertical = maxi(0, int(editor._feedback.position.y) - 160)
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	check(room.get_viewport().get_texture().get_image().save_png("res://" + filename) == OK, "actual rendered structural review/commit UI " + filename)
