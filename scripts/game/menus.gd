extends Control
## Front-end menus. v2 opens with the VR full-dive LOGIN: a black void, cyan
## holo text typing itself in ("AETHER OS — neural capsule link"), a
## "[ SYSTEM ]" welcome that calls you Player, then the title, then avatar
## creation with a mage affinity roll. Styled after manhwa VRMMO logins:
## Satisfy's neural capsule (Overgeared) and the blue System windows
## (Solo Leveling). Then settings, pause, death and victory as before.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")
const SaveLoad = preload("res://scripts/game/save_load.gd")
const Rig = preload("res://scripts/game/rig.gd")
const Appearances = preload("res://scripts/game/appearances.gd")
const MeshKit = preload("res://scripts/game/meshkit.gd")

signal start_new_game(profile: Dictionary)
signal continue_game
signal quit_game
signal resume_game
signal save_requested
signal quit_to_menu_requested
signal respawn_requested
signal continue_after_victory

var boot_screen: Control = null
var boot_log: Label = null
var boot_cursor: Label = null
var boot_progress: ProgressBar = null
var boot_system_box: Panel = null
var boot_hint: Label = null
var _boot_lines: Array = []
var _boot_line_i: int = 0
var _boot_char_i: int = 0
var _boot_timer: float = 0.0
var _boot_phase: String = ""     # typing / progress / welcome / done
var _boot_progress: float = 0.0
var _boot_progress_lines: Array = []
var _boot_progress_i: int = 0

var affinity_panel: Control = null
var affinity_label: Label = null
var _affinity_roll_t: float = -1.0
var _affinity_target: String = ""
var _affinity_pending_profile: Dictionary = {}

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
# v3 character creation: body choice + live 3D preview
var selected_gender: String = "male"
var selected_skin: int = 1
var selected_hair_color: int = 0
var selected_hair_style: String = "short"
var gender_buttons: Dictionary = {}
var skin_buttons: Array = []
var hair_color_buttons: Array = []
var hair_style_buttons: Dictionary = {}
var preview_container: SubViewportContainer = null
var preview_viewport: SubViewport = null
var preview_world: Node3D = null
var preview_model: Node3D = null
var preview_rotate: float = 0.0

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_boot()
	_build_main_menu()
	_build_creation()
	_build_settings()
	_build_pause()
	_build_death()
	_build_victory()
	hide_all()

func hide_all() -> void:
	for screen in [boot_screen, main_menu, creation, settings_panel, pause_menu, death_screen, victory_screen, affinity_panel]:
		if screen != null:
			screen.visible = false

# ---------------------------------------------------------------------------
# VR boot / login sequence (manhwa full-dive: neural capsule -> System)
# ---------------------------------------------------------------------------
func _build_boot() -> void:
	boot_screen = Control.new()
	boot_screen.size = Vector2(1280, 720)
	boot_screen.mouse_filter = Control.MOUSE_FILTER_STOP  # receives the skip-click
	add_child(boot_screen)
	var void_bg: ColorRect = ColorRect.new()
	void_bg.color = Color(0.0, 0.0, 0.0, 1.0)
	void_bg.size = Vector2(1280, 720)
	void_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE  # clicks reach boot_screen
	boot_screen.add_child(void_bg)
	boot_log = Theme2.label("", Theme2.FONT_MED, Theme2.CYAN)
	boot_log.position = Vector2(120, 96)
	boot_log.size = Vector2(1040, 420)
	boot_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boot_screen.add_child(boot_log)
	boot_cursor = Theme2.label("_", Theme2.FONT_MED, Theme2.CYAN_BRIGHT)
	boot_cursor.position = Vector2(120, 96)
	boot_screen.add_child(boot_cursor)
	boot_progress = ProgressBar.new()
	boot_progress.position = Vector2(120, 470)
	boot_progress.size = Vector2(560, 22)
	boot_progress.min_value = 0.0
	boot_progress.max_value = 100.0
	boot_progress.show_percentage = false
	boot_progress.add_theme_stylebox_override("background", Theme2.panel_box(1, Color(0.02, 0.04, 0.07, 1.0), Theme2.CYAN_DIM))
	boot_progress.add_theme_stylebox_override("fill", Theme2.panel_box(0, Color(0.2, 0.65, 0.85, 1.0), Theme2.CYAN_BRIGHT))
	boot_screen.add_child(boot_progress)
	# the [ SYSTEM ] welcome window — appears after the dive link is stable
	boot_system_box = Panel.new()
	boot_system_box.position = Vector2(340, 176)
	boot_system_box.size = Vector2(600, 300)
	boot_system_box.add_theme_stylebox_override("panel", Theme2.holo_box(2))
	boot_screen.add_child(boot_system_box)
	var sys_tag: Label = Theme2.label("[  SYSTEM  ]", Theme2.FONT_LARGE, Theme2.CYAN_BRIGHT)
	sys_tag.position = Vector2(540, 204)
	sys_tag.size = Vector2(200, 32)
	sys_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sys_tag.name = "sys_tag"
	boot_screen.add_child(sys_tag)
	var sys_text: Label = Theme2.label("A full-dive connection has been established.\nThis world is AETHER ISLE.\n\nYou have been granted the right to become a Player.\nWelcome, Player.", Theme2.FONT_MED, Theme2.CYAN)
	sys_text.position = Vector2(380, 252)
	sys_text.size = Vector2(520, 140)
	sys_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sys_text.name = "sys_text"
	boot_screen.add_child(sys_text)
	var enter_b: Button = Theme2.button("Enter", Theme2.FONT_LARGE, Vector2(200, 48))
	enter_b.position = Vector2(540, 414)
	enter_b.name = "enter_button"
	enter_b.add_theme_color_override("font_color", Theme2.CYAN_BRIGHT)
	enter_b.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_open")
		show_main_menu())
	boot_screen.add_child(enter_b)
	boot_hint = Theme2.label("click or press any key to skip", Theme2.FONT_TINY, Color(0.3, 0.45, 0.55))
	boot_hint.position = Vector2(120, 640)
	boot_screen.add_child(boot_hint)
	boot_screen.gui_input.connect(_boot_click)
	boot_system_box.visible = false
	sys_tag.visible = false
	sys_text.visible = false
	enter_b.visible = false
	boot_progress.visible = false

func show_boot() -> void:
	hide_all()
	boot_screen.visible = true
	boot_log.text = ""
	boot_progress.value = 0.0
	boot_progress.visible = false
	boot_system_box.visible = false
	boot_screen.get_node("sys_tag").visible = false
	boot_screen.get_node("sys_text").visible = false
	boot_screen.get_node("enter_button").visible = false
	boot_hint.visible = true
	_boot_lines = [
		"AETHER OS v4.7 — neural capsule link",
		"> connecting to MORPHEUS-class server ............. [ OK ]",
		"> identity confirmed ............................. [ OK ]",
		"> motor output suppressed — body is safe ......... [ OK ]",
		"> sense synchronisation: sight, sound, touch ...... [ OK ]",
		"",
		"[ NOTIFICATION ]",
		"You have acquired the qualifications to be a Player.",
		"Shall we begin the dive?",
	]
	_boot_progress_lines = ["Calibrating senses…", "Rendering the isle…", "Weaving the forest…", "Full dive in 3… 2… 1…"]
	_boot_line_i = 0
	_boot_char_i = 0
	_boot_timer = 0.0
	_boot_progress = 0.0
	_boot_progress_i = 0
	_boot_phase = "typing"

func _boot_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		boot_skip()

func boot_skip() -> void:
	## Any key/click: jump to the end of the sequence.
	if _boot_phase == "welcome" or _boot_phase == "done" or _boot_phase == "":
		return
	_boot_phase = "welcome"
	_show_system_welcome()

func _unhandled_key_input(event: InputEvent) -> void:
	if boot_screen != null and boot_screen.visible and _boot_phase != "done" and _boot_phase != "":
		if event is InputEventKey and event.pressed and not event.echo:
			boot_skip()

func _show_system_welcome() -> void:
	boot_log.text = _boot_all_typed() + "\n> dive link stable."
	boot_progress.visible = false
	boot_system_box.visible = true
	boot_screen.get_node("sys_tag").visible = true
	boot_screen.get_node("sys_text").visible = true
	boot_screen.get_node("enter_button").visible = true
	boot_hint.visible = false
	AudioSys.play_sfx("discover")

func _process_boot(delta: float) -> void:
	if boot_screen == null or not boot_screen.visible:
		return
	match _boot_phase:
		"typing":
			_boot_timer -= delta
			if _boot_timer <= 0.0:
				_boot_timer = 0.016
				if _boot_line_i < _boot_lines.size():
					var line: String = _boot_lines[_boot_line_i]
					if _boot_char_i < line.length():
						_boot_char_i += 2
						boot_log.text = _boot_typed_text() + line.substr(0, _boot_char_i)
					else:
						boot_log.text = _boot_typed_text() + line + "\n"
						_boot_line_i += 1
						_boot_char_i = 0
				else:
					_boot_phase = "progress"
					boot_progress.visible = true
					AudioSys.play_sfx("ui_click", 0.5, 1.5)
		"progress":
			_boot_progress = minf(_boot_progress + delta * 26.0, 100.0)
			boot_progress.value = _boot_progress
			var pi: int = mini(int(_boot_progress / 26.0), _boot_progress_lines.size() - 1)
			if pi != _boot_progress_i:
				_boot_progress_i = pi
			boot_log.text = _boot_all_typed() + "\n" + str(_boot_progress_lines[_boot_progress_i])
			if _boot_progress >= 100.0:
				_boot_phase = "welcome"
				_show_system_welcome()
	boot_cursor.visible = _boot_phase == "typing"
	boot_cursor.position = Vector2(120 + float(_boot_char_i) * 11.0, 96 + float(_boot_line_i) * 26.0)

func _boot_typed_text() -> String:
	var out: String = ""
	var i: int = 0
	while i < _boot_line_i and i < _boot_lines.size():
		out += str(_boot_lines[i]) + "\n"
		i += 1
	return out

func _boot_all_typed() -> String:
	var out: String = ""
	for line in _boot_lines:
		out += str(line) + "\n"
	return out

func _process(delta: float) -> void:
	_process_boot(delta)
	_process_affinity_roll(delta)
	# v3: the creation mannequin turns slowly while you build your hero
	if creation != null and creation.visible and preview_model != null and is_instance_valid(preview_model):
		preview_rotate += delta * 0.6
		preview_model.rotation.y = preview_rotate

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
	var system_line: Label = Theme2.label("[ SYSTEM ]  link stable — welcome back, Player.", Theme2.FONT_SMALL, Theme2.CYAN)
	system_line.position = Vector2(390, 96)
	system_line.size = Vector2(500, 24)
	system_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_menu.add_child(system_line)
	var subtitle: Label = Theme2.label("Full dive: a beginner village, a monster forest, and your own two fists", Theme2.FONT_MED, Color(0.9, 0.88, 0.8))
	subtitle.position = Vector2(240, 216)
	subtitle.size = Vector2(800, 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	subtitle.add_theme_constant_override("outline_size", 6)
	main_menu.add_child(subtitle)
	# elevated glass panel behind the button column — gives the menu depth
	var menu_frame: Panel = Panel.new()
	menu_frame.position = Vector2(380, 300)
	menu_frame.size = Vector2(520, 290)
	menu_frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD_DIM))
	main_menu.add_child(menu_frame)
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
	var footer: Label = Theme2.label("Capsule online · motor output suppressed · this is a dream you can die in", Theme2.FONT_TINY, Theme2.CYAN_DIM)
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
	frame.position = Vector2(50, 30)
	frame.size = Vector2(1230, 656)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD))
	creation.add_child(frame)
	var title: Label = Theme2.label("Create Your Character", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(80, 46)
	creation.add_child(title)
	var sys_frame: Label = Theme2.label("[ SYSTEM ]  Player registration — shape your avatar, choose your class.", Theme2.FONT_SMALL, Theme2.CYAN)
	sys_frame.position = Vector2(80, 86)
	creation.add_child(sys_frame)
	# ---- identity row
	var name_box: Label = Theme2.boxed_label("NAME", Theme2.FONT_SMALL, Vector2(80, 34))
	name_box.position = Vector2(80, 118)
	creation.add_child(name_box)
	name_edit = LineEdit.new()
	name_edit.position = Vector2(176, 118)
	name_edit.size = Vector2(220, 34)
	name_edit.text = "Giyoung"
	name_edit.max_length = 20
	name_edit.add_theme_font_size_override("font_size", Theme2.FONT_MED)
	creation.add_child(name_edit)
	var age_box: Label = Theme2.boxed_label("AGE", Theme2.FONT_SMALL, Vector2(80, 34))
	age_box.position = Vector2(414, 118)
	creation.add_child(age_box)
	age_spin = SpinBox.new()
	age_spin.position = Vector2(510, 118)
	age_spin.size = Vector2(100, 34)
	age_spin.min_value = Data.AGE_MIN
	age_spin.max_value = Data.AGE_MAX
	age_spin.value = Data.AGE_DEFAULT
	creation.add_child(age_spin)
	# ---- BODY TYPE: male or female (Elden Ring "Type A / Type B" idea)
	var body_box: Label = Theme2.boxed_label("BODY", Theme2.FONT_SMALL, Vector2(80, 34))
	body_box.position = Vector2(80, 166)
	creation.add_child(body_box)
	var male_b: Button = Theme2.button("Male", Theme2.FONT_MED, Vector2(150, 34))
	male_b.toggle_mode = true
	male_b.position = Vector2(176, 166)
	male_b.pressed.connect(func() -> void:
		_select_gender("male"))
	creation.add_child(male_b)
	gender_buttons["male"] = male_b
	var female_b: Button = Theme2.button("Female", Theme2.FONT_MED, Vector2(150, 34))
	female_b.toggle_mode = true
	female_b.position = Vector2(334, 166)
	female_b.pressed.connect(func() -> void:
		_select_gender("female"))
	creation.add_child(female_b)
	gender_buttons["female"] = female_b
	var body_note: Label = Theme2.label("Body shape only — no bearing on\nstrength or magic.", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	body_note.position = Vector2(500, 166)
	body_note.size = Vector2(240, 36)
	body_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	creation.add_child(body_note)
	# ---- skin tone swatches
	var skin_box: Label = Theme2.boxed_label("SKIN", Theme2.FONT_SMALL, Vector2(80, 34))
	skin_box.position = Vector2(80, 214)
	creation.add_child(skin_box)
	var si: int = 0
	while si < Appearances.SKIN_TONES.size():
		var sw: Button = Button.new()
		sw.toggle_mode = true
		sw.position = Vector2(176 + float(si) * 52.0, 214)
		sw.size = Vector2(44, 34)
		var tone: Color = Appearances.SKIN_TONES[si]
		sw.add_theme_stylebox_override("normal", _swatch_style(tone, false))
		sw.add_theme_stylebox_override("hover", _swatch_style(tone.lightened(0.15), false))
		sw.add_theme_stylebox_override("pressed", _swatch_style(tone, true))
		sw.pressed.connect(func() -> void:
			_select_skin(skin_buttons.find(sw)))
		creation.add_child(sw)
		skin_buttons.append(sw)
		si += 1
	# ---- hair colour swatches
	var hair_box: Label = Theme2.boxed_label("HAIR", Theme2.FONT_SMALL, Vector2(80, 34))
	hair_box.position = Vector2(80, 262)
	creation.add_child(hair_box)
	var hi: int = 0
	while hi < Appearances.HAIR_COLORS.size():
		var hw: Button = Button.new()
		hw.toggle_mode = true
		hw.position = Vector2(176 + float(hi) * 52.0, 262)
		hw.size = Vector2(44, 34)
		var hcol: Color = Appearances.HAIR_COLORS[hi]
		hw.add_theme_stylebox_override("normal", _swatch_style(hcol, false))
		hw.add_theme_stylebox_override("hover", _swatch_style(hcol.lightened(0.15), false))
		hw.add_theme_stylebox_override("pressed", _swatch_style(hcol, true))
		hw.pressed.connect(func() -> void:
			_select_hair_color(hair_color_buttons.find(hw)))
		creation.add_child(hw)
		hair_color_buttons.append(hw)
		hi += 1
	# ---- hair style buttons (set refreshed by gender)
	var style_box: Label = Theme2.boxed_label("STYLE", Theme2.FONT_SMALL, Vector2(80, 34))
	style_box.position = Vector2(80, 310)
	creation.add_child(style_box)
	# ---- class cards 3x2 grid (compact, left column)
	var i: int = 0
	for class_id in Data.CLASS_IDS:
		var cls: Dictionary = Data.CLASSES[class_id]
		var card: Button = Button.new()
		card.toggle_mode = true
		var col: int = i % 3
		@warning_ignore("integer_division")
		var row: int = i / 3
		card.position = Vector2(80 + float(col) * 216.0, 362 + float(row) * 118.0)
		card.size = Vector2(202, 106)
		var role_line: String = str(cls["role"])
		if role_line.length() > 30:
			role_line = role_line.substr(0, 29) + "…"
		card.text = "%s  %s\n%s\n%s" % [cls["glyph"], cls["name"], role_line, str(cls["style"]).substr(0, 26)]
		card.clip_text = true
		card.add_theme_font_size_override("font_size", Theme2.FONT_TINY)
		card.add_theme_color_override("font_color", Theme2.TEXT)
		card.add_theme_color_override("font_hover_color", Theme2.GOLD_BRIGHT)
		card.add_theme_color_override("font_pressed_color", Theme2.GOLD_BRIGHT)
		card.add_theme_stylebox_override("normal", Theme2.panel_box(2, Theme2.PANEL_TIER1, Theme2.GOLD_DIM))
		card.add_theme_stylebox_override("hover", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD))
		card.add_theme_stylebox_override("pressed", Theme2.panel_box(2, Theme2.PANEL_TIER3, Theme2.GOLD_BRIGHT))
		card.pressed.connect(func() -> void:
			_select_class(class_id))
		creation.add_child(card)
		class_buttons[class_id] = card
		i += 1
	var class_hdr: Label = Theme2.label("CLASS", Theme2.FONT_SMALL, Theme2.GOLD)
	class_hdr.position = Vector2(80, 340)
	creation.add_child(class_hdr)
	# ---- live 3D preview (right side): rotating A-pose avatar on a plinth
	var preview_frame: Panel = Panel.new()
	preview_frame.position = Vector2(760, 118)
	preview_frame.size = Vector2(300, 420)
	preview_frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER1, Theme2.GOLD_DIM))
	creation.add_child(preview_frame)
	_build_creation_preview()
	var preview_tag: Label = Theme2.label("Your avatar — A-pose preview", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	preview_tag.position = Vector2(760, 544)
	preview_tag.size = Vector2(300, 18)
	preview_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creation.add_child(preview_tag)
	# ---- detail panel (far right)
	class_detail = Control.new()
	class_detail.position = Vector2(1076, 118)
	class_detail.size = Vector2(196, 460)
	creation.add_child(class_detail)
	# ---- buttons
	var start_b: Button = Theme2.button("Begin the Voyage", Theme2.FONT_LARGE, Vector2(280, 52))
	start_b.position = Vector2(966, 596)
	start_b.pressed.connect(_start_pressed)
	creation.add_child(start_b)
	var back_b: Button = Theme2.button("Back", Theme2.FONT_MED, Vector2(140, 44))
	back_b.position = Vector2(80, 618)
	back_b.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_close")
		show_main_menu())
	creation.add_child(back_b)
	var hint: Label = Theme2.label("Five free attribute points await you in the Status window (C) after you begin.", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(240, 628)
	creation.add_child(hint)
	# affinity roll overlay (mage only): fire / water / earth / wind
	affinity_panel = Control.new()
	affinity_panel.size = Vector2(1280, 720)
	affinity_panel.visible = false
	add_child(affinity_panel)
	affinity_panel.add_child(Theme2.dimmer(Color(0.01, 0.03, 0.06, 0.94)))
	var abox: Panel = Panel.new()
	abox.position = Vector2(390, 250)
	abox.size = Vector2(500, 200)
	abox.add_theme_stylebox_override("panel", Theme2.holo_box(2))
	affinity_panel.add_child(abox)
	var atag: Label = Theme2.label("[  SYSTEM  ]  Affinity resonance…", Theme2.FONT_MED, Theme2.CYAN)
	atag.position = Vector2(420, 280)
	atag.size = Vector2(440, 26)
	atag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	affinity_panel.add_child(atag)
	affinity_label = Theme2.label("FIRE", 44, Color(1.0, 0.5, 0.25))
	affinity_label.position = Vector2(420, 330)
	affinity_label.size = Vector2(440, 60)
	affinity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	affinity_panel.add_child(affinity_label)
	var ahint: Label = Theme2.label("The resonance chooses. Your third spell follows it.", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	ahint.position = Vector2(420, 412)
	ahint.size = Vector2(440, 22)
	ahint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	affinity_panel.add_child(ahint)

func _swatch_style(color: Color, selected: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = Theme2.GOLD_BRIGHT if selected else Color(0.2, 0.17, 0.24)
	sb.set_border_width_all(3 if selected else 1)
	sb.set_corner_radius_all(4)
	return sb

func _build_creation_preview() -> void:
	## SubViewport with a lit plinth; the avatar rebuilds on every choice.
	preview_container = SubViewportContainer.new()
	preview_container.position = Vector2(762, 120)
	preview_container.size = Vector2(296, 416)
	preview_container.stretch = true
	creation.add_child(preview_container)
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(296, 416)
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = false
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	preview_container.add_child(preview_viewport)
	preview_world = Node3D.new()
	preview_viewport.add_child(preview_world)
	if MeshKit.headless():
		return
	# studio lighting: dark backdrop, warm key, cool rim
	var env: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.07, 0.06, 0.1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.55, 0.7)
	environment.ambient_light_energy = 1.1
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = environment
	preview_world.add_child(env)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.95, 0.88)
	key.light_energy = 2.2
	key.rotation_degrees = Vector3(-32, 32, 0)
	preview_world.add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color(0.45, 0.7, 1.0)
	rim.light_energy = 1.2
	rim.rotation_degrees = Vector3(-10, 150, 0)
	preview_world.add_child(rim)
	# plinth + holo ring
	var plinth: MeshInstance3D = MeshKit.textured_cyl(0.72, 0.85, 0.16, "stone_block", Color(0.5, 0.48, 0.55), Vector3(0, 0.08, 0), 16)
	preview_world.add_child(plinth)
	var ring: MeshInstance3D = MeshKit.cyl_inst(0.92, 0.03, Color(0.4, 0.8, 1.0), Vector3(0, 0.03, 0), 24)
	ring.material_override = preload("res://scripts/game/materials.gd").portal(Color(0.4, 0.8, 1.0), 0.7)
	preview_world.add_child(ring)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0, 1.12, 3.6)
	cam.rotation = Vector3(deg_to_rad(-3.0), 0, 0)
	preview_world.add_child(cam)
	cam.current = true

func _refresh_creation_preview() -> void:
	## Rebuild the avatar model from every current choice, in an A-pose.
	if preview_viewport == null:
		return
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if MeshKit.headless():
		return
	if preview_model != null and is_instance_valid(preview_model):
		preview_model.queue_free()
	var cfg: Dictionary = Appearances.player_cfg(selected_gender, selected_skin, selected_hair_color, selected_hair_style, selected_class)
	preview_model = Rig.humanoid(cfg)
	preview_model.position = Vector3(0, 0.16, 0)
	preview_world.add_child(preview_model)
	Rig.pose_apose(preview_model)
	preview_rotate = -0.35

func _select_gender(gender: String) -> void:
	selected_gender = gender
	AudioSys.play_sfx("ui_click")
	for g in gender_buttons:
		gender_buttons[g].button_pressed = (g == gender)
	# hair style options depend on the body choice
	var styles: Array = Appearances.HAIR_STYLES_MALE if gender == "male" else Appearances.HAIR_STYLES_FEMALE
	if not styles.has(selected_hair_style):
		selected_hair_style = str(styles[0])
	_rebuild_hair_style_buttons(styles)
	_refresh_creation_preview()

func _rebuild_hair_style_buttons(styles: Array) -> void:
	for key in hair_style_buttons:
		var b: Button = hair_style_buttons[key]
		if is_instance_valid(b):
			b.queue_free()
	hair_style_buttons.clear()
	var i: int = 0
	for style_id in styles:
		var sb: Button = Theme2.button(str(style_id).capitalize(), Theme2.FONT_SMALL, Vector2(108, 34))
		sb.toggle_mode = true
		sb.position = Vector2(176 + float(i) * 116.0, 310)
		sb.button_pressed = (str(style_id) == selected_hair_style)
		sb.pressed.connect(func() -> void:
			_select_hair_style(str(style_id)))
		creation.add_child(sb)
		hair_style_buttons[str(style_id)] = sb
		i += 1

func _select_hair_style(style_id: String) -> void:
	selected_hair_style = style_id
	AudioSys.play_sfx("ui_click")
	for key in hair_style_buttons:
		hair_style_buttons[key].button_pressed = (key == style_id)
	_refresh_creation_preview()

func _select_skin(idx: int) -> void:
	if idx < 0:
		return
	selected_skin = idx
	AudioSys.play_sfx("ui_click")
	var i: int = 0
	for sw in skin_buttons:
		var tone: Color = Appearances.SKIN_TONES[i]
		sw.button_pressed = (i == idx)
		sw.add_theme_stylebox_override("normal", _swatch_style(tone, i == idx))
		i += 1
	_refresh_creation_preview()

func _select_hair_color(idx: int) -> void:
	if idx < 0:
		return
	selected_hair_color = idx
	AudioSys.play_sfx("ui_click")
	var i: int = 0
	for hw in hair_color_buttons:
		var hcol: Color = Appearances.HAIR_COLORS[i]
		hw.button_pressed = (i == idx)
		hw.add_theme_stylebox_override("normal", _swatch_style(hcol, i == idx))
		i += 1
	_refresh_creation_preview()

func show_creation() -> void:
	hide_all()
	creation.visible = true
	_select_gender(selected_gender)
	_select_skin(selected_skin)
	_select_hair_color(selected_hair_color)
	_select_class("swordsman")

func _select_class(class_id: String) -> void:
	selected_class = class_id
	AudioSys.play_sfx("ui_click")
	for cid in class_buttons:
		class_buttons[cid].button_pressed = (cid == class_id)
	_refresh_class_detail()
	_refresh_creation_preview()

func _refresh_class_detail() -> void:
	for child in class_detail.get_children():
		child.queue_free()
	var cls: Dictionary = Data.CLASSES.get(selected_class, {})
	var y: float = 0.0
	var name_l: Label = Theme2.label("%s %s" % [cls.get("glyph", ""), cls.get("name", "")], Theme2.FONT_MED, cls.get("color", Theme2.TEXT))
	name_l.position = Vector2(0, y)
	name_l.clip_text = true
	name_l.size = Vector2(190, 24)
	class_detail.add_child(name_l)
	y += 28.0
	var desc: Label = Theme2.label(str(cls.get("desc", "")), Theme2.FONT_TINY, Theme2.TEXT)
	desc.position = Vector2(0, y)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(190, 0)
	desc.size = Vector2(190, 0)
	class_detail.add_child(desc)
	y += 118.0
	var attrs_header: Label = Theme2.label("Starting attributes", Theme2.FONT_TINY, Theme2.GOLD)
	attrs_header.position = Vector2(0, y)
	class_detail.add_child(attrs_header)
	y += 20.0
	var rpg = load("res://scripts/game/rpg.gd")
	var base: Dictionary = rpg.base_attrs_for_class(selected_class)
	var col_i: int = 0
	for attr_id in Data.ATTRS:
		var l: Label = Theme2.label("%s %d" % [Data.attr_name(attr_id).substr(0, 3), int(base[attr_id])], Theme2.FONT_TINY, Theme2.TEXT_DIM)
		l.position = Vector2(float(col_i % 4) * 48.0, y + float(floori(float(col_i) / 4.0)) * 18.0)
		class_detail.add_child(l)
		col_i += 1
	y += 44.0
	var ab_header: Label = Theme2.label("3 Skills + 1 Passive", Theme2.FONT_TINY, Theme2.GOLD)
	ab_header.position = Vector2(0, y)
	class_detail.add_child(ab_header)
	y += 20.0
	for ab_id in cls.get("abilities", []):
		var aid: String = str(ab_id)
		var l2: Label
		if aid == "affinity":
			l2 = Theme2.label("• Affinity Spell (rolled)", Theme2.FONT_TINY, Theme2.CYAN)
		else:
			var ab: Dictionary = Data.ABILITIES.get(aid, {})
			l2 = Theme2.label("• %s" % ab.get("name", aid), Theme2.FONT_TINY, Theme2.TEXT)
		l2.position = Vector2(0, y)
		l2.clip_text = true
		l2.size = Vector2(190, 18)
		class_detail.add_child(l2)
		y += 18.0
	var passive: Dictionary = cls.get("passive", {})
	if not passive.is_empty():
		var lp: Label = Theme2.label("◆ %s" % passive.get("name", ""), Theme2.FONT_TINY, Theme2.ACCENT_GREEN)
		lp.position = Vector2(0, y + 2.0)
		lp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lp.custom_minimum_size = Vector2(190, 0)
		lp.size = Vector2(190, 0)
		class_detail.add_child(lp)
		y += 34.0
	var fists: Label = Theme2.label("Every class can stow their weapon and\nfight hand-to-hand (X).", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	fists.position = Vector2(0, y + 6.0)
	fists.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fists.custom_minimum_size = Vector2(190, 0)
	fists.size = Vector2(190, 40)
	class_detail.add_child(fists)

func _start_pressed() -> void:
	var player_name: String = name_edit.text.strip_edges()
	if player_name == "":
		player_name = "Giyoung"
	var profile: Dictionary = {"name": player_name, "age": int(age_spin.value), "class_id": selected_class,
		"gender": selected_gender, "skin": selected_skin,
		"hair_color": selected_hair_color, "hair_style": selected_hair_style}
	if selected_class == "mage":
		# v2: mage = a CHANCE of one of four affinities — fire, water, earth,
		# wind. Roll it with a flashy manhwa-style reveal, then dive.
		_affinity_pending_profile = profile
		_affinity_target = Game.roll_affinity()
		_affinity_roll_t = 1.6
		hide_all()
		affinity_panel.visible = true
		AudioSys.play_sfx("ui_open")
		return
	AudioSys.play_sfx("quest")
	start_new_game.emit(profile)

func _process_affinity_roll(delta: float) -> void:
	if _affinity_roll_t < 0.0 or affinity_panel == null or not affinity_panel.visible:
		return
	_affinity_roll_t -= delta
	var ids: Array = Data.AFFINITY_IDS
	if _affinity_roll_t > 0.0:
		# cycle through the four affinities while rolling
		var idx: int = int(absf(sin(_affinity_roll_t * 17.0)) * 3.99) % ids.size()
		var aid: String = str(ids[idx])
		var adef: Dictionary = Data.AFFINITIES[aid]
		affinity_label.text = str(adef.get("name", aid)).to_upper()
		affinity_label.add_theme_color_override("font_color", adef.get("color", Color.WHITE))
	else:
		var adef2: Dictionary = Data.AFFINITIES[_affinity_target]
		affinity_label.text = str(adef2.get("name", _affinity_target)).to_upper() + "  —  " + str(Data.ABILITIES.get(adef2.get("skill", ""), {}).get("name", ""))
		affinity_label.add_theme_color_override("font_color", adef2.get("color", Color.WHITE))
		_affinity_roll_t = -1.0
		AudioSys.play_sfx("quest_done")
		_affinity_pending_profile["affinity"] = _affinity_target
		var profile_out: Dictionary = _affinity_pending_profile
		_affinity_pending_profile = {}
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if is_instance_valid(self):
				start_new_game.emit(profile_out))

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
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD))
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
	var sh_label: Label = Theme2.label("Sun shadows (soft, dual-cascade)", Theme2.FONT_MED, Theme2.TEXT)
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
	Game.apply_settings()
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
	var pause_frame: Panel = Panel.new()
	pause_frame.position = Vector2(390, 220)
	pause_frame.size = Vector2(500, 320)
	pause_frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD))
	pause_menu.add_child(pause_frame)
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
	var death_frame: Panel = Panel.new()
	death_frame.position = Vector2(340, 200)
	death_frame.size = Vector2(600, 320)
	death_frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Color(0.9, 0.3, 0.3)))
	death_screen.add_child(death_frame)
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
	var vic_frame: Panel = Panel.new()
	vic_frame.position = Vector2(240, 130)
	vic_frame.size = Vector2(800, 470)
	vic_frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD))
	victory_screen.add_child(vic_frame)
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
