extends SceneTree
## End-to-end one-room prototype checks. Godot 4.3, --headless, after --import.
## The isolated save path can never overwrite the player's normal checkpoint.

const SAVE: String = "user://kano_prototype_test_only.cfg"
var failed: int = 0
var passed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func finger(down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 2
	event.pressed = down
	event.position = Vector2(170, 160)
	Input.parse_input_event(event)


func spawn_room() -> CombatRoom:
	var packed: PackedScene = load("res://scenes/CombatRoom.tscn") as PackedScene
	var room: CombatRoom = packed.instantiate() as CombatRoom
	room.checkpoint_path = SAVE
	root.add_child(room)
	return room


func _run() -> void:
	create_timer(25.0).timeout.connect(func() -> void:
		push_error("Prototype loop watchdog expired")
		quit(1))
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	root.size = Vector2i(320, 180)
	check(InputMap.has_action("interact"), "Interact action exists")
	var room: CombatRoom = spawn_room()
	await frames(20)
	check(room.director.state == RoomDirector.State.PREPARE, "fresh run begins in preparation")
	check(room.player.equipped_weapon == null, "fresh run starts unequipped")
	check(not room.player.try_attack(), "no weapon means no damaging attack")
	var enemy_start: Vector2 = room.enemy.position
	await frames(30)
	check(room.enemy.position == enemy_start, "guardian waits while learning/picking up")
	room.player.position = Vector2(16, 132)
	check(not room.interact(), "cannot use a remote pickup")
	check(not room.pickup.try_use(room.player), "pickup itself also enforces range")
	room.player.position = Vector2(96, 132)
	finger(true)
	await frames(2)
	finger(false)
	await process_frame
	check(room.director.state == RoomDirector.State.FIGHT, "Use touch button starts fight via pickup")
	check(room.director.weapon_collected, "Director records equipment")
	check(room.player.equipped_weapon == room.pickup.weapon, "authored weapon equips")
	check(room.player.weapon_sprite.visible and room.player.weapon_sprite.texture != null, "equipped blade is visible")
	check(not room.pickup.available, "pickup disappears after use")
	check(not room.pickup.try_use(room.player), "pickup cannot be collected twice")
	room.enemy.set_physics_process(false)
	room.player.position = Vector2(160, 132)
	check(room.interact(), "inscription can be read")
	check(room.director.state == RoomDirector.State.FIGHT, "inspection does not skip the fight")
	check(not room.exit_point.available, "exit remains locked during fight")
	room.player.position = Vector2(288, 132)
	check(not room.interact(), "even nearby Use cannot bypass locked exit")
	check(not room.director.complete_room(), "Director rejects early completion")
	room.player.position = Vector2(160, 132)
	check(room.interact(), "inscription remains repeatable")
	room.toggle_pause()
	check(not room.interact(), "paused room rejects interaction")
	check(not Input.is_action_pressed("interact"), "pause releases Use")
	room.toggle_pause()
	room.enemy.set_physics_process(false)
	room.player.position = Vector2(96, 132)
	room.player.velocity = Vector2.ZERO
	room.enemy.position = Vector2(125, 136)
	for i in range(3):
		check(room.player.try_attack(), "equipped attack %d" % i)
		await frames(24)
	check(room.director.state == RoomDirector.State.AFTERMATH, "fight leads to aftermath")
	check(room.gate.disabled and room.exit_point.available, "victory unlocks real exit interaction")
	check(room.player.is_physics_processing(), "player can explore after victory")
	check(room.hud.touch_buttons[0].visible, "walking controls remain after victory")
	check(not room.player.try_attack(), "combat is disabled once fight ends")
	check(FileAccess.file_exists(SAVE), "aftermath checkpoint saved")
	var selected: String = room.director.selected_id
	check(not room.interact(), "cannot finish from the other side of the room")
	room.player.position = Vector2(288, 132)
	check(room.interact(), "Use at open arch completes room")
	check(room.director.state == RoomDirector.State.COMPLETE, "explicit completion state")
	check(not room.player.is_physics_processing(), "completion stops gameplay")
	check(not room.hud.touch_buttons[0].visible, "completion hides held-action controls")
	check(room.hud.get_node("Layout/Result").visible, "completion screen is shown")
	check(not room.interact(), "exit cannot be used twice")
	check(room.director.selected_id == selected, "exit never rerolls authored reaction")
	room.queue_free()
	await process_frame
	var restored: CombatRoom = spawn_room()
	check(restored.director.state == RoomDirector.State.COMPLETE, "completion survives relaunch")
	check(restored.player.equipped_weapon != null, "equipment survives checkpoint restore")
	check(restored.director.selected_id == selected, "saved fragment restored without reroll")
	# Reject a corrupted v2 save without changing the completed live state.
	var corrupt := ConfigFile.new()
	check(corrupt.load(SAVE) == OK, "completed checkpoint is readable")
	corrupt.set_value("room", "weapon_collected", false)
	corrupt.save(SAVE)
	check(not restored.director.load_checkpoint(SAVE), "v2 missing ownership rejected")
	check(restored.director.state == RoomDirector.State.COMPLETE and restored.director.selected_id == selected, "rejected save leaves live state intact")
	check(restored.reset_checkpoint() == OK, "replay removes checkpoint")
	restored.queue_free()
	await process_frame
	var fresh: CombatRoom = spawn_room()
	check(fresh.director.state == RoomDirector.State.PREPARE and fresh.health == 3, "replay restores fresh health and objective")
	check(fresh.player.equipped_weapon == null and fresh.pickup.available, "replay restores pickup and clears equipment")
	fresh.queue_free()
	await process_frame

	# The Android-tested v1 slice saved only AFTERMATH. Migrate it, do not strand it.
	var legacy := ConfigFile.new()
	legacy.set_value("room", "version", 1)
	legacy.set_value("room", "state", RoomDirector.State.AFTERMATH)
	legacy.set_value("room", "hits", 1)
	legacy.set_value("room", "dodges", 0)
	legacy.set_value("room", "seed", 447)
	legacy.set_value("room", "fragment", "scarred")
	legacy.save(SAVE)
	var migrated: CombatRoom = spawn_room()
	check(migrated.director.state == RoomDirector.State.AFTERMATH, "v1 save migrates")
	check(migrated.player.equipped_weapon != null and migrated.exit_point.available, "v1 migration grants equipment and usable exit")
	check(migrated.health == 2, "v1 damage fact restores health")
	check(migrated.player.is_physics_processing(), "old frozen victory now permits movement")
	migrated.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE)
	print("Prototype loop: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
