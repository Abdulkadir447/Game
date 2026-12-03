class_name RoomDirector
extends Node
## Deterministic one-room loop; existing numeric save states stay stable.
## Preparation -> fight -> authored aftermath -> explicit exit -> complete.
## Only aftermath/completion checkpoints persist; combat retries start fresh.

enum State { FIGHT, AFTERMATH, FAILED, PREPARE, COMPLETE }

@export var fragments: Array[RoomFragment] = []

var state: int = State.PREPARE
var hits: int = 0
var dodges: int = 0
var seed_value: int = 447
var selected_id: String = ""
var weapon_collected: bool = false


func begin_fight() -> bool:
	if state != State.PREPARE:
		return false
	weapon_collected = true
	state = State.FIGHT
	return true


func complete_room() -> bool:
	if state != State.AFTERMATH:
		return false
	state = State.COMPLETE
	return true


func resolve_fight() -> RoomFragment:
	if state != State.FIGHT:
		return selected_fragment()
	var candidates: Array[RoomFragment] = []
	var total: int = 0
	for fragment: RoomFragment in fragments:
		if fragment.allows(hits, dodges) and fragment.weight > 0:
			candidates.append(fragment)
			total += fragment.weight
	if total == 0:
		push_error("Director has no eligible authored fragment")
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pick: int = rng.randi_range(1, total)
	for fragment: RoomFragment in candidates:
		pick -= fragment.weight
		if pick <= 0:
			selected_id = fragment.id
			state = State.AFTERMATH
			return fragment
	return null


func selected_fragment() -> RoomFragment:
	for fragment: RoomFragment in fragments:
		if fragment.id == selected_id:
			return fragment
	return null


func save_checkpoint(path: String) -> Error:
	if state not in [State.AFTERMATH, State.COMPLETE] or not weapon_collected:
		return ERR_INVALID_DATA
	var fragment: RoomFragment = selected_fragment()
	if fragment == null or not fragment.allows(hits, dodges) or hits < 0 or hits >= 3 or dodges < 0:
		return ERR_INVALID_DATA
	var data := ConfigFile.new()
	data.set_value("room", "version", 2)
	data.set_value("room", "state", state)
	data.set_value("room", "hits", hits)
	data.set_value("room", "dodges", dodges)
	data.set_value("room", "seed", seed_value)
	data.set_value("room", "fragment", selected_id)
	data.set_value("room", "weapon_collected", weapon_collected)
	return data.save(path)


func load_checkpoint(path: String) -> bool:
	var data := ConfigFile.new()
	if data.load(path) != OK:
		return false
	for key: String in ["version", "state", "hits", "dodges", "seed", "fragment"]:
		if not data.has_section_key("room", key):
			return false
	# Validate into locals before changing live state. v1 clears migrate to an
	# equipped aftermath so earlier Android saves do not strand the player.
	var schema: Variant = data.get_value("room", "version", null)
	var saved_state: Variant = data.get_value("room", "state", null)
	if not schema is int or not saved_state is int:
		return false
	if schema not in [1, 2] or saved_state not in [State.AFTERMATH, State.COMPLETE]:
		return false
	if schema == 1 and saved_state != State.AFTERMATH:
		return false
	if schema == 2 and not data.has_section_key("room", "weapon_collected"):
		return false
	var saved_weapon: Variant = true if schema == 1 else data.get_value("room", "weapon_collected", null)
	var saved_hits: Variant = data.get_value("room", "hits", null)
	var saved_dodges: Variant = data.get_value("room", "dodges", null)
	var saved_seed: Variant = data.get_value("room", "seed", null)
	var saved_id: Variant = data.get_value("room", "fragment", null)
	if not saved_hits is int or not saved_dodges is int or not saved_seed is int or not saved_id is String:
		return false
	if not saved_weapon is bool or not saved_weapon or saved_hits < 0 or saved_hits >= 3 or saved_dodges < 0:
		return false
	for fragment: RoomFragment in fragments:
		if fragment.id == saved_id and fragment.allows(saved_hits, saved_dodges) and fragment.weight > 0:
			hits = saved_hits
			dodges = saved_dodges
			seed_value = saved_seed
			selected_id = saved_id
			weapon_collected = saved_weapon
			state = saved_state
			return true
	return false
