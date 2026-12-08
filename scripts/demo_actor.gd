class_name DemoActor
extends CharacterBody3D
## Original articulated low-poly puppets. Clips animate joints, not entire rigid meshes.
var kind: String = "villager"
var actor_name: String = ""
var home: Vector3
var destination: Vector3
var route: Array[Vector3] = []
var route_index: int = 0
var route_wait: float = 0.0
var health: int = 2
var defeated: bool = false
var state: String = "idle"
var state_time: float = 0.0
var attack_resolved: bool = false
var clock: float = 0.0
var model: Node3D
var animator: AnimationPlayer
var joints: Dictionary = {}
var materials: Dictionary = {}
var base_color: Color = Color("77968a")
var identifier: String = ""
var hp_label: Label3D


func setup(type: String, display: String, color: Color) -> void:
	kind = type
	actor_name = display
	base_color = color
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.4
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38 if kind != "slime" else 0.55
	capsule.height = 1.7 if kind != "slime" else 1.1
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	model = Node3D.new()
	model.name = "Rig"
	add_child(model)
	if kind == "slime":
		_build_slime()
	else:
		_build_person()
	_build_clips()
	hp_label = Label3D.new()
	hp_label.position.y = 2.35 if kind != "slime" else 1.35
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.font_size = 32
	hp_label.pixel_size = 0.008
	hp_label.modulate = Color("f3e3b7")
	hp_label.outline_size = 7
	add_child(hp_label)
	hp_label.text = actor_name
	play_clip("idle")


func mat(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if materials.has(key):
		return materials[key]
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.88
	materials[key] = result
	return result


func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat(color)
	mesh.position = at
	parent.add_child(mesh)
	return mesh


func joint(label: String, at: Vector3, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = at
	parent.add_child(node)
	joints[label] = node
	return node


func _build_person() -> void:
	var skin := Color("b88159")
	var hair := Color("46382f")
	if kind == "elder":
		hair = Color("d9d6c2")
		skin = Color("c29170")
	if kind == "goblin":
		skin = Color("759548")
		hair = Color("384a30")
	var body := joint("Body", Vector3(0, 0.96, 0), model)
	box(body, Vector3.ZERO, Vector3(0.58, 0.66, 0.36), base_color)
	box(body, Vector3(0, -0.24, 0), Vector3(0.62, 0.10, 0.40), Color("614c35"))
	box(body, Vector3(0.08, -0.24, -0.22), Vector3(0.13, 0.11, 0.04), Color("d5b370"))
	var head := joint("Head", Vector3(0, 0.52, 0), body)
	box(head, Vector3.ZERO, Vector3(0.44, 0.45, 0.40), skin)
	box(head, Vector3(0, 0.20, 0.03), Vector3(0.47, 0.12, 0.44), hair)
	box(head, Vector3(0, 0.04, 0.19), Vector3(0.46, 0.32, 0.06), hair)
	for x: float in [-0.105, 0.105]:
		box(head, Vector3(x, 0.015, -0.205), Vector3(0.058, 0.065, 0.025), Color("233138"))
	box(head, Vector3(0, -0.06, -0.23), Vector3(0.09, 0.09, 0.08), skin.lightened(0.08))
	box(head, Vector3(0, -0.14, -0.209), Vector3(0.13, 0.025, 0.02), Color("714d3a"))
	for side: float in [-1.0, 1.0]:
		var suffix: String = "L" if side < 0 else "R"
		var arm := joint("Arm" + suffix, Vector3(side * 0.40, 0.24, 0), body)
		box(arm, Vector3(0, -0.19, 0), Vector3(0.21, 0.38, 0.25), base_color)
		var forearm := joint("Fore" + suffix, Vector3(0, -0.36, 0), arm)
		box(forearm, Vector3(0, -0.14, 0), Vector3(0.17, 0.28, 0.19), skin)
		var leg := joint("Leg" + suffix, Vector3(side * 0.17, 0.66, 0), model)
		box(leg, Vector3(0, -0.19, 0), Vector3(0.23, 0.38, 0.27), Color("424b46"))
		var shin := joint("Shin" + suffix, Vector3(0, -0.36, 0), leg)
		box(shin, Vector3(0, -0.13, 0), Vector3(0.22, 0.26, 0.25), Color("424b46"))
		box(shin, Vector3(0, -0.24, -0.07), Vector3(0.26, 0.16, 0.40), Color("493d31"))
	if kind == "child":
		model.scale = Vector3.ONE * 0.67
		box(body, Vector3(0, -0.30, 0), Vector3(0.60, 0.15, 0.4), base_color.lightened(0.2))
	if kind == "elder":
		box(head, Vector3(0, -0.22, -0.10), Vector3(0.30, 0.22, 0.23), hair)
		box(joints["ForeR"], Vector3(0, -0.32, -0.09), Vector3(0.07, 0.8, 0.07), Color("71533c"))
	if kind == "goblin":
		for side: float in [-1.0, 1.0]:
			var ear: MeshInstance3D = box(head, Vector3(side * 0.29, 0.07, 0), Vector3(0.23, 0.18, 0.10), skin)
			ear.rotation.z = side * 0.4
		box(joints["ForeR"], Vector3(0, -0.40, -0.08), Vector3(0.1, 0.65, 0.10), Color("78583b"))
		box(joints["ForeR"], Vector3(0, -0.70, -0.08), Vector3(0.23, 0.25, 0.21), Color("8c7960"))
		model.scale = Vector3.ONE * 0.85


func _build_slime() -> void:
	var body := joint("Body", Vector3(0, 0.48, 0), model)
	var sphere := SphereMesh.new()
	sphere.radius = 0.62
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	mesh.material_override = mat(base_color)
	body.add_child(mesh)
	for x: float in [-0.18, 0.18]:
		box(body, Vector3(x, 0.08, -0.50), Vector3(0.10, 0.13, 0.04), Color("243e38"))
	box(body, Vector3(0, -0.10, -0.55), Vector3(0.10, 0.035, 0.025), Color("243e38"))


func track(animation: Animation, target: String, values: Array, times: Array) -> void:
	var index: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(index, NodePath(target))
	animation.track_set_interpolation_type(index, Animation.INTERPOLATION_LINEAR)
	for i in range(values.size()):
		animation.track_insert_key(index, float(times[i]), values[i])


func joint_path(label: String) -> String:
	return str(model.get_path_to(joints[label]))


func _build_clips() -> void:
	animator = AnimationPlayer.new()
	model.add_child(animator)
	var library := AnimationLibrary.new()
	for clip: String in ["idle", "walk", "attack", "hit", "defeat"]:
		var animation := Animation.new()
		animation.length = 1.0 if clip in ["idle", "walk"] else 0.8
		animation.loop_mode = Animation.LOOP_LINEAR if clip in ["idle", "walk"] else Animation.LOOP_NONE
		if kind == "slime":
			var scales: Array = [Vector3.ONE, Vector3(1.13, 0.78, 1.13), Vector3.ONE]
			var heights: Array = [0.48, 0.56, 0.48]
			if clip == "walk":
				heights = [0.48, 0.95, 0.48]
				scales = [Vector3(1.15, 0.7, 1.15), Vector3(0.85, 1.20, 0.85), Vector3(1.15, 0.7, 1.15)]
			elif clip == "attack":
				scales = [Vector3(1.2, 0.6, 1.2), Vector3(0.8, 1.3, 0.8), Vector3.ONE]
			elif clip == "hit":
				scales = [Vector3.ONE, Vector3(1.4, 0.5, 1.4), Vector3.ONE]
			elif clip == "defeat":
				scales = [Vector3.ONE, Vector3(1.3, 0.4, 1.3), Vector3(0.02, 0.02, 0.02)]
			track(animation, "Body:scale", scales, [0.0, animation.length * 0.5, animation.length])
			track(animation, "Body:position:y", heights, [0.0, animation.length * 0.5, animation.length])
		else:
			for label: String in joints:
				track(animation, joint_path(label) + ":rotation", [Vector3.ZERO], [0.0])
			var lean: float = 0.16 if kind == "elder" else 0.0
			track(animation, "Body:rotation:x", [lean, lean + 0.025, lean], [0.0, animation.length * 0.5, animation.length])
			if clip == "walk":
				for suffix: String in ["L", "R"]:
					var sign_value: float = 1.0 if suffix == "L" else -1.0
					track(animation, "Leg" + suffix + ":rotation:x", [0.55 * sign_value, -0.55 * sign_value, 0.55 * sign_value], [0.0, 0.5, 1.0])
					track(animation, "Body/Arm" + suffix + ":rotation:x", [-0.4 * sign_value, 0.4 * sign_value, -0.4 * sign_value], [0.0, 0.5, 1.0])
					track(animation, "Leg" + suffix + "/Shin" + suffix + ":rotation:x", [0.0, 0.4, 0.0], [0.0, 0.5, 1.0])
			elif clip == "attack":
				track(animation, "Body/ArmR:rotation:x", [0.0, -2.4, -0.9, 0.0], [0.0, 0.38, 0.51, 0.8])
				track(animation, "Body/ArmR/ForeR:rotation:x", [0.0, -0.8, -0.2, 0.0], [0.0, 0.38, 0.51, 0.8])
				track(animation, "Body:rotation:y", [0.0, -0.4, 0.35, 0.0], [0.0, 0.38, 0.51, 0.8])
			elif clip == "hit":
				track(animation, "Body:rotation:z", [0.0, 0.22, 0.0], [0.0, 0.13, 0.8])
			elif clip == "defeat":
				track(animation, "Body:rotation:x", [0.0, 0.5, 1.5], [0.0, 0.3, 0.8])
				track(animation, "Body:position:y", [0.96, 0.8, 0.25], [0.0, 0.3, 0.8])
			else:
				track(animation, "Body/ArmL:rotation:z", [0.0, 0.08, 0.0], [0.0, 0.5, 1.0])
				track(animation, "Body/Head:rotation:y", [-0.08, 0.08, -0.08], [0.0, 0.5, 1.0])
		library.add_animation(clip, animation)
	animator.add_animation_library("", library)


func play_clip(clip: String) -> void:
	if animator.current_animation != clip:
		animator.play(clip, 0.12)


func freeze(value: bool) -> void:
	animator.speed_scale = 0.0 if value else 1.0


func walk_toward(target: Vector3, speed: float, delta: float) -> void:
	var offset: Vector3 = target - position
	offset.y = 0
	if offset.length() > 0.16:
		var direction: Vector3 = offset.normalized()
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 8))
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		play_clip("walk")
	else:
		velocity.x = 0
		velocity.z = 0
		play_clip("idle")
	velocity.y = -2.0 if is_on_floor() else velocity.y - delta * 18
	move_and_slide()


func tick_villager(delta: float) -> void:
	clock += delta
	if route.is_empty():
		play_clip("idle")
		return
	if route_wait > 0:
		route_wait -= delta
		play_clip("idle")
		return
	walk_toward(route[route_index], 1.7 if kind == "child" else (0.65 if kind == "elder" else 1.0), delta)
	var flat: Vector3 = position - route[route_index]
	flat.y = 0
	if flat.length() < 0.3:
		route_index = (route_index + 1) % route.size()
		route_wait = 0.6 if kind == "child" else 2.5
