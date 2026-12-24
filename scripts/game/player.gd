extends CharacterBody3D
## The player — FIRST PERSON (v2 rules) on v3 art. A fully articulated,
## animated body (male or female build, chosen at creation): arms swing when
## you punch, your blade arcs through the frame, the bowstring draws. Every
## class can stow their weapon and fight hand to hand (jab-jab-cross-hook).
## 3 active skills + 1 passive per class, mage affinity magic, tank parry
## stance (perfect parry keeps the skill ready; a whiff puts it on cooldown).
## Also owns the world-side A-pose mannequin the Status window displays.

const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")
const Decor = preload("res://scripts/game/decor.gd")
const Fx = preload("res://scripts/game/fx.gd")
const Projectile = preload("res://scripts/game/projectile.gd")
const Rig = preload("res://scripts/game/rig.gd")
const Appearances = preload("res://scripts/game/appearances.gd")
const MeshKit = preload("res://scripts/game/meshkit.gd")
const Materials = preload("res://scripts/game/materials.gd")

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

# --- appearance (v3) -------------------------------------------------------
var gender: String = "male"
var skin_tone: int = 1
var hair_color_i: int = 0
var hair_style: String = "short"

# --- runtime state ---------------------------------------------------------
var buffs: Dictionary = {}           # name -> {time, power}
var cooldowns: Dictionary = {}       # ability_id -> seconds left
var combo_index: int = 0
var combo_reset: float = 0.0
var unarmed: bool = false            # stowed weapon, fists out (any class)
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
var visual: Node3D = null            # the articulated body (seen in mirrors/menus)
var body_rig: Node3D = null          # rig.humanoid instance
var weapon_holder: Node3D = null
var viewmodel: Node3D = null         # FP hands / weapon, child of the camera
var vm_weapon: Node3D = null
var vm_arm_r: Node3D = null          # FP right arm pivot (swings!)
var vm_arm_l: Node3D = null          # FP left arm pivot (guard / bow hand)
var _meshes: Array = []

# FP animation state
var _fp_anim_t: float = -1.0         # >=0 while a swing/punch/cast plays
var _fp_anim_kind: String = "slash"
var _fp_anim_speed: float = 2.4
var _fp_block_blend: float = 0.0
var _fp_draw_t: float = -1.0         # weapon stow/draw flourish
var _fp_sway: Vector2 = Vector2.ZERO
var _fp_sway_target: Vector2 = Vector2.ZERO
var _land_dip: float = 0.0
var _was_on_floor: bool = true

# status-window mannequin (world space, shown while Status is open)
var preview_anchor: Node3D = null
var preview_camera: Camera3D = null

const GRAVITY: float = 22.0
const VM_POS: Vector3 = Vector3(0.31, -0.26, -0.5)

func _ready() -> void:
	add_to_group("player")
	_build_collision()
	_build_visual_root()
	_build_camera()

func _build_visual_root() -> void:
	## The articulated body lives under this pivot (rebuilt on class/gear change).
	visual = Node3D.new()
	visual.name = "BodyVisual"
	add_child(visual)
	weapon_holder = Node3D.new()
	visual.add_child(weapon_holder)

func initialize(p_class_id: String, p_allocated: Dictionary = {}, p_level: int = 1, p_xp: int = 0, p_ranks: Dictionary = {}) -> void:
	class_id = p_class_id
	level = clampi(p_level, 1, Data.LEVEL_CAP)
	xp = maxi(p_xp, 0)
	allocated = p_allocated.duplicate()
	ability_ranks = p_ranks.duplicate()
	_appearance_from_profile()
	recompute_stats()
	hp = stats["max_hp"]
	mp = stats["max_mp"]
	stam = stats["max_stam"]

func _appearance_from_profile() -> void:
	## v3: body shape follows the creation choices (male/female, skin, hair).
	if Game == null or not ("profile" in Game):
		return
	var prof: Dictionary = Game.profile
	gender = "female" if str(prof.get("gender", "male")) == "female" else "male"
	skin_tone = clampi(int(prof.get("skin", 1)), 0, Appearances.SKIN_TONES.size() - 1)
	hair_color_i = clampi(int(prof.get("hair_color", 0)), 0, Appearances.HAIR_COLORS.size() - 1)
	var styles: Array = Appearances.HAIR_STYLES_MALE if gender == "male" else Appearances.HAIR_STYLES_FEMALE
	hair_style = str(prof.get("hair_style", str(styles[0])))
	if not styles.has(hair_style):
		hair_style = str(styles[0])

func _build_collision() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	col.shape = capsule
	col.position = Vector3(0, 0.9, 0)
	add_child(col)

# ---------------------------------------------------------------------------
# Visuals — v3 rigged body + animated first-person arms
# ---------------------------------------------------------------------------
func appearance_cfg() -> Dictionary:
	return Appearances.player_cfg(gender, skin_tone, hair_color_i, hair_style, class_id)

func rebuild_visual() -> void:
	## (Re)build the rigged body to reflect class, equipment and appearance.
	if visual == null:
		_build_visual_root()
	for child in visual.get_children():
		child.queue_free()
	_meshes.clear()
	var cfg: Dictionary = appearance_cfg()
	# armor tier lightens/brightens the class colours
	var armor_id: String = ""
	if Game.inventory != null:
		armor_id = Game.inventory.equipped_item("armor")
	if armor_id != "":
		var tier: int = int(Data.ITEMS.get(armor_id, {}).get("tier", 1))
		var tc: Color = cfg.get("torso_color", Color(0.6, 0.6, 0.65))
		cfg["torso_color"] = tc.lerp(Color(0.95, 0.93, 0.88), 0.08 * float(tier))
	body_rig = Rig.humanoid(cfg)
	visual.add_child(body_rig)
	weapon_holder = Node3D.new()
	visual.add_child(weapon_holder)
	# grip sits in the right hand when seen from outside (mirrors, shadow)
	_attach_body_weapon()
	visual.visible = false  # first person — the body never blocks the lens
	rebuild_viewmodel()

func _attach_body_weapon() -> void:
	if weapon_holder == null or body_rig == null:
		return
	for child in weapon_holder.get_children():
		child.queue_free()
	var kind: String = _current_weapon_kind()
	if kind == "" or unarmed:
		return
	var w: Node3D = Rig.weapon(kind, _current_weapon_tier(), _current_weapon_tint())
	var hand: Node3D = body_rig.find_child("hand_r", true, false) as Node3D
	if hand != null:
		weapon_holder.position = Vector3.ZERO
		hand.add_child(w)
		w.position = Vector3(0, -0.03, 0.02)
		w.rotation_degrees = Vector3(-90, 0, 0)
	else:
		weapon_holder.add_child(w)

func _current_weapon_kind() -> String:
	## Equipped weapon decides the model; class default as fallback.
	var weapon_id: String = ""
	if Game.inventory != null and Data.ITEMS.has(Game.inventory.equipped_item("weapon")):
		weapon_id = Game.inventory.equipped_item("weapon")
	if weapon_id != "":
		var def: Dictionary = Data.ITEMS.get(weapon_id, {})
		var wname: String = str(def.get("name", ""))
		if "Bow" in wname:
			return "bow"
		if "Dagger" in wname:
			return "daggers"
		if "Staff" in wname and "Holy" in wname:
			return "holy_staff"
		if "Staff" in wname:
			return "staff"
		if "Mace" in wname:
			return "mace"
		var wkind: String = str(Data.CLASSES.get(class_id, {}).get("weapon_kind", "sword"))
		if wkind == "sword" and ("Knight" in wname or "Great" in wname or "blade" in wname.to_lower()):
			return "greatsword"
		return wkind
	return str(Data.CLASSES.get(class_id, {}).get("weapon_kind", "sword"))

func _current_weapon_tier() -> int:
	if Game.inventory == null:
		return 1
	var wid: String = Game.inventory.equipped_item("weapon")
	if wid == "":
		return 1
	return int(Data.ITEMS.get(wid, {}).get("tier", 1))

func _current_weapon_tint() -> Color:
	var tier: int = _current_weapon_tier()
	return [Color(0.72, 0.72, 0.78), Color(0.85, 0.82, 0.7), Color(0.6, 0.72, 0.95)][clampi(tier - 1, 0, 2)]

func _build_camera() -> void:
	# FIRST PERSON — the camera is the player's eyes.
	camera = Camera3D.new()
	camera.fov = 76.0
	camera.near = 0.06
	camera.far = 300.0
	camera.position = Vector3(0, 1.62, 0)
	add_child(camera)
	camera.make_current()
	_build_viewmodel()

func _skin_color() -> Color:
	return Appearances.SKIN_TONES[clampi(skin_tone, 0, Appearances.SKIN_TONES.size() - 1)]

func _sleeve_color() -> Color:
	var look: Dictionary = Appearances.CLASS_LOOKS.get(class_id, {})
	var base: Color = look.get("torso_color", Color(0.5, 0.5, 0.55))
	if bool(look.get("bare", false)) or class_id == "assassin":
		return base
	return base.darkened(0.06)

func _make_fp_arm(side: float, skin: Color) -> Node3D:
	## One first-person forearm: sleeve → bracer → fist. Pivot at the elbow.
	var pivot: Node3D = Node3D.new()
	var sleeve_len: float = 0.3
	var mat_sleeve: Material = Materials.character("linen", _sleeve_color(), 0.0, 1.1, 3.0)
	var mat_skin: Material = Materials.character("linen", skin, 0.0, 1.3, 3.0)
	var bracer_col: Color = Appearances.CLASS_LOOKS.get(class_id, {}).get("bracers", Color(0.32, 0.24, 0.16))
	var mat_bracer: Material = Materials.character("leather", bracer_col, 0.0, 1.0, 3.0)
	if not MeshKit.headless():
		var upper: MeshInstance3D = MeshInstance3D.new()
		upper.mesh = MeshKit.lathe([Vector2(0.062, 0.0), Vector2(0.056, -sleeve_len * 0.5), Vector2(0.05, -sleeve_len)], 9)
		upper.material_override = mat_sleeve
		pivot.add_child(upper)
		var bracer: MeshInstance3D = MeshInstance3D.new()
		bracer.mesh = MeshKit.lathe([Vector2(0.058, -sleeve_len * 0.45), Vector2(0.052, -sleeve_len * 0.95)], 9)
		bracer.material_override = mat_bracer
		pivot.add_child(bracer)
		var wrist: MeshInstance3D = MeshInstance3D.new()
		wrist.mesh = MeshKit.lathe([Vector2(0.045, -sleeve_len), Vector2(0.048, -sleeve_len - 0.05)], 8)
		wrist.material_override = mat_skin
		pivot.add_child(wrist)
		# fist: knuckles read as a proper closed hand
		var fist: MeshInstance3D = MeshInstance3D.new()
		fist.mesh = MeshKit.box_mesh(Vector3(0.105, 0.115, 0.125))
		fist.material_override = mat_skin
		fist.position = Vector3(0, -sleeve_len - 0.11, 0.01)
		fist.rotation_degrees = Vector3(6, 0, 0)
		pivot.add_child(fist)
		var thumb: MeshInstance3D = MeshInstance3D.new()
		thumb.mesh = MeshKit.box_mesh(Vector3(0.035, 0.08, 0.05))
		thumb.material_override = mat_skin
		thumb.position = Vector3(side * 0.062, -sleeve_len - 0.09, 0.02)
		thumb.rotation_degrees = Vector3(0, 0, side * 18)
		pivot.add_child(thumb)
	return pivot

func _build_viewmodel() -> void:
	## v3 first-person: two real forearms with fists; the weapon grows out of
	## the right hand. Both arms animate (punch combos, swings, draws).
	viewmodel = Node3D.new()
	viewmodel.position = VM_POS
	camera.add_child(viewmodel)
	rebuild_viewmodel()

func rebuild_viewmodel() -> void:
	if viewmodel == null:
		return
	for child in viewmodel.get_children():
		child.queue_free()
	var skin: Color = _skin_color()
	vm_arm_r = _make_fp_arm(1.0, skin)
	vm_arm_l = _make_fp_arm(-1.0, skin)
	# right arm: low guard stance, angled in from the right edge
	vm_arm_r.position = Vector3(0.06, -0.06, 0.1)
	vm_arm_r.rotation_degrees = Vector3(-72, 6, 14)
	viewmodel.add_child(vm_arm_r)
	# left arm: guard position across the lower frame
	vm_arm_l.position = Vector3(-0.34, -0.13, 0.16)
	vm_arm_l.rotation_degrees = Vector3(-68, 24, -22)
	viewmodel.add_child(vm_arm_l)
	vm_weapon = Node3D.new()
	var grip_y: float = -0.42   # where the fist is along the arm
	vm_weapon.position = Vector3(0, grip_y, 0.02)
	vm_weapon.rotation_degrees = Vector3(96, 0, 0)
	vm_arm_r.add_child(vm_weapon)
	var show_weapon: bool = not unarmed
	vm_weapon.visible = show_weapon
	# left fist hides when a two-handed fantasy is implied (bow/staff) — else stays guarding
	if not show_weapon:
		return
	var kind: String = _current_weapon_kind()
	var w: Node3D = Rig.weapon(kind, _current_weapon_tier(), _current_weapon_tint())
	w.name = "fp_weapon"
	vm_weapon.add_child(w)
	# orient per weapon so the blade/staff rises through the frame
	match kind:
		"sword", "greatsword", "daggers":
			vm_weapon.rotation_degrees = Vector3(112, 8, -10)
		"mace", "axe":
			vm_weapon.rotation_degrees = Vector3(108, 6, -8)
		"bow":
			vm_weapon.rotation_degrees = Vector3(180, 0, 0)
		"staff", "holy_staff":
			vm_weapon.rotation_degrees = Vector3(14, 0, -6)

func _fp_play(kind: String, duration: float) -> void:
	_fp_anim_t = 0.0
	_fp_anim_kind = kind
	_fp_anim_speed = 1.0 / maxf(duration, 0.08)

func _viewmodel_kick(strength: float = 1.0) -> void:
	## Legacy entry point — now plays a proper arm animation.
	if unarmed:
		_fp_play("jab", 0.26 / maxf(strength, 0.5))
	else:
		var kind: String = _current_weapon_kind()
		match kind:
			"bow":
				_fp_play("bow", 0.4)
			"staff", "holy_staff":
				_fp_play("cast", 0.34)
			_:
				_fp_play("slash" if strength < 1.5 else "smash", 0.3 / maxf(strength * 0.8, 0.5))

func _animate_viewmodel(delta: float, moving: bool) -> void:
	if viewmodel == null or vm_arm_r == null or vm_arm_l == null:
		return
	# ---- idle sway from mouse look (weapon lags behind turns)
	_fp_sway = _fp_sway.lerp(_fp_sway_target, minf(delta * 8.0, 1.0))
	_fp_sway_target = _fp_sway_target.lerp(Vector2.ZERO, minf(delta * 3.0, 1.0))
	var bob_t: float = _vm_bob_t
	var bob_y: float = absf(sin(bob_t)) * (0.022 if moving else 0.0)
	var breathe: float = sin(Time.get_ticks_msec() * 0.0021) * 0.004
	# ---- landing dip
	_land_dip = maxf(_land_dip - delta * 0.5, 0.0)
	# ---- base pose
	var base_r: Vector3 = Vector3(0.06, -0.06 + bob_y + breathe, 0.1)
	var base_l: Vector3 = Vector3(-0.34, -0.13 + bob_y * 0.8 + breathe, 0.16)
	var rot_r: Vector3 = Vector3(-72, 6, 14)
	var rot_l: Vector3 = Vector3(-68, 24, -22)
	# stealth lowers the guard
	if buffs.has("stealth") or crouching:
		base_r.y -= 0.05
		base_l.y -= 0.05
	# block/parry raises the left forearm across the face
	_fp_block_blend = lerpf(_fp_block_blend, 1.0 if (blocking or parry_stance > 0.0) else 0.0, minf(delta * 12.0, 1.0))
	if _fp_block_blend > 0.01:
		base_l = base_l.lerp(Vector3(-0.16, 0.06, 0.02), _fp_block_blend)
		rot_l = rot_l.lerp(Vector3(-30, 65, -60), _fp_block_blend)
		base_r.y -= 0.04 * _fp_block_blend
	# attack animation overlays
	if _fp_anim_t >= 0.0:
		_fp_anim_t += delta * _fp_anim_speed
		if _fp_anim_t >= 1.0:
			_fp_anim_t = -1.0
	if _fp_anim_t >= 0.0:
		var t: float = _fp_anim_t
		var wind: float = clampf(t * 2.4, 0.0, 1.0)
		var strike: float = clampf((t - 0.3) * 3.4, 0.0, 1.0)
		var settle: float = clampf((t - 0.7) * 3.4, 0.0, 1.0)
		match _fp_anim_kind:
			"jab":
				# right fist snaps forward, twists, returns
				var jab: float = sin(clampf(t * 1.35, 0.0, 1.0) * PI)
				base_r += Vector3(-0.1, 0.16, -0.3) * jab
				rot_r += Vector3(35, -18, -8) * jab
				# left fist tucks to guard the chin
				base_l += Vector3(0.06, 0.05, 0.02) * jab
			"hook":
				var hook: float = sin(clampf(t * 1.25, 0.0, 1.0) * PI)
				base_r += Vector3(-0.32, 0.2, -0.24) * hook
				rot_r += Vector3(20, -55, -30) * hook
				base_l += Vector3(0.08, 0.06, 0.0) * hook
			"uppercut":
				var up: float = sin(clampf(t * 1.3, 0.0, 1.0) * PI)
				base_r += Vector3(-0.08, 0.34, -0.2) * up
				rot_r += Vector3(60, -8, 10) * up
			"haymaker":
				var hw: float = sin(clampf(t * 1.2, 0.0, 1.0) * PI)
				base_r += Vector3(-0.3, 0.26, -0.34) * hw
				rot_r += Vector3(30, -70, -25) * hw
				base_l += Vector3(0.12, 0.08, 0.02) * hw
			"slash":
				# diagonal cut: wind up right-high, sweep down-left
				base_r += Vector3(0.1, 0.1, 0.06) * wind
				base_r += Vector3(-0.34, -0.14, -0.24) * strike
				rot_r += Vector3(-30, 22, 16) * wind
				rot_r += Vector3(58, -34, -44) * strike
				base_r += Vector3(0.24, 0.04, 0.1) * settle
				rot_r += Vector3(-28, 12, 28) * settle
			"smash":
				base_r += Vector3(0.04, 0.3, 0.1) * wind
				base_r += Vector3(-0.3, -0.3, -0.22) * strike
				rot_r += Vector3(-66, 0, 0) * wind
				rot_r += Vector3(96, -20, -30) * strike
			"stab":
				base_r += Vector3(0.06, 0.02, 0.08) * wind
				base_r += Vector3(-0.16, 0.1, -0.42) * strike
				rot_r += Vector3(18, -10, 0) * strike
			"cast":
				var push: float = sin(clampf(t * 1.2, 0.0, 1.0) * PI)
				base_r += Vector3(-0.1, 0.2, -0.3) * push
				base_l += Vector3(0.14, 0.16, -0.26) * push
				rot_r += Vector3(40, -20, 0) * push
				rot_l += Vector3(40, 20, 0) * push
			"bow":
				# draw: left arm extends, right pulls back to the cheek, then loose
				var draw: float = wind * (1.0 - strike)
				base_l += Vector3(0.1, 0.14, -0.2) * draw
				rot_l += Vector3(30, -40, 10) * draw
				base_r += Vector3(0.14, 0.18, 0.12) * draw + Vector3(-0.06, 0.06, -0.06) * strike
				rot_r += Vector3(24, -30, -14) * draw
	# draw/stow flourish (weapon rising or falling out of frame)
	if _fp_draw_t >= 0.0:
		_fp_draw_t += delta * 3.2
		if _fp_draw_t >= 1.0:
			_fp_draw_t = -1.0
		else:
			var f: float = sin(_fp_draw_t * PI)
			base_r += Vector3(0.06, -0.22, 0.08) * f
			rot_r += Vector3(40, 0, 20) * f
	vm_arm_r.position = vm_arm_r.position.lerp(base_r, minf(delta * 22.0, 1.0))
	vm_arm_l.position = vm_arm_l.position.lerp(base_l, minf(delta * 22.0, 1.0))
	vm_arm_r.rotation_degrees = vm_arm_r.rotation_degrees.lerp(rot_r, minf(delta * 22.0, 1.0))
	vm_arm_l.rotation_degrees = vm_arm_l.rotation_degrees.lerp(rot_l, minf(delta * 22.0, 1.0))
	viewmodel.position = Vector3(VM_POS.x + _fp_sway.x * 0.03, VM_POS.y + bob_y - _land_dip + breathe, VM_POS.z)
	viewmodel.rotation = Vector3(-_fp_sway.y * 0.05, _fp_sway.x * 0.04, 0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Game.is_gameplay_input_allowed():
		var mm: InputEventMouseMotion = event
		var sens: float = 0.0015 + float(Game.settings.get("mouse_sens", 0.5)) * 0.0035
		cam_yaw -= mm.relative.x * sens
		cam_pitch = clampf(cam_pitch - mm.relative.y * sens, -1.35, 1.35)
		_fp_sway_target = Vector2(clampf(-mm.relative.x * 0.004, -1.0, 1.0), clampf(-mm.relative.y * 0.004, -1.0, 1.0))
	_update_camera()

func _update_camera() -> void:
	## first person: the camera sits at the eyes and rotates with the mouse.
	if camera == null:
		return
	var eye_height: float = 1.62 if gender == "male" else 1.52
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

func _process(delta: float) -> void:
	_update_camera()
	var moving: bool = velocity.length() > 0.6 and is_on_floor() and not swimming
	if moving:
		_vm_bob_t += delta * (11.0 if sprinting else 7.0)
	_animate_viewmodel(delta, moving)
	if visual != null:
		visual.rotation.y = cam_yaw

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
	## ANY class can stow their weapon and fight hand to hand.
	unarmed = not unarmed
	rebuild_viewmodel()
	_attach_body_weapon()
	_fp_draw_t = 0.0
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
		vy = clampf((-0.35 - global_position.y) * 4.0, -3.0, 3.0)
	# jump
	if input_allowed and Input.is_action_just_pressed("jump") and is_on_floor() and not swimming:
		velocity.y = 7.5
		AudioSys.play_sfx("jump", 0.6)
	vy = velocity.y if (input_allowed and Input.is_action_just_pressed("jump") and is_on_floor() and not swimming) else vy
	var on_floor_now: bool = is_on_floor()
	velocity = Vector3(horizontal.x, vy if not on_floor_now else maxf(vy, -1.0), horizontal.z)
	if on_floor_now and velocity.y < 0.0:
		velocity.y = -0.5
	move_and_slide()
	# landing dip for the FP camera
	if is_on_floor() and not _was_on_floor and velocity.y <= 0.1:
		_land_dip = 0.06
	_was_on_floor = is_on_floor()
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
			_step_timer = 0.3 if sprinting else 0.46
			AudioSys.play_sfx("footstep", 0.5, randf_range(0.85, 1.15))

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
	# stow / draw weapon — every class can choose fists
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
				_fp_play("cast", 0.4)
				Game.stats_changed.emit()
			return
	Game.notify("Nothing usable in that slot.", Color(0.9, 0.7, 0.6))
	AudioSys.play_sfx("error", 0.6)

func _apply_heal(heal: Dictionary) -> void:
	## healed by a potion / food item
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
	## hand-to-hand: jab, jab, cross, hook — fast fists, short reach.
	## Works for EVERY class.
	var attrs_now: Dictionary = display_attrs()
	if heavy:
		if stam < 12.0:
			Game.notify("Not enough stamina for a haymaker.", Color(0.9, 0.7, 0.6))
			return
		stam -= 12.0
		stam_regen_delay = 0.7
		heavy_timer = 0.6
		_fp_play("haymaker", 0.42)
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
	# v3: real boxing animation — left jab, right jab, straight cross, big hook
	match combo_index:
		0:
			_fp_play("jab", 0.24)
		1:
			_fp_play("jab", 0.22)
		2:
			_fp_play("jab", 0.26)
		3:
			_fp_play("hook", 0.34)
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
	# v3: alternating real swings — cut, backhand, thrust
	match combo_index:
		0:
			_fp_play("slash", 0.3)
		1:
			_fp_play("slash", 0.28)
		2:
			_fp_play("stab", 0.3)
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
	_fp_play("smash", 0.5)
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
	var weapon_kind: String = _current_weapon_kind()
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
	if is_magic_user:
		_fp_play("cast", 0.4 if heavy else 0.3)
	elif weapon_kind == "bow":
		_fp_play("bow", 0.5 if heavy else 0.38)
	else:
		_fp_play("slash", 0.3)
	var damage_stat: float = stats["magic"] if is_magic_user else stats["melee"]
	var dmg: float = damage_stat * (1.8 if heavy else 1.0) * _attack_buff_mult()
	var from: Vector3 = global_position + Vector3(0, 1.4, 0)
	var aim_dir: Vector3 = -camera.global_transform.basis.z
	var opts: Dictionary = {"lifetime": 2.5}
	var speed: float = 26.0
	if is_magic_user:
		mp -= 8.0 if heavy else 3.0
		opts["magic"] = true
		var spell_color: Color = Color(0.55, 0.7, 1.0) if class_id == "mage" else Color(1.0, 0.9, 0.55)
		if class_id == "mage" and Game.affinity != "":
			spell_color = Data.AFFINITIES.get(Game.affinity, {}).get("color", spell_color)
		opts["color"] = spell_color
		opts["radius"] = 0.22
		speed = 20.0
		AudioSys.play_sfx("zap" if heavy else "frost", 0.6)
		Fx.burst(from + aim_dir * 0.5, spell_color, 6, 1.5)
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
		_fp_play("cast", 0.35)
		Fx.burst(global_position + Vector3(0, 1.2, 0), Color(0.75, 0.85, 1.0), 8, 1.6)
		Game.notify("Parry stance — meet the blow!", Color(0.75, 0.85, 1.0))
		Game.stats_changed.emit()
		return
	cooldowns[ability_id] = float(ab.get("cooldown", 5.0))
	var rank: int = ability_rank(ability_id)
	var power: float = Rpg.ability_power(ability_id, rank)
	_ability_anim(str(ab.get("kind", "")))
	_dispatch_ability(ab, power)
	Game.stats_changed.emit()

func _ability_anim(kind: String) -> void:
	## v3: every skill has a matching FP gesture.
	match kind:
		"melee_aoe", "melee_stun", "dash_strike", "dot_strike", "teleport_strike":
			_fp_play("smash", 0.4)
		"projectile_strong", "rain_aoe", "projectile_holy":
			_fp_play("bow", 0.45) if class_id == "archer" else _fp_play("cast", 0.4)
		"projectile_aoe", "projectile_fast", "projectile_gale", "chain", "nova_root", "magic_barrier", "heal_self", "buff_regen_attack", "buff_defense_heal", "buff_attack", "taunt_buff", "smoke_stealth", "leap_back_slow":
			_fp_play("cast", 0.4)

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
			Fx.slash_arc(global_position, cam_yaw, Color(1.0, 0.9, 0.6), radius)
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
	# tank parry stance: land it and the skill stays ready (no cooldown)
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
	# v3: the viewmodel collapses — the screen drops as you fall
	if viewmodel != null:
		var tween: Tween = create_tween()
		tween.tween_property(viewmodel, "position:y", VM_POS.y - 0.5, 0.6)
	if camera != null:
		var tween2: Tween = create_tween()
		tween2.tween_property(camera, "rotation:z", 0.5, 0.7)
	if visual != null:
		visual.visible = false
	Game.on_player_died()

func respawn_at(pos: Vector3) -> void:
	dead = false
	if viewmodel != null:
		viewmodel.position = VM_POS
	if camera != null:
		camera.rotation.z = 0.0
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
# The Status-window mannequin (v3, the player's explicit request):
# the ENTIRE body standing in an A-pose, lit on a holo pedestal, in world
# space just in front of the camera. A SubViewport textures it onto the
# Status screen; the world is paused while Status is open, so the mannequin
# animates in the UI (slow turntable) instead.
# ---------------------------------------------------------------------------
func show_mannequin() -> void:
	if preview_anchor != null and is_instance_valid(preview_anchor):
		refresh_mannequin()
		return
	if MeshKit.headless():
		# headless smoke: keep the API alive without meshes
		preview_anchor = Node3D.new()
		add_child(preview_anchor)
		return
	preview_anchor = Node3D.new()
	preview_anchor.name = "StatusMannequin"
	add_child(preview_anchor)
	# place it a few metres in front of the player's position
	var fwd: Vector3 = _flat_forward()
	preview_anchor.global_position = global_position + Vector3(0, 0.1, 0) + fwd * 2.4
	preview_anchor.rotation = Vector3(0, cam_yaw + PI, 0)
	# holo pedestal + ring light
	var pedestal: MeshInstance3D = MeshInstance3D.new()
	pedestal.mesh = MeshKit.cyl_mesh(0.66, 0.78, 0.1, 24)
	pedestal.material_override = Materials.portal(Color(0.35, 0.8, 1.0), 0.5)
	pedestal.position = Vector3(0, 0.05, 0)
	preview_anchor.add_child(pedestal)
	var key_light: OmniLight3D = OmniLight3D.new()
	key_light.light_color = Color(1.0, 0.96, 0.9)
	key_light.light_energy = 2.6
	key_light.omni_range = 6.0
	key_light.position = Vector3(1.6, 2.3, 1.8)
	preview_anchor.add_child(key_light)
	var rim_light: OmniLight3D = OmniLight3D.new()
	rim_light.light_color = Color(0.45, 0.8, 1.0)
	rim_light.light_energy = 1.6
	rim_light.omni_range = 5.0
	rim_light.position = Vector3(-1.8, 1.8, -1.4)
	preview_anchor.add_child(rim_light)
	refresh_mannequin()
	# dedicated camera for the SubViewport — full body, headroom, slight low angle
	preview_camera = Camera3D.new()
	preview_camera.fov = 34.0
	preview_camera.near = 0.1
	preview_camera.far = 30.0
	preview_anchor.add_child(preview_camera)
	var body_h: float = 1.8 if gender == "male" else 1.66
	preview_camera.position = Vector3(0, body_h * 0.52, 3.3)
	preview_camera.rotation = Vector3(deg_to_rad(-4.0), 0, 0)
	preview_camera.current = false

func refresh_mannequin() -> void:
	if preview_anchor == null or not is_instance_valid(preview_anchor):
		return
	var old: Node = preview_anchor.get_node_or_null("mannequin")
	if old != null:
		old.queue_free()
	if MeshKit.headless():
		return
	var mannequin: Node3D = Rig.humanoid(appearance_cfg())
	mannequin.name = "mannequin"
	preview_anchor.add_child(mannequin)
	mannequin.position = Vector3(0, 0.1, 0)
	Rig.pose_apose(mannequin)
	# equipped weapon displayed floating beside the right hand (not gripped)
	if not unarmed:
		var kind: String = _current_weapon_kind()
		var w: Node3D = Rig.weapon(kind, _current_weapon_tier(), _current_weapon_tint())
		w.position = Vector3(0.95, 1.15, 0)
		w.rotation_degrees = Vector3(0, 0, -12)
		mannequin.add_child(w)

func mannequin_camera() -> Camera3D:
	return preview_camera

func mannequin_node() -> Node3D:
	if preview_anchor == null or not is_instance_valid(preview_anchor):
		return null
	return preview_anchor.get_node_or_null("mannequin") as Node3D

func hide_mannequin() -> void:
	if preview_anchor != null and is_instance_valid(preview_anchor):
		preview_anchor.queue_free()
	preview_anchor = null
	preview_camera = null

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
		"gender": gender, "skin": skin_tone, "hair_color": hair_color_i, "hair_style": hair_style,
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
	gender = str(d.get("gender", gender))
	skin_tone = int(d.get("skin", skin_tone))
	hair_color_i = int(d.get("hair_color", hair_color_i))
	hair_style = str(d.get("hair_style", hair_style))
	recompute_stats()
	hp = clampf(float(d.get("hp", stats["max_hp"])), 1.0, stats["max_hp"])
	mp = clampf(float(d.get("mp", stats["max_mp"])), 0.0, stats["max_mp"])
	stam = clampf(float(d.get("stam", stats["max_stam"])), 0.0, stats["max_stam"])
	unarmed = bool(d.get("unarmed", false))
	rebuild_visual()
	var pos = d.get("pos", null)
	if pos is Array and pos.size() == 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))

func facing_yaw() -> float:
	return cam_yaw
