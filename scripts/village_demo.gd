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
const DEMO_SAVE: String = "user://ash_echo_first_hunt_v1.cfg"
const POINTS: Dictionary = {
	"Imani": Vector3(2.4, 0, -13.8), "Board": Vector3(4.8, 0, -12.8),
	"Mira": Vector3(5.2, 0, 1.8), "Orin": Vector3(-5.2, 0, 9.6),
	"Tavi": Vector3(-6.7, 0, -7), "Shrine": Vector3(-4.5, 0, 17)
}
const LINES: Dictionary = {
	"Mira": "Mira / market keeper\n\nWelcome to Linden Vale. Imani needs a hand clearing the north trail. The slimes look harmless, but wait until they start hopping!\n\nNeed a rest? A warm meal restores health, not Echo charges.",
	"Orin": "Orin / elder and former teacher\n\nWatch a orc's shoulder. When its club rises, step back. Strike during its recovery.\n\nI've watched generations take that road. We remember what people did here, stranger. Not who their souls might have been.",
	"Tavi": "Tavi / woodworker\n\nThe little ones race around the square. They know not to cross the gate.\n\nTake a practice swing at the straw dummy before hunting. A missed swing still needs time to recover.",
	"Nia": "Nia / child\n\nI'm winning our race! Ben says a slime could beat us. I think he's making that up. We stay inside the village fence.",
	"Ben": "Ben / child\n\nOne day I'll see the old pass. Not today though. Granny says the village needs explorers who come home, too.",
	"Edda": "Edda / elder gardener\n\nThose orcs keep trampling the forest herbs. Give them room when they wind up that club. A step backward is not a defeat.",
	"Sefu": "Sefu / farmer\n\nThese wheat rows won't harvest themselves. Clear the trail and we can take our goods to the next town again.",
	"Lale": "Lale / villager\n\nI always stop by the well before the afternoon work. There's no hurry in the square."
}
var hunt := FirstHunt.new()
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


func _ready() -> void:
	# Keep application/config name stable so existing user:// save folders remain reachable.
	get_window().title = "Edenvale — The First Hunt"
	get_tree().auto_accept_quit = false
	get_window().content_scale_size = Vector2i(1280, 720)
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	_register_movement()
	_load_preferences()
	_build_world()
	_build_player()
	_build_ui()
	_build_demo_ui()
	_load_demo()
	_spawn_encounters()
	_sync_body()
	if run.phase == "judgment":
		judgment()
	else:
		show_menu("EDENVALE  /  THE FIRST HUNT", "A playable low-poly demo\n\nLinden Vale is alive: meet its villagers, take Imani's contract at the north gate, then hunt two slimes and two orcs in Bramblewood. Return to earn your first 12 coins.\n\nWASD move · mouse look · Space jump · E talk\nLeft mouse / J sword · Right mouse / K Echo\nEsc releases the mouse and opens Settings.\n\nYour blade is ready. The village is safe. This demo uses its own checkpoint; your older refuge save is untouched.", [{"id": "close", "text": "Enter Linden Vale"}, {"id": "settings", "text": "Settings / controls"}])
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
	block(sword_pivot, Vector3(0, 0.36, 0), Vector3(0.07, 0.66, 0.035), Color("cddbd7"))
	block(sword_pivot, Vector3(-0.043, 0.36, 0), Vector3(0.015, 0.65, 0.041), Color("f1e9cf"))
	block(sword_pivot, Vector3(0, 0.03, 0), Vector3(0.32, 0.055, 0.09), GOLD)
	block(sword_pivot, Vector3(0, -0.10, 0), Vector3(0.07, 0.2, 0.07), Color("5e4636"))
	block(sword_pivot, Vector3(0, -0.22, 0), Vector3(0.11, 0.06, 0.10), GOLD)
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
	var layer := CanvasLayer.new()
	add_child(layer)
	# Lower layer than menu; non-interactive gameplay readouts only.
	layer.layer = 0
	objective_label = Label.new()
	objective_label.position = Vector2(26, 594)
	objective_label.add_theme_font_size_override("font_size", 19)
	objective_label.add_theme_color_override("font_color", Color("ffe1a1"))
	objective_label.add_theme_constant_override("outline_size", 6)
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(objective_label)
	region_label = Label.new()
	region_label.position = Vector2(1020, 24)
	region_label.size.x = 235
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	region_label.add_theme_font_size_override("font_size", 19)
	layer.add_child(region_label)
	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.7, 0.15, 0.08, 0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vignette)


func _physics_process(delta: float) -> void:
	_camera_update()
	for actor: DemoActor in villagers:
		actor.freeze(paused)
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy):
			enemy.freeze(paused)
	view_animator.speed_scale = 0 if paused else 1
	if paused:
		player.velocity = Vector3.ZERO
		return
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
		actor.tick_villager(delta)
	for enemy: DemoActor in enemies:
		if is_instance_valid(enemy):
			_tick_enemy(enemy, delta)
	_update_hud()


func _tick_enemy(enemy: DemoActor, delta: float) -> void:
	if enemy.defeated:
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
	elif distance < 1.65 and enemy.state_time > 0.35:
		enemy.state = "attack"
		enemy.state_time = 0
		enemy.attack_resolved = false
		enemy.hp_label.modulate = Color("ffb36b")
		enemy.play_clip("attack")
		enemy.rotation.y = atan2(-flat.x, -flat.z)
	elif distance < 9 and _clear_sight(enemy.global_position + Vector3.UP, player.global_position + Vector3.UP):
		enemy.walk_toward(player.position, 1.55 if enemy.kind == "slime" else 2.15, delta)
	else:
		enemy.walk_toward(enemy.home, 1.1, delta)


func _clear_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _hurt_player() -> void:
	if hurt_cooldown > 0 or run.phase != "alive" or paused:
		return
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
		dummy_hits += 1
		_sound("sword-hit", -12)
		notice.text = "Dummy hit %d / wind-up → contact → recovery. Monsters can be interrupted, too." % dummy_hits
		_sparks(Vector3(-4.7, 1.4, -12.8), Color("e7ca7e"))


func _damage_enemy(enemy: DemoActor, amount: int) -> void:
	if enemy.defeated:
		return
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
	for id: String in ["Board", "Shrine"]:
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
	return result


func use_nearest() -> void:
	if paused:
		return
	var id: String = nearest()
	var back: Dictionary = {"id": "close", "text": "Back to the village"}
	if id in ["Imani", "Board"]:
		if hunt.reported:
			show_menu("Imani / the trail is safe", "Twelve coins, honestly earned. You've seen the core of this demo: a living village, readable combat, a hunt, and a return home.\n\nThe old pass stays closed for now. You can keep exploring, or start a fresh demo from the pause menu.", [back])
		elif hunt.complete() and hunt.accepted:
			show_menu("Imani / welcome home", "Two slimes and two orcs cleared. Not a scratch on the village.\n\nReport your success to receive 12 coins and the Trailkeeper badge. These are demo rewards, not Faith.", [{"id": "report_hunt", "text": "Complete contract / claim reward"}, back])
		else:
			show_menu("THE FIRST HUNT", "Ranger Imani\n\nSlimes have spread onto the trail, and two orcs are raiding the herb clearings beyond. Clear the four marked encounters, then return here.\n\nTry the straw dummy first. Sword has wind-up and recovery. Watch enemy tells, keep moving, and use Echo when surrounded. Monsters will not pursue you through the village gate.\n\nReward: 12 coins and a Trailkeeper badge.", [{"id": "accept_hunt", "text": "Accept the beginner contract" if not hunt.accepted else "Continue the hunt"}, back])
	elif id == "Shrine":
		show_menu("The village shrine", "An optional glimpse of Edenvale's life loop: the world remembers deeds, not souls. Ending a life leads to judgment. Faith alone determines which body is affordable; unused positive Faith expires and debt carries.\n\nHunt coins do not purchase bodies. Your contract and cleared trail survive this choice.", [{"id": "die", "text": "End this life / face judgment"}, back])
	elif LINES.has(id):
		var choices: Array = [back]
		if id == "Mira":
			choices.push_front({"id": "meal", "text": "Share a free warm meal / heal", "enabled": run.health < run.max_health()})
		if id in ["Mira", "Tavi", "Orin"]:
			run.apply("talk:" + id.to_lower())
		if id == "Orin" and not run.studied and not (run.era in run.research_eras):
			choices.push_front({"id": "study", "text": "Study with Orin / +2 Faith once per era"})
		show_menu(id, LINES[id], choices)
	_save()


func choose(id: String) -> void:
	if id == "accept_hunt":
		hunt.apply("accept")
		close_menu()
		notice.text = "Contract tracked. Follow the north trail through the timber gate."
		_sound("confirm", -12)
	elif id == "report_hunt":
		if hunt.apply("report"):
			_sound("confirm", -10)
			show_menu("DEMO COMPLETE  /  TRAILKEEPER", "You returned to Linden Vale.\n\n4 encounters cleared · 12 coins earned · Trailkeeper badge\n\nThis is the end of The First Hunt, not the end of your character. Talk to the villagers, visit the shrine, or explore the trail at your own pace.\n\nBeyond the old pass: more lives, more choices, and a world shaped by what people leave behind. Those future areas are not playable in this demo.", [{"id": "close", "text": "Stay in Linden Vale"}, {"id": "reset_confirm", "text": "Replay the demo..."}])
	elif id == "meal":
		run.apply("rest")
		close_menu()
		notice.text = "Warm food, a quiet moment. Health restored. Echo charges are unchanged."
	elif id == "reset_confirm":
		show_menu("Replay The First Hunt?", "This replaces only this demo's checkpoint. The older refuge and 2D saves stay untouched.", [{"id": "reset", "text": "Start a fresh demo"}, {"id": "close", "text": "Cancel"}])
	elif id == "reset":
		run = LifeRun.new()
		hunt = FirstHunt.new()
		demo_save_error = ""
		_spawn_encounters()
		_sync_body()
		close_menu()
	else:
		super.choose(id)
	_save()
	_update_hud()


func _update_hud() -> void:
	if not is_instance_valid(objective_label):
		return
	status.text = "  EDENVALE  /  THE FIRST HUNT\n  HP %d/%d   |   Echo %d  /  %.1fs   |   Coins %d   |   Life %d" % [run.health, run.max_health(), run.energy, run.pulse_cooldown, hunt.coins, run.life]
	objective_label.text = hunt.objective()
	var region: String = "LINDEN VALE\nSafe village" if player.position.z > -21 else "BRAMBLEWOOD\nBeginner hunting grounds"
	if player.position.z > -21 and not world_builder.layout.in_village(Vector2(player.position.x, player.position.z)):
		region = "VILLAGE WOODLAND\nSafe outskirts"
	region_label.text = region
	var id: String = nearest()
	prompt.text = "[E] " + id if not id.is_empty() else ("Left mouse: sword  ·  Right mouse: Echo  ·  Watch for attack tells" if player.position.z < -21 else "North gate → Imani's contract  ·  Esc: settings / controls")
	if not demo_save_error.is_empty():
		notice.text = demo_save_error


func _sync_body() -> void:
	player.position = Vector3(0, 0.1, 15)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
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
	show_menu("THE FIRST HUNT / PAUSED", "Village → contract → forest → hunt → return\n\nControls are view-only in Settings, with live sensitivity, FOV and invert-Y. No gameplay touch buttons.\n\nProgress saves to a separate demo checkpoint. Loading places you safely in the village; cleared encounters and rewards persist.\n\n" + hunt.objective() + "\n\n" + demo_save_error, [{"id": "close", "text": "Resume"}, {"id": "settings", "text": "Settings"}, {"id": "reset_confirm", "text": "Replay demo..."}], "pause")


func _save() -> void:
	if not persistence or not demo_save_error.is_empty():
		return
	if write_checkpoint(DEMO_SAVE) != OK:
		demo_save_error = "Checkpoint could not be saved. Progress is in memory for this session."


func write_checkpoint(path: String) -> Error:
	var config := ConfigFile.new()
	config.set_value("demo", "version", 1)
	config.set_value("demo", "hunt_events", Array(hunt.journal))
	config.set_value("demo", "life_events", Array(run.journal))
	# Atomic replacement of a small checkpoint. Never touch older save paths.
	var temporary: String = path + ".tmp"
	var error: Error = config.save(temporary)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, path)


func _load_demo(path: String = DEMO_SAVE) -> void:
	if not persistence or not FileAccess.file_exists(path):
		return
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_value("demo", "version", 0) != 1:
		demo_save_error = "Unreadable checkpoint preserved. Use Replay demo to explicitly replace it."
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
	hunt = restored
	run = life
