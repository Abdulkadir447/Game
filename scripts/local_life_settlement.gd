class_name LocalLifeSettlement
extends RefCounted
## Local process only; explicit local-model or offline per-act manual source.
## No hosted fallback; manual/reference input is never model quality evidence.
var bodies: Dictionary = {}
var cursors: Dictionary = {"life": 0, "hunt": 0}
var receipts: Dictionary = {}


static func bridge(value: Dictionary, verify_only: bool = false) -> Dictionary:
	var python: String = OS.get_environment("EDENVALE_JUDGE_PYTHON")
	if python.is_empty():
		python = "python3"
	var stem: String = "user://local-judge-%d" % Time.get_ticks_usec()
	var input: String = ProjectSettings.globalize_path(stem + ".input.json")
	var output: String = ProjectSettings.globalize_path(stem + ".output.json")
	var file := FileAccess.open(input, FileAccess.WRITE)
	if file == null:
		return {}
	file.store_string(JSON.stringify(value))
	file.close()
	var args := PackedStringArray([ProjectSettings.globalize_path("res://tools/local_death_settlement.py"), "--input", input, "--output", output])
	if verify_only:
		args.append("--verify")
	var diagnostics: Array = []
	var exit_code: int = OS.execute(python, args, diagnostics, false)
	var result: Variant = null
	if exit_code == 0 and FileAccess.file_exists(output):
		result = JSON.parse_string(FileAccess.get_file_as_string(output))
	DirAccess.remove_absolute(input)
	if FileAccess.file_exists(output):
		DirAccess.remove_absolute(output)
	return result if result is Dictionary else {}


static func verify(packet: Dictionary) -> bool:
	return bridge(packet, true).get("verified") == true


const REQUIRED_SOURCES: Array[String] = ["life", "hunt", "spatial", "combat", "world", "opportunity", "practice", "power", "academy"]
const MAX_BODY_EVENTS: int = 1024


func _version(body_number: int, approval: Dictionary) -> int:
	var body: String = "body_%d" % body_number
	if not bodies.has(body):
		bodies[body] = {"definitions": {}, "hashes": [], "events": [], "sources": [], "dropped": 0}
	var state: Dictionary = bodies[body]
	if approval.is_empty():
		return 0
	var hash_value: String = str(approval["envelope_hash"])
	if not hash_value in state["hashes"]:
		state["hashes"].append(hash_value)
		var definition: Dictionary = {"text": approval["draft"]["definition"], "clauses": {"definition": approval["draft"]["definition"]}}
		if approval["source"] == "default-applied":
			definition["default_applied"] = true
			definition["frozen_role_expectation_reference"] = approval["role_reference"]
		state["definitions"][str(state["hashes"].size())] = definition
	return state["hashes"].find(hash_value) + 1


func bind_sources(body_number: int, approval: Dictionary) -> void:
	_version(body_number, approval)
	bodies["body_%d" % body_number]["sources"] = REQUIRED_SOURCES.duplicate()


static func _stable_context(value: Variant) -> Variant:
	# Context only (not stakes, prices or scores): decimal text avoids cross-runtime
	# JSON/ConfigFile float rounding changing the frozen request/packet hashes.
	if value is float:
		return String.num(value, 6)
	if value is Array:
		var result: Array = []
		for item: Variant in value:
			result.append(_stable_context(item))
		return result
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[key] = _stable_context(value[key])
		return result
	return value


func capture(body_number: int, approval: Dictionary, source: String, text: String, scorable: bool = true, detail: Dictionary = {}) -> void:
	var version: int = _version(body_number, approval)
	var body: String = "body_%d" % body_number
	var state: Dictionary = bodies[body]
	if state["events"].size() >= MAX_BODY_EVENTS:
		state["dropped"] = int(state.get("dropped", 0)) + 1
		return # Capacity is a settlement-blocking fault, never silent underscoring.
	var event: Dictionary = {"id": "%s-%s-%d" % [body, source, state["events"].size()], "body_id": body, "text": source + ":" + text, "definition_version": version, "scorable": scorable, "source": source, "recorded_at": Time.get_datetime_string_from_system(true) + "Z", "detail": _stable_context(detail)}
	if scorable:
		event.merge({"stakes": 1, "impact_kind": "none", "penalty_evidence": "none"})
		if detail.has("passivity_units"):
			event["penalty_evidence"] = "passivity"
			event["passivity_units"] = detail["passivity_units"]
	state["events"].append(event)


func observe(body_number: int, approval: Dictionary, life: Array, hunt: Array) -> void:
	_version(body_number, approval)
	for source: String in ["life", "hunt"]:
		var journal: Array = life if source == "life" else hunt
		for i in range(int(cursors[source]), journal.size()):
			var action: String = str(journal[i])
			var scorable: bool = not (source == "life" and (action == "equip" or action.begins_with("body:") or action.begins_with("v1_body:") or action == "forest_hit"))
			if source == "hunt" and action.begins_with("defeat:"):
				scorable = false # consequence of an already-recorded combat act
			capture(body_number, approval, source, action, scorable)
		cursors[source] = journal.size()


func coverage(body_number: int) -> Dictionary:
	var state: Dictionary = bodies.get("body_%d" % body_number, {})
	var missing: Array = []
	for source: String in REQUIRED_SOURCES:
		if not source in state.get("sources", []):
			missing.append(source)
	if state.get("legacy_gap", false):
		missing.append("historical_capture_gap")
	var unreviewed: Array = []
	var counts: Dictionary = {}
	for event: Dictionary in state.get("events", []):
		var source: String = event.get("source", "legacy")
		counts[source] = int(counts.get(source, 0)) + 1
		if event["scorable"] and (int(event["definition_version"]) == 0 or not state["definitions"].has(str(int(event["definition_version"])))):
			unreviewed.append(event["id"])
	return {"ok": missing.is_empty() and unreviewed.is_empty() and int(state.get("dropped", 0)) == 0 and not state.get("legacy_gap", false), "missing_sources": missing, "unreviewed": unreviewed, "dropped": state.get("dropped", 0), "counts": counts}


func envelope(body_number: int, outcome: String) -> Dictionary:
	var body: String = "body_%d" % body_number
	var state: Dictionary = bodies.get(body, {"definitions": {}, "events": []})
	return {"schema": 1, "body_id": body, "definitions": state["definitions"], "events": state["events"], "outcome": outcome, "coverage": "live-instrumented-v2", "coverage_gate": coverage(body_number)}


func settle(body_number: int, outcome: String, retry: bool = false) -> Dictionary:
	var body: String = "body_%d" % body_number
	if receipts.has(body) and not retry:
		return receipts[body].duplicate(true)
	# A granted receipt is immutable. Retry never permits a second award.
	if receipts.has(body) and receipts[body].get("result", {}).get("status") == "provisional":
		return receipts[body].duplicate(true)
	var state: Dictionary = bodies.get(body, {"definitions": {}, "events": []})
	var packet: Dictionary = bridge(envelope(body_number, outcome))
	if packet.get("body_id") != body or packet.get("provisional") != true or not packet.get("result") is Dictionary:
		packet = {"body_id": body, "provisional": true, "award": 0, "result": {"status": "pending", "provisional": true, "reason": "local_python_bridge_unavailable"}}
	receipts[body] = packet.duplicate(true)
	return packet


func prepare_manual(body_number: int, outcome: String) -> Dictionary:
	var value: Dictionary = envelope(body_number, outcome)
	value["operation"] = "prepare"
	return bridge(value)


func submit_manual(body_number: int, outcome: String, submission: Dictionary) -> Dictionary:
	var body: String = "body_%d" % body_number
	if receipts.has(body) and receipts[body].get("result", {}).get("status") == "provisional":
		return {"ok": false, "error": "settlement_already_locked"}
	var value: Dictionary = envelope(body_number, outcome)
	value["manual"] = submission.duplicate(true)
	var packet: Dictionary = bridge(value)
	if packet.get("source") != "manual" or packet.get("result", {}).get("status") != "provisional" or not verify(packet):
		return {"ok": false, "error": packet.get("result", {}).get("reason", "invalid_manual_settlement")}
	receipts[body] = packet.duplicate(true)
	return {"ok": true, "packet": packet}


func snapshot() -> Dictionary:
	return {"schema": 1, "bodies": bodies.duplicate(true), "cursors": cursors.duplicate(), "receipts": receipts.duplicate(true)}


func restore(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 4 or value.get("schema") != 1 or not value.get("bodies") is Dictionary or not value.get("receipts") is Dictionary or not value.get("cursors") is Dictionary:
		return false
	for source: String in ["life", "hunt"]:
		if not JudgeContract.whole(value["cursors"].get(source)) or int(value["cursors"][source]) < 0:
			return false
	for body: Variant in value["bodies"]:
		var state: Variant = value["bodies"][body]
		if not body is String or not state is Dictionary or not state.get("definitions") is Dictionary or not state.get("hashes") is Array or not state.get("events") is Array:
			return false
		for event: Variant in state["events"]:
			if not event is Dictionary or event.get("body_id") != body or not event.get("text") is String or not event.get("scorable") is bool or not JudgeContract.whole(event.get("definition_version")):
				return false
	for body: Variant in value["receipts"]:
		var packet: Variant = value["receipts"][body]
		if not packet is Dictionary or packet.get("body_id") != body or packet.get("provisional") != true or not packet.get("result") is Dictionary:
			return false
		if packet["result"].get("status") == "provisional":
			if not verify(packet):
				return false
		elif packet["result"].get("status") != "pending" or packet.get("award") != 0:
			return false
	bodies = value["bodies"].duplicate(true)
	for body: String in bodies:
		if not bodies[body].has("sources"):
			bodies[body]["legacy_gap"] = true
	cursors = value["cursors"].duplicate()
	receipts = value["receipts"].duplicate(true)
	return true
