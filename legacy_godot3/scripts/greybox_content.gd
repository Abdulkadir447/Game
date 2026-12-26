class_name GreyboxContent
extends Node

## Places logic-bearing placeholders in the 256 m demo slice.
## All boxes, no textures, no audio.
## Rule: no 30-second stretch of empty ground.

const LANDMARK_COLOR: Color = Color(0.9, 0.8, 0.6, 1.0)
const GLADE_COLOR: Color = Color(0.6, 0.8, 0.6, 1.0)
const STRUCTURE_COLOR: Color = Color(0.8, 0.7, 0.9, 1.0)

var root: Node3D = null
var placed_items: Array = []  # Track all placed items for the 60s walk check

func _ready() -> void:
	root = get_parent()

## Place all greybox content for the demo slice.
func place_all(seed: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed

	# 3 landmarks
	_place_landmark(Vector3(-60, 0, -60), "OLD WELL", rng)
	_place_landmark(Vector3(60, 0, 60), "STONE CIRCLE", rng)
	_place_landmark(Vector3(0, 0, -100), "WATCHTOWER RUIN", rng)

	# 2 encounter glades
	_place_glade(Vector3(-30, 0, 30), "HERB GLADE", rng)
	_place_glade(Vector3(30, 0, -30), "WOODCUTTERS' CAMP", rng)

	# Trail network (connects landmarks)
	_place_trail(Vector3(-60, 0, -60), Vector3(0, 0, -100), rng)
	_place_trail(Vector3(0, 0, -100), Vector3(60, 0, 60), rng)
	_place_trail(Vector3(60, 0, 60), Vector3(-60, 0, -60), rng)

	# 2 era-visible structures
	_place_structure(Vector3(20, 0, -40), "WATCHTOWER", rng)
	_place_structure(Vector3(-40, 0, 20), "SHRINE", rng)

	print("GREYBOX: %d items placed" % placed_items.size())

func _place_landmark(at: Vector3, name: String, rng: RandomNumberGenerator) -> void:
	var box: MeshInstance3D = _box(at, Vector3(6, 4, 6), LANDMARK_COLOR)
	box.name = name
	var label: Label3D = _label(at + Vector3(0, 3, 0), name, 24)
	placed_items.append({"type": "landmark", "name": name, "position": at})

func _place_glade(at: Vector3, name: String, rng: RandomNumberGenerator) -> void:
	var circle: MeshInstance3D = _cylinder(at, 8.0, 0.1, GLADE_COLOR)
	circle.name = name
	var label: Label3D = _label(at + Vector3(0, 1, 0), name, 20)
	placed_items.append({"type": "glade", "name": name, "position": at})

func _place_structure(at: Vector3, name: String, rng: RandomNumberGenerator) -> void:
	var tower: MeshInstance3D = _box(at, Vector3(3, 8, 3), STRUCTURE_COLOR)
	tower.name = name
	var label: Label3D = _label(at + Vector3(0, 5, 0), name, 20)
	placed_items.append({"type": "structure", "name": name, "position": at})

func _place_trail(from: Vector3, to: Vector3, rng: RandomNumberGenerator) -> void:
	var dir: Vector3 = (to - from).normalized()
	var dist: float = from.distance_to(to)
	var steps: int = int(dist / 4.0)
	for i in range(steps):
		var p: Vector3 = from + dir * float(i) * 4.0
		var stone: MeshInstance3D = _box(p, Vector3(0.5, 0.1, 0.5), Color(0.6, 0.6, 0.6, 1.0))
		stone.name = "TrailStone"

func _box(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	instance.set_surface_override_material(0, material)
	root.add_child(instance)
	return instance

func _cylinder(at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.height = height
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.radial_segments = 12
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	instance.set_surface_override_material(0, material)
	root.add_child(instance)
	return instance

func _label(at: Vector3, text: String, size: int = 20) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.position = at
	label.font_size = size
	label.modulate = Color(0.95, 0.9, 0.8, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(label)
	return label

## Check that no stretch of ground > walk_time_seconds is empty.
## Walks at 3 m/s and checks distance to nearest placed item.
func check_no_empty_stretch(walk_time_seconds: float = 30.0) -> Dictionary:
	var walk_distance: float = 3.0 * walk_time_seconds  # 3 m/s walking speed
	var sample_count: int = 100
	var max_gap: float = 0.0
	var gap_start: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(sample_count - 1)
		var pos: Vector3 = Vector3(
			-100 + t * 200,
			0,
			-100 + t * 200,
		)
		var min_dist: float = 1e9
		for item in placed_items:
			var d: float = pos.distance_to(item["position"])
			if d < min_dist:
				min_dist = d
		if min_dist > 15.0:  # Considered "empty" if >15m from any content
			if max_gap == 0.0:
				gap_start = t * walk_distance
			max_gap += walk_distance / float(sample_count)
		else:
			max_gap = 0.0

	return {
		"walk_distance_m": walk_distance,
		"max_empty_gap_m": max_gap,
		"passes": max_gap < walk_distance * 0.5,  # No more than 50% empty
		"items_placed": placed_items.size(),
	}
