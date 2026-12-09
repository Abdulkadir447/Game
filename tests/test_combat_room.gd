extends SceneTree
## Godot 4.3 only. Import first, then run with --headless --script.
## Uses an isolated save path and never reads/writes the player's room checkpoint.

var failed: int = 0
var passed: int = 0
const TEMP_SAVE: String = "user://kano_room_test_only.cfg"


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func touch(index: int, pressed: bool, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = at
	Input.parse_input_event(event)


func new_director(source: RoomDirector) -> RoomDirector:
	var copy := RoomDirector.new()
	copy.fragments = source.fragments
	copy.begin_fight()
	return copy


func _run() -> void:
	# A watchdog makes a runtime error/hung await fail rather than hang forever.
	create_timer(25.0).timeout.connect(func() -> void:
		push_error("Combat test watchdog expired")
		quit(1))
	var version: Dictionary = Engine.get_version_info()
	check(version.major == 4 and version.minor == 3, "exact Godot 4.3 runtime")
	root.size = Vector2i(320, 180)
	var packed: PackedScene = load("res://scenes/CombatRoom.tscn") as PackedScene
	var room = packed.instantiate()
	room.persist_progress = false
	root.add_child(room)
	room.enemy.set_physics_process(false)
	await frames(30)
	check(room.player.is_on_floor(), "reused player lands on room tiles")
	check(room.enemy.target == room.player, "parent wires enemy target")
	check(room.hud.touch_buttons.size() == 6, "six visible gameplay touch buttons")
	check(not room.player.get_node("Camera2D").get("enabled"), "room has no scrolling camera")

	room.player.position = Vector2(96, 132)
	check(room.interact(), "equip the blade before combat")
	room.enemy.set_physics_process(false)

	# Real multitouch events, not direct calls to the HUD's pressed callbacks.
	touch(0, true, Vector2(55, 160))
	touch(1, true, Vector2(95, 160))
	Input.flush_buffered_events()
	await frames(2)
	check(Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"), "hold right and jump simultaneously")
	touch(0, false, Vector2(55, 160))
	touch(1, false, Vector2(95, 160))
	Input.flush_buffered_events()
	await frames(2)
	check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("jump"), "both fingers release actions")

	check(room.player.try_dodge(), "dodge starts")
	check(room.player.is_invincible(), "dodge grants invulnerability")
	check(not room.player.try_dodge(), "dodge cooldown rejects spam")
	var original_health: int = room.health
	room.player.take_damage(room.enemy.position)
	check(room.health == original_health, "damage ignored during dodge")
	room.toggle_pause()
	var before: Vector2 = room.player.position
	await frames(20)
	check(room.player.position == before, "pause freezes player")
	check(not room.enemy.can_process(), "pause freezes FSM")
	check(not room.hud.touch_buttons[0].visible, "pause hides action controls")
	room.toggle_pause()
	room.enemy.set_physics_process(false)
	await frames(70)

	# Both actors still use move_and_slide; the test positions them for isolated checks.
	room.enemy.set_physics_process(false)
	room.player.position = Vector2(96, 132)
	room.player.velocity = Vector2.ZERO
	room.enemy.position = Vector2(125, 136)
	room.player.attack_cooldown = 0.0
	check(room.player.try_attack(), "basic attack starts")
	check(room.enemy.health == 2, "attack removes exactly one enemy HP")
	check(not room.player.try_attack(), "attack cooldown rejects spam")
	room.player.position = Vector2(64, 132)
	room.player.attack_cooldown = 0.0
	room.player.try_attack()
	check(room.enemy.health == 2, "out-of-range attack misses")

	# Exercise the authored FSM through actual physics ticks.
	room.player.set_physics_process(false)
	room.player.position = Vector2(108, 132)
	room.enemy.position = Vector2(125, 136)
	room.enemy.set_physics_process(true)
	await frames(3)
	check(room.enemy.state == RoomEnemy.State.TELEGRAPH, "enemy enters telegraph before strike")
	var hp_before_strike: int = room.health
	await frames(42)
	check(room.enemy.state == RoomEnemy.State.RECOVER, "enemy enters recovery")
	check(room.health == hp_before_strike - 1, "one telegraphed strike damages once")
	room.enemy.set_physics_process(false)

	var a: RoomDirector = new_director(room.director)
	var b: RoomDirector = new_director(room.director)
	a.hits = 1
	b.hits = 1
	a.dodges = 0
	b.dodges = 0
	check(a.resolve_fight().id == b.resolve_fight().id, "equal facts and seed select equal fragment")
	check(a.selected_id == "scarred", "hard constraints exclude clean/dodge fragments")
	check(a.save_checkpoint(TEMP_SAVE) == OK, "aftermath checkpoint saves")
	var loaded: RoomDirector = new_director(a)
	check(loaded.load_checkpoint(TEMP_SAVE), "checkpoint loads")
	check(loaded.selected_id == a.selected_id and loaded.hits == a.hits and loaded.state == a.state, "state round trips")
	var bad := ConfigFile.new()
	bad.set_value("room", "version", 999)
	bad.save(TEMP_SAVE)
	check(not loaded.load_checkpoint(TEMP_SAVE), "unknown save schema rejected")
	check(loaded.state == a.state and loaded.selected_id == a.selected_id, "bad save leaves state unchanged")
	DirAccess.remove_absolute(TEMP_SAVE)
	a.free()
	b.free()
	loaded.free()

	room.player.attack_cooldown = 0.0
	room.player.try_attack()
	room.player.attack_cooldown = 0.0
	room.player.try_attack()
	await process_frame
	check(room.enemy.state == RoomEnemy.State.DEAD, "enemy defeated after three hits")
	check(room.director.state == RoomDirector.State.AFTERMATH, "fight resolves Director once")
	check(room.gate.disabled, "aftermath opens the sealed arch")
	check(room.director.selected_fragment() != null, "authored reaction selected")
	check(room.hud.touch_buttons[0].visible, "aftermath permits walking to exit")
	room.queue_free()
	await process_frame
	var lost = packed.instantiate()
	lost.persist_progress = false
	root.add_child(lost)
	lost.player.position = Vector2(96, 132)
	lost.interact()
	lost.enemy.set_physics_process(false)
	for i in range(3):
		lost.player.take_damage(lost.enemy.position)
		if i < 2:
			await frames(65)
	check(lost.health == 0 and lost.director.state == RoomDirector.State.FAILED, "three unprotected hits fail the room")
	check(not lost.hud.touch_buttons[0].visible, "failure releases combat controls")
	check(not lost.player.is_physics_processing(), "failure freezes the player")
	lost.queue_free()
	await process_frame
	# Drain the final hurt playback before engine teardown (Godot 4.3 audio mix).
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	print("Combat room: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
