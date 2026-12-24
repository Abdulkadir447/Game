extends CharacterBody3D
## The player — FIRST PERSON (v2): eye-level camera, FP viewmodel (weapon
## or bare fists). Every class can stow their weapon and fight hand to hand
## (jab-jab-cross-hook). 3 active skills + 1 passive per class, mage affinity
## magic, tank parry stance (perfect parry keeps the skill ready; a whiff
## puts it on cooldown). Movement, buffs, XP/levels and save state as ever.

const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")
const Decor = preload("res://scripts/game/decor.gd")
const Fx = preload("res://scripts/game/fx.gd")
const Projectile = preload("res://scripts/game/projectile.gd")

# --- progression -----------------------------------------------------------
var class_id: String = "swordsman"
var level: int = 1
var xp: int = 0
var allocated: Dictionary = {}       # attr -> points spent
var ability_ranks: Dictionary = {}   # ability_id -> rank (1+)
var attrs_total: Dictionary = {}
var stats: Dictionary = {}

# --- resources -------------------------------------------------------------
var hp: float = 100.0
var mp: float = 50.0
var stam: float = 100.0

# --- runtime state ---------------------------------------------------------
var buffs: Dictionary = {}           # name -> {time, power}
var cooldowns: Dictionary = {}       # ability_id -> seconds left
var combo_index: int = 0
var combo_reset: float = 0.0
var unarmed: bool = false            # v2: stowed weapon, fists out (any class)
var parry_stance: float = 0.0        # tank: active parry stance window
var parry_stance_id: String = ""     # which ability opened the stance
var passive_fx: Dictionary = {}      # class passive effects (cached)
var _vm_bob_t: float = 0.0
var attack_timer: float = 0.0
var heavy_timer: float = 0.0
var blocking: bool = false
var parry_window: float = 0.0
var block_pressed_at: float = -10.0
var iframes: float = 0.0
var dodge_timer: float = 0.0
var dodge_dir: Vector3 = Vector3.ZERO
var dash_timer: float = 0.0
var dash_velocity: Vector3 = Vector3.ZERO
var slide_timer: float = 0.0
var sliding: bool = false
var crouching: bool = false
var swimming: bool = false
var sprinting: bool = false
var since_last_damage: float = 99.0
var stam_regen_delay: float = 0.0
var dead: bool = false
var interact_target: Node = null
var _scan_timer: float = 0.0
var _step_timer: float = 0.0
var _regen_accumulator: float = 0.0

# --- camera (first person) --------------------------------------------------
var cam_yaw: float = 0.0
var cam_pitch: float = 0.0
var camera: Camera3D = null

# --- visuals ---------------------------------------------------------------
var visual: Node3D = null
var weapon_holder: Node3D = null
var weapon_mesh: MeshInstance3D = null
var shield_mesh: MeshInstance3D = null
var body_mesh: MeshInstance3D = null
var viewmodel: Node3D = null         # FP hands / weapon, child of the camera
var vm_weapon: Node3D = null
var vm_fist_l: MeshInstance3D = null
var vm_fist_r: MeshInstance3D = null
var _meshes: Array = []

const GRAVITY: float = 22.0

func _ready() -> void:
	add_to_group("player")
	_build_collision()
	_build_visual()
	_build_camera()

func initialize(p_class_id: String, p_allocated: Dictionary = {}, p_level: int = 1, p_xp: int = 0, p_ranks: Dictionary = {}) -> void:
	class_id = p_class_id
	level = clampi(p_level, 1, Data.LEVEL_CAP)
	xp = maxi(p_xp, 0)
	allocated = p_allocated.duplicate()
	ability_ranks = p_ranks.duplicate()
	recompute_stats()
	hp = stats["max_hp"]
	mp = stats["max_mp"]
	stam = stats["max_stam"]

func _build_collision() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	col.shape = capsule
	col.position = Vector3(0, 0.9, 0)
	add_child(col)

func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)  # kept hidden — first person; still anchors facing

func rebuild_visual() -> void:
	## (Re)build the greybox body to reflect class and equipment.
	if visual == null:
		return
	for child in visual.get_children():
		child.queue_free()
	_meshes.clear()
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	var color: Color = cls.get("color", Color(0.7, 0.7, 0.75))
	var armor_id: String = ""
	if Game.inventory != null:
		armor_id = Game.inventory.equipped_item("armor")
	var tint: Color = color
	if armor_id != "":
		var tier: int = int(Data.ITEMS.get(armor_id, {}).get("tier", 1))
		tint = color.lerp(Color(0.95, 0.93, 0.88), 0.15 * float(tier))
	body_mesh = Decor.box(Vector3(0.62, 0.95, 0.4), tint)
	body_mesh.position = Vector3(0, 1.05, 0)
	visual.add_child(body_mesh)
	_meshes.append(body_mesh)
	var head: MeshInstance3D = Decor.box(Vector3(0.42, 0.42, 0.42), Color(0.88, 0.76, 0.64))
	head.position = Vector3(0, 1.78, 0)
	visual.add_child(head)
	var hair: MeshInstance3D = Decor.box(Vector3(0.46, 0.22, 0.46), Color(0.25, 0.2, 0.18))
	hair.position = Vector3(0, 1.99, -0.02)
	visual.add_child(hair)
	var leg_l: MeshInstance3D = Decor.box(Vector3(0.22, 0.6, 0.24), Color(0.32, 0.3, 0.34))
	leg_l.position = Vector3(-0.17, 0.3, 0)
	visual.add_child(leg_l)
	var leg_r: MeshInstance3D = Decor.box(Vector3(0.22, 0.6, 0.24), Color(0.32, 0.3, 0.34))
	leg_r.position = Vector3(0.17, 0.3, 0)
	visual.add_child(leg_r)
	var arm_l: MeshInstance3D = Decor.box(Vector3(0.2, 0.85, 0.22), tint.darkened(0.15))
	arm_l.position = Vector3(-0.45, 1.05, 0)
	visual.add_child(arm_l)
	var arm_r: MeshInstance3D = Decor.box(Vector3(0.2, 0.85, 0.22), tint.darkened(0.15))
	arm_r.position = Vector3(0.45, 1.05, 0)
	visual.add_child(arm_r)
	weapon_holder = Node3D.new()
	weapon_holder.position = Vector3(0.55, 1.0, 0.1)
	visual.add_child(weapon_holder)
	_rebuild_weapon_mesh()
	visual.visible = false  # v2: first person — the body never blocks the lens
	rebuild_viewmodel()

func _rebuild_weapon_mesh() -> void:
	if weapon_holder == null:
		return
	for child in weapon_holder.get_children():
		child.queue_free()
	var weapon_id: String = ""
	if Game.inventory != null:
		weapon_id = Game.inventory.equipped_item("weapon")
	var weapon_kind: String = str(Data.CLASSES.get(class_id, {}).get("weapon_kind", "sword"))
	var weapon_color: Color = Color(0.8, 0.8, 0.85)
	if weapon_id != "":
		var tier: int = int(Data.ITEMS.get(weapon_id, {}).get("tier", 1))
		weapon_color = [Color(0.75, 0.75, 0.8), Color(0.85, 0.82, 0.7), Color(0.6, 0.75, 0.95)][clampi(tier - 1, 0, 2)]
	match weapon_kind:
		"sword":
			weapon_mesh = Decor.box(Vector3(0.1, 1.1, 0.22), weapon_color)
			weapon_mesh.position = Vector3(0, 0.5, 0.25)
		"daggers":
			weapon_mesh = Decor.box(Vector3(0.08, 0.55, 0.14), weapon_color)
			weapon_mesh.position = Vector3(0, 0.3, 0.2)
			var off: MeshInstance3D = Decor.box(Vector3(0.08, 0.55, 0.14), weapon_color)
			off.position = Vector3(-1.0, 0.3, 0.2)
			weapon_holder.add_child(off)
		"bow":
			weapon_mesh = Decor.box(Vector3(0.1, 1.3, 0.16), Color(0.5, 0.36, 0.22))
			weapon_mesh.position = Vector3(0, 0.3, 0.25)
		"staff", "holy_staff":
			weapon_mesh = Decor.box(Vector3(0.12, 1.7, 0.12), Color(0.45, 0.32, 0.2))
			weapon_mesh.position = Vector3(0, 0.6, 0.2)
			var gem: MeshInstance3D = Decor.sphere(0.14, Color(0.5, 0.7, 1.0) if weapon_kind == "staff" else Color(1.0, 0.9, 0.5), 6)
			gem.position = Vector3(0, 1.55, 0.2)
			weapon_holder.add_child(gem)
		"mace":
			weapon_mesh = Decor.box(Vector3(0.12, 0.9, 0.12), Color(0.4, 0.35, 0.3))
			weapon_mesh.position = Vector3(0, 0.4, 0.2)
			var mace_head: MeshInstance3D = Decor.box(Vector3(0.4, 0.4, 0.4), weapon_color)
			mace_head.position = Vector3(0, 0.95, 0.2)
			weapon_holder.add_child(mace_head)
		_:
			weapon_mesh = Decor.box(Vector3(0.1, 1.0, 0.2), weapon_color)
	weapon_holder.add_child(weapon_mesh)
	# shield
	var offhand_id: String = ""
	if Game.inventory != null:
		offhand_id = Game.inventory.equipped_item("offhand")
	if offhand_id != "":
		shield_mesh = Decor.box(Vector3(0.12, 0.9, 0.7), Color(0.5, 0.45, 0.4))
		shield_mesh.position = Vector3(-1.1, 0.2, 0.15)
		weapon_holder.add_child(shield_mesh)

func _build_camera() -> void:
	# v2: FIRST PERSON — the camera is the player's eyes.
	camera = Camera3D.new()
	camera.fov = 74.0
	camera.near = 0.08
	camera.far = 300.0
	camera.position = Vector3(0, 1.62, 0)
	add_child(camera)
	camera.make_current()
	_build_viewmodel()

func _build_viewmodel() -> void:
	## First-person hands: fists always exist, weapon shows when armed.
	viewmodel = Node3D.new()
	viewmodel.position = Vector3(0.3, -0.24, -0.62)
	camera.add_child(viewmodel)
	var skin: Color = Color(0.88, 0.74, 0.62)
	# bare fists sit low in the frame, like a guard stance
	vm_fist_r = Decor.box(Vector3(0.11, 0.11, 0.17), skin)
	vm_fist_r.position = Vector3(0.03, -0.05, 0.05)
	vm_fist_r.rotation_degrees = Vector3(-12, 0, 0)
	viewmodel.add_child(vm_fist_r)
	vm_fist_l = Decor.box(Vector3(0.11, 0.11, 0.17), skin)
	vm_fist_l.position = Vector3(-0.42, -0.1, 0.1)
	vm_fist_l.rotation_degrees = Vector3(-12, 18, 0)
	viewmodel.add_child(vm_fist_l)
	vm_weapon = Node3D.new()
	vm_weapon.position = Vector3(0.04, 0.02, -0.04)
	vm_weapon.rotation_degrees = Vector3(14, 0, -8)
	viewmodel.add_child(vm_weapon)
	rebuild_viewmodel()

func rebuild_viewmodel() -> void:
	## Shows either the class weapon (armed) or bare fists (unarmed).
	if vm_weapon == null:
		return
	for child in vm_weapon.get_children():
		child.queue_free()
	var show_weapon: bool = not unarmed
	if vm_fist_l != null:
		vm_fist_l.visible = unarmed
	if vm_fist_r != null:
		vm_fist_r.visible = unarmed
	vm_weapon.visible = show_weapon
	if not show_weapon:
		return
	var weapon_id: String = ""
	if Game.inventory != null:
		weapon_id = Game.inventory.equipped_item("weapon")
	var weapon_kind: String = str(Data.CLASSES.get(class_id, {}).get("weapon_kind", "sword"))
	var weapon_color: Color = Color(0.8, 0.8, 0.85)
	if weapon_id != "":
		var tier: int = int(Data.ITEMS.get(weapon_id, {}).get("tier", 1))
		weapon_color = [Color(0.75, 0.75, 0.8), Color(0.85, 0.82, 0.7), Color(0.6, 0.75, 0.95)][clampi(tier - 1, 0, 2)]
	match weapon_kind:
		"bow":
			var limb: MeshInstance3D = Decor.box(Vector3(0.05, 0.42, 0.07), Color(0.5, 0.36, 0.22))
			limb.position = Vector3(0, 0.05, 0)
			vm_weapon.add_child(limb)
		"staff", "holy_staff":
			var rod: MeshInstance3D = Decor.box(Vector3(0.05, 0.5, 0.05), Color(0.45, 0.32, 0.2))
			rod.position = Vector3(0, 0.05, 0)
			vm_weapon.add_child(rod)
			var gem: MeshInstance3D = Decor.sphere(0.055, Color(0.5, 0.7, 1.0) if weapon_kind == "staff" else Color(1.0, 0.9, 0.5), 6)
			gem.position = Vector3(0, 0.34, 0)
			vm_weapon.add_child(gem)
		"daggers":
			var knife: MeshInstance3D = Decor.box(Vector3(0.04, 0.2, 0.07), weapon_color)
			knife.position = Vector3(0, 0.02, -0.02)
			vm_weapon.add_child(knife)
		"mace":
			var haft: MeshInstance3D = Decor.box(Vector3(0.045, 0.3, 0.045), Color(0.4, 0.35, 0.3))
			haft.position = Vector3(0, 0.03, 0)
			vm_weapon.add_child(haft)
			var head: MeshInstance3D = Decor.box(Vector3(0.14, 0.14, 0.14), weapon_color)
			head.position = Vector3(0, 0.22, 0)
			vm_weapon.add_child(head)
		_:
			# sword / default blade — held low and angled, not a pillar
			var blade: MeshInstance3D = Decor.box(Vector3(0.035, 0.34, 0.06), weapon_color)
			blade.position = Vector3(0, 0.14, -0.02)
			vm_weapon.add_child(blade)
			var guard: MeshInstance3D = Decor.box(Vector3(0.09, 0.03, 0.05), Color(0.5, 0.45, 0.3))
			guard.position = Vector3(0, -0.04, -0.02)
			vm_weapon.add_child(guard)
			var grip: MeshInstance3D = Decor.box(Vector3(0.045, 0.11, 0.045), Color(0.35, 0.27, 0.18))
			grip.position = Vector3(0, -0.11, -0.02)
			vm_weapon.add_child(grip)

func _viewmodel_kick(strength: float = 1.0) -> void:
	## Quick jab/swing lunge on the FP viewmodel.
	if viewmodel == null:
		return
	var tween: Tween = create_tween()
	tween.tween_property(viewmodel, "position:z", -0.62 + 0.2 * strength, 0.06)
	tween.tween_property(viewmodel, "position:z", -0.62, 0.16)

func get_camera() -> Camera3D:
	return camera

# ---------------------------------------------------------------------------
# Stats
# ---------------------------------------------------------------------------
func recompute_stats() -> void:
	var equip_bonus: Dictionary = Rpg.empty_bonus()
	if Game.inventory != null:
		equip_bonus = Game.inventory.equip_bonus()
	attrs_total = Rpg.total_attrs(class_id, level, allocated)
	var merged: Dictionary = Rpg.merge_attrs(attrs_total, equip_bonus)
	stats = Rpg.derived_stats(class_id, level, merged, equip_bonus)
	passive_fx = Rpg.passive_effects(class_id)
	if buffs.has("blessing_vigor"):
		stats["max_hp"] += 25.0  # temple blessing, kept consistent across recomputes
	hp = minf(hp, stats["max_hp"])
	mp = minf(mp, stats["max_mp"])
	stam = minf(stam, stats["max_stam"])

func display_attrs() -> Dictionary:
	## Attributes including equipment bonuses (what the status sheet shows).
	var equip_bonus: Dictionary = Rpg.empty_bonus()
	if Game.inventory != null:
		equip_bonus = Game.inventory.equip_bonus()
	return Rpg.merge_attrs(attrs_total, equip_bonus)

func add_xp(amount: int) -> void:
	if level >= Data.LEVEL_CAP or amount <= 0:
		return
	xp += amount
	var leveled: bool = false
	while level < Data.LEVEL_CAP and xp >= Rpg.xp_to_next(level):
		xp -= Rpg.xp_to_next(level)
		level += 1
		leveled = true
	if leveled:
		recompute_stats()
		hp = stats["max_hp"]
		mp = stats["max_mp"]
		stam = stats["max_stam"]
		Fx.level_up_pillar(global_position)
		AudioSys.play_sfx("levelup")
		Game.notify("Level %d! Open Status (C) to spend attribute points." % level, Color(1.0, 0.85, 0.45))
		Game.player_leveled.emit(level)
	Game.stats_changed.emit()

func spend_attr_point(attr: String) -> bool:
	if Rpg.unspent_points(level, allocated) <= 0:
		return false
	var potential_cap: int = int(Data.CLASSES[class_id]["potential"].get(attr, 99))
	if int(attrs_total.get(attr, 0)) >= potential_cap:
		return false
	allocated[attr] = int(allocated.get(attr, 0)) + 1
	recompute_stats()
	Game.stats_changed.emit()
	return true

func spend_skill_point(ability_id: String) -> bool:
	var ab: Dictionary = Data.ABILITIES.get(ability_id, {})
	if ab.is_empty():
		return false
	if level < int(ab.get("unlock_level", 1)):
		return false
	var current_rank: int = int(ability_ranks.get(ability_id, 1))
	if not ability_ranks.has(ability_id):
		current_rank = 0
	if current_rank >= int(ab.get("max_rank", 5)):
		return false
	if Rpg.unspent_skill_points(level, _spent_ranks()) <= 0:
		return false
	ability_ranks[ability_id] = current_rank + 1
	Game.stats_changed.emit()
	return true

func _spent_ranks() -> Dictionary:
	var spent: Dictionary = {}
	for ab in ability_ranks:
		spent[ab] = maxi(int(ability_ranks[ab]) - 1, 0)
	return spent

func ability_rank(ability_id: String) -> int:
	return int(ability_ranks.get(ability_id, 1))

func ability_unlocked(ability_id: String) -> bool:
	var ab: Dictionary = Data.ABILITIES.get(ability_id, {})
	return level >= int(ab.get("unlock_level", 99))

func is_alive() -> bool:
	return not dead and hp > 0.0

func is_unarmed() -> bool:
	return unarmed

func toggle_unarmed() -> void:
	## v2: ANY class can stow their weapon and fight hand to hand.
	unarmed = not unarmed
	rebuild_viewmodel()
	_rebuild_weapon_mesh()
	if unarmed:
		Game.notify("Weapon stowed — fists out. (X to draw)", Color(0.9, 0.85, 0.7))
		AudioSys.play_sfx("dodge", 0.4, 1.4)
	else:
		Game.notify("Weapon drawn.", Color(0.9, 0.85, 0.7))
		AudioSys.play_sfx("swing", 0.5, 1.3)
	Game.stats_changed.emit()

func active_abilities() -> Array:
	## Class loadout with the mage "affinity" slot resolved to the rolled skill.
	var out: Array = []
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	for ab_id in cls.get("abilities", []):
		var aid: String = str(ab_id)
		if aid == "affinity":
			var aff: String = "fire"
			if Game != null and "affinity" in Game:
				aff = str(Game.affinity)
			var aff_def: Dictionary = Data.AFFINITIES.get(aff, Data.AFFINITIES["fire"])
			aid = str(aff_def.get("skill", "fireball"))
		out.append(aid)
	return out

func passive_name() -> String:
	return str(Rpg.passive_info(class_id).get("name", ""))

func is_stealthed() -> bool:
	return crouching or buffs.has("stealth")

func rest_full(factor: float) -> void:
	hp = minf(hp + stats["max_hp"] * factor, stats["max_hp"])
	mp = minf(mp + stats["max_mp"] * factor, stats["max_mp"])
	stam = minf(stam + stats["max_stam"] * factor, stats["max_stam"])
	Game.stats_changed.emit()

# ---------------------------------------------------------------------------
# Main loop
# ---------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if dead:
		return
	_timers(delta)
	_regen(delta)
	_handle_movement(delta)
	_handle_combat_input(delta)
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.15
		_scan_interactables()

func _timers(delta: float) -> void:
	attack_timer = maxf(attack_timer - delta, 0.0)
	heavy_timer = maxf(heavy_timer - delta, 0.0)
	combo_reset = maxf(combo_reset - delta, 0.0)
	if combo_reset <= 0.0:
		combo_index = 0
	iframes = maxf(iframes - delta, 0.0)
	dodge_timer = maxf(dodge_timer - delta, 0.0)
	dash_timer = maxf(dash_timer - delta, 0.0)
	slide_timer = maxf(slide_timer - delta, 0.0)
	parry_window = maxf(parry_window - delta, 0.0)
	if parry_stance > 0.0:
		parry_stance -= delta
		if parry_stance <= 0.0:
			# whiffed parry: NOW the skill goes on cooldown
			parry_stance = 0.0
			var ab_def: Dictionary = Data.ABILITIES.get(parry_stance_id, {})
			cooldowns[parry_stance_id] = float(ab_def.get("cooldown", 8.0))
			Game.notify("Parry missed — %s recovering (%.0fs)." % [ab_def.get("name", "Parry"), float(ab_def.get("cooldown", 8.0))], Color(0.9, 0.7, 0.6))
			Game.stats_changed.emit()
	stam_regen_delay = maxf(stam_regen_delay - delta, 0.0)
	since_last_damage += delta
	for ab in cooldowns.keys():
		cooldowns[ab] = maxf(float(cooldowns[ab]) - delta, 0.0)
	var expired: Array = []
	for buff_name in buffs:
		var b: Dictionary = buffs[buff_name]
		b["time"] = float(b["time"]) - delta
		if buff_name == "regen":
			hp = minf(hp + stats["max_hp"] * float(b.get("power", 0.04)) * delta, stats["max_hp"])
		if float(b["time"]) <= 0.0:
			expired.append(buff_name)
	for buff_name in expired:
		buffs.erase(buff_name)

func _regen(delta: float) -> void:
	_regen_accumulator += delta
	if _regen_accumulator < 0.5:
		return
	var dt: float = _regen_accumulator
	_regen_accumulator = 0.0
	if since_last_damage > 6.0:
		hp = minf(hp + 2.0 * dt + stats["max_hp"] * 0.004 * dt, stats["max_hp"])
	var mana_mult: float = 1.0 + float(passive_fx.get("mana_regen_mult", 0.0))
	mp = minf(mp + (2.0 + stats["max_mp"] * 0.01) * mana_mult * dt, stats["max_mp"])
	if stam_regen_delay <= 0.0 and not sprinting and not sliding:
		var rate: float = 13.0 if not blocking else 5.0
		stam = minf(stam + rate * dt, stats["max_stam"])

# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------
func _handle_movement(delta: float) -> void:
	var input_allowed: bool = Game.is_gameplay_input_allowed()
	var input_dir: Vector2 = Vector2.ZERO
	if input_allowed:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis: Basis = Basis(Vector3.UP, cam_yaw)
	var direction: Vector3 = (cam_basis * Vector3(input_dir.x, 0, input_dir.y))
	if direction.length() > 1.0:
		direction = direction.normalized()
	# water check
	swimming = Game.world != null and Game.world.is_water(global_position.x, global_position.z) and global_position.y < 0.3
	# crouch / sprint / slide
	var wants_crouch: bool = input_allowed and Input.is_action_pressed("crouch")
	if wants_crouch and sprinting and not sliding and stam >= 10.0 and not swimming:
		sliding = true
		slide_timer = 0.6
		stam -= 10.0
		stam_regen_delay = 0.8
		AudioSys.play_sfx("dodge", 0.5, 1.3)
	if slide_timer <= 0.0:
		sliding = false
	crouching = wants_crouch and not sliding
	sprinting = input_allowed and Input.is_action_pressed("sprint") and direction.length() > 0.1 and stam > 1.0 and not crouching and not swimming
	var speed: float = stats["move_speed"]
	if swimming:
		speed = 2.6
	elif sliding:
		speed = 8.0
	elif dodge_timer > 0.0:
		speed = 0.0  # dodge velocity drives movement
	elif crouching:
		speed *= 0.55
	elif sprinting:
		speed *= 1.65
		stam = maxf(stam - 12.0 * delta, 0.0)
		stam_regen_delay = 0.7
	# attack lunge slow
	if attack_timer > 0.0 or heavy_timer > 0.0:
		speed *= 0.35
	if blocking:
		speed *= 0.45
	if buffs.has("slow"):
		speed *= 0.55
	var horizontal: Vector3 = direction * speed
	if sliding:
		horizontal = _flat_forward() * 8.0
	if dodge_timer > 0.0:
		horizontal = dodge_dir * 9.0
		iframes = maxf(iframes, 0.1)
	if dash_timer > 0.0:
		horizontal = dash_velocity
	# gravity / swim buoyancy
	var vy: float = velocity.y - GRAVITY * delta
	if swimming:
		vy = clampf(( -0.35 - global_position.y) * 4.0, -3.0, 3.0)
	# jump
	if input_allowed and Input.is_action_just_pressed("jump") and is_on_floor() and not swimming:
		velocity.y = 7.5
		AudioSys.play_sfx("jump", 0.6)
	vy = velocity.y if (input_allowed and Input.is_action_just_pressed("jump") and is_on_floor() and not swimming) else vy
	velocity = Vector3(horizontal.x, vy if not is_on_floor() else maxf(vy, -1.0), horizontal.z)
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -0.5
	move_and_slide()
	# facing — first person: the body always matches the view yaw
	if visual != null:
		visual.rotation.y = cam_yaw
	# dodge trigger
	if input_allowed and Input.is_action_just_pressed("dodge") and dodge_timer <= 0.0 and stam >= 15.0 and not swimming:
		dodge_timer = 0.32
		iframes = 0.42
		stam -= 15.0
		stam_regen_delay = 0.9
		dodge_dir = direction.normalized() if direction.length() > 0.1 else _flat_forward()
		dodge_dir.y = 0.0
		dodge_dir = dodge_dir.normalized()
		AudioSys.play_sfx("dodge", 0.7)
	# footsteps
	if is_on_floor() and direction.length() > 0.1 and not swimming:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.32 if sprinting else 0.48
			AudioSys.play_sfx("footstep", 0.5, randf_range(0.85, 1.15))
	# FP viewmodel bob while walking, cheap but readable
	if viewmodel != null:
		_vm_bob_t += delta * (9.0 if sprinting else 6.0)
		var vm_bob: float = 0.0
		if direction.length() > 0.1 and is_on_floor():
			vm_bob = absf(sin(_vm_bob_t)) * 0.025
		viewmodel.position.y = -0.24 + vm_bob - (0.05 if crouching else 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Game.is_gameplay_input_allowed():
		var mm: InputEventMouseMotion = event
		var sens: float = 0.0015 + float(Game.settings.get("mouse_sens", 0.5)) * 0.0035
		cam_yaw -= mm.relative.x * sens
		cam_pitch = clampf(cam_pitch - mm.relative.y * sens, -1.35, 1.35)
	_update_camera()

func _update_camera() -> void:
	## v2 first person: the camera sits at the eyes and rotates with the mouse.
	if camera == null:
		return
	var eye_height: float = 1.62
	if crouching:
		eye_height = 1.12
	if sliding:
		eye_height = 0.85
	var bob: float = 0.0
	if is_on_floor() and (velocity.length() > 0.5):
		bob = sin(Time.get_ticks_msec() * 0.011) * 0.03
	camera.position = Vector3(0, eye_height + bob, 0)
	camera.rotation = Vector3(cam_pitch, cam_yaw, 0)

func _flat_forward() -> Vector3:
	## Horizontal unit vector the player is looking toward.
	var f: Vector3 = -camera.global_transform.basis.z if camera != null else Vector3.FORWARD
	f.y = 0.0
	if f.length() < 0.01:
		return Vector3.FORWARD
	return f.normalized()

func _process(_delta: float) -> void:
	_update_camera()
	# stealth: lower the viewmodel a touch so hiding reads from the eyes
	if viewmodel != null and buffs.has("stealth"):
		viewmodel.position.y = -0.3

# ---------------------------------------------------------------------------
# Combat
# ---------------------------------------------------------------------------
func _is_ranged_class() -> bool:
	return class_id == "archer" or class_id == "mage" or class_id == "healer"

func _handle_combat_input(_delta: float) -> void:
	if not Game.is_gameplay_input_allowed():
		blocking = false
		return
	# block / parry
	if Input.is_action_just_pressed("block"):
		block_pressed_at = Time.get_ticks_msec() / 1000.0
		parry_window = 0.25
	blocking = Input.is_action_pressed("block") and not swimming and stam > 2.0
	# v2: stow / draw weapon — every class can choose fists
	if Input.is_action_just_pressed("toggle_weapon"):
		toggle_unarmed()
	# basic attack
	if Input.is_action_just_pressed("attack") and attack_timer <= 0.0 and not swimming:
		if unarmed:
			_unarmed_attack(false)
		elif _is_ranged_class():
			_ranged_attack(false)
		else:
			_melee_attack(false)
	# heavy attack
	if Input.is_action_just_pressed("heavy") and heavy_timer <= 0.0 and not swimming:
		if unarmed:
			_unarmed_attack(true)
		elif _is_ranged_class():
			_ranged_attack(true)
		else:
			_heavy_attack()
	# abilities (mage slot 3 is the rolled affinity skill)
	var keys: Array = ["ability_1", "ability_2", "ability_3"]
	var abilities: Array = active_abilities()
	for i in 3:
		if Input.is_action_just_pressed(keys[i]) and i < abilities.size():
			_use_ability(str(abilities[i]))
	# potions
	if Input.is_action_just_pressed("potion_1"):
		_quickslot(["potion_health_m", "potion_health_s"])
	if Input.is_action_just_pressed("potion_2"):
		_quickslot(["potion_mana_m", "potion_mana_s"])
	if Input.is_action_just_pressed("potion_3"):
		_quickslot(["food_fish", "food_bread"])

func _quickslot(candidates: Array) -> void:
	if Game.inventory == null:
		return
	for item_id in candidates:
		if Game.inventory.count_of(item_id) > 0:
			var result: Dictionary = Game.inventory.use_consumable(item_id)
			if result["ok"]:
				_apply_heal(result["heal"])
				var def: Dictionary = Data.ITEMS.get(item_id, {})
				Game.notify("Used %s" % def.get("name", item_id), Color(0.7, 0.95, 0.7))
				AudioSys.play_sfx("potion")
				Game.stats_changed.emit()
			return
	Game.notify("Nothing usable in that slot.", Color(0.9, 0.7, 0.6))
	AudioSys.play_sfx("error", 0.6)

func _apply_heal(heal: Dictionary) -> void:
	var heal_mult: float = 1.0 + float(passive_fx.get("heal_mult", 0.0))
	hp = minf(hp + float(heal.get("hp", 0.0)) * heal_mult, stats["max_hp"])
	mp = minf(mp + float(heal.get("mp", 0.0)), stats["max_mp"])
	stam = minf(stam + float(heal.get("stam", 0.0)), stats["max_stam"])

func _buff_power(buff_name: String) -> float:
	if buffs.has(buff_name):
		return float(buffs[buff_name].get("power", 0.0))
	return 0.0

func _attack_buff_mult() -> float:
	return 1.0 + _buff_power("attack_up")

func _unarmed_attack(heavy: bool) -> void:
	## v2 hand-to-hand: jab, jab, cross, hook — fast fists, short reach.
	## Works for EVERY class: the staff stays on your back, the hands do the rest.
	var attrs_now: Dictionary = display_attrs()
	if heavy:
		if stam < 12.0:
			Game.notify("Not enough stamina for a haymaker.", Color(0.9, 0.7, 0.6))
			return
		stam -= 12.0
		stam_regen_delay = 0.7
		heavy_timer = 0.6
		_viewmodel_kick(1.6)
		AudioSys.play_sfx("swing", 0.85, 0.75)
		var hay: float = Rpg.unarmed_damage(attrs_now, 3) * 1.45 * _attack_buff_mult()
		var hit_h: bool = false
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy) or not enemy.is_alive():
				continue
			var to_e: Vector3 = enemy.global_position - global_position
			to_e.y = 0.0
			if to_e.length() > (Data.UNARMED_RANGE + 0.5) * float(enemy.def.get("size", 1.0)):
				continue
			if _flat_forward().dot(to_e.normalized()) < 0.25:
				continue
			var is_crit_h: bool = randf() < float(stats["crit"])
			var dmg_h: float = hay * (float(stats["crit_mult"]) if is_crit_h else 1.0)
			enemy.take_damage_from_player(dmg_h, false, {})
			enemy.call("apply_stun", 0.5)
			_small_lifesteal(dmg_h)
			Fx.damage_number(enemy.global_position + Vector3(0, 2.4, 0), "HAYMAKER", Color(1.0, 0.8, 0.6), true)
			hit_h = true
			break
		if hit_h:
			AudioSys.play_sfx("hit", 0.8, 0.85)
		return
	attack_timer = Rpg.unarmed_attack_interval(attrs_now)
	combo_index = (combo_index + 1) % Data.UNARMED_COMBO_MULTS.size() if combo_reset > 0.0 else 0
	combo_reset = 0.9
	var dmg: float = Rpg.unarmed_damage(attrs_now, combo_index) * _attack_buff_mult()
	var facing: Vector3 = _flat_forward()
	_viewmodel_kick(1.5 if combo_index == Data.UNARMED_COMBO_MULTS.size() - 1 else 1.0)
	AudioSys.play_sfx("swing", 0.55, randf_range(1.15, 1.3))
	var hit_any: bool = false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		var to_enemy: Vector3 = enemy.global_position - global_position
		to_enemy.y = 0.0
		var dist: float = to_enemy.length()
		if dist > Data.UNARMED_RANGE * float(enemy.def.get("size", 1.0)):
			continue
		if dist > 0.6 and facing.dot(to_enemy.normalized()) < 0.3:
			continue
		hit_any = true
		var final_dmg: float = dmg
		var crit_chance: float = float(stats["crit"]) + Rpg.unarmed_crit_bonus(combo_index)
		var is_crit: bool = randf() < crit_chance
		if is_crit:
			final_dmg *= float(stats["crit_mult"])
		enemy.take_damage_from_player(final_dmg, false, {})
		if combo_index == Data.UNARMED_COMBO_MULTS.size() - 1:
			enemy.call("apply_stun", 0.35)
			Fx.damage_number(enemy.global_position + Vector3(0, 2.4, 0), "HOOK!", Color(1.0, 0.9, 0.7), true)
		elif is_crit:
			Fx.damage_number(enemy.global_position + Vector3(0, 2.6, 0), "CRIT", Color(1.0, 0.85, 0.4), true)
		_small_lifesteal(final_dmg)
	if hit_any:
		AudioSys.play_sfx("hit", 0.6, 1.15)

func _melee_attack(heavy: bool) -> void:
	var speed_mult: float = stats["attack_speed"]
	attack_timer = Rpg.attack_interval(0.5, speed_mult)
	combo_index = (combo_index + 1) % 3 if combo_reset > 0.0 else 0
	combo_reset = 1.1
	var multipliers: Array = [1.0, 1.15, 1.4]
	var dmg: float = stats["melee"] * float(multipliers[combo_index]) * _attack_buff_mult()
	var facing: Vector3 = _flat_forward()
	_viewmodel_kick(1.2)
	Fx.slash_arc(global_position, cam_yaw, Color(1.0, 0.95, 0.8), 1.3)
	AudioSys.play_sfx("swing", 0.8, randf_range(0.95, 1.1))
	var hit_any: bool = false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		var to_enemy: Vector3 = enemy.global_position - global_position
		to_enemy.y = 0.0
		var dist: float = to_enemy.length()
		if dist > 2.4 * float(enemy.def.get("size", 1.0)):
			continue
		if dist > 0.8 and facing.dot(to_enemy.normalized()) < 0.34:
			continue
		hit_any = true
		var final_dmg: float = dmg
		var is_crit: bool = randf() < float(stats["crit"])
		# assassin backstab
		var enemy_facing: Vector3 = -enemy.global_transform.basis.z
		var behind: bool = enemy_facing.normalized().dot(to_enemy.normalized()) < -0.35
		if class_id == "assassin" and behind:
			is_crit = true
			final_dmg *= 1.5 * (1.0 + float(passive_fx.get("stealth_dmg_mult", 0.0)))
			Game.notify("Backstab!", Color(0.85, 0.6, 1.0))
		if is_crit:
			final_dmg *= float(stats["crit_mult"])
		enemy.take_damage_from_player(final_dmg, false, {})
		if is_crit:
			Fx.damage_number(enemy.global_position + Vector3(0, 2.6, 0), "CRIT", Color(1.0, 0.85, 0.4), true)
		_small_lifesteal(final_dmg)
	if hit_any:
		AudioSys.play_sfx("hit", 0.7)

func _heavy_attack() -> void:
	if stam < 18.0:
		Game.notify("Not enough stamina for a heavy attack.", Color(0.9, 0.7, 0.6))
		return
	stam -= 18.0
	stam_regen_delay = 0.8
	heavy_timer = 0.75
	AudioSys.play_sfx("swing", 0.9, 0.8)
	var facing: Vector3 = _flat_forward()
	_viewmodel_kick(1.7)
	Fx.slash_arc(global_position, cam_yaw, Color(1.0, 0.8, 0.5), 1.7)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		var to_enemy: Vector3 = enemy.global_position - global_position
		to_enemy.y = 0.0
		if to_enemy.length() > 2.8 * float(enemy.def.get("size", 1.0)):
			continue
		if to_enemy.length() > 0.6 and facing.dot(to_enemy.normalized()) < 0.2:
			continue
		var dmg: float = stats["melee"] * 1.65 * _attack_buff_mult()
		var is_crit: bool = randf() < float(stats["crit"])
		if is_crit:
			dmg *= float(stats["crit_mult"])
		enemy.take_damage_from_player(dmg, false, {})
		enemy.call("apply_stun", 0.7)
		_small_lifesteal(dmg)

func _ranged_attack(heavy: bool) -> void:
	var is_magic_user: bool = class_id == "mage" or class_id == "healer"
	if heavy:
		if stam < 14.0 and not is_magic_user:
			Game.notify("Not enough stamina.", Color(0.9, 0.7, 0.6))
			return
		if is_magic_user and mp < 8.0:
			Game.notify("Not enough mana.", Color(0.6, 0.7, 0.95))
			return
		heavy_timer = 0.85
	else:
		if stam < 2.0 and not is_magic_user:
			return
		if is_magic_user and mp < 3.0:
			return
		attack_timer = Rpg.attack_interval(0.55, stats["attack_speed"])
	var damage_stat: float = stats["magic"] if is_magic_user else stats["melee"]
	var dmg: float = damage_stat * (1.8 if heavy else 1.0) * _attack_buff_mult()
	var from: Vector3 = global_position + Vector3(0, 1.4, 0)
	var aim_dir: Vector3 = -camera.global_transform.basis.z
	var opts: Dictionary = {"lifetime": 2.5}
	var speed: float = 26.0
	if is_magic_user:
		mp -= 8.0 if heavy else 3.0
		opts["magic"] = true
		opts["color"] = Color(0.55, 0.7, 1.0) if class_id == "mage" else Color(1.0, 0.9, 0.55)
		opts["radius"] = 0.22
		speed = 20.0
		AudioSys.play_sfx("zap" if heavy else "frost", 0.6)
	else:
		stam -= 14.0 if heavy else 2.0
		stam_regen_delay = 0.6
		opts["gravity"] = 2.0
		opts["color"] = Color(0.85, 0.8, 0.65)
		AudioSys.play_sfx("arrow", 0.7, 1.1 if heavy else 1.0)
	var projectile: Node3D = Projectile.new()
	projectile.position = from + aim_dir * 0.6
	get_parent().add_child(projectile)
	projectile.setup(true, dmg, aim_dir * speed, opts)
	if heavy:
		Fx.burst(from, Color(0.8, 0.8, 1.0), 8, 2.0)

func _small_lifesteal(dmg: float) -> void:
	var ls: float = float(stats.get("lifesteal", 0.0))
	if ls > 0.0:
		hp = minf(hp + dmg * ls, stats["max_hp"])

# ---------------------------------------------------------------------------
# Abilities
# ---------------------------------------------------------------------------
func _use_ability(ability_id: String) -> void:
	var ab: Dictionary = Data.ABILITIES.get(ability_id, {})
	if ab.is_empty():
		return
	if not ability_unlocked(ability_id):
		Game.notify("%s unlocks at level %d." % [ab["name"], int(ab["unlock_level"])], Color(0.8, 0.75, 0.7))
		AudioSys.play_sfx("error", 0.5)
		return
	if float(cooldowns.get(ability_id, 0.0)) > 0.0:
		AudioSys.play_sfx("error", 0.4)
		return
	if mp < float(ab.get("mana", 0.0)):
		Game.notify("Not enough mana for %s." % ab["name"], Color(0.6, 0.7, 0.95))
		return
	if stam < float(ab.get("stamina", 0.0)):
		Game.notify("Not enough stamina for %s." % ab["name"], Color(0.9, 0.7, 0.6))
		return
	mp -= float(ab.get("mana", 0.0))
	stam -= float(ab.get("stamina", 0.0))
	stam_regen_delay = 0.8
	# v2 tank parry: opening the stance does NOT start the cooldown —
	# only whiffing does. Land the parry and the skill stays ready.
	if str(ab.get("kind", "")) == "parry_stance":
		parry_stance = float(ab.get("buff_time", 1.6))
		parry_stance_id = ability_id
		AudioSys.play_sfx("block", 0.8, 1.2)
		Fx.burst(global_position + Vector3(0, 1.2, 0), Color(0.75, 0.85, 1.0), 8, 1.6)
		Game.notify("Parry stance — meet the blow!", Color(0.75, 0.85, 1.0))
		Game.stats_changed.emit()
		return
	cooldowns[ability_id] = float(ab.get("cooldown", 5.0))
	var rank: int = ability_rank(ability_id)
	var power: float = Rpg.ability_power(ability_id, rank)
	_dispatch_ability(ab, power)
	Game.stats_changed.emit()

func _spell_mult(ab: Dictionary) -> float:
	## Mage passive (Attunement): +20% damage on affinity-element spells.
	if class_id == "mage" and ab.has("element"):
		return 1.0 + float(passive_fx.get("affinity_dmg_mult", 0.0))
	return 1.0

func _enemies_in_radius(center: Vector3, radius: float) -> Array:
	var out: Array = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		if enemy.global_position.distance_to(center) <= radius + 0.8:
			out.append(enemy)
	return out

func _aim_point(max_range: float) -> Vector3:
	var from: Vector3 = global_position + Vector3(0, 1.4, 0)
	var dir: Vector3 = -camera.global_transform.basis.z
	if dir.y > -0.05:
		dir.y = -0.05
		dir = dir.normalized()
	var t: float = clampf((from.y - 0.5) / maxf(-dir.y, 0.05), 1.0, max_range)
	var point: Vector3 = from + dir * t
	if Game.world != null:
		point.y = maxf(Game.world.ground_height(point.x, point.z), 0.1)
	return point

func _dispatch_ability(ab: Dictionary, power: float) -> void:
	var kind: String = str(ab.get("kind", ""))
	var radius: float = float(ab.get("radius", 0.0))
	var buff_name: String = str(ab.get("buff", ""))
	var buff_time: float = float(ab.get("buff_time", 0.0))
	match kind:
		"melee_aoe":
			Fx.ring_telegraph(global_position, radius, 0.15, Color(1.0, 0.9, 0.6))
			AudioSys.play_sfx("swing", 1.0, 0.9)
			for enemy in _enemies_in_radius(global_position, radius):
				enemy.take_damage_from_player(stats["melee"] * power * _attack_buff_mult(), false, {})
			Fx.slash_arc(global_position, visual.rotation.y, Color(1.0, 0.9, 0.6), radius)
		"dash_strike":
			var dir: Vector3 = -visual.global_transform.basis.z
			dash_timer = 0.28
			dash_velocity = dir * (float(ab.get("range", 9.0)) / 0.28)
			iframes = maxf(iframes, 0.2)
			AudioSys.play_sfx("dodge", 0.9, 0.8)
			await get_tree().create_timer(0.22).timeout
			if not is_instance_valid(self) or dead:
				return
			for enemy in _enemies_in_radius(global_position + dir * 1.5, 2.0):
				enemy.take_damage_from_player(stats["melee"] * power * _attack_buff_mult(), false, {})
				enemy.call("apply_stun", 0.8)
				break
			Fx.burst(global_position + dir * 1.5, Color(1.0, 0.9, 0.7), 12, 3.0)
		"buff_attack":
			buffs["attack_up"] = {"time": buff_time, "power": power}
			AudioSys.play_sfx("taunt")
			Fx.burst(global_position + Vector3(0, 1.5, 0), Color(1.0, 0.6, 0.4), 16, 3.0)
			Game.notify("Attack power rises!", Color(1.0, 0.7, 0.5))
		"projectile_strong":
			var aim_dir2: Vector3 = -camera.global_transform.basis.z
			var p1: Node3D = Projectile.new()
			p1.position = global_position + Vector3(0, 1.4, 0) + aim_dir2 * 0.6
			get_parent().add_child(p1)
			p1.setup(true, stats["melee"] * power * _attack_buff_mult(), aim_dir2 * 34.0, {"gravity": 1.0, "color": Color(1.0, 0.9, 0.6), "lifetime": 3.0})
			AudioSys.play_sfx("arrow", 1.0, 0.85)
		"rain_aoe":
			var point: Vector3 = _aim_point(float(ab.get("range", 22.0)))
			Fx.ring_telegraph(point, radius, 0.5, Color(0.9, 0.85, 0.6))
			AudioSys.play_sfx("arrow", 0.9, 0.7)
			await get_tree().create_timer(0.5).timeout
			if not is_instance_valid(self) or dead:
				return
			for enemy in _enemies_in_radius(point, radius):
				enemy.take_damage_from_player(stats["melee"] * power * _attack_buff_mult(), false, {})
			Fx.burst(point, Color(0.9, 0.85, 0.6), 18, 4.5)
		"leap_back_slow":
			var back_dir: Vector3 = visual.global_transform.basis.z.normalized()
			dash_timer = 0.25
			dash_velocity = back_dir * (float(ab.get("range", 6.0)) / 0.25)
			iframes = maxf(iframes, 0.25)
			var trap_pos: Vector3 = global_position
			AudioSys.play_sfx("dodge", 0.8)
			await get_tree().create_timer(0.3).timeout
			if not is_instance_valid(self) or dead:
				return
			for enemy in _enemies_in_radius(trap_pos, radius):
				enemy.take_damage_from_player(stats["melee"] * power, false, {"slow_time": buff_time})
				enemy.call("apply_slow", buff_time)
			Fx.ring_telegraph(trap_pos, radius, 0.4, Color(0.7, 0.9, 0.6))
		"teleport_strike":
			var target: Node = null
			var best: float = float(ab.get("range", 12.0))
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(enemy) or not enemy.is_alive():
					continue
				var d: float = enemy.global_position.distance_to(global_position)
				if d < best:
					best = d
					target = enemy
			if target == null:
				Game.notify("No target in range for Shadow Strike.", Color(0.8, 0.75, 0.7))
				return
			var behind_pos: Vector3 = target.global_position + target.global_transform.basis.z.normalized() * -1.6
			if Game.world != null:
				behind_pos.y = Game.world.ground_height(behind_pos.x, behind_pos.z)
			Fx.burst(global_position + Vector3(0, 1, 0), Color(0.5, 0.3, 0.8), 10, 2.5)
			global_position = behind_pos
			iframes = maxf(iframes, 0.3)
			var dmg: float = stats["melee"] * power * float(stats["crit_mult"]) * _attack_buff_mult()
			target.take_damage_from_player(dmg, false, {})
			Fx.damage_number(target.global_position + Vector3(0, 2.6, 0), "SHADOW STRIKE", Color(0.8, 0.55, 1.0), true)
			Fx.burst(target.global_position + Vector3(0, 1, 0), Color(0.6, 0.4, 0.9), 12, 3.5)
			AudioSys.play_sfx("hit_crit", 0.9)
		"smoke_stealth":
			buffs["stealth"] = {"time": buff_time, "power": 0.0}
			for enemy in _enemies_in_radius(global_position, radius):
				enemy.call("apply_slow", 4.0)
			Fx.burst(global_position, Color(0.5, 0.5, 0.55), 22, 2.5)
			AudioSys.play_sfx("dodge", 0.8, 0.6)
			Game.notify("You vanish into smoke.", Color(0.75, 0.7, 0.85))
		"dot_strike":
			var did_hit: bool = false
			for enemy in _enemies_in_radius(global_position + (-visual.global_transform.basis.z * 1.5), 2.2):
				enemy.take_damage_from_player(stats["melee"] * power * _attack_buff_mult(), false, {"burn_time": buff_time})
				Fx.damage_number(enemy.global_position + Vector3(0, 2.4, 0), "VENOM", Color(0.5, 0.95, 0.5))
				did_hit = true
				break
			if not did_hit:
				Game.notify("Venom Blade needs a target in front of you.", Color(0.8, 0.75, 0.7))
			AudioSys.play_sfx("swing", 0.9, 1.2)
		"projectile_aoe":
			# fireball / water ball — colour and rider come from the ability def
			var aim_dir3: Vector3 = -camera.global_transform.basis.z
			var p2: Node3D = Projectile.new()
			p2.position = global_position + Vector3(0, 1.4, 0) + aim_dir3 * 0.6
			get_parent().add_child(p2)
			var p2_color: Color = ab.get("color", Color(1.0, 0.5, 0.2))
			var p2_opts: Dictionary = {"magic": true, "color": p2_color, "radius": float(ab.get("radius", 0.4)), "splash": radius, "lifetime": 3.0}
			if str(ab.get("element", "")) == "fire":
				p2_opts["burn_time"] = buff_time
			elif str(ab.get("element", "")) == "water":
				p2_opts["slow_time"] = buff_time
			p2.setup(true, stats["magic"] * power * _spell_mult(ab) * _attack_buff_mult(), aim_dir3 * 18.0, p2_opts)
			AudioSys.play_sfx(str(ab.get("sfx", "fireball")))
		"projectile_fast":
			# magic bullet — quick, cheap, straight
			var aim_dirf: Vector3 = -camera.global_transform.basis.z
			var pf: Node3D = Projectile.new()
			pf.position = global_position + Vector3(0, 1.5, 0) + aim_dirf * 0.5
			get_parent().add_child(pf)
			pf.setup(true, stats["magic"] * power * _spell_mult(ab) * _attack_buff_mult(), aim_dirf * 30.0, {"magic": true, "color": ab.get("color", Color(0.6, 0.75, 1.0)), "radius": 0.16, "lifetime": 2.2})
			AudioSys.play_sfx("zap", 0.7, 1.3)
		"projectile_gale":
			# wind gale — piercing gust that shoves a whole lane
			var aim_dirg: Vector3 = -camera.global_transform.basis.z
			var pg: Node3D = Projectile.new()
			pg.position = global_position + Vector3(0, 1.4, 0) + aim_dirg * 0.6
			get_parent().add_child(pg)
			pg.setup(true, stats["magic"] * power * _spell_mult(ab) * _attack_buff_mult(), aim_dirg * 22.0, {"magic": true, "color": ab.get("color", Color(0.75, 0.95, 0.95)), "radius": 0.5, "pierce": true, "knockback": 4.0, "lifetime": 2.5})
			AudioSys.play_sfx("frost", 0.9, 0.7)
		"magic_barrier":
			# mage magic barrier — swallows magic damage for its duration
			buffs["magic_barrier"] = {"time": buff_time, "power": power}
			Fx.burst(global_position + Vector3(0, 1.2, 0), ab.get("color", Color(0.6, 0.8, 1.0)), 18, 2.2)
			AudioSys.play_sfx("buff", 0.9, 1.2)
			Game.notify("Magic Barrier raised — spells break against it.", Color(0.6, 0.8, 1.0))
		"nova_root":
			# earth spikes — stun everything close, burst of stone
			Fx.ring_telegraph(global_position, radius, 0.25, ab.get("color", Color(0.72, 0.55, 0.3)))
			for enemy in _enemies_in_radius(global_position, radius):
				enemy.take_damage_from_player(stats["magic"] * power * _spell_mult(ab) * _attack_buff_mult(), true, {})
				enemy.call("apply_stun", buff_time)
			Fx.burst(global_position + Vector3(0, 0.5, 0), ab.get("color", Color(0.72, 0.55, 0.3)), 22, 4.0)
			AudioSys.play_sfx("block", 1.0, 0.6)
		"chain":
			var candidates: Array = _enemies_in_radius(global_position, float(ab.get("range", 14.0)))
			candidates.sort_custom(func(a, b) -> bool:
				return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
			var hits: int = 0
			for enemy in candidates:
				if hits >= 4:
					break
				enemy.take_damage_from_player(stats["magic"] * power * _attack_buff_mult(), true, {})
				Fx.burst(enemy.global_position + Vector3(0, 1.2, 0), Color(0.7, 0.8, 1.0), 10, 3.0)
				hits += 1
			AudioSys.play_sfx("zap")
			if hits > 0:
				Game.notify("Lightning arcs through %d foes." % hits, Color(0.7, 0.8, 1.0))
		"taunt_buff":
			for enemy in _enemies_in_radius(global_position, radius):
				enemy.call("apply_taunt")
			buffs["defense_up"] = {"time": buff_time, "power": 0.45 + power}
			AudioSys.play_sfx("taunt")
			Fx.burst(global_position + Vector3(0, 1.5, 0), Color(1.0, 0.8, 0.4), 14, 3.0)
			Game.notify("Enemies turn toward you!", Color(1.0, 0.8, 0.5))
		"melee_stun":
			var stunned: bool = false
			for enemy in _enemies_in_radius(global_position + (-visual.global_transform.basis.z * 1.4), 2.2):
				enemy.take_damage_from_player(stats["melee"] * power * _attack_buff_mult(), false, {})
				enemy.call("apply_stun", buff_time)
				stunned = true
				break
			if stunned:
				AudioSys.play_sfx("block", 1.0, 0.7)
				Fx.burst(global_position + (-visual.global_transform.basis.z * 1.4), Color(1.0, 0.9, 0.6), 10, 3.0)
			else:
				Game.notify("Shield Bash needs a target in front of you.", Color(0.8, 0.75, 0.7))
		"buff_defense_heal":
			buffs["defense_up"] = {"time": buff_time, "power": 0.5 + power}
			hp = minf(hp + stats["max_hp"] * 0.15, stats["max_hp"])
			AudioSys.play_sfx("buff")
			Fx.burst(global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.5), 16, 2.5)
			Game.notify("Fortified. Wounds close, shield holds.", Color(1.0, 0.85, 0.55))
		"heal_self":
			var amount: float = (stats["max_hp"] * power + stats["magic"] * 0.5) * (1.0 + float(passive_fx.get("heal_mult", 0.0)))
			hp = minf(hp + amount, stats["max_hp"])
			Fx.damage_number(global_position + Vector3(0, 2.2, 0), "+%d" % int(amount), Color(0.5, 1.0, 0.6), true)
			Fx.burst(global_position + Vector3(0, 1.2, 0), Color(0.6, 1.0, 0.7), 16, 2.5)
			AudioSys.play_sfx("heal")
		"projectile_holy":
			var aim_dir4: Vector3 = -camera.global_transform.basis.z
			var p3: Node3D = Projectile.new()
			p3.position = global_position + Vector3(0, 1.4, 0) + aim_dir4 * 0.6
			get_parent().add_child(p3)
			p3.setup(true, stats["magic"] * power * _attack_buff_mult(), aim_dir4 * 24.0, {"magic": true, "color": Color(1.0, 0.92, 0.6), "lifetime": 3.0})
			AudioSys.play_sfx("heal", 0.9, 1.4)
		"buff_regen_attack":
			buffs["regen"] = {"time": buff_time, "power": power}
			buffs["attack_up"] = {"time": buff_time, "power": 0.2}
			AudioSys.play_sfx("heal", 1.0, 1.1)
			Fx.burst(global_position + Vector3(0, 1.2, 0), Color(1.0, 0.95, 0.6), 18, 2.5)
			Game.notify("Blessed: health regenerates, strikes strengthen.", Color(1.0, 0.95, 0.65))
		_:
			push_error("player: unknown ability kind '%s'" % kind)

# ---------------------------------------------------------------------------
# Damage intake
# ---------------------------------------------------------------------------
func take_damage_from_enemy(damage: float, is_magic: bool) -> Dictionary:
	var result: Dictionary = {"parried": false, "blocked": false, "dodged": false, "damage": 0.0}
	if dead or iframes > 0.0:
		result["dodged"] = true
		return result
	if randf() < float(stats.get("dodge", 0.0)):
		result["dodged"] = true
		Fx.damage_number(global_position + Vector3(0, 2.2, 0), "DODGE", Color(0.7, 0.9, 1.0))
		return result
	# v2 tank parry stance: land it and the skill stays ready (no cooldown)
	if parry_stance > 0.0:
		result["parried"] = true
		parry_stance = 0.0
		stam = minf(stam + 15.0, stats["max_stam"])
		Fx.damage_number(global_position + Vector3(0, 2.2, 0), "PERFECT PARRY!", Color(1.0, 0.9, 0.5), true)
		AudioSys.play_sfx("parry")
		Game.notify("Perfect parry! The skill stays ready.", Color(1.0, 0.9, 0.5))
		return result
	if parry_window > 0.0:
		result["parried"] = true
		stam = minf(stam + 10.0, stats["max_stam"])
		Fx.damage_number(global_position + Vector3(0, 2.2, 0), "PARRY!", Color(1.0, 0.9, 0.5), true)
		AudioSys.play_sfx("parry")
		parry_window = 0.0
		return result
	var dmg: float = damage
	if is_magic and buffs.has("magic_barrier"):
		# mage magic barrier swallows spell damage outright while it holds
		result["blocked"] = true
		Fx.damage_number(global_position + Vector3(0, 2.2, 0), "ABSORBED", Color(0.6, 0.8, 1.0), true)
		AudioSys.play_sfx("block", 0.7, 1.4)
		return result
	if is_magic:
		var resist: float = (float(stats.get("resist_fire", 0.0)) + float(stats.get("resist_ice", 0.0)) + float(stats.get("resist_lightning", 0.0))) / 3.0
		dmg *= (1.0 - resist)
	else:
		dmg = maxf(dmg - float(stats.get("def", 0.0)) * 0.5, dmg * 0.15)
	var def_buff: float = _buff_power("defense_up")
	if def_buff > 0.0:
		dmg *= (1.0 - clampf(def_buff, 0.0, 0.75))
	if blocking:
		result["blocked"] = true
		if stam >= 12.0:
			dmg = Rpg.apply_block(dmg, true, false)
			stam -= 12.0
			stam_regen_delay = 1.0
			AudioSys.play_sfx("block")
			Fx.damage_number(global_position + Vector3(0, 2.2, 0), "BLOCK", Color(0.8, 0.85, 0.95))
		else:
			# guard broken
			stam = 0.0
			blocking = false
			Game.notify("Guard broken!", Color(1.0, 0.6, 0.5))
			AudioSys.play_sfx("error", 0.8)
	hp -= dmg
	since_last_damage = 0.0
	stam_regen_delay = maxf(stam_regen_delay, 0.6)
	result["damage"] = dmg
	Fx.damage_number(global_position + Vector3(0, 1.9, 0), "-%d" % int(round(dmg)), Color(1.0, 0.5, 0.45))
	AudioSys.play_sfx("player_hurt")
	Game.stats_changed.emit()
	if hp <= 0.0:
		_die()
	return result

func _die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	AudioSys.play_sfx("player_death")
	if visual != null:
		var tween: Tween = create_tween()
		tween.tween_property(visual, "rotation:x", PI / 2.0, 0.6)
	Game.on_player_died()

func respawn_at(pos: Vector3) -> void:
	dead = false
	if visual != null:
		visual.rotation.x = 0.0
	var target: Vector3 = pos
	if Game.world != null:
		target = Game.world.dry_spawn_near(pos)
	global_position = target + Vector3(0, 0.2, 0)
	recompute_stats()
	hp = stats["max_hp"]
	mp = stats["max_mp"]
	stam = stats["max_stam"]
	buffs.clear()
	iframes = 2.0
	since_last_damage = 99.0
	Game.stats_changed.emit()

# ---------------------------------------------------------------------------
# Interaction
# ---------------------------------------------------------------------------
func _scan_interactables() -> void:
	var best: Node = null
	var best_dist: float = 3.2
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(node):
			continue
		if node.has_method("get_prompt") and node.get_prompt() == "":
			continue
		var d: float = node.global_position.distance_to(global_position)
		if d < best_dist:
			best_dist = d
			best = node
	for npc in get_tree().get_nodes_in_group("npc"):
		if not is_instance_valid(npc):
			continue
		var d2: float = npc.global_position.distance_to(global_position)
		if d2 < best_dist:
			best_dist = d2
			best = npc
	if interact_target != best:
		if interact_target != null and is_instance_valid(interact_target) and interact_target.has_method("set_highlight"):
			interact_target.set_highlight(false)
		interact_target = best
		if interact_target != null and interact_target.has_method("set_highlight"):
			interact_target.set_highlight(true)

func current_prompt() -> String:
	if interact_target != null and is_instance_valid(interact_target) and interact_target.has_method("get_prompt"):
		return interact_target.get_prompt()
	return ""

func try_interact() -> void:
	if interact_target != null and is_instance_valid(interact_target) and interact_target.has_method("interact"):
		interact_target.interact(self)

# ---------------------------------------------------------------------------
# Save state
# ---------------------------------------------------------------------------
func serialize_state() -> Dictionary:
	return {
		"level": level, "xp": xp,
		"allocated": allocated.duplicate(),
		"ability_ranks": ability_ranks.duplicate(),
		"hp": hp, "mp": mp, "stam": stam,
		"unarmed": unarmed,
		"pos": [global_position.x, global_position.y, global_position.z],
	}

func apply_loaded_state(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 1)), 1, Data.LEVEL_CAP)
	xp = maxi(int(d.get("xp", 0)), 0)
	allocated = {}
	var alloc = d.get("allocated", {})
	if alloc is Dictionary:
		for k in alloc:
			allocated[str(k)] = int(alloc[k])
	ability_ranks = {}
	var ranks = d.get("ability_ranks", {})
	if ranks is Dictionary:
		for k in ranks:
			ability_ranks[str(k)] = int(ranks[k])
	recompute_stats()
	hp = clampf(float(d.get("hp", stats["max_hp"])), 1.0, stats["max_hp"])
	mp = clampf(float(d.get("mp", stats["max_mp"])), 0.0, stats["max_mp"])
	stam = clampf(float(d.get("stam", stats["max_stam"])), 0.0, stats["max_stam"])
	unarmed = bool(d.get("unarmed", false))
	rebuild_viewmodel()
	var pos = d.get("pos", null)
	if pos is Array and pos.size() == 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))

func facing_yaw() -> float:
	return cam_yaw
