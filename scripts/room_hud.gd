class_name RoomHUD
extends CanvasLayer
## Godot 4.3: TouchScreenButton for simultaneous held actions, Button for menus.
## No VirtualJoystick (newer API), plugins, network or additional assets.

signal pause_requested
signal retry_requested

const ACTIONS: Array[String] = ["move_left", "move_right", "jump", "attack", "dodge", "interact"]

var touch_buttons: Array[TouchScreenButton] = []
var _touch_layer: Node2D
var _status: Label
var _story: Label
var _equipment: Label
var _objective: Label
var _interaction: Label
var _result: PanelContainer
var _result_title: Label
var _result_summary: Label
var _save_error: Label
var _pause_button: Button
var _playable: bool = true
var _paused: bool = false
var _action_captions: Array[Label] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.name = "Layout"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_status = _label(root, Vector2(8, 4), Vector2(208, 18), "", 10)
	_equipment = _label(root, Vector2(8, 20), Vector2(304, 14), "Weapon: None", 10)
	_objective = _label(root, Vector2(12, 36), Vector2(296, 14), "", 10)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story = _label(root, Vector2(12, 53), Vector2(296, 32), "", 10)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_button = _menu_button(root, "Pause", Vector2(220, 2), Vector2(44, 24))
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	var retry_button: Button = _menu_button(root, "Retry", Vector2(268, 2), Vector2(44, 24))
	retry_button.pressed.connect(func() -> void: retry_requested.emit())
	_touch_layer = Node2D.new()
	add_child(_touch_layer)
	_touch_button("move_left", "<", Vector2(8, 150), 32)
	_touch_button("move_right", ">", Vector2(44, 150), 32)
	_touch_button("jump", "Jump", Vector2(80, 150), 40)
	_touch_button("interact", "Use", Vector2(144, 150), 64)
	_touch_button("attack", "Hit", Vector2(216, 150), 44)
	_touch_button("dodge", "Dodge", Vector2(264, 150), 48)
	_interaction = _label(root, Vector2(12, 128), Vector2(296, 16), "", 10)
	_interaction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interaction.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))
	_save_error = _label(root, Vector2(12, 88), Vector2(296, 32), "", 9)
	_save_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_result(root)


func _label(parent: Node, at: Vector2, extent: Vector2, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.size = extent
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.08))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _menu_button(parent: Node, caption: String, at: Vector2, extent: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = extent
	button.add_theme_font_size_override("font_size", 10)
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button


func _touch_button(action: String, caption: String, at: Vector2, width: int) -> void:
	var button := TouchScreenButton.new()
	button.name = action
	button.action = action
	button.position = at
	button.passby_press = true
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.16, 0.27, 0.34, 0.95), Color(0.16, 0.27, 0.34, 0.95)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = width
	texture.height = 26
	button.texture_normal = texture
	var pressed: GradientTexture2D = texture.duplicate(true) as GradientTexture2D
	var pressed_gradient := Gradient.new()
	pressed_gradient.colors = PackedColorArray([Color(0.52, 0.64, 0.28), Color(0.52, 0.64, 0.28)])
	pressed.gradient = pressed_gradient
	button.texture_pressed = pressed
	_touch_layer.add_child(button)
	touch_buttons.append(button)
	var label: Label = _label(_touch_layer, at + Vector2(0, 4), Vector2(width, 18), caption, 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action_captions.append(label)


func show_status(health: int, enemy_health: int, cooldown: float) -> void:
	_status.text = "HP %d/3   Slime %d/3   Dodge %s" % [health, enemy_health, "READY" if cooldown <= 0.0 else "..."]


func show_story(text: String) -> void:
	_story.text = text


func show_paused(value: bool) -> void:
	_paused = value
	_pause_button.text = "Resume" if value else "Pause"


func set_playable(value: bool) -> void:
	_playable = value
	if not value:
		release_actions()
	for button: TouchScreenButton in touch_buttons:
		button.visible = value
	for caption: Label in _action_captions:
		caption.visible = value


func release_actions() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_actions()
		if _playable and not _paused:
			pause_requested.emit()


func _exit_tree() -> void:
	release_actions()


func show_equipment(caption: String) -> void:
	_equipment.text = "Weapon: " + caption


func show_objective(caption: String) -> void:
	_objective.text = caption


func show_interaction(caption: String, usable: bool) -> void:
	_interaction.text = "Use: " + caption if usable else ""
	for button: TouchScreenButton in touch_buttons:
		if button.action == "interact":
			button.modulate.a = 1.0 if usable else 0.4


func set_combat_enabled(value: bool) -> void:
	for button: TouchScreenButton in touch_buttons:
		if button.action in ["attack", "dodge"]:
			button.modulate.a = 1.0 if value else 0.4


func set_terminal(value: bool) -> void:
	_pause_button.disabled = value


func show_save_error(message: String) -> void:
	_save_error.text = message


func _build_result(root: Control) -> void:
	_result = PanelContainer.new()
	_result.name = "Result"
	_result.position = Vector2(24, 36)
	_result.size = Vector2(272, 100)
	root.add_child(_result)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_result.add_child(box)
	_result_title = Label.new()
	_result_title.add_theme_font_size_override("font_size", 18)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_result_title)
	_result_summary = Label.new()
	_result_summary.add_theme_font_size_override("font_size", 10)
	_result_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_result_summary)
	var button := Button.new()
	button.text = "Play Again"
	button.custom_minimum_size = Vector2(120, 26)
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(func() -> void: retry_requested.emit())
	box.add_child(button)
	_result.visible = false


func show_result(title: String, summary: String) -> void:
	_result_title.text = title
	_result_summary.text = summary
	_result.visible = true
	_save_error.position = Vector2(12, 146)
	_equipment.visible = false
	_objective.visible = false
	_story.visible = false
	_interaction.visible = false
	set_playable(false)
