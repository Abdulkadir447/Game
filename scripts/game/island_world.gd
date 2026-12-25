extends Node3D
## Builds and streams the 15 km island: terrain chunks around the player
## (reusing the Phase 1 chunk registry math), ocean, day/night sky, all
## landmark structures, NPCs, enemy region spawners and interactables.
## Chunk meshes carry their own trimesh collision, so the player always walks
## on exactly what is rendered. v3: PBR splat terrain, shader ocean, layered
## flora and full-quality lighting — the old low-spec budget is gone.

const Data = preload("res://scripts/game/data.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")
const ChunkRegistryScript = preload("res://scripts/chunk_registry.gd")
const Decor = preload("res://scripts/game/decor.gd")
const Buildings = preload("res://scripts/game/buildings.gd")
const DayNight = preload("res://scripts/game/day_night.gd")
const Materials = preload("res://scripts/game/materials.gd")
const MeshKit = preload("res://scripts/game/meshkit.gd")

const CHUNK_SIZE: float = 64.0
# Scatter limits — the environment-kits scatter skill rejects any instance
# outside its slope or height range, so nothing grows out of a cliff face.
const TREE_MAX_SLOPE_DEG: float = 30.0
const TREE_MAX_HEIGHT: float = 58.0
const GROUND_COVER_MAX_SLOPE_DEG: float = 32.0
var _chunks_built: int = 0
var _chunk_usec: int = 0
const CHUNK_QUADS: int = 48             # v3: 48x48 quads (~1.3 m per quad) — real
                                      # ground detail instead of a flat sheet with bumps
const BUILD_RADIUS_BY_SETTING: Array = [2, 3, 4]   # view distance low/med/high
const UNLOAD_MARGIN: int = 1
const BUILDS_PER_FRAME: int = 1
const MAP_RES: int = 256                 # v3: crisp island map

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
	# Build + erode the island height grid once, here, so the cost lands behind
	# the loading screen instead of stuttering the first chunk.
	var t_hf: int = Time.get_ticks_msec()
	WorldGen.ensure_heightfield()
	print("WorldGen: heightfield %dx%d eroded in %d ms" % [
		WorldGen.EROSION_RES, WorldGen.EROSION_RES, Time.get_ticks_msec() - t_hf])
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

var ocean_node: MeshInstance3D = null

func _build_water() -> void:
	# v3: stylized fantasy ocean — animated dual-wave shader, sun glints
	var water: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(Data.WORLD_HALF * 2.0 + 400.0, Data.WORLD_HALF * 2.0 + 400.0)
	plane.subdivide_width = 64
	plane.subdivide_depth = 64
	water.mesh = plane
	var wmat: Material = Materials.water()
	water.material_override = wmat
	water.position = Vector3(0, 0, 0)
	water.name = "Ocean"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	ocean_node = water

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
	## v2: a SMALL beginner village — everything sits inside a 36 m palisade
	## ring around the well; the rest of the island is monster forest.
	_place(Buildings.inn(), -14.0, 1584.0, 180.0)
	_place(Buildings.shop(), 20.0, 1580.0, 200.0)
	_place(Buildings.smithy(), -26.0, 1552.0, 160.0)
	_place(Buildings.temple(), 22.0, 1538.0, 190.0)
	_place(Buildings.house(6.0, 5.0, Color(0.8, 0.72, 0.6), Buildings.ROOF), -12.0, 1538.0, 185.0)   # elder house
	_place(Buildings.house(5.0, 4.5, Color(0.75, 0.7, 0.62), Buildings.ROOF_SHINGLE), 26.0, 1560.0, 210.0)
	_place(Buildings.house(5.0, 4.5, Color(0.7, 0.66, 0.6), Buildings.ROOF), -28.0, 1572.0, 150.0)
	_place(Buildings.well(), 2.0, 1552.0, 0.0)
	# palisade ring with a south gate
	var palisade: Node3D = Buildings.palisade_ring(36.0)
	var ph: float = WorldGen.height_at(0.0, 1560.0)
	palisade.position = Vector3(0.0, ph, 1560.0)
	structures_root.add_child(palisade)
	# lanterns around the plaza (lights only glow at night)
	for lp in [Vector2(-8, 1548), Vector2(12, 1556), Vector2(-16, 1566), Vector2(18, 1568)]:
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
		{"pos": Vector2(2.0, 1522.0), "text": "South gate of the beginner village. Past the palisade: forest, and everything in it."},
		{"pos": Vector2(-60.0, 1450.0), "text": "The forest bites. Wolves near, worse further. Crystals sing in their kills — take them."},
		{"pos": Vector2(-120.0, -60.0), "text": "Whispering Ruins. The dead keep hours. They keep them poorly."},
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
	# v2: monster rings around the beginner village — wolf ring just past
	# the tree line, bandits mid-forest, bones deep, guardians deepest.
	var regions: Array = [
		{"enemy": "wolf", "center": Vector2(-120.0, 1380.0), "radius": 200.0, "count": 4, "salt": 11},
		{"enemy": "wolf", "center": Vector2(160.0, 1420.0), "radius": 180.0, "count": 3, "salt": 12},
		{"enemy": "wolf", "center": Vector2(-40.0, 1740.0), "radius": 180.0, "count": 3, "salt": 13},
		{"enemy": "bandit", "center": Vector2(-1350.0, 300.0), "radius": 300.0, "count": 4, "salt": 21},
		{"enemy": "bandit", "center": Vector2(520.0, 900.0), "radius": 260.0, "count": 3, "salt": 22},
		{"enemy": "bandit_archer", "center": Vector2(-420.0, 700.0), "radius": 220.0, "count": 3, "salt": 23},
		{"enemy": "skeleton", "center": Vector2(-150.0, -250.0), "radius": 200.0, "count": 4, "salt": 31},
		{"enemy": "skeleton", "center": Vector2(420.0, -800.0), "radius": 260.0, "count": 3, "salt": 32},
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
	# NOTE: the chunk node stays at the world origin and the MESH VERTICES carry
	# absolute world coordinates. That is the construction the shipped v2 build
	# used (its screenshots show solid ground), so it is the proven-good shape.
	# THE CHUNK NODE MUST SIT *ON* ITS OWN GROUND, NOT AT y = 0.
	# A runtime-built ArrayMesh can end up with a degenerate culling box, and
	# Godot then culls the instance by its NODE ORIGIN. With the node at y = 0
	# that origin is ~16 m below the player and outside the view frustum, so
	# the ground right in front of the camera was culled away while distant
	# chunks (whose y = 0 origin IS inside the frustum) still drew — the
	# "flooded world / invisible terrain" bug. Putting the node on the terrain
	# itself keeps its origin inside the frustum at all times.
	var base_y: float = 0.0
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
	var mesh: ArrayMesh = _build_chunk_mesh(origin_x, origin_z, base_y)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	# The ground must not cast shadows. A terrain chunk is one huge, nearly flat
	# surface lit at a grazing angle, so it shadows itself into a solid black
	# sheet (the "ground renders black" look). Nothing sits under the terrain
	# that needs its shadow, so casting is simply off for the ground.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# DO NOT SET custom_aabb HERE.
	# This mesh stores ABSOLUTE WORLD coordinates (the chunk node stays at the
	# origin), so the culling box Godot derives from the vertices is already
	# correct. A hand-written custom_aabb in chunk-local space (0..64) told the
	# renderer the geometry lived at z = 0..64 while it actually sits at
	# z = 1536..1600, so every chunk near the player was frustum-culled away —
	# that was the "flooded world / invisible ground" bug.
	chunk.add_child(mi)
	# collision from the render mesh itself: walk exactly what you see
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	chunk.add_child(body)
	_add_chunk_decor(chunk, cx, cz, origin_x, origin_z, base_y)
	terrain_root.add_child(chunk)
	loaded_chunks[key] = chunk
	return true

func _build_chunk_mesh(origin_x: float, origin_z: float, _base_y: float = 0.0) -> ArrayMesh:
	## Heightfield grid for one chunk. Vertices are stored in ABSOLUTE WORLD
	## coordinates with the chunk node left at the origin — the construction
	## the shipped v2 build used. v3 keeps the same proven shape but raises the
	## resolution and colours each vertex from the biome splat weights.
	var n: int = CHUNK_QUADS + 1
	var step: float = CHUNK_SIZE / float(CHUNK_QUADS)
	var t_build: int = Time.get_ticks_usec()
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
	var uvs: PackedVector2Array = PackedVector2Array()
	var tangents: PackedFloat32Array = PackedFloat32Array()
	var indices: PackedInt32Array = PackedInt32Array()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	uvs.resize(n * n)
	tangents.resize(n * n * 4)
	iz = 0
	while iz < n:
		var ix2: int = 0
		while ix2 < n:
			var vx: float = origin_x + float(ix2) * step
			var vz: float = origin_z + float(iz) * step
			var h: float = float(heights[iz * n + ix2])
			var vindex: int = iz * n + ix2
			verts[vindex] = Vector3(vx, h, vz)
			# World-space UVs. The terrain shader derives its own UVs from the
			# world position, but the surface still has to DECLARE a UV array:
			# in Godot 4.3 GL Compatibility a spatial ShaderMaterial on a mesh
			# with no UV/tangent arrays silently does not draw at all — the
			# terrain rendered completely invisible (the "flooded world") with
			# even a six-line flat magenta shader.
			uvs[vindex] = Vector2(vx, vz)
			var hl: float = float(heights[iz * n + maxi(ix2 - 1, 0)])
			var hr: float = float(heights[iz * n + mini(ix2 + 1, n - 1)])
			var hd: float = float(heights[maxi(iz - 1, 0) * n + ix2])
			var hu: float = float(heights[mini(iz + 1, n - 1) * n + ix2])
			var nrm: Vector3 = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			normals[vindex] = nrm
			# Tangent, computed by hand and orthogonalised against the normal.
			# Same reason as the UVs above — the Compatibility renderer needs the
			# attribute present before it will draw a shader material.
			var tng: Vector3 = Vector3(1.0, 0.0, 0.0)
			tng = (tng - nrm * nrm.dot(tng))
			if tng.length_squared() < 0.0001:
				tng = Vector3(0.0, 0.0, 1.0)
				tng = (tng - nrm * nrm.dot(tng))
			tng = tng.normalized()
			tangents[vindex * 4 + 0] = tng.x
			tangents[vindex * 4 + 1] = tng.y
			tangents[vindex * 4 + 2] = tng.z
			tangents[vindex * 4 + 3] = 1.0
			# Slope and curvature come free from the neighbours we already
			# fetched. Calling WorldGen.slope_deg_at()/curvature_at() here cost
			# nine extra height evaluations PER VERTEX and made chunk builds
			# four times slower than they needed to be.
			var gxs: float = (hr - hl) / (2.0 * step)
			var gzs: float = (hu - hd) / (2.0 * step)
			var slope_d: float = rad_to_deg(atan(sqrt(gxs * gxs + gzs * gzs)))
			# COLOR carries the SPLAT WEIGHTS the terrain shader blends by:
			# R forest floor, G dirt path/pad, B sand, A rock. The shader samples
			# the real PBR sets from those weights in world space.
			colors[vindex] = _splat_at(vx, vz, h, normals[vindex], slope_d)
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
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_INDEX] = indices
	_chunks_built += 1
	_chunk_usec += Time.get_ticks_usec() - t_build
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _terrain_material())
	return mesh

func _terrain_color(x: float, z: float, h: float, nrm: Vector3,
		slope: float, curv: float) -> Color:
	## Vertex colour for the ground. Follows the environment-kits terrain
	## skill's material rules: the surface is chosen by SLOPE and HEIGHT, not
	## just height — rock takes over above 35 degrees, snow settles above 72% of
	## the peak height but slides off anything steeper than 40 degrees — and every
	## boundary is broken up with noise so nothing reads as a smooth gradient.
	var w: Color = _splat_at(x, z, h, nrm)
	var forest_w: float = w.r
	var dirt_w: float = w.g
	var sand_w: float = w.b
	var rock_w: float = w.a
	# The four biome weights are computed independently and can sum to well over
	# 1.0 (forest floor + trodden dirt + rock all at once in the deep forest).
	# Blending without normalising summed the colours together and made the
	# forest floor render far too bright and reddish-brown. Normalise first.
	var total: float = forest_w + dirt_w + sand_w + rock_w
	if total > 1.0:
		forest_w /= total
		dirt_w /= total
		sand_w /= total
		rock_w /= total
	# slope/height rules from the skill, with noise-broken edges
	var jitter: float = WorldGen.value_noise(x * 0.35, z * 0.35, WorldGen.SEED + 611) - 0.5
	var edge: float = WorldGen.value_noise(x * 0.09, z * 0.09, WorldGen.SEED + 623) - 0.5
	var rock_rule: float = clampf((slope - (WorldGen.ROCK_SLOPE_DEG - 2.0) + edge * 6.0) / 4.0, 0.0, 1.0)
	var peak_h: float = WorldGen.PEAK_HEIGHT * WorldGen.PEAK_BOOST + WorldGen.MOUNTAIN_RIDGE_AMP
	var hn: float = clampf(h / maxf(peak_h, 1.0), 0.0, 1.0)
	# bare rock and scree also take over with altitude, whatever the slope —
	# broken up by noise so the tree line and rock line are ragged, not ruled
	var scree: float = clampf((hn - 0.30 + edge * 0.12) / 0.10, 0.0, 1.0)
	rock_rule = maxf(rock_rule, scree)
	rock_w = clampf(rock_w + rock_rule * (1.0 - sand_w), 0.0, 1.0)
	var snow_line: float = clampf((hn - (WorldGen.SNOW_HEIGHT_FRAC - 0.03) + edge * 0.06) / 0.06, 0.0, 1.0)
	var snow_ok: float = clampf((WorldGen.SNOW_MAX_SLOPE_DEG - slope + edge * 8.0) / 6.0, 0.0, 1.0)
	var snow_w: float = clampf(snow_line * snow_ok * (1.0 - rock_w), 0.0, 1.0)
	var grass_w: float = clampf(1.0 - forest_w - dirt_w - sand_w - rock_w - snow_w, 0.0, 1.0)
	# palette — broken up with noise so large areas never read as one flat tone
	var high_t: float = clampf((h - 20.0) / 60.0 + edge * 0.25, 0.0, 1.0)
	# Meadow grass with real tonal variation, driven by two noise bands, so the
	# ground reads as living turf instead of one flat colour.
	var turf: float = WorldGen.value_noise(x * 0.5, z * 0.5, WorldGen.SEED + 631)
	var patch: float = WorldGen.value_noise(x * 0.13, z * 0.13, WorldGen.SEED + 641)
	var grass: Color = Color(0.28, 0.52, 0.18).lerp(Color(0.42, 0.62, 0.24), turf)
	grass = grass.lerp(Color(0.5, 0.6, 0.26), patch * 0.45)
	grass = grass.lerp(Color(0.47, 0.58, 0.26), high_t * 0.5)
	var forest: Color = Color(0.22, 0.33, 0.16).lerp(Color(0.29, 0.38, 0.19), edge * 0.5 + 0.5)
	var dirt: Color = Color(0.58, 0.45, 0.29)
	var sand: Color = Color(0.86, 0.79, 0.6)
	var rock: Color = Color(0.5, 0.49, 0.47).lerp(Color(0.42, 0.4, 0.39), edge * 0.5 + 0.5)
	var snow: Color = Color(0.9, 0.92, 0.97)
	var c: Color = (grass * grass_w + forest * forest_w + dirt * dirt_w
		+ sand * sand_w + rock * rock_w + snow * snow_w)
	# valley darkening / crest catch-light: cheap curvature-based occlusion
	c = c.lightened(clampf(-curv * 0.22, -0.22, 0.22))
	# wet shoreline
	c = c.lerp(c.darkened(0.22), clampf((1.6 - h) * 0.6, 0.0, 1.0))
	return c.lightened(clampf(jitter * 0.13, -0.07, 0.07))

func _splat_at(x: float, z: float, h: float, nrm: Vector3, slope_in: float = -1.0) -> Color:
	## v3 splat weights for the terrain shader:
	## R forest floor, G dirt path/pad, B sand, A rock. Grass takes the rest.
	var forest_w: float = 0.0
	var dirt_w: float = 0.0
	var sand_w: float = 0.0
	var rock_w: float = 0.0
	var jitter: float = (WorldGen.value_noise(x * 0.11, z * 0.11, WorldGen.SEED + 505) - 0.5)
	# beach band + sea bed
	sand_w = clampf((1.9 - h) * 0.8 + jitter * 0.3, 0.0, 1.0)
	# Village clearing. There used to be a 15 m disc of packed earth at 80%
	# strength centred exactly on the player spawn, so the first thing you see
	# in game was a brown desert floor. It is now a small, subtle trodden patch
	# at the well and grass everywhere else — the village is a meadow.
	var d_village: float = Vector2(x, z).distance_to(Data.VILLAGE_SPAWN)
	if d_village < 7.0:
		dirt_w = clampf((7.0 - d_village) / 5.0, 0.0, 1.0) * 0.34
	# roads
	var road_mask: float = float(WorldGen.road_info(x, z)["mask"])
	dirt_w = maxf(dirt_w, clampf(road_mask * 0.85 + jitter * 0.15, 0.0, 1.0))
	# Landmark pads read as trodden dirt — but only a little. Painting the whole
	# pad disc as dirt turned the entire village meadow into a brown plain; the
	# village is supposed to be grass with trodden paths through it.
	dirt_w = maxf(dirt_w, WorldGen.pad_mask_at(x, z) * 0.1)
	# the monster forest: everything past the village grass ring
	if h > 1.5 and h < 30.0:
		var moist: float = WorldGen.moisture_at(x, z)
		if d_village > 150.0:
			forest_w = clampf((moist - 0.02) * 3.2 + 0.55 + jitter * 0.5, 0.0, 1.0)
		else:
			forest_w = clampf((moist - 0.16) * 3.0 + jitter * 0.4, 0.0, 1.0)
		forest_w *= clampf(1.0 - dirt_w * 1.3, 0.0, 1.0)
		forest_w *= clampf((h - 1.4) * 0.8, 0.0, 1.0)
	# rock: highlands, mountains and steep faces. The environment-kits terrain
	# skill switches to rock above ~35 degrees, so do the same here.
	var slp: float = slope_in if slope_in >= 0.0 else WorldGen.slope_deg_coarse_at(x, z)
	rock_w = clampf((h - 26.0) / 12.0 + jitter * 0.3, 0.0, 1.0)
	rock_w = maxf(rock_w, clampf((slp - 33.0) / 6.0 + jitter * 0.3, 0.0, 1.0))
	rock_w = maxf(rock_w, clampf((0.82 - nrm.y) * 4.0, 0.0, 1.0))
	rock_w *= clampf(1.0 - sand_w, 0.0, 1.0)
	return Color(forest_w, dirt_w, sand_w, rock_w)

var _terrain_mat: Material = null

func _terrain_material() -> Material:
	## Terrain surface. v3 actually WIRES UP the PBR splat shader: the ground was
	## rendering as an untextured vertex-colour sheet, which is a large part of
	## why the terrain read as "flat with just bumps" — it had no surface detail
	## whatsoever. The shader samples the grass / forest / dirt / sand / rock
	## PBR sets in world space (it derives its own UVs, so the mesh needs no UV
	## array) and blends them by the per-vertex splat weights written into COLOR.
	if _terrain_mat != null:
		return _terrain_mat
	if not MeshKit.headless():
		var sh: Shader = load("res://scripts/game/shaders/terrain.gdshader")
		if sh != null:
			var sm: ShaderMaterial = ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("grass_a", Materials.tex("grass", "a"))
			sm.set_shader_parameter("forest_a", Materials.tex("forest", "a"))
			sm.set_shader_parameter("dirt_a", Materials.tex("dirt", "a"))
			sm.set_shader_parameter("sand_a", Materials.tex("sand", "a"))
			sm.set_shader_parameter("rock_a", Materials.tex("rock", "a"))
			sm.set_shader_parameter("snow_a", Materials.tex("snow", "a"))
			sm.set_shader_parameter("snow_height", 96.0)
			sm.set_shader_parameter("tile_m", 4.0)
			sm.set_shader_parameter("detail_tile_m", 1.1)
			sm.set_shader_parameter("color_variation", 0.3)
			_terrain_mat = sm
			return _terrain_mat
	# fallback: plain vertex colours (also the headless path)
	_terrain_mat = StandardMaterial3D.new()
	_terrain_mat.vertex_color_use_as_albedo = true
	_terrain_mat.roughness = 1.0
	_terrain_mat.metallic_specular = 0.1
	_terrain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _terrain_mat

func _localize(_transforms: Array, _origin_x: float, _origin_z: float, _base_y: float = 0.0) -> void:
	## Deliberately a no-op. Terrain vertices are stored in ABSOLUTE WORLD
	## coordinates and every chunk node sits at the world origin, so the decor
	## transforms are already in world space. Subtracting the chunk origin here
	## threw every tree, rock and bush ~1.5 km away from where it belongs, which
	## is why the monster forest rendered completely empty.
	pass

func _scatter_rot(x: float, z: float, salt: int) -> Basis:
	var yaw: float = WorldGen.hash2(int(x), int(z), salt) * TAU
	return Basis(Vector3.UP, yaw)

func _add_chunk_decor(chunk: Node3D, cx: int, cz: int, origin_x: float, origin_z: float,
		base_y: float = 0.0) -> void:
	## v3: layered flora — mixed pines & oaks, ferns, flowers, tufts, dual rocks.
	var center_x: float = origin_x + CHUNK_SIZE * 0.5
	var center_z: float = origin_z + CHUNK_SIZE * 0.5
	var biome: String = WorldGen.biome_at(center_x, center_z)
	var pines_a: Array = []
	var pines_b: Array = []
	var oaks_a: Array = []
	var oaks_b: Array = []
	var rocks_a: Array = []
	var rocks_b: Array = []
	var grass_transforms: Array = []
	var bush_transforms: Array = []
	var fern_transforms: Array = []
	var flower_transforms: Array = []
	var d_village: float = Vector2(center_x, center_z).distance_to(Data.VILLAGE_SPAWN)
	if biome == "forest" or (d_village > 170.0 and biome == "grass" and WorldGen.moisture_at(center_x, center_z) > 0.05):
		var tree_count: int = 20 if biome == "forest" else 8
		var pts: Array = WorldGen.scatter_in_chunk(cx, cz, 1, tree_count, CHUNK_SIZE)
		var ti: int = 0
		for pt in pts:
			var h: float = WorldGen.height_at(pt.x, pt.y)
			if h > 1.6 and h < TREE_MAX_HEIGHT and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < TREE_MAX_SLOPE_DEG and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3 and WorldGen.pad_mask_at(pt.x, pt.y) < 0.3:
				var sc: float = 0.8 + 0.7 * WorldGen.hash2(int(pt.x), int(pt.y), 5)
				var t: Transform3D = Transform3D(_scatter_rot(pt.x, pt.y, 15).scaled(Vector3(sc, sc * (0.9 + 0.35 * WorldGen.hash2(int(pt.x), int(pt.y), 16)), sc)), Vector3(pt.x, h - 0.1, pt.y))
				var species: float = WorldGen.hash2(int(pt.x), int(pt.y), 17)
				if species < 0.4:
					pines_a.append(t)
				elif species < 0.62:
					pines_b.append(t)
				elif species < 0.85:
					oaks_a.append(t)
				else:
					oaks_b.append(t)
			ti += 1
		var fpts: Array = WorldGen.scatter_in_chunk(cx, cz, 6, 14, CHUNK_SIZE)
		for pt in fpts:
			var hf: float = WorldGen.height_at(pt.x, pt.y)
			if hf > 1.6 and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < GROUND_COVER_MAX_SLOPE_DEG and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3:
				var fsc: float = 0.8 + 0.6 * WorldGen.hash2(int(pt.x), int(pt.y), 18)
				fern_transforms.append(Transform3D(_scatter_rot(pt.x, pt.y, 19).scaled(Vector3.ONE * fsc), Vector3(pt.x, hf, pt.y)))
		var bpts2: Array = WorldGen.scatter_in_chunk(cx, cz, 3, 3, CHUNK_SIZE)
		for pt in bpts2:
			var h3f: float = WorldGen.height_at(pt.x, pt.y)
			if h3f > 1.6 and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < GROUND_COVER_MAX_SLOPE_DEG and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3 and WorldGen.pad_mask_at(pt.x, pt.y) < 0.3:
				bush_transforms.append(Transform3D(_scatter_rot(pt.x, pt.y, 20), Vector3(pt.x, h3f, pt.y)))
	elif biome == "grass" or biome == "pad" or biome == "road":
		var gcount: int = 46 if biome == "grass" else (14 if biome != "pad" else 10)
		var gpts: Array = WorldGen.scatter_in_chunk(cx, cz, 2, gcount, CHUNK_SIZE)
		for pt in gpts:
			var h2: float = WorldGen.height_at(pt.x, pt.y)
			if h2 > 1.6 and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < GROUND_COVER_MAX_SLOPE_DEG and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.35:
				var gsc: float = 0.8 + 0.7 * WorldGen.hash2(int(pt.x), int(pt.y), 21)
				grass_transforms.append(Transform3D(_scatter_rot(pt.x, pt.y, 22).scaled(Vector3.ONE * gsc), Vector3(pt.x, h2, pt.y)))
		var flpts: Array = WorldGen.scatter_in_chunk(cx, cz, 8, 16, CHUNK_SIZE)
		for pt in flpts:
			var hfl: float = WorldGen.height_at(pt.x, pt.y)
			if hfl > 1.7 and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < GROUND_COVER_MAX_SLOPE_DEG and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.25:
				flower_transforms.append(Transform3D(_scatter_rot(pt.x, pt.y, 23), Vector3(pt.x, hfl, pt.y)))
		var bpts: Array = WorldGen.scatter_in_chunk(cx, cz, 3, 2, CHUNK_SIZE)
		for pt in bpts:
			var h3: float = WorldGen.height_at(pt.x, pt.y)
			if h3 > 1.6 and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < GROUND_COVER_MAX_SLOPE_DEG and WorldGen.road_info(pt.x, pt.y)["mask"] < 0.3 and WorldGen.pad_mask_at(pt.x, pt.y) < 0.3 and biome == "grass":
				bush_transforms.append(Transform3D(_scatter_rot(pt.x, pt.y, 24), Vector3(pt.x, h3, pt.y)))
		# occasional lone oak on the village meadow
		if biome == "grass" and WorldGen.hash2(cx, cz, 25) > 0.6:
			var opts2: Array = WorldGen.scatter_in_chunk(cx, cz, 9, 1, CHUNK_SIZE)
			for pt in opts2:
				var ho: float = WorldGen.height_at(pt.x, pt.y)
				if ho > 1.6 and WorldGen.slope_deg_coarse_at(pt.x, pt.y) < TREE_MAX_SLOPE_DEG and WorldGen.pad_mask_at(pt.x, pt.y) < 0.3:
					oaks_a.append(Transform3D(_scatter_rot(pt.x, pt.y, 26), Vector3(pt.x, ho - 0.1, pt.y)))
	elif biome == "highland" or biome == "mountain":
		var rpts: Array = WorldGen.scatter_in_chunk(cx, cz, 4, 7, CHUNK_SIZE)
		for pt in rpts:
			var h4: float = WorldGen.height_at(pt.x, pt.y)
			if h4 > 2.0:
				var rs: float = 0.7 + 1.3 * WorldGen.hash2(int(pt.x), int(pt.y), 6)
				var tr: Transform3D = Transform3D(_scatter_rot(pt.x, pt.y, 27).scaled(Vector3.ONE * rs), Vector3(pt.x, h4 - rs * 0.25, pt.y))
				if WorldGen.hash2(int(pt.x), int(pt.y), 28) > 0.5:
					rocks_a.append(tr)
				else:
					rocks_b.append(tr)
	elif biome == "beach":
		var tpts: Array = WorldGen.scatter_in_chunk(cx, cz, 5, 2, CHUNK_SIZE)
		for pt in tpts:
			var h5: float = WorldGen.height_at(pt.x, pt.y)
			if h5 > 0.9:
				rocks_b.append(Transform3D(_scatter_rot(pt.x, pt.y, 29).scaled(Vector3.ONE * 0.5), Vector3(pt.x, h5 - 0.1, pt.y)))
	# Decor transforms were authored in world space; the chunk node now carries
	# the world origin, so shift every transform into chunk-local space.
	if pines_a.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.pine_tree_mesh(), pines_a))
	if pines_b.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.pine_tree_mesh_b(), pines_b))
	if oaks_a.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.oak_tree_mesh(), oaks_a))
	if oaks_b.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.oak_tree_mesh_b(), oaks_b))
	if rocks_a.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.rock_mesh(), rocks_a))
	if rocks_b.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.rock_mesh_b(), rocks_b))
	if grass_transforms.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.grass_mesh(), grass_transforms))
	if bush_transforms.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.bush_mesh(), bush_transforms))
	if fern_transforms.size() > 0:
		chunk.add_child(Decor.multimesh_from(Decor.fern_mesh(), fern_transforms))
	if flower_transforms.size() > 0:
		var petal: Color = [Color(0.95, 0.85, 0.4), Color(0.9, 0.5, 0.5), Color(0.7, 0.6, 0.95)][posmod(cx + cz, 3)]
		chunk.add_child(Decor.multimesh_from(Decor.flower_mesh(petal), flower_transforms))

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
			elif Vector2(x, z).distance_to(Data.VILLAGE_SPAWN) < 150.0:
				color = Color(0.4, 0.58, 0.28)
			elif WorldGen.moisture_at(x, z) > 0.16:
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
