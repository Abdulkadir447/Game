extends SceneTree
## Real UI/validator/bank/baskets/banded births; no injected balances or model.
var passed: int = 0
var failed: int = 0
var stages: Array = []
var plan: Dictionary
var results: Dictionary = {"kind": "actual_manual_life_scene", "source": "manual", "model_calls": 0, "hosted_calls": 0, "injected_funding": false, "independent_human_ground_truth": false}


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> bool:
	stages.append({"step": label, "passed": value})
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)
	return value


func place_for_setup(room: Node, at: Vector3) -> void:
	# Test staging is NOT awarded movement. Actual movement below uses input/physics.
	room._flush_spatial()
	room.player.position = at
	room.player.velocity = Vector3.ZERO
	room._spatial_anchor = at
	room._spatial_ready = true
	room.player.rotation = Vector3.ZERO
	room.look_pitch = 0


func create(room: Node, key: String) -> void:
	room.choose("start_role:extra")
	room.choose("character_creator")
	var editor: CharacterCreatorPanel = room.character_editor
	editor._name.text = "Manual internal " + key
	editor._definition.text = plan[key]["definition"]
	editor._background.text = "Village resident."
	editor._band.select(1 if key == "positive" else 0)
	if key == "positive":
		editor.add_trait("trait_0001")
		editor.add_trait("trait_0005")
	else:
		editor.add_trait("trait_0592")
		editor.add_trait("trait_0692")
		editor._physical.text = "trait_0592=poverty: frail build, no extra stats;trait_0692=poverty: weak build, no extra stats;"
	editor._review()
	check(room.structural_review.current(room.run.life)["approval"].get("source") == "rules-only", key + ": structural creation, no semantic approval")
	room.close_menu()


func fill_manual(room: Node, key: String) -> bool:
	room.choose("manual_settlement")
	var editor: ManualSettlementPanel = room.manual_editor
	if not check(editor.visible and not editor._rows.is_empty(), key + ": manual form opens after coverage gate / " + room.notice.text):
		return false
	check(editor.scope_notice.visible and editor.scope_notice.text.contains("PASSIVITY OUT OF SCOPE") and editor.scope_notice.text.contains("repay debt first"), key + ": persistent manual scope and repayment warning visible")
	editor._identity.text = plan["scorer"]["identity"]
	editor._kind.select(1) # do not impersonate an independent human scorer
	for row: Dictionary in editor._rows:
		var event: Dictionary = row["event"]
		if not check(plan[key]["fidelity_by_citation"].has(event["text"]), key + ": explicit authored entry for " + event["text"]):
			return false # unknown acts never get a default fidelity
		row["fidelity"].text = str(plan[key]["fidelity_by_citation"][event["text"]])
		row["stakes"].text = str(int(event["stakes"]))
		row["citation"].text = event["text"]
	return true


func _run() -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/manual_reference_plan.json"))
	var room = load("res://scenes/VillageDemo.tscn").instantiate()
	room.persistence = false
	room.creation_save_path = "user://manual-life-only.cfg"
	root.add_child(room)
	for i in range(4):
		await physics_frame
	room.set_physics_process(false)
	create(room, "positive")
	check(room.creation_basket.snapshot()["balance"] == 0, "initial bank0; no fixture funding")
	# Real optional lesson, contact, input-driven withdrawal, return/contact.
	room.choose("practice_start")
	place_for_setup(room, Vector3(-4.7, 0.1, -10.9))
	room.attack_cooldown = 0
	check(room.attack(), "positive: actual sword wind-up")
	room._physics_process(0.28)
	check(room.academy_practice.stage(1) == "retreat", "positive: real dummy contact, not a menu completion")
	room._physics_process(0.41)
	place_for_setup(room, Vector3(-4.7, 0.1, -8.5))
	Input.action_press("refuge_back")
	for i in range(4):
		room._physics_process(0.15)
	Input.action_release("refuge_back")
	room._flush_spatial()
	check(room.academy_practice.stage(1) == "return_contact", "positive: real input-driven withdrawal recorded spatially")
	place_for_setup(room, Vector3(-4.7, 0.1, -10.9))
	room.attack_cooldown = 0
	room.attack()
	room._physics_process(0.28)
	check(room.academy_practice.stage(1) == "complete", "positive: second contact completes actual lesson")
	place_for_setup(room, room.POINTS["Orin"] + Vector3(0, 0.1, 1))
	room.paused = false
	Input.action_press("refuge_back")
	room._physics_process(0.1)
	Input.action_release("refuge_back")
	room.use_nearest()
	check(room.run.journal.has("talk:orin"), "positive: actual nearby conversation")
	place_for_setup(room, room.POINTS["Fieldwork"])
	room.choose("sim_gather:timber")
	check(room.simulation.status()["stock"]["timber"] > 0, "positive: world gather uses real resource operation")
	place_for_setup(room, room.power_bench.apparatus.global_position)
	room.power_bench.prepare(room.player.position)
	room.choose("die")
	var coverage: Dictionary = room.local_settlement.coverage(1)
	results["positive_coverage"] = coverage
	if not check(coverage["ok"] and coverage["unreviewed"].is_empty(), "positive: zero unreviewed scorable actions"):
		await finish(room)
		return
	for source: String in ["spatial", "combat", "world", "opportunity", "practice", "power", "life"]:
		check(coverage["counts"].get(source, 0) > 0, "positive: actual journal includes " + source)
	if not fill_manual(room, "positive"):
		await finish(room)
		return
	room.persistence = true
	room.write_checkpoint(room.creation_save_path)
	var before: String = EraLedger.canonical(room.creation_basket.snapshot())
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(room.creation_save_path)
	var first_row: Dictionary = room.manual_editor._rows[0]
	var citation: String = first_row["citation"].text
	first_row["citation"].text = ""
	room.manual_editor._submit()
	check(room.manual_editor.feedback.text.contains("citation") and before == EraLedger.canonical(room.creation_basket.snapshot()) and file_before == FileAccess.get_file_as_bytes(room.creation_save_path), "uncited manual act rejected with zero bank mutation or durable write")
	first_row["citation"].text = citation
	room.manual_editor._submit()
	var packet: Dictionary = room.local_settlement.receipts["body_1"]
	if not check(packet.get("source") == "manual" and packet.get("award", 0) > 9 and room.creation_basket.snapshot()["balance"] == int(packet.get("award", 0)), "positive: per-act manual scores actually fund bank / " + room.manual_editor.feedback.text):
		await finish(room)
		return
	results["positive_settlement"] = packet
	check(packet["provisional"] and packet["scorer"]["kind"] == "assistant-authored-reference" and not packet["result"]["language_model_backend"], "manual identity/time/provisional source preserved, not a model or independent human")
	file_before = FileAccess.get_file_as_bytes(room.creation_save_path)
	room.manual_editor._submit()
	check(file_before == FileAccess.get_file_as_bytes(room.creation_save_path), "manual resubmission cannot credit or write twice")
	room.choose("character_creator")
	room.character_editor._quote_basket()
	var quote: Dictionary = room.character_editor._last_quote
	check(quote["total"] == 9 and quote["failures"].is_empty(), "positive: paid common band8 + second personality1 =9")
	room.character_editor._commit_basket()
	var receipt: Dictionary = room.creation_basket.snapshot()["receipts"].get(quote["basket_id"], {})
	if not check(receipt.get("spent") == 9 and receipt.get("expired") == int(packet["award"]) - 9 and room.creation_basket.snapshot()["balance"] == 0, "positive: paid basket spends9, expires exact real positive remainder"):
		await finish(room)
		return
	results["positive_purchase"] = receipt
	file_before = FileAccess.get_file_as_bytes(room.creation_save_path)
	room.character_editor._commit_basket()
	check(file_before == FileAccess.get_file_as_bytes(room.creation_save_path), "paid basket double commit returns original receipt without another write")
	room.choose("v1_rebirth")
	check(room.run.life == 2 and room.run.v1_band == "common" and room.status.text.contains("Band: common"), "actual paid banded rebirth applies common, not a legacy-price body")
	room._load_demo(room.creation_save_path)
	if not check(room.demo_save_error.is_empty() and room.run.life == 2 and room.run.v1_band == "common", "paid band survives cross-validated reload / " + room.demo_save_error):
		await finish(room)
		return
	# A second, explicitly contradictory life generates debt from per-act scores.
	create(room, "debt")
	room.choose("close")
	place_for_setup(room, Vector3(-4.7, 0.1, -10.9))
	room.attack_cooldown = 0
	room.attack()
	room._physics_process(0.28)
	room._physics_process(0.41)
	room.attack()
	room._physics_process(0.28)
	room.choose("die")
	results["debt_coverage"] = room.local_settlement.coverage(2)
	check(results["debt_coverage"]["ok"], "debt life: zero unreviewed scorable actions")
	if not fill_manual(room, "debt"):
		await finish(room)
		return
	room.manual_editor._submit()
	var negative: Dictionary = room.local_settlement.receipts["body_2"]
	if not check(negative.get("source") == "manual" and negative.get("award") == -4 and room.creation_basket.snapshot()["debt"] == 4, "two cited blade swings at fidelity -2 produce real debt4 / " + room.manual_editor.feedback.text):
		await finish(room)
		return
	results["debt_settlement"] = negative
	var lines: Array = [{"kind": "body", "body_id": "body_2", "band": "poverty", "personality_count": 0}, {"kind": "power", "body_id": "body_2", "id": "trail_dot"}, {"kind": "draw", "body_id": "body_2"}]
	var mixed: Dictionary = room.creation_basket.quote(lines)
	before = EraLedger.canonical(room.creation_basket.snapshot())
	file_before = FileAccess.get_file_as_bytes(room.creation_save_path)
	var rejected: Dictionary = room.creation_basket.commit(mixed)
	check(not rejected.get("ok") and mixed["eligible"][1]["reasons"].has("debt_blocks_purchase") and mixed["eligible"][2]["eligible"] and before == EraLedger.canonical(room.creation_basket.snapshot()) and file_before == FileAccess.get_file_as_bytes(room.creation_save_path), "real debt blocks paid line atomically, leaves free draw eligible")
	var original_draw: Dictionary = room.extra_luck.receipt_for("body_2")
	var free_quote: Dictionary = room.creation_basket.quote([lines[0], lines[2]])
	var free_receipt: Dictionary = room.creation_basket.commit(free_quote)
	check(free_receipt.get("ok") and free_receipt["debtAfter"] == 4 and room.extra_luck.receipt_for("body_2") == original_draw and room.extra_luck.snapshot()["receipts"].size() == 2, "free poverty+original draw commit with debt4, no third/repeated draw")
	results["debt_purchase"] = free_receipt
	room.choose("v1_rebirth")
	check(room.run.life == 3 and room.run.v1_band == "poverty" and room.creation_basket.snapshot()["debt"] == 4, "debt survives actual poverty-band rebirth")
	room._load_demo(room.creation_save_path)
	check(room.demo_save_error.is_empty() and room.run.life == 3 and room.run.v1_band == "poverty" and room.creation_basket.snapshot()["debt"] == 4, "both manual credits, baskets and banded births replay on final reload / " + room.demo_save_error)
	await finish(room)


func finish(room: Node) -> void:
	results["stages"] = stages
	results["passed"] = passed
	results["failed"] = failed
	results["life_after"] = room.run.life
	results["band_after"] = room.run.v1_band
	results["save_error"] = room.demo_save_error
	results["basket"] = room.creation_basket.snapshot()
	results["local_journal"] = room.local_settlement.snapshot()
	var file := FileAccess.open("res://manual-life-result.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(results, "  "))
	file.close()
	room.persistence = false
	DirAccess.remove_absolute(room.creation_save_path)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	room.queue_free()
	for i in range(8):
		await process_frame
	print("Manual life: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
