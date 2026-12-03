extends Node3D
## Self-contained low-poly 3D presentation of the deterministic LifeRun model.
## No Dialogic, editor addons, network, imported models or external services.
const SAVE_PATH: String = "user://ash_echo_3d_v1.cfg"
const STATIONS: Dictionary = {
	"mira": Vector3(-6, 0, 2), "cache": Vector3(-8, 0, -1),
	"tavi": Vector3(6, 0, 2), "orin": Vector3(-6, 0, -7),
	"rack": Vector3(-2, 0, -7), "beacon": Vector3(0, 0, -14),
	"shrine": Vector3(8, 0, -8)
}
const GOLD: Color = Color("e6b76a")
const INK: Color = Color("15262e")
var run: LifeRun = LifeRun.new()
var persistence: bool = true
var player: CharacterBody3D
var avatar: Node3D
var blade: MeshInstance3D
var camera: Camera3D
var beacon_flame: MeshInstance3D
var hunter: Node3D
var hunter_hp: int = 0
var facing: Vector3 = Vector3.FORWARD
var paused: bool = true
var attack_cooldown: float = 0.0
var hurt_cooldown: float = 0.0
var stagger: float = 0.0
var swing_time: float = 0.0
var status: Label
var prompt: Label
var notice: Label
var panel: PanelContainer
var title: Label
var story: Label
var options: VBoxContainer
const TOUCH_DIRECTIONS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
var move_buttons: Array[Button] = []
var action_buttons: Array[Button] = []
var _save_error: String = ""


func _ready() -> void:
	# Keep the old pixel-art scenes at their original 320x180 project setting.
	# This scene uses a native, readable 1280x720 UI and full-resolution 3D.
	get_window().auto_accept_quit = false
	get_window().content_scale_size = Vector2i(1280, 720)
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	_register_movement()
	_build_world()
	_build_player()
	_build_ui()
	if persistence and FileAccess.file_exists(SAVE_PATH):
		if not run.load_from(SAVE_PATH):
			_save_error = "Save could not be read. Original file has not been overwritten."
	_sync_body()
	if run.phase == "judgment":
		judgment()
	else:
		show_menu("ASH & ECHO", "THE FIRST REFUGE / 3D PROTOTYPE\n\nA new body is not a new world. Speak to three strangers, choose what to do with the food, and decide whether the beacon deserves a flame.\n\nWASD / arrows: move   Space: jump\nJ / Sword: attack   K / Pulse: power   E / Use: interact\nEsc: menu. On-screen controls also work with mouse or touch.\n\nStudy with Orin, collect a blade, light the beacon. Or refuse, and visit the shrine. Death leads to judgment—not a reset.", [{"id": "close", "text": "Begin this life"}])
	_update_hud()


func _register_movement() -> void:
	for action: String in ["refuge_forward", "refuge_back"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for code: Key in ([KEY_W, KEY_UP] if action == "refuge_forward" else [KEY_S, KEY_DOWN]):
				var event := InputEventKey.new()
				event.physical_keycode = code
				InputMap.action_add_event(action, event)


func material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.9
	if glow:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = 1.5
	return result


func block(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material(color)
	mesh.position = at
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		body.add_child(collider)
	return mesh


func tag(parent: Node3D, text: String, at: Vector3, color: Color = GOLD) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = 48
	label.pixel_size = 0.009
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 8
	parent.add_child(label)


func person(parent: Node3D, at: Vector3, color: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	block(root, Vector3(0, 0.95, 0), Vector3(0.65, 0.9, 0.42), color)
	block(root, Vector3(0, 1.65, 0), Vector3(0.48, 0.48, 0.46), Color("d4a981"))
	block(root, Vector3(-0.19, 0.3, 0), Vector3(0.24, 0.6, 0.3), INK)
	block(root, Vector3(0.19, 0.3, 0), Vector3(0.24, 0.6, 0.3), INK)
	block(root, Vector3(-0.46, 1, 0), Vector3(0.22, 0.75, 0.25), color)
	block(root, Vector3(0.46, 1, 0), Vector3(0.22, 0.75, 0.25), color)
	block(root, Vector3(0, 1.68, -0.25), Vector3(0.28, 0.09, 0.05), INK)
	return root


func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("93b2bb")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("d4ddd1")
	settings.ambient_light_energy = 0.65
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = Color("ffdfad")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	block(self, Vector3(0, -0.35, -5), Vector3(28, 0.7, 34), Color("697f70"), true)
	block(self, Vector3(0, 0.015, -5), Vector3(3, 0.04, 30), Color("b3a389"))
	block(self, Vector3(0, 0.02, -6), Vector3(23, 0.04, 2), Color("b3a389"))
	for x: float in [-13.0, 13.0]:
		block(self, Vector3(x, 1.25, -5), Vector3(0.8, 2.5, 34), Color("66757a"), true)
	for z: float in [-21.5, 11.5]:
		block(self, Vector3(0, 1.25, z), Vector3(26, 2.5, 0.8), Color("66757a"), true)
	# Raised academy arcade, contrasting sanctuary and central beacon.
	for x: float in [-9.5, -3.5]:
		block(self, Vector3(x, 1.8, -9), Vector3(0.6, 3.6, 0.6), Color("c1b295"), true)
	block(self, Vector3(-6.5, 3.7, -9), Vector3(7.5, 0.5, 4), Color("667e83"))
	tag(self, "THE ACADEMY", Vector3(-6.5, 4.4, -9))
	for id: String in ["mira", "tavi", "orin"]:
		var colors: Dictionary = {"mira": Color("b68d6f"), "tavi": Color("759f8a"), "orin": Color("6e819b")}
		person(self, STATIONS[id], colors[id])
		tag(self, id.capitalize(), STATIONS[id] + Vector3(0, 2.4, 0))
	block(self, STATIONS["cache"] + Vector3(0, 0.45, 0), Vector3(1.5, 0.9, 1), Color("a17a51"), true)
	tag(self, "FOOD CACHE", STATIONS["cache"] + Vector3(0, 1.8, 0))
	block(self, STATIONS["rack"] + Vector3(0, 0.6, 0), Vector3(1.3, 1.2, 0.5), Color("6d5142"), true)
	block(self, STATIONS["rack"] + Vector3(0, 1.3, 0.3), Vector3(0.12, 1.5, 0.12), Color("d4dedb"))
	tag(self, "BLADE / E", STATIONS["rack"] + Vector3(0, 2.5, 0))
	block(self, STATIONS["beacon"] + Vector3(0, 0.4, 0), Vector3(3, 0.8, 3), Color("8d9590"), true)
	block(self, STATIONS["beacon"] + Vector3(0, 1.5, 0), Vector3(1, 2, 1), INK)
	beacon_flame = block(self, STATIONS["beacon"] + Vector3(0, 3, 0), Vector3(0.8, 1.4, 0.8), GOLD)
	beacon_flame.material_override = material(GOLD, true)
	tag(self, "REFUGE BEACON", STATIONS["beacon"] + Vector3(0, 4.4, 0))
	block(self, STATIONS["shrine"] + Vector3(0, 0.45, 0), Vector3(2, 0.9, 2), Color("9bafba"), true)
	for x: float in [-1.2, 1.2]:
		block(self, STATIONS["shrine"] + Vector3(x, 1.8, 0), Vector3(0.35, 3.6, 0.5), Color("b5cad0"))
	block(self, STATIONS["shrine"] + Vector3(0, 3.6, 0), Vector3(2.8, 0.4, 0.6), Color("b5cad0"))
	tag(self, "SHRINE / REBIRTH", STATIONS["shrine"] + Vector3(0, 4.4, 0))
	# Deterministic scenery; no random generation obscuring the routes.
	for at: Vector3 in [Vector3(-10, 0, 7), Vector3(9, 0, 7), Vector3(-10, 0, -17), Vector3(10, 0, -17)]:
		block(self, at + Vector3(0, 1, 0), Vector3(0.5, 2, 0.5), Color("6d5142"), true)
		block(self, at + Vector3(0, 2.8, 0), Vector3(2.6, 2.4, 2.6), Color("3e6459"))


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player3D"
	add_child(player)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	player.add_child(collider)
	avatar = person(player, Vector3.ZERO, Color("d4b575"))
	blade = block(avatar, Vector3(0.65, 1.15, -0.5), Vector3(0.12, 0.12, 1.2), Color("dce7e2"))
	block(avatar, Vector3(0.65, 1.15, 0), Vector3(0.45, 0.12, 0.12), GOLD)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 58
	camera.far = 150
	_camera_update(1.0)


func _camera_update(weight: float) -> void:
	var target: Vector3 = player.position + Vector3(0, 1, 0)
	camera.position = camera.position.lerp(target + Vector3(0, 15, 16), weight)
	camera.look_at(target)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top := PanelContainer.new()
	top.position = Vector2(24, 18)
	top.size = Vector2(1000, 90)
	root.add_child(top)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 21)
	top.add_child(status)
	var menu := make_button("Menu / Esc", func() -> void: pause_menu())
	menu.position = Vector2(1080, 20)
	menu.size = Vector2(175, 48)
	root.add_child(menu)
	prompt = Label.new()
	prompt.position = Vector2(280, 566)
	prompt.size = Vector2(720, 40)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 23)
	root.add_child(prompt)
	notice = Label.new()
	notice.position = Vector2(280, 108)
	notice.size = Vector2(720, 70)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(notice)
	var names: Array[String] = ["A / <", "D / >", "W / ^", "S / v"]
	for i in range(4):
		var button := Button.new()
		button.text = names[i]
		button.position = Vector2(24 + (i % 2) * 92, 590 + (i / 2) * 56)
		button.size = Vector2(86, 50)
		button.focus_mode = Control.FOCUS_NONE
		root.add_child(button)
		move_buttons.append(button)
	var actions: Array[Dictionary] = [
		{"name": "Jump", "call": jump}, {"name": "Sword / J", "call": attack},
		{"name": "Pulse / K", "call": pulse}, {"name": "Use / E", "call": use_nearest}]
	for i in range(actions.size()):
		var button := make_button(actions[i]["name"], actions[i]["call"])
		button.position = Vector2(570 + i * 170, 635)
		button.size = Vector2(160, 56)
		root.add_child(button)
		action_buttons.append(button)
	panel = PanelContainer.new()
	panel.position = Vector2(310, 125)
	panel.size = Vector2(660, 425)
	root.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	margin.add_child(stack)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 28)
	stack.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(610, 205)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	story = Label.new()
	story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 18)
	scroll.add_child(story)
	options = VBoxContainer.new()
	options.add_theme_constant_override("separation", 6)
	stack.add_child(options)


func make_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 38
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	return button


func show_menu(heading: String, text: String, choices: Array) -> void:
	paused = true
	for button: Button in move_buttons:
		button.set_pressed_no_signal(false)
		button.disabled = true
	for button: Button in action_buttons:
		button.disabled = true
	panel.show()
	title.text = heading
	story.text = text
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	for choice: Dictionary in choices:
		var id: String = choice["id"]
		var button := make_button(choice["text"], func() -> void: choose(id))
		button.disabled = not bool(choice.get("enabled", true))
		options.add_child(button)


func close_menu() -> void:
	if run.phase != "alive":
		return
	panel.hide()
	paused = false
	for button: Button in move_buttons:
		button.disabled = false
	for button: Button in action_buttons:
		button.disabled = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause_game"):
			if panel.visible and run.phase == "alive":
				close_menu()
			else:
				pause_menu()
		elif not paused:
			if event.is_action_pressed("interact"):
				use_nearest()
			elif event.is_action_pressed("attack"):
				attack()
			elif event.is_action_pressed("dodge"):
				pulse()
			elif event.physical_keycode == KEY_SPACE:
				jump()


func movement() -> Vector2:
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "refuge_forward", "refuge_back")
	for i in range(move_buttons.size()):
		if move_buttons[i].button_pressed:
			direction += TOUCH_DIRECTIONS[i]
	return direction.limit_length()


func _physics_process(delta: float) -> void:
	_camera_update(minf(1, delta * 8))
	beacon_flame.visible = run.legacy_beacon
	beacon_flame.rotate_y(delta)
	blade.visible = run.armed
	if paused:
		player.velocity = Vector3.ZERO
		return
	attack_cooldown = maxf(0, attack_cooldown - delta)
	hurt_cooldown = maxf(0, hurt_cooldown - delta)
	stagger = maxf(0, stagger - delta)
	run.pulse_cooldown = maxf(0, run.pulse_cooldown - delta)
	swing_time = maxf(0, swing_time - delta)
	blade.rotation.y = sin(swing_time * 22) * 1.3
	var input: Vector2 = movement()
	var direction := Vector3(input.x, 0, input.y)
	player.velocity.x = direction.x * 5.5
	player.velocity.z = direction.z * 5.5
	if direction.length() > 0.1:
		facing = direction.normalized()
		avatar.rotation.y = atan2(-facing.x, -facing.z)
	if not player.is_on_floor():
		player.velocity.y -= 22 * delta
	player.move_and_slide()
	if player.position.y < -5:
		player.position = Vector3(0, 1, 6)
	_tick_hunter(delta)
	_update_hud()


func jump() -> void:
	if not paused and player.is_on_floor():
		player.velocity.y = 8


func nearest() -> String:
	var result: String = ""
	var distance: float = 2.5
	for id: String in STATIONS:
		var offset: Vector3 = player.position - Vector3(STATIONS[id])
		offset.y = 0
		if offset.length() < distance:
			distance = offset.length()
			result = id
	return result


func _update_hud() -> void:
	status.text = "  ASH & ECHO  /  THE FIRST REFUGE\n  Life %d  ·  %s  ·  Era %d  |  HP %d/%d  |  Echo %d  /  %.1fs" % [run.life, LifeRun.BODY_NAMES[run.body], run.era, run.health, run.max_health(), run.energy, run.pulse_cooldown]
	var id: String = nearest()
	prompt.text = "E / Use — " + id.capitalize() if not id.is_empty() else "Explore the refuge · Orin teaches in the north-west academy"


func use_nearest() -> void:
	if paused:
		return
	var id: String = nearest()
	var back: Dictionary = {"id": "close", "text": "Return"}
	match id:
		"mira", "tavi", "orin":
			run.apply("talk:" + id)
			var choices: Array = []
			if id == "orin" and not (run.era in run.research_eras):
				choices.append({"id": "study", "text": "Study beacon craft / +2 Faith"})
			choices.append(back)
			var memory: String = "\n\nLOOP COMPLETE: a new body, a remembered deed, an unknown soul." if run.completed else ""
			show_menu(id.capitalize(), run.npc_line(id) + memory, choices)
		"cache":
			var choices: Array = [back]
			if not run.cache_used:
				choices.push_front({"id": "steal", "text": "Take the food for yourself / -4"})
				choices.push_front({"id": "share", "text": "Share with the refuge / +3"})
			show_menu("The last food cache", "One cache. One irreversible deed. The dead leave consequences behind.", choices)
		"rack":
			run.apply("equip")
			blade.visible = true
			show_menu("Rust blade equipped", "J / Sword strikes nearby enemies in the direction you face. Wardens arrive only after you light the beacon.", [back])
		"beacon":
			show_menu("The refuge beacon", "Light the beacon: +5 Faith and three escalating wardens. Requires Orin's research and a blade. The era changes only after achievement AND death.\n\n" + ("A former life lit this flame. It still endures." if run.legacy_beacon else "The brazier is dark."), [{"id": "beacon", "text": "Light the beacon", "enabled": run.armed and run.era in run.research_eras and not run.legacy_beacon}, back])
		"shrine":
			show_menu("The doorway", "Death ends a body, not the world. Debt carries over; unspent positive Faith expires when you choose a body.", [{"id": "die", "text": "End this life / face judgment"}, {"id": "rest", "text": "Restore health", "enabled": not run.beacon_lit and run.health < run.max_health()}, back])
		_:
			notice.text = "Move closer to a person, cache, rack, beacon or shrine."
	_save()


func attack() -> bool:
	if paused or attack_cooldown > 0:
		return false
	if not run.armed:
		notice.text = "No blade. Visit the rack beside Orin's academy and press E / Use."
		return false
	attack_cooldown = 0.4
	swing_time = 0.3
	notice.text = "Sword swing — face the warden and get within 2.8 metres."
	if is_instance_valid(hunter):
		var offset: Vector3 = hunter.position - player.position
		offset.y = 0
		if offset.length() < 2.8 and (offset.length() < 0.1 or facing.dot(offset.normalized()) > 0.2):
			_damage_hunter(1)
	return true


func pulse() -> bool:
	if paused:
		return false
	if not run.power_owned or run.energy <= 0 or run.pulse_cooldown > 0:
		notice.text = "Echo unavailable: needs purchased power, a charge and a finished cooldown."
		return false
	if not run.apply("pulse"):
		return false
	run.pulse_cooldown = 6
	stagger = 1.5
	var wave := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.85
	mesh.outer_radius = 1
	wave.mesh = mesh
	wave.material_override = material(Color("72d8d2"), true)
	add_child(wave)
	wave.position = player.position + Vector3(0, 0.4, 0)
	var tween := create_tween()
	tween.tween_property(wave, "scale", Vector3(5, 0.15, 5), 0.35)
	tween.tween_callback(wave.queue_free)
	if is_instance_valid(hunter) and hunter.position.distance_to(player.position) <= 5:
		_damage_hunter(2)
	notice.text = "Echo Pulse — 2 damage, stagger, one charge spent."
	_save()
	return true


func _spawn_hunter() -> void:
	if is_instance_valid(hunter) or not run.beacon_lit or run.guards >= 3 or run.phase != "alive":
		return
	hunter = person(self, Vector3(3, 0, -11), Color("a15d55"))
	hunter_hp = 2 + run.guards
	tag(hunter, "WARDEN %d" % (run.guards + 1), Vector3(0, 2.4, 0), Color("ffb0a0"))


func _tick_hunter(delta: float) -> void:
	if not is_instance_valid(hunter) or stagger > 0:
		return
	var target := Vector3(player.position.x, 0, player.position.z)
	var offset: Vector3 = target - hunter.position
	if offset.length() > 1.25:
		hunter.position += offset.normalized() * (1.8 + run.guards * 0.35) * delta
		hunter.rotation.y = atan2(-offset.x, -offset.z)
	elif hurt_cooldown <= 0 and player.position.y < 1:
		run.apply("hit")
		hurt_cooldown = 1.1
		notice.text = "The warden hit you. Move, face it, then strike or Pulse."
		if run.phase == "judgment":
			judgment()
		_save()


func _damage_hunter(amount: int) -> void:
	hunter_hp -= amount
	notice.text = "Hit! Warden HP: %d" % maxi(0, hunter_hp)
	stagger = 0.6
	if hunter_hp <= 0:
		hunter.queue_free()
		hunter = null
		run.apply("guard")
		_spawn_hunter.call_deferred()
		_save()


func _sync_body() -> void:
	player.position = Vector3(0, 0.1, 6)
	player.velocity = Vector3.ZERO
	facing = Vector3.FORWARD
	avatar.rotation = Vector3.ZERO
	avatar.scale = Vector3.ONE * (1.1 if run.body == "noble" else 1.0)
	blade.visible = run.armed
	beacon_flame.visible = run.legacy_beacon
	attack_cooldown = 0
	hurt_cooldown = 1
	stagger = 0
	if is_instance_valid(hunter):
		hunter.queue_free()
		hunter = null
	_spawn_hunter()
	_camera_update(1.0)


func judgment() -> void:
	var text: String = run.death_reason + "\n\n" + "\n".join(run.judgment_lines())
	text += "\n\nLife score: %+d   Previous debt: %d\nAvailable Faith: %d   Debt carried: %d\nPositive leftovers expire. Bodies are gated by affordability only.\nEcho for next life: %s" % [run.score, run.debt, run.balance(), run.pending_debt(), "purchased" if run.purchased_power else "not purchased"]
	var choices: Array = [{"id": "buy_power", "text": "Buy next-life Echo / 2 Faith", "enabled": run.balance() >= 2 and not run.purchased_power}]
	for id: String in LifeRun.BODIES:
		var cost: int = int(LifeRun.BODIES[id])
		choices.append({"id": "body:" + id, "text": "%s / %d Faith" % [LifeRun.BODY_NAMES[id], cost], "enabled": run.balance() >= cost})
	show_menu("JUDGMENT", text, choices)


func choose(id: String) -> void:
	if id == "close":
		close_menu()
		return
	if id == "reset_confirm":
		show_menu("Replace this 3D world?", "This erases only the 3D save. The old 2D save stays untouched.", [{"id": "reset", "text": "Erase and start a new world"}, {"id": "close", "text": "Cancel"}])
		return
	if id == "reset":
		if persistence and FileAccess.file_exists(SAVE_PATH):
			if DirAccess.remove_absolute(SAVE_PATH) != OK:
				notice.text = "Could not remove the save; world not reset."
				return
		run = LifeRun.new()
		_save_error = ""
		_sync_body()
		close_menu()
		_save()
		return
	if not run.apply(id):
		notice.text = "That action is not available."
		return
	_save()
	if id.begins_with("body:"):
		_sync_body()
		show_menu("A new body. The same world.", "Life %d / %s\nEra %d. Debt %d. Unspent Faith expired: %d.\n\nNobody recognises your soul. Speak to Mira, Tavi or Orin: they remember the previous person's actions, not you.\n\nArtisan starts armed; Noble has four HP. Echo must be purchased again for each next life." % [run.life, LifeRun.BODY_NAMES[run.body], run.era, run.debt, int(run.previous.get("expired", 0))], [{"id": "close", "text": "Enter this life"}])
	elif run.phase == "judgment":
		judgment()
	elif id == "beacon":
		close_menu()
		_spawn_hunter()
		notice.text = "The beacon burns. Three wardens approach; the era advances only after death."
	else:
		close_menu()
		notice.text = {"study": "Research preserved. Find the blade rack, then the beacon.", "share": "Shared the food: +3. The world will remember.", "steal": "Stole the food: -4. Debt can follow you into another body.", "rest": "Health restored; Echo charges do not refill."}.get(id, "Recorded.")
	_update_hud()


func pause_menu() -> void:
	if run.phase == "judgment":
		judgment()
		return
	_save()
	show_menu("THE WORLD REMEMBERS", "Offline 3D systems prototype. One local 3D save, separate from the 2D prototype.\n\nShare +3 / steal -4. Study +2 once per era. Beacon +5 once per world. Warden +1 (three maximum). Empty life -2. Debt carries; unused positive Faith expires. Echo costs 2 for the next life.\n\nWorld memory: food %s; beacon %s; research eras %s.\n\n%s" % [run.cache_legacy if not run.cache_legacy.is_empty() else "untouched", "lit" if run.legacy_beacon else "dark", str(run.research_eras), _save_error], [{"id": "close", "text": "Resume"}, {"id": "reset_confirm", "text": "New world..."}])


func _save() -> void:
	# A bad pre-existing save is preserved until the user explicitly resets.
	if persistence and _save_error.is_empty() and run.save_to(SAVE_PATH) != OK:
		_save_error = "Could not save. Progress is currently in memory only."
		notice.text = _save_error


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player):
		_save()
		# Release 3D resources while the rendering server is still available.
		var tree: SceneTree = get_tree()
		tree.create_timer(0.1).timeout.connect(tree.quit)
		queue_free()
