extends Node3D
## Arrows, bolts and fireballs. Manual swept-segment hit detection against
## faction targets every physics frame — deterministic, no physics-engine
## callbacks, works identically headless.

const Decor = preload("res://scripts/game/decor.gd")
const Fx = preload("res://scripts/game/fx.gd")
const MeshKit = preload("res://scripts/game/meshkit.gd")
const Materials = preload("res://scripts/game/materials.gd")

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

var _visual: Node3D = null
var _trail_t: float = 0.0

func _ready() -> void:
	# v3: proper visuals — fletched arrow or layered magic bolt with a light
	if is_magic:
		_visual = Node3D.new()
		var core: MeshInstance3D = MeshKit.orb(clampf(radius * 0.6, 0.08, 0.3), color, Vector3.ZERO)
		core.material_override = Materials.glow(color, 2.6)
		_visual.add_child(core)
		var halo: MeshInstance3D = MeshKit.orb(clampf(radius * 1.3, 0.14, 0.55), color.lightened(0.3), Vector3.ZERO)
		halo.material_override = Materials.glow(Color(color.r, color.g, color.b, 0.35), 1.2)
		_visual.add_child(halo)
		var l: OmniLight3D = OmniLight3D.new()
		l.light_color = color
		l.light_energy = 1.2
		l.omni_range = 3.5
		_visual.add_child(l)
		add_child(_visual)
	else:
		_visual = Node3D.new()
		var shaft: MeshInstance3D = MeshKit.cyl_inst(0.022, 0.7, Color(0.6, 0.48, 0.3), Vector3.ZERO, 6)
		shaft.rotation_degrees = Vector3(90, 0, 0)
		_visual.add_child(shaft)
		var tip: MeshInstance3D = MeshKit.cone_mesh_inst(0.045, 0.14, 4)
		tip.position = Vector3(0, 0, 0.42)
		tip.rotation_degrees = Vector3(90, 0, 0)
		tip.material_override = MeshKit._flat(Color(0.75, 0.75, 0.8))
		_visual.add_child(tip)
		var fl1: MeshInstance3D = MeshKit.simple(Vector3(0.02, 0.1, 0.16), color, Vector3(0, 0.03, -0.3))
		_visual.add_child(fl1)
		add_child(_visual)
	if velocity.length() > 0.01:
		var up_dir: Vector3 = Vector3.UP if absf(velocity.normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		look_at(global_position + velocity.normalized(), up_dir)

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
	# magic bolts shed small sparks as they fly
	if is_magic and _visual != null:
		_trail_t -= delta
		if _trail_t <= 0.0 and not MeshKit.headless():
			_trail_t = 0.05
			Fx.burst(global_position, color, 1, 0.4)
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
