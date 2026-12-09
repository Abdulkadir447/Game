class_name AcademyStart
extends RefCounted
signal evidence_recorded(action: String)
## Per-body optional-school state, independent of Faith and the old life journal.
const ROLES: Array[String] = ["hero", "villain", "extra"]
var body_number: int
var legacy_entry: bool
var role: String = ""
var membership: String = "undecided"
var journal: Array[String] = []
var _luck_policy: Dictionary = {}
var _luck_receipt: Dictionary = {}


func _init(number: int = 1, legacy: bool = false, approved_luck: Dictionary = {}) -> void:
	body_number = number
	legacy_entry = legacy
	_luck_policy = approved_luck.duplicate(true)


func apply(event: String) -> bool:
	if event.begins_with("role:"):
		var value: String = event.trim_prefix("role:")
		if not role.is_empty() or not value in ROLES:
			return false
		role = value
	elif event.begins_with("luck:"):
		var parts: PackedStringArray = event.split(":")
		if parts.size() != 4 or parts[1] != EraLedger.canonical(_luck_policy).sha256_text() or not parts[2].is_valid_int() or not parts[3].is_valid_int():
			return false
		if not _apply_luck(int(parts[2]), int(parts[3])):
			return false
	elif event == "enroll":
		if role.is_empty() or membership != "undecided":
			return false
		membership = "enrolled"
	elif event == "leave":
		if not membership in ["undecided", "enrolled"]:
			return false
		membership = "withdrawn" if membership == "enrolled" else "left"
	else:
		return false
	journal.append(event)
	evidence_recorded.emit(event)
	return true


func starts_on_campus() -> bool:
	return not legacy_entry and membership in ["undecided", "enrolled"]


func extra_luck_status() -> String:
	# Never invent a chance, a cheat catalogue or a full-strength starting power.
	if role != "extra":
		return "not_an_extra"
	if not _luck_receipt.is_empty():
		return "granted" if _luck_receipt["granted"] else "no_grant"
	return "awaiting_approved_chance_and_skill_pool" if not _valid_luck() else "ready"


static func from_events(number: Variant, legacy: Variant, events: Variant, approved_luck: Dictionary = {}) -> AcademyStart:
	if not number is int or number < 1 or not legacy is bool or not events is Array or events.size() > 4:
		return null
	var result := AcademyStart.new(number, legacy, approved_luck)
	for event: Variant in events:
		if not event is String or not result.apply(event):
			return null
	return result


func _valid_luck() -> bool:
	if _luck_policy.get("selection") != "uniform" or _luck_policy.get("approved") != true or not _luck_policy.get("version") is String or str(_luck_policy["version"]).is_empty():
		return false
	var numerator: Variant = _luck_policy.get("numerator")
	var denominator: Variant = _luck_policy.get("denominator")
	var pool: Variant = _luck_policy.get("skill_ids")
	if not JudgeContract.whole(numerator) or not JudgeContract.whole(denominator) or int(denominator) <= 0 or int(numerator) < 0 or int(numerator) > int(denominator):
		return false
	if not pool is Array or pool.is_empty():
		return false
	var unique: Dictionary = {}
	for id: Variant in pool:
		if not id is String or id.is_empty() or unique.has(id):
			return false
		unique[id] = true
	return true


func _apply_luck(roll: int, index: int) -> bool:
	if role != "extra" or not _luck_receipt.is_empty() or not _valid_luck():
		return false
	if roll < 0 or roll >= int(_luck_policy["denominator"]):
		return false
	var granted: bool = roll < int(_luck_policy["numerator"])
	var pool: Array = _luck_policy["skill_ids"]
	if (granted and (index < 0 or index >= pool.size())) or (not granted and index != -1):
		return false
	_luck_receipt = {"body_number": body_number, "policy_version": _luck_policy["version"], "granted": granted, "skill_id": pool[index] if granted else "", "initial_tier": 1 if granted else null}
	return true


func draw_extra(random: RandomNumberGenerator) -> Dictionary:
	if role != "extra":
		return {"ok": false, "error": "not_an_extra"}
	if not _luck_receipt.is_empty():
		return {"ok": true, "receipt": _luck_receipt.duplicate(true)}
	if not _valid_luck():
		return {"ok": false, "error": "luck_unconfigured"}
	var roll: int = random.randi_range(0, int(_luck_policy["denominator"]) - 1)
	var index: int = random.randi_range(0, _luck_policy["skill_ids"].size() - 1) if roll < int(_luck_policy["numerator"]) else -1
	if not apply("luck:%s:%d:%d" % [EraLedger.canonical(_luck_policy).sha256_text(), roll, index]):
		return {"ok": false, "error": "invalid_draw"}
	return {"ok": true, "receipt": _luck_receipt.duplicate(true)}
