class_name ChunkStreamer
extends Node

## Manages chunk load/unload based on player position.
## Load radius: 2 chunks (128 m). Unload radius: 3 chunks (192 m).
## Per-frame load budget: 6 ms.

const LOAD_RADIUS: int = 2
const UNLOAD_RADIUS: int = 3
const PER_FRAME_LOAD_BUDGET_MS: float = 6.0
const HEIGHT_CLAMP: float = 200.0
const HEIGHT_FLOOR: float = -10.0

var registry: ChunkRegistry = null
var floating_origin: FloatingOrigin = null
var player_position: Vector3 = Vector3.ZERO
var loaded_chunks: Dictionary = {}  # chunk_id → {coord, loaded_at}
var load_queue: Array = []

signal chunk_loaded(chunk_id: int, coord: Vector2i)
signal chunk_unloaded(chunk_id: int, coord: Vector2i)
signal rebased(offset: Vector3)

func set_registry(reg: ChunkRegistry) -> void:
	registry = reg

func set_floating_origin(fo: FloatingOrigin) -> void:
	floating_origin = fo
	fo.rebased.connect(_on_rebased)

func _on_rebased(offset: Vector3) -> None:
	# Shift all loaded chunk tracking after rebase
	rebased.emit(offset)

func set_player_position(pos: Vector3) -> void:
	# Clamp height
	player_position = Vector3(pos.x, clamp(pos.y, HEIGHT_FLOOR, HEIGHT_CLAMP), pos.z)
	_update_streaming()

func _update_streaming() -> void:
	if registry == null:
		return

	var center: Vector2i = registry.world_to_chunk(player_position.x, player_position.z)

	# Determine which chunks should be loaded
	var wanted: Array = []
	for cx in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
		for cz in range(center.z - LOAD_RADIUS, center.z + LOAD_RADIUS + 1):
			wanted.append(registry.get_chunk_id(cx, cz))

	# Unload chunks outside unload radius
	var to_unload: Array = []
	for chunk_id in loaded_chunks.keys():
		var coord: Vector2i = registry.get_chunk_coord(chunk_id)
		if coord == null:
			to_unload.append(chunk_id)
			continue
		if abs(coord.x - center.x) > UNLOAD_RADIUS or abs(coord.z - center.z) > UNLOAD_RADIUS:
			to_unload.append(chunk_id)
	for chunk_id in to_unload:
		_unload_chunk(chunk_id)

	# Queue chunks not yet loaded
	for chunk_id in wanted:
		if not loaded_chunks.has(chunk_id):
			load_queue.append({"chunk_id": chunk_id})

	# Process load queue within per-frame budget
	_process_load_queue()

func _process_load_queue() -> None:
	var start: float = OS.get_ticks_msec()
	while load_queue.size() > 0:
		if OS.get_ticks_msec() - start > PER_FRAME_LOAD_BUDGET_MS:
			break  # Defer remaining to next frame
		var item: Dictionary = load_queue.pop_front()
		_load_chunk(item["chunk_id"])

func _load_chunk(chunk_id: int) -> None:
	var coord: Vector2i = registry.get_chunk_coord(chunk_id)
	loaded_chunks[chunk_id] = {"coord": coord, "loaded_at": OS.get_ticks_msec()}
	chunk_loaded.emit(chunk_id, coord)

func _unload_chunk(chunk_id: int) -> None:
	var coord: Vector2i = loaded_chunks[chunk_id]["coord"] if loaded_chunks.has(chunk_id) else null
	loaded_chunks.erase(chunk_id)
	if coord != null:
		chunk_unloaded.emit(chunk_id, coord)

## Teleport player and flush streaming synchronously.
## All chunks at destination loaded before returning.
func teleport(new_position: Vector3) -> None:
	player_position = Vector3(new_position.x, clamp(new_position.y, HEIGHT_FLOOR, HEIGHT_CLAMP), new_position.z)

	# Force synchronous load of all chunks at destination
	var center: Vector2i = registry.world_to_chunk(player_position.x, player_position.z)
	for cx in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
		for cz in range(center.z - LOAD_RADIUS, center.z + LOAD_RADIUS + 1):
			var chunk_id: int = registry.get_chunk_id(cx, cz)
			if not loaded_chunks.has(chunk_id):
				_load_chunk(chunk_id)

	# Unload everything outside unload radius immediately
	_update_streaming()

func get_loaded_count() -> int:
	return loaded_chunks.size()

func is_chunk_loaded(chunk_id: int) -> bool:
	return loaded_chunks.has(chunk_id)
