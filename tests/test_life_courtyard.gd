extends SceneTree
## Scene integration: touch pickup, damage/power, both judgments, restore and replay.
var failed: int = 0
var passed: int = 0
const TEMP: String = "user://ash_echo_scene_test.cfg"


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


func finger(pressed: bool, at: Vector2, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = at
	Input.parse_input_event(event)


func _run() -> void:
	create_timer(25.0).timeout.connect(func() -> void:
		push_error("Courtyard watchdog expired")
		quit(1))
	root.size = Vector2i(320, 180)
	var packed: PackedScene = load("res://scenes/LifeCourtyard.tscn") as PackedScene
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	check(room.paused and room.hud.panel.visible, "onboarding is paused and tappable")
	room.hud.chosen.emit("close")
	await frames(20)
	check(room.player.is_on_floor(), "player collides with ground")
	check(room.hud.buttons.size() == 6, "six multitouch controls")
	check(not room.attack(), "unarmed attacks rejected")
	finger(true, Vector2(55, 160), 0)
	finger(true, Vector2(95, 160), 1)
	Input.flush_buffered_events()
	await frames(2)
	check(Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"), "courtyard supports two fingers simultaneously")
	finger(false, Vector2(55, 160), 0)
	finger(false, Vector2(95, 160), 1)
	Input.flush_buffered_events()
	await frames(40)
	room.player.position = Vector2(110, 134)
	check(room.use_nearest(), "academy proximity interaction")
	check(room.paused and room.hud.menu_body.text.contains("Orin"), "authored NPC menu")
	room.hud.chosen.emit("study")
	check(room.run.studied, "dialogue choice records research")
	room.hud.chosen.emit("close")
	room.player.position = Vector2(265, 134)
	room.use_nearest()
	room.hud.chosen.emit("share")
	room.hud.chosen.emit("close")
	check(room.run.supply_choice == "share", "cache choice connected to domain")
	room.player.position = Vector2(330, 134)
	# The Use button is at x241..307; native touch enters the rack menu.
	finger(true, Vector2(270, 160))
	await frames(2)
	finger(false, Vector2(270, 160))
	await process_frame
	check(room.run.armed and room.player.weapon_sprite.visible, "touch Use equips visible blade")
	room.hud.chosen.emit("close")
	room.player.position = Vector2(665, 134)
	room.use_nearest()
	room.hud.chosen.emit("beacon")
	await frames(2)
	check(room.run.beacon_lit and is_instance_valid(room.hunter), "achievement spawns hunt")
	check(room.run.era == 1, "era cannot advance alive")
	room.hunter.set_physics_process(false)
	room.hunter.position = room.player.position + Vector2(25, 4)
	check(room.pulse(), "pulse works against real enemy")
	check(room.run.energy == 2 and room.run.pulse_cooldown > 0, "power cost and cooldown")
	check(not room.pulse(), "cooldown rejects spam")
	await process_frame
	check(room.run.guards == 1, "pulse's two damage defeats first warden")
	if is_instance_valid(room.hunter):
		room.hunter.set_physics_process(false)
	room.show_pause()
	var frozen: Vector2 = room.player.position
	await frames(10)
	check(room.player.position == frozen and not Input.is_action_pressed("interact"), "menu freezes and releases held actions")
	room.hud.chosen.emit("close")
	room.player.position = Vector2(860, 134)
	room.use_nearest()
	room.hud.chosen.emit("die")
	check(room.run.phase == "judgment" and room.paused, "shrine death leads to judgment")
	check(room.hud.menu_body.text.contains("This life: +11"), "itemized judgment shows actual score")
	room.hud.chosen.emit("buy_power")
	room.hud.chosen.emit("body:noble")
	check(room.run.life == 2 and room.run.era == 2 and room.run.health == 4, "spend yields new body and next era")
	check(room.player.position.x == 65 and room.player.equipped_weapon == null, "new body respawns without old equipment")
	check(not is_instance_valid(room.hunter), "old hunt cleaned up")
	room.hud.chosen.emit("close")
	room.player.position = Vector2(215, 134)
	room.use_nearest()
	check(room.hud.menu_body.text.contains("don't know you"), "new body not recognised")
	check(room.hud.menu_body.text.contains("shared"), "NPC recalls last life's deed")
	room.hud.chosen.emit("finish")
	check(room.hud.menu_title.text.contains("loop complete"), "completion panel reachable")
	check(room.run.save_to(TEMP) == OK, "actual completed run saves")
	room.queue_free()
	await process_frame
	var loaded = packed.instantiate()
	loaded.save_path = TEMP
	root.add_child(loaded)
	check(loaded.run.life == 2 and loaded.run.completed and loaded.paused, "reload restores result and persistent world")
	loaded.hud.chosen.emit("new_confirm")
	loaded.hud.chosen.emit("new_world")
	check(loaded.run.life == 1 and not loaded.run.cache_used and not loaded.run.legacy_beacon, "confirmed reset starts clean world")
	loaded.player.position = Vector2(265, 134)
	loaded.use_nearest()
	loaded.hud.chosen.emit("steal")
	loaded.hud.chosen.emit("close")
	loaded.player.position = Vector2(860, 134)
	loaded.use_nearest()
	loaded.hud.chosen.emit("die")
	check(loaded.run.score == -4, "negative scene route reaches judgment")
	loaded.hud.chosen.emit("body:wanderer")
	check(loaded.run.debt == -4 and loaded.run.era == 1, "debt route reincarnates without advancing era")
	loaded.queue_free()
	await process_frame
	if FileAccess.file_exists(TEMP):
		DirAccess.remove_absolute(TEMP)
	print("Courtyard: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
