extends Node
## Drives procedural animation on a rig.gd model: walk/run gait blending,
## attack swings, hit reactions, idle breathing and death. Attach as a child,
## call setup(model, kind) once, then drive with set_move / play_* each frame.
## kind: "humanoid" | "wolf" | "spider"

const Rig = preload("res://scripts/game/rig.gd")

var model: Node3D = null
var kind: String = "humanoid"
var phase: float = 0.0
var move_amount: float = 0.0        # 0 idle .. 1 full run
var attack_t: float = -1.0          # -1 none, else 0..1 progress
var attack_kind: String = "slash"
var attack_speed: float = 2.6       # cycles per second
var stagger_t: float = -1.0
var stagger_speed: float = 3.0
var dead: bool = false
var block_on: bool = false
var cast_glow: float = 0.0          # staff/weapon glow pulse (mages)
var _breath_t: float = 0.0
var _idle_seed: float = 0.0
var _hip_base: float = -1.0

func setup(p_model: Node3D, p_kind: String = "humanoid") -> void:
	model = p_model
	kind = p_kind
	_idle_seed = randf() * TAU

func set_move(amount: float) -> void:
	move_amount = clampf(amount, 0.0, 1.0)

func play_attack(p_kind: String, duration: float) -> void:
	attack_kind = p_kind
	attack_t = 0.0
	attack_speed = 1.0 / maxf(duration, 0.08)

func play_stagger(duration: float) -> void:
	stagger_t = 0.0
	stagger_speed = 1.0 / maxf(duration, 0.1)

func play_death() -> void:
	if dead:
		return
	dead = true
	if kind == "humanoid":
		Rig.apply_death(model)
	elif kind == "wolf":
		if model != null:
			var body_j: Node3D = model.find_child("body", true, false) as Node3D
			if body_j != null:
				body_j.rotation.z = 1.45
				body_j.position.y -= 0.3

func set_block(on: bool) -> void:
	if block_on == on:
		return
	block_on = on
	if kind == "humanoid":
		Rig.apply_block(model, on)

func _process(delta: float) -> void:
	if model == null or not is_instance_valid(model):
		return
	if dead:
		return
	_breath_t += delta
	if attack_t >= 0.0:
		attack_t += delta * attack_speed
		if attack_t >= 1.0:
			attack_t = -1.0
	if stagger_t >= 0.0:
		stagger_t += delta * stagger_speed
		if stagger_t >= 1.0:
			stagger_t = -1.0
	var stride_speed: float = lerpf(5.0, 11.0, move_amount) if kind == "humanoid" else lerpf(6.0, 14.0, move_amount)
	phase += delta * stride_speed
	match kind:
		"humanoid":
			_animate_humanoid(delta)
		"wolf":
			if attack_t >= 0.0:
				Rig.wolf_lunge(model, attack_t)
			Rig.wolf_gait(model, phase, move_amount)
		"spider":
			var body_s: Node3D = model.find_child("body", true, false) as Node3D
			if body_s != null:
				body_s.position.y = 0.42 + absf(sin(phase * 1.4)) * 0.05 * move_amount

func _animate_humanoid(delta: float) -> void:
	var hips: Node3D = model.find_child("hips", true, false) as Node3D
	var chest_j: Node3D = model.find_child("chest", true, false) as Node3D
	var head: Node3D = model.find_child("head", true, false) as Node3D
	if _hip_base < 0.0 and hips != null:
		_hip_base = hips.position.y
	if move_amount > 0.02 and attack_t < 0.0 and not block_on:
		Rig.apply_gait(model, phase, move_amount)
		return
	if attack_t >= 0.0:
		Rig.apply_attack(model, attack_t, attack_kind)
		return
	if stagger_t >= 0.0:
		Rig.apply_stagger(model, stagger_t)
		return
	if block_on:
		return
	# idle: breathing + tiny sway, arms settle
	Rig.pose_idle(model)
	var breath: float = sin(_breath_t * 1.7 + _idle_seed)
	if chest_j != null:
		chest_j.scale = Vector3(1.0 + breath * 0.012, 1.0 + breath * 0.018, 1.0 + breath * 0.014)
		chest_j.rotation.y = sin(_breath_t * 0.6 + _idle_seed) * 0.03
	if hips != null:
		hips.position.y = _hip_base + breath * 0.006
	if head != null:
		head.rotation.y = sin(_breath_t * 0.43 + _idle_seed * 2.0) * 0.08
		head.rotation.x = sin(_breath_t * 0.31 + _idle_seed) * 0.03
