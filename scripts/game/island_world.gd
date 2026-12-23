extends Node3D
## Builds and streams the 15 km island: terrain chunks around the player
## (reusing the Phase 1 chunk registry math), ocean, day/night sky, all
## landmark structures, NPCs, enemy region spawners and interactables.
## Chunk meshes carry their own trimesh collision, so the player always walks
## on exactly what is rendered. Built for a 4 GB / 1.10 GHz machine.

const Data = preload("res://scripts/game/data.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")
const ChunkRegistryScript = preload("res://scripts/chunk_registry.gd")
const Decor = preload("res://scripts/game/decor.gd")
const Buildings = preload("res://scripts/game/buildings.gd")
const DayNight = preload("res://scripts/game/day_night.gd")

const CHUNK_SIZE: float = 64.0
const CHUNK_QUADS: int = 8              # 8x8 quads => 9x9 verts per chunk
const BUILD_RADIUS_BY_SETTING: Array = [2, 3, 4]   # view distance low/med/high
const UNLOAD_MARGIN: int = 1
const BUILDS_PER_FRAME: int = 1
const MAP_RES: int = 128

var registry = null
var is_built: bool = false
var day_night: Node3D = null
var terrain_root: Node3D = null
var structures_root: Node3D = null
var actors_root: Node3D = null

var loaded_chunks: Dictionary = {}     # "cx,cz" -> Node3D
var build_queue: Array = []            # Array of Vector2i
var load_radius: int = 2

var map_image: Image = null
var _discover_timer: float = 0.0
var _boundary_toast_cooldown: float = 0.0
var _village_lanterns: Array = []
var _world_built: bool = false

func _ready() -> void:
	registry = ChunkRegistryScript.new()

# ---------------------------------------------------------------------------
# Build (called by main.gd behind the loading screen)
# ---------------------------------------------------------------------------
func build_world() -> void:
	if _world_built:
		return
	_world_built = true
	terrain_root = Node3D.new()
	terrain_root.name = "TerrainRoot"
	add_child(terrain_root)
	structures_root = Node3D.new()
	structures_root.name = "StructuresRoot"
	add_child(structures_root)
	actors_root = Node3D.new()
	actors_root.name = "ActorsRoot"
	add_child(actors_root)
	day_night = DayNight.new()
	add_child(day_night)
	_build_water()
	_build_village()
	_build_landmarks()
	_build_waystones()
	_build_fixed_nodes()
	_build_signposts()
	_spawn_npcs()
	_spawn_enemy_regions()
	_bake_map_image()
	apply_settings()
	is_built = true

func apply_settings() -> void:
	var setting: int = clampi(int(Game.settings.get("view_distance", 0)), 0, 2)
	load_radius = int(BUILD_RADIUS_BY_SETTING[setting])
	if day_night != null:
		day_night.set_shadows(bool(Game.settings.get("shadows", false)))
	if Game.player != null and is_instance_valid(Game.player):
		var cam = Game.player.get_camera()
		if cam != null:
			cam.far = 180.0 + float(setting) * 120.0

func _build_water() -> void:
	var water: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(Data.WORLD_HALF * 2.0 + 400.0, Data.WORLD_HALF * 2.0 + 400.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.32, 0.45, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.25
	mat.metallic = 0.1
	water.mesh = plane
	water.material_override = mat
	water.position = Vector3(0, 0, 0)
	water.name = "Ocean"
	add_child(water)

# ---------------------------------------------------------------------------
# Village of Oakheart
# ---------------------------------------------------------------------------
func _place(building: Node3D, x: float, z: float, yaw_deg: float) -> Node3D:
	var h: float = WorldGen.height_at(x, z)
	building.position = Vector3(x, h, z)
	building.rotation_degrees.y = yaw_deg
	structures_root.add_child(building)
	return building

func _build_village() -> void:
	_place(Buildings.inn(), 16.0, 1612.0, 180.0)
	_place(Buildings.shop(), 46.0, 1584.0, 200.0)
	_place(Buildings.smithy(), -80.0, 1596.0, 160.0)
	_place(Buildings.temple(), 70.0, 1522.0, 190.0)
	_place(Buildings.house(6.0, 5.0, Color(0.8, 0.72, 0.6), Buildings.ROOF), -32.0, 1512.0, 185.0)  # elder house
	_place(Buildings.house(5.0, 4.5, Color(0.75, 0.7, 0.62), Buildings.ROOF_SHINGLE), 30.0, 1506.0, 195.0)
	_place(Buildings.house(5.0, 4.5, Color(0.7, 0.66, 0.6), Buildings.ROOF), -66.0, 1568.0, 150.0)
	_place(Buildings.house(5.5, 4.5, Color(0.78, 0.7, 0.58), Buildings.ROOF_SHINGLE), 56.0, 1552.0, 210.0)
	_place(Buildings.well(), 0.0, 1548.0, 0.0)
	_place(Buildings.farm_field(), -300.0, 1392.0, 10.0)
	_place(Buildings.house(5.0, 4.5, Color(0.72, 0.66, 0.55), Buildings.ROOF), -318.0, 1414.0, 90.0)  # farmhouse
	_place(Buildings.dock_pier(), 452.0, 1672.0, 0.0)
	_place(Buildings.dock_hut(), 436.0, 1642.0, 160.0)
	# lanterns around the plaza (lights only glow at night)
	for lp in [Vector2(-14, 1540), Vector2(14, 1560), Vector2(-30, 1575), Vector2(40, 1545)]:
		var lantern: Node3D = Buildings.lantern_post()
		var lh: float = WorldGen.height_at(lp.x, lp.y)
		lantern.position = Vector3(lp.x, lh, lp.y)
		structures_root.add_child(lantern)
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.8, 0.45)
		light.omni_range = 9.0
		light.light_energy = 0.0
		light.position = Vector3(lp.x, lh + 2.7, lp.y)
		structures_root.add_child(light)
		_village_lanterns.append(light)

func _build_landmarks() -> void:
	# Bandit camp: three tents + palisade scraps
	_place(Buildings.tent(Color(0.5, 0.35, 0.28)), -1372.0, 292.0, 40.0)
	_place(Buildings.tent(Color(0.45, 0.32, 0.26)), -1330.0, 268.0, 130.0)
	_place(Buildings.tent(Color(0.52, 0.38, 0.3)), -1348.0, 322.0, 250.0)
	_place(Buildings.ruin_wall(5.0), -1395.0, 330.0, 70.0)
	# Sunken ruins: arch, pillar ring, broken walls, altar
	_place(Buildings.ruin_arch(), -150.0, -160.0, 0.0)
	var i: int = 0
	while i < 6:
		var ang: float = float(i) * TAU / 6.0
		var px: float = -150.0 + cos(ang) * 26.0
		var pz: float = -250.0 + sin(ang) * 26.0
		_place(Buildings.ruin_pillar(3.6, i % 2 == 0), px, pz, float(i) * 60.0)
		i += 1
	_place(Buildings.ruin_wall(9.0), -190.0, -230.0, 80.0)
	_place(Buildings.ruin_wall(7.0), -110.0, -280.0, 20.0)
	_place(Buildings.altar(), -150.0, -268.0, 0.0)
	# Grey lighthouse on the cape
	_place(Buildings.lighthouse(), 1452.0, -1042.0, 0.0)
	# Watcher's Peak arena: ring of broken pillars
	var j: int = 0
	while j < 7:
		var ang2: float = float(j) * TAU / 7.0
		var qx: float = -350.0 + cos(ang2) * 22.0
		var qz: float = -1770.0 + sin(ang2) * 22.0
		_place(Buildings.ruin_pillar(2.6, true), qx, qz, float(j) * 51.0)
		j += 1
	_place(Buildings.ruin_arch(), -350.0, -1745.0, 180.0)

func _build_waystones() -> void:
	var interactable_script = load("res://scripts/game/interactable.gd")
	for ws_id in Data.WAYSTONES:
		var ws: Dictionary = Data.WAYSTONES[ws_id]
		var pos: Vector2 = ws.get("pos", Vector2.ZERO)
		var h: float = WorldGen.height_at(pos.x, pos.y)
		var node: Node3D = Node3D.new()
		node.set_script(interactable_script)
		node.call("configure", {"type": "waystone", "id": ws_id, "name": ws.get("name", ws_id)})
		node.position = Vector3(pos.x, h, pos.y)
		structures_root.add_child(node)

func _build_fixed_nodes() -> void:
	var interactable_script = load("res://scripts/game/interactable.gd")
	for cfg in WorldGen.FIXED_NODES:
		var pos: Vector2 = cfg.get("pos", Vector2.ZERO)
		var h: float = WorldGen.height_at(pos.x, pos.y)
		var node: Node3D = Node3D.new()
		node.set_script(interactable_script)
		node.call("configure", cfg)
		node.position = Vector3(pos.x, h, pos.y)
		structures_root.add_child(node)

func _build_signposts() -> void:
	var interactable_script = load("res://scripts/game/interactable.gd")
	var posts: Array = [
		{"pos": Vector2(-4.0, 1494.0), "text": "Oakheart Village. North: Sunken Ruins. West: Bandit Camp (unwelcome)."},
		{"pos": Vector2(-140.0, -60.0), "text": "Sunken Ruins. The dead keep hours. They keep them poorly."},
		{"pos": Vector2(-1235.0, 375.0), "text": "Bandit Camp ahead, mostly. Turn back, wisely."},
		{"pos": Vector2(-300.0, -1500.0), "text": "Watcher's Peak. The wind has opinions above this point."},
		{"pos": Vector2(420.0, 1620.0), "text": "Fisher's Rest. Fish as welcome as the company."},
	]
	for p in posts:
		var pos: Vector2 = p["pos"]
		var h: float = WorldGen.height_at(pos.x, pos.y)
		var node: Node3D = Node3D.new()
		node.set_script(interactable_script)
		node.call("configure", {"type": "signpost", "id": "sign_%d_%d" % [int(pos.x), int(pos.y)], "text": p["text"]})
		node.position = Vector3(pos.x, h, pos.y)
		structures_root.add_child(node)

# ---------------------------------------------------------------------------
# Actors
# ---------------------------------------------------------------------------
func _spawn_npcs() -> void:
	var npc_script = load("res://scripts/game/npc.gd")
	for npc_id in Data.NPCS:
		var npc: Node3D = Node3D.new()
		npc.set_script(npc_script)
		npc.call("configure", npc_id)
		actors_root.add_child(npc)

func _spawn_enemy_regions() -> void:
	var spawner_script = load("res://scripts/game/enemy_spawner.gd")
	var regions: Array = [
		{"enemy": "wolf", "center": Vector2(-150.0, 1450.0), "radius": 380.0, "count": 4, "salt": 11},
		{"enemy": "wolf", "center": Vector2(900.0, 600.0), "radius": 450.0, "count": 3, "salt": 12},
		{"enemy": "wolf", "center": Vector2(-150.0, 200.0), "radius": 260.0, "count": 2, "salt": 13},
		{"enemy": "bandit", "center": Vector2(-1350.0, 300.0), "radius": 340.0, "count": 4, "salt": 21},
		{"enemy": "bandit_archer", "center": Vector2(-700.0, 160.0), "radius": 240.0, "count": 2, "salt": 22},
		{"enemy": "skeleton", "center": Vector2(-150.0, -250.0), "radius": 200.0, "count": 4, "salt": 31},
		{"enemy": "skeleton", "center": Vector2(-340.0, -1100.0), "radius": 280.0, "count": 3, "salt": 32},
	]
	for cfg in regions:
		var spawner: Node3D = Node3D.new()
		spawner.set_script(spawner_script)
		spawner.call("configure", cfg)
		actors_root.add_child(spawner)
	var guardian: Node3D = Node3D.new()
	guardian.set_script(spawner_script)
	guardian.call("configure", {"enemy": "skeleton_guardian", "center": WorldGen.GUARDIAN_SPAWN["pos"], "boss": false, "guardian": true, "salt": 41})
	actors_root.add_child(guardian)
	var boss: Node3D = Node3D.new()
	boss.set_script(spawner_script)
	boss.call("configure", {"enemy": "ashen_warden", "center": WorldGen.BOSS_SPAWN["pos"], "boss": true, "salt": 42})
	actors_root.add_child(boss)

# ---------------------------------------------------------------------------
# Terrain streaming
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if not _world_built:
		return
	if Game.player == null or not is_instance_valid(Game.player):
		return
	var p: Vector3 = Game.player.global_position
	_update_streaming(p)
	_discover_timer -= delta
	if _discover_timer <= 0.0:
		_discover_timer = 0.7
		_check_discovery(p)
		_update_lanterns()
	_check_boundary(p, delta)

func prebuild_around(pos: Vector3) -> int:
	## Synchronously builds the chunks under the player (loading screen).
	var center: Vector2i = Vector2i(floori(pos.x / CHUNK_SIZE), floori(pos.z / CHUNK_SIZE))
	var built: int = 0
	var r: int = mini(load_radius, 2)
	var cx: int = center.x - r
	while cx <= center.x + r:
		var cz: int = center.y - r
		while cz <= center.y + r:
			if _build_chunk(cx, cz):
				built += 1
			cz += 1
		cx += 1
	return built

func _update_streaming(player_pos: Vector3) -> void:
	var center: Vector2i = Vector2i(floori(player_pos.x / CHUNK_SIZE), floori(player_pos.z / CHUNK_SIZE))
	build_queue.clear()
	var r: int = load_radius
	var cx: int = center.x - r
	while cx <= center.x + r:
		var cz: int = center.y - r
		while cz <= center.y + r:
			var key: String = "%d,%d" % [cx, cz]
			if not loaded_chunks.has(key):
				build_queue.append(Vector2i(cx, cz))
			cz += 1
		cx += 1
	# unload far chunks
	var to_free: Array = []
	for key in loaded_chunks:
		var parts: PackedStringArray = key.split(",")
		var c: Vector2i = Vector2i(int(parts[0]), int(parts[1]))
		if absi(c.x - center.x) > r + UNLOAD_MARGIN or absi(c.y - center.y) > r + UNLOAD_MARGIN:
			to_free.append(key)
	for key in to_free:
		var node: Node3D = loaded_chunks[key]
		if is_instance_valid(node):
			node.queue_free()
		loaded_chunks.erase(key)
	# build nearest first, one per frame
	if build_queue.size() > 0:
		build_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = (a - center).length_squared()
			var db: int = (b - center).length_squared()
			return da < db)
		var built_this_frame: int = 0
		while built_this_frame < BUILDS_PER_FRAME and build_queue.size() > 0:
			var c2: Vector2i = build_queue.pop_front()
			if _build_chunk(c2.x, c2.y):
				built_this_frame += 1

func _build_chunk(cx: int, cz: int) -> bool:
	var key: String = "%d,%d" % [cx, cz]
	if loaded_chunks.has(key):
		return false
	var origin_x: float = float(cx) * CHUNK_SIZE
	var origin_z: float = float(cz) * CHUNK_SIZE
	if absf(origin_x) > Data.WORLD_HALF or absf(origin_z) > Data.WORLD_HALF:
		loaded_chunks[key] = Node3D.new()  # empty placeholder outside the sheet
		return false
	var chunk: Node3D = Node3D.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	if DisplayServer.get_name() == "headless":
		# Dummy renderer (CI smoke): no ArrayMesh/trimesh — a flat box keeps
		# the player standing and the dummy rasteriser out of trouble.
		var hb: float = WorldGen.height_at(origin_x + CHUNK_SIZE * 0.5, origin_z + CHUNK_SIZE * 0.5)
		var hbody: StaticBody3D = StaticBody3D.new()
		var hcol: CollisionShape3D = CollisionShape3D.new()
		var hbox: BoxShape3D = BoxShape3D.new()
		hbox.size = Vector3(CHUNK_SIZE, 4.0, CHUNK_SIZE)
		hcol.shape = hbox
		hbody.position = Vector3(CHUNK_SIZE * 0.5, hb - 2.0, CHUNK_SIZE * 0.5)
		hbody.add_child(hcol)
		chunk.add_child(hbody)
		terrain_root.add_child(chunk)
		loaded_chunks[key] = chunk
		return true
	var mesh: ArrayMesh = _build_chunk_mesh(origin_x, origin_z)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	chunk.add_child(mi)
	# collision from the render mesh itself: walk exactly what you see
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	chunk.add_child(body)
	_add_chunk_decor(chunk, cx, cz, origin_x, origin_z)
	terrain_root.add_child(chunk)
	loaded_chunks[key] = chunk
	return true

func _build_chunk_mesh(origin_x: float, origin_z: float) -> ArrayMesh:
	var n: int = CHUNK_QUADS + 1
	var step: float = CHUNK_SIZE / float(CHUNK_QUADS)
	var heights: Array = []
	heights.resize(n * n)
	var iz: int = 0
	while iz < n:
		var row_z: float = origin_z + float(iz) * step
		var ix: int = 0
		while ix < n:
			heights[iz * n + ix] = WorldGen.height_at(origin_x + float(ix) * step, row_z)
			ix += 1
		iz += 1
	var verts: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	iz = 0
	while iz < n:
		var ix2: int = 0
		while ix2 < n:
			var vx: float = origin_x + float(ix2) * step
			var vz: float = origin_z + float(iz) * step
			var h: float = float(heights[iz * n + ix2])
			var vindex: int = iz * n + ix2
			verts[vindex] = Vector3(vx, h, vz)
			# normal from neighbouring heights
			var hl: float = float(heights[iz * n + maxi(ix2 - 1, 0)])
			var hr: float = float(heights[iz * n + mini(ix2 + 1, n - 1)])
			var hd: float = float(heights[maxi(iz - 1, 0) * n + ix2])
			var hu: float = float(heights[mini(iz + 1, n - 1) * n + ix2])
			normals[vindex] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			colors[vindex] = _cheap_terrain_color(vx, vz, h)
			ix2 += 1
		iz += 1
	iz = 0
	while iz < n - 1:
		var ix3: int = 0
		while ix3 < n - 1:
			var a: int = iz * n + ix3
			var b: int = a + 1
			var c: int = a + n
			var d: int = c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
			ix3 += 1
		iz += 1
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _terrain_material())
	return mesh

func _cheap_terrain_color(x: float, z: float, h: float) -> Color:
	## Fast biome tint for vertices (avoids the full biome_at cost per vertex).
	var v: float = (WorldGen.value_noise(x * 0.35, z * 0.35, WorldGen.SEED + 505) - 0.5) * 0.1
	var base: Color
	if h < 0.05:
		base = Color(0.25, 0.32, 0.34)
	elif h < 1.8:
		base = Color(0.83, 0.76, 0.55)
	elif h > 44.0:
		base = Color(0.52, 0.5, 0.48)
	elif h > 30.0:
		base = Color(0.5, 0.55, 0.38)
	elif WorldGen.moisture_at(x, z) > 0.54:
		base = Color(0.24, 0.42, 0.22)
	else:
		base = Color(0.42, 0.62, 0.3)
	return Color(clampf(base.r + v, 0.0, 1.0), clampf(base.g + v, 0.0, 1.0), clampf(base.b + v, 0.0, 1.0))

static var _terrain_mat: StandardMaterial3D = null

func _terrain_material() -> StandardMaterial3D:
	if _terrain_mat != null:
		return _terrain_mat
	_terrain_mat = StandardMaterial3D.new()
	_terrain_mat.vertex_color_use_as_albedo = true
	_terrain_mat.roughness = 1.0
	# two-sided: immune to winding differences, negligible cost at this scale
	_terrain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _terrain_mat

func _add_chunk_decor(chunk: Node3D, cx: int, cz: int, origin_x: float, origin_z: float) -> void:
	var center_x: float = origin_x + CHUNK_SIZE * 0.5
	var center_z: float = origin_z + CHUNK_SIZE * 0.5
	var biome: String = WorldGen.biome_at(center_x, center_z)
	var tree_transforms: Array = []
	var rock_transforms: Array = []
	var grass_transforms: Array = []
	var bush_transforms: Array = []
	if biome == "forest":
		var pts: Array = WorldGen.scatter_in_chunk(cx, cz, 1, 9, CHUNK_SIZE)
		for pt in pts:
			var h: float = WorldGen.height_at(pt.x, pt.y)
			if h > 1.6 and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3 and WorldGen.pad_mask_at(pt.x, pt.y) < 0.3:
				var t: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * (0.8 + 0.5 * WorldGen.hash2(int(pt.x), int(pt.y), 5))), Vector3(pt.x, h, pt.y))
				tree_transforms.append(t)
	elif biome == "grass" or biome == "pad":
		var gcount: int = 5 if biome == "grass" else 0
		var gpts: Array = WorldGen.scatter_in_chunk(cx, cz, 2, gcount, CHUNK_SIZE)
		for pt in gpts:
			var h2: float = WorldGen.height_at(pt.x, pt.y)
			if h2 > 1.6 and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3:
				grass_transforms.append(Transform3D(Basis(), Vector3(pt.x, h2, pt.y)))
		var bpts: Array = WorldGen.scatter_in_chunk(cx, cz, 3, 1, CHUNK_SIZE)
		for pt in bpts:
			var h3: float = WorldGen.height_at(pt.x, pt.y)
			if h3 > 1.6 and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3 and WorldGen.pad_mask_at(pt.x, pt.y) < 0.3 and biome == "grass":
				bush_transforms.append(Transform3D(Basis(), Vector3(pt.x, h3, pt.y)))
	elif biome == "highland" or biome == "mountain":
		var rpts: Array = WorldGen.scatter_in_chunk(cx, cz, 4, 4, CHUNK_SIZE)
		for pt in rpts:
			var h4: float = WorldGen.height_at(pt.x, pt.y)
			if h4 > 2.0:
				rock_transforms.append(Transform3D(Basis().scaled(Vector3.ONE * (0.7 + 0.8 * WorldGen.hash2(int(pt.x), int(pt.y), 6))), Vector3(pt.x, h4, pt.y)))
	elif biome == "beach":
		var tpts: Array = WorldGen.scatter_in_chunk(cx, cz, 5, 1, CHUNK_SIZE)
		for pt in tpts:
			var h5: float = WorldGen.height_at(pt.x, pt.y)
			if h5 > 1.0:
				rock_transforms.append(Transform3D(Basis().scaled(Vector3.ONE * 0.6), Vector3(pt.x, h5, pt.y)))
	if tree_transforms.size() > 0:
		var use_pine: bool = WorldGen.hash2(cx, cz, 7) > 0.5
		var mesh: Mesh = Decor.pine_tree_mesh() if use_pine else Decor.oak_tree_mesh()
		chunk.add_child(Decor.multimesh_from(mesh, tree_transforms))
	if rock_transforms.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.rock_mesh(), rock_transforms))
	if grass_transforms.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.grass_mesh(), grass_transforms))
	if bush_transforms.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.bush_mesh(), bush_transforms))

# ---------------------------------------------------------------------------
# Helpers used across the game
# ---------------------------------------------------------------------------
func ground_height(x: float, z: float) -> float:
	return WorldGen.height_at(x, z)

func is_water(x: float, z: float) -> bool:
	return WorldGen.height_at(x, z) < -0.35

func dry_spawn_near(pos: Vector3) -> Vector3:
	## Nearest point with dry ground, spiralling out a few metres at a time.
	if not is_water(pos.x, pos.z):
		return Vector3(pos.x, ground_height(pos.x, pos.z), pos.z)
	var r: float = 4.0
	while r <= 60.0:
		var i: int = 0
		while i < 12:
			var ang: float = float(i) * TAU / 12.0
			var x: float = pos.x + cos(ang) * r
			var z: float = pos.z + sin(ang) * r
			if not is_water(x, z):
				return Vector3(x, ground_height(x, z), z)
			i += 1
		r += 4.0
	var spawn: Vector2 = Data.VILLAGE_SPAWN
	return Vector3(spawn.x, ground_height(spawn.x, spawn.y), spawn.y)

func _check_discovery(p: Vector3) -> void:
	var lm: String = WorldGen.landmark_at(p.x, p.z)
	if lm != "":
		Game.discover_landmark(lm)

func _update_lanterns() -> void:
	var on: bool = Game.is_night()
	for light in _village_lanterns:
		if is_instance_valid(light):
			light.light_energy = 1.4 if on else 0.0

func _check_boundary(p: Vector3, delta: float) -> void:
	## Soft current: the open sea pushes a swimmer back toward the island.
	_boundary_toast_cooldown = maxf(_boundary_toast_cooldown - delta, 0.0)
	var r: float = Vector2(p.x, p.z).length()
	if r > 2470.0:
		var inward: Vector3 = Vector3(-p.x, 0, -p.z).normalized()
		Game.player.global_position += inward * 8.0 * delta
		if _boundary_toast_cooldown <= 0.0:
			_boundary_toast_cooldown = 6.0
			Game.notify("The open current is too strong. The isle pulls you back.", Color(0.6, 0.8, 1.0))

# ---------------------------------------------------------------------------
# Map baking
# ---------------------------------------------------------------------------
func _bake_map_image() -> void:
	map_image = Image.create(MAP_RES, MAP_RES, false, Image.FORMAT_RGB8)
	var half: float = Data.WORLD_HALF
	var iz: int = 0
	while iz < MAP_RES:
		var z: float = -half + (float(iz) + 0.5) * (half * 2.0 / float(MAP_RES))
		var ix: int = 0
		while ix < MAP_RES:
			var x: float = -half + (float(ix) + 0.5) * (half * 2.0 / float(MAP_RES))
			var h: float = WorldGen.height_raw(x, z)
			var color: Color
			if h < 0.05:
				color = Color(0.13, 0.25, 0.38)
			elif h < 1.8:
				color = Color(0.8, 0.74, 0.52)
			elif h > 44.0:
				color = Color(0.6, 0.58, 0.55)
			elif h > 30.0:
				color = Color(0.45, 0.5, 0.35)
			elif WorldGen.moisture_at(x, z) > 0.54:
				color = Color(0.2, 0.38, 0.2)
			else:
				color = Color(0.4, 0.58, 0.28)
			# landmark dots
			map_image.set_pixel(ix, iz, color)
			ix += 1
		iz += 1

func get_map_texture() -> ImageTexture:
	if map_image == null:
		_bake_map_image()
	return ImageTexture.create_from_image(map_image)

func world_to_map(x: float, z: float, map_size: Vector2) -> Vector2:
	var half: float = Data.WORLD_HALF
	var u: float = (x + half) / (half * 2.0)
	var v: float = (z + half) / (half * 2.0)
	return Vector2(u * map_size.x, v * map_size.y)
