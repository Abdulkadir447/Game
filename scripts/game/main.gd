extends Node
## Main scene root: shows the live island behind the title menu, starts and
## loads games, builds the player, switches music and runs the intro beats.

const Data = preload("res://scripts/game/data.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")
const WorldScript = preload("res://scripts/game/island_world.gd")
const PlayerScript = preload("res://scripts/game/player.gd")
const UiRootScript = preload("res://scripts/game/ui_root.gd")

var world: Node3D = null
var menu_camera: Camera3D = null
var ui: CanvasLayer = null
var menu_angle: float = 0.0
var music_timer: float = 0.0
var _loading_from_save: bool = false

func _ready() -> void:
	Game.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = UiRootScript.new()
	add_child(ui)
	Game.ui = ui
	_connect_menu_signals()
	Game.game_started.connect(_on_game_started)
	_build_menu_backdrop()
	ui.show_main_menu()
	AudioSys.play_music("music_title")

func _connect_menu_signals() -> void:
	ui.connect_menu_signals({
		"start_new_game": Callable(self, "_start_new_game"),
		"continue_game": Callable(self, "_continue_game"),
		"quit_game": Callable(self, "_quit_game"),
		"quit_to_menu": Callable(self, "_quit_to_menu"),
		"respawn": Callable(self, "_respawn"),
	})

# ---------------------------------------------------------------------------
# Menu backdrop: the real island, slow orbital camera over Oakheart
# ---------------------------------------------------------------------------
func _build_menu_backdrop() -> void:
	if world == null:
		world = WorldScript.new()
		world.name = "IslandWorld"
		add_child(world)
		Game.world = world
		world.build_world()
		var spawn: Vector2 = Data.VILLAGE_SPAWN
		world.prebuild_around(Vector3(spawn.x, 0, spawn.y))
	if menu_camera == null:
		menu_camera = Camera3D.new()
		menu_camera.far = 400.0
		menu_camera.fov = 55.0
		add_child(menu_camera)
	menu_camera.make_current()
	_update_menu_camera(0.0)

func _update_menu_camera(delta: float) -> void:
	menu_angle += delta * 0.06
	var center: Vector2 = Data.LANDMARKS["oakheart"]["pos"]
	var h: float = WorldGen.height_at(center.x, center.y)
	var x: float = center.x + cos(menu_angle) * 55.0
	var z: float = center.y + sin(menu_angle) * 55.0
	var y: float = maxf(WorldGen.height_at(x, z), h) + 26.0
	menu_camera.global_position = Vector3(x, y, z)
	menu_camera.look_at(Vector3(center.x, h + 4.0, center.y), Vector3.UP)

func _process(delta: float) -> void:
	if Game.state == "menu" or Game.state == "loading":
		if menu_camera != null:
			_update_menu_camera(delta)
	music_timer -= delta
	if music_timer <= 0.0:
		music_timer = 2.5
		_update_music()

func _update_music() -> void:
	if Game.state == "menu" or Game.state == "loading":
		AudioSys.play_music("music_title")
		return
	if Game.state == "playing":
		var boss_active: bool = false
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and enemy.is_alive() and enemy.ai == "boss" and enemy.has_target:
				boss_active = true
				break
		if boss_active:
			AudioSys.play_music("music_boss")
		elif Game.is_night():
			AudioSys.play_music("music_night")
		else:
			AudioSys.play_music("music_day")

# ---------------------------------------------------------------------------
# Game flow
# ---------------------------------------------------------------------------
func _start_new_game(profile: Dictionary) -> void:
	AudioSys.pregenerate_all()
	Game.set_state("loading")
	ui.menus.hide_all()
	Game.new_game(profile)

func _on_game_started() -> void:
	if _loading_from_save:
		return  # _continue_game builds the player itself, with save state
	_build_player_from_profile(false)

func _build_player_from_profile(from_save: bool, player_state: Dictionary = {}) -> void:
	if world == null:
		_build_menu_backdrop()
	# remove an existing player node (menu -> game, or load after quit)
	if Game.player != null and is_instance_valid(Game.player):
		Game.player.queue_free()
		Game.player = null
	var player: CharacterBody3D = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	Game.player = player
	var spawn: Vector2 = Data.VILLAGE_SPAWN
	var class_id: String = str(Game.profile.get("class_id", "swordsman"))
	if from_save and not player_state.is_empty():
		player.initialize(class_id, {}, 1, 0, {})
		player.apply_loaded_state(player_state)
	else:
		player.initialize(class_id)
		var ground: float = WorldGen.height_at(spawn.x, spawn.y)
		player.global_position = Vector3(spawn.x, ground + 0.2, spawn.y)
		player.rebuild_visual()
	world.prebuild_around(player.global_position)
	world.apply_settings()
	if menu_camera != null:
		menu_camera.queue_free()
		menu_camera = null
	player.get_camera().make_current()
	ui.show_hud()
	Game.set_state("playing")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if from_save:
		Game.notify("Welcome back to Ashen Isle.", Color(0.7, 0.9, 1.0))
	else:
		_intro_beats()

func _intro_beats() -> void:
	var cls_name: String = Data.class_name_of(str(Game.profile.get("class_id", "")))
	Game.notify("You wash ashore near Oakheart — a %s with salt on their lips." % cls_name, Color(0.85, 0.92, 1.0))
	if Game.quests != null:
		Game.quests.start_quest("q_wake")
		Game.quests.set_tracked("q_wake")
	var beats: Array = [
		[2.5, "WASD move · mouse looks · Shift sprints · Space jumps", Color(0.9, 0.88, 0.8)],
		[5.5, "LMB attack combo · V heavy · RMB hold to block, tap just before a hit to PARRY", Color(0.9, 0.88, 0.8)],
		[8.5, "Q / E / R are your class abilities · 1/2/3 quaff potions", Color(0.9, 0.88, 0.8)],
		[11.5, "Elder Maren waits by the well — follow the golden ! marker and press F to talk.", Color(1.0, 0.85, 0.5)],
		[14.5, "C: Status sheet · I: Inventory · J: Quests · M: Map & fast travel · Esc: Pause", Color(0.9, 0.88, 0.8)],
	]
	var tree: SceneTree = get_tree()
	for beat in beats:
		tree.create_timer(float(beat[0]), false).timeout.connect(func() -> void:
			if Game.state == "playing":
				Game.notify(str(beat[1]), beat[2]))

func _continue_game() -> void:
	AudioSys.pregenerate_all()
	_loading_from_save = true
	var result: Dictionary = Game.load_save()
	_loading_from_save = false
	if not result["ok"]:
		Game.notify(str(result.get("reason", "Could not load the save.")), Color(1.0, 0.5, 0.5))
		AudioSys.play_sfx("error")
		return
	# game_started already fired inside load_save; rebuild with state
	_build_player_from_profile(true, result.get("player_state", {}))

func _quit_game() -> void:
	get_tree().quit()

func _quit_to_menu() -> void:
	Game.save_game(true)
	if Game.player != null and is_instance_valid(Game.player):
		Game.player.queue_free()
		Game.player = null
	Game.quit_to_menu()
	if menu_camera == null:
		menu_camera = Camera3D.new()
		menu_camera.far = 400.0
		menu_camera.fov = 55.0
		add_child(menu_camera)
	_update_menu_camera(0.0)
	menu_camera.make_current()
	ui.show_main_menu()
	AudioSys.play_music("music_title")

func _respawn() -> void:
	Game.respawn_player()
	# rebuilt world chunks around village
	if Game.player != null and world != null:
		world.prebuild_around(Game.player.global_position)
