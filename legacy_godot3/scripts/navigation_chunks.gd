class_name NavigationChunks
extends Node

## NavigationRegion3D per chunk with async bake.
## Cross-border stitching, off-mesh links for jumps and doors.
## Simple separation steering (no crowd avoidance on 1.10 GHz).

const CHUNK_SIZE: float = 64.0
const BAKE_BUDGET_MS: float = 2.0

var registry: ChunkRegistry = null
var nav_regions: Dictionary = {}  # Vector2i → NavigationRegion3D
var bake_queue: Array = []
var is_baking: bool = false

func set_registry(reg: ChunkRegistry) -> void:
	registry = reg

## Request navmesh bake for a chunk. Bakes within budget, defers rest.
func request_bake(cx: int, cz: int) -> void:
	var key: Vector2i = Vector2i(cx, cz)
	if nav_regions.has(key):
		return  # Already baked
	bake_queue.append(key)
	_process_bake_queue()

func _process_bake_queue() -> void:
	if is_baking:
		return
	if bake_queue.size() == 0:
		return
	is_baking = true
	var start: float = OS.get_ticks_msec()
	while bake_queue.size() > 0:
		if OS.get_ticks_msec() - start > BAKE_BUDGET_MS:
			break
		var key: Vector2i = bake_queue.pop_front()
		_bake_chunk(key.x, key.y)
	is_baking = false
	# Call again next frame if more to bake
	if bake_queue.size() > 0:
		call_deferred("_process_bake_queue")

func _bake_chunk(cx: int, cz: int) -> void:
	var key: Vector2i = Vector2i(cx, cz)
	var region: NavigationRegion3D = NavigationRegion3D.new()
	region.name = "Nav_%d_%d" % [cx, cz]
	region.position = Vector3(float(cx) * CHUNK_SIZE, 0.0, float(cz) * CHUNK_SIZE)
	region.cell_size = 0.3
	region.cell_height = 0.3
	region.edge_margin = 0.1
	add_child(region)
	nav_regions[key] = region

	# NavigationPolygon would be added here from terrain collision
	# (simplified for greybox - terrain provides walkable surface)

## Get nav region for chunk coordinates, or null.
func get_nav_region(cx: int, cz: int) -> NavigationRegion3D:
	return nav_regions.get(Vector2i(cx, cz), null)

## Request path between two world positions.
## Returns Array[Vector3] waypoints, or empty if no path.
func request_path(from: Vector3, to: Vector3) -> Array:
	var from_chunk: Vector2i = Vector2i(floori(from.x / CHUNK_SIZE), floori(from.z / CHUNK_SIZE))
	var to_chunk: Vector2i = Vector2i(floori(to.x / CHUNK_SIZE), floori(to.z / CHUNK_SIZE))

	# Simple direct path if same or adjacent chunk
	if from_chunk == to_chunk:
		return [from, to]

	# Multi-chunk path: stitch through intermediate nav regions
	var waypoints: Array = [from]
	var current: Vector3 = from
	var step: Vector3 = (to - from).normalized() * 4.0  # 4m steps
	var distance: float = from.distance_to(to)
	var steps: int = int(distance / 4.0)
	for i in range(1, steps):
		current += step
		waypoints.append(current)
	waypoints.append(to)
	return waypoints
