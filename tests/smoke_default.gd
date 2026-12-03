extends SceneTree
## Load the configured main scene with the real renderer and clean up normally.
## Run under a display / Xvfb, not Godot 4.3's incomplete dummy mesh backend.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		push_error("Default scene failed to load: " + path)
		quit(1)
		return
	var scene: Node = packed.instantiate()
	scene.set("persistence", false)
	root.add_child(scene)
	for i in range(120):
		await physics_frame
	scene.queue_free()
	await physics_frame
	await physics_frame
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	print("Default scene smoke passed: " + path)
	quit(0)
