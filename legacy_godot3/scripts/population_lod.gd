class_name PopulationLOD
extends Node

## Three-tier population system for 80 profiles on disk, 6 max instantiated.
## Tier 1: Active (<20 m) - full body
## Tier 2: Simulated (20-80 m) - schedule tick only
## Tier 3: Virtual (beyond 80 m) - data only

const ACTIVE_RADIUS: float = 20.0
const SIMULATED_RADIUS: float = 80.0
const MAX_ACTIVE: int = 6

var registry: ChunkRegistry = null
var profiles: Dictionary = {}  # profile_id → profile data
var active_npcs: Dictionary = {}  # profile_id → Node3D
var simulated_npcs: Dictionary = {}  # profile_id → state record
var virtual_npcs: Dictionary = {}  # profile_id → state record
var player_position: Vector3 = Vector3.ZERO

func set_registry(reg: ChunkRegistry) -> void:
	registry = reg

func register_profile(profile_id: String, position: Vector3, schedule: Array) -> void:
	profiles[profile_id] = {
		"position": position,
		"schedule": schedule,
		"state": "virtual",
		"last_tick": 0.0,
	}

func set_player_position(pos: Vector3) -> void:
	player_position = pos
	_update_tiers()

func _update_tiers() -> void:
	# Classify each profile by distance to player
	var new_active: Array = []
	var new_simulated: Array = []
	var new_virtual: Array = []

	for profile_id in profiles.keys():
		var pos: Vector3 = profiles[profile_id]["position"]
		var dist: float = player_position.distance_to(pos)

		if dist < ACTIVE_RADIUS:
			new_active.append(profile_id)
		elif dist < SIMULATED_RADIUS:
			new_simulated.append(profile_id)
		else:
			new_virtual.append(profile_id)

	# Promote/demote with state handoff
	_promote_to_active(new_active)
	_promote_to_simulated(new_simulated)
	_demote_to_virtual(new_virtual)

	# Cap active count
	if active_npcs.size() > MAX_ACTIVE:
		_demote_excess_active()

func _promote_to_active(ids: Array) -> void:
	for id in ids:
		if active_npcs.has(id):
			continue
		var state: Dictionary = {}
		if simulated_npcs.has(id):
			state = simulated_npcs[id]
			simulated_npcs.erase(id)
		elif virtual_npcs.has(id):
			state = virtual_npcs[id]
			virtual_npcs.erase(id)
		if state.has("state"):
			state = state["state"]
		# Spawn body (implemented in Phase 2/3 integration)
		active_npcs[id] = {"position": profiles[id]["position"], "state": state}

func _promote_to_simulated(ids: Array) -> void:
	for id in ids:
		if simulated_npcs.has(id):
			continue
		if active_npcs.has(id):
			# Demote from active - despawn body, keep state
			var state: Dictionary = active_npcs[id]
			active_npcs.erase(id)
			simulated_npcs[id] = state
		elif not virtual_npcs.has(id):
			simulated_npcs[id] = {}

func _demote_to_virtual(ids: Array) -> void:
	for id in ids:
		if virtual_npcs.has(id):
			continue
		if active_npcs.has(id):
			var state: Dictionary = active_npcs[id]
			active_npcs.erase(id)
			virtual_npcs[id] = state
		elif simulated_npcs.has(id):
			virtual_npcs[id] = simulated_npcs[id]
			simulated_npcs.erase(id)
		else:
			# Profile exists but was never promoted — initialize as virtual
			virtual_npcs[id] = {}

func _demote_excess_active() -> void:
	# Demote furthest active NPCs first
	var sorted_ids: Array = active_npcs.keys()
	sorted_ids.custom_sort(func(a, b):
		var da: float = player_position.distance_to(profiles[a]["position"])
		var db: float = player_position.distance_to(profiles[b]["position"])
		return db - da  # Descending distance - furthest first
	)
	while active_npcs.size() > MAX_ACTIVE:
		var id: String = sorted_ids.pop_back()
		var state: Dictionary = active_npcs[id]
		active_npcs.erase(id)
		simulated_npcs[id] = state

func tick(delta: float) -> void:
	# Schedule-driven virtual tick for simulated NPCs
	for id in simulated_npcs.keys():
		var profile: Dictionary = profiles[id]
		var schedule: Array = profile["schedule"]
		# Advance schedule by delta (simplified)
		pass

func get_active_count() -> int:
	return active_npcs.size()

func get_profile_count() -> int:
	return profiles.size()
