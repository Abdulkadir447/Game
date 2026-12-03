extends SceneTree
## Run with a real renderer under Xvfb, NEVER --headless.
## Saves an actual gameplay frame for manual review; not a device usability test.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load("res://scenes/Refuge3D.tscn") as PackedScene
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	for i in range(5):
		await process_frame
	room.close_menu()
	for i in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("3D rendered capture was empty")
		quit(1)
		return
	# Sample the world area, excluding top HUD and bottom controls. A flat blue
	# startup screen must not count as a successful graphical launch.
	var colors: Dictionary = {}
	for y in range(180, 520, 6):
		for x in range(250, 1030, 6):
			colors[image.get_pixel(x, y).to_html()] = true
	if colors.size() < 30:
		push_error("3D world capture is suspiciously flat: %d colors" % colors.size())
		quit(1)
		return
	if image.save_png("res://refuge-3d.png") != OK:
		push_error("Could not save 3D rendered capture")
		quit(1)
		return
	print("3D rendered capture: %dx%d, %d world colors" % [image.get_width(), image.get_height(), colors.size()])
	room.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	quit(0)
