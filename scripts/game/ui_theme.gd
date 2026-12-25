extends RefCounted
## Shared UI look for Aether Isle v3 — UI overhaul.
##
## The v3 rework replaces the old "everything absolute, flat panels, no focus,
## no juice" approach with a proper Theme resource, elevation tiers, glow on
## key surfaces, keyboard/gamepad focus navigation and tweened button feedback.
## The manhwa VRMMO identity (gold + cyan + dark panels) is kept; only the
## presentation layer is elevated.
##
## Everything still builds Controls programmatically (no .tscn editor needed),
## but now: one Theme resource sets the project-wide look, containers do the
## layout, every interactive control is focusable, and buttons/HUD react.

# ---------------------------------------------------------------- palette
const GOLD: Color = Color(0.847, 0.71, 0.42)
const GOLD_BRIGHT: Color = Color(1.0, 0.87, 0.55)
const GOLD_DIM: Color = Color(0.62, 0.52, 0.33)
# Elevated panel tiers: the deeper the tier, the more the panel stands out.
# Tier 0 = recessed surface, Tier 1 = standard panel, Tier 2 = raised modal,
# Tier 3 = prominent overlay. Gives the UI an elevation hierarchy instead of
# one flat purple-black.
const PANEL_BG: Color = Color(0.075, 0.062, 0.1, 0.96)
const PANEL_BG_SOLID: Color = Color(0.075, 0.062, 0.1, 1.0)
const PANEL_TIER1: Color = Color(0.105, 0.088, 0.14, 0.97)
const PANEL_TIER2: Color = Color(0.14, 0.115, 0.19, 0.98)
const PANEL_TIER3: Color = Color(0.18, 0.145, 0.24, 0.99)
const ROW_BG: Color = Color(0.12, 0.1, 0.16, 0.9)
const ROW_BG_HOVER: Color = Color(0.18, 0.15, 0.24, 0.95)
const TEXT: Color = Color(0.93, 0.91, 0.86)
const TEXT_DIM: Color = Color(0.62, 0.6, 0.58)
const ACCENT_MAGENTA: Color = Color(0.82, 0.42, 1.0)
const ACCENT_GREEN: Color = Color(0.5, 0.9, 0.55)
const ACCENT_RED: Color = Color(0.95, 0.42, 0.4)
const ACCENT_BLUE: Color = Color(0.5, 0.72, 1.0)
const HP_COLOR: Color = Color(0.85, 0.25, 0.28)
const MP_COLOR: Color = Color(0.3, 0.5, 0.95)
const STAM_COLOR: Color = Color(0.4, 0.85, 0.45)
const XP_COLOR: Color = Color(0.85, 0.7, 0.35)
const OVERLAY: Color = Color(0.03, 0.02, 0.05, 0.82)
# VR "System" palette — the login flow is a manhwa full-dive interface
const CYAN: Color = Color(0.45, 0.85, 1.0)
const CYAN_BRIGHT: Color = Color(0.72, 0.95, 1.0)
const CYAN_DIM: Color = Color(0.22, 0.5, 0.65)
const HOLO_BG: Color = Color(0.02, 0.05, 0.1, 0.92)

const FONT_TITLE: int = 34
const FONT_LARGE: int = 24
const FONT_MED: int = 18
const FONT_SMALL: int = 14
const FONT_TINY: int = 12

# ---------------------------------------------------------------- Theme
## Build one Theme resource that defines the whole project-wide UI look:
## font sizes, colours for the standard controls, and StyleBoxes. Setting it
## on the root Control of each screen (or project-wide) replaces the old
## per-node add_theme_*_override pile.
static func build_theme() -> Theme:
	var theme: Theme = Theme.new()
	# ---- colour defaults for standard controls ----
	theme.set_color("Label", "font_color", TEXT)
	theme.set_color("Label", "font_shadow_color", Color(0, 0, 0, 0.6))
	theme.set_color("Button", "font_color", TEXT)
	theme.set_color("Button", "font_hover_color", GOLD_BRIGHT)
	theme.set_color("Button", "font_pressed_color", GOLD)
	theme.set_color("Button", "font_focus_color", GOLD_BRIGHT)
	theme.set_color("Button", "font_disabled_color", TEXT_DIM)
	theme.set_color("LineEdit", "font_color", TEXT)
	theme.set_color("LineEdit", "font_placeholder_color", TEXT_DIM)
	theme.set_color("SpinBox", "font_color", TEXT)
	theme.set_color("CheckBox", "font_color", TEXT)
	theme.set_color("OptionButton", "font_color", TEXT)
	theme.set_color("ItemList", "font_color", TEXT)
	theme.set_color("ProgressBar", "font_color", TEXT)
	theme.set_color("HScrollBar", "font_color", TEXT)
	theme.set_color("HSlider", "font_color", TEXT)
	# ---- font sizes ----
	theme.set_constant("Label", "font_size", FONT_MED)
	theme.set_constant("Button", "font_size", FONT_MED)
	theme.set_constant("LineEdit", "font_size", FONT_MED)
	theme.set_constant("SpinBox", "font_size", FONT_MED)
	theme.set_constant("CheckBox", "font_size", FONT_MED)
	theme.set_constant("OptionButton", "font_size", FONT_MED)
	theme.set_constant("ItemList", "font_size", FONT_SMALL)
	theme.set_constant("ProgressBar", "font_size", FONT_TINY)
	# ---- focus outline: visible so keyboard/gamepad navigation is obvious ----
	theme.set_color("Button", "font_focus_color", GOLD_BRIGHT)
	theme.set_color("LineEdit", "font_focus_color", GOLD_BRIGHT)
	theme.set_color("SpinBox", "font_focus_color", GOLD_BRIGHT)
	theme.set_color("CheckBox", "font_focus_color", GOLD_BRIGHT)
	theme.set_color("OptionButton", "font_focus_color", GOLD_BRIGHT)
	theme.set_constant("Button", "outline_size", 3)
	theme.set_constant("LineEdit", "outline_size", 3)
	theme.set_constant("SpinBox", "outline_size", 3)
	theme.set_constant("CheckBox", "outline_size", 3)
	theme.set_constant("OptionButton", "outline_size", 3)
	theme.set_color("Button", "font_outline_color", GOLD)
	theme.set_color("LineEdit", "font_outline_color", GOLD)
	# ---- StyleBoxes: standard button (raised, with glow on focus) ----
	theme.set_stylebox("Button", "normal", _button_style(false, false))
	theme.set_stylebox("Button", "hover", _button_style(false, true))
	theme.set_stylebox("Button", "pressed", _button_style(true, false))
	theme.set_stylebox("Button", "focus", _button_style(false, false, true))
	theme.set_stylebox("Button", "disabled", _button_style(true, false, false, true))
	theme.set_stylebox("LineEdit", "normal", _edit_style(false))
	theme.set_stylebox("LineEdit", "focus", _edit_style(true))
	theme.set_stylebox("SpinBox", "normal", _edit_style(false))
	theme.set_stylebox("SpinBox", "focus", _edit_style(true))
	theme.set_stylebox("CheckBox", "normal", _edit_style(false))
	theme.set_stylebox("CheckBox", "focus", _edit_style(true))
	theme.set_stylebox("OptionButton", "normal", _edit_style(false))
	theme.set_stylebox("OptionButton", "focus", _edit_style(true))
	theme.set_stylebox("Panel", "panel", _panel_style(1, PANEL_TIER1))
	theme.set_stylebox("ItemList", "panel", _panel_style(1, Color(0.06, 0.05, 0.09, 1.0)))
	theme.set_stylebox("ProgressBar", "background", _panel_style(1, Color(0.04, 0.03, 0.06, 1.0)))
	theme.set_stylebox("ProgressBar", "fill", _panel_style(0, Color(0.2, 0.65, 0.85, 1.0)))
	theme.set_stylebox("HScrollBar", "background", _panel_style(1, Color(0.04, 0.03, 0.06, 1.0)))
	theme.set_stylebox("HScrollBar", "scroll", _panel_style(1, Color(0.16, 0.13, 0.2, 1.0)))
	theme.set_stylebox("HSlider", "grabber_focus", _slider_grabber(true))
	theme.set_stylebox("HSlider", "grabber_normal", _slider_grabber(false))
	theme.set_stylebox("HSlider", "grabber_hover", _slider_grabber(true))
	return theme

static func _button_style(pressed: bool, hover: bool, focused: bool = false, disabled: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var bg: Color = Color(0.11, 0.09, 0.15, 0.95)
	if pressed:
		bg = Color(0.2, 0.17, 0.12, 0.95)
	elif hover:
		bg = Color(0.16, 0.13, 0.2, 0.97)
	elif focused:
		bg = Color(0.14, 0.11, 0.18, 0.97)
	var border: Color = GOLD_DIM
	if focused:
		border = GOLD_BRIGHT
	elif hover:
		border = GOLD
	elif pressed:
		border = GOLD_BRIGHT
	elif disabled:
		border = Color(0.3, 0.28, 0.26)
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2 if focused else 1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	if focused:
		# glow on focus — the control you're on is unmistakable
		sb.shadow_color = GOLD
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0.0, 4.0)
	else:
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(0.0, 2.0)
	return sb

static func _edit_style(focused: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.08, 0.95) if not focused else Color(0.08, 0.06, 0.12, 0.97)
	sb.border_color = GOLD_DIM if not focused else GOLD_BRIGHT
	sb.set_border_width_all(1 if not focused else 2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	if focused:
		sb.shadow_color = GOLD
		sb.shadow_size = 6
	else:
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_size = 3
	return sb

static func _panel_style(border: int, bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = GOLD_DIM
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 3.0)
	return sb

static func _slider_grabber(focused: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = GOLD if focused else GOLD_DIM
	sb.border_color = GOLD_BRIGHT if focused else GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb

# ---------------------------------------------------------------- StyleBoxes
static func holo_box(border: int = 2, bg: Color = HOLO_BG, border_color: Color = CYAN) -> StyleBoxFlat:
	## Semi-transparent blue holographic window (Solo Leveling "System").
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.shadow_color = Color(0.3, 0.8, 1.0, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0.0, 4.0)
	return sb

static func panel_box(border: int = 2, bg: Color = PANEL_BG, border_color: Color = GOLD) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0.0, 3.0)
	return sb

# ---------------------------------------------------------------- builders
## Label with outline for legibility over any background.
static func label(text: String, size: int = FONT_MED, color: Color = TEXT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 3)
	return l

## A focusable, juiced button. Press/hover feedback is tweened by callers via
## juice_button(); the stylebox already gives a raised + focused-glow look.
static func button(text: String, size: int = FONT_MED, min_size: Vector2 = Vector2(160, 40)) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", TEXT_DIM)
	var normal: StyleBoxFlat = _button_style(false, false)
	var hover: StyleBoxFlat = _button_style(false, true)
	var pressed: StyleBoxFlat = _button_style(true, false)
	var disabled: StyleBoxFlat = _button_style(true, false, false, true)
	var focused: StyleBoxFlat = _button_style(false, false, true)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", focused)
	return b

## Tweened press/hover feedback so buttons feel alive, not flat. Connect to
## pressed / mouse_entered / mouse_exited. Uses a visual-only scale on the
## button itself (safe: buttons aren't inside containers that would override).
static func juice_button(btn: Button, press_scale: float = 0.94, hover_scale: float = 1.03) -> void:
	if btn == null:
		return
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled and not btn.button_pressed:
			_tween_scale(btn, hover_scale, 0.12))
	btn.mouse_exited.connect(func() -> void:
		if not btn.button_pressed:
			_tween_scale(btn, 1.0, 0.15))
	btn.pressed.connect(func() -> void:
		_tween_scale(btn, press_scale, 0.07))
	# release back to hover/normal
	btn.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not event.pressed:
			_tween_scale(btn, hover_scale if btn.is_hovered() else 1.0, 0.12))

static func _tween_scale(node: Node, scale: float, duration: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var t: Tween = node.create_tween()
	t.tween_property(node, "scale", Vector2(scale, scale), duration)

## Small gold-outlined tag like the NAME / AGE / STYLE boxes.
static func boxed_label(text: String, size: int = FONT_SMALL, min_size: Vector2 = Vector2(110, 34)) -> Label:
	var l: Label = label(text, size, TEXT)
	l.custom_minimum_size = min_size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sb: StyleBoxFlat = panel_box(1, Color(0.1, 0.08, 0.13, 0.9), GOLD_DIM)
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	l.add_theme_stylebox_override("normal", sb)
	return l

## Returns {"root": Control, "fill": ColorRect, "label": Label}. The bar now
## has a glowing fill and a beveled back for depth.
static func bar(fill_color: Color, bg: Color = Color(0.05, 0.04, 0.07, 0.9)) -> Dictionary:
	var root: Control = Control.new()
	root.custom_minimum_size = Vector2(200, 20)
	var back: ColorRect = ColorRect.new()
	back.color = bg
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_theme_stylebox_override("normal", _panel_style(1, bg))
	root.add_child(back)
	var fill: ColorRect = ColorRect.new()
	fill.color = fill_color
	fill.position = Vector2(1, 1)
	fill.size = Vector2(10, 18)
	root.add_child(fill)
	var lab: Label = label("", FONT_TINY, Color(1, 1, 1, 0.92))
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(lab)
	return {"root": root, "fill": fill, "label": lab}

## Smooth-animated bar fill so the bars read as living, not static rectangles.
static func set_bar(bar_dict: Dictionary, ratio: float, text: String) -> void:
	var fill: ColorRect = bar_dict["fill"]
	var root: Control = bar_dict["root"]
	var r: float = clampf(ratio, 0.0, 1.0)
	var target_w: float = maxf((root.size.x - 2.0) * r, 0.0)
	if fill.size.x != target_w:
		var t: Tween = fill.create_tween()
		t.tween_property(fill, "size:x", target_w, 0.12)
	var lab: Label = bar_dict["label"]
	lab.text = text

static func divider(width: float, color: Color = GOLD_DIM) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(width, 1)
	return r

static func dimmer(color: Color = OVERLAY) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = color
	r.position = Vector2.ZERO
	r.size = Vector2(1280, 720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func gold_frame(size: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = size
	var sb: StyleBoxFlat = panel_box(2, PANEL_TIER2, GOLD)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0.0, 5.0)
	p.add_theme_stylebox_override("panel", sb)
	return p

## Add tweened press/hover feedback to every Button in a tree (recursively).
## This is what makes the UI feel alive instead of flat — every clickable thing
## now responds. Call after a screen is built.
static func juice_tree(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is Button:
		juice_button(root as Button)
	for child in root.get_children():
		juice_tree(child)

## Grab focus on the first interactive control in a tree so keyboard/gamepad
## users land somewhere sensible when a screen opens. Call from each screen's
## open_screen(). The UI skills are explicit: never leave a menu with nothing
## focused.
static func grab_first_focus(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is Control and (root as Control).focus_mode != Control.FOCUS_NONE:
		(root as Control).grab_focus()
		return
	for child in root.get_children():
		grab_first_focus(child)

## Apply the shared Theme to a Control tree root. Godot inherits `theme` down
## the tree, so setting it on the root propagates to every child that doesn't
## set its own — this is what replaces scattered per-node overrides with one
## project-wide look. Controls built by button()/label() keep their explicit
## overrides (explicit overrides win over the inherited theme).
static func apply_theme(root: Control) -> void:
	if root == null:
		return
	root.theme = build_theme()
