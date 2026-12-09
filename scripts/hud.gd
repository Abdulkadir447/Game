class_name HUD
extends CanvasLayer
## HUD following the godot-ui-control skill:
## - Control nodes under a CanvasLayer (camera never moves them)
## - anchors + Containers for layout (no manual pixel positioning)
## - Theme overrides for font size / outline, focus neighbours set
## - Listens to the GameState event bus; Main never pushes values.

signal start_requested

var _score_label: Label
var _lives_label: Label
var _time_label: Label
var _best_label: Label
var _pause_label: Label
var _panel: CenterContainer
var _title_label: Label
var _body_label: Label
var _button: Button


func _ready() -> void:
	layer = 10
	# Keep the UI clickable while the game tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_top_bar()
	_build_pause_label()
	_build_message_panel()
	# Event-bus wiring (godot-signals-groups: autoload emits, HUD listens).
	GameState.score_changed.connect(_on_score_changed)
	GameState.lives_changed.connect(_on_lives_changed)
	GameState.time_changed.connect(_on_time_changed)
	_on_score_changed(GameState.score)
	_on_lives_changed(GameState.lives)
	_on_time_changed(GameState.elapsed)
	_refresh_best()


func format_time(seconds: float) -> String:
	var total: int = int(seconds)
	return "%d:%02d" % [total / 60, total % 60]


func show_message(title: String, body: String, button_text: String) -> void:
	_title_label.text = title
	_body_label.text = body
	_button.text = button_text
	_panel.visible = true
	_button.grab_focus()


func hide_message() -> void:
	_panel.visible = false


func show_pause(visible_pause: bool) -> void:
	_pause_label.visible = visible_pause


# --- Event-bus handlers -----------------------------------------------------

func _on_score_changed(value: int) -> void:
	_score_label.text = "Coins: %d" % value
	_refresh_best()


func _on_lives_changed(value: int) -> void:
	_lives_label.text = "Lives: %s" % "♥".repeat(maxi(value, 0))


func _on_time_changed(seconds: float) -> void:
	_time_label.text = "Time: %s" % format_time(seconds)


func _refresh_best() -> void:
	if GameState.best_score <= 0:
		_best_label.text = ""
	else:
		_best_label.text = "Best: %d pts in %s" % [GameState.best_score, format_time(GameState.best_time)]


# --- UI construction (anchors + containers, per godot-ui-control) -----------

func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("outline_size", 6)
	return label


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 16.0
	bar.offset_top = 12.0
	bar.offset_right = -16.0
	bar.add_theme_constant_override("separation", 24)
	add_child(bar)

	_score_label = _make_label("Coins: 0", 24)
	bar.add_child(_score_label)
	_lives_label = _make_label("Lives: ♥♥♥", 24)
	bar.add_child(_lives_label)
	_time_label = _make_label("Time: 0:00", 24)
	bar.add_child(_time_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)

	_best_label = _make_label("", 20)
	bar.add_child(_best_label)


func _build_pause_label() -> void:
	# Centred via anchors (PRESET_CENTER) + grow both ways — no pixels.
	_pause_label = _make_label("PAUSED — Esc to resume", 32)
	_pause_label.set_anchors_preset(Control.PRESET_CENTER)
	_pause_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.visible = false
	add_child(_pause_label)


func _build_message_panel() -> void:
	_panel = CenterContainer.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(box)

	_title_label = _make_label("Kano Dash", 56)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title_label)

	_body_label = _make_label("", 22)
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_body_label)

	_button = Button.new()
	_button.text = "Start"
	_button.custom_minimum_size = Vector2(220, 52)
	_button.add_theme_font_size_override("font_size", 24)
	# Focus neighbours: gamepad/keyboard can reach the button.
	_button.focus_neighbor_top = _button.get_path()
	_button.pressed.connect(func() -> void: start_requested.emit())
	box.add_child(_button)
	_panel.visible = false
