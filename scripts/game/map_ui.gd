extends Control
## Island map with landmark markers, player arrow and waystone fast travel.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")

const MAP_SIZE: float = 520.0

var map_area: Control = null
var info_box: Control = null

class MapCanvas extends Control:
	var world_texture: Texture2D = null
	var player_ratio: Vector2 = Vector2(0.5, 0.5)
	var landmark_data: Array = []    # {ratio, name, discovered}
	var waystone_data: Array = []    # {ratio, active}

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.08, 0.1, 0.14), true)
		if world_texture != null:
			draw_texture_rect(world_texture, rect, false)
		for lm in landmark_data:
			var p: Vector2 = lm["ratio"] * size
			var c: Color = Color(1.0, 0.85, 0.4) if lm["discovered"] else Color(0.55, 0.55, 0.6)
			draw_circle(p, 5.0, c)
			draw_arc(p, 7.0, 0.0, TAU, 12, Color(0, 0, 0, 0.6), 1.5)
			var font: Font = ThemeDB.fallback_font
			var text: String = lm["name"] if lm["discovered"] else "? ? ?"
			var ts: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string(font, p + Vector2(-ts.x * 0.5, -10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c)
		for ws in waystone_data:
			var p2: Vector2 = ws["ratio"] * size
			var c2: Color = Color(0.4, 0.8, 1.0) if ws["active"] else Color(0.35, 0.4, 0.5)
			draw_rect(Rect2(p2 - Vector2(3, 3), Vector2(6, 6)), c2, true)
		var pp: Vector2 = player_ratio * size
		draw_circle(pp, 5.0, Color(1, 1, 1))
		draw_circle(pp, 2.5, Color(0.3, 0.95, 1.0))
		draw_rect(rect, Color(0.847, 0.71, 0.42), false, 2.0)  # Theme2.GOLD, inlined: inner class scope

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	add_child(Theme2.dimmer())
	var frame: Panel = Panel.new()
	frame.position = Vector2(120, 70)
	frame.size = Vector2(1040, 580)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(frame)
	var title: Label = Theme2.label("The Isle of Ashen", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(150, 82)
	add_child(title)
	map_area = MapCanvas.new()
	map_area.position = Vector2(150, 136)
	map_area.size = Vector2(MAP_SIZE, MAP_SIZE)
	add_child(map_area)
	info_box = Control.new()
	info_box.position = Vector2(710, 140)
	info_box.size = Vector2(430, 500)
	add_child(info_box)
	var hint: Label = Theme2.label("M / Esc: close", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(1040, 620)
	add_child(hint)

func open_screen() -> void:
	visible = true
	refresh()

func close_screen() -> void:
	visible = false

func refresh() -> void:
	if Game.world == null or Game.player == null:
		return
	if map_area.world_texture == null:
		map_area.world_texture = Game.world.get_map_texture()
	var half: float = Data.WORLD_HALF
	var pp: Vector3 = Game.player.global_position
	map_area.player_ratio = Vector2((pp.x + half) / (half * 2.0), (pp.z + half) / (half * 2.0))
	var discovered: Array = Game.world_flags.get("discovered", [])
	var lms: Array = []
	for lm_id in Data.LANDMARK_IDS:
		var lm: Dictionary = Data.LANDMARKS[lm_id]
		var pos: Vector2 = lm["pos"]
		lms.append({"ratio": Vector2((pos.x + half) / (half * 2.0), (pos.y + half) / (half * 2.0)), "name": lm["name"], "discovered": discovered.has(lm_id)})
	map_area.landmark_data = lms
	var activated: Array = Game.world_flags.get("activated_waystones", [])
	var wss: Array = []
	for ws_id in Data.WAYSTONES:
		var ws: Dictionary = Data.WAYSTONES[ws_id]
		var pos2: Vector2 = ws["pos"]
		wss.append({"ratio": Vector2((pos2.x + half) / (half * 2.0), (pos2.y + half) / (half * 2.0)), "active": activated.has(ws_id)})
	map_area.waystone_data = wss
	map_area.queue_redraw()
	_build_info()

func _build_info() -> void:
	for child in info_box.get_children():
		child.queue_free()
	var y: float = 0.0
	var legend: Label = Theme2.label("◆ gold: discovered landmark   ??: undiscovered", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	legend.position = Vector2(0, y)
	info_box.add_child(legend)
	y += 22.0
	var legend2: Label = Theme2.label("▪ blue: attuned waystone   □ grey: unattuned", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	legend2.position = Vector2(0, y)
	info_box.add_child(legend2)
	y += 22.0
	var legend3: Label = Theme2.label("● white/cyan: you", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	legend3.position = Vector2(0, y)
	info_box.add_child(legend3)
	y += 40.0
	var header: Label = Theme2.label("FAST TRAVEL", Theme2.FONT_LARGE, Theme2.GOLD_BRIGHT)
	header.position = Vector2(0, y)
	info_box.add_child(header)
	y += 40.0
	var activated: Array = Game.world_flags.get("activated_waystones", [])
	if activated.is_empty():
		var none_l: Label = Theme2.label("No waystones attuned yet. Find the blue runestones\nacross the isle and press F beside them.", Theme2.FONT_SMALL, Theme2.TEXT_DIM)
		none_l.position = Vector2(0, y)
		info_box.add_child(none_l)
		return
	for ws_id in activated:
		var ws: Dictionary = Data.WAYSTONES.get(ws_id, {})
		var travel_b: Button = Theme2.button(str(ws.get("name", ws_id)), Theme2.FONT_SMALL, Vector2(300, 40))
		travel_b.position = Vector2(0, y)
		travel_b.pressed.connect(func() -> void:
			_fast_travel(ws_id))
		info_box.add_child(travel_b)
		y += 48.0

func _fast_travel(ws_id: String) -> void:
	var ws: Dictionary = Data.WAYSTONES.get(ws_id, {})
	if ws.is_empty() or Game.player == null:
		return
	var pos: Vector2 = ws["pos"]
	var world = Game.world
	var target: Vector3 = Vector3(pos.x + 2.0, 0.0, pos.y + 2.0)
	if world != null:
		target = world.dry_spawn_near(target)
	Game.player.global_position = target + Vector3(0, 0.2, 0)
	AudioSys.play_sfx("waystone")
	Game.notify("The waystone hums — %s." % str(ws.get("name", ws_id)), Color(0.5, 0.85, 1.0))
	if Game.ui != null:
		Game.ui.close_map()
