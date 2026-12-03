extends SceneTree
## Headless lifecycle test: import first, then --script this file.
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _run() -> void:
	create_timer(5.0).timeout.connect(func() -> void: quit(1))
	var stage := Node2D.new()
	root.add_child(stage)
	var slash: PixelEffect = PixelEffect.spawn(stage, &"slash", Vector2(96.4, 143.8), -1)
	check(slash.position == Vector2(96, 144), "spawn rounds to pixel grid")
	check(slash.scale == Vector2(-1, 1), "left-facing effect mirrors around actor pivot")
	check(not slash.sprite.sprite_frames.get_animation_loop(&"play"), "one shot must not loop")
	slash.set_frozen(true)
	await create_timer(0.1).timeout
	check(slash.sprite.frame == 0, "paused effect does not animate")
	slash.set_frozen(false)
	PixelEffect.spawn(stage, &"pickup", Vector2(96, 144))
	PixelEffect.spawn(stage, &"impact", Vector2(125, 144))
	check(stage.get_child_count() == 3, "effects can overlap without replacing one another")
	await create_timer(1.7).timeout
	check(stage.get_child_count() == 0, "animation_finished frees every completed effect")
	stage.queue_free()
	await process_frame
	print("Pixel effect lifecycle failures: ", failures)
	quit(1 if failures > 0 else 0)
