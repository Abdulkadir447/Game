class_name DemoWorld
extends RefCounted
## Reference-inspired layout with supplied architecture, props and instanced woodland.
var root: Node3D
var palette: Dictionary = {}
var rng := RandomNumberGenerator.new()
var layout := ForestLayout.new()
var forest := DenseForest.new()
var house_count: int = 0
var archive_prop_count: int = 0
const WOOD: Color = Color("68503c")
const STONE: Color = Color("8b9380")


func mat(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not palette.has(key):
		var value := StandardMaterial3D.new()
		value.albedo_color = color
		value.roughness = 0.92
		palette[key] = value
	return palette[key]


func mesh_at(parent: Node3D, shape: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = mat(color)
	instance.position = at
	parent.add_child(instance)
	return instance


func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var instance := mesh_at(parent, shape, at, color)
	if solid:
		var body := StaticBody3D.new()
		instance.add_child(body)
		var collider := CollisionShape3D.new()
		var collision := BoxShape3D.new()
		collision.size = size
		collider.shape = collision
		body.add_child(collider)
	return instance


func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, top: float = -1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top < 0 else top
	shape.height = height
	shape.radial_segments = 7
	return mesh_at(parent, shape, at, color)


func label(text: String, at: Vector3, size: int = 36) -> void:
	var node := Label3D.new()
	node.text = text
	node.position = at
	node.font_size = size
	node.pixel_size = 0.012
	node.modulate = Color("f7df9f")
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.outline_size = 8
	root.add_child(node)


func build(parent: Node3D) -> void:
	root = parent
	rng.seed = 731914
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("668ca5")
	sky_material.sky_horizon_color = Color("d5d8b9")
	sky_material.ground_horizon_color = Color("d5d8b9")
	sky_material.ground_bottom_color = Color("637c55")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c7dcc0")
	environment.ambient_light_energy = 0.40
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled = true
	environment.fog_light_color = Color("b6c5a0")
	environment.fog_density = 0.0035
	world.environment = environment
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color("ffe0ab")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	root.add_child(sun)
	box(root, Vector3(0, -0.35, -18), Vector3(164, 0.7, 200), Color("718451"), true)
	_build_trails()
	# A small irregularly edged square, not a north-south highway.
	cylinder(root, Vector3(0, 0.014, 2), 7.0, 0.025, Color("b29e7c"))
	# Village buildings face the square. Colliders keep their unbuilt interiors out of bounds.
	house(Vector3(-12, 0, 4), -PI / 2, Color("d2b990"), Color("a65e44"))
	house(Vector3(12, 0, 5), PI / 2, Color("c6b998"), Color("7c6456"))
	house(Vector3(-13, 0, -9), -PI / 2, Color("d6c9a4"), Color("7d6953"))
	house(Vector3(13, 0, -9), PI / 2, Color("c4b28a"), Color("9b5e46"))
	house(Vector3(-12, 0, 18), -PI / 2, Color("d2be91"), Color("826a53"))
	house(Vector3(12, 0, 19), PI / 2, Color("c9be9c"), Color("a46648"))
	# Cottage clusters frame the clearing rather than a uniform street grid.
	house(Vector3(-23, 0, 13), -PI / 3, Color("cab68f"), Color("8a604a"))
	house(Vector3(23, 0, 16), PI / 2, Color("d1bd96"), Color("926650"))
	house(Vector3(-15, 0, 28), 0.15, Color("c8bb97"), Color("80634a"))
	house(Vector3(14, 0, 29), -0.2, Color("d0c19b"), Color("9a694b"))
	# Temporary supplied cottage mesh used as the academy's exterior, not a new
	# realistic campus/interior asset. Reserve its clearing before forest planting.
	var academy: Node3D = archive_prop(SuppliedArt.COTTAGE_B, Vector3(0, 0, 38), 0.0, Vector3(6.6, 3.5, 6.0))
	academy.name = "AcademyExterior"
	academy.scale = Vector3.ONE * 1.45
	label("LINDEN ACADEMY  /  [E]", Vector3(0, 3.0, 31.0), 30)
	box(root, Vector3(0, 0.025, 28), Vector3(3.5, 0.035, 15), Color("b7a07a"))
	well(Vector3(-4.3, 0, 0))
	market(Vector3(6.8, 0, 0))
	for x: float in [-5.0, 5.0]:
		archive_prop(SuppliedArt.BENCH, Vector3(x, 0, 10), 0.0, Vector3(2.5, 0.85, 0.8))
	archive_prop(SuppliedArt.CART, Vector3(23.5, 0, 25), -0.4, Vector3(1.6, 1.0, 2.5))
	for at: Vector3 in [Vector3(9, 0, -1.5), Vector3(-18, 0, 11), Vector3(28, 0, -64)]:
		archive_prop(SuppliedArt.BARREL, at, 0.0, Vector3(0.75, 0.85, 0.75))
	for at: Vector3 in [Vector3(7.5, 0, -1.5), Vector3(9.3, 0, -2.5), Vector3(39, 0, -64)]:
		archive_prop(SuppliedArt.CRATE, at, 0.0, Vector3(0.8, 0.75, 0.8))
	# Low fences and the north gate frame the transition to the forest.
	for side: float in [-1.0, 1.0]:
		for i in range(8):
			var x: float = side * (4.5 + i * 2.2)
			box(root, Vector3(x, 0.65, -18), Vector3(0.13, 1.3, 0.13), WOOD, true)
			box(root, Vector3(x + side, 0.55, -18), Vector3(2.1, 0.12, 0.1), WOOD)
			box(root, Vector3(x + side, 1.0, -18), Vector3(2.1, 0.12, 0.1), WOOD)
		box(root, Vector3(side * 3.9, 2, -18), Vector3(0.45, 4, 0.45), WOOD, true)
	box(root, Vector3(0, 4.1, -18), Vector3(8.5, 0.4, 0.5), WOOD)
	label("BRAMBLEWOOD  /  BEGINNER HUNT", Vector3(0, 4.8, -18), 28)
	# Contract board and training dummy near the gate.
	box(root, Vector3(4.8, 1.5, -12.8), Vector3(2.3, 1.5, 0.2), WOOD, true)
	for x: float in [4.0, 5.6]:
		box(root, Vector3(x, 0.75, -12.8), Vector3(0.12, 1.5, 0.13), WOOD)
	for x: float in [4.3, 5.1]:
		box(root, Vector3(x, 1.5, -12.95), Vector3(0.55, 0.9, 0.02), Color("eedeb0"))
	label("HUNT BOARD  [E]", Vector3(4.8, 2.75, -12.8), 25)
	cylinder(root, Vector3(-4.7, 0.9, -12.8), 0.15, 1.8, WOOD)
	box(root, Vector3(-4.7, 1.2, -12.8), Vector3(0.9, 0.8, 0.45), Color("bca46f"))
	cylinder(root, Vector3(-4.7, 1.9, -12.8), 0.27, 0.5, Color("bca46f"))
	label("PRACTICE DUMMY", Vector3(-4.7, 2.7, -12.8), 23)
	# Fields and stacked produce indicate a lived-in village, not an empty arena.
	for i in range(6):
		box(root, Vector3(31 + i * 0.65, 0.04, 12), Vector3(0.38, 0.10, 11), Color("675a40"))
		for j in range(8):
			cylinder(root, Vector3(31 + i * 0.65, 0.35, 7.5 + j * 1.2), 0.10, 0.6, Color("c3b66a"), 0.03)
	for i in range(6):
		cylinder(root, Vector3(-8.5 + (i % 3) * 0.9, 0.4, 8 + (i / 3) * 0.9), 0.37, 0.8, Color("93704c"))
	# The reference's smaller eastern clearing becomes a quiet woodcutters' camp.
	for clearing: Dictionary in layout.data["clearings"]:
		var center: Array = clearing["center"]
		cylinder(root, Vector3(float(center[0]), 0.015, float(center[1])), float(clearing["radius"]), 0.018, Color("81925d"))
	var hut: Node3D = house(Vector3(28.5, 0, -68), -PI / 2, Color("afac88"), Color("71634e"))
	hut.scale = Vector3.ONE * 0.55
	hut = house(Vector3(40, 0, -69), PI / 2, Color("b8ac87"), Color("85674a"))
	hut.scale = Vector3.ONE * 0.55
	for i in range(5):
		var log_mesh: MeshInstance3D = cylinder(root, Vector3(37, 0.3 + (i / 3) * 0.45, -64 + (i % 3) * 0.55), 0.22, 2.5, WOOD)
		log_mesh.rotation.z = PI * 0.5
	_signpost(Vector3(-12, 0, -28), "HERB GLADE", -0.6)
	_signpost(Vector3(16, 0, -39), "WOODCUTTERS' CAMP", 0.4)
	_signpost(Vector3(35, 0, -69), "LINDEN VALE / SOUTH", 0.0)
	layout.generate()
	forest.build(root, layout)
	for i in range(100):
		var at := Vector3(rng.randf_range(-65, 65), 0, rng.randf_range(-108, 35))
		if not layout.plantable(Vector2(at.x, at.z)):
			continue
		rock(at, rng.randf_range(0.3, 0.8))
	grass()
	# Background ridges frame the map; the playable floor remains level and accessible.
	for side: float in [-1.0, 1.0]:
		for z: float in [-105.0, -65.0, -20.0, 25.0, 65.0]:
			var hill := SphereMesh.new()
			hill.radius = 23
			hill.height = 19
			hill.radial_segments = 12
			hill.rings = 5
			mesh_at(root, hill, Vector3(side * 100, -1.5, z), Color("536c4c"))
		box(root, Vector3(side * 81, 2, -18), Vector3(2, 4, 198), Color("586f4c"), true)
	for z: float in [81.0, -117.0]:
		box(root, Vector3(0, 2, z), Vector3(164, 4, 2), Color("586f4c"), true)
	box(root, Vector3(0, 1.0, -94), Vector3(9, 2, 2.5), STONE, true)
	label("THE OLD PASS\nBeyond this demo", Vector3(0, 3.2, -94), 32)
	label("LINDEN VALE", Vector3(0, 4.5, 13), 40)


func _build_trails() -> void:
	for route: Dictionary in layout.routes:
		var points: Array[Vector2] = route["points"]
		var width: float = float(route["width"])
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		for i in range(points.size()):
			var tangent: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(0, i - 1)]).normalized()
			var edge := Vector2(-tangent.y, tangent.x) * width * 0.5
			for side: float in [-1.0, 1.0]:
				var point: Vector2 = points[i] + edge * side
				vertices.append(Vector3(point.x, 0.045, point.y))
				normals.append(Vector3.UP)
			if i < points.size() - 1:
				var k: int = i * 2
				indices.append_array(PackedInt32Array([k, k + 2, k + 1, k + 1, k + 2, k + 3]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var trail: MeshInstance3D = mesh_at(root, mesh, Vector3.ZERO, Color("b7a07a"))
		trail.name = str(route["name"])
		# Ribbons are surface decals; two-sided avoids dependence on winding at tight joins.
		var road_material: StandardMaterial3D = material_for_trail()
		trail.material_override = road_material


func material_for_trail() -> StandardMaterial3D:
	var result: StandardMaterial3D = mat(Color("b7a07a"))
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result


func _signpost(at: Vector3, text: String, angle: float) -> void:
	box(root, at + Vector3(0, 0.75, 0), Vector3(0.12, 1.5, 0.12), WOOD)
	var sign_mesh: MeshInstance3D = box(root, at + Vector3(0, 1.4, 0), Vector3(2.1, 0.4, 0.12), WOOD)
	sign_mesh.rotation.y = angle
	label(text, at + Vector3(0, 1.85, 0), 20)


func archive_prop(packed: PackedScene, at: Vector3, angle: float, collision_size: Vector3) -> Node3D:
	var model: Node3D = packed.instantiate() as Node3D
	model.position = at
	model.rotation.y = angle
	root.add_child(model)
	archive_prop_count += 1
	_add_prop_collider(model, collision_size)
	return model


func _add_prop_collider(parent: Node3D, size: Vector3) -> void:
	# Authored simple collision remains independent of ornamental roof/window geometry.
	var body := StaticBody3D.new()
	body.name = "SolidFootprint"
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position.y = size.y * 0.5
	body.add_child(collider)


func house(at: Vector3, angle: float, _plaster: Color, _roof_color: Color) -> Node3D:
	house_count += 1
	var packed: PackedScene = SuppliedArt.COTTAGE_A if house_count % 2 == 1 else SuppliedArt.COTTAGE_B
	var node: Node3D = archive_prop(packed, at, angle, Vector3(6.6, 3.5, 6.0))
	node.name = "SuppliedCottage%d" % house_count
	return node


func well(at: Vector3) -> void:
	archive_prop(SuppliedArt.WELL, at, 0.0, Vector3(2.2, 0.9, 2.2))


func market(at: Vector3) -> void:
	archive_prop(SuppliedArt.MARKET, at, 0.0, Vector3(3.2, 0.9, 1.2))


func rock(at: Vector3, size: float) -> void:
	var node: Node3D = SuppliedArt.fit(SuppliedArt.ROCK if size > 0.7 else SuppliedArt.PEBBLE, size * 1.4)
	node.position = at
	root.add_child(node)


func grass() -> void:
	# Selected authored vegetation, not the whole source pack. Keep the path/clearings open.
	for i in range(240):
		var at := Vector3(rng.randf_range(-65, 65), 0, rng.randf_range(-110, 37))
		if not layout.plantable(Vector2(at.x, at.z)):
			continue
		var choices: Array[PackedScene] = [SuppliedArt.GRASS, SuppliedArt.FERN, SuppliedArt.BUSH, SuppliedArt.MUSHROOM]
		var node: Node3D = SuppliedArt.fit(choices[i % choices.size()], 0.25 if i % 4 == 3 else rng.randf_range(0.4, 0.8))
		node.position = at
		node.rotation.y = rng.randf_range(0, TAU)
		root.add_child(node)
