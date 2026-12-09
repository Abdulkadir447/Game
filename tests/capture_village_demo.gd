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
		{"id": "academy", "at": Vector3(0, 0.1, 28.5), "yaw": PI, "pitch": -0.02},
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
	# Short, actual software-render timing sample. Not a target-PC FPS guarantee.
	room.player.position = Vector3(0, 0.1, -26)
	room.player.rotation = Vector3.ZERO
	room.look_pitch = -0.08
	room._camera_update()
	for i in range(10):
		await process_frame
	var start_usec: int = Time.get_ticks_usec()
	for i in range(40):
		await RenderingServer.frame_post_draw
	var mean_ms: float = (Time.get_ticks_usec() - start_usec) / 40000.0
	print("Forest review: %.2f ms/frame over 40 rendered software-OpenGL frames; %d trees; %d batches" % [mean_ms, room.world_builder.forest.tree_count, room.world_builder.forest.batch_count])
	# A real overhead render makes the reference-inspired clearings/trails reviewable.
	for child: Node in room.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = false
	for chunk: Node in room.world_builder.forest.root.get_children():
		for batch: Node in chunk.get_children():
			if batch is MultiMeshInstance3D:
				(batch as MultiMeshInstance3D).visibility_range_end = 0
	for label: Node in room.find_children("*", "Label3D", true, false):
		(label as Label3D).hide()
	root.size = Vector2i(960, 960)
	root.content_scale_size = Vector2i(960, 960)
	room.player.position = Vector3(0, 150, -18)
	room.player.rotation = Vector3.ZERO
	room.camera.rotation = Vector3(-PI * 0.5, 0, 0)
	room.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	room.camera.size = 207
	room.camera.far = 350
	room.blade.hide()
	for i in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	var overview: Image = root.get_texture().get_image()
	if overview == null or overview.is_empty() or overview.save_png("res://demo-overview.png") != OK:
		push_error("Overhead reference review capture failed")
		quit(1)
		return
	print("Forest review: actual overhead map %dx%d" % [overview.get_width(), overview.get_height()])
	room.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	quit(0)
