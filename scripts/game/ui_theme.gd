extends RefCounted
## Shared UI look for Aether Isle: dark starless panels with double gold
## borders, styled after the player's reference status-window image.
## All screens use absolute positioning on the fixed 1280x720 canvas
## (project stretch mode keeps that canvas size at any window size).

# Palette
const GOLD: Color = Color(0.847, 0.71, 0.42)
const GOLD_BRIGHT: Color = Color(1.0, 0.87, 0.55)
const GOLD_DIM: Color = Color(0.62, 0.52, 0.33)
const PANEL_BG: Color = Color(0.075, 0.062, 0.1, 0.96)
const PANEL_BG_SOLID: Color = Color(0.075, 0.062, 0.1, 1.0)
const ROW_BG: Color = Color(0.12, 0.1, 0.16, 0.9)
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
# v2: VR "System" palette — the login flow is a manhwa full-dive interface
const CYAN: Color = Color(0.45, 0.85, 1.0)
const CYAN_BRIGHT: Color = Color(0.72, 0.95, 1.0)
const CYAN_DIM: Color = Color(0.22, 0.5, 0.65)
const HOLO_BG: Color = Color(0.02, 0.05, 0.1, 0.92)

const FONT_TITLE: int = 34
const FONT_LARGE: int = 24
const FONT_MED: int = 18
const FONT_SMALL: int = 14
const FONT_TINY: int = 12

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
	sb.shadow_color = Color(0.3, 0.8, 1.0, 0.25)
	sb.shadow_size = 6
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
	return sb

static func label(text: String, size: int = FONT_MED, color: Color = TEXT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func button(text: String, size: int = FONT_MED, min_size: Vector2 = Vector2(160, 40)) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", TEXT_DIM)
	var normal: StyleBoxFlat = panel_box(1, Color(0.11, 0.09, 0.15, 0.95), GOLD_DIM)
	var hover: StyleBoxFlat = panel_box(1, Color(0.16, 0.13, 0.2, 0.95), GOLD)
	var pressed: StyleBoxFlat = panel_box(1, Color(0.2, 0.17, 0.12, 0.95), GOLD_BRIGHT)
	var disabled: StyleBoxFlat = panel_box(1, Color(0.09, 0.08, 0.11, 0.8), Color(0.3, 0.28, 0.26))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", hover)
	return b

static func boxed_label(text: String, size: int = FONT_SMALL, min_size: Vector2 = Vector2(110, 34)) -> Label:
	## Small gold-outlined tag like the NAME / AGE / STYLE boxes in the
	## reference status image.
	var l: Label = label(text, size, TEXT)
	l.custom_minimum_size = min_size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sb: StyleBoxFlat = panel_box(1, Color(0.1, 0.08, 0.13, 0.9), GOLD_DIM)
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	l.add_theme_stylebox_override("normal", sb)
	return l

static func bar(fill_color: Color, bg: Color = Color(0.05, 0.04, 0.07, 0.9)) -> Dictionary:
	## Returns {"root": Control, "fill": ColorRect, "label": Label}
	var root: Control = Control.new()
	root.custom_minimum_size = Vector2(200, 20)
	var back: ColorRect = ColorRect.new()
	back.color = bg
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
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

static func set_bar(bar_dict: Dictionary, ratio: float, text: String) -> void:
	var fill: ColorRect = bar_dict["fill"]
	var root: Control = bar_dict["root"]
	var r: float = clampf(ratio, 0.0, 1.0)
	fill.size = Vector2(maxf((root.size.x - 2.0) * r, 0.0), root.size.y - 2.0)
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
	return r

static func gold_frame(size: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = size
	var sb: StyleBoxFlat = panel_box(2, PANEL_BG, GOLD)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 8
	p.add_theme_stylebox_override("panel", sb)
	return p
