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


static func good_context() -> Dictionary:
	return {"alive": true, "paused": false, "living": false, "distance": 1.0, "surface": true, "prepared_sample": true, "lit": true, "thin_surface": true, "chalk": 2, "prepared_wick": true, "dry": true, "fuel": 2, "ordinary_object": true, "temperature": 35.0, "samples": 2, "visited_marks": 2, "target": [0.0, 1.0, 0.0]}


func _run() -> void:
	var catalogue: Dictionary = PowerRuntime.catalogue()
	check(catalogue.size() == 8, "exactly eight implemented powers, no proposal auto-enrolment")
	var tiers: Dictionary = {1: 0, 2: 0}
	var invalid_contexts: Dictionary = {"trail_dot": {"surface": false}, "sample_glint": {"lit": false}, "hollow_tap": {"thin_surface": false}, "chalk_edge": {"chalk": 0}, "wick_spark": {"fuel": 0}, "cool_palm": {"temperature": 20}, "route_link": {"visited_marks": 1}, "compare_lens": {"samples": 1}}
	for id: String in catalogue:
		var e: Dictionary = catalogue[id]
		tiers[int(e["tier"])] += 1
		var power := PowerRuntime.new()
		check(not power.grant(id, 3), id + " rejects unsupported T3 grant")
		check(power.activate(id, "test-scene", good_context()).get("ok") == false, id + " cannot use unowned power")
		if int(e["tier"]) == 2:
			check(not power.grant(id, 1) and power.owned.is_empty(), id + " T2 never granted at T1")
		check(power.grant(id, int(e["tier"])), id + " starts at exact awarded tier")
		var before: Dictionary = power.snapshot()
		var bad: Dictionary = good_context()
		bad.merge(invalid_contexts[id], true)
		check(power.activate(id, "test-scene", bad).get("ok") == false and power.snapshot() == before, id + " persistent limitation denies without spending")
		bad = good_context()
		bad["living"] = true
		check(power.activate(id, "test-scene", bad).get("ok") == false and power.snapshot() == before, id + " cannot target creatures")
		bad = good_context()
		bad["paused"] = true
		check(power.activate(id, "test-scene", bad).get("ok") == false, id + " pause blocks activation")
		bad = good_context()
		bad["temperature"] = []
		check(power.activate(id, "test-scene", bad).get("reason") == "invalid_engine_context" and power.snapshot() == before, id + " malformed replay context fails closed")
		var result: Dictionary = power.activate(id, "test-scene", good_context())
		check(result.get("ok") == true and power.focus == 12 - int(e["focus_cost"]) and result["duration"] == e["duration_seconds"], id + " activation spends declared finite focus")
		before = power.snapshot()
		check(power.activate(id, "test-scene", good_context()).get("ok") == false and power.snapshot() == before, id + " cooldown denies repeat atomically")
		power.tick(float(e["cooldown_seconds"]))
		if int(e["uses_per_scene"]) == 2:
			check(power.activate(id, "test-scene", good_context()).get("ok") == true, id + " second scene use after cooldown")
			power.tick(float(e["cooldown_seconds"]))
		before = power.snapshot()
		check(power.activate(id, "test-scene", good_context()).get("reason") == "scene_use_limit" and power.snapshot() == before, id + " per-scene cap enforced")
		var copy := PowerRuntime.new()
		check(copy.restore(JSON.parse_string(JSON.stringify(before)), {id: int(e["tier"])}, 1), id + " costs/cooldowns/use caps replay after save")
		var forged: Dictionary = before.duplicate(true)
		forged["focus"] = 12
		check(not copy.restore(forged, {id: int(e["tier"])}, 1), id + " saved focus refill rejected")
		check(EraLedger.canonical(copy.snapshot()) == EraLedger.canonical(before), id + " refused replay is atomic across JSON numeric types")
		power.focus = 0 # engine-only exhaustion fixture
		check(power.activate(id, "different-scene", good_context()).get("reason") == "insufficient_focus", id + " finite costs cannot be bypassed in another scene")
	check(tiers == {1: 6, 2: 2}, "six T1 and two T2 implementations")
	var published: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/eligible_powers_v1.json"))
	var seen_t2: bool = false
	var seen_t1: bool = false
	var seen_t3: bool = false
	for seed_value in range(300):
		var luck := V1Luck.new()
		luck.rebuild(published)
		var receipt: Dictionary = luck.draw("body_1", "era-test", seed_value)["receipt"]
		if int(receipt["original_rolled_tier"]) == 3:
			seen_t3 = true
			check(receipt["status"] == "pending", "unbuilt T3 stays pending, no lower-tier substitution")
		else:
			var tier: int = int(receipt["granted_tier"])
			check(tier == int(receipt["original_rolled_tier"]) and tier == int(catalogue[receipt["power_id"]]["tier"]), "real weighted draw never awards a T2 implementation as T1")
			seen_t1 = seen_t1 or tier == 1
			seen_t2 = seen_t2 or tier == 2
	check(seen_t1 and seen_t2 and seen_t3, "fixed seeds exercise T1 T2 and dry T3 buckets")
	var dry := V1Luck.new()
	dry.rebuild({"version": "TEST-ONLY-dry", "entries": [], "retired": []})
	var original: Dictionary = dry.draw("body_1", "era-test", 12)["receipt"]
	for i in range(20):
		dry.draw("body_1", "era-test", i)
	check(dry.snapshot()["receipts"].size() == 1 and dry.receipt_for("body_1") == original, "one draw per body is stricter than pending cap three, never free repeat draws")
	print("Eight power tranche: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
