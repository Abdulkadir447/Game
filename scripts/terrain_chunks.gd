class_name TerrainChunks
extends Node3D

## Heightmap-based terrain chunks with LOD.
## 64 m chunks matching the chunk registry grid.
## LOD rings halve resolution per step, max 2 levels for low-end hardware.

const CHUNK_SIZE: float = 64.0
const MAX_LOD_LEVELS: int = 2
const HEIGHT_CLAMP: float = 200.0

var root: Node3D = null
var chunk_meshes: Dictionary = {}  # Vector2i → MeshInstance3D
var chunk_collisions: Dictionary = {}  # Vector2i → StaticBody3D
var height_data: Dictionary = {}  # Vector2i → PoolRealArray (heights)

func _ready() -> void:
	root = Node3D.new()
	root.name = "TerrainChunks"
	get_parent().add_child(root) if get_parent() != null else null

## Generate heightmap data for a chunk (deterministic, seed-based).
func generate_heightmap(cx: int, cz: int, seed: int) -> PoolRealArray:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed + (cx * 731914) + (cz * 149357)
	var size: int = 9  # 9x9 height samples per chunk (8x8 quads)
	var heights: PoolRealArray = PoolRealArray()
	heights.resize(size * size)
	for i in range(size * size):
		var x: float = float(i % size) / float(size - 1)
		var z: float = float(i / size) / float(size - 1)
		# Deterministic layered noise approximation
		var h: float = rng.randf_range(0.0, 4.0)
		h += sin(x * 6.28318 * 2.0) * 1.5
		h += cos(z * 6.28318 * 2.0) * 1.0
		heights[i] = clamp(h, 0.0, HEIGHT_CLAMP)
	height_data[Vector2i(cx, cz)] = heights
	return heights

## Build or update a chunk mesh at grid coordinates.
func build_chunk(cx: int, cz: int, seed: int) -> MeshInstance3D:
	var key: Vector2i = Vector2i(cx, cz)
	if chunk_meshes.has(key):
		return chunk_meshes[key]

	var heights: PoolRealArray = generate_heightmap(cx, cz, seed)
	var mesh: ArrayMesh = ArrayMesh.new()
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()

	var samples: int = 9
	for z in range(samples):
		for x in range(samples):
			var h: float = heights[z * samples + x]
			vertices.append(Vector3(float(x) * 8.0, h, float(z) * 8.0))
			normals.append(Vector3(0.0, 1.0, 0.0))

	for z in range(samples - 1):
		for x in range(samples - 1):
			var i0: int = z * samples + x
			var i1: int = i0 + 1
			var i2: int = i0 + samples
			var i3: int = i2 + 1
			indices.append_array(PackedInt32Array([i0, i2, i1, i1, i2, i3]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = Vector3(float(cx) * CHUNK_SIZE, 0.0, float(cz) * CHUNK_SIZE)
	root.add_child(instance)
	chunk_meshes[key] = instance

	# Collision body
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TerrainCollision_%d_%d" % [cx, cz]
	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: HeightMapShape3D = HeightMapShape3D.new()
	# Note: HeightMapShape3D uses the mesh data; simplified here
	collider.shape = shape
	body.add_child(collider)
	root.add_child(body)
	chunk_collisions[key] = body

	return instance

## Unload a chunk (remove mesh and collision).
func unload_chunk(cx: int, cz: int) -> void:
	var key: Vector2i = Vector2i(cx, cz)
	if chunk_meshes.has(key):
		chunk_meshes[key].queue_free()
		chunk_meshes.erase(key)
	if chunk_collisions.has(key):
		chunk_collisions[key].queue_free()
		chunk_collisions.erase(key)
	height_data.erase(key)

## Get height at world position (for player ground snapping).
func get_height_at(wx: float, wz: float) -> float:
	var cx: int = floori(wx / CHUNK_SIZE)
	var cz: int = floori(wz / CHUNK_SIZE)
	var key: Vector2i = Vector2i(cx, cz)
	if not height_data.has(key):
		return 0.0
	var heights: PoolRealArray = height_data[key]
	var samples: int = 9
	var lx: float = (wx - float(cx) * CHUNK_SIZE) / 8.0
	var lz: float = (wz - float(cz) * CHUNK_SIZE) / 8.0
	var x0: int = clamp(floori(lx), 0, samples - 1)
	var z0: int = clamp(floori(lz), 0, samples - 1)
	return heights[z0 * samples + x0]
