class_name LifeHUD
extends CanvasLayer
## Six multitouch gameplay actions; scrollable native Controls for all menus.

signal chosen(id: String)
signal pause_requested
signal journal_requested

const ACTIONS: Array[String] = ["move_left", "move_right", "jump", "attack", "dodge", "interact"]
var buttons: Array[TouchScreenButton] = []
var captions: Array[Label] = []
var status: Label
var objective: Label
var prompt: Label
var message: Label
var panel: PanelContainer
var menu_title: Label
var menu_body: Label
var options_box: VBoxContainer
var scroll: ScrollContainer
var menu_exit: Button
var _exit_id: String = "close"
var _touch_root: Node2D
var _root: Control


func _ready() -> void:
	_root = Control.new()
	_root.name = "Layout"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	status = label_at(Vector2(7, 3), Vector2(218, 13), 9)
	objective = label_at(Vector2(7, 17), Vector2(306, 14), 10)
	message = label_at(Vector2(7, 33), Vector2(306, 26), 9)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt = label_at(Vector2(6, 132), Vector2(308, 15), 10)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_color", Color("ffe2a3"))
	var notes: Button = menu_button("Notes", Vector2(224, 1), Vector2(42, 17))
	notes.pressed.connect(func() -> void: journal_requested.emit())
	var pause: Button = menu_button("Menu", Vector2(270, 1), Vector2(43, 17))
	pause.pressed.connect(func() -> void: pause_requested.emit())
	_touch_root = Node2D.new()
	add_child(_touch_root)
	var names: Array[String] = ["<", ">", "Jump", "Sword", "Pulse", "Use"]
	var widths: Array[int] = [34, 34, 44, 46, 58, 66]
	var x: int = 5
	for i in range(ACTIONS.size()):
		var button := TouchScreenButton.new()
		button.action = ACTIONS[i]
		button.position = Vector2(x, 151)
		var texture := GradientTexture2D.new()
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color("25394c"), Color("25394c")])
		texture.gradient = ramp
		texture.width = widths[i]
		texture.height = 26
		button.texture_normal = texture
		var pressed: GradientTexture2D = texture.duplicate(true) as GradientTexture2D
		pressed.gradient.colors = PackedColorArray([Color("617d69"), Color("617d69")])
		button.texture_pressed = pressed
		_touch_root.add_child(button)
		buttons.append(button)
		var caption: Label = _label(names[i], 11)
		caption.position = Vector2(x, 154)
		caption.size = Vector2(widths[i], 20)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_touch_root.add_child(caption)
		captions.append(caption)
		x += widths[i] + 4
	_build_panel()


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("eef0d8"))
	label.add_theme_color_override("font_outline_color", Color("101726"))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func label_at(at: Vector2, extent: Vector2, font_size: int) -> Label:
	var label: Label = _label("", font_size)
	label.position = at
	label.size = extent
	_root.add_child(label)
	return label


func menu_button(text: String, at: Vector2, extent: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = extent
	button.add_theme_font_size_override("font_size", 9)
	_root.add_child(button)
	return button


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.name = "StoryPanel"
	panel.position = Vector2(8, 22)
	panel.size = Vector2(304, 154)
	_root.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	margin.add_child(box)
	menu_title = _label("", 14)
	box.add_child(menu_title)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	options_box = VBoxContainer.new()
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_theme_constant_override("separation", 5)
	scroll.add_child(options_box)
	# Begin/Return/Cancel must remain reachable without discovering scrolling.
	menu_exit = Button.new()
	menu_exit.custom_minimum_size.y = 27
	menu_exit.add_theme_font_size_override("font_size", 11)
	menu_exit.pressed.connect(_exit_pressed)
	box.add_child(menu_exit)
	panel.hide()


func show_menu(title: String, text: String, options: Array[Dictionary]) -> void:
	release_actions()
	set_gameplay(false)
	menu_title.text = title
	for child in options_box.get_children():
		options_box.remove_child(child)
		child.queue_free()
	menu_body = _label(text, 11)
	menu_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.custom_minimum_size.x = 264
	options_box.add_child(menu_body)
	menu_exit.hide()
	for option: Dictionary in options:
		if str(option["id"]) in ["close", "cancel"]:
			_exit_id = str(option["id"])
			menu_exit.text = str(option["label"])
			menu_exit.disabled = not bool(option.get("enabled", true))
			menu_exit.show()
			continue
		var button := Button.new()
		button.text = str(option["label"])
		button.custom_minimum_size.y = 27
		button.add_theme_font_size_override("font_size", 11)
		button.disabled = not bool(option.get("enabled", true))
		button.pressed.connect(_choose.bind(str(option["id"])))
		options_box.add_child(button)
	scroll.scroll_vertical = 0
	panel.show()


func close_menu() -> void:
	panel.hide()
	set_gameplay(true)


func set_gameplay(value: bool) -> void:
	for button: TouchScreenButton in buttons:
		button.visible = value
	for caption: Label in captions:
		caption.visible = value
	prompt.visible = value
	if not value:
		release_actions()


func release_actions() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _exit_tree() -> void:
	release_actions()


func _choose(id: String) -> void:
	chosen.emit(id)


func _exit_pressed() -> void:
	chosen.emit(_exit_id)
