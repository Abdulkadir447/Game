extends Control
## The Status window, styled after the player's reference image:
## dark panel, double gold border, "Status" heading, boxed identity rows
## (NAME / AGE / STYLE / CLASS / TITLE + flavor line), a seven-axis radar
## chart (STRENGTH top, then VITALITY, ENDURANCE, MAGIC, INTELLECT, LUCK,
## AGILITY) with NORMAL/HEROIC/MYTHIC grades, and the ATTRIBUTES /
## MAX GROWTH POTENTIAL / EQUIPMENT buttons driving the right-hand pane.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")

var radar: Control = null
var right_pane: Control = null
var tab_buttons: Dictionary = {}
var active_tab: String = "attributes"
var identity_values: Dictionary = {}

class RadarChart extends Control:
	# Inner classes do not see the outer script's scope: preloads must be repeated here.
	const Data = preload("res://scripts/game/data.gd")
	const Rpg = preload("res://scripts/game/rpg.gd")
	var attrs: Dictionary = {}

	func _value_ratio(v: int) -> float:
		return clampf(float(v) / 40.0, 0.06, 1.0)

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.36
		var font: Font = ThemeDB.fallback_font
		var n: int = 7
		# concentric heptagon rings
		var ring: int = 1
		while ring <= 4:
			var r: float = radius * float(ring) / 4.0
			var points: PackedVector2Array = PackedVector2Array()
			var i: int = 0
			while i <= n:
				var ang: float = -PI / 2.0 + float(i) * TAU / float(n)
				points.append(center + Vector2(cos(ang), sin(ang)) * r)
				i += 1
			draw_polyline(points, Color(0.35, 0.32, 0.42, 0.8), 1.0)
			ring += 1
		# axes + labels
		var i2: int = 0
		while i2 < n:
			var ang: float = -PI / 2.0 + float(i2) * TAU / float(n)
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			draw_line(center + dir * 6.0, center + dir * radius, Color(0.4, 0.37, 0.48, 0.9), 1.0)
			var attr_id: String = Data.ATTRS[i2]
			var v: int = int(attrs.get(attr_id, 0))
			var band: Dictionary = Data.grade_for(v)
			var label_pos: Vector2 = center + dir * (radius + 34.0)
			var name_text: String = Data.attr_name(attr_id)
			var value_text: String = Rpg.format_attr(v)
			var grade_text: String = str(band["name"])
			var name_size: Vector2 = font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var value_size: Vector2 = font.get_string_size(value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			var grade_size: Vector2 = font.get_string_size(grade_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var right_side: bool = dir.x > 0.35
			var left_side: bool = dir.x < -0.35
			var px: float = label_pos.x - name_size.x * 0.5
			if right_side:
				px = label_pos.x - name_size.x * 0.5 + 8.0
			elif left_side:
				px = label_pos.x - name_size.x * 0.5 - 8.0
			var py: float = label_pos.y - 12.0
			draw_string(font, Vector2(px, py), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.88, 0.82))
			draw_string(font, Vector2(label_pos.x - value_size.x * 0.5 + (8.0 if right_side else (-8.0 if left_side else 0.0)), py + 18.0), value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.93, 0.88))
			draw_string(font, Vector2(label_pos.x - grade_size.x * 0.5 + (8.0 if right_side else (-8.0 if left_side else 0.0)), py + 34.0), grade_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, band["color"])
			i2 += 1
		# stat polygon (filled polygon needs unique points; outline may repeat the first)
		var poly: PackedVector2Array = PackedVector2Array()
		var outline: PackedVector2Array = PackedVector2Array()
		var i3: int = 0
		while i3 < n:
			var ang: float = -PI / 2.0 + float(i3) * TAU / float(n)
			var attr_id2: String = Data.ATTRS[i3]
			var r2: float = radius * _value_ratio(int(attrs.get(attr_id2, 0)))
			var pt: Vector2 = center + Vector2(cos(ang), sin(ang)) * r2
			poly.append(pt)
			outline.append(pt)
			i3 += 1
		outline.append(poly[0])
		draw_colored_polygon(poly, Color(0.85, 0.71, 0.42, 0.55))
		draw_polyline(outline, Color(1.0, 0.87, 0.55, 0.95), 2.0)
		# centre dot
		draw_circle(center, 3.0, Color(1.0, 0.9, 0.6))

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Game.stats_changed.connect(func() -> void:
		if visible:
			_refresh_all())

func _build() -> void:
	add_child(Theme2.dimmer())
	# outer and inner gold frame (double border like the reference)
	var outer: Panel = Panel.new()
	outer.position = Vector2(50, 24)
	outer.size = Vector2(1180, 672)
	outer.add_theme_stylebox_override("panel", Theme2.panel_box(3, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(outer)
	var inner: Panel = Panel.new()
	inner.position = Vector2(58, 32)
	inner.size = Vector2(1164, 656)
	inner.add_theme_stylebox_override("panel", Theme2.panel_box(1, Color(0.09, 0.075, 0.12, 1.0), Theme2.GOLD_DIM))
	add_child(inner)
	# heading
	var heading: Label = Theme2.label("Status", Theme2.FONT_TITLE, Color(0.98, 0.96, 0.9))
	heading.position = Vector2(560, 40)
	heading.size = Vector2(160, 44)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)
	var crest: Label = Theme2.label("— ◆ —", Theme2.FONT_SMALL, Theme2.GOLD)
	crest.position = Vector2(590, 82)
	crest.size = Vector2(100, 18)
	crest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(crest)
	# --- identity column (left) ---
	var rows: Array = [["NAME", "name"], ["AGE", "age"], ["STYLE", "style"], ["CLASS", "class"], ["TITLE", "title"]]
	var y: float = 116.0
	for row in rows:
		var box: Label = Theme2.boxed_label(row[0], Theme2.FONT_SMALL, Vector2(110, 34))
		box.position = Vector2(90, y)
		add_child(box)
		var value: Label = Theme2.label("-", Theme2.FONT_MED, Theme2.TEXT)
		value.position = Vector2(216, y + 3)
		value.size = Vector2(360, 28)
		add_child(value)
		identity_values[row[1]] = value
		y += 52.0
	var flavor: Label = Theme2.label("", Theme2.FONT_SMALL, Theme2.TEXT_DIM)
	flavor.position = Vector2(216, y - 14.0)
	flavor.size = Vector2(360, 20)
	add_child(flavor)
	identity_values["flavor"] = flavor
	# --- radar (centre) ---
	radar = RadarChart.new()
	radar.position = Vector2(300, 240)
	radar.size = Vector2(460, 380)
	add_child(radar)
	# --- left lower: resources + combat stats ---
	_build_stat_columns()
	# --- right pane ---
	right_pane = Control.new()
	right_pane.position = Vector2(806, 110)
	right_pane.size = Vector2(400, 520)
	add_child(right_pane)
	# --- bottom tab buttons (like the reference image) ---
	var tab_defs: Array = [["attributes", "ATTRIBUTES", 300.0], ["potential", "MAX GROWTH POTENTIAL", 520.0], ["equipment", "EQUIPMENT", 800.0]]
	for td in tab_defs:
		var b: Button = Theme2.button(td[1], Theme2.FONT_SMALL, Vector2(210, 40))
		b.position = Vector2(td[2], 646)
		b.pressed.connect(func() -> void:
			_set_tab(td[0]))
		add_child(b)
		tab_buttons[td[0]] = b
	var hint: Label = Theme2.label("C / Esc: close", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(1080, 652)
	add_child(hint)

func _build_stat_columns() -> void:
	pass  # filled in _refresh_left (values change per frame)

var left_stats_box: Control = null

func _refresh_left() -> void:
	if left_stats_box != null:
		left_stats_box.queue_free()
	left_stats_box = Control.new()
	left_stats_box.position = Vector2(90, 400)
	left_stats_box.size = Vector2(240, 250)
	add_child(left_stats_box)
	var player = Game.player
	if player == null or not is_instance_valid(player):
		return
	var y: float = 0.0
	var rows: Array = [
		["Melee attack", "%.0f" % player.stats["melee"]],
		["Magic attack", "%.0f" % player.stats["magic"]],
		["Defence", "%.0f" % player.stats["def"]],
		["Critical chance", "%.0f%%" % (float(player.stats["crit"]) * 100.0)],
		["Critical damage", "x%.2f" % float(player.stats["crit_mult"])],
		["Attack speed", "%.2f" % float(player.stats["attack_speed"])],
		["Move speed", "%.2f" % float(player.stats["move_speed"])],
		["Block chance", "%.0f%%" % (float(player.stats["block"]) * 100.0)],
		["Dodge chance", "%.0f%%" % (float(player.stats["dodge"]) * 100.0)],
		["Fire resist", "%.0f%%" % (float(player.stats["resist_fire"]) * 100.0)],
		["Ice resist", "%.0f%%" % (float(player.stats["resist_ice"]) * 100.0)],
		["Lightning resist", "%.0f%%" % (float(player.stats["resist_lightning"]) * 100.0)],
		["Poison resist", "%.0f%%" % (float(player.stats["resist_poison"]) * 100.0)],
	]
	for row in rows:
		var name_l: Label = Theme2.label(row[0], Theme2.FONT_TINY, Theme2.TEXT_DIM)
		name_l.position = Vector2(0, y)
		left_stats_box.add_child(name_l)
		var val_l: Label = Theme2.label(row[1], Theme2.FONT_TINY, Theme2.TEXT)
		val_l.position = Vector2(150, y)
		left_stats_box.add_child(val_l)
		y += 17.0

# ---------------------------------------------------------------------------
func open_screen() -> void:
	visible = true
	active_tab = "attributes"
	_refresh_all()

func close_screen() -> void:
	visible = false

func _set_tab(tab: String) -> void:
	active_tab = tab
	AudioSys.play_sfx("ui_click")
	_refresh_right()

func _refresh_all() -> void:
	var player = Game.player
	if player == null or not is_instance_valid(player):
		return
	var attrs: Dictionary = player.display_attrs()
	identity_values["name"].text = str(Game.profile.get("name", "Giyoung")).to_upper()
	identity_values["age"].text = str(int(Game.profile.get("age", 25)))
	identity_values["style"].text = str(Data.style_title(attrs)).to_upper()
	identity_values["class"].text = str(Data.class_name_of(player.class_id)).to_upper()
	var title_text: String = Game.title if Game.title != "" else "NONE"
	identity_values["title"].text = title_text.to_upper()
	identity_values["flavor"].text = "" if Game.title != "" else Data.TITLE_NONE_FLAVOR
	radar.attrs = attrs
	radar.queue_redraw()
	_refresh_left()
	_refresh_right()

# ---------------------------------------------------------------------------
# Right pane tabs
# ---------------------------------------------------------------------------
func _clear_right() -> void:
	for child in right_pane.get_children():
		child.queue_free()

func _refresh_right() -> void:
	_clear_right()
	var player = Game.player
	if player == null or not is_instance_valid(player):
		return
	match active_tab:
		"attributes":
			_build_attributes_tab(player)
		"potential":
			_build_potential_tab(player)
		"equipment":
			_build_equipment_tab(player)

func _build_attributes_tab(player) -> void:
	var y: float = 0.0
	var unspent: int = Rpg.unspent_points(player.level, player.allocated)
	var header: Label = Theme2.label("ATTRIBUTES", Theme2.FONT_LARGE, Theme2.GOLD_BRIGHT)
	header.position = Vector2(0, y)
	right_pane.add_child(header)
	y += 34.0
	var pts: Label = Theme2.label("Unspent attribute points: %d" % unspent, Theme2.FONT_SMALL, Theme2.ACCENT_GREEN if unspent > 0 else Theme2.TEXT_DIM)
	pts.position = Vector2(0, y)
	right_pane.add_child(pts)
	y += 30.0
	var attrs: Dictionary = player.display_attrs()
	for attr_id in Data.ATTRS:
		var row_bg: ColorRect = ColorRect.new()
		row_bg.color = Theme2.ROW_BG
		row_bg.position = Vector2(0, y)
		row_bg.size = Vector2(392, 34)
		right_pane.add_child(row_bg)
		var name_l: Label = Theme2.label(Data.attr_name(attr_id), Theme2.FONT_SMALL, Theme2.TEXT)
		name_l.position = Vector2(8, y + 7)
		right_pane.add_child(name_l)
		var v: int = int(attrs.get(attr_id, 0))
		var val_l: Label = Theme2.label(Rpg.format_attr(v), Theme2.FONT_SMALL, Theme2.TEXT)
		val_l.position = Vector2(150, y + 7)
		right_pane.add_child(val_l)
		var band: Dictionary = Data.grade_for(v)
		var grade_l: Label = Theme2.label(str(band["name"]), Theme2.FONT_TINY, band["color"])
		grade_l.position = Vector2(196, y + 9)
		right_pane.add_child(grade_l)
		if unspent > 0:
			var plus: Button = Theme2.button("+", Theme2.FONT_SMALL, Vector2(34, 26))
			plus.position = Vector2(346, y + 4)
			plus.pressed.connect(func() -> void:
				if Game.player.spend_attr_point(attr_id):
					AudioSys.play_sfx("ui_click")
					_refresh_all())
			right_pane.add_child(plus)
		y += 38.0
	# abilities
	y += 8.0
	var ab_header: Label = Theme2.label("SKILLS", Theme2.FONT_MED, Theme2.GOLD_BRIGHT)
	ab_header.position = Vector2(0, y)
	right_pane.add_child(ab_header)
	var skill_pts: int = Rpg.unspent_skill_points(player.level, player._spent_ranks())
	var sp_l: Label = Theme2.label("points: %d" % skill_pts, Theme2.FONT_TINY, Theme2.ACCENT_GREEN if skill_pts > 0 else Theme2.TEXT_DIM)
	sp_l.position = Vector2(110, y + 4)
	right_pane.add_child(sp_l)
	y += 28.0
	var abilities: Array = player.active_abilities()
	for ab_id_raw in abilities:
		var ab_id: String = str(ab_id_raw)
		var ab: Dictionary = Data.ABILITIES.get(ab_id, {})
		var unlocked: bool = player.ability_unlocked(ab_id)
		var rank: int = player.ability_rank(ab_id)
		var ab_name: Label = Theme2.label("%s  (rank %d)" % [ab.get("name", ab_id), rank] if unlocked else "%s — unlocks Lv %d" % [ab.get("name", ab_id), int(ab.get("unlock_level", 1))], Theme2.FONT_SMALL, Theme2.TEXT if unlocked else Theme2.TEXT_DIM)
		ab_name.position = Vector2(4, y)
		ab_name.size = Vector2(300, 20)
		right_pane.add_child(ab_name)
		var cd_l: Label = Theme2.label("CD %.0fs  MP %.0f" % [float(ab.get("cooldown", 0)), float(ab.get("mana", 0))], Theme2.FONT_TINY, Theme2.TEXT_DIM)
		cd_l.position = Vector2(4, y + 18)
		right_pane.add_child(cd_l)
		if unlocked and skill_pts > 0 and rank < int(ab.get("max_rank", 5)):
			var plus2: Button = Theme2.button("+", Theme2.FONT_SMALL, Vector2(34, 26))
			plus2.position = Vector2(346, y + 6)
			plus2.pressed.connect(func() -> void:
				if Game.player.spend_skill_point(ab_id):
					AudioSys.play_sfx("ui_click")
					_refresh_all())
			right_pane.add_child(plus2)
		y += 42.0
	# passive (always on) — 3 active skills + 1 passive is the rule
	var passive: Dictionary = Rpg.passive_info(player.class_id)
	if not passive.is_empty():
		var p_header: Label = Theme2.label("PASSIVE", Theme2.FONT_MED, Theme2.GOLD_BRIGHT)
		p_header.position = Vector2(0, y)
		right_pane.add_child(p_header)
		y += 26.0
		var p_name: Label = Theme2.label("◆ %s" % passive.get("name", ""), Theme2.FONT_SMALL, Theme2.ACCENT_GREEN)
		p_name.position = Vector2(4, y)
		right_pane.add_child(p_name)
		y += 20.0
		var p_desc: Label = Theme2.label(str(passive.get("desc", "")), Theme2.FONT_TINY, Theme2.TEXT_DIM)
		p_desc.position = Vector2(4, y)
		p_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_desc.custom_minimum_size = Vector2(330, 0)
		right_pane.add_child(p_desc)
	# mage affinity line
	if player.class_id == "mage" and Game.affinity != "":
		var aff: Dictionary = Data.AFFINITIES.get(Game.affinity, {})
		var aff_skill_name: String = str(Data.ABILITIES.get(aff.get("skill", ""), {}).get("name", ""))
		var aff_l: Label = Theme2.label("Affinity: %s — %s" % [aff.get("name", Game.affinity), aff_skill_name], Theme2.FONT_SMALL, aff.get("color", Theme2.CYAN))
		aff_l.position = Vector2(0, y + 40.0)
		right_pane.add_child(aff_l)

func _build_potential_tab(player) -> void:
	var y: float = 0.0
	var header: Label = Theme2.label("MAX GROWTH POTENTIAL", Theme2.FONT_LARGE, Theme2.GOLD_BRIGHT)
	header.position = Vector2(0, y)
	right_pane.add_child(header)
	y += 36.0
	var cls: Dictionary = Data.CLASSES.get(player.class_id, {})
	var desc: Label = Theme2.label("%s — %s" % [cls.get("name", ""), cls.get("style", "")], Theme2.FONT_TINY, Theme2.TEXT_DIM)
	desc.position = Vector2(0, y)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(392, 0)
	right_pane.add_child(desc)
	y += 34.0
	var potential: Dictionary = Rpg.growth_potential(player.class_id)
	var attrs: Dictionary = player.display_attrs()
	for attr_id in Data.ATTRS:
		var info: Dictionary = potential[attr_id]
		var cap: int = int(info["cap"])
		var trend: String = str(info["trend"])
		var current: int = int(attrs.get(attr_id, 0))
		var name_l: Label = Theme2.label(Data.attr_name(attr_id), Theme2.FONT_SMALL, Theme2.TEXT)
		name_l.position = Vector2(0, y)
		right_pane.add_child(name_l)
		var cap_l: Label = Theme2.label("%d / %d" % [current, cap], Theme2.FONT_SMALL, Theme2.TEXT)
		cap_l.position = Vector2(150, y)
		right_pane.add_child(cap_l)
		var trend_color: Color = Theme2.ACCENT_GREEN if trend == "Rapid" else (Theme2.GOLD if trend == "Steady" else Theme2.TEXT_DIM)
		var trend_l: Label = Theme2.label(trend, Theme2.FONT_TINY, trend_color)
		trend_l.position = Vector2(250, y + 2)
		right_pane.add_child(trend_l)
		# small cap bar
		var bar: ColorRect = ColorRect.new()
		bar.color = Color(0.2, 0.18, 0.25)
		bar.position = Vector2(320, y + 6)
		bar.size = Vector2(70, 8)
		right_pane.add_child(bar)
		var fill: ColorRect = ColorRect.new()
		fill.color = Theme2.GOLD
		fill.position = Vector2(320, y + 6)
		fill.size = Vector2(70.0 * clampf(float(current) / maxf(float(cap), 1.0), 0.0, 1.0), 8)
		right_pane.add_child(fill)
		y += 30.0
	y += 14.0
	var note: Label = Theme2.label("Potential caps are your class's ceiling. Gear and\ngratitude from the isle can still nudge you higher.", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	note.position = Vector2(0, y)
	right_pane.add_child(note)

func _build_equipment_tab(player) -> void:
	var y: float = 0.0
	var header: Label = Theme2.label("EQUIPMENT", Theme2.FONT_LARGE, Theme2.GOLD_BRIGHT)
	header.position = Vector2(0, y)
	right_pane.add_child(header)
	y += 36.0
	if Game.inventory == null:
		return
	for slot in Data.EQUIP_SLOTS:
		var slot_name: String = str(slot).to_upper()
		var item_id: String = Game.inventory.equipped_item(slot)
		var row_bg: ColorRect = ColorRect.new()
		row_bg.color = Theme2.ROW_BG
		row_bg.position = Vector2(0, y)
		row_bg.size = Vector2(392, 32)
		right_pane.add_child(row_bg)
		var slot_l: Label = Theme2.label(slot_name, Theme2.FONT_TINY, Theme2.TEXT_DIM)
		slot_l.position = Vector2(8, y + 8)
		right_pane.add_child(slot_l)
		if item_id != "":
			var def: Dictionary = Data.ITEMS.get(item_id, {})
			var item_l: Label = Theme2.label(str(def.get("name", item_id)), Theme2.FONT_SMALL, Data.rarity_color(int(def.get("rarity", 0))))
			item_l.position = Vector2(120, y + 6)
			right_pane.add_child(item_l)
			var unequip: Button = Theme2.button("x", Theme2.FONT_TINY, Vector2(30, 24))
			unequip.position = Vector2(352, y + 4)
			unequip.pressed.connect(func() -> void:
				Game.inventory.unequip(slot)
				Game.player.recompute_stats()
				Game.player.rebuild_visual()
				AudioSys.play_sfx("ui_click")
				_refresh_all())
			right_pane.add_child(unequip)
		else:
			var empty_l: Label = Theme2.label("—", Theme2.FONT_SMALL, Theme2.TEXT_DIM)
			empty_l.position = Vector2(120, y + 6)
			right_pane.add_child(empty_l)
		y += 36.0
	y += 10.0
	var weight: float = Game.inventory.total_weight()
	var carry: float = Rpg.carry_weight(player.display_attrs())
	var gold_l: Label = Theme2.label("Gold: %d    Carry: %.1f / %.1f" % [Game.inventory.gold, weight, carry], Theme2.FONT_SMALL, Theme2.GOLD)
	gold_l.position = Vector2(0, y)
	right_pane.add_child(gold_l)
	y += 26.0
	var footer: Label = Theme2.label("Gold %d   ·   Kills %d   ·   Deaths %d   ·   Repute %d\nPlaytime %s" % [
		Game.inventory.gold, Game.kills_total, Game.deaths, Game.rep, _playtime_text()],
		Theme2.FONT_TINY, Theme2.TEXT_DIM)
	footer.position = Vector2(0, y)
	right_pane.add_child(footer)

func _playtime_text() -> String:
	var total: int = int(Game.playtime_seconds)
	@warning_ignore("integer_division")
	var h: int = total / 3600
	@warning_ignore("integer_division")
	var m: int = (total % 3600) / 60
	return "%dh %02dm" % [h, m]
