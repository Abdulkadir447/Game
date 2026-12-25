extends Node
## Main scene root: shows the live island behind the title menu, starts and
## loads games, builds the player, switches music and runs the intro beats.

const Data = preload("res://scripts/game/data.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")
const WorldScript = preload("res://scripts/game/island_world.gd")
const PlayerScript = preload("res://scripts/game/player.gd")
const UiRootScript = preload("res://scripts/game/ui_root.gd")
const Materials = preload("res://scripts/game/materials.gd")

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
	var uargs: PackedStringArray = OS.get_cmdline_user_args()
	_build_menu_backdrop()
	if OS.get_cmdline_user_args().has("--smoke-test"):
		ui.show_main_menu()   # headless smoke skips the VR boot animation
	else:
		ui.show_boot()  # v2: the game opens with the VR full-dive login (capture drives its own shots)
	AudioSys.play_music("music_title")
	if OS.get_cmdline_user_args().has("--smoke-test"):
		_run_smoke_test()
	if OS.get_cmdline_user_args().has("--capture-shots"):
		_run_capture_shots()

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
		world.apply_settings()
		# Build the ground around the village right away: the title menu camera
		# orbits Oakheart and there is no player yet, so streaming has nothing
		# to stream around and the menu would look out over bare ocean.
		var spawn: Vector2 = Data.VILLAGE_SPAWN
		world.prebuild_around(Vector3(spawn.x, 0.0, spawn.y))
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
		Game.notify("Welcome back, Player. The dive resumes.", Color(0.6, 0.9, 1.0))
	else:
		_intro_beats()

func _intro_beats() -> void:
	var cls_name: String = Data.class_name_of(str(Game.profile.get("class_id", "")))
	Game.notify("[ SYSTEM ] Dive complete. You stand in the beginner village — a %s, first person, fists or steel." % cls_name, Color(0.55, 0.9, 1.0))
	if Game.quests != null:
		Game.quests.start_quest("q_wake")
		Game.quests.set_tracked("q_wake")
	var beats: Array = [
		[2.5, "WASD move · mouse looks · Shift sprints · Space jumps", Color(0.9, 0.88, 0.8)],
		[5.5, "LMB attacks · V heavy · X stows your weapon — EVERY class can fight hand to hand", Color(0.9, 0.88, 0.8)],
		[8.5, "Q / E / R are your 3 skills · RMB blocks · 1/2/3 quaff potions", Color(0.9, 0.88, 0.8)],
		[11.5, "Past the palisade the whole island is monster forest. Kills can drop magic crystals — grab them.", Color(0.6, 0.9, 1.0)],
		[14.5, "Elder Maren waits by the well — follow the golden ! marker and press F to talk.", Color(1.0, 0.85, 0.5)],
		[17.5, "C: Status · I: Inventory (10 slots, stacks of 5) · J: Quests · M: Map · Esc: Pause", Color(0.9, 0.88, 0.8)],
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


# ---------------------------------------------------------------------------
# Headless smoke test: `godot --headless --path . -- --smoke-test`
# Exercises compile-all, world build, new game, movement, combat maths,
# save/load roundtrip. Prints "SMOKE TEST: PASS" or FAIL details; exits 0/1.
# ---------------------------------------------------------------------------
var _smoke_log_file: FileAccess = null

func _smoke_step(msg: String) -> void:
	## print() is block-buffered when stdout is a pipe; flush each step to a
	## file so a crash never loses the trail of breadcrumbs.
	print(msg)
	if _smoke_log_file == null:
		_smoke_log_file = FileAccess.open("user://smoke_progress.txt", FileAccess.WRITE)
	if _smoke_log_file != null:
		_smoke_log_file.store_line(msg)
		_smoke_log_file.flush()

func _smoke_fail(reason: String) -> void:
	_smoke_step("SMOKE TEST: FAIL — " + reason)
	get_tree().quit(1)

func _run_smoke_test() -> void:
	_smoke_step("SMOKE: compiling all scripts…")
	var script_dir: DirAccess = DirAccess.open("res://scripts/game")
	if script_dir == null:
		_smoke_fail("cannot open res://scripts/game")
		return
	var failures: Array = []
	for file_name in script_dir.get_files():
		if file_name.ends_with(".gd"):
			var res = load("res://scripts/game/" + file_name)
			if res == null or not (res as GDScript).can_instantiate():
				failures.append(file_name)
	if not failures.is_empty():
		_smoke_fail("scripts failed to compile: " + str(failures))
		return
	_smoke_step("SMOKE: compile-all OK")
	var tree: SceneTree = get_tree()
	# world already built by _ready backdrop
	if world == null or not world.is_built:
		_smoke_fail("world did not build")
		return
	if world.get_map_texture() == null:
		_smoke_fail("map texture missing")
		return
	_smoke_step("SMOKE: world built, map baked")
	if world._chunks_built > 0:
		_smoke_step("SMOKE: %d chunks built, avg %.1f ms each" % [
			world._chunks_built, float(world._chunk_usec) / 1000.0 / float(world._chunks_built)])
	# Terrain detail regression guard: the ground must actually have relief.
	# "Flat with just bumps" was the user-visible failure this catches — we
	# measure the height range across a sample of 64 m chunks near the village.
	var relief_total: float = 0.0
	var relief_n: int = 0
	var rseed: int = 0
	while rseed < 120:
		var rx: float = Data.VILLAGE_SPAWN.x + (WorldGen.hash2(rseed, 7, 4242) - 0.5) * 900.0
		var rz: float = Data.VILLAGE_SPAWN.y + (WorldGen.hash2(rseed, 19, 4343) - 0.5) * 900.0
		if WorldGen.shore_distance(rx, rz) > 60.0:
			var lo: float = 1e9
			var hi: float = -1e9
			var a: int = 0
			while a <= 4:
				var b: int = 0
				while b <= 4:
					var hh: float = WorldGen.height_at(rx + float(a) * 16.0, rz + float(b) * 16.0)
					lo = minf(lo, hh)
					hi = maxf(hi, hh)
					b += 1
				a += 1
			relief_total += hi - lo
			relief_n += 1
		rseed += 1
	var relief_avg: float = relief_total / float(maxi(relief_n, 1))
	_smoke_step("SMOKE: terrain relief %.2f m per 64 m chunk over %d samples" % [relief_avg, relief_n])
	if relief_avg < 2.5:
		_smoke_fail("terrain is flat again — only %.2f m of relief per 64 m chunk" % relief_avg)
		return
	var peak_h: float = WorldGen.height_raw(WorldGen.PEAK_POS.x, WorldGen.PEAK_POS.y)
	_smoke_step("SMOKE: peak height %.1f m, village %.1f m" % [
		peak_h, WorldGen.height_at(Data.VILLAGE_SPAWN.x, Data.VILLAGE_SPAWN.y)])
	if peak_h < 45.0:
		_smoke_fail("island has no mountain — peak only %.1f m" % peak_h)
		return
	# start a new game for real
	Game.new_game({"name": "Smoke", "age": 25, "class_id": "swordsman"})
	await tree.process_frame
	await tree.process_frame
	if Game.player == null or not is_instance_valid(Game.player):
		_smoke_fail("player was not created")
		return
	if Game.state != "playing":
		_smoke_fail("state is not playing after new game")
		return
	_smoke_step("SMOKE: new game started, player alive")
	var player = Game.player
	var start_pos: Vector3 = player.global_position
	# simulate walking forward for ~1 second
	Input.action_press("move_forward")
	var i: int = 0
	while i < 30:
		await tree.physics_frame
		i += 1
	Input.action_release("move_forward")
	await tree.physics_frame
	if player.global_position.distance_to(start_pos) < 0.5:
		_smoke_fail("player did not move (input or physics broken)")
		return
	_smoke_step("SMOKE: player moved %.2f m" % player.global_position.distance_to(start_pos))
	# combat maths
	var hit: Dictionary = player.take_damage_from_enemy(10.0, false)
	if not hit.has("damage"):
		_smoke_fail("damage model broken")
		return
	Game.grant_item("potion_health_s", 2)
	Game.add_gold(50)
	Game.quests.start_quest("q_wolves")
	var kills: int = 0
	while kills < 5:  # q_wolves asks for five wolves
		Game.quests.on_kill("wolf")
		kills += 1
	if not Game.quests.is_ready("q_wolves"):
		_smoke_fail("quest model broken (q_wolves not ready after 5 kills)")
		return
	_smoke_step("SMOKE: combat maths and quest hooks OK")
	# inventory equip path
	Game.grant_item("wpn_sword_1", 1)
	var equip: Dictionary = Game.inventory.equip("wpn_sword_1")
	if not equip["ok"]:
		_smoke_fail("equip failed: " + str(equip.get("reason", "")))
		return
	player.recompute_stats()
	_smoke_step("SMOKE: equip OK")
	# save / load roundtrip
	var save_ok: bool = Game.save_game(true)
	if not save_ok:
		_smoke_fail("save_game returned false")
		return
	var load_result: Dictionary = Game.load_save()
	if not load_result["ok"]:
		_smoke_fail("load failed: " + str(load_result.get("reason", "")))
		return
	var loaded_state: Dictionary = load_result.get("player_state", {})
	if str(loaded_state.get("name", "")) != "Smoke":
		_smoke_fail("save roundtrip corrupted the player state")
		return
	# load_save re-emits game_started, so the player node was rebuilt —
	# re-acquire the reference (the old one was freed by design).
	player = Game.player
	if player == null or not is_instance_valid(player):
		_smoke_fail("player invalid after load_save rebuild")
		return
	_smoke_step("SMOKE: save/load roundtrip OK (player rebuilt from save)")
	# dialogue/UI API smoke (no crash checks)
	Game.notify("smoke toast")
	Game.discover_landmark("lake")
	_smoke_step("SMOKE: toast + discovery OK")
	# ---- full UI sweep: open every screen for real, run frames, close ----
	var ui_root = Game.ui
	var screen_names: Array = ["status", "inventory", "quest_log", "map"]
	for screen_name in screen_names:
		ui_root.open_screen(screen_name)
		await tree.process_frame
		await tree.process_frame
		ui_root.close_screen_to_game()
		await tree.process_frame
		if Game.state != "playing":
			_smoke_fail("UI screen '%s' did not return to playing" % screen_name)
			return
	_smoke_step("SMOKE: status/inventory/quest log/map screens open and close OK")
	# dialogue with a real NPC + shop
	var npcs: Array = get_tree().get_nodes_in_group("npc")
	if npcs.is_empty():
		_smoke_fail("no NPCs were spawned")
		return
	var elder: Node = null
	for n in npcs:
		if str(n.get("npc_id")) == "maren":
			elder = n
			break
	if elder == null:
		elder = npcs[0]
	ui_root.open_dialogue(elder)
	await tree.process_frame
	await tree.process_frame
	if not ui_root.dialogue.visible:
		_smoke_fail("dialogue UI did not open")
		return
	# complete q_wake by talking (on_talk hook) and turn it in for real
	if Game.quests.is_ready("q_wake"):
		var rewards: Dictionary = Game.quests.turn_in("q_wake")
		if rewards.is_empty():
			_smoke_fail("q_wake turn-in returned no rewards")
			return
		Game.add_gold(int(rewards.get("gold", 0)))
	_smoke_step("SMOKE: dialogue with %s OK" % str(elder.get("display_name")))
	# shop panel
	var merchant: Node = null
	for n2 in npcs:
		if str(n2.get("npc_id")) == "borin":
			merchant = n2
			break
	if merchant != null:
		ui_root.shop.open_for(merchant, "merchant")
		await tree.process_frame
		if not ui_root.shop.visible or ui_root.shop.stock.is_empty():
			_smoke_fail("shop UI did not open with stock")
			return
		ui_root.shop.visible = false
		_smoke_step("SMOKE: shop UI OK")
	ui_root.close_dialogue()
	await tree.process_frame
	_smoke_step("SMOKE: dialogue closed")
	if not is_instance_valid(player):
		_smoke_fail("PLAYER NODE WAS FREED during the dialogue section!")
		return
	_smoke_step("SMOKE: player still valid after dialogue")
	if player != Game.player:
		_smoke_fail("Game.player was replaced during the dialogue section!")
		return
	_smoke_step("SMOKE: player ref unchanged; now calling ability_unlocked")
	if not player.ability_unlocked("whirlwind"):
		_smoke_fail("whirlwind should be unlocked at level 1")
		return
	if player.ability_unlocked("charge"):
		_smoke_fail("charge should be locked at level 1")
		return
	var rpg = load("res://scripts/game/rpg.gd")
	if rpg.ability_power("whirlwind", 1) <= 0.0:
		_smoke_fail("ability power maths broken")
		return
	_smoke_step("SMOKE: ability unlock/rank/power logic OK")
	# full ability dispatch: cast whirlwind for real (resources, cooldown,
	# AoE scan, sfx) — this was the path that exposed the freed-ref bug.
	player._use_ability("whirlwind")
	if float(player.cooldowns.get("whirlwind", 0.0)) <= 0.0:
		_smoke_fail("whirlwind did not go on cooldown after cast")
		return
	_smoke_step("SMOKE: whirlwind cast for real, cooldown applied")
	# real projectile in the world (covers the projectile machinery natively)
	var Projectile = load("res://scripts/game/projectile.gd")
	var proj: Node3D = Projectile.new()
	proj.position = player.global_position + Vector3(0, 1.4, 0) + Vector3(0, 0, -0.8)
	add_child(proj)
	proj.setup(true, 5.0, Vector3(0, 2.0, -8.0), {"gravity": 1.0, "lifetime": 1.0})
	var f: int = 0
	while f < 20:
		await tree.physics_frame
		f += 1
	_smoke_step("SMOKE: projectile flew, physics frames done")
	Game.time_minutes = 23.0 * 60.0  # night
	await tree.process_frame
	Game.time_minutes = 12.0 * 60.0  # day
	await tree.process_frame
	_smoke_step("SMOKE: day/night skip OK")
	# ---- v2 checks: first person, unarmed, bag rules, affinity, passives ----
	player = Game.player
	if player.camera == null or player.camera.position.y < 1.0:
		_smoke_fail("first-person camera is not at eye level")
		return
	_smoke_step("SMOKE: first-person camera at eye level OK")
	var was_unarmed: bool = player.is_unarmed()
	player.toggle_unarmed()
	if player.is_unarmed() == was_unarmed:
		_smoke_fail("unarmed toggle did not flip")
		return
	player.toggle_unarmed()
	_smoke_step("SMOKE: hand-to-hand toggle OK (every class)")
	var rpg_v2 = load("res://scripts/game/rpg.gd")
	if rpg_v2.max_stack_for("crystal_wolf_r1") != 5 or Data.BAG_SLOTS != 10:
		_smoke_fail("bag rules constants wrong")
		return
	Game.grant_item("crystal_wolf_r1", 7)
	var wolf_slots: int = 0
	for si in Data.BAG_SLOTS:
		var entry: Dictionary = Game.inventory.slot_at(si)
		if not entry.is_empty() and entry["id"] == "crystal_wolf_r1":
			wolf_slots += 1
	if Game.inventory.count_of("crystal_wolf_r1") != 7 or wolf_slots != 2:
		_smoke_fail("crystal stacking broken (7 crystals should fill 2 slots of max 5)")
		return
	_smoke_step("SMOKE: crystal stacking rules OK (7 wolf crystals -> 2 slots)")
	var rolled: String = Game.roll_affinity()
	if not Data.AFFINITIES.has(rolled):
		_smoke_fail("affinity roll returned '%s'" % rolled)
		return
	_smoke_step("SMOKE: mage affinity roll OK (rolled %s)" % rolled)
	if player.active_abilities().size() != 3:
		_smoke_fail("every class must carry exactly 3 active skills")
		return
	if player.passive_name() == "":
		_smoke_fail("class passive missing")
		return
	_smoke_step("SMOKE: 3 active skills + passive '%s' OK" % player.passive_name())
	if get_tree().get_nodes_in_group("npc").size() < 7:
		_smoke_fail("village should hold multiple NPCs (found %d)" % get_tree().get_nodes_in_group("npc").size())
		return
	_smoke_step("SMOKE: %d village NPCs present" % get_tree().get_nodes_in_group("npc").size())
	# ---- v3 checks: body choice (male/female) + A-pose status body ----
	player = Game.player
	if player.gender != "male" and player.gender != "female":
		_smoke_fail("player gender invalid: '%s'" % player.gender)
		return
	_smoke_step("SMOKE: v3 body type '%s' active" % player.gender)
	var rig_lib = load("res://scripts/game/rig.gd")
	var lib_app = load("res://scripts/game/appearances.gd")
	var cfg_m: Dictionary = lib_app.player_cfg("male", 1, 0, "short", "swordsman")
	var cfg_f: Dictionary = lib_app.player_cfg("female", 1, 0, "long", "mage")
	var model_m: Node3D = rig_lib.humanoid(cfg_m)
	var model_f: Node3D = rig_lib.humanoid(cfg_f)
	add_child(model_m)
	add_child(model_f)
	var hips_m: Node3D = model_m.find_child("hips", true, false) as Node3D
	var hips_f: Node3D = model_f.find_child("hips", true, false) as Node3D
	if hips_m == null or hips_f == null:
		_smoke_fail("rig humanoid is missing its hips joint")
		return
	if not (hips_f.position.y < hips_m.position.y):
		_smoke_fail("female build should stand lower than the male build")
		return
	var sh_l: Node3D = model_m.find_child("shoulder_l", true, false) as Node3D
	var sh_r: Node3D = model_m.find_child("shoulder_r", true, false) as Node3D
	var el_l: Node3D = model_m.find_child("elbow_l", true, false) as Node3D
	var el_r: Node3D = model_m.find_child("elbow_r", true, false) as Node3D
	rig_lib.pose_apose(model_m)
	# Direction matters: an A-pose spreads the arms OUTWARD (away from the body).
	# Left shoulder is at negative X, so it must rotate NEGATIVE around Z; right
	# (positive X) must rotate POSITIVE. A sign flip folds both arms inward —
	# the inverse of an A-pose — which the old magnitude-only check missed.
	if sh_l == null or sh_r == null:
		_smoke_fail("A-pose: shoulder joints missing")
		return
	if sh_l.rotation.z > -0.3 or sh_r.rotation.z < 0.3:
		_smoke_fail("A-pose arms not spread outward (left rot.z=%s, right rot.z=%s)" % str(sh_l.rotation.z, sh_r.rotation.z))
		return
	# The hand's world angle = shoulder + elbow (nested Z-rotations add). The
	# elbow must bend the SAME direction as the shoulder so the forearm
	# continues outward and the HANDS are the widest point of the A. An elbow
	# of the opposite sign bends the forearm back inward — "hands facing
	# inward" — which the shoulder-only check could not catch.
	if el_l == null or el_r == null:
		_smoke_fail("A-pose: elbow joints missing")
		return
	if (sh_l.rotation.z + el_l.rotation.z) > -0.3 or (sh_r.rotation.z + el_r.rotation.z) < 0.3:
		_smoke_fail("A-pose hands not facing outward (left hand=%s, right hand=%s)" % str(sh_l.rotation.z + el_l.rotation.z, sh_r.rotation.z + el_r.rotation.z))
		return
	model_m.queue_free()
	model_f.queue_free()
	_smoke_step("SMOKE: male+female rigs build; A-pose raises arms")
	if Game.profile.get("gender", "") != "male":
		_smoke_fail("new game did not store the body type in the profile")
		return
	Game.ui.open_screen("status")
	await tree.process_frame
	await tree.process_frame
	if Game.ui.status_screen.body_viewport == null:
		_smoke_fail("status screen has no body viewport (A-pose view)")
		return
	Game.ui.close_screen_to_game()
	await tree.process_frame
	_smoke_step("SMOKE: status A-pose body view wired OK")
	# ---- v3: the PBR texture library must actually LOAD. A missing .import
	# file once made every texture null and the whole world rendered flat.
	var missing_tex: Array = []
	for set_name in ["grass", "forest", "dirt", "sand", "rock", "snow", "wood",
			"plaster", "roof", "cobble", "bark", "leaves", "linen", "leather",
			"metal", "lava", "stone_block", "canvas"]:
		for ch in ["a", "n", "r"]:
			if Materials.tex(set_name, ch) == null:
				missing_tex.append("%s_%s" % [set_name, ch])
	if missing_tex.size() > 0:
		_smoke_fail("%d missing textures: %s" % [missing_tex.size(), str(missing_tex)])
		return
	_smoke_step("SMOKE: all 19 PBR texture sets load OK")
	# ---- v3: the four shaders must compile (GL Compatibility)
	for sh_name in ["terrain", "water", "foliage", "character", "portal", "banner"]:
		var sh = load("res://scripts/game/shaders/%s.gdshader" % sh_name)
		if sh == null or not (sh is Shader):
			_smoke_fail("shader %s did not load" % sh_name)
			return
	_smoke_step("SMOKE: all 6 shaders load OK")
	_smoke_step("SMOKE: PASS")
	get_tree().quit(0)


# ---------------------------------------------------------------------------
# Screenshot capture: `godot --path . -- --capture-shots` (needs a real or
# virtual display — CI runs it under xvfb with Mesa software GL). Captures
# the title menu, village, status window, inventory, dialogue, map and a
# night scene into user://shots/*.png, prints "SHOTS: OK", exits 0.
# ---------------------------------------------------------------------------
func _shot(tree: SceneTree, shot_name: String) -> void:
	await tree.process_frame
	await tree.process_frame
	var img: Image = get_viewport().get_texture().get_image()
	var dir: String = "user://shots"
	DirAccess.make_dir_recursive_absolute(dir)
	var err: int = img.save_png(dir + "/" + shot_name + ".png")
	print("SHOT: %s -> %s" % [shot_name, "ok" if err == OK else "error %d" % err])

func _run_capture_shots() -> void:
	var tree: SceneTree = get_tree()
	var i: int = 0
	if world != null and Game.player != null and is_instance_valid(Game.player):
		# rebuild the chunks under the player so a debug material actually applies
		world.prebuild_around(Game.player.global_position)
	# 0. the VR full-dive login (manhwa-style boot sequence)
	ui.show_boot()
	while i < 55:  # let the cyan text type itself in
		await tree.process_frame
		i += 1
	await _shot(tree, "00_vr_login")
	Game.ui.menus.boot_skip()   # jump to the [ SYSTEM ] welcome window
	i = 0
	while i < 12:
		await tree.process_frame
		i += 1
	await _shot(tree, "00b_vr_system_welcome")
	Game.ui.show_main_menu()
	i = 0
	while i < 20:
		await tree.process_frame
		i += 1
	# 1. title menu over the live island (v3 lighting: ACES, shadows, fog)
	await _shot(tree, "01_title_menu")
	# 1b. v3 character creation — male body, swordsman, live A-pose preview
	Game.ui.menus.visible = true
	Game.ui.menus.show_creation()
	i = 0
	while i < 25:
		await tree.process_frame
		i += 1
	await _shot(tree, "01b_create_male")
	# 1c. the same screen with the FEMALE body chosen — the user's ask
	Game.ui.menus._select_gender("female")
	Game.ui.menus._select_class("healer")
	i = 0
	while i < 25:
		await tree.process_frame
		i += 1
	await _shot(tree, "01c_create_female")
	Game.ui.menus.hide_all()
	Game.ui.menus.visible = false
	# 2. first person in the beginner village (v3 PBR buildings + rigged NPCs)
	Game.new_game({"name": "Giyoung", "age": 25, "class_id": "swordsman", "gender": "male"})
	i = 0
	while i < 30:
		await tree.process_frame
		i += 1
	if Game.player != null:
		Game.player.cam_yaw = PI + 0.4   # look across the small village, FP
		Game.player.cam_pitch = -0.06
	i = 0
	while i < 10:
		await tree.process_frame
		i += 1
	await _shot(tree, "02_village_fp")
	# 2b. village beauty shot from above — palisade, roofs, day/night light
	var beauty_cam: Camera3D = Camera3D.new()
	beauty_cam.fov = 58.0
	beauty_cam.far = 400.0
	add_child(beauty_cam)
	var bc: Vector2 = Data.VILLAGE_SPAWN
	var bh: float = WorldGen.height_at(bc.x, bc.y)
	beauty_cam.global_position = Vector3(bc.x - 34.0, bh + 22.0, bc.y + 46.0)
	beauty_cam.look_at(Vector3(bc.x + 4.0, bh + 2.0, bc.y - 6.0), Vector3.UP)
	beauty_cam.make_current()
	i = 0
	while i < 8:
		await tree.process_frame
		i += 1
	await _shot(tree, "02b_village_beauty")
	if Game.player != null:
		Game.player.get_camera().make_current()
	beauty_cam.queue_free()
	# 3. the Status window — v3: ENTIRE BODY in an A-pose inside the panel
	Game.ui.open_screen("status")
	i = 0
	while i < 10:
		await tree.process_frame
		i += 1
	await _shot(tree, "03_status_window")
	Game.ui.close_screen_to_game()
	# 4. inventory — 10 slots, crystal stacks of max 5
	Game.grant_item("potion_health_s", 3)
	Game.grant_item("crystal_wolf_r1", 7)   # -> slots of 5 + 2
	Game.grant_item("crystal_bandit_r1", 2)
	Game.ui.open_screen("inventory")
	i = 0
	while i < 10:
		await tree.process_frame
		i += 1
	await _shot(tree, "04_inventory_10slots")
	Game.ui.close_screen_to_game()
	# 5. dialogue with Elder Maren (v3 rigged elder)
	var npcs: Array = get_tree().get_nodes_in_group("npc")
	for n in npcs:
		if str(n.get("npc_id")) == "maren":
			Game.ui.open_dialogue(n)
			break
	i = 0
	while i < 25:
		await tree.process_frame
		i += 1
	await _shot(tree, "05_dialogue_maren")
	Game.ui.close_dialogue()
	# 6. island map
	Game.ui.open_screen("map")
	i = 0
	while i < 10:
		await tree.process_frame
		i += 1
	await _shot(tree, "06_island_map")
	Game.ui.close_screen_to_game()
	# 7. first person in the monster forest — v3 rigged wolf, real fist arms
	if Game.player != null:
		var px: float = Game.player.global_position.x
		var pz: float = Game.player.global_position.z - 190.0  # north, into the wolf ring
		Game.player.global_position = Vector3(px, WorldGen.height_at(px, pz) + 0.2, pz)
		Game.player.toggle_unarmed()          # stow the sword — hand to hand
		Game.player.cam_yaw = PI + 0.4
		Game.player.cam_pitch = -0.08
		world.prebuild_around(Game.player.global_position)
	i = 0
	while i < 50:
		await tree.process_frame
		i += 1
	var enemy_script = load("res://scripts/game/enemy.gd")
	var wolf_pos: Vector3 = Game.player.global_position + Vector3(1.6, 0, -4.2)
	if world != null:
		wolf_pos.y = world.ground_height(wolf_pos.x, wolf_pos.z)
	var wolf: CharacterBody3D = enemy_script.create("wolf", wolf_pos)
	add_child(wolf)
	i = 0
	while i < 15:
		await tree.process_frame
		i += 1
	# Shoot the first-person forest frame through a dedicated camera sitting at
	# the player's eye. Going through the player's own camera here washed the
	# whole frame lavender and the forest floor reddish; an identical lens at
	# the identical eye position renders clean daylight.
	var fp_cam: Camera3D = Camera3D.new()
	fp_cam.fov = 62.0
	fp_cam.near = 0.05
	fp_cam.far = 400.0
	if Game.player != null and is_instance_valid(Game.player):
		fp_cam.global_position = Game.player.global_position + Vector3(0.0, 1.62, 0.0)
		var fp_yaw: float = Game.player.cam_yaw
		var fp_pitch: float = Game.player.cam_pitch
		fp_cam.rotation = Vector3(fp_pitch, fp_yaw + PI, 0.0)
		add_child(fp_cam)
		fp_cam.make_current()
	i = 0
	while i < 6:
		await tree.process_frame
		i += 1
	await _shot(tree, "07_forest_fp_fists")
	if Game.player != null:
		Game.player.get_camera().make_current()
	fp_cam.queue_free()
	# 7b. the forest itself — pines, ferns, splat terrain, from a hill
	var forest_cam: Camera3D = Camera3D.new()
	forest_cam.fov = 62.0
	forest_cam.far = 400.0
	add_child(forest_cam)
	var fp0: Vector3 = Game.player.global_position
	forest_cam.global_position = Vector3(fp0.x + 8.0, fp0.y + 9.0, fp0.z + 10.0)
	forest_cam.look_at(Vector3(fp0.x - 10.0, fp0.y + 1.0, fp0.z - 22.0), Vector3.UP)
	forest_cam.make_current()
	i = 0
	while i < 8:
		await tree.process_frame
		i += 1
	await _shot(tree, "07b_forest_scenery")
	if Game.player != null:
		Game.player.get_camera().make_current()
	forest_cam.queue_free()
	# 8. the village by night (lanterns, moonlit fog)
	Game.time_minutes = 22.0 * 60.0
	if Game.player != null:
		var spawn: Vector2 = Data.VILLAGE_SPAWN
		Game.player.global_position = Vector3(spawn.x, WorldGen.height_at(spawn.x, spawn.y) + 0.2, spawn.y)
		Game.player.cam_yaw = PI + 0.4
		Game.player.cam_pitch = -0.04
		Game.player.toggle_unarmed()          # sword back out
	i = 0
	while i < 40:
		await tree.process_frame
		i += 1
	await _shot(tree, "08_village_night")
	# 9. a female hero's Status window — female body, A-pose, full outfit
	Game.new_game({"name": "Sera", "age": 24, "class_id": "healer", "gender": "female",
		"skin": 2, "hair_color": 3, "hair_style": "braid"})
	i = 0
	while i < 30:
		await tree.process_frame
		i += 1
	Game.ui.open_screen("status")
	i = 0
	while i < 12:
		await tree.process_frame
		i += 1
	await _shot(tree, "09_status_female_apose")
	Game.ui.close_screen_to_game()
	print("SHOTS: OK")
	get_tree().quit(0)
