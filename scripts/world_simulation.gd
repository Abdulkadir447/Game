class_name WorldSimulation
extends RefCounted
signal evidence_recorded(event: Dictionary)
## Local strategic simulation. Prototype tunings are separate from the final rulebook.
## Agents act from needs/resources. Research combines material properties; no tech ladder.
const RULES_PATH: String = "res://assets/rules/world_simulation.json"
const MATERIALS: Dictionary = {"timber": [3, 2, 0], "stone": [5, 0, 0], "fibre": [1, 4, 1], "herb": [0, 5, 2], "crystal": [2, 0, 6]}
const METHODS: Array[String] = ["shape", "weave", "attune"]
const RESIDENTS: Dictionary = {"Imani": "warden", "Mira": "steward", "Orin": "researcher", "Tavi": "builder", "Edda": "gardener", "Sefu": "farmer", "Lale": "researcher"}
const SITES: Dictionary = {"linden": [0, 5], "woodcutters": [34, -68], "herb_glade": [-29, -48]}
var _rules: Dictionary
var _rng := RandomNumberGenerator.new()
var _seed: int
var _initial_body: int
var _initial_alive: bool
var _day: int = 0
var _body: int
var _alive: bool
var _era: String = "primordial"
var _ordinal: int = 1
var _standing_at_era_start: int
var _rival: int
var _player_actions: int = 0
var _stock: Dictionary = {}
var _nodes: Dictionary = {}
var _agents: Dictionary = {}
var _settlements: Dictionary = {}
var _findings: Dictionary = {}
var _events: Array[Dictionary] = []
var _commands: Array[Dictionary] = []
var _transitions: Array[Dictionary] = []
var _progression: EraProgression


func _init(seed_value: int = 731914, starting_body: int = 1, starting_alive: bool = true) -> void:
	_rules = JSON.parse_string(FileAccess.get_file_as_string(RULES_PATH))
	_seed = seed_value
	_initial_body = starting_body
	_initial_alive = starting_alive
	_body = starting_body
	_alive = starting_alive
	_rng.seed = seed_value
	_rival = int(_rules["initial_rival_power"])
	# This policy is trusted ONLY inside the explicitly labelled sandbox. It is
	# never installed into the final EraLedger or claimed approved launch balance.
	_progression = EraProgression.new({"approved": true, "version": _rules["version"], "criteria": {
		"research": {"scope": "humanity", "required_fact_kinds": ["discovery", "standing_improved"]},
		"settlement": {"scope": "humanity", "required_fact_kinds": ["settlement_founded", "standing_improved"]},
		"power_shift": {"scope": "humanity", "required_fact_kinds": ["power_shift"]}}})
	_stock["food"] = int(_rules["initial_food"])
	for resource: String in MATERIALS:
		_stock[resource] = int(_rules["initial_material_stock"])
	for site: String in SITES:
		_nodes[site] = {}
		for resource: String in _stock:
			_nodes[site][resource] = int(_rules["resource_capacity"])
	_settlements["linden"] = {"founder": "historical_community", "adopted": []}
	for id: String in RESIDENTS:
		_agents[id] = {"role": RESIDENTS[id], "site": "linden", "task": "rest", "resource": "food", "memories": []}
	_standing_at_era_start = standing()
	_emit("world_started", {"prototype_only": true, "body_id": body_id()})


func day_seconds() -> float:
	return float(_rules["seconds_per_day"])


func current_day() -> int:
	return _day


func overview() -> Dictionary:
	return {"day": _day, "era_number": _ordinal, "findings": _findings.size(), "settlements": _settlements.size(), "pending": not _progression.status()["pending_achievement"].is_empty()}


func pressure_achievement() -> Dictionary:
	return _progression.status()["pending_achievement"].duplicate(true)


func pressure_policy() -> Dictionary:
	return _rules["prototype_pressure"].duplicate(true)


func body_id() -> String:
	return "body_%d" % _body


func _emit(kind: String, data: Dictionary) -> void:
	_events.append({"sequence": _events.size() + 1, "day": _day, "era": _era, "kind": kind, "data": data.duplicate(true)})
	evidence_recorded.emit(_events.back().duplicate(true))


func _fact(kind: String, details: Dictionary) -> String:
	var id: String = "sim_fact_%d" % (_events.size() + 1)
	_emit("world_fact", {"id": id, "fact_kind": kind, "details": details})
	_progression.record_fact(id, kind, "humanity", details, true, _era, _events.size())
	return id


func _remember(text: String) -> void:
	# Bounded recent resident recall; the full world event history is not truncated.
	for id: String in _agents:
		var memories: Array = _agents[id]["memories"]
		memories.append(text)
		if memories.size() > 16:
			memories.pop_front()


func _certify(category: String, actor: String, evidence: Array[String]) -> void:
	if not _progression.status()["pending_achievement"].is_empty():
		return
	var id: String = "sim_achievement_%d" % (_events.size() + 1)
	var kind: String = "player" if actor == body_id() and _alive else "npc"
	if kind == "npc" and not _agents.has(actor):
		return
	if _progression.certify(id, actor, kind, category, evidence, _era, _events.size() + 1):
		_emit("major_achievement", _progression.certificate(id))
		_remember("%s's %s changed humanity's standing in %s." % [actor, category, _era])


func human_power() -> int:
	var value: int = _agents.size() + _settlements.size() * 2
	for site: String in _settlements:
		value += _bonus(site, "shelter") + _bonus(site, "warding")
	return value


func standing() -> int:
	return human_power() - _rival


func _bonus(site: String, effect: String) -> int:
	var best: int = 0
	for id: String in _settlements[site]["adopted"]:
		if _findings[id]["effect"] == effect:
			best = maxi(best, int(_findings[id]["intensity"]))
	return best


func _gather(actor: String, site: String, resource: String) -> bool:
	var available: int = int(_nodes[site][resource])
	if available <= 0:
		return false
	var amount: int = int(_rules["gather_yield"])
	if resource == "food":
		amount += _bonus(site, "cultivation")
	amount = mini(amount, available)
	_nodes[site][resource] = available - amount
	_stock[resource] = int(_stock[resource]) + amount
	_emit("gather", {"actor": actor, "site": site, "resource": resource, "amount": amount})
	return true


static func recipe_id(first: String, second: String, method: String) -> String:
	var pair: Array[String] = [first, second]
	pair.sort()
	return "%s+%s/%s" % [pair[0], pair[1], method]


func _experiment(actor: String, first: String, second: String, method: String) -> bool:
	if not MATERIALS.has(first) or not MATERIALS.has(second) or not method in METHODS:
		return false
	var id: String = recipe_id(first, second, method)
	if _findings.has(id):
		return false
	if int(_stock[first]) < (2 if first == second else 1) or int(_stock[second]) < 1:
		return false
	_stock[first] = int(_stock[first]) - 1
	_stock[second] = int(_stock[second]) - 1
	var properties: Array[int] = []
	for i in range(3):
		properties.append(int(MATERIALS[first][i]) + int(MATERIALS[second][i]))
	properties[METHODS.find(method)] += 3
	var dominant: int = 0
	for i in range(1, 3):
		if properties[i] > properties[dominant]:
			dominant = i
	var effect: String = ["shelter", "cultivation", "warding"][dominant]
	var intensity: int = clampi(properties[dominant] / 3, 1, 4)
	var domain: String = "magic" if dominant == 2 else "technology"
	var fact: String = _fact("discovery", {"domain": domain, "finding_id": id, "creator": actor, "properties": properties, "effect": effect, "intensity": intensity})
	_findings[id] = {"creator": actor, "era": _era, "fact": fact, "effect": effect, "intensity": intensity, "domain": domain}
	_emit("experiment", {"actor": actor, "finding": id})
	_remember("%s discovered %s (%s)." % [actor, id, effect])
	return true


func _adopt(site: String, actor: String) -> void:
	if int(_stock["timber"]) < int(_rules["adoption_timber_cost"]) or int(_stock["stone"]) < int(_rules["adoption_stone_cost"]):
		return
	var selected: String = ""
	var benefit: int = 0
	var ids: Array = _findings.keys()
	ids.sort()
	for id: String in ids:
		var finding: Dictionary = _findings[id]
		var gain: int = int(finding["intensity"]) - _bonus(site, finding["effect"])
		if not id in _settlements[site]["adopted"] and gain > benefit:
			selected = id
			benefit = gain
	if selected.is_empty():
		return
	_stock["timber"] = int(_stock["timber"]) - int(_rules["adoption_timber_cost"])
	_stock["stone"] = int(_stock["stone"]) - int(_rules["adoption_stone_cost"])
	_settlements[site]["adopted"].append(selected)
	_emit("adoption", {"site": site, "finding": selected, "builder": actor, "benefit": benefit})
	var finding: Dictionary = _findings[selected]
	if finding["era"] == _era and standing() >= _standing_at_era_start + int(_rules["standing_gain_for_achievement"]):
		var fact: String = _fact("standing_improved", {"before": _standing_at_era_start, "after": standing(), "adopted": selected})
		var achiever: String = finding["creator"]
		if achiever.begins_with("body_") and (achiever != body_id() or not _alive):
			achiever = actor  # Credit the living NPC adopter, never another body/soul.
		_certify("research", achiever, [str(finding["fact"]), fact])


func _found(actor: String) -> bool:
	if int(_stock["food"]) < _agents.size() * int(_rules["food_reserve_days"]) or int(_stock["timber"]) < int(_rules["founding_timber_cost"]) or int(_stock["stone"]) < int(_rules["founding_stone_cost"]):
		return false
	for site: String in SITES:
		if _settlements.has(site):
			continue
		_stock["timber"] = int(_stock["timber"]) - int(_rules["founding_timber_cost"])
		_stock["stone"] = int(_stock["stone"]) - int(_rules["founding_stone_cost"])
		_settlements[site] = {"founder": actor, "adopted": []}
		_agents[actor]["site"] = site
		var fact: String = _fact("settlement_founded", {"site": site, "founder": actor})
		_remember("%s founded a community at %s." % [actor, site])
		if standing() >= _standing_at_era_start + int(_rules["standing_gain_for_achievement"]):
			var improved: String = _fact("standing_improved", {"before": _standing_at_era_start, "after": standing(), "settlement": site})
			_certify("settlement", actor, [fact, improved])
		return true
	return false


func step() -> void:
	_commands.append({"kind": "step"})
	_day += 1
	_player_actions = 0
	for site: String in _nodes:
		for resource: String in _nodes[site]:
			var growth: int = int(_rules["daily_regrowth"])
			if resource == "food" and _settlements.has(site):
				growth += _bonus(site, "cultivation")
			_nodes[site][resource] = mini(int(_rules["resource_capacity"]), int(_nodes[site][resource]) + growth)
	for actor: String in _agents:
		var agent: Dictionary = _agents[actor]
		var site: String = agent["site"]
		if int(_stock["food"]) < _agents.size() * int(_rules["food_reserve_days"]):
			agent["task"] = "gather"
			agent["resource"] = "food"
			_gather(actor, site, "food")
		elif agent["role"] == "builder" and _found(actor):
			agent["task"] = "found"
		elif agent["role"] == "researcher":
			agent["task"] = "research"
			var keys: Array = MATERIALS.keys()
			var first: String = keys[_rng.randi_range(0, keys.size() - 1)]
			var second: String = keys[_rng.randi_range(0, keys.size() - 1)]
			var method: String = METHODS[_rng.randi_range(0, METHODS.size() - 1)]
			if not _experiment(actor, first, second, method):
				agent["task"] = "gather"
				agent["resource"] = first
				_gather(actor, site, first)
		else:
			agent["task"] = "gather"
			var resource: String = "timber" if int(_stock["timber"]) <= int(_stock["stone"]) * 2 else "stone"
			agent["resource"] = resource
			_gather(actor, site, resource)
	for site: String in _settlements:
		_adopt(site, "Tavi")
	var eaten: int = mini(int(_stock["food"]), _agents.size() * int(_rules["food_per_resident"]))
	_stock["food"] = int(_stock["food"]) - eaten
	_emit("food_consumed", {"amount": eaten, "need": _agents.size() * int(_rules["food_per_resident"])})
	if _day % int(_rules["rival_growth_interval_days"]) == 0:
		_rival += 1
	if human_power() < _rival:
		var levy: int = mini(int(_rules["tribute_food"]), int(_stock["food"]))
		_stock["food"] = int(_stock["food"]) - levy
		_emit("tribute", {"food": levy, "rival_power": _rival})
	elif _progression.status()["pending_achievement"].is_empty():
		var fact: String = _fact("power_shift", {"human_power": human_power(), "rival_power": _rival})
		_certify("power_shift", "Imani", [fact])
	_emit("day_ended", {"human_power": human_power(), "standing": standing()})


func player_gather(resource: String) -> bool:
	if not _alive or not _stock.has(resource) or _player_actions >= int(_rules["player_actions_per_day"]) or not _gather(body_id(), "linden", resource):
		return false
	_player_actions += 1
	_commands.append({"kind": "gather", "resource": resource})
	return true


func player_experiment(first: String, second: String, method: String) -> bool:
	if not _alive or _player_actions >= int(_rules["player_actions_per_day"]) or not _experiment(body_id(), first, second, method):
		return false
	_player_actions += 1
	_commands.append({"kind": "experiment", "first": first, "second": second, "method": method})
	return true


func player_death(cause: String) -> bool:
	if not _alive or cause.is_empty():
		return false
	_alive = false
	_emit("death", {"body_id": body_id(), "cause": cause})
	var transition: Dictionary = _progression.transition_on_player_death(_era, _events.size(), _ordinal + 1)
	if not transition.is_empty():
		_era = transition["era"]
		_ordinal += 1
		# Only the Judge may give the era its real name. This is a pending state.
		transition["display_name"] = "Naming pending / Judge not connected"
		transition["name_status"] = "pending_judge"
		_transitions.append(transition)
		_standing_at_era_start = standing()
		_emit("world_advance", transition)
	_commands.append({"kind": "death", "cause": cause})
	return true


func begin_body(number: int) -> bool:
	if _alive or number != _body + 1:
		return false
	_body = number
	_alive = true
	_player_actions = 0
	_emit("birth", {"body_id": body_id()})
	_commands.append({"kind": "birth", "number": number})
	return true


func status() -> Dictionary:
	return {"prototype_only": true, "day": _day, "body_number": _body, "body_alive": _alive, "era_id": _era, "era_number": _ordinal, "era_name": "Primordial" if _ordinal == 1 else "Naming pending / Judge not connected", "human_power": human_power(), "rival_power": _rival, "standing": standing(), "stock": _stock.duplicate(true), "settlements": _settlements.duplicate(true), "findings": _findings.duplicate(true), "agents": _agents.duplicate(true), "nodes": _nodes.duplicate(true), "player_actions_left": int(_rules["player_actions_per_day"]) - _player_actions, "progression": _progression.status()}


func events() -> Array[Dictionary]:
	return _events.duplicate(true)


func task_target(actor: String) -> Vector3:
	if not _agents.has(actor):
		return Vector3.ZERO
	var agent: Dictionary = _agents[actor]
	if agent["site"] != "linden":
		var at: Array = SITES[agent["site"]]
		return Vector3(at[0], 0, at[1])
	if agent["task"] == "research":
		return Vector3(-7, 0, 12)
	return Vector3(27, 0, 8) if agent["resource"] == "food" else Vector3(-19, 0, -15)


func summary() -> String:
	var state: Dictionary = status()
	var lines: Array[String] = ["LIVE WORLD SIMULATION / PROTOTYPE RULES", "Day %d | Era %d: %s" % [_day, _ordinal, state["era_name"]],
		"Food %d | Timber %d | Stone %d | Fibre %d | Herb %d | Crystal %d" % [_stock["food"], _stock["timber"], _stock["stone"], _stock["fibre"], _stock["herb"], _stock["crystal"]],
		"Human power %d / rival %d | Communities %d | Findings %d" % [human_power(), _rival, _settlements.size(), _findings.size()],
		"Era change prepared; waits for this body's death." if not state["progression"]["pending_achievement"].is_empty() else "No qualifying achievement prepared."]
	for actor: String in _agents:
		lines.append("%s: %s / %s" % [actor, _agents[actor]["task"], _agents[actor]["site"]])
	lines.append("\nRecent history (not a soul link):")
	for i in range(maxi(0, _events.size() - 8), _events.size()):
		lines.append("Day %d / %s: %s" % [_events[i]["day"], _events[i]["kind"], str(_events[i]["data"])])
	return "\n".join(lines)


func snapshot() -> Dictionary:
	return {"schema": 1, "rules_hash": EraLedger.canonical(_rules).sha256_text(), "seed": _seed, "initial_body": _initial_body, "initial_alive": _initial_alive, "commands": _commands.duplicate(true), "state_hash": EraLedger.canonical({"state": status(), "events": _events}).sha256_text()}


static func from_snapshot(value: Variant) -> WorldSimulation:
	if not value is Dictionary or value.get("schema") != 1 or not JudgeContract.whole(value.get("seed")) or not JudgeContract.whole(value.get("initial_body")) or int(value["initial_body"]) < 1 or not value.get("initial_alive") is bool or not value.get("commands") is Array:
		return null
	var candidate := WorldSimulation.new(int(value["seed"]), int(value["initial_body"]), value["initial_alive"])
	if value.get("rules_hash") != candidate.snapshot()["rules_hash"]:
		return null
	for command: Variant in value["commands"]:
		if not command is Dictionary:
			return null
		var accepted: bool = false
		match command.get("kind"):
			"step":
				candidate.step()
				accepted = true
			"gather":
				if command.get("resource") is String:
					accepted = candidate.player_gather(command["resource"])
			"experiment":
				if command.get("first") is String and command.get("second") is String and command.get("method") is String:
					accepted = candidate.player_experiment(command["first"], command["second"], command["method"])
			"death":
				if command.get("cause") is String:
					accepted = candidate.player_death(command["cause"])
			"birth":
				if JudgeContract.whole(command.get("number")):
					accepted = candidate.begin_body(int(command["number"]))
		if not accepted or EraLedger.canonical(command) != EraLedger.canonical(candidate._commands.back()):
			return null
	if value.get("state_hash") != candidate.snapshot()["state_hash"]:
		return null
	return candidate
