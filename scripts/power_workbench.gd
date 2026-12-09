class_name PowerWorkbench
extends Node3D
signal evidence_recorded(event: Dictionary)
## Actual in-world prepared apparatus. No discoveries, combat damage or stat grants.
var runtime := PowerRuntime.new()
var chalk: int = 2
var fuel: int = 2
var temperature: float = 35.0
var visited_marks: Array[Vector3] = []
var apparatus: StaticBody3D
var effects: Node3D
var sample_a: MeshInstance3D
var sample_b: MeshInstance3D
var held: bool = false
var selected: int = 0
var last_effect: Dictionary = {}
var _scene: String = "first-hunt"
var _lifetimes: Array = []


func _ready() -> void:
	apparatus = StaticBody3D.new()
	apparatus.position = Vector3(-10, 0.8, 12)
	add_child(apparatus)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.6, 1.0)
	shape.shape = box
	apparatus.add_child(shape)
	_cube(apparatus, Vector3.ZERO, box.size, Color("675b45"))
	sample_a = _cube(apparatus, Vector3(-0.4, 0.92, 0), Vector3(0.3, 0.14, 0.3), Color("7d9f89"))
	sample_b = _cube(apparatus, Vector3(0.4, 0.92, 0), Vector3(0.3, 0.14, 0.3), Color("9a7b60"))
	# Different visible strips, not hidden-property identification.
	_cube(sample_a, Vector3(0, 0.08, 0), Vector3(0.25, 0.015, 0.05), Color("394b45"))
	_cube(sample_b, Vector3(0, 0.08, 0), Vector3(0.05, 0.015, 0.25), Color("d7c29a"))
	_cube(sample_a, Vector3(0, 0, 0.155), Vector3(0.24, 0.08, 0.012), Color("394b45"))
	_cube(sample_b, Vector3(0, 0, 0.155), Vector3(0.04, 0.1, 0.012), Color("d7c29a"))
	effects = Node3D.new()
	add_child(effects)
	var label := Label3D.new()
	label.text = "POWER BENCH / PREPARED APPARATUS\n[R] awarded power · [G] cycle · [V] hold samples\nCosts/limits: Esc > Extra luck"
	label.font_size = 22
	label.pixel_size = 0.002
	label.position = apparatus.position + Vector3(0, 1.65, 0)
	add_child(label)


static func _cube(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


func sync_grants(luck: V1Luck, body_number: int, paid: Array = []) -> void:
	if runtime.body != body_number:
		runtime = PowerRuntime.new()
		runtime.body = body_number
		chalk = 2
		fuel = 2
		temperature = 35
		held = false
		visited_marks.clear()
		_lifetimes.clear()
		last_effect.clear()
		for node: Node in effects.get_children():
			node.queue_free()
	for holding: Dictionary in luck.snapshot()["holdings"]:
		runtime.grant(holding["power_id"], int(holding["tier"]))

	for line: Dictionary in paid:
		if line.get("kind") == "power":
			runtime.grant(line["id"], 1)


func selected_id() -> String:
	var ids: Array = runtime.owned.keys()
	ids.sort()
	return "" if ids.is_empty() else str(ids[selected % ids.size()])


func select_next() -> String:
	selected += 1
	return selected_id()


func prepare(at: Vector3) -> String:
	if at.distance_to(apparatus.global_position) <= 2.5:
		held = not held
		evidence_recorded.emit({"action": "prepare_samples", "held": held})
		return "Prepared samples held." if held else "Samples replaced on the bench."
	if visited_marks.size() == 4:
		visited_marks.pop_front()
	visited_marks.append(at)
	evidence_recorded.emit({"action": "visited_mark", "at": [at.x, at.y, at.z]})
	return "Visited mark %d/4 recorded here; no unknown path is revealed." % visited_marks.size()


func context_for(camera: Camera3D, player: Node3D, alive: bool, paused: bool) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * 2.5)
	if player is CollisionObject3D:
		query.exclude = [player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.get("position", camera.global_position - camera.global_basis.z * 2.5)
	var bench: bool = hit.get("collider") == apparatus
	var living: bool = hit.get("collider") is DemoActor
	var lit: bool = bench or held # daylight-only prepared demonstration apparatus
	return {"alive": alive, "paused": paused, "living": living, "distance": camera.global_position.distance_to(point), "surface": not hit.is_empty() and not living, "prepared_sample": held, "lit": lit, "thin_surface": bench, "chalk": chalk, "prepared_wick": bench, "dry": bench, "fuel": fuel, "ordinary_object": bench, "temperature": temperature, "samples": 2 if held else 0, "visited_marks": visited_marks.size(), "target": [point.x, point.y, point.z]}


func activate(camera: Camera3D, player: Node3D, alive: bool, paused: bool) -> Dictionary:
	var id: String = selected_id()
	var c: Dictionary = context_for(camera, player, alive, paused)
	var result: Dictionary = runtime.activate(id, _scene, c)
	if result.get("ok") != true:
		return result
	apply_effect(id, c, float(result["duration"]))
	return result


func apply_effect(id: String, context: Dictionary, duration: float) -> void:
	# Called only after native activation admission. Effects never award Faith/research.
	var xyz: Array = context["target"]
	var point := Vector3(float(xyz[0]), float(xyz[1]), float(xyz[2]))
	var group := Node3D.new()
	effects.add_child(group)
	last_effect = {"id": id, "temperature_before": temperature, "chalk_before": chalk, "fuel_before": fuel}
	match id:
		"trail_dot":
			_cube(group, point, Vector3.ONE * 0.08, Color("e7d47b"))
		"chalk_edge":
			chalk -= 1
			_cube(group, point, Vector3(0.75, 0.025, 0.025), Color("f6ebd5"))
		"wick_spark":
			fuel -= 1
			var light := OmniLight3D.new()
			light.position = apparatus.global_position + Vector3(0, 1.15, 0.2)
			light.light_color = Color("ffb767")
			light.omni_range = 4
			group.add_child(light)
			_cube(group, light.position, Vector3(0.06, 0.18, 0.06), Color("ffc777"))
		"cool_palm":
			temperature = maxf(20, temperature - 5)
			var label := Label3D.new()
			label.text = "Ordinary sample: %.0f °C → %.0f °C (not frozen)" % [last_effect["temperature_before"], temperature]
			label.position = apparatus.global_position + Vector3(0, 1.5, 0)
			group.add_child(label)
		"hollow_tap":
			var label := Label3D.new()
			label.text = "A hollow resonance. Contents remain unknown."
			label.position = point + Vector3(0, 0.3, 0)
			group.add_child(label)
		"sample_glint", "compare_lens":
			# Enlarge exactly the existing visible meshes/patterns, not a model answer.
			var first: Node3D = sample_a.duplicate()
			group.add_child(first)
			first.global_position = apparatus.global_position + Vector3(-0.5, 1.2, 0)
			first.scale = Vector3.ONE * 2.5
			if id == "compare_lens":
				var second: Node3D = sample_b.duplicate()
				group.add_child(second)
				second.global_position = apparatus.global_position + Vector3(0.5, 1.2, 0)
				second.scale = Vector3.ONE * 2.5
		"route_link":
			for at: Vector3 in visited_marks:
				_cube(group, at + Vector3.UP * 0.12, Vector3.ONE * 0.15, Color("92d0b3"))
	_lifetimes.append({"node": group, "remaining": duration})


func snapshot() -> Dictionary:
	var marks: Array = []
	for at: Vector3 in visited_marks:
		marks.append([at.x, at.y, at.z])
	return {"schema": 1, "runtime": runtime.snapshot(), "chalk": chalk, "fuel": fuel, "temperature": temperature, "held": held, "marks": marks}


func restore(value: Variant, luck: V1Luck, body_number: int, paid: Array = [], legacy_owner_scope: bool = false) -> bool:
	if not value is Dictionary or value.get("schema") != 1 or not value.get("held") is bool or not value.get("marks") is Array or value["marks"].size() > 4:
		return false
	var grants: Dictionary = {}
	for holding: Dictionary in luck.snapshot()["holdings"]:
		grants[holding["power_id"]] = holding["tier"]
	for line: Dictionary in paid:
		if line.get("kind") == "power":
			grants[line["id"]] = 1
	var saved_runtime: Variant = value.get("runtime")
	if legacy_owner_scope and saved_runtime is Dictionary and saved_runtime.get("owned") is Dictionary:
		saved_runtime = saved_runtime.duplicate(true)
		for id: String in saved_runtime["owned"]:
			if grants.get(id) != saved_runtime["owned"][id]:
				return false
		saved_runtime["owned"] = grants.duplicate()
	var candidate := PowerRuntime.new()
	if not candidate.restore(saved_runtime, grants, body_number):
		return false
	var used_chalk: int = 0
	var used_fuel: int = 0
	var cools: int = 0
	for event: Dictionary in candidate.journal:
		match event["result"]["id"]:
			"chalk_edge": used_chalk += 1
			"wick_spark": used_fuel += 1
			"cool_palm": cools += 1
	if value.get("chalk") != 2 - used_chalk or value.get("fuel") != 2 - used_fuel or value.get("temperature") != maxf(20, 35 - 5 * cools):
		return false
	var marks: Array[Vector3] = []
	for xyz: Variant in value["marks"]:
		if not xyz is Array or xyz.size() != 3:
			return false
		for number: Variant in xyz:
			if not (number is int or number is float) or not is_finite(float(number)) or absf(float(number)) > 10000:
				return false
		marks.append(Vector3(float(xyz[0]), float(xyz[1]), float(xyz[2])))
	for child: Node in effects.get_children():
		child.queue_free()
	_lifetimes.clear()
	last_effect.clear()
	runtime = candidate
	chalk = int(value["chalk"])
	fuel = int(value["fuel"])
	temperature = float(value["temperature"])
	held = value["held"]
	visited_marks = marks
	return true


func tick(delta: float, camera: Camera3D) -> void:
	runtime.tick(delta)
	for effect: Dictionary in _lifetimes:
		effect["remaining"] -= delta
		if effect["remaining"] <= 0 and is_instance_valid(effect["node"]):
			effect["node"].queue_free()
	_lifetimes = _lifetimes.filter(func(e: Dictionary) -> bool: return e["remaining"] > 0)
	if held:
		sample_a.global_position = camera.global_position + camera.global_basis * Vector3(-0.22, -0.3, -0.65)
		sample_b.global_position = camera.global_position + camera.global_basis * Vector3(0.22, -0.3, -0.65)
	else:
		sample_a.position = Vector3(-0.4, 0.92, 0)
		sample_b.position = Vector3(0.4, 0.92, 0)
