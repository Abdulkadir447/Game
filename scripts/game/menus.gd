extends Control
## Front-end menus: title screen, character creation (name, age, six class
## cards), settings, pause menu, death screen and victory screen.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")
const SaveLoad = preload("res://scripts/game/save_load.gd")

signal start_new_game(profile: Dictionary)
signal continue_game
signal quit_game
signal resume_game
signal save_requested
signal quit_to_menu_requested
signal respawn_requested
signal continue_after_victory

var main_menu: Control = null
var creation: Control = null
var settings_panel: Control = null
var pause_menu: Control = null
var death_screen: Control = null
var victory_screen: Control = null

var name_edit: LineEdit = null
var age_spin: SpinBox = null
var selected_class: String = "swordsman"
var class_buttons: Dictionary = {}
var class_detail: Control = null
var continue_button: Button = null
var settings_controls: Dictionary = {}

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_main_menu()
	_build_creation()
	_build_settings()
	_build_pause()
	_build_death()
	_build_victory()
	hide_all()

func hide_all() -> void:
	for screen in [main_menu, creation, settings_panel, pause_menu, death_screen, victory_screen]:
		screen.visible = false

# ---------------------------------------------------------------------------
# Main menu
# ---------------------------------------------------------------------------
func _build_main_menu() -> void:
	main_menu = Control.new()
	main_menu.size = Vector2(1280, 720)
	add_child(main_menu)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.35)
	shade.size = Vector2(1280, 720)
	main_menu.add_child(shade)
	var title: Label = Theme2.label("AETHER ISLE", 64, Theme2.GOLD_BRIGHT)
	title.position = Vector2(340, 130)
	title.size = Vector2(600, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 12)
	main_menu.add_child(title)
	var subtitle: Label = Theme2.label("A fantasy of steel, spell and tide — on an island of fifteen square kilometres", Theme2.FONT_MED, Color(0.9, 0.88, 0.8))
	subtitle.position = Vector2(240, 216)
	subtitle.size = Vector2(800, 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	subtitle.add_theme_constant_override("outline_size", 6)
	main_menu.add_child(subtitle)
	var y: float = 320.0
	var new_b: Button = Theme2.button("New Game", Theme2.FONT_LARGE, Vector2(280, 52))
	new_b.position = Vector2(500, y)
	new_b.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_open")
		show_creation())
	main_menu.add_child(new_b)
	continue_button = Theme2.button("Continue", Theme2.FONT_LARGE, Vector2(280, 52))
	continue_button.position = Vector2(500, y + 64.0)
	continue_button.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_click")
		continue_game.emit())
	main_menu.add_child(continue_button)
	var settings_b: Button = Theme2.button("Settings", Theme2.FONT_LARGE, Vector2(280, 52))
	settings_b.position = Vector2(500, y + 128.0)
	settings_b.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_open")
		show_settings())
	main_menu.add_child(settings_b)
	var quit_b: Button = Theme2.button("Quit", Theme2.FONT_LARGE, Vector2(280, 52))
	quit_b.position = Vector2(500, y + 192.0)
	quit_b.pressed.connect(func() -> void:
		quit_game.emit())
	main_menu.add_child(quit_b)
	var footer: Label = Theme2.label("Runs on the floor spec: 4 GB RAM · 1.10 GHz · OpenGL. Everything procedural; nothing to download.", Theme2.FONT_TINY, Color(0.75, 0.73, 0.68))
	footer.position = Vector2(240, 660)
	footer.size = Vector2(800, 24)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_menu.add_child(footer)

func show_main_menu() -> void:
	hide_all()
	main_menu.visible = true
	continue_button.disabled = not Game.has_save()
	if Game.has_save():
		continue_button.text = "Continue"
	else:
		continue_button.text = "Continue (no save)"

# ---------------------------------------------------------------------------
# Character creation
# ---------------------------------------------------------------------------
func _build_creation() -> void:
	creation = Control.new()
	creation.size = Vector2(1280, 720)
	creation.visible = false
	add_child(creation)
	creation.add_child(Theme2.dimmer(Color(0.03, 0.02, 0.05, 0.9)))
	var frame: Panel = Panel.new()
	frame.position = Vector2(90, 40)
	frame.size = Vector2(1100, 640)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	creation.add_child(frame)
	var title: Label = Theme2.label("Create Your Character", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(120, 56)
	creation.add_child(title)
	# identity row
	var name_box: Label = Theme2.boxed_label("NAME", Theme2.FONT_SMALL, Vector2(90, 36))
	name_box.position = Vector2(120, 120)
	creation.add_child(name_box)
	name_edit = LineEdit.new()
	name_edit.position = Vector2(226, 120)
	name_edit.size = Vector2(280, 36)
	name_edit.text = "Giyoung"
	name_edit.max_length = 20
	name_edit.add_theme_font_size_override("font_size", Theme2.FONT_MED)
	creation.add_child(name_edit)
	var age_box: Label = Theme2.boxed_label("AGE", Theme2.FONT_SMALL, Vector2(90, 36))
	age_box.position = Vector2(540, 120)
	creation.add_child(age_box)
	age_spin = SpinBox.new()
	age_spin.position = Vector2(646, 120)
	age_spin.size = Vector2(120, 36)
	age_spin.min_value = Data.AGE_MIN
	age_spin.max_value = Data.AGE_MAX
	age_spin.value = Data.AGE_DEFAULT
	creation.add_child(age_spin)
	# class cards 3x2 grid
	var i: int = 0
	for class_id in Data.CLASS_IDS:
		var cls: Dictionary = Data.CLASSES[class_id]
		var card: Button = Button.new()
		card.toggle_mode = true
		var col: int = i % 3
		@warning_ignore("integer_division")
		var row: int = i / 3
		card.position = Vector2(120 + float(col) * 240.0, 190 + float(row) * 150.0)
		card.size = Vector2(224, 136)
		card.text = "%s  %s\n%s\n%s" % [cls["glyph"], cls["name"], cls["role"], cls["style"]]
		card.add_theme_font_size_override("font_size", Theme2.FONT_TINY)
		card.add_theme_color_override("font_color", Theme2.TEXT)
		card.add_theme_color_override("font_hover_color", Theme2.GOLD_BRIGHT)
		card.add_theme_color_override("font_pressed_color", Theme2.GOLD_BRIGHT)
		card.add_theme_stylebox_override("normal", Theme2.panel_box(1, Color(0.09, 0.08, 0.12, 1.0), Theme2.GOLD_DIM))
		card.add_theme_stylebox_override("hover", Theme2.panel_box(1, Color(0.13, 0.11, 0.16, 1.0), Theme2.GOLD))
		card.add_theme_stylebox_override("pressed", Theme2.panel_box(2, Color(0.16, 0.13, 0.1, 1.0), Theme2.GOLD_BRIGHT))
		card.pressed.connect(func() -> void:
			_select_class(class_id))
		creation.add_child(card)
		class_buttons[class_id] = card
		i += 1
	# detail panel
	class_detail = Control.new()
	class_detail.position = Vector2(860, 190)
	class_detail.size = Vector2(310, 300)
	creation.add_child(class_detail)
	# buttons
	var start_b: Button = Theme2.button("Begin the Voyage", Theme2.FONT_LARGE, Vector2(280, 52))
	start_b.position = Vector2(820, 560)
	start_b.pressed.connect(_start_pressed)
	creation.add_child(start_b)
	var back_b: Button = Theme2.button("Back", Theme2.FONT_MED, Vector2(140, 44))
	back_b.position = Vector2(120, 566)
	back_b.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_close")
		show_main_menu())
	creation.add_child(back_b)
	var hint: Label = Theme2.label("Five free attribute points await you in the Status window (C) after you begin.", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(120, 640)
	creation.add_child(hint)

func show_creation() -> void:
	hide_all()
	creation.visible = true
	_select_class("swordsman")

func _select_class(class_id: String) -> void:
	selected_class = class_id
	AudioSys.play_sfx("ui_click")
	for cid in class_buttons:
		class_buttons[cid].button_pressed = (cid == class_id)
	_refresh_class_detail()

func _refresh_class_detail() -> void:
	for child in class_detail.get_children():
		child.queue_free()
	var cls: Dictionary = Data.CLASSES.get(selected_class, {})
	var y: float = 0.0
	var name_l: Label = Theme2.label("%s %s" % [cls.get("glyph", ""), cls.get("name", "")], Theme2.FONT_LARGE, cls.get("color", Theme2.TEXT))
	name_l.position = Vector2(0, y)
	class_detail.add_child(name_l)
	y += 36.0
	var desc: Label = Theme2.label(str(cls.get("desc", "")), Theme2.FONT_SMALL, Theme2.TEXT)
	desc.position = Vector2(0, y)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(300, 0)
	class_detail.add_child(desc)
	y += 92.0
	var attrs_header: Label = Theme2.label("Starting attributes", Theme2.FONT_SMALL, Theme2.GOLD)
	attrs_header.position = Vector2(0, y)
	class_detail.add_child(attrs_header)
	y += 24.0
	var rpg = load("res://scripts/game/rpg.gd")
	var base: Dictionary = rpg.base_attrs_for_class(selected_class)
	var col_i: int = 0
	for attr_id in Data.ATTRS:
		var l: Label = Theme2.label("%s %d" % [Data.attr_name(attr_id).substr(0, 3), int(base[attr_id])], Theme2.FONT_TINY, Theme2.TEXT_DIM)
		l.position = Vector2(float(col_i % 4) * 76.0, y + float(floori(float(col_i) / 4.0)) * 20.0)
		class_detail.add_child(l)
		col_i += 1
	y += 52.0
	var ab_header: Label = Theme2.label("Abilities", Theme2.FONT_SMALL, Theme2.GOLD)
	ab_header.position = Vector2(0, y)
	class_detail.add_child(ab_header)
	y += 24.0
	for ab_id in cls.get("abilities", []):
		var ab: Dictionary = Data.ABILITIES.get(ab_id, {})
		var l2: Label = Theme2.label("• %s" % ab.get("name", ab_id), Theme2.FONT_TINY, Theme2.TEXT)
		l2.position = Vector2(0, y)
		class_detail.add_child(l2)
		y += 20.0

func _start_pressed() -> void:
	var player_name: String = name_edit.text.strip_edges()
	if player_name == "":
		player_name = "Giyoung"
	var profile: Dictionary = {"name": player_name, "age": int(age_spin.value), "class_id": selected_class}
	AudioSys.play_sfx("quest")
	start_new_game.emit(profile)

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
var _settings_return_to: String = "menu"

func _build_settings() -> void:
	settings_panel = Control.new()
	settings_panel.size = Vector2(1280, 720)
	settings_panel.visible = false
	add_child(settings_panel)
	settings_panel.add_child(Theme2.dimmer(Color(0.03, 0.02, 0.05, 0.9)))
	var frame: Panel = Panel.new()
	frame.position = Vector2(340, 120)
	frame.size = Vector2(600, 480)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	settings_panel.add_child(frame)
	var title: Label = Theme2.label("Settings", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(370, 136)
	settings_panel.add_child(title)
	var y: float = 210.0
	# render scale
	y = _add_slider("Render scale", "render_scale", 0.5, 1.0, 0.05, y)
	# view distance
	var vd_label: Label = Theme2.label("View distance", Theme2.FONT_MED, Theme2.TEXT)
	vd_label.position = Vector2(380, y)
	settings_panel.add_child(vd_label)
	var vd_option: OptionButton = OptionButton.new()
	vd_option.position = Vector2(660, y - 4.0)
	vd_option.size = Vector2(240, 32)
	vd_option.add_item("Low (fastest)")
	vd_option.add_item("Medium")
	vd_option.add_item("High")
	settings_panel.add_child(vd_option)
	settings_controls["view_distance"] = vd_option
	y += 52.0
	# shadows toggle
	var sh_label: Label = Theme2.label("Sun shadows (costly on old PCs)", Theme2.FONT_MED, Theme2.TEXT)
	sh_label.position = Vector2(380, y)
	settings_panel.add_child(sh_label)
	var sh_check: CheckBox = CheckBox.new()
	sh_check.position = Vector2(660, y - 4.0)
	settings_panel.add_child(sh_check)
	settings_controls["shadows"] = sh_check
	y += 52.0
	# fps cap
	var fps_label: Label = Theme2.label("Frame cap", Theme2.FONT_MED, Theme2.TEXT)
	fps_label.position = Vector2(380, y)
	settings_panel.add_child(fps_label)
	var fps_option: OptionButton = OptionButton.new()
	fps_option.position = Vector2(660, y - 4.0)
	fps_option.size = Vector2(240, 32)
	fps_option.add_item("30 fps (floor spec)")
	fps_option.add_item("60 fps")
	fps_option.add_item("Uncapped")
	settings_panel.add_child(fps_option)
	settings_controls["fps_cap"] = fps_option
	y += 52.0
	y = _add_slider("Music volume", "music_volume", 0.0, 1.0, 0.05, y)
	y = _add_slider("SFX volume", "sfx_volume", 0.0, 1.0, 0.05, y)
	y = _add_slider("Mouse sensitivity", "mouse_sens", 0.1, 1.0, 0.05, y)
	var apply_b: Button = Theme2.button("Apply & Back", Theme2.FONT_MED, Vector2(200, 44))
	apply_b.position = Vector2(540, 540)
	apply_b.pressed.connect(_apply_settings)
	settings_panel.add_child(apply_b)

func _add_slider(label_text: String, key: String, min_v: float, max_v: float, step: float, y: float) -> float:
	var l: Label = Theme2.label(label_text, Theme2.FONT_MED, Theme2.TEXT)
	l.position = Vector2(380, y)
	settings_panel.add_child(l)
	var slider: HSlider = HSlider.new()
	slider.position = Vector2(660, y + 2.0)
	slider.size = Vector2(240, 24)
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	settings_panel.add_child(slider)
	settings_controls[key] = slider
	return y + 48.0

func show_settings(from: String = "menu") -> void:
	_settings_return_to = from
	hide_all()
	settings_panel.visible = true
	_load_settings_into_controls()

func _load_settings_into_controls() -> void:
	var s: Dictionary = Game.settings
	settings_controls["render_scale"].value = float(s.get("render_scale", 0.75))
	settings_controls["view_distance"].selected = clampi(int(s.get("view_distance", 0)), 0, 2)
	settings_controls["shadows"].button_pressed = bool(s.get("shadows", false))
	var fps: int = int(s.get("fps_cap", 30))
	settings_controls["fps_cap"].selected = 0 if fps == 30 else (1 if fps == 60 else 2)
	settings_controls["music_volume"].value = float(s.get("music_volume", 0.6))
	settings_controls["sfx_volume"].value = float(s.get("sfx_volume", 0.8))
	settings_controls["mouse_sens"].value = float(s.get("mouse_sens", 0.5))

func _apply_settings() -> void:
	var s: Dictionary = Game.settings
	s["render_scale"] = float(settings_controls["render_scale"].value)
	s["view_distance"] = int(settings_controls["view_distance"].selected)
	s["shadows"] = bool(settings_controls["shadows"].button_pressed)
	var fps_sel: int = int(settings_controls["fps_cap"].selected)
	s["fps_cap"] = 30 if fps_sel == 0 else (60 if fps_sel == 1 else 0)
	s["music_volume"] = float(settings_controls["music_volume"].value)
	s["sfx_volume"] = float(settings_controls["sfx_volume"].value)
	s["mouse_sens"] = float(settings_controls["mouse_sens"].value)
	Game.save_settings()
	AudioSys.play_sfx("ui_click")
	if _settings_return_to == "pause":
		show_pause()
	else:
		show_main_menu()

# ---------------------------------------------------------------------------
# Pause / death / victory
# ---------------------------------------------------------------------------
func _build_pause() -> void:
	pause_menu = Control.new()
	pause_menu.size = Vector2(1280, 720)
	pause_menu.visible = false
	add_child(pause_menu)
	pause_menu.add_child(Theme2.dimmer())
	var title: Label = Theme2.label("Paused", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(560, 180)
	title.size = Vector2(160, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_menu.add_child(title)
	var resume_b: Button = Theme2.button("Resume", Theme2.FONT_LARGE, Vector2(260, 50))
	resume_b.position = Vector2(510, 260)
	resume_b.pressed.connect(func() -> void:
		resume_game.emit())
	pause_menu.add_child(resume_b)
	var save_b: Button = Theme2.button("Save Game", Theme2.FONT_LARGE, Vector2(260, 50))
	save_b.position = Vector2(510, 322)
	save_b.pressed.connect(func() -> void:
		save_requested.emit())
	pause_menu.add_child(save_b)
	var settings_b: Button = Theme2.button("Settings", Theme2.FONT_LARGE, Vector2(260, 50))
	settings_b.position = Vector2(510, 384)
	settings_b.pressed.connect(func() -> void:
		show_settings("pause"))
	pause_menu.add_child(settings_b)
	var quit_b: Button = Theme2.button("Save & Quit to Menu", Theme2.FONT_LARGE, Vector2(260, 50))
	quit_b.position = Vector2(510, 446)
	quit_b.pressed.connect(func() -> void:
		quit_to_menu_requested.emit())
	pause_menu.add_child(quit_b)

func show_pause() -> void:
	hide_all()
	pause_menu.visible = true

func _build_death() -> void:
	death_screen = Control.new()
	death_screen.size = Vector2(1280, 720)
	death_screen.visible = false
	add_child(death_screen)
	death_screen.add_child(Theme2.dimmer(Color(0.1, 0.01, 0.01, 0.88)))
	var title: Label = Theme2.label("You Have Fallen", 56, Color(0.9, 0.3, 0.3))
	title.position = Vector2(340, 220)
	title.size = Vector2(600, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_screen.add_child(title)
	var text: Label = Theme2.label("The temple light gathers you up. Oakheart awaits.\nThe temple's tithe is one tenth of your gold.", Theme2.FONT_MED, Theme2.TEXT)
	text.position = Vector2(390, 320)
	text.size = Vector2(500, 60)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_screen.add_child(text)
	var respawn_b: Button = Theme2.button("Wake at the Temple", Theme2.FONT_LARGE, Vector2(300, 52))
	respawn_b.position = Vector2(490, 420)
	respawn_b.pressed.connect(func() -> void:
		respawn_requested.emit())
	death_screen.add_child(respawn_b)

func show_death() -> void:
	hide_all()
	death_screen.visible = true

func _build_victory() -> void:
	victory_screen = Control.new()
	victory_screen.size = Vector2(1280, 720)
	victory_screen.visible = false
	add_child(victory_screen)
	victory_screen.add_child(Theme2.dimmer(Color(0.05, 0.04, 0.02, 0.9)))
	var title: Label = Theme2.label("WARDEN'S BANE", 56, Theme2.GOLD_BRIGHT)
	title.position = Vector2(240, 140)
	title.size = Vector2(800, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_screen.add_child(title)
	var text: Label = Theme2.label("The Ashen Warden is no more, and the isle exhales.\nOakheart lifts its lanterns for you, %s.\nThe tide brought you here; the songs will keep you.", Theme2.FONT_LARGE, Theme2.TEXT)
	text.position = Vector2(290, 250)
	text.size = Vector2(700, 120)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_screen.add_child(text)
	text.name = "victory_text"
	var stats_l: Label = Theme2.label("", Theme2.FONT_MED, Theme2.GOLD)
	stats_l.position = Vector2(390, 400)
	stats_l.size = Vector2(500, 80)
	stats_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_l.name = "victory_stats"
	victory_screen.add_child(stats_l)
	var cont_b: Button = Theme2.button("Continue Exploring the Isle", Theme2.FONT_LARGE, Vector2(360, 52))
	cont_b.position = Vector2(460, 520)
	cont_b.pressed.connect(func() -> void:
		continue_after_victory.emit())
	victory_screen.add_child(cont_b)

func show_victory() -> void:
	hide_all()
	victory_screen.visible = true
	var text: Label = victory_screen.get_node("victory_text")
	text.text = text.text % str(Game.profile.get("name", "traveller"))
	var stats_l: Label = victory_screen.get_node("victory_stats")
	var total: int = int(Game.playtime_seconds)
	@warning_ignore("integer_division")
	var mins: int = total / 60
	stats_l.text = "Level %d   ·   %d foes defeated   ·   %d deaths   ·   %d minutes at sea and on shore" % [
		Game.player.level if Game.player != null else 1, Game.kills_total, Game.deaths, mins]
