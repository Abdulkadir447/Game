extends SceneTree
## Real mouse/key dispatch at the PC window size, not direct method-only tests.
## Viewport math is checked headlessly; this is NOT a rendered screenshot test.
var failed: int = 0
var passed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, text: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + text)


func frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func mouse(at: Vector2, down: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func window_point(item: CanvasItem, local: Vector2) -> Vector2:
	# Input.parse_input_event enters in physical window pixels. get_screen_transform
	# omits viewport stretch when subwindows are embedded (including headless).
	return root.get_final_transform() * item.get_global_transform_with_canvas() * local


func touch_center(button: TouchScreenButton) -> Vector2:
	return window_point(button, button.texture_normal.get_size() / 2.0)


func _run() -> void:
	create_timer(25.0).timeout.connect(func() -> void:
		push_error("Desktop test watchdog expired")
		quit(1))
	# Old integration tests forced the root to 320x180 and missed PC scaling/input.
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(320, 180)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var packed: PackedScene = load("res://scenes/LifeCourtyard.tscn") as PackedScene
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	await frames(4)
	check(Input.is_emulating_touch_from_mouse(), "PC mouse-to-touch path is enabled")
	check(room.hud.menu_exit.visible, "Begin is pinned outside the scroll area")
	var begin: Vector2 = window_point(room.hud.menu_exit, room.hud.menu_exit.size / 2.0)
	check(Rect2(Vector2.ZERO, Vector2(root.size)).has_point(begin), "Begin center is inside desktop window")
	print("Desktop geometry: window=", root.size, " visible=", root.get_visible_rect(), " Begin=", begin, " player=", window_point(room.player, Vector2.ZERO))
	mouse(begin, true)
	await frames(2)
	mouse(begin, false)
	await frames(2)
	check(not room.paused, "actual mouse click on Begin starts the game")
	# Recover after a failing assertion so later controls produce useful diagnostics.
	if room.paused:
		room.hud.chosen.emit("close")
	await frames(15)
	var player_screen: Vector2 = window_point(room.player, Vector2.ZERO)
	check(Rect2(Vector2.ZERO, Vector2(root.size)).has_point(player_screen), "hero is projected inside desktop window")
	check(root.get_camera_2d() != null and root.get_camera_2d().is_current(), "courtyard camera is active")
	var before: float = room.player.position.x
	var right: Vector2 = touch_center(room.hud.buttons[1])
	mouse(right, true)
	await frames(12)
	mouse(right, false)
	await frames(2)
	check(room.player.position.x > before + 5.0, "holding right with the mouse actually moves the hero")
	check(not Input.is_action_pressed("move_right"), "mouse-up releases movement")
	var hit: Vector2 = touch_center(room.hud.buttons[3])
	mouse(hit, true)
	await frames(2)
	mouse(hit, false)
	await frames(2)
	check(room.hud.message.text.contains("No blade"), "unarmed click explains why damage is unavailable")

	room.player.position = Vector2(330, 134)
	await frames(2)
	var use: Vector2 = touch_center(room.hud.buttons[5])
	mouse(use, true)
	await frames(2)
	mouse(use, false)
	await frames(2)
	check(room.run.armed and room.player.weapon_sprite.visible, "mouse Use really equips the blade")
	check(room.paused, "equipment feedback menu opens")
	var back: Vector2 = window_point(room.hud.menu_exit, room.hud.menu_exit.size / 2.0)
	mouse(back, true)
	await frames(2)
	mouse(back, false)
	await frames(2)
	check(not room.paused, "pinned Return accepts a mouse click")
	if room.paused:
		room.hud.chosen.emit("close")
	room.run.apply("study")
	room.run.apply("beacon")
	room._spawn_hunter()
	room.hunter.set_physics_process(false)
	room.hunter.position = room.player.position + Vector2(25, 4)
	mouse(hit, true)
	await frames(2)
	mouse(hit, false)
	await frames(2)
	check(room.hunter.health == 1, "actual mouse Sword click removes one enemy HP")
	await frames(23)
	key(KEY_J, true)
	await frames(2)
	key(KEY_J, false)
	await frames(2)
	check(room.run.guards == 1, "actual J key finishes the warden")
	if is_instance_valid(room.hunter):
		room.hunter.set_physics_process(false)
		room.hunter.position = room.player.position + Vector2(25, 4)
	var power: Vector2 = touch_center(room.hud.buttons[4])
	mouse(power, true)
	await frames(2)
	mouse(power, false)
	await frames(2)
	check(room.run.energy == 2 and room.run.pulse_cooldown > 0.0, "mouse Pulse spends one charge and starts cooldown")
	check(room.hunter.health == 1, "mouse Pulse damages the second warden")
	room.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	print("Desktop controls: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
