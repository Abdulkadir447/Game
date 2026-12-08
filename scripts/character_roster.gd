class_name CharacterRoster
extends RefCounted
## Persistent-identity data + caller-budgeted proximity selection, NOT an LLM or
## a claim that draft profiles are 500 authored people. No scene nodes are spawned.
const INITIAL_TARGET: int = 500
var _profiles: Dictionary = {}
var _memories: Dictionary = {}


func register(profile: Dictionary) -> bool:
	if not _valid_profile(profile) or _profiles.has(profile["id"]):
		return false
	_profiles[profile["id"]] = profile.duplicate(true)
	_memories[profile["id"]] = []
	return true


static func _valid_profile(profile: Dictionary) -> bool:
	for key: Variant in profile:
		if not key in ["id", "name", "biography", "content_state", "position"]:
			return false
	for key: String in ["id", "name", "biography"]:
		if not profile.get(key) is String or str(profile[key]).is_empty():
			return false
	if not profile.get("content_state") in ["authored", "draft"]:
		return false
	return _position_valid(profile.get("position"))


static func _position_valid(value: Variant) -> bool:
	if not value is Array or value.size() != 3:
		return false
	for coordinate: Variant in value:
		if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)):
			return false
	return true


func move(id: String, at: Vector3) -> bool:
	if not _profiles.has(id) or not at.is_finite():
		return false
	_profiles[id]["position"] = [at.x, at.y, at.z]
	return true


func remember(id: String, fact: String) -> bool:
	# Caller supplies witness-scoped facts, never private player soul/lifecycle links.
	if not _profiles.has(id) or fact.is_empty():
		return false
	_memories[id].append(fact)
	return true


func profile(id: String) -> Dictionary:
	return _profiles.get(id, {}).duplicate(true)


func memories(id: String) -> Array:
	return _memories.get(id, []).duplicate(true)


func report() -> Dictionary:
	var authored: int = 0
	for item: Dictionary in _profiles.values():
		if item["content_state"] == "authored":
			authored += 1
	return {"registered": _profiles.size(), "authored": authored, "initial_target": INITIAL_TARGET, "authored_missing": maxi(0, INITIAL_TARGET - authored), "target_met": authored >= INITIAL_TARGET}


func nearby(observer: Vector3, radius: float, max_active: int) -> Array[String]:
	# Budget is explicit: no hidden 12/500-process inference default.
	var result: Array[String] = []
	if not observer.is_finite() or not is_finite(radius) or radius < 0 or max_active <= 0:
		return result
	var candidates: Array[Dictionary] = []
	for id: String in _profiles:
		var position: Array = _profiles[id]["position"]
		var distance: float = observer.distance_squared_to(Vector3(float(position[0]), float(position[1]), float(position[2])))
		if distance <= radius * radius:
			candidates.append({"id": id, "distance": distance})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["distance"] == b["distance"]:
			return str(a["id"]) < str(b["id"])
		return a["distance"] < b["distance"])
	for i in range(mini(max_active, candidates.size())):
		result.append(candidates[i]["id"])
	return result


func snapshot() -> Dictionary:
	return {"version": 1, "profiles": _profiles.duplicate(true), "memories": _memories.duplicate(true)}


func restore(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != 1 or not value.get("profiles") is Dictionary or not value.get("memories") is Dictionary:
		return false
	var profiles: Dictionary = value["profiles"]
	var memories_by_id: Dictionary = value["memories"]
	if profiles.size() != memories_by_id.size():
		return false
	for id: Variant in profiles:
		if not id is String or not profiles[id] is Dictionary or not _valid_profile(profiles[id]) or profiles[id]["id"] != id:
			return false
		if not memories_by_id.get(id) is Array:
			return false
		for fact: Variant in memories_by_id[id]:
			if not fact is String or fact.is_empty():
				return false
	_profiles = profiles.duplicate(true)
	_memories = memories_by_id.duplicate(true)
	return true


func save_to(path: String) -> Error:
	var file: FileAccess = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(snapshot()))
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
	return restore(parser.data)
