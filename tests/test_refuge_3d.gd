extends SceneTree
## Engine integration: real 3D physics, desktop input and the persistent life loop.
## Run with Compatibility OpenGL under a display / Xvfb. Not a device test.
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + description)


func frames(count: int = 2) -> void:
	for i in range(count):
		await physics_frame


func mouse(at: Vector2, pressed: bool, button_index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button_index
	event.button_mask = (MOUSE_BUTTON_MASK_LEFT if button_index == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func click(button: Button) -> void:
	var point: Vector2 = root.get_final_transform() * button.get_global_transform_with_canvas() * (button.size / 2)
	mouse(point, true)
	await frames()
	mouse(point, false)
	await frames()


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func visible_buttons(node: Node) -> int:
	var count: int = 1 if node is Button and node.is_visible_in_tree() else 0
	for child in node.get_children():
		count += visible_buttons(child)
	return count


func _run() -> void:
	create_timer(40).timeout.connect(func() -> void:
		push_error("3D refuge watchdog expired")
		quit(1))
	root.size = Vector2i(1280, 720)
	var packed: PackedScene = load("res://scenes/Refuge3D.tscn") as PackedScene
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	await frames(5)
	check(room.player is CharacterBody3D, "real 3D player body exists")
	check(room.camera.is_current(), "3D camera is current")
	check(root.content_scale_size == Vector2i(1280, 720), "3D UI runs at readable native scale")
	check(room.camera.get_parent() == room.player, "first-person camera is parented to player")
	check(room.camera.position.is_equal_approx(Vector3(0, 1.62, 0)), "camera is at eye height, not behind player")
	check(room.blade.get_parent() == room.camera, "sword is a first-person viewmodel")
	check(room.paused and room.panel.visible, "intro is visible")
	await click(room.options.get_child(0))
	check(not room.paused, "actual mouse Begin starts 3D gameplay")
	await frames(20)
	check(room.player.is_on_floor(), "3D floor collision holds player")
	var before: Vector3 = room.player.position
	key(KEY_W, true)
	await frames(12)
	key(KEY_W, false)
	await frames()
	check(room.player.position.z < before.z - 0.5, "real W input moves forward in depth")
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Begin captures desktop mouse")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(140, -45)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await frames()
	check(absf(room.player.rotation.y) > 0.1 and room.look_pitch > 0.01, "mouse motion turns yaw and pitch")
	motion = InputEventMouseMotion.new()
	motion.relative = Vector2(0, -100000)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await frames()
	check(room.look_pitch <= deg_to_rad(85) + 0.001, "vertical look is clamped")
	room.player.rotation.y = PI / 2
	room.look_pitch = 0
	before = room.player.position
	key(KEY_W, true)
	await frames(12)
	key(KEY_W, false)
	await frames()
	check(room.player.position.x < before.x - 0.5, "forward movement follows camera yaw")
	var aim: float = room.player.rotation.y
	key(KEY_D, true)
	await frames(8)
	key(KEY_D, false)
	await frames()
	check(is_equal_approx(room.player.rotation.y, aim), "strafing does not turn first-person aim")
	check(room.movement().is_zero_approx(), "key release stops movement")
	room.player.rotation.y = 0
	room._camera_update()
	key(KEY_ESCAPE, true)
	await frames()
	key(KEY_ESCAPE, false)
	check(room.paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape pauses and releases cursor")
	await click(room.options.get_child(1))
	check(room.menu_page == "settings", "pause menu exposes Settings")
	check(room.panel.get_global_rect().end.y <= 720, "settings controls remain inside the PC viewport")
	room.sensitivity_slider.value = 3.0
	room.fov_slider.value = 90
	room.invert_checkbox.button_pressed = true
	check(is_equal_approx(room.mouse_sensitivity, 0.003) and room.camera.fov == 90 and room.invert_y, "settings widgets change actual look preferences")
	for child in room.options.get_children():
		if child is Button and child.text == "View keyboard & mouse controls":
			await click(child)
			break
	check(room.menu_page == "controls" and room.story.text.contains("Left mouse") and room.story.text.contains("Move forward"), "Controls page lists live keyboard and mouse bindings")
	var settings_path: String = "user://test_pc_preferences.cfg"
	check(room.save_preferences(settings_path) == OK, "PC settings save independently of world")
	room.mouse_sensitivity = 0.001
	room.persistence = true
	room._load_preferences(settings_path)
	room.persistence = false
	check(is_equal_approx(room.mouse_sensitivity, 0.003), "saved preferences reload")
	DirAccess.remove_absolute(settings_path)
	var pitch_before: float = room.look_pitch
	motion = InputEventMouseMotion.new()
	motion.relative = Vector2(200, 100)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await frames()
	check(room.look_pitch == pitch_before, "mouse in settings does not aim or attack")
	key(KEY_ESCAPE, true)
	await frames()
	key(KEY_ESCAPE, false)
	check(room.menu_page == "settings", "Escape from Controls returns to Settings")
	key(KEY_ESCAPE, true)
	await frames()
	key(KEY_ESCAPE, false)
	check(room.menu_page == "pause", "Escape from Settings returns to pause")
	await click(room.options.get_child(0))
	check(not room.paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Resume recaptures cursor")
	check(visible_buttons(room) == 0, "PC gameplay has no on-screen buttons")
	key(KEY_SPACE, true)
	await frames(5)
	key(KEY_SPACE, false)
	check(room.player.position.y > 0.2, "Space produces real 3D jump")
	await frames(65)
	mouse(Vector2(640, 360), true)
	await frames()
	mouse(Vector2(640, 360), false)
	await frames()
	check(room.notice.text.contains("No blade"), "unarmed Sword explains prerequisite")
	room.player.position = room.STATIONS["orin"] + Vector3(0, 0.1, 1.9)
	key(KEY_E, true)
	await frames()
	key(KEY_E, false)
	await frames()
	check(room.paused and room.title.text == "Orin", "E opens nearby NPC conversation")
	await click(room.options.get_child(0))
	check(room.run.studied and not room.paused, "mouse choice preserves academy research")
	room.player.position = room.STATIONS["rack"] + Vector3(0, 0.1, 1.9)
	key(KEY_E, true)
	await frames()
	key(KEY_E, false)
	await frames()
	check(room.run.armed and room.blade.visible, "E equips actual first-person sword")
	await click(room.options.get_child(0))
	room.player.position = room.STATIONS["cache"] + Vector3(0, 0.1, 1.9)
	room.use_nearest()
	await frames()
	await click(room.options.get_child(0))
	check(room.run.cache_legacy == "share", "food choice changes world memory")
	room.player.position = room.STATIONS["beacon"] + Vector3(0, 0.1, 1.9)
	room.use_nearest()
	await frames()
	await click(room.options.get_child(0))
	check(room.run.beacon_lit and is_instance_valid(room.hunter), "lighting beacon creates 3D warden")
	check(room.run.era == 1, "achievement alone does not advance era")
	if is_instance_valid(room.hunter):
		room.hunter.position = room.player.position + Vector3(0, 0, -2)
		room.facing = Vector3.FORWARD
		room.stagger = 10
		mouse(Vector2(640, 360), true)
		await frames()
		mouse(Vector2(640, 360), false)
		await frames()
		check(room.hunter_hp == 1, "left mouse damages warden along view direction")
		mouse(Vector2(640, 360), true, MOUSE_BUTTON_RIGHT)
		await frames()
		mouse(Vector2(640, 360), false, MOUSE_BUTTON_RIGHT)
		await frames()
		check(room.run.energy == 2 and room.run.pulse_cooldown > 5, "right mouse consumes a charge and starts cooldown")
		check(room.run.guards == 1, "Pulse kills damaged warden and journals victory")
		check(not room.pulse(), "cooldown prevents repeat Pulse")
	room.player.position = room.STATIONS["shrine"] + Vector3(0, 0.1, 1.9)
	room.use_nearest()
	await frames()
	await click(room.options.get_child(0))
	check(room.run.phase == "judgment" and room.paused, "shrine death opens judgment")
	check(room.run.score == 11 and room.run.balance() == 11, "judgment scores actual food, research, beacon and guard deeds")
	await click(room.options.get_child(0))
	check(room.run.purchased_power and room.run.balance() == 9, "judgment mouse purchase spends Faith immediately")
	# Rebuilt menu order is Echo, Beggar, Artisan, Noble.
	await click(room.options.get_child(2))
	check(room.run.life == 2 and room.run.body == "artisan", "body selection reincarnates")
	check(room.run.armed and room.run.power_owned and room.blade.visible, "new body and purchased power are functional")
	check(room.run.era == 2 and room.run.legacy_beacon, "achievement plus death advances era and preserves beacon")
	await click(room.options.get_child(0))
	room.player.position = room.STATIONS["mira"] + Vector3(0, 0.1, 1.9)
	room.use_nearest()
	check(room.run.completed, "new life NPC conversation completes reincarnation loop")
	check(room.story.text.contains("don't know you") and room.story.text.contains("shared"), "NPC remembers deed but not soul")
	var path: String = "user://test_refuge_3d_roundtrip.cfg"
	check(room.run.save_to(path) == OK, "3D run saves")
	var loaded := LifeRun.new()
	check(loaded.load_from(path) and loaded.journal == room.run.journal, "3D progress round-trips through validated journal")
	DirAccess.remove_absolute(path)
	room.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	print("3D refuge: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
