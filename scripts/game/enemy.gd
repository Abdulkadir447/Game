extends CharacterBody3D
## One script for every enemy in Aether Isle, driven by Data.ENEMIES.
## Finite-state AI (idle/patrol/chase/windup/recover/stagger/dead) with
## telegraphed attacks, leashing, kiting archers, heavy slams and a boss
## pattern. Perception runs on a staggered think timer, and the spawner
## freezes distant enemies entirely — built for the 1.10 GHz floor spec.

const Data = preload("res://scripts/game/data.gd")
const Decor = preload("res://scripts/game/decor.gd")
const Fx = preload("res://scripts/game/fx.gd")
const Projectile = preload("res://scripts/game/projectile.gd")
const Rig = preload("res://scripts/game/rig.gd")
const Appearances = preload("res://scripts/game/appearances.gd")
const AnimatorScript = preload("res://scripts/game/animator.gd")

signal died(enemy)

enum AIState { IDLE, PATROL, CHASE, WINDUP, RECOVER, STAGGER, DEAD }

var enemy_id: String = "wolf"
var def: Dictionary = {}
var ai: String = "melee"
var ai_state: int = AIState.IDLE
var spawn_position: Vector3 = Vector3.ZERO
var home_position: Vector3 = Vector3.ZERO

var max_hp: float = 10.0
var hp: float = 10.0
var melee: float = 1.0
var magic_atk: float = 0.0
var defense: float = 0.0
var speed: float = 4.0
var aggro_range: float = 10.0
var attack_range: float = 2.0
var attack_time: float = 1.5
var xp_reward: int = 10
var gold_range: Array = [1, 3]

var think_timer: float = 0.0
var state_timer: float = 0.0
var attack_cooldown: float = 0.0
var windup_total: float = 0.55
var attack_count: int = 0
var patrol_target: Vector3 = Vector3.ZERO
var patrol_wait: float = 0.0
var has_target: bool = false
var forced_target: bool = false   # taunted

var burn_time: float = 0.0
var burn_dps: float = 0.0
var slow_time: float = 0.0
var stun_time: float = 0.0
var _summoned_adds: bool = false

var _visual: Node3D = null
var _body_mesh: MeshInstance3D = null
var _name_label: Label3D = null
var _hp_fill: MeshInstance3D = null
var _hp_back: MeshInstance3D = null
var _active: bool = true
var animator: Node = null          # v3: procedural animation driver
var _rig_model: Node3D = null      # the articulated rig (humanoid/wolf/spider)
var _weapon_model: Node3D = null
var _move_blend: float = 0.0

static func create(p_enemy_id: String, p_position: Vector3) -> CharacterBody3D:
	var script = load("res://scripts/game/enemy.gd")
	var node: CharacterBody3D = CharacterBody3D.new()
	node.set_script(script)
	node.call("configure", p_enemy_id, p_position)
	return node

func configure(p_enemy_id: String, p_position: Vector3) -> void:
	enemy_id = p_enemy_id
	def = Data.ENEMIES.get(p_enemy_id, {})
	max_hp = float(def.get("max_hp", 10.0))
	hp = max_hp
	melee = float(def.get("melee", 1.0))
	magic_atk = float(def.get("magic", 0.0))
	defense = float(def.get("def", 0.0))
	speed = float(def.get("speed", 4.0))
	aggro_range = float(def.get("aggro_range", 10.0))
	attack_range = float(def.get("attack_range", 2.0))
	attack_time = float(def.get("attack_time", 1.5))
	xp_reward = int(def.get("xp", 10))
	gold_range = def.get("gold", [1, 3])
	ai = str(def.get("ai", "melee"))
	spawn_position = p_position
	home_position = p_position
	position = p_position

func _ready() -> void:
	add_to_group("enemies")
	think_timer = randf_range(0.0, 0.3)
	if DisplayServer.get_name() != "headless":
		_build_visual()
	patrol_target = home_position

func _build_visual() -> void:
	var size_factor: float = float(def.get("size", 1.0))
	_visual = Node3D.new()
	add_child(_visual)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.42 * size_factor
	capsule.height = 1.6 * size_factor
	shape.shape = capsule
	shape.position = Vector3(0, 0.9 * size_factor, 0)
	add_child(shape)
	# ---- v3: rigged, animated model from the appearance bible
	var look: Dictionary = Appearances.enemy_cfg(enemy_id)
	var kind: String = str(look.get("kind", "humanoid"))
	animator = AnimatorScript.new()
	add_child(animator)
	match kind:
		"wolf":
			_rig_model = Rig.wolf({"fur": look.get("fur", def.get("color", Color(0.5, 0.47, 0.44))),
				"size": size_factor, "alpha": int(def.get("rank", 1)) >= 3})
			_visual.add_child(_rig_model)
			animator.call("setup", _rig_model, "wolf")
		"spider":
			_rig_model = Rig.spider({"chitin": look.get("chitin", Color(0.25, 0.2, 0.28)), "size": size_factor})
			_visual.add_child(_rig_model)
			animator.call("setup", _rig_model, "spider")
		_:
			var cfg: Dictionary = look.duplicate()
			if int(def.get("rank", 1)) >= 4:
				cfg["ember"] = true
			_rig_model = Rig.humanoid(cfg)
			_visual.add_child(_rig_model)
			animator.call("setup", _rig_model, "humanoid")
			# weapon in the right hand (skeletons carry rusted blades, etc.)
			var wkind: String = str(look.get("weapon", ""))
			if wkind != "":
				var tint: Color = Color(0.62, 0.6, 0.55) if enemy_id == "skeleton" else Color(0.72, 0.72, 0.78)
				if enemy_id == "ashen_warden":
					tint = Color(0.35, 0.25, 0.22)
				_weapon_model = Rig.weapon(wkind, 2 if int(def.get("rank", 1)) >= 3 else 1, tint)
				var hand: Node3D = _rig_model.find_child("hand_r", true, false) as Node3D
				if hand != null:
					hand.add_child(_weapon_model)
					_weapon_model.position = Vector3(0, -0.03, 0.02)
					_weapon_model.rotation_degrees = Vector3(-90, 0, 0)
			# ember boss: glowing core + horn crown
			if enemy_id == "ashen_warden" and not Rig.MeshKit.headless():
				var core: MeshInstance3D = Decor.box(Vector3(0.3, 0.4, 0.16), Color(1.0, 0.45, 0.15), true)
				core.position = Vector3(0, 1.15 * size_factor, 0.24 * size_factor)
				_visual.add_child(core)
				for side in [-1.0, 1.0]:
					var horn: MeshInstance3D = Decor.cone(0.09, 0.5, Color(0.2, 0.16, 0.14))
					horn.position = Vector3(side * 0.24 * size_factor, 2.1 * size_factor, 0)
					horn.rotation_degrees = Vector3(0, 0, side * -24.0)
					_visual.add_child(horn)
	# keep a mesh for hit feedback — never the shared HP-bar quads
	_body_mesh = null
	if _rig_model != null:
		var stack: Array = [_rig_model]
		while stack.size() > 0 and _body_mesh == null:
			var node: Node = stack.pop_back()
			if node is MeshInstance3D:
				_body_mesh = node
			for c in node.get_children():
				stack.append(c)
	# name + hp bar billboards
	_name_label = Label3D.new()
	var rank: int = int(def.get("rank", 1))
	_name_label.text = "%s  ·  Rank %d" % [str(def.get("name", enemy_id)), rank]
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.font_size = 26
	_name_label.pixel_size = 0.005
	var label_h: float = 2.45 * size_factor if kind != "wolf" else 1.5 * size_factor
	_name_label.position = Vector3(0, label_h, 0)
	_name_label.modulate = _rank_color(rank) if ai != "boss" else Color(1.0, 0.55, 0.35)
	_name_label.visible = ai == "boss"   # names appear once a fight starts
	add_child(_name_label)
	var back_quad: QuadMesh = QuadMesh.new()
	back_quad.size = Vector2(1.2, 0.14)
	var back_mat: StandardMaterial3D = StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.1, 0.08, 0.1, 0.85)
	back_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	back_quad.material = back_mat
	_hp_back = MeshInstance3D.new()
	_hp_back.mesh = back_quad
	_hp_back.position = Vector3(0, label_h - 0.15, 0)
	add_child(_hp_back)
	var fill_quad: QuadMesh = QuadMesh.new()
	fill_quad.size = Vector2(1.16, 0.1)
	var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.85, 0.3, 0.28)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_quad.material = fill_mat
	_hp_fill = MeshInstance3D.new()
	_hp_fill.mesh = fill_quad
	_hp_fill.position = Vector3(0, label_h - 0.15, 0.01)
	add_child(_hp_fill)
	_update_hp_bar()

static func _rank_color(rank: int) -> Color:
	## Rank tints: 1 pale, 2 keener, 3 violet, 4+ burning.
	match rank:
		1:
			return Color(0.9, 0.88, 0.82)
		2:
			return Color(0.75, 0.9, 1.0)
		3:
			return Color(0.85, 0.7, 1.0)
		_:
			return Color(1.0, 0.6, 0.4)

func _update_hp_bar() -> void:
	if _hp_fill == null:
		return
	var ratio: float = clampf(hp / maxf(max_hp, 0.001), 0.0, 1.0)
	_hp_fill.scale = Vector3(maxf(ratio, 0.001), 1.0, 1.0)
	_hp_fill.visible = ratio < 0.999
	_hp_back.visible = ratio < 0.999
	if _name_label != null:
		_name_label.visible = ratio < 0.999 or ai == "boss"

# ---------------------------------------------------------------------------
# Main loop
# ---------------------------------------------------------------------------
func set_active(active: bool) -> void:
	## Spawner-driven level of detail: frozen enemies cost nothing.
	if ai_state == AIState.DEAD:
		return
	_active = active
	visible = active
	if animator != null:
		animator.set_process(active)
	if _name_label != null:
		_name_label.visible = active and (hp < max_hp or ai == "boss")
	set_physics_process(active)
	set_process(active)

func is_alive() -> bool:
	return ai_state != AIState.DEAD

func _physics_process(delta: float) -> void:
	if ai_state == AIState.DEAD:
		return
	_tick_debuffs(delta)
	think_timer -= delta
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	if think_timer <= 0.0:
		think_timer = randf_range(0.15, 0.35)
		_think()
	var speed_now: float = Vector2(velocity.x, velocity.z).length()
	_move_blend = lerpf(_move_blend, clampf(speed_now / maxf(speed, 0.1), 0.0, 1.0), minf(delta * 8.0, 1.0))
	if animator != null and _active:
		animator.call("set_move", _move_blend)
	match ai_state:
		AIState.IDLE:
			_gravity_move(Vector3.ZERO, delta)
		AIState.PATROL:
			_do_patrol(delta)
		AIState.CHASE:
			_do_chase(delta)
		AIState.WINDUP:
			state_timer -= delta
			_gravity_move(Vector3.ZERO, delta)
			if state_timer <= 0.0:
				_execute_attack()
		AIState.RECOVER:
			state_timer -= delta
			_gravity_move(Vector3.ZERO, delta)
			if state_timer <= 0.0:
				ai_state = AIState.CHASE
		AIState.STAGGER:
			state_timer -= delta
			_gravity_move(Vector3.ZERO, delta)
			if state_timer <= 0.0:
				ai_state = AIState.CHASE if has_target else AIState.IDLE

func _tick_debuffs(delta: float) -> void:
	if burn_time > 0.0:
		burn_time -= delta
		hp -= burn_dps * delta
		_update_hp_bar()
		if hp <= 0.0:
			_die()
			return
	if slow_time > 0.0:
		slow_time -= delta
	if stun_time > 0.0:
		stun_time -= delta
		ai_state = AIState.STAGGER
		state_timer = maxf(state_timer, 0.1)

func _player() -> Node:
	if Game.player != null and is_instance_valid(Game.player):
		return Game.player
	return null

func _think() -> void:
	var player: Node = _player()
	if player == null or not player.is_alive():
		has_target = false
		forced_target = false
		if ai_state == AIState.CHASE or ai_state == AIState.WINDUP:
			ai_state = AIState.IDLE
		return
	var dist: float = global_position.distance_to(player.global_position)
	var stealthed: bool = player.has_method("is_stealthed") and player.is_stealthed()
	var detect: float = aggro_range * (0.35 if stealthed else 1.0)
	if forced_target:
		detect = aggro_range * 3.0
	if dist <= detect:
		if not has_target:
			has_target = true
			if ai_state == AIState.IDLE or ai_state == AIState.PATROL:
				ai_state = AIState.CHASE
				AudioSys.play_sfx("growl", 0.6, randf_range(0.9, 1.1))
				if ai == "melee_pack":
					_alert_pack()
	elif has_target and dist > aggro_range * 2.2 and not forced_target:
		# leash: walk home and heal
		has_target = false
		ai_state = AIState.PATROL
		hp = minf(hp + max_hp * 0.2, max_hp)
		_update_hp_bar()
	# boss adds
	if ai == "boss" and not _summoned_adds and hp < max_hp * 0.5 and hp > 0.0:
		_summoned_adds = true
		_summon_adds()

func _alert_pack() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e):
			continue
		if e.get("enemy_id") == enemy_id and e.global_position.distance_to(global_position) < 10.0:
			e.call("provoke")

func provoke() -> void:
	if ai_state == AIState.DEAD:
		return
	has_target = true
	if ai_state == AIState.IDLE or ai_state == AIState.PATROL:
		ai_state = AIState.CHASE

func _summon_adds() -> void:
	Fx.damage_number(global_position + Vector3(0, 3, 0), "The Warden calls the dead!", Color(1.0, 0.5, 0.3), true)
	var scene_root: Node = get_parent()
	if scene_root == null:
		return
	for offset in [Vector3(3, 0, 2), Vector3(-3, 0, -2)]:
		var add_enemy: CharacterBody3D = create("skeleton", global_position + offset)
		scene_root.add_child(add_enemy)
		add_enemy.call("provoke")
		add_enemy.call("set_summoned")

var is_summoned: bool = false

func set_summoned() -> void:
	is_summoned = true

func _do_patrol(delta: float) -> void:
	if patrol_wait > 0.0:
		patrol_wait -= delta
		_gravity_move(Vector3.ZERO, delta)
		if patrol_wait <= 0.0:
			var angle: float = randf() * TAU
			var r: float = randf_range(2.0, 7.0)
			patrol_target = home_position + Vector3(cos(angle) * r, 0, sin(angle) * r)
		return
	var to_target: Vector3 = patrol_target - global_position
	to_target.y = 0.0
	if to_target.length() < 0.6:
		patrol_wait = randf_range(1.5, 4.0)
		_gravity_move(Vector3.ZERO, delta)
		return
	var dir: Vector3 = to_target.normalized()
	_face(dir)
	_gravity_move(dir * speed * 0.45, delta)

func _do_chase(delta: float) -> void:
	var player: Node = _player()
	if player == null:
		ai_state = AIState.IDLE
		return
	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()
	var effective_speed: float = speed * (0.5 if slow_time > 0.0 else 1.0)
	if ai == "ranged_kite":
		if dist < 4.0:
			# back away and shoot
			_face(-to_player.normalized())
			_gravity_move(-to_player.normalized() * effective_speed, delta)
			if attack_cooldown <= 0.0:
				_start_windup()
			return
		if dist <= attack_range:
			_face(to_player.normalized())
			_gravity_move(Vector3.ZERO, delta)
			if attack_cooldown <= 0.0:
				_start_windup()
			return
	else:
		if dist <= attack_range:
			_face(to_player.normalized())
			_gravity_move(Vector3.ZERO, delta)
			if attack_cooldown <= 0.0:
				_start_windup()
			return
	var dir: Vector3 = to_player.normalized()
	_face(dir)
	_gravity_move(dir * effective_speed, delta)

func _start_windup() -> void:
	ai_state = AIState.WINDUP
	windup_total = 0.55 if ai != "boss" else 0.8
	state_timer = windup_total
	var color: Color = Color(1.0, 0.4, 0.3)
	if _body_mesh != null:
		Fx.hit_flash(_body_mesh, Color(1.0, 0.85, 0.6))
	var slam: bool = _is_slam_attack()
	if slam:
		var radius: float = attack_range + 1.2
		Fx.ring_telegraph(global_position, radius, windup_total, Color(1.0, 0.35, 0.25))

func _is_slam_attack() -> bool:
	if ai == "heavy":
		return (attack_count + 1) % 3 == 0
	if ai == "boss":
		return (attack_count + 1) % 2 == 1
	return false

func _execute_attack() -> void:
	attack_count += 1
	attack_cooldown = attack_time
	ai_state = AIState.RECOVER
	state_timer = 0.45
	if animator != null:
		var anim: String = "slash"
		if ai == "ranged_kite":
			anim = "bow"
		elif _is_slam_attack():
			anim = "smash"
		elif enemy_id == "wolf":
			anim = "stab"   # the wolf's pounce-bite crouch+strike
		animator.call("play_attack", anim, 0.5)
	var player: Node = _player()
	if player == null or not player.is_alive():
		return
	if ai == "ranged_kite":
		_shoot_at_player()
		return
	if ai == "boss" and not _is_slam_attack():
		_boss_volley()
		return
	var slam: bool = _is_slam_attack()
	var dmg: float = melee
	if ai == "melee_pack":
		dmg *= 1.0 + _pack_bonus()
	if slam:
		dmg *= 1.6
	AudioSys.play_sfx("swing", 0.7, 0.9)
	var dist: float = global_position.distance_to(player.global_position)
	var hit_reach: float = attack_range + (1.2 if slam else 0.5)
	if slam:
		Fx.burst(global_position + Vector3(0, 0.3, 0), Color(1.0, 0.5, 0.3), 14, 4.0)
	if dist <= hit_reach:
		var result: Dictionary = player.take_damage_from_enemy(dmg, false)
		if result.get("parried", false):
			_stagger(1.1)

func _pack_bonus() -> float:
	var bonus: float = 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and is_instance_valid(e) and e.get("enemy_id") == enemy_id:
			if e.global_position.distance_to(global_position) < 6.0:
				bonus += 0.1
	return minf(bonus, 0.3)

func _shoot_at_player() -> void:
	var player: Node = _player()
	if player == null:
		return
	var from: Vector3 = global_position + Vector3(0, 1.4, 0)
	var aim: Vector3 = player.global_position + Vector3(0, 1.0, 0) - from
	var projectile: Node3D = Projectile.new()
	projectile.position = from
	get_parent().add_child(projectile)
	projectile.setup(false, melee, aim.normalized() * 22.0, {"gravity": 3.0, "color": Color(0.8, 0.75, 0.6), "lifetime": 3.0})
	AudioSys.play_sfx("arrow", 0.7)

func _boss_volley() -> void:
	var player: Node = _player()
	if player == null:
		return
	var from: Vector3 = global_position + Vector3(0, 2.0, 0)
	var aim: Vector3 = player.global_position + Vector3(0, 1.0, 0) - from
	AudioSys.play_sfx("fireball", 0.8, 0.8)
	for i in 3:
		var spread: float = (float(i) - 1.0) * 0.22
		var dir: Vector3 = aim.normalized().rotated(Vector3.UP, spread)
		var projectile: Node3D = Projectile.new()
		projectile.position = from
		get_parent().add_child(projectile)
		projectile.setup(false, magic_atk, dir * 14.0, {"magic": true, "color": Color(1.0, 0.5, 0.2), "radius": 0.4, "splash": 1.6, "lifetime": 3.0})

func _stagger(duration: float) -> void:
	ai_state = AIState.STAGGER
	state_timer = duration
	if animator != null:
		animator.call("play_stagger", duration)

func _face(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(-dir.x, -dir.z)
	if _visual != null:
		_visual.rotation.y = target_yaw

func _gravity_move(horizontal: Vector3, delta: float) -> void:
	var vy: float = velocity.y - 22.0 * delta
	velocity = Vector3(horizontal.x, vy, horizontal.z)
	move_and_slide()
	if global_position.y < -20.0:
		# fell out of the world: return home instead of dying silently
		global_position = home_position

# ---------------------------------------------------------------------------
# Damage intake
# ---------------------------------------------------------------------------
func take_damage_from_player(damage: float, is_magic: bool, opts: Dictionary = {}) -> void:
	if ai_state == AIState.DEAD:
		return
	var dmg: float = damage
	if not is_magic:
		dmg = maxf(damage - defense * 0.5, 1.0)
	# hitting a sleeping enemy provokes it
	if not has_target:
		has_target = true
		ai_state = AIState.CHASE
		if ai == "melee_pack":
			_alert_pack()
	if float(opts.get("burn_time", 0.0)) > 0.0:
		burn_time = maxf(burn_time, float(opts["burn_time"]))
		burn_dps = maxf(burn_dps, 4.0)
	if float(opts.get("slow_time", 0.0)) > 0.0:
		slow_time = maxf(slow_time, float(opts["slow_time"]))
	hp -= dmg
	_update_hp_bar()
	if animator != null:
		animator.call("play_stagger", 0.28)
	if _body_mesh != null:
		Fx.hit_flash(_body_mesh)
	Fx.damage_number(global_position + Vector3(0, 2.0 * float(def.get("size", 1.0)), 0), str(int(round(dmg))), Color(1.0, 0.9, 0.7))
	AudioSys.play_sfx("hit", 0.8, randf_range(0.9, 1.1))
	if hp <= 0.0:
		_die()

func apply_stun(duration: float) -> void:
	if ai_state == AIState.DEAD:
		return
	stun_time = maxf(stun_time, duration)
	Fx.damage_number(global_position + Vector3(0, 2.2, 0), "STUNNED", Color(1.0, 1.0, 0.5))

func apply_slow(duration: float) -> void:
	slow_time = maxf(slow_time, duration)

func apply_knockback(dir: Vector3, strength: float) -> void:
	## v2: wind gale (and heavy blows) shove enemies around.
	if ai_state == AIState.DEAD:
		return
	var push: Vector3 = dir
	push.y = 0.15
	velocity += push.normalized() * strength
	stun_time = maxf(stun_time, 0.2)
	_stagger(0.25)

func apply_taunt() -> void:
	forced_target = true
	has_target = true
	ai_state = AIState.CHASE
	Fx.damage_number(global_position + Vector3(0, 2.2, 0), "!", Color(1.0, 0.6, 0.3))

func _die() -> void:
	ai_state = AIState.DEAD
	has_target = false
	AudioSys.play_sfx("enemy_death", 0.9)
	Fx.burst(global_position + Vector3(0, 1.0, 0), def.get("color", Color(0.8, 0.8, 0.8)), 16, 3.5)
	# loot + bookkeeping through the Game bus
	var gold_amount: int = randi_range(int(gold_range[0]), int(gold_range[1]))
	Game.register_kill(enemy_id, xp_reward, gold_amount)
	for entry in def.get("loot", []):
		if randf() <= float(entry.get("chance", 0.0)):
			var count: int = randi_range(int(entry.get("min", 1)), int(entry.get("max", 1)))
			Game.grant_item(str(entry.get("id", "")), count)
	if ai == "boss" or ai == "heavy":
		Game.register_boss_death(enemy_id)
	# v2: chance to drop this monster's magic crystal — same monster, same
	# rank, same crystal. Lands in the world as a glowing pickup.
	var crystal: Dictionary = def.get("crystal", {})
	var crystal_id: String = str(crystal.get("id", ""))
	if crystal_id != "" and randf() <= float(crystal.get("chance", 0.0)):
		var interactable_script = load("res://scripts/game/interactable.gd")
		var drop: Node3D = Node3D.new()
		drop.set_script(interactable_script)
		drop.call("configure", {"type": "crystal", "id": "drop_%d" % randi(), "item": crystal_id})
		drop.position = global_position + Vector3(0, 0.1, 0)
		get_parent().add_child(drop)
		Game.notify("%s dropped a magic crystal!" % str(def.get("name", enemy_id)), Color(0.6, 0.9, 1.0))
	# v3: the rig crumples — then the body fades into the forest floor
	if animator != null:
		animator.call("play_death")
	if _visual != null:
		var tween: Tween = create_tween()
		tween.tween_interval(1.1)
		tween.tween_property(_visual, "scale", Vector3(0.02, 0.02, 0.02), 0.6)
		tween.tween_callback(func() -> void:
			if is_instance_valid(self):
				queue_free())
	else:
		queue_free.call_deferred()
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	if _name_label != null:
		_name_label.visible = false
	if _hp_fill != null:
		_hp_fill.visible = false
		_hp_back.visible = false
	died.emit(self)
