class_name EraLedger
extends RefCounted
## Opt-in foundation, NOT yet wired into the legacy demo or its saves.
## Rules/catalogue are trusted approved inputs, frozen before the first life.
var _rubric: Dictionary
var _catalogue: Dictionary
var _era_policy: Dictionary
var _progression: EraProgression
var _last_transition: Dictionary = {}
var _events: Array[Dictionary] = []
var _world_eras: Array[String] = ["primordial"]
var _phase: String = "not_started"
var _body: String = ""
var _role: String = ""
var _life_era: String = ""
var _life_start: int = 0
var _death_end: int = 0
var _body_number: int = 0
var _debt: int = 0
var _award: int = 0
var _spent: int = 0
var _bought: Array[String] = []


func _init(approved_rubric: Dictionary = {}, approved_catalogue: Dictionary = {}, approved_era_policy: Dictionary = {}) -> void:
	_rubric = approved_rubric.duplicate(true)
	_catalogue = approved_catalogue.duplicate(true)
	_era_policy = approved_era_policy.duplicate(true)
	_progression = EraProgression.new(_era_policy)


func status() -> Dictionary:
	return {"phase": _phase, "body_id": _body, "role": _role, "world_era": _world_eras.back(), "body_era": _life_era, "debt": _debt, "pending_debt": mini(0, _debt + _award), "award": _award, "spent": _spent, "spendable": maxi(0, _debt + _award - _spent), "purchased": _bought.duplicate(), "event_count": _events.size(), "progression": _progression.status(), "last_transition": _last_transition.duplicate(true)}


func records() -> Array[Dictionary]:
	return _events.duplicate(true)


func _role_valid(role: String) -> bool:
	return role in ["hero", "villain", "extra"]


func begin_first_life(role: String, approved_definition_id: String) -> bool:
	if _phase != "not_started" or not _role_valid(role) or approved_definition_id.is_empty():
		return false
	_birth(role, approved_definition_id, "initial_body")
	return true


func _birth(role: String, definition_id: String, body_item: String) -> void:
	_body_number += 1
	_body = "body_%d" % _body_number
	_role = role
	_life_era = _world_eras.back()
	_phase = "alive"
	_life_start = _events.size()
	_death_end = 0
	_append("birth", {"body_id": _body, "role": role, "definition_id": definition_id, "era": _life_era, "body_item": body_item, "purchases": _bought.duplicate()})
	_bought.clear()
	_award = 0
	_spent = 0


func record_world_fact(id: String, kind: String, scope: String, details: Dictionary, public: bool = true) -> bool:
	# Trusted world-simulation input. Player/NPC speech cannot invoke or certify it.
	if not _json_value(details):
		return false
	if not _progression.record_fact(id, kind, scope, details, public, _world_eras.back(), _events.size() + 1):
		return false
	_append("world_fact", {"fact_id": id, "fact_kind": kind, "scope": scope, "details": details.duplicate(true), "public": public})
	return true


func certify_major_achievement(id: String, achiever_id: String, achiever_kind: String, category: String, evidence: Array[String]) -> bool:
	if achiever_kind == "player" and (_phase != "alive" or achiever_id != _body):
		return false
	if not _progression.certify(id, achiever_id, achiever_kind, category, evidence, _world_eras.back(), _events.size() + 1):
		return false
	_append("major_achievement", {"certificate": _progression.certificate(id), "era_policy_hash": _progression.policy_hash()})
	return true


func record_action(action_id: String, facts: Dictionary, public: bool = true) -> bool:
	if _phase != "alive" or action_id.is_empty() or not _json_value(facts):
		return false
	_append("action", {"actor_body_id": _body, "action_id": action_id, "facts": facts.duplicate(true), "public": public})
	return true


func record_conversation(speaker_entity: String, listener_entity: String, text: String, public: bool = true) -> bool:
	# Dialogue is labelled speech, not proof that what the speaker claims is true.
	if speaker_entity.is_empty() or listener_entity.is_empty() or text.is_empty():
		return false
	_append("conversation", {"speaker_entity": speaker_entity, "listener_entity": listener_entity, "text": text, "public": public})
	return true


func die(cause: String) -> bool:
	if _phase != "alive" or cause.is_empty():
		return false
	_append("death", {"body_id": _body, "cause": cause, "era": _world_eras.back()})
	_death_end = _events.size()
	_phase = "awaiting_judge"
	# An NPC can prepare this while the player waits; it cannot turn while alive.
	# A posthumous achievement cannot consume this already-recorded death.
	var transition: Dictionary = _progression.transition_on_player_death(_world_eras.back(), _death_end, _world_eras.size() + 1)
	if not transition.is_empty():
		_world_eras.append(transition["era"])
		_last_transition = transition.duplicate(true)
		_append("world_advance", transition)
	return true


func judgment_request() -> Dictionary:
	if _phase != "awaiting_judge":
		return {"ok": false, "error": "not_awaiting_judge"}
	var evidence: Array = _events.slice(_life_start, _death_end).duplicate(true)
	return JudgeContract.make_request(_body, evidence, _rubric)


func accept_judgment(response: Variant) -> bool:
	if _phase != "awaiting_judge":
		return false
	var result: Dictionary = JudgeContract.evaluate(response, judgment_request())
	if result.get("ok") != true:
		return false
	_award = int(result["award"])
	_phase = "spending"
	_append("judgment", {"body_id": _body, "award": _award, "response": response.duplicate(true)})
	return true


func purchase(item_id: String) -> bool:
	if _phase != "spending" or item_id in _bought or not _catalogue.has(item_id):
		return false
	var item: Variant = _catalogue[item_id]
	if not item is Dictionary or item.get("approved") != true or not item.get("category") in ["body", "cheat", "carry_ability", "background", "custom_character"]:
		return false
	var price: Variant = item.get("price")
	if not JudgeContract.whole(price) or int(price) < 0 or int(status()["spendable"]) < int(price):
		return false
	_spent += int(price)
	_bought.append(item_id)
	_append("purchase", {"body_id": _body, "item_id": item_id, "price": int(price)})
	return true


func reincarnate(role: String, approved_definition_id: String, purchased_body: String) -> bool:
	if _phase != "spending" or not _role_valid(role) or approved_definition_id.is_empty() or not purchased_body in _bought:
		return false
	if _catalogue[purchased_body].get("category") != "body":
		return false
	var expired: int = int(status()["spendable"])
	_debt = mini(0, _debt + _award)
	_append("close_life", {"body_id": _body, "expired_faith": expired, "carried_debt": _debt})
	_birth(role, approved_definition_id, purchased_body)
	return true


func achievement_certificate(id: String) -> Dictionary:
	return _progression.certificate(id)


func public_world_history() -> Array[Dictionary]:
	# Never expose the full player lifecycle/receipt or cross-body links to NPCs.
	# A future NPC memory adapter must scope these public facts further by witnesses.
	var result: Array[Dictionary] = []
	for event: Dictionary in _events:
		var kind: String = event["kind"]
		var data: Dictionary = event["data"]
		if kind in ["action", "conversation", "world_fact"] and data.get("public") == true:
			result.append({"id": event["id"], "kind": kind, "data": data.duplicate(true)})
		elif kind in ["world_advance", "death", "major_achievement"]:
			result.append({"id": event["id"], "kind": kind, "data": data.duplicate(true)})
	return result


func _append(kind: String, data: Dictionary) -> void:
	var previous: String = "" if _events.is_empty() else str(_events.back()["hash"])
	var event: Dictionary = {"id": "event_%d" % (_events.size() + 1), "kind": kind, "data": _normalise(data), "previous_hash": previous}
	event["hash"] = canonical(event).sha256_text()
	_events.append(event)


static func _json_value(value: Variant) -> bool:
	if value == null or value is String or value is bool:
		return true
	if value is int:
		return absf(float(value)) <= 9007199254740991.0
	if value is float:
		return is_finite(value)
	if value is Array:
		for child: Variant in value:
			if not _json_value(child):
				return false
		return true
	if value is Dictionary:
		for key: Variant in value:
			if not key is String or not _json_value(value[key]):
				return false
		return true
	return false


static func _normalise(value: Variant) -> Variant:
	# JSON parse in Godot may turn whole numbers into floats. Stable hashes must not.
	if value is float and is_finite(value) and value == floorf(value) and absf(value) <= 9007199254740991.0:
		return int(value)
	if value is Array:
		var array: Array = []
		for item: Variant in value:
			array.append(_normalise(item))
		return array
	if value is Dictionary:
		var dict: Dictionary = {}
		for key: Variant in value:
			dict[key] = _normalise(value[key])
		return dict
	return value


static func canonical(value: Variant) -> String:
	return JSON.stringify(_normalise(value), "", true)


func restore(input: Variant) -> bool:
	if not input is Array or input.size() < _events.size():
		return false
	# Active worlds can only restore the same history or a validated extension.
	for i in range(_events.size()):
		if canonical(input[i]) != canonical(_events[i]):
			return false
	var candidate := EraLedger.new(_rubric, _catalogue, _era_policy)
	var cursor: int = 0
	while cursor < input.size():
		var event: Variant = input[cursor]
		if not event is Dictionary or not event.get("data") is Dictionary or not _json_value(event):
			return false
		var data: Dictionary = event["data"]
		var count: int = candidate._events.size()
		# Death is replayed before a single judgment, which is validated against
		# the frozen rubric again. Saved awards and prices are never trusted.
		match event.get("kind"):
			"birth":
				if candidate._phase != "not_started" or not _strings(data, ["role", "definition_id"]):
					return false
				if not candidate.begin_first_life(data["role"], data["definition_id"]):
					return false
			"world_fact":
				if not _strings(data, ["fact_id", "fact_kind", "scope"]) or not data.get("details") is Dictionary or not data.get("public") is bool:
					return false
				if not candidate.record_world_fact(data["fact_id"], data["fact_kind"], data["scope"], data["details"], data["public"]):
					return false
			"major_achievement":
				var certificate: Variant = data.get("certificate")
				if not certificate is Dictionary or not _strings(certificate, ["id", "achiever_id", "achiever_kind", "category"]) or not certificate.get("evidence") is Array:
					return false
				var evidence: Array[String] = []
				for id: Variant in certificate["evidence"]:
					if not id is String:
						return false
					evidence.append(id)
				if not candidate.certify_major_achievement(certificate["id"], certificate["achiever_id"], certificate["achiever_kind"], certificate["category"], evidence):
					return false
			"action":
				if not _strings(data, ["action_id"]) or not data.get("facts") is Dictionary or not data.get("public") is bool:
					return false
				if not candidate.record_action(data["action_id"], data["facts"], data["public"]):
					return false
			"conversation":
				if not _strings(data, ["speaker_entity", "listener_entity", "text"]) or not data.get("public") is bool:
					return false
				if not candidate.record_conversation(data["speaker_entity"], data["listener_entity"], data["text"], data["public"]):
					return false
			"death":
				if not _strings(data, ["cause"]) or not candidate.die(data["cause"]):
					return false
			"judgment":
				if not candidate.accept_judgment(data.get("response")):
					return false
			"purchase":
				if not _strings(data, ["item_id"]) or not candidate.purchase(data["item_id"]):
					return false
			"close_life":
				# Rebirth emits two records. Reconstruct and verify them together below.
				var next: int = count + 1
				if next >= input.size() or not input[next] is Dictionary or input[next].get("kind") != "birth" or not input[next].get("data") is Dictionary:
					return false
				var birth: Dictionary = input[next]["data"]
				if not _strings(birth, ["role", "definition_id", "body_item"]) or not candidate.reincarnate(birth["role"], birth["definition_id"], birth["body_item"]):
					return false
			_:
				return false
		var emitted: int = candidate._events.size() - count
		if emitted < 1 or cursor + emitted > input.size():
			return false
		for i in range(emitted):
			if canonical(candidate._events[count + i]) != canonical(input[cursor + i]):
				return false
		cursor += emitted
	_adopt(candidate)
	return true


static func _strings(data: Dictionary, keys: Array[String]) -> bool:
	for key: String in keys:
		if not data.get(key) is String:
			return false
	return true


func _adopt(other: EraLedger) -> void:
	_events = other._events.duplicate(true)
	_world_eras = other._world_eras.duplicate()
	_progression = other._progression
	_last_transition = other._last_transition.duplicate(true)
	_phase = other._phase
	_body = other._body
	_role = other._role
	_life_era = other._life_era
	_life_start = other._life_start
	_death_end = other._death_end
	_body_number = other._body_number
	_debt = other._debt
	_award = other._award
	_spent = other._spent
	_bought = other._bought.duplicate()


func save_to(path: String) -> Error:
	var file: FileAccess = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"schema": 2, "era_policy_hash": _progression.policy_hash(), "events": _events}))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(path + ".tmp", path)


func load_from(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return false
	var data: Variant = parser.data
	if not data is Dictionary or data.get("schema") != 2 or data.get("era_policy_hash") != _progression.policy_hash():
		return false
	return restore(data.get("events"))
