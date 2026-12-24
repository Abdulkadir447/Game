extends RefCounted
## Registers every input action in code at startup. No fragile hand-written
## InputEvent serialization in project.godot. Keys follow the player's
## requested keybind list: WASD move, Shift sprint, Space jump, Ctrl crouch,
## Alt dodge, LMB attack, RMB block/parry, V heavy, Q/E/R abilities, F interact,
## 1/2/3 potions, X stow/draw weapon (hand-to-hand), I/Tab inventory, C status,
## J quest log, M map, Esc pause.

static func _key(action: String, keycode: Key) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)

static func _mouse(action: String, button: MouseButton) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)

static func _add(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)

static func setup() -> void:
	var actions: Array = ["move_forward", "move_back", "move_left", "move_right",
		"jump", "sprint", "crouch", "dodge", "attack", "heavy", "block",
		"ability_1", "ability_2", "ability_3", "interact",
		"potion_1", "potion_2", "potion_3", "toggle_weapon",
		"toggle_inventory", "toggle_status", "toggle_quest_log", "toggle_map", "pause_game"]
	for action in actions:
		_add(action)
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("jump", KEY_SPACE)
	_key("sprint", KEY_SHIFT)
	_key("crouch", KEY_CTRL)
	_key("dodge", KEY_ALT)
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_key("heavy", KEY_V)
	_mouse("block", MOUSE_BUTTON_RIGHT)
	_key("ability_1", KEY_Q)
	_key("ability_2", KEY_E)
	_key("ability_3", KEY_R)
	_key("interact", KEY_F)
	_key("potion_1", KEY_1)
	_key("potion_2", KEY_2)
	_key("potion_3", KEY_3)
	_key("toggle_weapon", KEY_X)
	_key("toggle_inventory", KEY_I)
	_key("toggle_inventory", KEY_TAB)
	_key("toggle_status", KEY_C)
	_key("toggle_quest_log", KEY_J)
	_key("toggle_map", KEY_M)
	_key("pause_game", KEY_ESCAPE)
