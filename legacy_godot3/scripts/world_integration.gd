class_name WorldIntegration
extends Node

## Wires existing game loops (contract, death, settlement, rebirth, creation)
## through the chunk layer. Removes always-resident assumptions.

var chunk_registry: ChunkRegistry = null
var chunk_streamer: ChunkStreamer = null
var floating_origin: FloatingOrigin = null
var persistence: Persistence = null
var era_state: EraState = null
var population_lod: PopulationLOD = null

func _ready() -> void:
	# Autoload references set from VillageDemo or Main
	pass

func bind(registry: ChunkRegistry, streamer: ChunkStreamer,
          origin: FloatingOrigin, persist: Persistence,
          era: EraState, population: PopulationLOD) -> void:
	chunk_registry = registry
	chunk_streamer = streamer
	floating_origin = origin
	persistence = persist
	era_state = era
	population_lod = population

	# Cross-connect
	streamer.set_registry(registry)
	streamer.set_floating_origin(origin)
	population_lod.set_registry(registry)

## Contract flow through chunk layer.
## Returns contract data or null if no contract available.
func start_contract(contract_id: String, player_position: Vector3) -> Dictionary:
	var chunk_id: int = chunk_registry.get_chunk_id(
		floori(player_position.x / 64.0),
		floori(player_position.z / 64.0),
	)
	persistence.record_delta(chunk_id, "contract:%s" % contract_id, null, "active")
	return {
		"id": contract_id,
		"chunk": chunk_id,
		"status": "active",
		"position": player_position,
	}

## Death → settlement → rebirth across era boundary.
func handle_death(player_position: Vector3, era_id: int) -> Dictionary:
	var chunk_id: int = chunk_registry.get_chunk_id(
		floori(player_position.x / 64.0),
		floori(player_position.z / 64.0),
	)

	# Settlement: record death event
	persistence.append_event("death", {
		"position": player_position,
		"chunk": chunk_id,
		"era": era_id,
		"time": OS.get_ticks_msec(),
	})

	# Record era delta for death
	era_state.record_era_delta(era_id, chunk_id, "death", null, player_position)

	# Save before rebirth
	var save_result: Dictionary = persistence.save()

	return {
		"chunk": chunk_id,
		"era": era_id,
		"save_result": save_result,
		"rebirth_position": _find_rebirth_position(chunk_id),
	}

func _find_rebirth_position(chunk_id: int) -> Vector3:
	# Find a safe rebirth position within the chunk
	var coord: Vector2i = chunk_registry.get_chunk_coord(chunk_id)
	var center: Vector3 = chunk_registry.chunk_to_world(coord.x, coord.y)
	return Vector3(center.x, 1.0, center.z)

## Rebirth: new body, new contract, no scene reload.
func rebirth(rebirth_position: Vector3, new_era: int) -> Dictionary:
	era_state.transition_era(new_era)
	chunk_streamer.teleport(rebirth_position)

	persistence.append_event("rebirth", {
		"position": rebirth_position,
		"era": new_era,
		"time": OS.get_ticks_msec(),
	})

	return {
		"position": rebirth_position,
		"era": new_era,
		"chunk": chunk_registry.get_chunk_id(
			floori(rebirth_position.x / 64.0),
			floori(rebirth_position.z / 64.0),
		),
	}

## Creation block through chunk layer.
func register_creation(player_position: Vector3, definition: Dictionary) -> Dictionary:
	var chunk_id: int = chunk_registry.get_chunk_id(
		floori(player_position.x / 64.0),
		floori(player_position.z / 64.0),
	)
	persistence.record_delta(chunk_id, "creation", null, definition)
	return {
		"chunk": chunk_id,
		"status": "registered",
	}

## Full loop without scene reload: contract → death → settlement → rebirth → contract
func run_full_loop(start_position: Vector3) -> Dictionary:
	var contract: Dictionary = start_contract("tutorial_01", start_position)
	var death_result: Dictionary = handle_death(start_position, era_state.get_current_era())
	var rebirth_result: Dictionary = rebirth(death_result["rebirth_position"], era_state.get_current_era() + 1)
	var new_contract: Dictionary = start_contract("tutorial_02", rebirth_result["position"])

	return {
		"contract": contract,
		"death": death_result,
		"rebirth": rebirth_result,
		"new_contract": new_contract,
		"no_reload": true,
	}
