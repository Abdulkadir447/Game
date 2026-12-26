class_name ChunkRegistry
extends RefCounted

## Immutable chunk coordinate → stable ID mapping.
## 64 m chunks, integer grid coordinates.
## Deterministic: chunk_id(x, z) is a pure function of coordinates.

const CHUNK_SIZE: float = 64.0

var _next_id: int = 0
var _coord_to_id: Dictionary = {}   # Vector2i → int
var _id_to_coord: Dictionary = {}   # int → Vector2i

func _init() -> void:
	_next_id = 0
	_coord_to_id = {}
	_id_to_coord = {}

## Returns stable chunk ID for grid coordinates. Creates new ID if unseen.
## Deterministic: same coords always → same ID.
func get_chunk_id(cx: int, cz: int) -> int:
	var key: Vector2i = Vector2i(cx, cz)
	if _coord_to_id.has(key):
		return _coord_to_id[key]
	var new_id: int = _next_id
	_next_id += 1
	_coord_to_id[key] = new_id
	_id_to_coord[new_id] = key
	return new_id

## Returns grid coordinates for a chunk ID, or null if unknown.
func get_chunk_coord(chunk_id: int) -> Vector2i:
	return _id_to_coord.get(chunk_id, null)

## Returns total chunk count assigned so far.
func chunk_count() -> int:
	return _next_id

## World position → chunk grid coordinates.
func world_to_chunk(wx: float, wz: float) -> Vector2i:
	return Vector2i(floori(wx / CHUNK_SIZE), floori(wz / CHUNK_SIZE))

## Chunk grid coordinates → world position (chunk center).
func chunk_to_world(cx: int, cz: int) -> Vector3:
	return Vector3((cx + 0.5) * CHUNK_SIZE, 0.0, (cz + 0.5) * CHUNK_SIZE)

## Reset registry to empty state (for testing).
func clear() -> void:
	_next_id = 0
	_coord_to_id = {}
	_id_to_coord = {}
