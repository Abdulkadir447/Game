class_name PowerRuntime
extends RefCounted
signal evidence_recorded(event: Dictionary)
## Eight real support powers. Engine context, not player text, supplies target facts.
## Tuning is an explicit first-playtest tranche, not Faith or final balance.
var clock: float = 0.0
var body: int = 1
var focus: int = 12
var owned: Dictionary = {}
var uses: Dictionary = {}
var ready_at: Dictionary = {}
var journal: Array = []


static func catalogue() -> Dictionary:
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/eligible_powers_v1.json"))
	var result: Dictionary = {}
	for entry: Dictionary in pool["entries"]:
		result[entry["id"]] = entry
	return result


func grant(id: String, tier: int) -> bool:
	var entry: Dictionary = catalogue().get(id, {})
	# Never assign a T2 implementation to a T1 grant, or silently downgrade T3.
	if entry.is_empty() or tier != int(entry["tier"]):
		return false
	owned[id] = tier
	return true


func tick(seconds: float) -> void:
	if is_finite(seconds) and seconds >= 0:
		clock += seconds


func activate(id: String, scene_id: String, context: Dictionary) -> Dictionary:
	var e: Dictionary = catalogue().get(id, {})
	if e.is_empty() or owned.get(id, 0) != int(e["tier"]):
		return {"ok": false, "reason": "power_not_owned_at_required_tier"}
	if scene_id.is_empty() or context.get("alive") != true or context.get("paused") != false:
		return {"ok": false, "reason": "inactive_gameplay"}
	if clock < float(ready_at.get(id, 0)):
		return {"ok": false, "reason": "cooldown"}
	var key: String = scene_id + ":" + id
	if int(uses.get(key, 0)) >= int(e["uses_per_scene"]):
		return {"ok": false, "reason": "scene_use_limit"}
	if focus < int(e["focus_cost"]):
		return {"ok": false, "reason": "insufficient_focus"}
	if not _valid_context(context):
		return {"ok": false, "reason": "invalid_engine_context"}
	var reason: String = _limitation(id, context)
	if not reason.is_empty():
		return {"ok": false, "reason": reason}
	focus -= int(e["focus_cost"])
	uses[key] = int(uses.get(key, 0)) + 1
	ready_at[id] = clock + float(e["cooldown_seconds"])
	var result: Dictionary = {"ok": true, "id": id, "tier": e["tier"], "cost": e["focus_cost"], "duration": e["duration_seconds"], "effect": id, "limitation": e["limitation"]}
	journal.append({"clock": clock, "scene": scene_id, "context": context.duplicate(true), "result": result.duplicate(true)})
	evidence_recorded.emit(journal.back().duplicate(true))
	return result


static func _valid_context(c: Dictionary) -> bool:
	for key: String in ["alive", "paused", "living", "surface", "prepared_sample", "lit", "thin_surface", "prepared_wick", "dry", "ordinary_object"]:
		if not c.get(key) is bool:
			return false
	for key: String in ["distance", "temperature"]:
		if not (c.get(key) is int or c.get(key) is float) or not is_finite(float(c[key])):
			return false
	for key: String in ["chalk", "fuel", "samples", "visited_marks"]:
		if not JudgeContract.whole(c.get(key)) or int(c[key]) < 0:
			return false
	if not c.get("target") is Array or c["target"].size() != 3:
		return false
	for number: Variant in c["target"]:
		if not (number is int or number is float) or not is_finite(float(number)):
			return false
	return true


static func _limitation(id: String, c: Dictionary) -> String:
	if c.get("living", false) == true:
		return "no_living_targets"
	if id == "route_link":
		return "requires_two_visited_marks" if int(c.get("visited_marks", 0)) < 2 else ""
	if not (c.get("distance") is float or c.get("distance") is int) or not is_finite(float(c["distance"])) or float(c["distance"]) < 0 or float(c["distance"]) > 2.5:
		return "target_out_of_reach"
	match id:
		"trail_dot":
			return "requires_visible_solid_surface" if c.get("surface") != true else ""
		"sample_glint":
			return "requires_lit_prepared_sample" if c.get("prepared_sample") != true or c.get("lit") != true else ""
		"hollow_tap":
			return "requires_thin_inanimate_surface" if c.get("thin_surface") != true else ""
		"chalk_edge":
			return "requires_surface_and_real_chalk" if c.get("surface") != true or int(c.get("chalk", 0)) < 1 else ""
		"wick_spark":
			return "requires_prepared_dry_wick_and_fuel" if c.get("prepared_wick") != true or c.get("dry") != true or int(c.get("fuel", 0)) < 1 else ""
		"cool_palm":
			return "requires_ordinary_warm_object" if c.get("ordinary_object") != true or float(c.get("temperature", 0)) <= 20 else ""
		"compare_lens":
			return "requires_two_lit_prepared_samples" if int(c.get("samples", 0)) < 2 or c.get("lit") != true else ""
	return "unsupported_power"


func snapshot() -> Dictionary:
	return {"schema": 1, "body": body, "clock": clock, "focus": focus, "owned": owned.duplicate(), "uses": uses.duplicate(), "ready_at": ready_at.duplicate(), "journal": journal.duplicate(true)}


func restore(value: Variant, grants: Dictionary, expected_body: int) -> bool:
	if not value is Dictionary or value.get("schema") != 1 or value.get("body") != expected_body or not value.get("journal") is Array or value["journal"].size() > 16 or not (value.get("clock") is float or value.get("clock") is int) or not is_finite(float(value["clock"])) or float(value["clock"]) < 0:
		return false
	var candidate := PowerRuntime.new()
	candidate.body = expected_body
	for id: String in grants:
		if not candidate.grant(id, int(grants[id])):
			return false
	for event: Variant in value["journal"]:
		if not event is Dictionary or not event.get("context") is Dictionary or not event.get("result") is Dictionary or not event.get("scene") is String or not (event.get("clock") is float or event.get("clock") is int) or not is_finite(float(event["clock"])) or float(event["clock"]) < candidate.clock:
			return false
		candidate.tick(float(event["clock"]) - candidate.clock)
		if candidate.activate(str(event["result"].get("id", "")), event["scene"], event["context"]) != event["result"]:
			return false
	if float(value["clock"]) < candidate.clock:
		return false
	candidate.tick(float(value["clock"]) - candidate.clock)
	if EraLedger.canonical(candidate.snapshot()) != EraLedger.canonical(value):
		return false
	body = candidate.body
	clock = candidate.clock
	focus = candidate.focus
	owned = candidate.owned
	uses = candidate.uses
	ready_at = candidate.ready_at
	journal = candidate.journal
	return true
