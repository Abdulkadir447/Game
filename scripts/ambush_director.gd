class_name AmbushDirector
extends RefCounted
## Tactical steering/attack budget, not live ML training, spawning or forced damage.
var _policy: Dictionary = {}
var _active: bool = false
var _target_body: String = ""
var _elapsed: float = 0.0
var _next_attack: float = 0.0
var _selected: Array[String] = []
var _flanked: Dictionary = {}
var _attacking: Dictionary = {}


func configure(policy: Dictionary) -> bool:
	if _active or policy.get("approved") != true or not policy.get("version") is String or str(policy["version"]).is_empty():
		return false
	for key: String in ["interval_seconds", "approach_radius", "flank_tolerance", "attack_gap_seconds"]:
		var value: Variant = policy.get(key)
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) <= 0:
			return false
	for key: String in ["initial_attackers", "attackers_per_step", "max_attackers", "max_steps", "max_concurrent_attacks"]:
		if not JudgeContract.whole(policy.get(key)) or int(policy[key]) < 1:
			return false
	if int(policy["max_attackers"]) <= int(policy["initial_attackers"]) or int(policy["max_concurrent_attacks"]) > int(policy["max_attackers"]):
		return false
	_policy = policy.duplicate(true)
	return true


func start(target_body: String) -> bool:
	if _policy.is_empty() or _active or target_body.is_empty():
		return false
	_target_body = target_body
	_active = true
	_elapsed = 0
	_next_attack = 0
	return true


func stop() -> void:
	_active = false
	_target_body = ""
	_elapsed = 0
	_next_attack = 0
	_selected.clear()
	_flanked.clear()
	_attacking.clear()


func tick(delta: float) -> bool:
	if not _active or not is_finite(delta) or delta < 0 or not is_finite(_elapsed + delta):
		return false
	_elapsed += delta
	return true


func status() -> Dictionary:
	var step: int = 0
	var desired: int = 0
	if _active:
		step = int(minf(floorf(_elapsed / float(_policy["interval_seconds"])), float(_policy["max_steps"])))
		desired = mini(int(_policy["max_attackers"]), int(_policy["initial_attackers"]) + step * int(_policy["attackers_per_step"]))
	return {"active": _active, "target_body": _target_body, "elapsed": _elapsed, "pressure_step": step, "desired_participants": desired, "selected": _selected.duplicate(), "attacking": _attacking.keys()}


func plan(target: Vector3, facing: Vector3, eligible_positions: Dictionary, target_safe: bool) -> Dictionary:
	var goals: Dictionary = {}
	_selected.clear()
	if not _active or target_safe or not target.is_finite() or not facing.is_finite():
		_flanked.clear()
		_attacking.clear()
		return goals
	var candidates: Array[Dictionary] = []
	for id: Variant in eligible_positions:
		var at: Variant = eligible_positions[id]
		if id is String and not id.is_empty() and at is Vector3 and at.is_finite():
			candidates.append({"id": id, "position": at, "distance": target.distance_squared_to(at)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["id"]) < str(b["id"]) if a["distance"] == b["distance"] else a["distance"] < b["distance"])
	var count: int = mini(int(status()["desired_participants"]), candidates.size())
	var forward := Vector3(facing.x, 0, facing.z).normalized()
	if forward.length_squared() < 0.01:
		forward = Vector3.FORWARD
	var right: Vector3 = forward.cross(Vector3.UP)
	for i in range(count):
		var id: String = candidates[i]["id"]
		_selected.append(id)
		var angle: float = TAU * float(i) / maxi(1, count)
		var offset: Vector3 = (right * sin(angle) - forward * cos(angle)) * float(_policy["approach_radius"])
		if i == 1:
			offset = right * float(_policy["approach_radius"])
		elif i == 2:
			offset = -right * float(_policy["approach_radius"])
		elif i == 3:
			offset = -forward * float(_policy["approach_radius"])
		var goal: Vector3 = target + offset
		var actor_position: Vector3 = candidates[i]["position"]
		if i == 0 or _flanked.has(id) or actor_position.distance_to(goal) <= float(_policy["flank_tolerance"]):
			_flanked[id] = true
			goal = target
		goals[id] = goal
	for id: String in _attacking.keys():
		if not id in _selected:
			_attacking.erase(id)
	for id: String in _flanked.keys():
		if not id in _selected:
			_flanked.erase(id)
	return goals


func claim_attack(id: String) -> bool:
	if not _active:
		return true  # Existing legacy encounters are unchanged while unconfigured.
	if not id in _selected or not _flanked.has(id) or _attacking.has(id) or _attacking.size() >= int(_policy["max_concurrent_attacks"]) or _elapsed < _next_attack:
		return false
	_attacking[id] = true
	_next_attack = _elapsed + float(_policy["attack_gap_seconds"])
	return true


func release_attack(id: String) -> void:
	_attacking.erase(id)


func snapshot() -> Dictionary:
	return {"version": 1, "policy_hash": EraLedger.canonical(_policy).sha256_text(), "active": _active, "target_body": _target_body, "elapsed": _elapsed, "next_attack": _next_attack}


func restore(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != 1 or value.get("policy_hash") != EraLedger.canonical(_policy).sha256_text() or not value.get("active") is bool or not value.get("target_body") is String:
		return false
	if value["active"] and (_policy.is_empty() or value["target_body"].is_empty()):
		return false
	for key: String in ["elapsed", "next_attack"]:
		var number: Variant = value.get(key)
		if not (number is int or number is float) or not is_finite(float(number)) or float(number) < 0:
			return false
	_active = value["active"]
	_target_body = value["target_body"]
	_elapsed = float(value["elapsed"])
	_next_attack = float(value["next_attack"])
	_selected.clear()
	_flanked.clear()
	_attacking.clear()
	return true
