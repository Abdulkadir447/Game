extends CanvasLayer
## UI root: owns the HUD and every full screen, routes gameplay input
## (inventory C/I, status, quest log J, map M, interact F, pause Esc),
## manages mouse capture and pauses the world behind overlays.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const HudScript = preload("res://scripts/game/hud.gd")
const StatusScript = preload("res://scripts/game/status_screen.gd")
const InventoryScript = preload("res://scripts/game/inventory_screen.gd")
const QuestLogScript = preload("res://scripts/game/quest_log_ui.gd")
const DialogueScript = preload("res://scripts/game/dialogue_ui.gd")
const ShopScript = preload("res://scripts/game/shop_ui.gd")
const MapScript = preload("res://scripts/game/map_ui.gd")
const MenusScript = preload("res://scripts/game/menus.gd")

var hud: Control = null
var status_screen: Control = null
var inventory_screen: Control = null
var quest_log: Control = null
var dialogue: Control = null
var shop: Control = null
var map_screen: Control = null
var menus: Control = null

var current_screen: String = ""   # "", status, inventory, quest_log, map, dialogue, shop, pause, death, victory, menu

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = HudScript.new()
	add_child(hud)
	status_screen = StatusScript.new()
	add_child(status_screen)
	inventory_screen = InventoryScript.new()
	add_child(inventory_screen)
	quest_log = QuestLogScript.new()
	add_child(quest_log)
	shop = ShopScript.new()
	add_child(shop)
	dialogue = DialogueScript.new()
	dialogue.shop_ui = shop
	add_child(dialogue)
	map_screen = MapScript.new()
	add_child(map_screen)
	menus = MenusScript.new()
	add_child(menus)
	menus.visible = false
	# v3 UI overhaul: one Theme resource sets the project-wide look (panels,
	# buttons, focus outlines, slider grabbers) on every screen. Children inherit
	# it, replacing the old scattered per-node overrides. Every Button also gets
	# tweened press/hover feedback so the UI feels alive.
	for screen in [hud, status_screen, inventory_screen, quest_log, dialogue, shop, map_screen, menus]:
		Theme2.apply_theme(screen)
		Theme2.juice_tree(screen)
	Game.toast.connect(_on_toast)
	Game.state_changed.connect(_on_state_changed)
	Game.landmark_discovered.connect(_on_landmark_discovered)
	Game.victory_reached.connect(_on_victory)

# ---------------------------------------------------------------------------
# Screen management
# ---------------------------------------------------------------------------
func close_all_screens() -> void:
	status_screen.visible = false
	inventory_screen.visible = false
	quest_log.visible = false
	dialogue.close_screen()
	shop.visible = false
	map_screen.visible = false
	current_screen = ""

func open_screen(screen_name: String) -> void:
	close_all_screens()
	current_screen = screen_name
	match screen_name:
		"status":
			status_screen.open_screen()
		"inventory":
			inventory_screen.open_screen()
		"quest_log":
			quest_log.open_screen()
		"map":
			map_screen.open_screen()
	# v3 UI overhaul: land keyboard/gamepad focus on the opened screen so
	# navigation is never ambiguous.
	Theme2.grab_first_focus(get_viewport())
	Game.set_state("paused")
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioSys.play_sfx("ui_open")

func close_screen_to_game() -> void:
	close_all_screens()
	menus.hide_all()
	menus.visible = false
	get_tree().paused = false
	Game.set_state("playing")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioSys.play_sfx("ui_close")

func open_dialogue(npc: Node) -> void:
	close_all_screens()
	current_screen = "dialogue"
	Game.set_state("dialogue")
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dialogue.open_for(npc)
	Theme2.grab_first_focus(get_viewport())
	AudioSys.play_sfx("ui_open")

func close_dialogue() -> void:
	dialogue.close_screen()
	shop.visible = false
	current_screen = ""
	get_tree().paused = false
	Game.set_state("playing")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func open_map() -> void:
	open_screen("map")

func close_map() -> void:
	close_screen_to_game()

func show_boot() -> void:
	## v2 VR login sequence (first thing the player ever sees).
	close_all_screens()
	hud.visible = false
	menus.visible = true
	current_screen = "menu"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menus.show_boot()

func show_main_menu() -> void:
	close_all_screens()
	hud.visible = false
	menus.visible = true
	menus.show_main_menu()
	current_screen = "menu"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_hud() -> void:
	menus.hide_all()
	menus.visible = false
	hud.visible = true

func show_death() -> void:
	close_all_screens()
	menus.visible = true
	menus.show_death()
	current_screen = "death"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_victory() -> void:
	close_all_screens()
	menus.visible = true
	menus.show_victory()
	current_screen = "victory"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
func _on_toast(message: String, color: Color) -> void:
	if hud != null:
		hud.show_toast(message, color)

func _on_landmark_discovered(landmark_id: String) -> void:
	if hud != null:
		var Data2 = load("res://scripts/game/data.gd")
		hud.show_area_title(str(Data2.LANDMARKS.get(landmark_id, {}).get("name", landmark_id)))

func _on_victory() -> void:
	show_victory()

func _on_state_changed(new_state: String) -> void:
	if new_state == "playing":
		hud.visible = true
		if current_screen == "menu" or current_screen == "death" or current_screen == "victory":
			menus.hide_all()
			menus.visible = false
			current_screen = ""
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif new_state == "dead":
		show_death()
	elif new_state == "menu":
		show_main_menu()

# ---------------------------------------------------------------------------
# Input routing
# ---------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		match current_screen:
			"":
				if Game.state == "playing":
					_open_pause()
			"pause":
				_resume()
			"status", "inventory", "quest_log", "map":
				close_screen_to_game()
			"dialogue":
				close_dialogue()
			"menu":
				pass
		get_viewport().set_input_as_handled()
		return
	if Game.state == "playing":
		if event.is_action_pressed("toggle_status"):
			open_screen("status")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("toggle_inventory"):
			open_screen("inventory")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("toggle_quest_log"):
			open_screen("quest_log")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("toggle_map"):
			open_screen("map")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact"):
			if Game.player != null and is_instance_valid(Game.player):
				Game.player.try_interact()
			get_viewport().set_input_as_handled()
	elif Game.state == "paused":
		# toggle keys close their own screens
		if event.is_action_pressed("toggle_status") and current_screen == "status":
			close_screen_to_game()
		elif event.is_action_pressed("toggle_inventory") and current_screen == "inventory":
			close_screen_to_game()
		elif event.is_action_pressed("toggle_quest_log") and current_screen == "quest_log":
			close_screen_to_game()
		elif event.is_action_pressed("toggle_map") and current_screen == "map":
			close_screen_to_game()

func _open_pause() -> void:
	current_screen = "pause"
	Game.set_state("paused")
	get_tree().paused = true
	menus.visible = true
	menus.show_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioSys.play_sfx("ui_open")

func _resume() -> void:
	menus.hide_all()
	menus.visible = false
	current_screen = ""
	get_tree().paused = false
	Game.set_state("playing")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioSys.play_sfx("ui_close")

# ---------------------------------------------------------------------------
# Menu button connections (called by main.gd after both exist)
# ---------------------------------------------------------------------------
func connect_menu_signals(handlers: Dictionary) -> void:
	if handlers.has("start_new_game"):
		menus.start_new_game.connect(handlers["start_new_game"])
	if handlers.has("continue_game"):
		menus.continue_game.connect(handlers["continue_game"])
	if handlers.has("quit_game"):
		menus.quit_game.connect(handlers["quit_game"])
	menus.resume_game.connect(_resume)
	menus.save_requested.connect(func() -> void:
		Game.save_game(false))
	if handlers.has("quit_to_menu"):
		menus.quit_to_menu_requested.connect(handlers["quit_to_menu"])
	if handlers.has("respawn"):
		menus.respawn_requested.connect(handlers["respawn"])
	menus.continue_after_victory.connect(func() -> void:
		menus.hide_all()
		menus.visible = false
		current_screen = ""
		Game.set_state("playing")
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
