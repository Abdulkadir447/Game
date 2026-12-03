class_name RoomDirector
extends Node
## Minimal deterministic Director for this room, not a general narrative framework.
## FIGHT -> AFTERMATH or FAILED; fragments are filtered before a seeded weighted pick.
## Only cleared-room checkpoints persist. Combat resumes from a fresh encounter.

enum State { FIGHT, AFTERMATH, FAILED }

@export var fragments: Array[RoomFragment] = []

var state: int = State.FIGHT
var hits: int = 0
var dodges: int = 0
var seed_value: int = 447
var selected_id: String = ""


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
	if state != State.AFTERMATH:
		return ERR_INVALID_DATA
	var data := ConfigFile.new()
	data.set_value("room", "version", 1)
	data.set_value("room", "state", state)
	data.set_value("room", "hits", hits)
	data.set_value("room", "dodges", dodges)
	data.set_value("room", "seed", seed_value)
	data.set_value("room", "fragment", selected_id)
	return data.save(path)


func load_checkpoint(path: String) -> bool:
	var data := ConfigFile.new()
	if data.load(path) != OK:
		return false
	# Validate all fields before changing live state; unknown versions fail closed.
	if data.get_value("room", "version", 0) != 1 or data.get_value("room", "state", -1) != State.AFTERMATH:
		return false
	var saved_hits: Variant = data.get_value("room", "hits", null)
	var saved_dodges: Variant = data.get_value("room", "dodges", null)
	var saved_seed: Variant = data.get_value("room", "seed", null)
	var saved_id: Variant = data.get_value("room", "fragment", null)
	if not saved_hits is int or not saved_dodges is int or not saved_seed is int or not saved_id is String:
		return false
	if saved_hits < 0 or saved_dodges < 0:
		return false
	for fragment: RoomFragment in fragments:
		if fragment.id == saved_id and fragment.allows(saved_hits, saved_dodges) and fragment.weight > 0:
			hits = saved_hits
			dodges = saved_dodges
			seed_value = saved_seed
			selected_id = saved_id
			state = State.AFTERMATH
			return true
	return false
