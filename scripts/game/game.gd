extends Node
## Game autoload — global orchestrator and signal bus for Aether Isle.
## Owns: settings, game state, runtime models (inventory/quests), world
## flags, time of day, profile bookkeeping (titles, kills, deaths, rep).
## Main.gd builds the actual world/player/UI and registers them here.

const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")
const SaveLoad = preload("res://scripts/game/save_load.gd")
const InputSetup = preload("res://scripts/game/input_setup.gd")
const InventoryModel = preload("res://scripts/game/inventory_model.gd")
const QuestModel = preload("res://scripts/game/quest_model.gd")

signal toast(message: String, color: Color)
signal state_changed(new_state: String)
signal stats_changed
signal gold_changed(gold: int)
signal quest_signal(quest_id: String, kind: String)   # kind: started/ready/completed/updated
signal landmark_discovered(landmark_id: String)
signal enemy_killed(enemy_id: String)
signal player_leveled(level: int)
signal player_died
signal game_started
signal victory_reached

# States: "menu", "loading", "playing", "paused", "dialogue", "dead", "victory"
var state: String = "menu"
var settings: Dictionary = {}

# Scene refs (set by main.gd)
var main: Node = null
var world: Node = null
var player: Node = null
var ui: Node = null

# Profile (persistent identity, separate from the Player node)
var profile: Dictionary = {}   # {name, age, class_id, affinity, gender, skin, hair_color, hair_style}
var affinity: String = ""       # mage-only: fire / water / earth / wind
var title: String = ""
var titles: Array = []
var kill_counts: Dictionary = {}     # enemy_id -> count
var kills_total: int = 0
var deaths: int = 0
var rep: int = 0
var playtime_seconds: float = 0.0

# Runtime models
var inventory = null   # InventoryModel
var quests = null      # QuestModel
var world_flags: Dictionary = {}

# Time: minutes in [0, 1440). A full day takes 12 real minutes.
var time_minutes: float = 8.0 * 60.0
var day_count: int = 1
const MINUTES_PER_SECOND: float = 2.0

var _autosave_timer: float = 0.0
const AUTOSAVE_INTERVAL: float = 300.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputSetup.setup()
	settings = SaveLoad.load_settings()
	apply_settings()

func _process(delta: float) -> void:
	if state == "playing":
		playtime_seconds += delta
		time_minutes += delta * MINUTES_PER_SECOND
		if time_minutes >= 1440.0:
			time_minutes -= 1440.0
			day_count += 1
			toast.emit("A new day dawns over the isle.", Color(0.8, 0.85, 1.0))
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL:
			_autosave_timer = 0.0
			if player != null and is_instance_valid(player) and player.is_alive():
				save_game(true)

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------
func set_state(new_state: String) -> void:
	state = new_state
	state_changed.emit(new_state)
	get_tree().paused = (new_state == "paused")

func is_gameplay_input_allowed() -> bool:
	return state == "playing"

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
func apply_settings() -> void:
	Engine.max_fps = clampi(int(settings.get("fps_cap", 30)), 0, 240)
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_scale = clampf(float(settings.get("render_scale", 0.75)), 0.4, 1.0)
	var audio: Node = get_node_or_null("/root/AudioSys")
	if audio != null:
		audio.set_volumes(float(settings.get("music_volume", 0.6)), float(settings.get("sfx_volume", 0.8)))
	if world != null and is_instance_valid(world) and world.has_method("apply_settings"):
		world.apply_settings()

func save_settings() -> void:
	SaveLoad.save_settings(settings)
	apply_settings()

# ---------------------------------------------------------------------------
# New game / load / save
# ---------------------------------------------------------------------------
func _fresh_world_flags() -> Dictionary:
	return {"opened": [], "dead_bosses": [], "gathered": {}, "discovered": ["oakheart"],
		"activated_waystones": ["ws_village"]}

func new_game(new_profile: Dictionary) -> void:
	var picked_class: String = str(new_profile.get("class_id", "swordsman"))
	# v2: choosing the mage rolls ONE of four affinities — fire, water,
	# earth or wind — and that fixes the 3rd skill. Others carry "".
	var rolled_affinity: String = ""
	if picked_class == "mage":
		var forced: String = str(new_profile.get("affinity", ""))
		if forced != "" and Data.AFFINITIES.has(forced):
			rolled_affinity = forced
		else:
			rolled_affinity = roll_affinity()
	affinity = rolled_affinity
	profile = {
		"name": str(new_profile.get("name", "Giyoung")),
		"age": clampi(int(new_profile.get("age", 25)), Data.AGE_MIN, Data.AGE_MAX),
		"class_id": picked_class,
		"affinity": rolled_affinity,
		# v3: the creation choices that shape the rigged body
		"gender": "female" if str(new_profile.get("gender", "male")) == "female" else "male",
		"skin": clampi(int(new_profile.get("skin", 1)), 0, 4),
		"hair_color": clampi(int(new_profile.get("hair_color", 0)), 0, 5),
		"hair_style": str(new_profile.get("hair_style", "short")),
	}
	title = ""
	titles = []
	kill_counts = {}
	kills_total = 0
	deaths = 0
	rep = 0
	playtime_seconds = 0.0
	time_minutes = 8.0 * 60.0
	day_count = 1
	_autosave_timer = 0.0
	inventory = InventoryModel.new(profile["class_id"])
	inventory.give_starter_kit(profile["class_id"])
	quests = QuestModel.new()
	_connect_quest_signals()
	world_flags = _fresh_world_flags()
	set_state("playing")
	game_started.emit()

static func roll_affinity() -> String:
	## Chance of getting one of the four affinities: fire, water, earth, wind.
	var ids: Array = Data.AFFINITY_IDS
	return str(ids[randi() % ids.size()])

func _connect_quest_signals() -> void:
	quests.quest_started.connect(func(qid: String) -> void:
		var def: Dictionary = Data.QUESTS.get(qid, {})
		toast.emit("Quest started: %s" % def.get("name", qid), Color(0.95, 0.85, 0.5))
		AudioSys.play_sfx("quest")
		quest_signal.emit(qid, "started"))
	quests.quest_ready.connect(func(qid: String) -> void:
		var def: Dictionary = Data.QUESTS.get(qid, {})
		toast.emit("Quest ready to turn in: %s" % def.get("name", qid), Color(0.5, 0.95, 0.6))
		AudioSys.play_sfx("quest")
		quest_signal.emit(qid, "ready"))
	quests.quest_completed.connect(func(qid: String) -> void:
		var def: Dictionary = Data.QUESTS.get(qid, {})
		toast.emit("Quest complete: %s" % def.get("name", qid), Color(1.0, 0.82, 0.4))
		AudioSys.play_sfx("quest_done")
		quest_signal.emit(qid, "completed"))
	quests.quest_updated.connect(func(qid: String) -> void:
		quest_signal.emit(qid, "updated"))

func has_save() -> bool:
	return SaveLoad.has_save()

func save_game(silent: bool = false) -> bool:
	if player == null or not is_instance_valid(player):
		if not silent:
			toast.emit("Cannot save right now.", Color(1.0, 0.5, 0.5))
		return false
	var player_state: Dictionary = player.serialize_state()
	player_state["name"] = profile.get("name", "Giyoung")
	player_state["age"] = int(profile.get("age", 25))
	player_state["class_id"] = profile.get("class_id", "swordsman")
	player_state["affinity"] = profile.get("affinity", "")
	player_state["gender"] = profile.get("gender", "male")
	player_state["skin"] = int(profile.get("skin", 1))
	player_state["hair_color"] = int(profile.get("hair_color", 0))
	player_state["hair_style"] = str(profile.get("hair_style", "short"))
	player_state["title"] = title
	player_state["titles"] = titles.duplicate()
	player_state["kill_counts"] = kill_counts.duplicate()
	player_state["kills"] = kills_total
	player_state["deaths"] = deaths
	player_state["rep"] = rep
	player_state["playtime_seconds"] = playtime_seconds
	var save_dict: Dictionary = SaveLoad.build_save_dict(
		player_state, inventory.to_dict(), quests.to_dict(), world_flags, time_minutes)
	var ok: bool = SaveLoad.save_game(save_dict)
	if ok:
		if not silent:
			toast.emit("Game saved.", Color(0.7, 0.9, 0.7))
	else:
		toast.emit("Saving failed — see the log for the reason.", Color(1.0, 0.4, 0.4))
	return ok

func load_save() -> Dictionary:
	## Returns {"ok", "reason"}; on success runtime models are ready and
	## main.gd builds the world, then calls player.apply_loaded_state.
	var result: Dictionary = SaveLoad.load_game()
	if not result["ok"]:
		return result
	var d: Dictionary = result["data"]
	var p: Dictionary = d["player"]
	affinity = str(p.get("affinity", ""))
	profile = {"name": str(p.get("name", "Giyoung")), "age": int(p.get("age", 25)), "class_id": str(p.get("class_id", "swordsman")), "affinity": affinity,
		# v1/v2 saves predate body choice: default to the male build
		"gender": "female" if str(p.get("gender", "male")) == "female" else "male",
		"skin": clampi(int(p.get("skin", 1)), 0, 4),
		"hair_color": clampi(int(p.get("hair_color", 0)), 0, 5),
		"hair_style": str(p.get("hair_style", "short"))}
	# v1 saves predate affinities: a v1 mage save rolls one now (migration)
	if profile["class_id"] == "mage" and affinity == "":
		affinity = roll_affinity()
		profile["affinity"] = affinity
	title = str(p.get("title", ""))
	titles = []
	for t in p.get("titles", []):
		titles.append(str(t))
	kill_counts = {}
	var kc = p.get("kill_counts", {})
	if kc is Dictionary:
		for k in kc:
			kill_counts[str(k)] = int(kc[k])
	kills_total = int(p.get("kills", 0))
	deaths = int(p.get("deaths", 0))
	rep = int(p.get("rep", 0))
	playtime_seconds = float(p.get("playtime_seconds", 0.0))
	time_minutes = float(d.get("time_minutes", 480.0))
	inventory = InventoryModel.new(profile["class_id"])
	if not inventory.from_dict(d["inventory"]):
		return {"ok": false, "reason": "The inventory block in the save is corrupted."}
	quests = QuestModel.new()
	_connect_quest_signals()
	if not quests.from_dict(d["quests"]):
		return {"ok": false, "reason": "The quest block in the save is corrupted."}
	world_flags = _fresh_world_flags()
	var wf: Dictionary = d["world"]
	for key in wf:
		world_flags[key] = wf[key]
	set_state("playing")
	game_started.emit()
	return {"ok": true, "reason": "", "player_state": p}

func quit_to_menu() -> void:
	get_tree().paused = false
	set_state("menu")

# ---------------------------------------------------------------------------
# Game events
# ---------------------------------------------------------------------------
func notify(message: String, color: Color = Color(0.92, 0.92, 0.95)) -> void:
	toast.emit(message, color)

func grant_item(item_id: String, count: int = 1) -> bool:
	return add_item_report(item_id, count)["ok"]

func add_item_report(item_id: String, count: int = 1) -> Dictionary:
	## v2 bag rules: 10 slots, stacks of 5 — same monster & rank share a
	## stack, more than 5 spills into a different slot. Says WHY on failure.
	if inventory == null:
		return {"ok": false, "reason": "No inventory yet."}
	var report: Dictionary = inventory.add_item_report(item_id, count)
	if report["ok"]:
		var def: Dictionary = Data.ITEMS.get(item_id, {})
		toast.emit("Received %s%s" % [def.get("name", item_id), (" x%d" % count) if count > 1 else ""], Data.rarity_color(int(def.get("rarity", 0))))
		AudioSys.play_sfx("pickup")
		if quests != null:
			quests.on_gather(item_id, count)
			quests.sync_collect_objectives(inventory.items)
		stats_changed.emit()
	else:
		toast.emit(report["reason"], Color(0.95, 0.7, 0.55))
	return report

func add_gold(amount: int) -> void:
	if inventory == null:
		return
	inventory.add_gold(amount)
	if amount > 0:
		toast.emit("+%d gold" % amount, Color(1.0, 0.85, 0.4))
		AudioSys.play_sfx("coin")
	gold_changed.emit(inventory.gold)

func register_kill(enemy_id: String, xp: int, gold: int) -> void:
	kills_total += 1
	kill_counts[enemy_id] = int(kill_counts.get(enemy_id, 0)) + 1
	var def: Dictionary = Data.ENEMIES.get(enemy_id, {})
	if quests != null:
		quests.on_kill(enemy_id)
	if gold > 0:
		add_gold(gold)
	if player != null and is_instance_valid(player):
		player.add_xp(xp)
	var enemy_name: String = def.get("name", enemy_id)
	toast.emit("%s defeated (+%d XP)" % [enemy_name, xp], Color(0.85, 0.9, 1.0))
	_check_kill_titles()
	enemy_killed.emit(enemy_id)
	stats_changed.emit()

func _check_kill_titles() -> void:
	for entry in Data.KILL_TITLES:
		var stat: String = entry["stat"]
		var enemy_kind: String = stat.trim_prefix("kills_")
		if int(kill_counts.get(enemy_kind, 0)) >= int(entry["count"]):
			grant_title(entry["title"])

func grant_title(new_title: String) -> void:
	if new_title == "" or titles.has(new_title):
		return
	titles.append(new_title)
	title = new_title
	toast.emit("Title earned: %s" % new_title, Color(1.0, 0.82, 0.4))
	AudioSys.play_sfx("quest_done")
	stats_changed.emit()

func discover_landmark(landmark_id: String) -> void:
	var discovered: Array = world_flags.get("discovered", [])
	if discovered.has(landmark_id):
		return
	discovered.append(landmark_id)
	world_flags["discovered"] = discovered
	var lm: Dictionary = Data.LANDMARKS.get(landmark_id, {})
	toast.emit("Discovered: %s" % lm.get("name", landmark_id), Color(0.6, 0.9, 1.0))
	AudioSys.play_sfx("discover")
	if quests != null:
		quests.on_discover(landmark_id)
	if player != null and is_instance_valid(player):
		player.add_xp(25)
	landmark_discovered.emit(landmark_id)

func on_player_died() -> void:
	deaths += 1
	set_state("dead")
	player_died.emit()

func respawn_player() -> void:
	if player != null and is_instance_valid(player):
		var loss: int = Rpg.respawn_gold_loss(inventory.gold if inventory != null else 0)
		if loss > 0 and inventory != null:
			inventory.spend_gold(loss)
			toast.emit("The temple's tithe: -%d gold" % loss, Color(1.0, 0.6, 0.5))
		var spawn: Vector2 = Data.VILLAGE_SPAWN
		player.respawn_at(Vector3(spawn.x + 40.0, 0.0, spawn.y - 10.0))
	set_state("playing")
	toast.emit("The light of the temple returns you to Oakheart.", Color(0.95, 0.9, 0.7))

func on_victory() -> void:
	if titles.has("Warden's Bane"):
		set_state("victory")
		victory_reached.emit()

func register_boss_death(enemy_id: String) -> void:
	var dead: Array = world_flags.get("dead_bosses", [])
	if not dead.has(enemy_id):
		dead.append(enemy_id)
		world_flags["dead_bosses"] = dead

func is_boss_dead(enemy_id: String) -> bool:
	return world_flags.get("dead_bosses", []).has(enemy_id)

func world_flag_add(flag: String, value: String) -> void:
	var arr: Array = world_flags.get(flag, [])
	if not arr.has(value):
		arr.append(value)
		world_flags[flag] = arr

func world_flag_has(flag: String, value: String) -> bool:
	return world_flags.get(flag, []).has(value)

func minutes_to_clock() -> String:
	var h: int = int(time_minutes / 60.0) % 24
	var m: int = int(time_minutes) % 60
	return "%02d:%02d" % [h, m]

func is_night() -> bool:
	return time_minutes >= 1200.0 or time_minutes < 300.0
