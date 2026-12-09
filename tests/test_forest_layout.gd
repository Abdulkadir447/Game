extends SceneTree
## Data-only forest tests: safe headless; no 3D resources instantiated here.
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + message)


func _run() -> void:
	var layout := ForestLayout.new()
	layout.generate()
	check(layout.routes.size() == 7, "seven authored connected trails/lanes")
	check(layout.tree_positions.size() >= 1000, "dense forest, not a few scattered trees")
	check(layout.tree_positions.size() <= int(layout.data["tree_budget"]), "bounded tree budget")
	check(layout.in_village(Vector2(0, 5)), "village meadow is reserved")
	check(not layout.plantable(Vector2(0, 5)), "no trunks through the village square")
	for id: String in FirstHunt.ENCOUNTERS:
		var at: Vector3 = FirstHunt.ENCOUNTERS[id]["at"]
		check(layout.in_clearing(Vector2(at.x, at.z)), "existing encounter stays in a clearing " + id)
		check(not layout.plantable(Vector2(at.x, at.z)), "enemy home is tree-free " + id)
	for route: Dictionary in layout.routes:
		var points: Array[Vector2] = route["points"]
		check(points.size() > 12, "trail smoothing sampled " + str(route["name"]))
		check(layout.path_clearance(points[points.size() / 2]) < 0, "trail center is reserved " + str(route["name"]))
	var bounds: Array = layout.data["bounds"]
	var all_in_bounds: bool = true
	var tree_free_routes: bool = true
	for i in range(layout.tree_positions.size()):
		var point: Vector3 = layout.tree_positions[i]
		all_in_bounds = all_in_bounds and point.x > float(bounds[0]) and point.x < float(bounds[1]) and point.z > float(bounds[2]) and point.z < float(bounds[3])
		if i % 37 == 0:
			tree_free_routes = tree_free_routes and layout.plantable(Vector2(point.x, point.z))
	check(all_in_bounds, "all trunks stay in the playable boundary")
	check(tree_free_routes, "sampled trunks obey smoothed route and clearing margins")
	check(layout.tree_positions.size() == layout.tree_kinds.size() and layout.tree_positions.size() == layout.tree_yaws.size(), "instance arrays match")
	var first: Array[Vector3] = layout.tree_positions.duplicate()
	layout.generate()
	check(first == layout.tree_positions, "fixed seed regenerates the same forest without accumulating trees")
	print("Forest layout: %d passed, %d failed; %d trees" % [passed, failed, layout.tree_positions.size()])
	quit(1 if failed else 0)
