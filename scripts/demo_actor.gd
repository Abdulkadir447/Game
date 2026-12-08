class_name DemoActor
extends CharacterBody3D
## Supplied GLB visuals with real skeleton clips; gameplay stays on this body.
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
var skeleton: Skeleton3D
var clip_rate: float = 1.0
var supplied_model: Node3D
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
	_build_supplied()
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


func _build_supplied() -> void:
	var packed: PackedScene = SuppliedArt.HUMAN
	if kind == "slime":
		packed = SuppliedArt.SLIME
	elif kind == "goblin":
		packed = SuppliedArt.ORC
	# Keep legacy goblin encounter IDs so existing validated saves remain compatible.
	# The visible enemy is accurately named a Bramble orc in the demo UI.
	if kind in ["slime", "goblin"]:
		supplied_model = SuppliedArt.fit(packed, 0.95 if kind == "slime" else 1.65)
		# Supplied creatures face +Z, while the gameplay controller uses -Z.
		supplied_model.rotation.y = PI
	else:
		supplied_model = packed.instantiate() as Node3D
	model.add_child(supplied_model)
	if kind == "child":
		model.scale = Vector3.ONE * 0.67
	SuppliedArt.materials(supplied_model, base_color, kind == "elder")
	animator = SuppliedArt.find_animation(supplied_model)
	skeleton = SuppliedArt.find_skeleton(supplied_model)
	assert(animator != null and skeleton != null, "Supplied actor requires skin and animation player")
	var aliases: Dictionary = {"idle": "Idle", "walk": "Walk", "attack": "Punch", "hit": "HitReact", "defeat": "Death"}
	if kind == "slime":
		aliases["attack"] = "Bite_Front"
		aliases["hit"] = "HitRecieve"
	var clips := AnimationLibrary.new()
	for alias: String in aliases:
		var source: String = ""
		for candidate: String in animator.get_animation_list():
			if candidate.to_lower() == alias or candidate.ends_with("|" + str(aliases[alias])) or candidate.ends_with("/" + str(aliases[alias])) or candidate.ends_with("_" + str(aliases[alias])):
				source = candidate
				break
		assert(not source.is_empty(), "Missing supplied motion: " + alias)
		if not source.is_empty():
			var motion: Animation = animator.get_animation(source).duplicate() as Animation
			motion.loop_mode = Animation.LOOP_LINEAR if alias in ["idle", "walk"] else Animation.LOOP_NONE
			clips.add_animation(alias, motion)
	animator.add_animation_library("edenvale", clips)


func play_clip(clip: String) -> void:
	var path: String = "edenvale/" + clip
	if animator.current_animation != path:
		var duration: float = animator.get_animation(path).length
		# Contact remains at 0.5 s; every imported attack/reaction fits the 0.8 s clip window.
		clip_rate = duration / 0.8 if clip in ["attack", "hit", "defeat"] else 1.0
		animator.speed_scale = clip_rate
		animator.play(path, 0.08)


func freeze(value: bool) -> void:
	animator.speed_scale = 0.0 if value else clip_rate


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
