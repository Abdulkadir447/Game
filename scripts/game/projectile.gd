extends Node3D
## Arrows, bolts and fireballs. Manual swept-segment hit detection against
## faction targets every physics frame — deterministic, no physics-engine
## callbacks, works identically headless.

const Decor = preload("res://scripts/game/decor.gd")
const Fx = preload("res://scripts/game/fx.gd")

var velocity: Vector3 = Vector3.ZERO
var gravity: float = 0.0
var damage: float = 1.0
var is_magic: bool = false
var from_player: bool = true
var radius: float = 0.25
var splash_radius: float = 0.0
var lifetime: float = 3.0
var age: float = 0.0
var color: Color = Color(0.9, 0.85, 0.6)
var burn_time: float = 0.0
var slow_time: float = 0.0
var pierce: bool = false          # v2 wind gale: passes through targets
var knockback: float = 0.0
var _hit_ids: Array = []
var dead: bool = false

func setup(p_from_player: bool, p_damage: float, p_velocity: Vector3, opts: Dictionary = {}) -> void:
	from_player = p_from_player
	damage = p_damage
	velocity = p_velocity
	gravity = float(opts.get("gravity", 0.0))
	radius = float(opts.get("radius", 0.25))
	splash_radius = float(opts.get("splash", 0.0))
	lifetime = float(opts.get("lifetime", 3.0))
	is_magic = bool(opts.get("magic", false))
	color = opts.get("color", Color(0.9, 0.85, 0.6))
	burn_time = float(opts.get("burn_time", 0.0))
	slow_time = float(opts.get("slow_time", 0.0))
	pierce = bool(opts.get("pierce", false))
	knockback = float(opts.get("knockback", 0.0))

func _ready() -> void:
	var visual: MeshInstance3D
	if is_magic:
		visual = Decor.sphere(clampf(radius, 0.12, 0.5), color, 6)
		visual.material_override = Decor.flat_material(color, true)
	else:
		visual = Decor.box(Vector3(0.08, 0.08, 0.8), color)
	add_child(visual)
	if velocity.length() > 0.01:
		look_at(global_position + velocity.normalized(), Vector3.UP)

func _physics_process(delta: float) -> void:
	if dead:
		return
	age += delta
	if age >= lifetime:
		_explode_and_free(null)
		return
	velocity.y -= gravity * delta
	var from: Vector3 = global_position
	var to: Vector3 = from + velocity * delta
	if _trace(from, to):
		return
	global_position = to
	# Ocean / ground splashdown
	if global_position.y < 0.05:
		_explode_and_free(null)

func _trace(from: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	var result: Dictionary = space.intersect_ray(query)
	if not result.is_empty():
		var collider = result["collider"]
		_hit_something(collider, result["position"])
		return true
	# Segment-vs-sphere against faction targets (generous hit boxes)
	var targets: Array = get_tree().get_nodes_in_group("enemies" if from_player else "player")
	for t in targets:
		if not is_instance_valid(t):
			continue
		if t.has_method("is_alive") and not t.is_alive():
			continue
		var center: Vector3 = t.global_position + Vector3(0, 1.0, 0)
		var hit_pos = _segment_sphere(from, to, center, radius + 0.75)
		if hit_pos != null:
			if pierce and not t.is_in_group("player"):
				# wind gale: damage once per target, keep flying
				var tid: int = t.get_instance_id()
				if not _hit_ids.has(tid):
					_hit_ids.append(tid)
					_apply_to(t, 1.0)
				continue
			_hit_something(t, hit_pos)
			return true
	return false

func _segment_sphere(a: Vector3, b: Vector3, center: Vector3, r: float):
	var ab: Vector3 = b - a
	var len2: float = ab.length_squared()
	if len2 < 0.000001:
		return null
	var t: float = clampf((center - a).dot(ab) / len2, 0.0, 1.0)
	var closest: Vector3 = a + ab * t
	if closest.distance_to(center) <= r:
		return closest
	return null

func _hit_something(target, hit_pos: Vector3) -> void:
	if splash_radius > 0.0:
		var targets: Array = get_tree().get_nodes_in_group("enemies" if from_player else "player")
		for t in targets:
			if not is_instance_valid(t):
				continue
			if t.has_method("is_alive") and not t.is_alive():
				continue
			var d: float = (t.global_position + Vector3(0, 1, 0)).distance_to(hit_pos)
			if d <= splash_radius:
				_apply_to(t, 1.0 - 0.4 * (d / splash_radius))
		Fx.burst(hit_pos, color, 16, 4.0)
	else:
		if target != null and is_instance_valid(target):
			_apply_to(target, 1.0)
	_explode_and_free(hit_pos)

func _apply_to(target, falloff: float) -> void:
	if not is_instance_valid(target):
		return
	if from_player and target.has_method("take_damage_from_player"):
		target.take_damage_from_player(damage * maxf(falloff, 0.3), is_magic, {"burn_time": burn_time, "slow_time": slow_time})
		if knockback > 0.0 and target.has_method("apply_knockback"):
			target.apply_knockback(velocity.normalized(), knockback)
	elif (not from_player) and target.has_method("take_damage_from_enemy"):
		target.take_damage_from_enemy(damage, is_magic)

func _explode_and_free(_pos) -> void:
	if dead:
		return
	dead = true
	if splash_radius > 0.0 and _pos is Vector3:
		Fx.burst(_pos, color, 14, 3.5)
	queue_free()
