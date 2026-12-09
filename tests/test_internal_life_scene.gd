extends SceneTree
## Actual scene/local Python process; no injected funds, model stub or hosted call.
var passed: int = 0
var failed: int = 0
var stages: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	stages.append({"step": label, "passed": value})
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
	room.choose("start_role:extra")
	var original_draw: Dictionary = room.extra_luck.receipt_for("body_1")
	room.choose("character_creator")
	var editor: CharacterCreatorPanel = room.character_editor
	editor._name.text = "Internal life / no model fixture"
	editor._definition.text = "I greet my neighbours.\nRole reconciliation: I am a hero but."
	editor._background.text = "Village resident."
	editor.add_trait("trait_0001")
	editor.add_trait("trait_0005")
	editor._review()
	check(room.structural_review.current(1)["approval"].get("source") == "rules-only", "structural creation accepted, R5 presence-not-quality explicitly exercised")
	check(room.creation_basket.snapshot()["balance"] == 0, "no test funding or legacy coin conversion")
	room.close_menu()
	room.player.position = room.POINTS["Orin"]
	room.use_nearest()
	check(room.run.journal.has("talk:orin"), "play: actual nearby resident interaction recorded by live scene")
	room.choose("accept_hunt")
	check(room.hunt.journal.has("accept"), "play: optional trail contract accepted, no completion or reward fabricated")
	room.choose("die")
	room.choose("local_settle") # explicit source selection; never an automatic model call
	check(room.run.phase == "judgment", "death: actual shrine/menu life transition")
	var packet: Dictionary = room.local_settlement.receipts.get("body_1", {})
	check(packet.get("result", {}).get("status") == "pending" and packet.get("result", {}).get("reason") == "local_model_endpoint_not_configured", "settlement breakpoint: real frozen local adapter has no configured weights/model endpoint")
	check(packet.get("provisional") == true and packet.get("award") == 0 and room.creation_basket.snapshot()["balance"] == 0, "pending remains provisional, zero credit, legacy death score ignored")
	var events: Array = packet.get("request", {}).get("events", [])
	check(events.any(func(e: Dictionary) -> bool: return e["text"] == "life:talk:orin" and e["definition_version"] == 1) and events.any(func(e: Dictionary) -> bool: return e["text"] == "hunt:accept"), "frozen request includes actual bounded engine evidence with contemporaneous definition")
	room.choose("character_creator")
	editor._quote_basket()
	var before: String = EraLedger.canonical(room.creation_basket.snapshot())
	editor._commit_basket()
	check(before == EraLedger.canonical(room.creation_basket.snapshot()) and editor._feedback.text.contains("insufficient_balance"), "paid basket breakpoint: personality premium costs1, unavailable without a real award; atomic refusal")
	room.creation_save_path = "user://internal-life-only.cfg"
	room.persistence = true
	editor._quote_draw()
	editor._commit_basket()
	room.persistence = false
	check(room.creation_basket.snapshot()["receipts"].size() == 1 and room.creation_basket.snapshot()["balance"] == 0, "draw-only basket commits through real checkpoint sink with zero funding")
	check(room.extra_luck.receipt_for("body_1") == original_draw and room.extra_luck.snapshot()["receipts"].size() == 1, "draw-only commit reuses original extra draw, no repeated free draw")
	room.choose("body:wanderer")
	check(room.run.life == 2 and room.run.phase == "alive", "rebirth remains nonblocking in free legacy body; paid v1 body purchase was not claimed")
	check(EraLedger.canonical(room.local_settlement.receipts["body_1"]) == EraLedger.canonical(packet), "dead-body provisional/pending receipt remains player-owned after rebirth")
	check(room.write_checkpoint(room.creation_save_path) == OK, "post-rebirth checkpoint saves local audit with player record")
	room.persistence = true
	room._load_demo(room.creation_save_path)
	room.persistence = false
	check(room.demo_save_error.is_empty() and room.run.life == 2 and EraLedger.canonical(room.local_settlement.receipts["body_1"]) == EraLedger.canonical(packet), "post-rebirth reload preserves pending local settlement, basket and player draw / " + room.demo_save_error)
	var report: Dictionary = {"kind": "actual_internal_scene_run", "model_stub": false, "injected_funding": false, "hosted_calls": 0, "life_before": 1, "life_after": room.run.life, "stages": stages, "settlement": packet, "basket": room.creation_basket.snapshot(), "transport": "unverified", "quality": "unmeasured", "whole_life_evidence_certified": false, "reload_save_error": room.demo_save_error, "reload_packet_raw_equal": room.local_settlement.receipts.get("body_1", {}) == packet, "reload_packet_canonical_equal": EraLedger.canonical(room.local_settlement.receipts.get("body_1", {})) == EraLedger.canonical(packet)}
	var file := FileAccess.open("res://internal-life-result.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	DirAccess.remove_absolute(room.creation_save_path)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	room.queue_free()
	for i in range(8):
		await process_frame
	print("Internal life: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
