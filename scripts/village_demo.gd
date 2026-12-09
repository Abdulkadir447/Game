extends "res://scripts/refuge_3d.gd"
## The First Hunt: isolated demo checkpoint; old Refuge3D and life rules retained.
const SFX: Dictionary = {
	"swing": preload("res://assets/audio/demo/swing.wav"),
	"sword-hit": preload("res://assets/audio/demo/sword-hit.wav"),
	"spell-cast": preload("res://assets/audio/demo/spell-cast.wav"),
	"step-stone": preload("res://assets/audio/demo/step-stone.wav"),
	"hurt": preload("res://assets/audio/demo/hurt.wav"),
	"confirm": preload("res://assets/audio/demo/confirm.wav"),
}
const ACADEMY_SPAWN := Vector3(0, 0.1, 28.5)
const ACADEMY_POINT := Vector3(0, 0, 30.5)
const ACADEMY_CENTER := Vector3(0, 0, 36)
const DEMO_SAVE: String = "user://ash_echo_first_hunt_v1.cfg"
const POINTS: Dictionary = {
	"Imani": Vector3(2.4, 0, -13.8), "Board": Vector3(4.8, 0, -12.8),
	"Academy": ACADEMY_POINT, "Workshop": Vector3(-8, 0, 12), "Fieldwork": Vector3(27, 0, 12), "Mira": Vector3(5.2, 0, 1.8), "Orin": Vector3(-5.2, 0, 9.6),
	"Tavi": Vector3(-6.7, 0, -7), "Shrine": Vector3(-4.5, 0, 17)
}
const LINES: Dictionary = {
	"Mira": "Mira / market keeper\n\nWelcome to Linden Vale. Imani needs a hand clearing the north trail. The slimes look harmless, but wait until they start hopping!\n\nNeed a rest? A warm meal restores health, not Echo charges.",
	"Orin": "Orin / elder and former teacher\n\nWatch an orc's shoulder. When its club rises, step back. Strike during its recovery.\n\nI've watched generations take that road. We remember what people did here, stranger. Not who their souls might have been.",
	"Tavi": "Tavi / woodworker\n\nThe little ones race around the square. They know not to cross the gate.\n\nTake a practice swing at the straw dummy before hunting. A missed swing still needs time to recover.",
	"Nia": "Nia / child\n\nI'm winning our race! Ben says a slime could beat us. I think he's making that up. We stay inside the village fence.",
	"Ben": "Ben / child\n\nOne day I'll see the old pass. Not today though. Granny says the village needs explorers who come home, too.",
	"Edda": "Edda / elder gardener\n\nThose orcs keep trampling the forest herbs. Give them room when they wind up that club. A step backward is not a defeat.",
	"Sefu": "Sefu / farmer\n\nThese wheat rows won't harvest themselves. Clear the trail and we can take our goods to the next town again.",
	"Lale": "Lale / villager\n\nI always stop by the well before the afternoon work. There's no hurry in the square."
}
var simulation := WorldSimulation.new()
var _simulation_clock: float = 0.0
var _simulation_visuals: Dictionary = {}
var _experiment_first: String = ""
var _experiment_second: String = ""
var hunt := FirstHunt.new()
var academy_start := AcademyStart.new()
var population := CharacterRoster.new()
var character_creator := CharacterCreator.new()
var extra_luck := V1Luck.new()
var academy_practice := AcademyPractice.new()
var structural_review := StructuralReview.new()
var local_settlement := LocalLifeSettlement.new()
var _spatial_anchor := Vector3.ZERO
var _spatial_ready: bool = false
var _opportunity_elapsed: float = 0.0
var _opportunity_target: String = ""
var creation_basket: CreationBasket
var creation_save_path: String = DEMO_SAVE
var power_bench: PowerWorkbench
const V1_POWER_POOL: String = "res://assets/rules/eligible_powers_v1.json"
var manual_editor: ManualSettlementPanel
var character_editor: CharacterCreatorPanel
var character_directory: CharacterDirectoryPanel
var _regional_bodies: Dictionary = {}
var _population_clock: float = 0.0
var _character_settings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/character_creation.json"))
var ambush_director := AmbushDirector.new()
var _ambush_goals: Dictionary = {}
var villagers: Array[DemoActor] = []
var enemies: Array[DemoActor] = []
var objective_label: Label
var region_label: Label
var vignette: ColorRect
var world_builder := DemoWorld.new()
var view_animator: AnimationPlayer
var sword_pivot: Node3D
var arm_pivot: Node3D
var hand_pivot: Node3D
var swing_elapsed: float = -1.0
var swing_contact: bool = false
var elapsed: float = 0.0
var dummy_hits: int = 0
var step_clock: float = 0.0
var demo_save_error: String = ""
var refused_save_backup: String = ""
var checkpoint_stamp: String = ""
var _refused_save_path: String = ""


func _ready() -> void:
	# Keep application/config name stable so existing user:// save folders remain reachable.
	get_window().title = "Edenvale — Linden Academy"
	get_tree().auto_accept_quit = false
	get_window().content_scale_size = Vector2i(1280, 720)
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	_register_movement()
	_load_preferences()
	_build_world()
	_build_player()
	_build_ui()
	power_bench = PowerWorkbench.new()
	add_child(power_bench)
	_build_demo_ui()
	_build_character_menus()
	_bind_creation_services()
	_load_demo()
	_sync_extra_luck()
	power_bench.sync_grants(extra_luck, run.life, creation_basket.snapshot()["entitlements"] if creation_basket != null else [])
	_spawn_encounters()
	_sync_body()
	_refresh_simulation_visuals()
	if run.phase == "judgment":
		judgment()
	else:
		_show_entry_menu()
	_save() # Persist any one-time legacy-to-luck bootstrap before the first frame.
	_update_hud()


func _build_world() -> void:
	world_builder.build(self)
	# Invisible compatibility handle for inherited menu/body lifecycle, not a beacon.
	beacon_flame = MeshInstance3D.new()
	add_child(beacon_flame)
	_add_villager("Imani", "villager", POINTS["Imani"], Color("5a8170"))
	_add_villager("Mira", "villager", POINTS["Mira"], Color("b27855"))
	_add_villager("Orin", "elder", POINTS["Orin"], Color("7d819c"))
	_add_villager("Tavi", "villager", POINTS["Tavi"], Color("ac9c65"))
	_add_villager("Edda", "elder", Vector3(7, 0.05, 9.5), Color("a5817a"))
	_add_villager("Nia", "child", Vector3(-1.7, 0.05, 4.3), Color("c38c53"), [Vector3(-1.7, 0.05, 4.3), Vector3(2.3, 0.05, 4.3), Vector3(2.3, 0.05, 9.0), Vector3(-1.7, 0.05, 9.0)])
	_add_villager("Ben", "child", Vector3(2.3, 0.05, 9.0), Color("6f97a4"), [Vector3(2.3, 0.05, 9.0), Vector3(-1.7, 0.05, 9.0), Vector3(-1.7, 0.05, 4.3), Vector3(2.3, 0.05, 4.3)])
	_add_villager("Sefu", "villager", Vector3(29, 0.05, 8), Color("8a9c69"), [Vector3(29, 0.05, 8), Vector3(29, 0.05, 16)])
	_add_villager("Lale", "villager", Vector3(-2, 0.05, -3), Color("9d818f"), [Vector3(-2, 0.05, -3), Vector3(2, 0.05, -3), Vector3(2, 0.05, -9), Vector3(-2, 0.05, -9)])
	world_builder.archive_prop(SuppliedArt.CRATE, POINTS["Workshop"], 0, Vector3(1.2, 0.8, 0.8))
	world_builder.label("WORKSHOP / [E] / EXPERIMENT", POINTS["Workshop"] + Vector3(0, 2.3, 0), 22)
	world_builder.archive_prop(SuppliedArt.CRATE, POINTS["Fieldwork"], 0, Vector3(0.8, 0.6, 0.8))
	world_builder.label("FIELDWORK / [E] / GATHER", POINTS["Fieldwork"] + Vector3(0, 2.3, 0), 22)
	if not population.seed_initial_profiles():
		push_error("Initial character content failed validation")
	# Village rebirth shrine, kept away from children's routes.
	world_builder.cylinder(self, POINTS["Shrine"] + Vector3(0, 0.4, 0), 1.0, 0.8, Color("a4b5ac"))
	world_builder.label("SHRINE  /  [E]", POINTS["Shrine"] + Vector3(0, 2.2, 0), 25)


func _add_villager(display: String, kind: String, at: Vector3, color: Color, route: Array[Vector3] = []) -> void:
	var actor := DemoActor.new()
	actor.name = display
	add_child(actor)
	actor.position = at
	actor.home = at
	actor.setup(kind, display, color)
	actor.route = route
	if display == "Imani":
		actor.rotation.y = PI
	villagers.append(actor)
	population.register({"id": display, "name": display, "biography": LINES.get(display, "Imani is Linden Vale's ranger and offers optional trail contracts."), "content_state": "authored", "position": [at.x, at.y, at.z]})


func _spawn_encounters() -> void:
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	for id: String in FirstHunt.ENCOUNTERS:
		if id in hunt.defeated:
			continue
		var definition: Dictionary = FirstHunt.ENCOUNTERS[id]
		var enemy := DemoActor.new()
		enemy.name = id
		enemy.identifier = id
		add_child(enemy)
		enemy.position = definition["at"]
		enemy.home = enemy.position
		var slime: bool = definition["kind"] == "slime"
		enemy.setup(definition["kind"], "Meadow slime" if slime else "Bramble orc", Color("91b56a") if slime else Color("8b674a"))
		enemy.health = 2 if slime else 3
		enemies.append(enemy)


func _build_player() -> void:
	super._build_player()
	for child in blade.get_children():
		blade.remove_child(child)
		child.queue_free()
	blade.position = Vector3.ZERO
	blade.rotation = Vector3.ZERO
	# Two-joint arm and wrist rig, with sword attached to the hand.
	arm_pivot = Node3D.new()
	arm_pivot.name = "Arm"
	blade.add_child(arm_pivot)
	arm_pivot.position = Vector3(0.43, -0.35, -0.45)
	arm_pivot.add_child(SuppliedArt.FOREARM.instantiate())
	hand_pivot = Node3D.new()
	hand_pivot.name = "Wrist"
	arm_pivot.add_child(hand_pivot)
	hand_pivot.position = Vector3(0, -0.06, -0.32)
	hand_pivot.add_child(SuppliedArt.HAND.instantiate())
	sword_pivot = Node3D.new()
	sword_pivot.name = "Sword"
	hand_pivot.add_child(sword_pivot)
	sword_pivot.rotation.x = -0.28
	# Grip-origin GLB follows the existing wrist animation/contact timeline.
	var supplied_sword: Node3D = SuppliedArt.SWORD.instantiate() as Node3D
	supplied_sword.name = "SuppliedSword"
	sword_pivot.add_child(supplied_sword)
	# Left hand braces during Echo. No camera shake or forced head bob.
	var left := Node3D.new()
	left.name = "LeftHand"
	blade.add_child(left)
	left.position = Vector3(-0.32, -0.34, -0.48)
	var left_arm: Node3D = SuppliedArt.FOREARM.instantiate() as Node3D
	left_arm.scale.x = -1
	left_arm.position.z = 0.28
	left.add_child(left_arm)
	var left_hand: Node3D = SuppliedArt.HAND.instantiate() as Node3D
	left_hand.scale.x = -1
	left.add_child(left_hand)
	view_animator = AnimationPlayer.new()
	blade.add_child(view_animator)
	var library := AnimationLibrary.new()
	var reset := Animation.new()
	reset.length = 0.1
	_view_track(reset, "Arm:position", [Vector3(0.43, -0.35, -0.45)], [0.0])
	_view_track(reset, "Arm:rotation", [Vector3.ZERO], [0.0])
	_view_track(reset, "Arm/Wrist:rotation", [Vector3.ZERO], [0.0])
	_view_track(reset, "LeftHand:position", [Vector3(-0.32, -0.34, -0.48)], [0.0])
	library.add_animation("rest", reset)
	for clip: String in ["slash", "backhand"]:
		var animation := Animation.new()
		animation.length = 0.68
		var side: float = 1.0 if clip == "slash" else -1.0
		_view_track(animation, "Arm:rotation", [Vector3.ZERO, Vector3(-0.4, -0.5 * side, 1.1 * side), Vector3(0.35, 0.8 * side, -0.8 * side), Vector3.ZERO], [0.0, 0.20, 0.34, 0.68])
		_view_track(animation, "Arm:position", [Vector3(0.43, -0.35, -0.45), Vector3(0.50, -0.10, -0.22), Vector3(-0.20, -0.30, -0.65), Vector3(0.43, -0.35, -0.45)], [0.0, 0.20, 0.34, 0.68])
		_view_track(animation, "Arm/Wrist:rotation", [Vector3.ZERO, Vector3(-0.35, 0, -0.5 * side), Vector3(0.3, 0, 0.6 * side), Vector3.ZERO], [0.0, 0.20, 0.34, 0.68])
		library.add_animation(clip, animation)
	var echo := Animation.new()
	echo.length = 0.6
	_view_track(echo, "LeftHand:position", [Vector3(-0.32, -0.34, -0.48), Vector3(-0.20, -0.1, -0.75), Vector3(-0.32, -0.34, -0.48)], [0.0, 0.18, 0.6])
	library.add_animation("echo", echo)
	view_animator.add_animation_library("", library)
	view_animator.play("rest")


func _view_track(animation: Animation, target: String, values: Array, times: Array) -> void:
	var index: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(index, NodePath(target))
	for i in range(values.size()):
		animation.track_insert_key(index, float(times[i]), values[i])


func _build_demo_ui() -> void:
	# Pause/review receipts must stay readable over animated labels and foliage.
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color(0.045, 0.065, 0.065, 1.0)
	surface.border_color = Color(0.36, 0.49, 0.43, 1.0)
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", surface)
	var layer := CanvasLayer.new()
	add_child(layer)
	# Lower layer than menu; non-interactive gameplay readouts only.
	layer.layer = 0
	objective_label = Label.new()
	objective_label.position = Vector2(26, 594)
	objective_label.size = Vector2(940, 90)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.add_theme_font_size_override("font_size", 19)
	objective_label.add_theme_color_override("font_color", Color("ffe1a1"))
	objective_label.add_theme_constant_override("outline_size", 6)
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(objective_label)
	region_label = Label.new()
	region_label.position = Vector2(1020, 24)
	region_label.size.x = 235
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	region_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(region_label)
	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.7, 0.15, 0.08, 0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vignette)


func _physics_process(delta: float) -> void:
	_observe_local_life()
	_camera_update()
	for actor: DemoActor in villagers:
		actor.freeze(paused)
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy):
			enemy.freeze(paused)
	for actor: DemoActor in _regional_bodies.values():
		actor.freeze(paused)
	view_animator.speed_scale = 0 if paused else 1
	if paused:
		player.velocity = Vector3.ZERO
		return
	power_bench.sync_grants(extra_luck, run.life, creation_basket.snapshot()["entitlements"] if creation_basket != null else [])
	power_bench.tick(delta, camera)
	_tick_simulation(delta)
	elapsed += delta
	attack_cooldown = maxf(0, attack_cooldown - delta)
	hurt_cooldown = maxf(0, hurt_cooldown - delta)
	run.pulse_cooldown = maxf(0, run.pulse_cooldown - delta)
	vignette.color.a = maxf(0, vignette.color.a - delta * 0.65)
	var input: Vector2 = movement()
	var direction: Vector3 = player.transform.basis * Vector3(input.x, 0, input.y)
	player.velocity.x = direction.x * 5.5
	player.velocity.z = direction.z * 5.5
	if not player.is_on_floor():
		player.velocity.y -= delta * 22
	player.move_and_slide()
	_sample_spatial()
	_tick_opportunity(delta, direction.length() > 0.1 or swing_elapsed >= 0)
	_tick_academy_practice(direction.length() > 0.1)
	if player.position.y < -5:
		player.position = Vector3(0, 0.1, 14)
	if direction.length() > 0.1 and player.is_on_floor():
		step_clock -= delta
		if step_clock <= 0:
			_sound("step-stone", -21)
			step_clock = 0.43
	if swing_elapsed >= 0:
		swing_elapsed += delta
		if swing_elapsed >= 0.27 and not swing_contact:
			swing_contact = true
			_resolve_sword()
		if swing_elapsed >= 0.68:
			swing_elapsed = -1
	for actor: DemoActor in villagers:
		if simulation.current_day() > 0 and WorldSimulation.RESIDENTS.has(actor.actor_name):
			actor.walk_toward(simulation.task_target(actor.actor_name), 0.85, delta)
		else:
			actor.tick_villager(delta)
		population.move(actor.actor_name, actor.position)
	_tick_regional_characters(delta)
	_refresh_ambush(delta)
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy):
			_tick_enemy(enemy, delta)
	# Walking away never requires enrollment or a fee. Enrolled students remain
	# students while exploring; only an explicit withdrawal ends enrollment.
	if not academy_start.legacy_entry and academy_start.membership == "undecided" and player.position.distance_to(ACADEMY_CENTER) > 18:
		academy_start.apply("leave")
		notice.text = "You left the academy grounds freely. The village and trail remain open."
		_save()
	_update_hud()


func _tick_enemy(enemy: DemoActor, delta: float) -> void:
	if enemy.defeated:
		ambush_director.release_attack(enemy.identifier)
		enemy.state_time += delta
		if enemy.state_time > 1.2:
			enemy.model.hide()
		return
	enemy.state_time += delta
	var flat := player.position - enemy.position
	flat.y = 0
	var distance: float = flat.length()
	var leash: bool = player.position.z > -22 or enemy.position.distance_to(enemy.home) > 13
	if enemy.state == "attack":
		if enemy.state_time >= 0.50 and not enemy.attack_resolved:
			enemy.attack_resolved = true
			# Distance and height rechecked at contact, not on entering wind-up.
			if distance < 1.85 and absf(player.position.y - enemy.position.y) < 1.2 and player.position.z < -22 and _clear_sight(enemy.global_position + Vector3.UP, player.global_position + Vector3.UP):
				_hurt_player()
		if enemy.state_time >= 1.25:
			ambush_director.release_attack(enemy.identifier)
			enemy.state = "idle"
			enemy.state_time = 0
			enemy.hp_label.modulate = Color("f3e3b7")
			enemy.play_clip("idle")
		return
	if enemy.state == "hit":
		if enemy.state_time < 0.65:
			return
		enemy.state = "idle"
		enemy.state_time = 0
	if leash:
		enemy.walk_toward(enemy.home, 2.2, delta)
	elif distance < 1.65 and enemy.state_time > 0.35 and ambush_director.claim_attack(enemy.identifier):
		_evidence("combat", "enemy_windup", false, {"enemy": enemy.identifier, "player_health": run.health, "distance": distance})
		_evidence("opportunity", "threat", false, {"enemy": enemy.identifier, "player_health": run.health})
		enemy.state = "attack"
		enemy.state_time = 0
		enemy.attack_resolved = false
		enemy.hp_label.modulate = Color("ffb36b")
		enemy.play_clip("attack")
		enemy.rotation.y = atan2(-flat.x, -flat.z)
	elif distance < 9 and _clear_sight(enemy.global_position + Vector3.UP, player.global_position + Vector3.UP):
		var goal: Vector3 = _ambush_goals.get(enemy.identifier, player.position)
		# Keep approach points in the authored encounter leash and obey trunk/world
		# physics. This is steering, not a claim of navmesh pathfinding.
		if goal.distance_to(enemy.home) > 13 or not _clear_sight(enemy.position + Vector3.UP, goal + Vector3.UP):
			goal = player.position
		enemy.walk_toward(goal, 1.55 if enemy.kind == "slime" else 2.15, delta)
	else:
		enemy.walk_toward(enemy.home, 1.1, delta)


func _clear_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _hurt_player() -> void:
	if hurt_cooldown > 0 or run.phase != "alive" or paused:
		return
	_evidence("combat", "incoming_hit", false, {"health_before": run.health})
	run.apply("forest_hit")
	hurt_cooldown = 1.1
	vignette.color.a = 0.24
	_sound("hurt", -12)
	notice.text = "Hit! Step back when a monster winds up. Mira can heal you in the village."
	if run.phase == "judgment":
		swing_elapsed = -1
		judgment()
	_save()


func attack() -> bool:
	if paused or attack_cooldown > 0 or not run.armed:
		return false
	_evidence("combat", "sword_started", true, {"focus_cost": 0})
	attack_cooldown = 0.68
	swing_elapsed = 0
	swing_contact = false
	view_animator.play("slash" if int(elapsed * 10) % 2 == 0 else "backhand", 0.04)
	_sound("swing", -13)
	return true


func _resolve_sword() -> void:
	var target: DemoActor = null
	var best_distance: float = 2.9
	for enemy: DemoActor in enemies:
		if not is_instance_valid(enemy) or enemy.defeated:
			continue
		var aim := enemy.global_position + Vector3(0, 0.65 if enemy.kind == "slime" else 1.0, 0) - camera.global_position
		var flat := enemy.global_position - player.global_position
		flat.y = 0
		if flat.length() < best_distance and absf(enemy.position.y - player.position.y) < 1.8 and (flat.length() < 0.5 or facing.dot(flat.normalized()) > 0.45) and (-camera.global_basis.z).dot(aim.normalized()) > 0.25 and _clear_sight(camera.global_position, camera.global_position + aim):
			target = enemy
			best_distance = flat.length()
	if target != null:
		_damage_enemy(target, 1)
		return
	var dummy: Vector3 = Vector3(-4.7, 1, -12.8) - camera.global_position
	if dummy.length() < 3.0 and (-camera.global_basis.z).dot(dummy.normalized()) > 0.55:
		_evidence("combat", "dummy_contact", false, {"target": "straw_dummy", "living": false})
		dummy_hits += 1
		var lesson_changed: bool = academy_practice.apply(run.life, "contact")
		_sound("sword-hit", -12)
		notice.text = "Dummy hit %d / wind-up → contact → recovery. Monsters can be interrupted, too." % dummy_hits
		_sparks(Vector3(-4.7, 1.4, -12.8), Color("e7ca7e"))
		if lesson_changed:
			notice.text = academy_practice.instructions(run.life)
			_save()


func _damage_enemy(enemy: DemoActor, amount: int) -> void:
	if enemy.defeated:
		return
	ambush_director.release_attack(enemy.identifier)
	_evidence("combat", "enemy_contact", false, {"target": enemy.identifier, "amount": amount, "health_before": enemy.health})
	enemy.health -= amount
	_sound("sword-hit", -13)
	_sparks(enemy.position + Vector3.UP, Color("c8df9d"))
	if enemy.health <= 0:
		enemy.defeated = true
		enemy.state_time = 0
		enemy.collision_layer = 0
		enemy.play_clip("defeat")
		enemy.hp_label.text = "Trail cleared"
		hunt.apply("defeat:" + enemy.identifier)
		notice.text = "Trail cleared / %d of 4. %s" % [hunt.defeated.size(), "Return to Imani!" if hunt.complete() else "Keep following the path."]
		_save()
	else:
		enemy.state = "hit"
		enemy.state_time = 0
		enemy.play_clip("hit")
		enemy.hp_label.text = enemy.actor_name + "  /  " + str(enemy.health) + " HP"
		notice.text = "Hit confirmed. %s: %d HP" % [enemy.actor_name, enemy.health]


func pulse() -> bool:
	if paused or not run.power_owned or run.energy <= 0 or run.pulse_cooldown > 0 or attack_cooldown > 0:
		return false
	if not run.apply("pulse"):
		return false
	run.pulse_cooldown = 6
	attack_cooldown = 0.6
	view_animator.play("echo", 0.05)
	_sound("spell-cast", -17)
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.85
	mesh.outer_radius = 1
	ring.mesh = mesh
	ring.material_override = material(Color("8bd9cb"), true)
	ring.position = player.position + Vector3(0, 0.4, 0)
	add_child(ring)
	var effect := create_tween()
	effect.tween_property(ring, "scale", Vector3(5, 0.2, 5), 0.35)
	effect.tween_callback(ring.queue_free)
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy) and not enemy.defeated and enemy.position.distance_to(player.position) <= 5 and _clear_sight(camera.global_position, enemy.global_position + Vector3.UP):
			_damage_enemy(enemy, 2)
	notice.text = "Echo Pulse / two damage, interrupts monsters, one finite charge spent."
	_save()
	return true


func _sparks(at: Vector3, color: Color) -> void:
	for i in range(5):
		var spark: MeshInstance3D = block(self, at, Vector3.ONE * 0.07, color)
		var angle: float = i * TAU / 5
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "position", at + Vector3(cos(angle) * 0.5, 0.6, sin(angle) * 0.5), 0.25)
		tween.tween_property(spark, "scale", Vector3.ONE * 0.01, 0.25)
		tween.chain().tween_callback(spark.queue_free)


func _sound(id: String, volume: float) -> void:
	if not SFX.has(id):
		return
	var audio := AudioStreamPlayer.new()
	audio.stream = SFX[id]
	audio.volume_db = volume
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()


func nearest() -> String:
	var result: String = ""
	var distance: float = 2.7
	for id: String in ["Board", "Shrine", "Academy", "Workshop", "Fieldwork"]:
		var offset: Vector3 = POINTS[id] - player.position
		offset.y = 0
		if offset.length() < distance:
			result = id
			distance = offset.length()
	for actor: DemoActor in villagers:
		var offset: Vector3 = actor.position - player.position
		offset.y = 0
		if offset.length() < distance:
			result = actor.actor_name
			distance = offset.length()
	for id: String in _regional_bodies:
		var actor: DemoActor = _regional_bodies[id]
		var offset: Vector3 = actor.position - player.position
		offset.y = 0
		if offset.length() < distance:
			result = id
			distance = offset.length()
	return result


func use_nearest() -> void:
	if paused:
		return
	var id: String = nearest()
	if not id.is_empty():
		_evidence("opportunity", "acted", false, {"target": id})
	var back: Dictionary = {"id": "close", "text": "Back to the village"}
	if id == "Workshop":
		_show_experiment_materials(false)
	elif id == "Fieldwork":
		var choices: Array = []
		for resource: String in ["food", "timber", "stone", "fibre", "herb", "crystal"]:
			choices.append({"id": "sim_gather:" + resource, "text": "Gather " + resource})
		choices.append(back)
		show_menu("FIELDWORK / PROTOTYPE", "Choose a resource to gather yourself. Local nodes deplete and regrow. Work is limited per simulation day; no Faith is awarded.\n\n" + simulation.summary(), choices)
	elif id == "Board":
		_show_world_report()
	elif id == "Academy":
		_show_academy_menu()
	elif id == "Imani":
		if hunt.reported:
			show_menu("Imani / the trail is safe", "The trail is safe, and your twelve-coin payment is recorded. Your life continues; this contract does not decide your role or future.\n\nYou can explore, speak with residents, train or visit the academy. The current map is still bounded; regions beyond the old pass are not built.", [back])
		elif hunt.complete() and hunt.accepted:
			show_menu("Imani / welcome home", "Two slimes and two orcs cleared. Not a scratch on the village.\n\nReport your success to receive 12 coins and the Trailkeeper badge. These are demo rewards, not Faith.", [{"id": "report_hunt", "text": "Complete contract / claim reward"}, back])
		else:
			show_menu("THE FIRST HUNT", "Ranger Imani\n\nSlimes have spread onto the trail, and two orcs are raiding the herb clearings beyond. Clear the four marked encounters, then return here.\n\nTry the straw dummy first. Sword has wind-up and recovery. Watch enemy tells, keep moving, and use Echo when surrounded. Monsters will not pursue you through the village gate.\n\nReward: 12 coins and a Trailkeeper badge.", [{"id": "accept_hunt", "text": "Accept the beginner contract" if not hunt.accepted else "Continue the hunt"}, back])
	elif id == "Shrine":
		show_menu("The village shrine", "Legacy offline judgment preview. The final game requires an OpenRouter Judge; that service and the approved rubric are not connected yet. This preview still uses the old fixed scoring rules. The world remembers deeds, not souls. Faith alone determines which body is affordable; unused positive Faith expires and debt carries.\n\nHunt coins do not purchase bodies. Your contract and cleared trail survive this choice.", [{"id": "die", "text": "End this life / face judgment"}, back])
	elif LINES.has(id):
		var choices: Array = [back]
		if id == "Mira":
			choices.push_front({"id": "meal", "text": "Share a free warm meal / heal", "enabled": run.health < run.max_health()})
		if id in ["Mira", "Tavi", "Orin"]:
			run.apply("talk:" + id.to_lower())
		if id == "Orin" and not run.studied and not (run.era in run.research_eras):
			choices.push_front({"id": "study", "text": "Legacy lesson demo / fixed +2 Faith"})
		var memories: Array = simulation.status()["agents"].get(id, {}).get("memories", [])
		var recall: String = ""
		if not memories.is_empty():
			recall = "\n\nCommunity record: " + str(memories.back()) + " We know the deeds, not a stranger's soul."
		show_menu(id, LINES[id] + recall, choices)
	elif _regional_bodies.has(id):
		var person: Dictionary = population.profile(id)
		var lines: Array[String] = [person["biography"], "", "My current aim: " + str(person["goals"][0]), "", "Contextual personality (generated draft, no scores):"]
		for descriptor: Dictionary in person["traits"]:
			lines.append(TraitCatalogue.caption(descriptor["trait_id"]) + " / " + descriptor["context"])
		population.remember(id, "Spoke with a traveller at %s on simulated day %d." % [person["home"], simulation.current_day()])
		show_menu(person["name"] + " / " + person["occupation"], "\n".join(lines), [back])
	_save()


func choose(id: String) -> void:
	_flush_spatial()
	_close_opportunity()
	_observe_local_life()
	var prior_life: int = run.life
	if id == "manual_settlement":
		_show_manual_settlement()
	elif id == "v1_rebirth":
		var band: String = _purchased_rebirth_band()
		if run.phase == "judgment" and not band.is_empty() and run.apply("v1_body:" + band):
			_sync_body()
			close_menu()
		else:
			notice.text = "Banded rebirth requires a committed body entitlement for this life."
	elif id == "local_settle":
		_settle_local_life(true)
		judgment()
	elif id == "character_creator":
		_show_character_editor()
	elif id == "character_directory":
		_show_character_directory()
	elif id == "academy_practice":
		_show_academy_practice()
	elif id == "practice_start":
		if run.phase == "alive" and academy_practice.apply(run.life, "start"):
			close_menu()
			notice.text = academy_practice.instructions(run.life)
	elif id == "extra_luck":
		_show_extra_luck()
	elif id == "world_report":
		_show_world_report()
	elif id.begins_with("sim_gather:"):
		if player.position.distance_to(POINTS["Fieldwork"]) <= 3 and simulation.player_gather(id.trim_prefix("sim_gather:")):
			close_menu()
			notice.text = "Gathered for the community. No Faith awarded."
		else:
			notice.text = "Work unavailable: return to the fields, wait for another day or let the resource regrow."
	elif id.begins_with("sim_first:"):
		_experiment_first = id.trim_prefix("sim_first:")
		_show_experiment_materials(true)
	elif id.begins_with("sim_second:"):
		_experiment_second = id.trim_prefix("sim_second:")
		var methods: Array = [{"id": "close", "text": "Cancel"}]
		for method: String in WorldSimulation.METHODS:
			methods.push_front({"id": "sim_method:" + method, "text": method.capitalize()})
		show_menu("EXPERIMENT / CHOOSE PROCEDURE", "Materials: %s + %s. The result depends on their properties, not a technology level." % [_experiment_first, _experiment_second], methods)
	elif id.begins_with("sim_method:"):
		if player.position.distance_to(POINTS["Workshop"]) <= 3 and simulation.player_experiment(_experiment_first, _experiment_second, id.trim_prefix("sim_method:")):
			close_menu()
			notice.text = "Experiment recorded. NPCs may adopt a useful result when resources permit. No Faith awarded."
		else:
			notice.text = "Experiment unavailable: already known, insufficient materials/work, or too far from the workshop."
	elif id.begins_with("start_role:"):
		if academy_start.apply("role:" + id.trim_prefix("start_role:")):
			_sync_character_body()
			_sync_extra_luck()
			_show_academy_menu()
	elif id == "academy_menu":
		_show_academy_menu()
	elif id == "academy_enroll":
		if academy_start.apply("enroll"):
			close_menu()
			notice.text = "Enrolled. You may explore freely or withdraw at any time. Practice is manual; no automatic Faith or skills awarded."
	elif id == "academy_leave":
		if academy_start.apply("leave"):
			close_menu()
			notice.text = "You are free to leave. No fee, penalty or lost hunt reward. Walk north into Linden Vale."
	elif id == "accept_hunt":
		hunt.apply("accept")
		close_menu()
		notice.text = "Contract tracked. Follow the north trail through the timber gate."
		_sound("confirm", -12)
	elif id == "report_hunt":
		if hunt.apply("report"):
			_sound("confirm", -10)
			show_menu("CONTRACT COMPLETE  /  TRAILKEEPER", "4 encounters cleared · 12 coins earned · Trailkeeper badge\n\nThis is a completed job, not an ending. Your body and world remain active. Explore, practice, talk to residents or choose your next direction.\n\nThe current build contains Linden Vale and its forest, not the full planned open world.", [{"id": "close", "text": "Continue this life"}])
	elif id == "meal":
		run.apply("rest")
		close_menu()
		notice.text = "Warm food, a quiet moment. Health restored. Echo charges are unchanged."
	elif id == "reset_confirm":
		show_menu("Replay The First Hunt?", "This replaces only this demo's checkpoint. The older refuge and 2D saves stay untouched.", [{"id": "reset", "text": "Start a fresh demo"}, {"id": "close", "text": "Cancel"}])
	elif id == "reset":
		if not _backup_before_replay():
			notice.text = demo_save_error
			return
		run = LifeRun.new()
		simulation = WorldSimulation.new()
		_simulation_clock = 0
		_clear_simulation_visuals()
		hunt = FirstHunt.new()
		academy_start = AcademyStart.new(run.life)
		character_creator = CharacterCreator.new(run.life)
		structural_review = StructuralReview.new()
		local_settlement = LocalLifeSettlement.new()
		extra_luck = V1Luck.new()
		_bind_creation_services()
		academy_practice = AcademyPractice.new()
		power_bench.runtime.body = 0
		power_bench.sync_grants(extra_luck, run.life, creation_basket.snapshot()["entitlements"] if creation_basket != null else [])
		_clear_regional_characters()
		demo_save_error = ""
		_spawn_encounters()
		_sync_body()
		close_menu()
	else:
		super.choose(id)
	if run.life != prior_life and run.phase == "alive":
		_show_entry_menu()
	_save()
	_update_hud()


func _update_hud() -> void:
	if not is_instance_valid(objective_label):
		return
	status.text = "  EDENVALE  /  THE FIRST HUNT\n  HP %d/%d   |   Echo %d  /  %.1fs   |   Coins %d   |   Life %d   |   Role: %s" % [run.health, run.max_health(), run.energy, run.pulse_cooldown, hunt.coins, run.life, academy_start.role if not academy_start.role.is_empty() else "choose"]
	status.text += " / Band: " + run.v1_band
	objective_label.text = hunt.objective()
	var grant: Dictionary = extra_luck.receipt_for("body_%d" % run.life)
	if grant.get("status") == "awaiting_admission":
		status.text += "   |   Player draw request: FIFO admission waiting"
	if grant.get("status") == "pending":
		status.text += "   |   Luck: pending T%d" % int(grant["original_rolled_tier"])
	elif grant.get("status") == "granted" and is_instance_valid(power_bench):
		status.text += "\n  POWER %s / T%d · Focus %d/12 · [R] activate · [G] cycle · [Esc] saved grant details" % [grant["power_id"], int(grant["granted_tier"]), power_bench.runtime.focus]
	var world_state: Dictionary = simulation.overview()
	if academy_start.starts_on_campus() and player.position.distance_to(ACADEMY_CENTER) < 18:
		objective_label.text = "LINDEN ACADEMY  /  attendance optional\n[E] Academy: stay or leave. Walk north to explore the village."
	if academy_practice.stage(run.life) in ["first_contact", "retreat", "return_contact"]:
		objective_label.text = academy_practice.instructions(run.life)
	var region: String = "LINDEN VALE\nSafe village" if player.position.z > -21 else "BRAMBLEWOOD\nBeginner hunting grounds"
	if player.position.z > -21 and not world_builder.layout.in_village(Vector2(player.position.x, player.position.z)):
		region = "VILLAGE WOODLAND\nSafe outskirts"
	if player.position.distance_to(ACADEMY_CENTER) < 14:
		region = "LINDEN ACADEMY\nOptional training grounds"
	region_label.text = region + "\nSIM PROTOTYPE / Day %d\nEra %d / %d findings\n%d communities%s" % [world_state["day"], world_state["era_number"], world_state["findings"], world_state["settlements"], " / era ready" if world_state["pending"] else ""]
	var id: String = nearest()
	prompt.text = "[E] " + id if not id.is_empty() else ("Left mouse: sword  ·  Right mouse: Echo  ·  Watch for attack tells" if player.position.z < -21 else "North gate → Imani's contract  ·  Esc: settings / controls")
	var journal: Dictionary = local_settlement.bodies.get("body_%d" % run.life, {})
	if int(journal.get("dropped", 0)) > 0:
		notice.text = "SETTLEMENT BLOCKED: journal overflow (%d omitted events). Checkpoint retained; no partial-life award." % int(journal["dropped"])
	if not demo_save_error.is_empty():
		notice.text = demo_save_error


func _sync_body() -> void:
	_sync_character_body()
	_sync_simulation_body()
	ambush_director.stop()
	_ambush_goals.clear()
	if academy_start.body_number != run.life:
		academy_start = AcademyStart.new(run.life)
	player.position = ACADEMY_SPAWN if academy_start.starts_on_campus() else Vector3(0, 0.1, 15)
	_spatial_anchor = player.position
	_spatial_ready = true
	player.velocity = Vector3.ZERO
	player.rotation = Vector3(0, PI if academy_start.starts_on_campus() else 0.0, 0)
	look_pitch = 0
	facing = Vector3.FORWARD
	# A starter weapon, not a Faith reward; no change to role affordability.
	if not run.armed and run.phase == "alive":
		run.apply("equip")
	blade.visible = true
	attack_cooldown = 0
	hurt_cooldown = 2
	swing_elapsed = -1
	view_animator.play("rest")
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy) and not enemy.defeated:
			enemy.position = enemy.home
			enemy.state = "idle"
			enemy.state_time = 0
	_camera_update()


func pause_menu() -> void:
	if run.phase == "judgment":
		judgment()
		return
	_save()
	var journal: Dictionary = local_settlement.bodies.get("body_%d" % run.life, {})
	var recorder_status: String = "Journal: %d / %d events; overflow: %d. Passivity penalties OUT OF SCOPE (clock not wired)." % [journal.get("events", []).size(), LocalLifeSettlement.MAX_BODY_EVENTS, int(journal.get("dropped", 0))]
	show_menu("THE FIRST HUNT / PAUSED", "Village → contract → forest → hunt → return\n\nControls are view-only in Settings, with live sensitivity, FOV and invert-Y. No gameplay touch buttons.\n\nProgress saves to a separate demo checkpoint. Loading places you safely at your academy/village start; cleared encounters and rewards persist.\n\n" + hunt.objective() + "\n\n" + recorder_status + "\n\n" + demo_save_error, [{"id": "close", "text": "Resume"}, {"id": "world_report", "text": "World simulation / chronicle"}, {"id": "academy_menu", "text": "Role / academy"}, {"id": "character_creator", "text": "This body / character & traits"}, {"id": "character_directory", "text": "Character directory / 500 profiles"}, {"id": "extra_luck", "text": "Extra luck / saved grants"}, {"id": "settings", "text": "Settings"}, {"id": "reset_confirm", "text": "Replay demo..."}], "pause")


func _save() -> void:
	_observe_local_life()
	_sync_character_body()
	_sync_simulation_body()
	if not persistence or not demo_save_error.is_empty():
		return
	if write_checkpoint(creation_save_path) != OK:
		demo_save_error = "Checkpoint could not be saved. Progress is in memory for this session."


func write_checkpoint(path: String, transaction: Dictionary = {}) -> Error:
	if not demo_save_error.is_empty():
		return ERR_INVALID_DATA
	if transaction.is_empty():
		if not _sync_character_body():
			return ERR_INVALID_DATA
		_sync_simulation_body()
		if not _sync_extra_luck():
			return ERR_INVALID_DATA
	var saved_start: AcademyStart = academy_start if academy_start.body_number == run.life else AcademyStart.new(run.life)
	var config := ConfigFile.new()
	config.set_value("demo", "version", 1)
	config.set_value("demo", "v1_features", 4)
	config.set_value("demo", "hunt_events", Array(hunt.journal))
	config.set_value("demo", "life_events", Array(run.journal))
	config.set_value("demo", "start_body", saved_start.body_number)
	config.set_value("demo", "start_legacy", saved_start.legacy_entry)
	config.set_value("demo", "start_events", Array(saved_start.journal))
	config.set_value("demo", "population", population.snapshot())
	config.set_value("demo", "characters", character_creator.snapshot())
	var player_luck: Dictionary = transaction.get("luck", extra_luck.snapshot())
	var player_basket: Dictionary = transaction.get("basket", creation_basket.snapshot())
	config.set_value("demo", "v1_luck", player_luck)
	config.set_value("demo", "player_creation", {"owner": "player", "luck": player_luck, "review": structural_review.snapshot(), "basket": player_basket, "local_settlement": local_settlement.snapshot()})
	config.set_value("demo", "academy_practice", academy_practice.snapshot())
	if transaction.is_empty():
		power_bench.sync_grants(extra_luck, run.life, creation_basket.snapshot()["entitlements"] if creation_basket != null else [])
	var power_state: Dictionary = power_bench.snapshot()
	var ownership: Dictionary = {}
	for holding: Dictionary in player_luck["holdings"]:
		ownership[holding["power_id"]] = holding["tier"]
	for entitlement: Dictionary in player_basket["entitlements"]:
		if entitlement["kind"] == "power":
			ownership[entitlement["id"]] = 1
	power_state["runtime"]["owned"] = ownership
	config.set_value("demo", "v1_powers", power_state)
	config.set_value("demo", "simulation", simulation.snapshot())
	config.set_value("demo", "simulation_clock", _simulation_clock)
	if ambush_director.status()["active"]:
		config.set_value("demo", "simulation_pressure", ambush_director.snapshot())
	# Atomic replacement of a small checkpoint. Never touch older save paths.
	var temporary: String = path + ".tmp"
	var error: Error = config.save(temporary)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, path)


func _load_demo(path: String = DEMO_SAVE) -> void:
	if not persistence or not FileAccess.file_exists(path):
		return
	# Copy bytes BEFORE ConfigFile parsing, validation, migration, adoption or writes.
	# A valid candidate's temporary backup is removed only after full validation.
	var backup: String = path + ".refused-%d-%d.bak" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	if DirAccess.copy_absolute(path, backup) != OK:
		_refused_save_path = path
		demo_save_error = "Checkpoint backup failed; loading and replacement blocked. Original untouched."
		return
	var config := ConfigFile.new()
	var parsed: Error = config.load(backup)
	checkpoint_stamp = "version=%s / v1_features=%s" % [str(config.get_value("demo", "version", "missing")), str(config.get_value("demo", "v1_features", "legacy"))] if parsed == OK else "unreadable stamp"
	demo_save_error = ""
	_load_demo_candidate(backup)
	if not demo_save_error.is_empty():
		refused_save_backup = backup
		_refused_save_path = path
		demo_save_error = "Refused checkpoint [%s]. %s Backup: %s" % [checkpoint_stamp, demo_save_error, backup]
	else:
		_refused_save_path = ""
		DirAccess.remove_absolute(backup)


func _load_demo_candidate(path: String) -> void:
	if not persistence or not FileAccess.file_exists(path):
		return
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_value("demo", "version", 0) != 1:
		demo_save_error = "Unreadable checkpoint preserved. Use Replay demo to explicitly replace it."
		return
	if config.has_section_key("demo", "v1_features"):
		if not config.get_value("demo", "v1_features") in [1, 2, 3, 4] or not config.has_section_key("demo", "v1_luck") or not config.has_section_key("demo", "academy_practice"):
			demo_save_error = "Missing or invalid v1 checkpoint metadata. Checkpoint preserved; no reroll."
			return
	if config.get_value("demo", "v1_features", 0) in [2, 3, 4] and not config.has_section_key("demo", "v1_powers"):
		demo_save_error = "Missing required v2 native power journal metadata; no cost reset."
		return
	if config.get_value("demo", "v1_features", 0) in [3, 4] and not config.has_section_key("demo", "player_creation"):
		demo_save_error = "Missing required player creation metadata."
		return
	var restored: FirstHunt = FirstHunt.from_events(config.get_value("demo", "hunt_events", null))
	var events: Variant = config.get_value("demo", "life_events", null)
	if restored == null or not events is Array or events.size() > LifeRun.MAX_EVENTS:
		demo_save_error = "Invalid checkpoint preserved. Use Replay demo to explicitly replace it."
		return
	var life := LifeRun.new()
	for event: Variant in events:
		if not event is String or not life.apply(event):
			demo_save_error = "Invalid life journal preserved. Use Replay demo to explicitly replace it."
			return
	var start: AcademyStart = AcademyStart.new(life.life, true)
	if config.has_section_key("demo", "start_events") or config.has_section_key("demo", "start_body") or config.has_section_key("demo", "start_legacy"):
		start = AcademyStart.from_events(config.get_value("demo", "start_body", null), config.get_value("demo", "start_legacy", null), config.get_value("demo", "start_events", null))
		if start == null or start.body_number != life.life:
			demo_save_error = "Invalid academy journal preserved. Checkpoint not replaced."
			return
	var roster := CharacterRoster.new()
	if config.has_section_key("demo", "population") and not roster.restore(config.get_value("demo", "population")):
		demo_save_error = "Invalid character registry preserved. Checkpoint not replaced."
		return
	if config.has_section_key("demo", "population"):
		for actor: DemoActor in villagers:
			if roster.profile(actor.actor_name).is_empty():
				demo_save_error = "Character registry is missing a resident. Checkpoint preserved."
				return
	var world := WorldSimulation.new(731914, life.life, life.phase == "alive")
	var world_clock: Variant = config.get_value("demo", "simulation_clock", 0.0)
	if not (world_clock is float or world_clock is int) or not is_finite(float(world_clock)) or float(world_clock) < 0 or float(world_clock) >= world.day_seconds():
		demo_save_error = "Invalid world clock preserved. Checkpoint not replaced."
		return
	if config.has_section_key("demo", "simulation"):
		world = WorldSimulation.from_snapshot(config.get_value("demo", "simulation"))
		if world == null or world.status()["body_number"] != life.life or world.status()["body_alive"] != (life.phase == "alive"):
			demo_save_error = "Invalid world simulation preserved. Checkpoint not replaced."
			return
	var pressure := AmbushDirector.new()
	pressure.configure(world.pressure_policy())
	if config.has_section_key("demo", "simulation_pressure"):
		var achievement: Dictionary = world.pressure_achievement()
		if not pressure.restore(config.get_value("demo", "simulation_pressure")) or not pressure.status()["active"] or not world.status()["body_alive"] or pressure.status()["target_body"] != world.body_id() or achievement.get("achiever_kind") != "player" or achievement.get("achiever_id") != world.body_id():
			demo_save_error = "Invalid simulation pressure preserved. Checkpoint not replaced."
			return
	var creator := CharacterCreator.new(life.life)
	if config.has_section_key("demo", "characters"):
		if not creator.restore(config.get_value("demo", "characters")) or creator.current_body() != life.life or creator.current()["role"] != start.role:
			demo_save_error = "Invalid per-body character definition preserved. Checkpoint not replaced."
			return
	elif not start.role.is_empty():
		creator.set_role(start.role)
	var practice := AcademyPractice.new()
	if config.has_section_key("demo", "academy_practice") and not practice.restore(config.get_value("demo", "academy_practice"), life.life):
		demo_save_error = "Invalid manual academy lesson journal. Checkpoint preserved."
		return
	var saved_luck := V1Luck.new()
	if config.has_section_key("demo", "v1_luck"):
		if not saved_luck.restore(config.get_value("demo", "v1_luck")):
			demo_save_error = "Invalid saved luck journal. Checkpoint preserved; no reroll."
			return
		var character_entries: Dictionary = creator.snapshot()["entries"]
		for command: Dictionary in saved_luck.snapshot()["commands"]:
			if command["kind"] in ["request", "draw"] and (not character_entries.has(command["body_id"]) or character_entries[command["body_id"]]["role"] != "extra"):
				demo_save_error = "Player draw admission request belongs to a missing/non-extra body."
				return
		for receipt: Dictionary in saved_luck.snapshot()["receipts"]:
			if not character_entries.has(receipt["body_id"]) or character_entries[receipt["body_id"]]["role"] != "extra":
				demo_save_error = "Saved luck belongs to a missing/non-extra body. Checkpoint preserved."
				return
		if start.role == "extra" and saved_luck.receipt_for("body_%d" % life.life).is_empty():
			demo_save_error = "Saved extra roll missing. Checkpoint preserved; no reroll."
			return
	if not roster.seed_initial_profiles():
		demo_save_error = "Character roster enrichment failed. Checkpoint not replaced."
		return
	var local_judge := LocalLifeSettlement.new()
	var reviewed := StructuralReview.new()
	var basket_state: Dictionary = CreationBasket.new().snapshot()
	if config.has_section_key("demo", "player_creation"):
		var player: Variant = config.get_value("demo", "player_creation")
		var validator := CreationBasket.new(saved_luck)
		if not player is Dictionary or player.get("owner") != "player" or EraLedger.canonical(player.get("luck")) != EraLedger.canonical(config.get_value("demo", "v1_luck")) or not reviewed.restore(player.get("review")) or not validator.restore(player.get("basket")):
			demo_save_error = "Invalid player-scoped creation record. Checkpoint preserved."
			return
		if config.get_value("demo", "v1_features", 0) == 4 and (not local_judge.restore(player.get("local_settlement")) or int(local_judge.cursors["life"]) > life.journal.size() or int(local_judge.cursors["hunt"]) > restored.journal.size()):
			demo_save_error = "Invalid local provisional settlement record. Checkpoint preserved."
			return
		for funding: Dictionary in validator.snapshot().get("fundings", []):
			if local_judge.receipts.get(funding["packet"]["body_id"]) != funding["packet"]:
				demo_save_error = "Local funding receipt missing from player journal."
				return
		basket_state = validator.snapshot()
	var transition_body: int = 1
	for action: String in life.journal:
		if action.begins_with("v1_body:"):
			var purchased: bool = false
			for entitlement: Dictionary in basket_state["entitlements"]:
				purchased = purchased or (entitlement.get("kind") == "body" and entitlement.get("body_id") == "body_%d" % transition_body and entitlement.get("band") == action.trim_prefix("v1_body:"))
			if not purchased:
				demo_save_error = "Unpaid v1 banded rebirth. Checkpoint preserved."
				return
		if action.begins_with("body:") or action.begins_with("v1_body:"):
			transition_body += 1
	if config.get_value("demo", "v1_features", 0) < 4:
		# Older saves have no spatial/combat/world/opportunity history. Do NOT
		# rescan their old journals against the definition that happens to exist now.
		local_judge.cursors = {"life": life.journal.size(), "hunt": restored.journal.size()}
		local_judge.bodies["body_%d" % life.life] = {"definitions": {}, "hashes": [], "events": [], "sources": [], "dropped": 0, "legacy_gap": true}
	if life.life > 1 or life.phase != "alive":
		reviewed.mark_first_death()
	# Power restore validates all state in a temporary runtime before adoption.
	if config.has_section_key("demo", "v1_powers") and not power_bench.restore(config.get_value("demo", "v1_powers"), saved_luck, life.life, basket_state["entitlements"], config.get_value("demo", "v1_features", 0) < 3):
		demo_save_error = "Invalid native power state. Checkpoint preserved."
		return
	# Only adopt after ALL independent journals and the simulation validate.
	simulation = world
	ambush_director = pressure
	_simulation_clock = float(world_clock)
	_clear_simulation_visuals()
	_refresh_simulation_visuals()
	hunt = restored
	run = life
	academy_start = start
	character_creator = creator
	extra_luck = saved_luck
	structural_review = reviewed
	local_settlement = local_judge
	_bind_creation_services()
	creation_basket.restore(basket_state)
	academy_practice = practice
	population = roster
	_clear_regional_characters()


func _show_entry_menu() -> void:
	if academy_start.role.is_empty():
		show_menu("EDENVALE  /  CHOOSE THIS BODY'S ROLE", "Hero, villain or extra: your previous life does not lock this choice. Roles are expectations, not a fixed story or automatic victory.\n\nFresh bodies begin at Linden Academy. Stay, withdraw or walk away immediately. Attendance never gates the village or hunt.\n\nHuman models remain temporary stylised placeholders; CC0 reference bases are not final replacements. Extras commit one saved draw: 60% weak T1 / 30% strong T1 / 9% T2 / 1% T3. Unbuilt or exhausted pools leave a visible pending grant, never block rebirth or grant a fake power.", [{"id": "start_role:hero", "text": "Hero"}, {"id": "start_role:villain", "text": "Villain"}, {"id": "start_role:extra", "text": "Extra"}, {"id": "close", "text": "Explore first / choose later"}])
	else:
		show_menu("EDENVALE  /  YOUR LIFE CONTINUES", "Role: %s · Academy: %s\n\nThe academy and trail contract are optional. There is no mandatory ending. Local NPC work and workshop experiments now run in a prototype world simulation. The wider open world, advanced crafting and hosted Judge remain unfinished." % [academy_start.role, academy_start.membership], [{"id": "close", "text": "Continue"}, {"id": "academy_menu", "text": "Academy choices"}])


func _show_academy_menu() -> void:
	if academy_start.role.is_empty():
		_show_entry_menu()
		return
	var choices: Array = [{"id": "academy_practice", "text": "Manual blade lesson / no automatic rewards"}, {"id": "character_creator", "text": "Define this character / traits"}, {"id": "close", "text": "Return to exploration"}]
	if academy_start.membership == "undecided":
		choices.push_front({"id": "academy_leave", "text": "Leave immediately / no fee"})
		choices.push_front({"id": "academy_enroll", "text": "Stay / enroll voluntarily"})
	elif academy_start.membership == "enrolled":
		choices.push_front({"id": "academy_leave", "text": "Withdraw / no penalty"})
	var text: String = "Role: %s · Academy: %s\n\nYou control your path. Staying enrolls you; it does not award Faith, research or techniques. You can explore while enrolled and explicitly withdraw later.\n\nThis prototype offers movement and sword practice. Property-based experiments are available at the village workshop. Full classes, player spell combat, pills and advanced crafting are not built yet. The displayed school exterior is a temporary supplied building mesh." % [academy_start.role, academy_start.membership]
	if academy_start.role == "extra":
		choices.push_front({"id": "extra_luck", "text": "View saved extra draw / pending grants"})
		text += "\n\n" + _extra_luck_summary() + " Existing demo Echo is starter test equipment, not this draw."
	text += "\n\nResidents: %d persistent profiles (%d generated drafts, %d existing authored). Bodies reuse temporary models; no hosted NPC inference is running. Definitions remain drafts until the v1 semantic/tokenizer reviewer is connected; the v1 rules themselves are approved." % [population.report()["registered"], population.report()["generated"], population.report()["authored"]]
	show_menu("LINDEN ACADEMY  /  OPTIONAL", text, choices)


func _observe_local_life() -> void:
	_bind_recorders()
	local_settlement.bind_sources(run.life, structural_review.current(run.life)["approval"])
	local_settlement.observe(run.life, structural_review.current(run.life)["approval"], Array(run.journal), Array(hunt.journal))


func _settle_local_life(retry: bool = false) -> void:
	if run.phase != "judgment":
		return
	_observe_local_life()
	var packet: Dictionary = local_settlement.settle(run.life, run.death_reason, retry)
	if packet.get("result", {}).get("status") == "provisional":
		var credited: Dictionary = creation_basket.credit_provisional(packet)
		if not credited.get("ok", false):
			notice.text = "Local provisional result not credited: " + str(credited.get("error"))
	_save()


func judgment() -> void:
	_flush_spatial()
	_close_opportunity()
	structural_review.mark_first_death()
	_sync_simulation_body()
	ambush_director.stop()
	_ambush_goals.clear()
	var body_id: String = "body_%d" % run.life
	if not local_settlement.receipts.has(body_id):
		local_settlement.receipts[body_id] = {"body_id": body_id, "provisional": true, "award": 0, "result": {"status": "pending", "provisional": true, "reason": "settlement_source_required"}}
	super.judgment()
	title.text = "LOCAL PROVISIONAL / LEGACY PREVIEW"
	var packet: Dictionary = local_settlement.receipts.get("body_%d" % run.life, {})
	var result: Dictionary = packet.get("result", {})
	var local_text: String = "Frozen adapter / source=%s: %s / provisional=true / award=%d. %s" % [str(packet.get("source", "not selected")), str(result.get("status", "pending")), int(packet.get("award", 0)), str(result.get("reason", "Provisional only; never confirmed."))]
	if packet.get("source") == "manual":
		local_text += "\nScorer: %s / %s" % [packet["scorer"]["identity"], packet["scorer"]["timestamp"]]
	story.text = local_text + "\nPositive awards repay debt first; only the remainder credits the v1 bank. Paid purchases are blocked while debt remains. No model means pending and zero credit, never legacy-score substitution. Live spatial/combat/world/opportunity journals are coverage-gated; this is not semantic approval. Old test economy is shown separately below; it cannot fund the v1 basket.\n\n" + _extra_luck_summary() + "\n\nSimulation: " + str(simulation.status()["era_name"]) + "\n\nLEGACY ONLY:\n" + story.text
	var retry_button := Button.new()
	retry_button.text = "Retry local settlement (no hosted fallback)"
	retry_button.pressed.connect(func() -> void: choose("local_settle"))
	options.add_child(retry_button)
	var basket_button := Button.new()
	basket_button.text = "V1 creation basket / provisional bank"
	basket_button.pressed.connect(func() -> void: choose("character_creator"))
	options.add_child(basket_button)
	var manual_button := Button.new()
	manual_button.text = "Manual per-act settlement / provisional"
	manual_button.pressed.connect(func() -> void: choose("manual_settlement"))
	options.add_child(manual_button)
	if not _purchased_rebirth_band().is_empty():
		var rebirth_button := Button.new()
		rebirth_button.text = "Rebirth in purchased band: " + _purchased_rebirth_band()
		rebirth_button.pressed.connect(func() -> void: choose("v1_rebirth"))
		options.add_child(rebirth_button)


func activate_achievement_pressure(ledger: EraLedger, certificate_id: String, approved_pressure_policy: Dictionary) -> bool:
	# Integration boundary for future real research/world simulation. Never called
	# by the local hunt reward, dialogue, elapsed time alone, or player menus.
	var certificate: Dictionary = ledger.achievement_certificate(certificate_id)
	var body_id: String = "body_%d" % run.life
	if run.phase != "alive" or ledger.status()["phase"] != "alive" or ledger.status()["body_id"] != body_id or certificate.get("era") != ledger.status()["world_era"] or certificate.get("achiever_kind") != "player" or certificate.get("achiever_id") != body_id:
		return false
	if not ambush_director.configure(approved_pressure_policy):
		return false
	return ambush_director.start(body_id)


func _refresh_ambush(delta: float) -> void:
	if paused or not ambush_director.status()["active"]:
		return
	ambush_director.tick(delta)
	var eligible: Dictionary = {}
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy) and not enemy.defeated and enemy.position.distance_to(player.position) < 9 and enemy.position.distance_to(enemy.home) <= 13:
			eligible[enemy.identifier] = enemy.position
	_ambush_goals = ambush_director.plan(player.position, facing, eligible, player.position.z > -22)


func _sync_simulation_body() -> void:
	var state: Dictionary = simulation.status()
	if run.phase == "judgment":
		ambush_director.stop()
	if state["body_alive"] and run.phase == "judgment":
		simulation.player_death(run.death_reason if not run.death_reason.is_empty() else "Life ended")
	if not simulation.status()["body_alive"] and run.phase == "alive" and run.life == int(simulation.status()["body_number"]) + 1:
		simulation.begin_body(run.life)


func _tick_simulation(delta: float) -> void:
	if paused or run.phase != "alive" or not is_finite(delta) or delta < 0:
		return
	# A long frame can catch up at most four days; excess stall time is dropped.
	# Pause and time spent outside the application never generate world days.
	_simulation_clock = minf(_simulation_clock + delta, simulation.day_seconds() * 4)
	# Bound catch-up work so a slow frame cannot cause a runaway simulation.
	var steps: int = 0
	while _simulation_clock >= simulation.day_seconds() and steps < 4:
		_simulation_clock -= simulation.day_seconds()
		simulation.step()
		steps += 1
	if steps > 0:
		var achievement: Dictionary = simulation.pressure_achievement()
		if achievement.get("achiever_kind") == "player" and achievement.get("achiever_id") == simulation.body_id() and not ambush_director.status()["active"]:
			if ambush_director.configure(simulation.pressure_policy()):
				ambush_director.start(simulation.body_id())
		_refresh_simulation_visuals()
		_save()


func _show_world_report() -> void:
	show_menu("WORLD CHRONICLE / PROTOTYPE", simulation.summary() + "\n\n20 active seconds = one simulated day. Pause/judgment stops the clock. This is a bounded resource/property sandbox, not the complete civilisation or final economy. The Judge's era naming is still pending integration.", [{"id": "close", "text": "Return to the living world"}, {"id": "accept_hunt", "text": "Track the optional hunt"}])


func _show_experiment_materials(second: bool) -> void:
	var choices: Array = [{"id": "close", "text": "Cancel"}]
	for material: String in WorldSimulation.MATERIALS:
		choices.push_front({"id": ("sim_second:" if second else "sim_first:") + material, "text": material.capitalize()})
	show_menu("WORKSHOP / MATERIAL %d" % (2 if second else 1), "Choose materials, then a procedure. Experiments consume real community stocks. Useful findings can improve cultivation, shelter or wards when adopted. There is no fixed tech-level ladder.\n\n" + simulation.summary(), choices)


func _clear_simulation_visuals() -> void:
	for node: Node3D in _simulation_visuals.values():
		if is_instance_valid(node):
			node.queue_free()
	_simulation_visuals.clear()


func _refresh_simulation_visuals() -> void:
	for site: String in simulation.status()["settlements"]:
		if site == "linden" or _simulation_visuals.has(site):
			continue
		# Existing reserved clearings only: do not cut or move the dense forest.
		var at: Array = WorldSimulation.SITES[site]
		var marker := Node3D.new()
		marker.name = "SimCommunity_" + site
		add_child(marker)
		var shelter: Node3D = SuppliedArt.fit(SuppliedArt.COTTAGE_A, 2.7)
		marker.add_child(shelter)
		marker.position = Vector3(at[0], 0, at[1])
		var label := Label3D.new()
		label.text = "NEW COMMUNITY / " + site.replace("_", " ").to_upper()
		label.position.y = 3.2
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 24
		marker.add_child(label)
		_simulation_visuals[site] = marker


func show_menu(heading: String, text: String, choices: Array, page: String = "dialogue") -> void:
	_flush_spatial()
	_close_opportunity()
	if is_instance_valid(manual_editor):
		manual_editor.hide()
	if is_instance_valid(character_editor):
		character_editor.hide()
	if is_instance_valid(character_directory):
		character_directory.hide()
	super.show_menu(heading, text, choices, page)
	# Six material choices must not push controls below a 720p window. The
	# description remains scrollable; discard the previous menu's grown minimum.
	story_scroll.custom_minimum_size.y = 120 if choices.size() > 4 else 205
	panel.size = Vector2(660, 425)


func _build_character_menus() -> void:
	character_editor = CharacterCreatorPanel.new()
	panel.get_parent().add_child(character_editor)
	character_editor.saved.connect(func() -> void:
		_save()
		_show_academy_menu())
	character_editor.closed.connect(func() -> void:
		if run.phase == "judgment": judgment()
		else: _show_academy_menu())
	character_editor.changed.connect(_save)
	character_editor.before_review.connect(_before_definition_change)
	manual_editor = ManualSettlementPanel.new()
	panel.get_parent().add_child(manual_editor)
	manual_editor.closed.connect(judgment)
	manual_editor.submitted.connect(_apply_manual_submission)
	character_directory = CharacterDirectoryPanel.new()
	panel.get_parent().add_child(character_directory)
	character_directory.closed.connect(pause_menu)


func _show_character_editor() -> void:
	_sync_character_body()
	power_bench.sync_grants(extra_luck, run.life, creation_basket.snapshot()["entitlements"])
	if academy_start.role.is_empty():
		_show_entry_menu()
		return
	show_menu("CHARACTER", "", [])
	panel.hide()
	character_editor.review_service = structural_review
	character_editor.basket_service = creation_basket
	character_editor.open(character_creator)


func _show_character_directory() -> void:
	show_menu("CHARACTER DIRECTORY", "", [])
	panel.hide()
	character_directory.open(population)


func _sync_character_body() -> bool:
	if character_creator.current_body() != run.life:
		if not character_creator.begin_body(run.life):
			return false
	if academy_start.body_number == run.life and not academy_start.role.is_empty():
		return character_creator.set_role(academy_start.role)
	return character_creator.current()["role"].is_empty()


func _clear_regional_characters() -> void:
	for actor: DemoActor in _regional_bodies.values():
		if is_instance_valid(actor):
			actor.queue_free()
	_regional_bodies.clear()
	_population_clock = 0


func _tick_regional_characters(delta: float) -> void:
	if paused:
		return
	_population_clock += delta
	var budget: Dictionary = _character_settings["prototype_streaming"]
	if _population_clock >= float(budget["refresh_seconds"]):
		_population_clock = 0
		var selected: Array[String] = []
		# Filter existing nine identities before applying the explicit extra-body budget.
		for id: String in population.nearby(player.position, float(budget["radius_metres"]), int(population.report()["registered"])):
			if id in ["Imani", "Mira", "Orin", "Tavi", "Edda", "Nia", "Ben", "Sefu", "Lale"]:
				continue
			selected.append(id)
			if selected.size() >= int(budget["maximum_extra_bodies"]):
				break
		for id: String in _regional_bodies.keys():
			if not id in selected:
				_regional_bodies[id].queue_free()
				_regional_bodies.erase(id)
		for id: String in selected:
			if _regional_bodies.has(id):
				continue
			var person: Dictionary = population.profile(id)
			var at: Array = person["position"]
			var actor := DemoActor.new()
			actor.name = id
			actor.identifier = id
			add_child(actor)
			actor.position = Vector3(at[0], at[1], at[2])
			actor.home = actor.position
			actor.setup(person["appearance"]["kind"], person["name"], Color.from_hsv(float(person["appearance"]["palette"]) / 12.0, 0.22, 0.65))
			actor.route = [actor.home, actor.home + Vector3(0.7, 0, 0.5)]
			_regional_bodies[id] = actor
	for actor: DemoActor in _regional_bodies.values():
		actor.tick_villager(delta)
		population.move(actor.identifier, actor.position)


func close_menu() -> void:
	if is_instance_valid(manual_editor):
		manual_editor.hide()
	if is_instance_valid(character_editor):
		character_editor.hide()
	if is_instance_valid(character_directory):
		character_directory.hide()
	super.close_menu()


func _sync_extra_luck() -> bool:
	var pool: Variant = JSON.parse_string(FileAccess.get_file_as_string(V1_POWER_POOL))
	if V1Luck.checked_pool(pool).is_empty() or V1Rulebook.rules().is_empty():
		return false
	var history: Array = extra_luck.snapshot()["commands"]
	var latest: Dictionary = {}
	for command: Dictionary in history:
		if command["kind"] == "pool":
			latest = command["pool"]
	if latest != pool and not extra_luck.rebuild(pool):
		return false
	if academy_start.body_number != run.life or academy_start.role != "extra":
		return true
	var body_id: String = "body_%d" % run.life
	if not extra_luck.receipt_for(body_id).is_empty():
		return true
	var entropy: PackedByteArray = Crypto.new().generate_random_bytes(4)
	if entropy.size() != 4:
		return false
	var seed_value: int = entropy.hex_encode().hex_to_int() & 2147483647
	return extra_luck.draw(body_id, simulation.status()["era_id"], seed_value).get("ok") == true


func _extra_luck_summary() -> String:
	var receipt: Dictionary = extra_luck.receipt_for("body_%d" % run.life)
	if receipt.is_empty():
		return "No extra draw for this body. Only extras receive this free draw."
	if receipt["status"] == "awaiting_admission":
		return "PLAYER DRAW REQUEST SAVED / waiting for pending capacity. No roll consumed. FIFO survives death and reload."
	if receipt["status"] == "pending":
		return "SAVED EXTRA DRAW / PENDING T%d (%s). No power awarded. This does not block exploration, academy choices or rebirth." % [int(receipt["original_rolled_tier"]), receipt["bucket"]]
	var entry: Dictionary = PowerRuntime.catalogue().get(receipt["power_id"], {})
	var summary: String = "Saved extra grant: %s / T%d." % [receipt["power_id"], int(receipt["granted_tier"])]
	if not entry.is_empty():
		summary += "\n%s\nLimitation: %s\nCost %d focus / cooldown %ds / duration %ds / max %d use(s) in First Hunt. Focus 12 per body, no recharge. Aim within 2.5 m; no living targets." % [entry["effect"], entry["limitation"], int(entry["focus_cost"]), int(entry["cooldown_seconds"]), int(entry["duration_seconds"]), int(entry["uses_per_scene"])]
	return summary


func _show_extra_luck() -> void:
	var lines: Array[String] = [_extra_luck_summary(), "", "One guaranteed engine draw per extra body. Odds: 60% weak T1 / 30% strong T1 / 9% T2 / 1% T3. Debt does not suppress or downgrade it. No reroll or duplicate power in the same player/era.", "", "Pending grants resolve FIFO on a published eligible pool before new draws. Eight-power playtest tranche: six T1 and two T2. T3 stays pending. All other catalogue proposals remain ineligible. Maximum three committed pending grants per PLAYER, surviving death. Further unrolled admission requests remain player-owned FIFO; they do not reroll or block rebirth. Launch still requires40 built powers; eight is playtest admission only. Use R to activate an awarded power, G to cycle; V holds samples at the power bench or manually marks a visited place elsewhere."]
	for receipt: Dictionary in extra_luck.snapshot()["receipts"]:
		lines.append("\n%s / era %s / %s\nOriginal T%d · bucket %s · seed %d · roll %d\nOriginal pool: %s\nReason: %s" % [receipt["body_id"], receipt["era_id"], receipt["status"], int(receipt["original_rolled_tier"]), receipt["bucket"], int(receipt["seed"]), int(receipt["roll"]), receipt["original_pool_version"], receipt.get("reason", "granted")])
	show_menu("EXTRA LUCK / SAVED DRAW RECEIPTS", "\n".join(lines), [{"id": "close", "text": "Continue this life"}, {"id": "academy_menu", "text": "Role / academy"}])


func _show_academy_practice() -> void:
	var choices: Array = [{"id": "close", "text": "Return to practice / exploration"}, {"id": "academy_menu", "text": "Academy choices"}]
	if academy_practice.stage(run.life) == "not_started":
		choices.push_front({"id": "practice_start", "text": "Start the optional manual lesson"})
	show_menu("ACADEMY / MANUAL BLADE LESSON", academy_practice.instructions(run.life) + "\n\nThe practice dummy is beside the north gate, not in the forest. Face it and use left mouse/J; sword contact occurs after wind-up and every swing has recovery. Withdraw with movement, then return for another aimed contact. Enrollment is optional.\n\nNo auto-training, Faith, stat increase or paid muscle-memory carry is awarded. Your previous bodies' lesson records remain private; a new body must perform its own movement.", choices)


func _tick_academy_practice(moved: bool) -> void:
	if paused or run.phase != "alive" or not moved or academy_practice.stage(run.life) != "retreat":
		return
	var offset: Vector3 = player.position - Vector3(-4.7, 0, -12.8)
	offset.y = 0
	if offset.length() > 3.2 and offset.length() <= 8 and absf(player.position.y) < 1.0 and attack_cooldown <= 0:
		if academy_practice.apply(run.life, "retreat"):
			notice.text = academy_practice.instructions(run.life)
			_save()


func _unhandled_input(event: InputEvent) -> void:
	if not paused and run.phase == "alive" and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			power_bench.sync_grants(extra_luck, run.life, creation_basket.snapshot()["entitlements"] if creation_basket != null else [])
			_bind_recorders() # sync_grants may have replaced the per-body runtime
			var result: Dictionary = power_bench.activate(camera, player, true, false)
			notice.text = ("%s · cost %d focus · %s" % [result["id"], result["cost"], result["limitation"]]) if result.get("ok") == true else "Power: " + str(result.get("reason", "unavailable"))
			_save()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_G:
			notice.text = "Selected power: %s · focus %d/12 per body (no recharge)" % [power_bench.select_next(), power_bench.runtime.focus]
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_V:
			notice.text = power_bench.prepare(player.global_position)
			_save()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func controls_text() -> String:
	return super.controls_text() + "\nR — activate awarded native power (aim within 2.5 m; costs/cooldowns apply)\nG — cycle awarded powers\nV — hold/replace prepared samples at power bench; elsewhere mark visited place\nPower bench: beside village workshop. Focus: 12/body, no recharge. Uses limited per First Hunt scene."


func _backup_before_replay() -> bool:
	# Even explicit replay cannot destroy a refused file after a failed backup.
	if _refused_save_path.is_empty() or not FileAccess.file_exists(_refused_save_path):
		return true
	var source_hash: String = FileAccess.get_sha256(_refused_save_path)
	if source_hash.length() != 64:
		demo_save_error = "Replay blocked: refused checkpoint cannot be read for backup verification."
		return false
	if FileAccess.file_exists(refused_save_backup) and FileAccess.get_sha256(refused_save_backup) == source_hash:
		return true
	var backup: String = _refused_save_path + ".refused-replay-%d.bak" % Time.get_ticks_usec()
	if DirAccess.copy_absolute(_refused_save_path, backup) != OK:
		demo_save_error = "Replay blocked: refused checkpoint backup still cannot be secured. Original untouched."
		return false
	if FileAccess.get_sha256(backup) != source_hash:
		demo_save_error = "Replay blocked: refused checkpoint backup verification failed."
		return false
	refused_save_backup = backup
	return true


func _bind_creation_services() -> void:
	creation_basket = CreationBasket.new(extra_luck, _creation_authority, _persist_creation)
	_bind_recorders()


func _creation_authority() -> Dictionary:
	var record: Dictionary = structural_review.current(run.life)["approval"]
	var draft: Dictionary = record.get("draft", {}).duplicate(true)
	if is_instance_valid(character_editor) and character_editor.visible:
		draft = character_editor.review_form()
	else:
		var stored: Dictionary = character_creator.current()["draft"]
		for key: String in stored:
			draft[key] = stored[key]
	var draw: Dictionary = extra_luck.receipt_for("body_%d" % run.life)
	return {"body_id": "body_%d" % run.life, "role": academy_start.role, "era_id": simulation.status()["era_id"], "seed": int(draw.get("seed", 0)), "approval": record, "draft_hash": EraLedger.canonical(draft).sha256_text(), "era_stations": [], "sovereignty": false}


func _persist_creation(image: Dictionary) -> Error:
	if not persistence:
		return ERR_UNAVAILABLE
	return write_checkpoint(creation_save_path, image)


func _bind_recorders() -> void:
	if not run.action_recorded.is_connected(_observe_local_life):
		run.action_recorded.connect(_observe_local_life)
	if not hunt.action_recorded.is_connected(_observe_local_life):
		hunt.action_recorded.connect(_observe_local_life)
	if not simulation.evidence_recorded.is_connected(_world_evidence):
		simulation.evidence_recorded.connect(_world_evidence)
	if not academy_start.evidence_recorded.is_connected(_academy_evidence):
		academy_start.evidence_recorded.connect(_academy_evidence)
	if not academy_practice.evidence_recorded.is_connected(_practice_evidence):
		academy_practice.evidence_recorded.connect(_practice_evidence)
	if is_instance_valid(power_bench):
		if not power_bench.runtime.evidence_recorded.is_connected(_power_evidence):
			power_bench.runtime.evidence_recorded.connect(_power_evidence)
		if not power_bench.evidence_recorded.is_connected(_power_evidence):
			power_bench.evidence_recorded.connect(_power_evidence)


func _evidence(source: String, action: String, scorable: bool = true, detail: Dictionary = {}) -> void:
	local_settlement.capture(run.life, structural_review.current(run.life)["approval"], source, action, scorable, detail)


func _world_evidence(event: Dictionary) -> void:
	var data: Dictionary = event["data"]
	var is_player: bool = str(data.get("actor", "")) == "body_%d" % run.life or data.get("achiever_kind") == "player"
	_evidence("world", event["kind"], is_player, event)


func _academy_evidence(action: String) -> void:
	_evidence("academy", action, not action.begins_with("role:"))


func _practice_evidence(event: Dictionary) -> void:
	# Outcome/context of already-recorded sword/movement actions, not a second award.
	_evidence("practice", str(event["action"]), false, event)


func _power_evidence(event: Dictionary) -> void:
	_evidence("power", str(event.get("action", "activation")), true, event)


func _before_definition_change() -> void:
	_flush_spatial()
	_close_opportunity()
	_observe_local_life()


func _sample_spatial() -> void:
	if not _spatial_ready:
		_spatial_anchor = player.position
		_spatial_ready = true
	if player.position.distance_to(_spatial_anchor) >= 1.0:
		_flush_spatial()


func _flush_spatial() -> void:
	if not _spatial_ready or not is_instance_valid(player) or player.position.distance_to(_spatial_anchor) < 0.001:
		return
	var at: Vector3 = player.position
	if Vector2(at.x - _spatial_anchor.x, at.z - _spatial_anchor.z).length() < 0.001:
		_spatial_anchor = at # gravity/ground snapping alone is not a player act
		return
	_evidence("spatial", "movement", true, {"from": [_spatial_anchor.x, _spatial_anchor.y, _spatial_anchor.z], "to": [at.x, at.y, at.z], "distance": _spatial_anchor.distance_to(at)})
	_spatial_anchor = at


func _tick_opportunity(delta: float, active: bool) -> void:
	# Only active, unpaused play within an offered interaction. Idle/travel outside
	# range and time in menus never become passivity evidence.
	var target: String = nearest() if active and not paused and run.phase == "alive" else ""
	if target != _opportunity_target:
		_close_opportunity()
		if not target.is_empty():
			_opportunity_target = target
			_evidence("opportunity", "offered", false, {"target": target})
	if not _opportunity_target.is_empty() and is_finite(delta) and delta > 0:
		_opportunity_elapsed += minf(delta, 1.0) # stalls are not active play


func _close_opportunity() -> void:
	if _opportunity_target.is_empty():
		return
	_evidence("opportunity", "closed", false, {"target": _opportunity_target, "eligible_active_seconds": _opportunity_elapsed})
	_opportunity_elapsed = 0
	_opportunity_target = ""


func _purchased_rebirth_band() -> String:
	if creation_basket != null:
		for entitlement: Dictionary in creation_basket.snapshot()["entitlements"]:
			if entitlement.get("kind") == "body" and entitlement.get("body_id") == "body_%d" % run.life:
				return entitlement["band"]
	return ""


func _show_manual_settlement() -> void:
	if run.phase != "judgment":
		return
	_observe_local_life()
	var prepared: Dictionary = local_settlement.prepare_manual(run.life, run.death_reason)
	if prepared.get("ok") != true:
		notice.text = "Manual settlement blocked: " + str(prepared.get("reason", "bridge unavailable"))
		return
	show_menu("MANUAL", "", [])
	panel.hide()
	manual_editor.open(prepared["request"])


func _apply_manual_submission(submission: Dictionary) -> void:
	if run.phase != "judgment":
		return
	var result: Dictionary = local_settlement.submit_manual(run.life, run.death_reason, submission)
	if not result.get("ok", false):
		manual_editor.feedback.text = "Rejected: " + str(result.get("error")) + ". No credit."
		return
	var credited: Dictionary = creation_basket.credit_provisional(result["packet"])
	manual_editor.feedback.text = JSON.stringify(credited) + " / source=manual / provisional=true"
	_save()
