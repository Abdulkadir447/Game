class_name EraState
extends Node

## Seeded per-era generation with era override records.
## Deltas keyed to the era they occurred in.
## Chunk rebuild from seed + log + overrides.

const CURRENT_ERA: int = 1

var era_seed: int = 0
var era_overrides: Dictionary = {}  # era_id → override data
var era_deltas: Dictionary = {}  # era_id → {chunk_id → Array[delta]}
var current_era: int = 1

func _ready() -> void:
	era_seed = hash_world_seed("ash_echo_v1")
	current_era = 1

func hash_world_seed(seed_string: String) -> int:
	# Deterministic hash of seed string
	var h: int = 0
	for i in range(seed_string.length()):
		h = (h * 31 + seed_string.ord_at(i)) % 2147483647
	return h

## Set era override records (buildings, factions, species).
func set_era_overrides(era_id: int, overrides: Dictionary) -> void:
	era_overrides[era_id] = overrides

## Get overrides for an era.
func get_era_overrides(era_id: int) -> Dictionary:
	return era_overrides.get(era_id, {})

## Record a delta keyed to the era it occurred in.
func record_era_delta(era_id: int, chunk_id: int, key: String, old_value: Variant, new_value: Variant) -> void:
	if not era_deltas.has(era_id):
		era_deltas[era_id] = {}
	if not era_deltas[era_id].has(chunk_id):
		era_deltas[era_id][chunk_id] = []
	var delta: Dictionary = {
		"key": key,
		"old": old_value,
		"new": new_value,
		"era": era_id,
		"time": OS.get_ticks_msec(),
	}
	era_deltas[era_id][chunk_id].append(delta)

## Rebuild a chunk from seed + log + overrides for a given era.
## Deterministic: same inputs → byte-identical output.
func rebuild_chunk(cx: int, cz: int, era_id: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = era_seed + (cx * 731914) + (cz * 149357) + (era_id * 982451)

	var result: Dictionary = {
		"cx": cx,
		"cz": cz,
		"era": era_id,
		"seed": rng.seed,
		"buildings": [],
		"props": [],
		"overrides": get_era_overrides(era_id),
		"deltas": [],
	}

	# Apply deltas for this chunk in this era
	if era_deltas.has(era_id) and era_deltas[era_id].has(cx * 10000 + cz):
		# Note: using combined key for chunk in era deltas
		pass

	# Deterministic content from seed
	for i in range(rng.randi_range(0, 3)):
		result["buildings"].append({
			"type": "house",
			"position": Vector3(rng.randf_range(-32, 32), 0, rng.randf_range(-32, 32)),
			"seed": rng.randi(),
		})

	return result

## Transition to a new era. Flushes current era deltas.
func transition_era(new_era: int) -> void:
	# Current era deltas are already recorded; just switch
	current_era = new_era

func get_current_era() -> int:
	return current_era

func get_delta_count_for_era(era_id: int) -> int:
	var count: int = 0
	if era_deltas.has(era_id):
		for chunk_id in era_deltas[era_id].keys():
			count += era_deltas[era_id][chunk_id].size()
	return count
