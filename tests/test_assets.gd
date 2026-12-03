extends SceneTree
## Engine-side asset integration + real tile collision test (Godot 4.3).
## Run after --import: godot --headless --path . --script res://tests/test_assets.gd

var failed: int = 0
var passed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: " + label)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	_check(scene != null, "main scene loads")
	if scene == null:
		quit(1)
		return
	var main: Node = scene.instantiate()
	root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	var sprite: AnimatedSprite2D = player.get_node("Visual/Squash/Sprite") as AnimatedSprite2D
	_check(sprite.sprite_frames.get_frame_count("idle") == 2, "idle frames")
	_check(sprite.sprite_frames.get_frame_count("run") == 4, "run frames")
	_check(sprite.sprite_frames.get_frame_count("jump") == 1, "jump frame")
	_check(not player.is_physics_processing(), "title freezes player")
	var terrain: TileMapLayer = main.get_node("LevelBuilder/Terrain") as TileMapLayer
	_check(terrain.get_used_cells().size() > 600, "map tiles populated")
	_check(terrain.tile_set.get_physics_layers_count() == 1, "terrain physics layer")
	var atlas: TileSetAtlasSource = terrain.tile_set.get_source(0) as TileSetAtlasSource
	for x in range(4):
		_check(atlas.get_tile_data(Vector2i(x, 0), 0).get_collision_polygons_count(0) == 1, "tile collision %d" % x)
	for coin: Node in get_nodes_in_group("coin"):
		var visual: AnimatedSprite2D = coin.get_node("Visual") as AnimatedSprite2D
		_check(visual.sprite_frames.get_frame_count("spin") == 4, "coin spin")
	for bus_name: String in ["Music", "SFX"]:
		var index: int = AudioServer.get_bus_index(bus_name)
		_check(index > 0, bus_name + " bus exists")
		if index > 0:
			_check(AudioServer.get_bus_send(index) == "Master", bus_name + " sends to Master")
	var audio: Node = root.get_node("AudioManager")
	var music: AudioStreamPlayer = audio.get_node("MusicPlayer") as AudioStreamPlayer
	var wav: AudioStreamWAV = music.stream as AudioStreamWAV
	_check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "music loops")
	_check(absf(wav.get_length() - 8.0) < 0.01, "music is eight seconds")

	main.call("_begin_playing")
	for i in range(90):
		await physics_frame
	_check(player.is_on_floor(), "player lands on real tile physics")
	_check(absf(player.global_position.y - 582.0) < 2.0, "feet align with 600px ground")
	main.call("_toggle_pause")
	_check(paused, "pause works")
	_check(not player.can_process(), "player does not inherit root ALWAYS")
	_check(not terrain.can_process(), "terrain children pause")
	main.call("_toggle_pause")
	audio.call("stop_music")
	main.queue_free()
	await process_frame
	print("Asset integration: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
