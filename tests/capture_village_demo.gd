extends SceneTree
## Actual renderer captures, no mocked screenshots. Test actor persistence disabled.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load("res://scenes/VillageDemo.tscn") as PackedScene
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	for i in range(5):
		await process_frame
	room.close_menu()
	room.hunt.apply("accept")
	room.set_physics_process(false)
	# Freeze action for repeatable camera review; render the actual game world/UI.
	var shots: Array[Dictionary] = [
		{"id": "village", "at": Vector3(0, 0.1, 14), "yaw": 0.0, "pitch": -0.04},
		{"id": "forest", "at": Vector3(0, 0.1, -26), "yaw": 0.0, "pitch": -0.12},
		{"id": "goblin", "at": Vector3(-2, 0.1, -54), "yaw": 0.35, "pitch": -0.12},
		{"id": "resident", "at": Vector3(2.4, 0.1, -10.7), "yaw": 0.0, "pitch": -0.08}
	]
	for shot: Dictionary in shots:
		room.player.position = shot["at"]
		room.player.rotation.y = shot["yaw"]
		room.look_pitch = shot["pitch"]
		room._camera_update()
		for enemy: DemoActor in room.enemies:
			var direction: Vector3 = room.player.position - enemy.position
			enemy.rotation.y = atan2(-direction.x, -direction.z)
		room._update_hud()
		for i in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		if image == null or image.is_empty():
			push_error("Demo frame empty")
			quit(1)
			return
		if image.save_png("res://demo-" + shot["id"] + ".png") != OK:
			quit(1)
			return
		print("Demo capture: %s %dx%d" % [shot["id"], image.get_width(), image.get_height()])
	room.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	quit(0)
