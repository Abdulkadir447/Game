extends RefCounted
## Quest state machine. No nodes. Event driven: the game calls on_kill,
## on_gather, etc; quests advance and report readiness. Mirrored by
## tests/test_quest_logic.py.

const Data = preload("res://scripts/game/data.gd")

signal quest_started(quest_id: String)
signal quest_updated(quest_id: String)
signal quest_ready(quest_id: String)
signal quest_completed(quest_id: String)

var active: Dictionary = {}     # quest_id -> {"progress": [int per objective]}
var completed: Array = []       # quest_ids turned in, in order
var tracked: String = ""        # quest id shown in the HUD tracker

func _init() -> void:
	active = {}
	completed = []
	tracked = ""

# ---------------------------------------------------------------------------
# Availability & lifecycle
# ---------------------------------------------------------------------------
func is_active(quest_id: String) -> bool:
	return active.has(quest_id)

func is_completed(quest_id: String) -> bool:
	return completed.has(quest_id)

func is_available(quest_id: String, player_level: int) -> bool:
	## Quest can be offered when: not active, not completed, prereq done, level ok.
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	if def.is_empty():
		return false
	if is_active(quest_id) or is_completed(quest_id):
		return false
	var prereq: String = def.get("prereq", "")
	if prereq != "" and not is_completed(prereq):
		return false
	return player_level >= int(def.get("require_level", 1))

func available_from(npc_id: String, player_level: int) -> Array:
	var out: Array = []
	for quest_id in Data.QUESTS:
		var def: Dictionary = Data.QUESTS[quest_id]
		if def.get("giver", "") == npc_id and is_available(quest_id, player_level):
			out.append(quest_id)
	return out

func turnins_for(npc_id: String) -> Array:
	var out: Array = []
	for quest_id in active:
		var def: Dictionary = Data.QUESTS.get(quest_id, {})
		if def.get("turnin", "") == npc_id and is_ready(quest_id):
			out.append(quest_id)
	return out

func start_quest(quest_id: String) -> bool:
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	if def.is_empty():
		push_error("quests.start_quest: unknown quest '%s'" % quest_id)
		return false
	if is_active(quest_id) or is_completed(quest_id):
		return false
	var objectives: Array = def.get("objectives", [])
	var progress: Array = []
	for _i in objectives.size():
		progress.append(0)
	active[quest_id] = {"progress": progress}
	if tracked == "":
		tracked = quest_id
	quest_started.emit(quest_id)
	# 'collect' objectives are satisfied from items already held.
	_recount_collect(quest_id, {})
	return true

func turn_in(quest_id: String) -> Dictionary:
	## Removes the quest from active, marks completed, returns its rewards dict.
	if not is_active(quest_id) or not is_ready(quest_id):
		return {}
	active.erase(quest_id)
	completed.append(quest_id)
	if tracked == quest_id:
		tracked = ""
		for qid in active:
			tracked = qid
			break
	quest_completed.emit(quest_id)
	return Data.QUESTS.get(quest_id, {}).get("rewards", {}).duplicate(true)

func set_tracked(quest_id: String) -> bool:
	if quest_id == "" or active.has(quest_id):
		tracked = quest_id
		return true
	return false

# ---------------------------------------------------------------------------
# Progress
# ---------------------------------------------------------------------------
func objective_count(quest_id: String, index: int) -> int:
	var st: Dictionary = active.get(quest_id, {})
	if st.is_empty():
		return 0
	var progress: Array = st.get("progress", [])
	if index < 0 or index >= progress.size():
		return 0
	return int(progress[index])

func is_objective_done(quest_id: String, index: int) -> bool:
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	var objectives: Array = def.get("objectives", [])
	if index < 0 or index >= objectives.size():
		return false
	return objective_count(quest_id, index) >= int(objectives[index].get("count", 1))

func is_ready(quest_id: String) -> bool:
	if not is_active(quest_id):
		return false
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	var objectives: Array = def.get("objectives", [])
	for i in objectives.size():
		if not is_objective_done(quest_id, i):
			return false
	return true

func _advance(quest_id: String, index: int, amount: int) -> void:
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	var objectives: Array = def.get("objectives", [])
	var goal: int = int(objectives[index].get("count", 1))
	var st: Dictionary = active[quest_id]
	var progress: Array = st["progress"]
	var before: int = int(progress[index])
	progress[index] = mini(before + amount, goal)
	st["progress"] = progress
	active[quest_id] = st
	quest_updated.emit(quest_id)
	if before < goal and int(progress[index]) >= goal and is_ready(quest_id):
		quest_ready.emit(quest_id)

func _matches(objective: Dictionary, ev_type: String, target: String) -> bool:
	return objective.get("type", "") == ev_type and (objective.get("target", "") == target or objective.get("target", "") == "any")

func _event(ev_type: String, target: String, amount: int) -> void:
	for quest_id in active.keys():
		var def: Dictionary = Data.QUESTS.get(quest_id, {})
		var objectives: Array = def.get("objectives", [])
		for i in objectives.size():
			if _matches(objectives[i], ev_type, target):
				_advance(quest_id, i, amount)

# --- Public event hooks -----------------------------------------------------
func on_talk(npc_id: String) -> void:
	_event("talk", npc_id, 1)

func on_kill(enemy_id: String) -> void:
	_event("kill", enemy_id, 1)

func on_gather(item_id: String, count: int = 1) -> void:
	_event("gather", item_id, count)
	_event("collect", item_id, count)

func on_discover(landmark_id: String) -> void:
	_event("discover", landmark_id, 1)

func on_weapon_upgraded() -> void:
	_event("upgrade_weapon", "any", 1)

func _recount_collect(quest_id: String, inventory_items: Dictionary) -> void:
	## 'collect' objectives recount against the inventory when starting/loading.
	if inventory_items.is_empty():
		return
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	var objectives: Array = def.get("objectives", [])
	for i in objectives.size():
		var obj: Dictionary = objectives[i]
		if obj.get("type", "") == "collect":
			var have: int = int(inventory_items.get(obj.get("target", ""), 0))
			if have > 0:
				var goal: int = int(obj.get("count", 1))
				var st: Dictionary = active[quest_id]
				var progress: Array = st["progress"]
				progress[i] = mini(have, goal)
				st["progress"] = progress
				active[quest_id] = st
	quest_updated.emit(quest_id)

func sync_collect_objectives(inventory_items: Dictionary) -> void:
	## Call after inventory changes so collect objectives mirror reality.
	for quest_id in active.keys():
		_recount_collect(quest_id, inventory_items)

# ---------------------------------------------------------------------------
# Display helpers
# ---------------------------------------------------------------------------
func tracker_lines() -> Array:
	## Array of {"text", "done"} for the HUD tracker of the tracked quest.
	if tracked == "" or not active.has(tracked):
		return []
	var def: Dictionary = Data.QUESTS.get(tracked, {})
	var out: Array = [{"text": def.get("name", tracked), "done": false, "header": true}]
	var objectives: Array = def.get("objectives", [])
	for i in objectives.size():
		var obj: Dictionary = objectives[i]
		var goal: int = int(obj.get("count", 1))
		var have: int = objective_count(tracked, i)
		var text: String = obj.get("text", "")
		if goal > 1:
			text = "%s (%d/%d)" % [text, have, goal]
		out.append({"text": text, "done": have >= goal, "header": false})
	return out

func status_of(quest_id: String) -> String:
	if is_completed(quest_id):
		return "completed"
	if is_active(quest_id):
		return "ready" if is_ready(quest_id) else "active"
	return "available"

# ---------------------------------------------------------------------------
# Serialization
# ---------------------------------------------------------------------------
func to_dict() -> Dictionary:
	return {"active": active.duplicate(true), "completed": completed.duplicate(), "tracked": tracked}

func from_dict(d: Dictionary) -> bool:
	if not (d.get("active") is Dictionary) or not (d.get("completed") is Array):
		push_error("quests.from_dict: malformed save block")
		return false
	var new_active: Dictionary = {}
	for quest_id in d["active"]:
		if not Data.QUESTS.has(quest_id):
			push_error("quests.from_dict: unknown quest '%s' dropped" % quest_id)
			continue
		var st = d["active"][quest_id]
		if not (st is Dictionary) or not (st.get("progress") is Array):
			push_error("quests.from_dict: malformed state for '%s' dropped" % quest_id)
			continue
		var objectives: Array = Data.QUESTS[quest_id].get("objectives", [])
		var progress: Array = []
		var raw: Array = st["progress"]
		for i in objectives.size():
			progress.append(int(raw[i]) if i < raw.size() else 0)
		new_active[quest_id] = {"progress": progress}
	active = new_active
	completed = []
	for quest_id in d["completed"]:
		if Data.QUESTS.has(quest_id):
			completed.append(quest_id)
	tracked = str(d.get("tracked", ""))
	if tracked != "" and not active.has(tracked):
		tracked = ""
	return true
