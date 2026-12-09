extends SceneTree
var passed: int = 0
var failed: int = 0


func check(value: bool, label: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func _initialize() -> void:
	var review := StructuralReview.new()
	var draft: Dictionary = {"definition": "I practise blade control.\nRole reconciliation: I follow my chosen commitments.", "traits": ["trait_0001", "trait_0005"], "background": "", "physical_reasons": {}}
	var first: Dictionary = review.submit(1, "extra", draft, "common")["approval"]
	var recorder := LocalLifeSettlement.new()
	recorder.bind_sources(1, first)
	for source: String in LocalLifeSettlement.REQUIRED_SOURCES:
		recorder.capture(1, first, source, "test action")
	check(recorder.coverage(1)["ok"] and recorder.coverage(1)["unreviewed"].is_empty(), "all widened sources stamp contemporaneous definition; zero-unreviewed gate")
	check(recorder.coverage(1)["counts"].size() == LocalLifeSettlement.REQUIRED_SOURCES.size(), "spatial combat world opportunity and original sources all represented")
	review.reopen(1)
	draft["definition"] = "I gather timber.\nRole reconciliation: I follow this new commitment."
	var second: Dictionary = review.submit(1, "extra", draft, "common")["approval"]
	recorder.capture(1, second, "world", "gather")
	var events: Array = recorder.bodies["body_1"]["events"]
	check(events[0]["definition_version"] == 1 and events.back()["definition_version"] == 2, "earlier act keeps definition1 when later act uses definition2")
	var restored := LocalLifeSettlement.new()
	check(restored.restore(recorder.snapshot()) and restored.coverage(1)["ok"], "expanded source and definition stamps persist")
	var unreviewed := LocalLifeSettlement.new()
	unreviewed.bind_sources(1, {})
	unreviewed.capture(1, {}, "combat", "sword_started")
	unreviewed.observe(1, first, [], [])
	check(not unreviewed.coverage(1)["ok"] and unreviewed.bodies["body_1"]["events"][0]["definition_version"] == 0, "unreviewed act stays at version0 after a later approval")
	var blocked: Dictionary = LocalLifeSettlement.bridge(unreviewed.envelope(1, "Life ended"))
	check(blocked.get("result", {}).get("reason") == "recorder_coverage_gate_failed", "coverage gate blocks before any backend/model can be called")
	var capacity := LocalLifeSettlement.new()
	capacity.bind_sources(1, first)
	check(LocalLifeSettlement.MAX_BODY_EVENTS == 1024, "per-body journal capacity is1024, not256")
	for i in range(1024):
		capacity.capture(1, first, "combat", "sword_started", true, {"distance": 1.234567, "target": "dummy"})
	check(capacity.coverage(1)["ok"] and capacity.bodies["body_1"]["events"].size() == 1024, "all1024 contemporaneous acts retained without truncation")
	var prepared: Dictionary = capacity.prepare_manual(1, "Capacity unit life ended")
	check(prepared.get("ok") and prepared.get("request", {}).get("events", []).size() == 1024, "offline manual transport prepares all1024 acts, not a model-sized slice")
	capacity.capture(1, first, "combat", "one too many")
	check(not capacity.coverage(1)["ok"] and capacity.coverage(1)["dropped"] == 1, "1025th act faults loudly rather than silently dropping score")
	check(capacity.prepare_manual(1, "Overflow").get("reason") == "recorder_coverage_gate_failed", "overflow blocks actual manual preparation")
	print("Recorder: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
