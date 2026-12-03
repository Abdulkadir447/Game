extends SceneTree
## Engine integration: real 3D physics, desktop input and the persistent life loop.
## Headless checks are not a rendered screenshot or physical-device acceptance test.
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


func mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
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


func _run() -> void:
	create_timer(30).timeout.connect(func() -> void:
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
	check(not room.camera.is_position_behind(room.player.position), "player is in front of camera")
	check(Rect2(Vector2.ZERO, Vector2(1280, 720)).has_point(room.camera.unproject_position(room.player.position)), "player projects inside the viewport")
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
	before = room.player.position
	var right: Button = room.move_buttons[1]
	var point: Vector2 = root.get_final_transform() * right.get_global_transform_with_canvas() * (right.size / 2)
	mouse(point, true)
	await frames(12)
	mouse(point, false)
	await frames()
	check(room.player.position.x > before.x + 0.5, "mouse-held 3D movement button moves player")
	check(room.movement().is_zero_approx(), "mouse release stops movement")
	key(KEY_SPACE, true)
	await frames(5)
	key(KEY_SPACE, false)
	check(room.player.position.y > 0.2, "Space produces real 3D jump")
	await frames(65)
	await click(room.action_buttons[1])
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
	await click(room.action_buttons[3])
	check(room.run.armed and room.blade.visible, "mouse Use equips actual 3D sword")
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
		key(KEY_J, true)
		await frames()
		key(KEY_J, false)
		await frames()
		check(room.hunter_hp == 1, "real J input damages warden in front")
		key(KEY_K, true)
		await frames()
		key(KEY_K, false)
		await frames()
		check(room.run.energy == 2 and room.run.pulse_cooldown > 5, "K consumes a charge and starts cooldown")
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
