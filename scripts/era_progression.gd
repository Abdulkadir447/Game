class_name EraProgression
extends RefCounted
## World-side rules, called only by trusted simulation code, never dialogue/model output.
## Facts are recorded separately from claims. Production achievement criteria are unset.
var _policy: Dictionary
var _facts: Dictionary = {}
var _certificates: Dictionary = {}
var _pending: Dictionary = {}
var _gate_dimensions: Array[String] = []


func _init(approved_policy: Dictionary = {}) -> void:
	_policy = approved_policy.duplicate(true)


func policy_hash() -> String:
	return _canonical(_policy).sha256_text()


static func _canonical(value: Variant) -> String:
	return JSON.stringify(_normal(value), "", true)


static func _normal(value: Variant) -> Variant:
	if value is float and is_finite(value) and value == floorf(value) and absf(value) <= 9007199254740991.0:
		return int(value)
	if value is Array:
		var result: Array = []
		for item: Variant in value:
			result.append(_normal(item))
		return result
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[key] = _normal(value[key])
		return result
	return value


func _approved() -> bool:
	return _policy.get("approved") == true and _policy.get("version") is String and not str(_policy["version"]).is_empty() and _policy.get("criteria") is Dictionary and not _policy["criteria"].is_empty()


func record_fact(id: String, kind: String, scope: String, details: Dictionary, public: bool, era: String, sequence: int) -> bool:
	if id.is_empty() or kind.is_empty() or scope.is_empty() or _facts.has(id):
		return false
	if kind == "discovery":
		if not details.get("domain") in ["technology", "magic", "institutions", "mixed"] or not details.get("finding_id") is String or str(details["finding_id"]).is_empty():
			return false
	if _approved() and kind == _policy.get("dimension_peak_fact_kind"):
		if not details.get("dimension_id") is String or str(details["dimension_id"]).is_empty():
			return false
		if not details["dimension_id"] in _gate_dimensions:
			_gate_dimensions.append(details["dimension_id"])
	_facts[id] = {"id": id, "kind": kind, "scope": scope, "details": details.duplicate(true), "public": public, "era": era, "sequence": sequence}
	return true


func certify(id: String, achiever_id: String, achiever_kind: String, category: String, evidence: Array[String], era: String, sequence: int) -> bool:
	if not _approved() or id.is_empty() or achiever_id.is_empty() or not achiever_kind in ["player", "npc"] or _certificates.has(id):
		return false
	var criterion: Variant = _policy["criteria"].get(category)
	if not criterion is Dictionary or criterion.get("scope") != "humanity":
		return false
	var required: Variant = criterion.get("required_fact_kinds")
	if not required is Array or required.is_empty() or evidence.is_empty():
		return false
	var found: Dictionary = {}
	var seen: Dictionary = {}
	for fact_id: String in evidence:
		if seen.has(fact_id) or not _facts.has(fact_id):
			return false
		var fact: Dictionary = _facts[fact_id]
		if fact["era"] != era or fact["scope"] != criterion["scope"] or int(fact["sequence"]) >= sequence:
			return false
		seen[fact_id] = true
		found[fact["kind"]] = true
	for kind: Variant in required:
		if not kind is String or kind.is_empty() or not found.has(kind):
			return false
	var certificate: Dictionary = {"id": id, "achiever_id": achiever_id, "achiever_kind": achiever_kind, "category": category, "evidence": evidence.duplicate(), "era": era, "sequence": sequence, "policy_version": _policy["version"]}
	_certificates[id] = certificate
	if _pending.is_empty():
		_pending = certificate.duplicate(true)
	return true


func certificate(id: String) -> Dictionary:
	return _certificates.get(id, {}).duplicate(true)


func status() -> Dictionary:
	return {"achievement_policy_configured": _approved(), "pending_achievement": _pending.duplicate(true), "fact_count": _facts.size(), "certified_achievements": _certificates.size(), "open_gate_dimensions": _gate_dimensions.duplicate(), "discoveries": discoveries()}


func discoveries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids: Array = _facts.keys()
	ids.sort()
	for id: String in ids:
		if _facts[id]["kind"] == "discovery":
			result.append(_facts[id].duplicate(true))
	return result


func transition_on_player_death(era: String, death_sequence: int, ordinal: int) -> Dictionary:
	if _pending.is_empty() or _pending["era"] != era or int(_pending["sequence"]) >= death_sequence:
		return {}
	# No player-selected next-era ID, fixed ladder, preset technology tier or free
	# discoveries. Only accumulated world evidence contributes to this descriptor.
	var ids: Array = _facts.keys()
	ids.sort()
	var facts: Array = []
	for id: String in ids:
		facts.append(_facts[id].duplicate(true))
	var fingerprint: String = _canonical({"previous_era": era, "ordinal": ordinal, "facts": facts}).sha256_text()
	var result: Dictionary = {
		"era": "emergent_%d_%s" % [ordinal, fingerprint.substr(0, 16)],
		"display_name": "Emergent era %d" % ordinal,
		"previous_era": era,
		"achievement_id": _pending["id"],
		"world_evidence_hash": fingerprint,
		"discovery_fact_ids": discoveries().map(func(f: Dictionary) -> String: return str(f["id"])),
		"open_gate_dimensions": _gate_dimensions.duplicate(),
		"cause": "major_achievement_then_player_death"
	}
	_pending.clear()
	return result
