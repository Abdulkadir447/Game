class_name LocalLifeSettlement
extends RefCounted
## Local process only; no hosted fallback, no semantic/reference scorer.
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


func observe(body_number: int, approval: Dictionary, life: Array, hunt: Array) -> void:
	var body: String = "body_%d" % body_number
	if not bodies.has(body):
		bodies[body] = {"definitions": {}, "hashes": [], "events": []}
	var state: Dictionary = bodies[body]
	var version: int = 0
	if not approval.is_empty():
		var hash_value: String = str(approval["envelope_hash"])
		if not hash_value in state["hashes"]:
			state["hashes"].append(hash_value)
			var definition: Dictionary = {"text": approval["draft"]["definition"], "clauses": {"definition": approval["draft"]["definition"]}}
			if approval["source"] == "default-applied":
				definition["default_applied"] = true
				definition["frozen_role_expectation_reference"] = approval["role_reference"]
			state["definitions"][str(state["hashes"].size())] = definition
		version = state["hashes"].find(hash_value) + 1
	for source: String in ["life", "hunt"]:
		var journal: Array = life if source == "life" else hunt
		for i in range(int(cursors[source]), journal.size()):
			var action: String = str(journal[i])
			var scorable: bool = not (source == "life" and (action == "equip" or action.begins_with("body:")))
			var event: Dictionary = {"id": "%s-%s-%d" % [body, source, i], "body_id": body, "text": source + ":" + action, "definition_version": version, "scorable": scorable}
			if scorable:
				# Ordinary action, no inferred achievement, danger multiplier or legacy score.
				event.merge({"stakes": 1, "impact_kind": "none", "penalty_evidence": "none"})
			state["events"].append(event)
		cursors[source] = journal.size()
	bodies[body] = state


func settle(body_number: int, outcome: String, retry: bool = false) -> Dictionary:
	var body: String = "body_%d" % body_number
	if receipts.has(body) and not retry:
		return receipts[body].duplicate(true)
	# A granted receipt is immutable. Retry never permits a second award.
	if receipts.has(body) and receipts[body].get("result", {}).get("status") == "provisional":
		return receipts[body].duplicate(true)
	var state: Dictionary = bodies.get(body, {"definitions": {}, "events": []})
	var envelope: Dictionary = {"schema": 1, "body_id": body, "definitions": state["definitions"], "events": state["events"], "outcome": outcome, "coverage": "engine_journals_only"}
	var packet: Dictionary = bridge(envelope)
	if packet.get("body_id") != body or packet.get("provisional") != true or not packet.get("result") is Dictionary:
		packet = {"body_id": body, "provisional": true, "award": 0, "result": {"status": "pending", "provisional": true, "reason": "local_python_bridge_unavailable"}}
	receipts[body] = packet.duplicate(true)
	return packet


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
	cursors = value["cursors"].duplicate()
	receipts = value["receipts"].duplicate(true)
	return true
