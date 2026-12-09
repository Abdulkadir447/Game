class_name StructuralReview
extends RefCounted
## Structural checks ONLY. No tokenizer, semantic/PG certification or Judge call.
## Each rejection exposes code, field, 1-based line and exact original text.
var _events: Array = []
var _bodies: Dictionary = {}
var first_death: bool = false


static func vocabulary() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/structural_review_v1.json"))


static func rules_hash() -> String:
	return EraLedger.canonical({"rulebook": V1Rulebook.rule_hash(), "structural": vocabulary()}).sha256_text()


static func _error(code: String, field: String, line: int, text: String) -> Dictionary:
	return {"code": code, "field": field, "line": line, "text": text}


static func inspect(draft: Dictionary, band: String) -> Array:
	var errors: Array = []
	var definition: String = str(draft.get("definition", ""))
	var traits: Array = draft.get("traits", [])
	var words: Dictionary = vocabulary()
	if definition.length() > 2048:
		errors.append(_error("R1", "definition", definition.substr(0, 2048).count("\n") + 1, definition.substr(2048)))
	if traits.size() > 8:
		for i in range(8, traits.size()):
			errors.append(_error("R2", "traits", i + 1, str(TraitCatalogue.entry(str(traits[i])).get("label", traits[i]))))
	if traits.size() < 2:
		errors.append(_error("R3", "traits", traits.size() + 1, ""))
	var seen: Dictionary = {}
	var physical: Dictionary = draft.get("physical_reasons", {})
	for i in range(traits.size()):
		var raw: String = str(traits[i])
		var exact: String = str(TraitCatalogue.entry(raw).get("label", raw))
		var label: String = exact.strip_edges().to_lower()
		if label in words["vague_traits"]:
			errors.append(_error("R4", "traits", i + 1, exact))
		var group_key: String = label
		for group: Array in words["synonym_groups"]:
			if label in group:
				group_key = str(group[0])
		if seen.has(group_key):
			errors.append(_error("R7", "traits", i + 1, exact))
		seen[group_key] = true
		if label in words["physical_traits"]:
			var reason: String = str(physical.get(raw, ""))
			if not reason.begins_with(band + ":") or reason.trim_prefix(band + ":").strip_edges().is_empty():
				errors.append(_error("R8", "traits", i + 1, exact))
	# R5 checks presence, never quality/coherence: even "I am a hero but." passes.
	var reconciliation: bool = false
	var definition_lines: PackedStringArray = definition.split("\n", true)
	for line: String in definition_lines:
		if line.begins_with(str(words["reconciliation_prefix"])) and not line.trim_prefix(str(words["reconciliation_prefix"])).strip_edges().is_empty():
			reconciliation = true
	if not reconciliation:
		# Empty exact text is an insertion anchor, not an invented quotation.
		errors.append(_error("R5", "definition", definition_lines.size() + 1, ""))
	var background: String = str(draft.get("background", ""))
	var background_lines: PackedStringArray = background.split("\n", true)
	for i in range(background_lines.size()):
		var raw: String = background_lines[i]
		if raw.strip_edges().is_empty():
			continue
		var invalid: bool = false
		# Optional explicit band tags and finite station markers; not semantic inference.
		if raw.begins_with("[") and not raw.begins_with("[" + band + "] "):
			invalid = true
		var text_words := RegEx.new()
		text_words.compile("[\\p{L}]+")
		for found: RegExMatch in text_words.search_all(raw.to_lower()):
			for claimed_band: String in words["band_markers"]:
				if int(V1Rulebook.rules()["creation"]["band_prices"][claimed_band]) > int(V1Rulebook.rules()["creation"]["band_prices"][band]) and found.get_string() in words["band_markers"][claimed_band]:
					invalid = true
		if invalid:
			errors.append(_error("R6", "background", i + 1, raw))
	return errors


func current(body: int) -> Dictionary:
	return _bodies.get(str(body), {"rounds": 0, "approval": {}, "voided": [], "reopened": false, "submissions": []}).duplicate(true)


func submit(body: int, role: String, draft: Dictionary, band: String) -> Dictionary:
	if body < 1 or not role in AcademyStart.ROLES or not V1Rulebook.rules()["creation"]["band_prices"].has(band) or not draft.get("definition") is String or not draft.get("background") is String or not draft.get("traits") is Array or not draft.get("physical_reasons", {}) is Dictionary:
		return {"ok": false, "error": "invalid_review_envelope", "semantic_approval": false}
	for trait_value: Variant in draft["traits"]:
		if not trait_value is String or not TraitCatalogue.has(trait_value):
			return {"ok": false, "error": "unknown_trait_id", "semantic_approval": false}
	var state: Dictionary = current(body)
	if not state["approval"].is_empty():
		return {"ok": false, "error": "approval_locked_reopen_first", "semantic_approval": false}
	var errors: Array = inspect(draft, band)
	state["submissions"].append({"draft": draft.duplicate(true), "errors": errors.duplicate(true)})
	var approved: Dictionary = {}
	var applied: Dictionary = draft.duplicate(true)
	var source: String = "rules-only"
	var notice: String = ""
	if not errors.is_empty():
		state["rounds"] += 1
		if int(state["rounds"]) >= 3:
			var only_reconciliation: bool = true
			for error: Dictionary in errors:
				only_reconciliation = only_reconciliation and error["code"] == "R5"
			# The verbatim default fixes R5 only. It never launders R1–R4/R6–R8.
			if only_reconciliation:
				applied["definition"] += "\n" + str(vocabulary()["reconciliation_prefix"]) + " " + str(V1Rulebook.rules()["review"]["default_reconciliation_clause"])
				if inspect(applied, band).is_empty():
					source = "default-applied"
					notice = V1Rulebook.rules()["review"]["default_notice_verbatim"]
	if errors.is_empty() or source == "default-applied":
		approved = {"body": body, "role": role, "band": band, "definition_hash": str(applied["definition"]).sha256_text(), "envelope_hash": EraLedger.canonical(applied).sha256_text(), "rules_version_hash": rules_hash(), "rulebook_hash": V1Rulebook.rule_hash(), "source": source, "approval_source": source, "semantic_approval": false, "structurally_approved": true, "version": 1, "draft": applied, "role_reference": {"label": role, "scoring_axis": false}, "notice": notice}
		state["approval"] = approved
	_bodies[str(body)] = state
	_events.append({"kind": "submit", "body": body, "role": role, "draft": draft.duplicate(true), "band": band})
	return {"ok": true, "errors": errors, "round": state["rounds"], "approval": approved.duplicate(true), "semantic_approval": false, "notice": notice}


func reopen(body: int) -> bool:
	var state: Dictionary = current(body)
	if first_death or state["reopened"] or state["approval"].is_empty():
		return false
	state["voided"].append(state["approval"].duplicate(true))
	state["approval"] = {}
	state["reopened"] = true
	_bodies[str(body)] = state
	_events.append({"kind": "reopen", "body": body})
	return true


func mark_first_death() -> void:
	if not first_death:
		first_death = true
		_events.append({"kind": "first_death"})


func snapshot() -> Dictionary:
	return {"schema": 1, "rules_version_hash": rules_hash(), "events": _events.duplicate(true), "bodies": _bodies.duplicate(true), "first_death": first_death}


func restore(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema") != 1 or value.get("rules_version_hash") != rules_hash() or not value.get("events") is Array or value["events"].size() > 10000:
		return false
	var candidate := StructuralReview.new()
	for event: Variant in value["events"]:
		if not event is Dictionary:
			return false
		match event.get("kind"):
			"submit":
				if event.size() != 5 or not JudgeContract.whole(event.get("body")) or not event.get("role") is String or not event.get("draft") is Dictionary or not event.get("band") is String or candidate.submit(int(event["body"]), event["role"], event["draft"], event["band"]).get("ok") != true:
					return false
			"reopen":
				if event.size() != 2 or not JudgeContract.whole(event.get("body")) or not candidate.reopen(int(event["body"])):
					return false
			"first_death":
				if event.size() != 1 or candidate.first_death:
					return false
				candidate.mark_first_death()
			_:
				return false
	if EraLedger.canonical(candidate.snapshot()) != EraLedger.canonical(value):
		return false
	_events = candidate._events
	_bodies = candidate._bodies
	first_death = candidate.first_death
	return true


static func personality_count(draft: Dictionary) -> int:
	var count: int = 0
	var physical: Array = vocabulary()["physical_traits"]
	for id: String in draft.get("traits", []):
		if str(TraitCatalogue.entry(id).get("label", id)).to_lower() not in physical:
			count += 1
	return count
