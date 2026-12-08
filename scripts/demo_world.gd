class_name DemoWorld
extends RefCounted
## Authored, reproducible environment. All geometry/materials original to this demo.
var root: Node3D
var palette: Dictionary = {}
var rng := RandomNumberGenerator.new()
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
	environment.fog_density = 0.004
	world.environment = environment
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color("ffe0ab")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	root.add_child(sun)
	box(root, Vector3(0, -0.35, -37), Vector3(96, 0.7, 142), Color("75885a"), true)
	box(root, Vector3(0, 0.012, -40), Vector3(5.2, 0.03, 131), Color("baa17b"))
	box(root, Vector3(0, 0.018, 2), Vector3(34, 0.035, 3.8), Color("baa17b"))
	box(root, Vector3(0, 0.02, 0), Vector3(11, 0.035, 14), Color("b29e7c"))
	# Village buildings face the square. Colliders keep their unbuilt interiors out of bounds.
	house(Vector3(-12, 0, 4), -PI / 2, Color("d2b990"), Color("a65e44"))
	house(Vector3(12, 0, 5), PI / 2, Color("c6b998"), Color("7c6456"))
	house(Vector3(-13, 0, -9), -PI / 2, Color("d6c9a4"), Color("7d6953"))
	house(Vector3(13, 0, -9), PI / 2, Color("c4b28a"), Color("9b5e46"))
	house(Vector3(-12, 0, 18), -PI / 2, Color("d2be91"), Color("826a53"))
	house(Vector3(12, 0, 19), PI / 2, Color("c9be9c"), Color("a46648"))
	well(Vector3(-4.3, 0, 0))
	market(Vector3(6.8, 0, 0))
	for x: float in [-5.0, 5.0]:
		box(root, Vector3(x, 0.42, 10), Vector3(2.5, 0.18, 0.65), WOOD, true)
		for offset: float in [-0.85, 0.85]:
			box(root, Vector3(x + offset, 0.2, 10), Vector3(0.12, 0.4, 0.5), WOOD)
		box(root, Vector3(x, 0.9, 10.30), Vector3(2.5, 0.7, 0.12), WOOD)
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
		box(root, Vector3(21 + i * 0.65, 0.04, 3), Vector3(0.38, 0.10, 11), Color("675a40"))
		for j in range(8):
			cylinder(root, Vector3(21 + i * 0.65, 0.35, -1.5 + j * 1.2), 0.10, 0.6, Color("c3b66a"), 0.03)
	for i in range(6):
		cylinder(root, Vector3(-8.5 + (i % 3) * 0.9, 0.4, 8 + (i / 3) * 0.9), 0.37, 0.8, Color("93704c"))
	# Clearing floor patches avoid silhouettes getting lost against identical greens.
	for at: Vector3 in [Vector3(-4, 0.025, -31), Vector3(5, 0.026, -43), Vector3(-5, 0.027, -58), Vector3(4, 0.028, -75)]:
		cylinder(root, at, 5.5, 0.03, Color("80905b"))
	# Planted positions with an open main trail and safe, readable encounter clearings.
	for i in range(145):
		var at := Vector3(rng.randf_range(-42, 42), 0, rng.randf_range(-101, -24))
		if absf(at.x) < 7.5:
			continue
		if _near_encounter(at):
			continue
		tree(at, rng.randf_range(0.85, 1.5), i % 3 == 0)
	for at: Vector3 in [Vector3(-24, 0, 12), Vector3(25, 0, 15), Vector3(-24, 0, -9), Vector3(25, 0, -8), Vector3(-8, 0, 25), Vector3(8, 0, 27)]:
		tree(at, 1.1, false)
	for i in range(65):
		var at := Vector3(rng.randf_range(-38, 38), 0, rng.randf_range(-97, -23))
		if absf(at.x) < 7 or _near_encounter(at):
			continue
		rock(at, rng.randf_range(0.4, 1.1))
	grass()
	# Visible barriers around a finite demo, not invisible walls on open trails.
	for side: float in [-1.0, 1.0]:
		box(root, Vector3(side * 46, 2, -37), Vector3(2, 4, 142), Color("647a53"), true)
	for z: float in [33.0, -107.0]:
		box(root, Vector3(0, 2, z), Vector3(94, 4, 2), Color("647a53"), true)
	box(root, Vector3(0, 1.0, -94), Vector3(9, 2, 2.5), STONE, true)
	label("THE OLD PASS\nBeyond this demo", Vector3(0, 3.2, -94), 32)
	label("LINDEN VALE", Vector3(0, 4.5, 13), 40)


func _near_encounter(at: Vector3) -> bool:
	for center: Vector3 in [Vector3(-4, 0, -31), Vector3(5, 0, -43), Vector3(-5, 0, -58), Vector3(4, 0, -75)]:
		if at.distance_to(center) < 6:
			return true
	return false


func house(at: Vector3, angle: float, plaster: Color, roof_color: Color) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = angle
	root.add_child(node)
	box(node, Vector3(0, 0.2, 0), Vector3(7, 0.4, 6.4), STONE, true)
	box(node, Vector3(0, 1.95, 0), Vector3(6.6, 3.5, 6), plaster, true)
	for x: float in [-3.3, 0.0, 3.3]:
		box(node, Vector3(x, 2, -3.03), Vector3(0.16, 3.5, 0.15), WOOD)
	for y: float in [0.6, 3.5]:
		box(node, Vector3(0, y, -3.05), Vector3(6.7, 0.15, 0.16), WOOD)
	# Roof slopes are real surfaces with overhangs, not flat cubes.
	for side: float in [-1.0, 1.0]:
		var slope: MeshInstance3D = box(node, Vector3(side * 1.95, 4.35, 0), Vector3(4.6, 0.24, 7.1), roof_color)
		slope.rotation.z = -side * 0.47
		for z: float in [-3.35, 3.35]:
			var trim: MeshInstance3D = box(node, Vector3(side * 1.95, 4.4, z), Vector3(4.65, 0.18, 0.16), WOOD)
			trim.rotation.z = -side * 0.47
	box(node, Vector3(0, 5.35, 0), Vector3(0.25, 0.22, 7.2), WOOD)
	box(node, Vector3(0, 1.2, -3.10), Vector3(1.15, 2.2, 0.15), Color("76553b"))
	cylinder(node, Vector3(0, 0.16, -3.65), 0.8, 0.3, STONE)
	for x: float in [-2.0, 2.0]:
		box(node, Vector3(x, 2.1, -3.1), Vector3(1.05, 1.2, 0.12), WOOD)
		box(node, Vector3(x, 2.1, -3.18), Vector3(0.84, 0.99, 0.04), Color("adc5bc"))
		box(node, Vector3(x, 2.1, -3.22), Vector3(0.07, 1, 0.05), WOOD)
		box(node, Vector3(x, 2.1, -3.22), Vector3(1, 0.07, 0.05), WOOD)
		box(node, Vector3(x, 1.4, -3.35), Vector3(1.3, 0.25, 0.5), WOOD)
		for j in range(4):
			cylinder(node, Vector3(x - 0.4 + j * 0.27, 1.65, -3.35), 0.12, 0.25, Color("8eaa67"), 0.18)
	box(node, Vector3(2.0, 4.6, 1.4), Vector3(0.9, 2.0, 0.9), Color("8a8775"))


func well(at: Vector3) -> void:
	for i in range(10):
		var angle: float = TAU * i / 10
		var stone: MeshInstance3D = box(root, at + Vector3(cos(angle) * 1.05, 0.55, sin(angle) * 1.05), Vector3(0.65, 1.1, 0.42), STONE, true)
		stone.rotation.y = -angle + PI * 0.5
	cylinder(root, at + Vector3(0, 0.35, 0), 0.85, 0.05, Color("739eaa"))
	for side: float in [-1.0, 1.0]:
		box(root, at + Vector3(side * 1.2, 1.7, 0), Vector3(0.2, 3.4, 0.2), WOOD)
	box(root, at + Vector3(0, 3.3, 0), Vector3(3.4, 0.25, 2.4), Color("8f674b"))
	box(root, at + Vector3(0, 2.0, 0), Vector3(0.04, 1.8, 0.04), WOOD)
	cylinder(root, at + Vector3(0, 1.2, 0), 0.25, 0.4, Color("8e6d49"))


func market(at: Vector3) -> void:
	box(root, at + Vector3(0, 0.8, 0), Vector3(3.2, 0.25, 1.2), WOOD, true)
	for x: float in [-1.6, 1.6]:
		box(root, at + Vector3(x, 1.4, 0), Vector3(0.12, 2.8, 0.12), WOOD)
	for i in range(8):
		var cloth: MeshInstance3D = box(root, at + Vector3(-1.5 + i * 0.43, 2.6, 0), Vector3(0.44, 0.10, 2.0), Color("b96c4d") if i % 2 == 0 else Color("dfca96"))
		cloth.rotation.x = -0.14
	for i in range(9):
		cylinder(root, at + Vector3(-1.0 + (i % 3) * 0.7, 1.06, -0.4 + (i / 3) * 0.32), 0.17, 0.25, Color("b97d42"), 0.11)


func tree(at: Vector3, size: float, pine: bool) -> void:
	var node := Node3D.new()
	node.position = at
	node.scale = Vector3.ONE * size
	root.add_child(node)
	cylinder(node, Vector3(0, 2.3, 0), 0.34, 4.6, WOOD, 0.20)
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 4.6
	collider.shape = shape
	collider.position.y = 2.3
	body.add_child(collider)
	node.add_child(body)
	if pine:
		for i in range(3):
			cylinder(node, Vector3(0, 3.5 + i * 1.4, 0), 2.1 - i * 0.38, 3.0, Color("3e6650").lightened(i * 0.04), 0.05)
	else:
		for i in range(3):
			var sphere := SphereMesh.new()
			sphere.radius = 2.2 - i * 0.3
			sphere.height = 3.8 - i * 0.3
			sphere.radial_segments = 7
			sphere.rings = 3
			mesh_at(node, sphere, Vector3((i - 1) * 1.1, 5.2 + (1 if i == 1 else 0), 0), Color("557e4d").lightened(i * 0.035))


func rock(at: Vector3, size: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 1.4
	sphere.radial_segments = 5
	sphere.rings = 2
	mesh_at(root, sphere, at + Vector3(0, size * 0.3, 0), STONE)


func grass() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var shape := PrismMesh.new()
	shape.size = Vector3(0.24, 0.40, 0.15)
	multi.mesh = shape
	multi.instance_count = 650
	for i in range(650):
		var at := Vector3(rng.randf_range(-42, 42), 0.16, rng.randf_range(-100, 29))
		if absf(at.x) < 6 or (at.z > -20 and absf(at.x) < 27):
			at.y = -3
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat(Color("97a66b"))
	root.add_child(node)
