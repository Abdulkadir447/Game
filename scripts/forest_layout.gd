class_name ForestLayout
extends RefCounted
## Shared authored topology. Reserve smoothed trails and clearings BEFORE placing trees.
const SOURCE: String = "res://assets/world/forest_layout.json"
var data: Dictionary
var routes: Array[Dictionary] = []
var tree_positions: Array[Vector3] = []
var tree_kinds: Array[int] = []
var tree_scales: Array[float] = []
var tree_yaws: Array[float] = []


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(SOURCE)) as Dictionary
	assert(data.get("schema", 0) == 1)
	for route: Dictionary in data["routes"]:
		var points: Array[Vector2] = []
		for point: Array in route["points"]:
			points.append(Vector2(float(point[0]), float(point[1])))
		routes.append({"name": route["name"], "width": float(route["width"]), "points": smooth(points)})


static func smooth(points: Array[Vector2]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for i in range(points.size() - 1):
		var before: Vector2 = points[maxi(0, i - 1)]
		var after: Vector2 = points[mini(points.size() - 1, i + 2)]
		for sample_index in range(12):
			result.append(points[i].cubic_interpolate(points[i + 1], before, after, sample_index / 12.0))
	result.append(points.back())
	return result


func in_village(point: Vector2, padding: float = 0.0) -> bool:
	var village: Dictionary = data["village"]
	var center := Vector2(float(village["center"][0]), float(village["center"][1]))
	var radii := Vector2(float(village["radii"][0]) + padding, float(village["radii"][1]) + padding)
	return ((point - center) / radii).length_squared() < 1.0


func in_clearing(point: Vector2, padding: float = 0.0) -> bool:
	for clearing: Dictionary in data["clearings"]:
		var center := Vector2(float(clearing["center"][0]), float(clearing["center"][1]))
		if point.distance_to(center) < float(clearing["radius"]) + padding:
			return true
	return false


func path_clearance(point: Vector2) -> float:
	var nearest: float = INF
	for route: Dictionary in routes:
		var points: Array[Vector2] = route["points"]
		for i in range(points.size() - 1):
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, points[i], points[i + 1])
			nearest = minf(nearest, point.distance_to(closest) - float(route["width"]) * 0.5)
	return nearest


func plantable(point: Vector2) -> bool:
	return not in_village(point, 1.0) and not in_clearing(point, 0.8) and path_clearance(point) > float(data["tree_path_margin"])


func generate() -> void:
	tree_positions.clear()
	tree_kinds.clear()
	tree_scales.clear()
	tree_yaws.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data["seed"])
	var step: float = float(data["tree_spacing"])
	var bounds: Array = data["bounds"]
	var z: float = float(bounds[2]) + 3.0
	while z < float(bounds[3]) - 3.0:
		var x: float = float(bounds[0]) + 3.0
		while x < float(bounds[1]) - 3.0:
			var point := Vector2(x + rng.randf_range(-0.85, 0.85), z + rng.randf_range(-0.85, 0.85))
			# Slight vacancies break the grid. Density is controlled by spacing, not an unbounded scatter.
			if rng.randf() > 0.07 and plantable(point) and tree_positions.size() < int(data["tree_budget"]):
				tree_positions.append(Vector3(point.x, 0, point.y))
				tree_kinds.append(1 if rng.randf() < 0.22 else 0)
				tree_scales.append(rng.randf_range(0.86, 1.25))
				tree_yaws.append(rng.randf_range(0, TAU))
			x += step
		z += step
