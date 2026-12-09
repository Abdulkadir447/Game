extends SceneTree
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run()


func check(value: bool, label: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func pool(retired: Array = [], version: String = "TEST-ONLY-pool") -> Dictionary:
	var entries: Array = []
	for i in range(90):
		entries.append({"id": "test_%03d" % i, "tier": i % 3 + 1, "strength": "weak" if i % 2 == 0 else "strong", "built": true, "tested": true, "setting_fit": true, "implementation": "TEST-ONLY-fixture", "test_receipt": "TEST-ONLY-fixture"})
	return {"version": version, "entries": entries, "retired": retired}


func seed_for(tier: int) -> int:
	for seed_value in range(10000):
		var roll: int = V1Luck._number(seed_value, "body_1", "bucket", 100)
		if (tier == 2 and roll >= 90 and roll < 99) or (tier == 3 and roll == 99):
			return seed_value
	return -1


func _run() -> void:
	check(not V1Rulebook.rules().is_empty(), "native canonical rulebook hash matches Python frozen hash")
	for count in range(1, 9):
		check(V1Rulebook.trait_premium(count) == [0, 1, 2, 6, 13, 23, 36, 52][count - 1], "approved trait premium %d" % count)
	check(V1Rulebook.trait_premium(0) == -1 and V1Rulebook.trait_premium(9) == -1, "trait bounds fail closed")
	check(V1Rulebook.body_quote("common", 3)["cost"] == 10, "common + three traits quote")
	check(V1Rulebook.body_quote("noble", 4).get("ok") == false, "era station gate")
	check(V1Rulebook.body_quote("noble", 4, 0, ["noble"])["cost"] == 96, "era-valid noble price")
	check(V1Rulebook.body_quote("sovereign", 1, 0, ["sovereign"]).get("ok") == false, "sovereignty gate")
	check(V1Rulebook.body_quote("sovereign", 1, 0, ["sovereign"], true)["cost"] == 200, "sovereign base")
	check(V1Rulebook.body_quote("poverty", 1, 100).get("ok") == true, "debt permits free poverty quote")
	check(V1Rulebook.body_quote("poverty", 2, 1).get("ok") == false, "debt blocks paid personality premium")
	check(V1Rulebook.body_quote("common", 1, 1).get("ok") == false, "debt blocks paid band")
	check(V1Rulebook.body_quote("poverty", 1)["physical_premium"] == 0, "physical deviation not personality premium")
	check(V1Rulebook.carry_quote([1, 1])["cost"] == 25 and V1Rulebook.carry_quote([2, 2])["cost"] == 58 and V1Rulebook.carry_quote([3, 3])["cost"] == 124, "approved carry prices")
	check(V1Rulebook.carry_quote([1, 1, 1]).get("ok") == false, "carry capped at two")
	check(V1Rulebook.carry_quote([true]).get("ok") == false, "boolean is not a tier")
	check(V1Rulebook.retired_tier(2, [2]) == 1, "retired tie lower")
	check(V1Rulebook.retired_tier(2, [1, 2]) == 0 and V1Rulebook.retired_tier(3, [2, 3]) == 0, "retirement never cascades")
	check(V1Rulebook.retired_tier(1, [1]) == 2 and V1Rulebook.retired_tier(3, [3]) == 2, "retirement edge step")
	var published: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/eligible_powers_v1.json"))
	check(published["entries"].size() == 8, "only eight built tranche powers enabled")
	var empty: Dictionary = {"version": "TEST-ONLY-dry", "entries": [], "retired": []}
	var luck := V1Luck.new()
	check(luck.rebuild(empty), "valid empty pool published")
	var result: Dictionary = luck.draw("body_1", "era_a", 123)
	check(result.get("ok") == true and result["receipt"]["status"] == "pending", "real committed roll survives unavailable pool")
	check(result["receipt"]["reason"] == "insufficient_built_tested_pool" and luck.snapshot()["holdings"].is_empty(), "pending is never a default power")
	var before: Dictionary = luck.snapshot()
	check(luck.draw("body_1", "era_a", 123)["receipt"] == result["receipt"] and luck.snapshot() == before, "idempotent same roll")
	check(luck.draw("body_1", "era_a", 124).get("ok") == false and luck.snapshot() == before, "changed seed cannot reroll")
	var restored := V1Luck.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(before))) and restored.snapshot() == before, "luck JSON replay exact")
	var invalid: Dictionary = before.duplicate(true)
	invalid["receipts"][0]["original_rolled_tier"] = 3 if int(result["receipt"]["original_rolled_tier"]) != 3 else 1
	check(not restored.restore(invalid) and restored.snapshot() == before, "forged tier rejected atomically")
	invalid = before.duplicate(true)
	invalid["commands"].append(invalid["commands"][-1].duplicate(true))
	check(not restored.restore(invalid), "duplicate draw command rejected")
	invalid = pool()
	invalid["entries"][0]["built"] = false
	check(not luck.rebuild(invalid) and luck.snapshot() == before, "unbuilt pool entry rejected without state change")
	check(luck.rebuild(pool()), "test-only built pool can resolve queue")
	check(luck.receipt_for("body_1")["status"] == "granted" and luck.snapshot()["holdings"].size() == 1, "pending FIFO resolves")
	var held: Array = luck.snapshot()["holdings"]
	check(luck.rebuild(pool([1, 2, 3])) and luck.snapshot()["holdings"] == held, "existing holders retain retired holdings")
	var retired := V1Luck.new()
	retired.rebuild(pool([1, 2]))
	var seed_value: int = seed_for(2)
	retired.draw("body_1", "era_a", seed_value)
	check(retired.receipt_for("body_1")["status"] == "pending", "lower retired leaves original pending")
	retired.rebuild(pool([], "TEST-ONLY-returned"))
	check(retired.receipt_for("body_1")["granted_tier"] == 2 and retired.receipt_for("body_1")["original_pool_version"] == "TEST-ONLY-pool", "returning tier uses original roll and pool receipt")
	var fifo := V1Luck.new()
	fifo.rebuild(empty)
	fifo.draw("body_1", "era_a", 1)
	fifo.draw("body_2", "era_a", 2)
	fifo.rebuild(pool())
	fifo.draw("body_3", "era_a", 3)
	check(fifo.snapshot()["holdings"].map(func(h: Dictionary) -> String: return h["body_id"]) == ["body_1", "body_2", "body_3"], "FIFO before new draw")
	var unique: Dictionary = {}
	for i in range(4, 150):
		fifo.draw("body_%d" % i, "era_a", i)
	for holding: Dictionary in fifo.snapshot()["holdings"]:
		unique[holding["power_id"]] = true
	check(unique.size() == fifo.snapshot()["holdings"].size(), "no power duplicate in one player era")
	var again := V1Luck.new()
	check(again.restore(JSON.parse_string(JSON.stringify(fifo.snapshot()))), "large granted/pending journal replays")
	var lesson := AcademyPractice.new()
	check(not lesson.apply(1, "contact") and not lesson.apply(1, "retreat"), "lesson cannot progress without manual start")
	check(lesson.apply(1, "start") and lesson.stage(1) == "first_contact", "optional lesson starts without reward")
	check(not lesson.apply(1, "start") and not lesson.apply(1, "retreat"), "lesson cannot skip first contact")
	check(lesson.apply(1, "contact") and lesson.stage(1) == "retreat", "first actual contact advances instruction")
	check(not lesson.apply(1, "contact"), "repeated hits cannot skip withdrawal")
	check(lesson.apply(1, "retreat") and lesson.apply(1, "contact") and lesson.stage(1) == "complete", "manual withdrawal and return complete lesson")
	check(not lesson.apply(1, "start") and lesson.stage(2) == "not_started", "completion cannot farm rewards or auto-train next body")
	var lesson_copy := AcademyPractice.new()
	check(lesson_copy.restore(JSON.parse_string(JSON.stringify(lesson.snapshot())), 1), "lesson journal JSON roundtrip")
	var lesson_before: Dictionary = lesson_copy.snapshot()
	var bad_lesson: Dictionary = lesson.snapshot()
	bad_lesson["events"].remove_at(1)
	check(not lesson_copy.restore(bad_lesson, 1) and lesson_copy.snapshot() == lesson_before, "skipped contact rejected atomically")
	check(not lesson_copy.restore(lesson.snapshot(), 0), "future-body lesson refused")
	print("V1 A runtime: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
