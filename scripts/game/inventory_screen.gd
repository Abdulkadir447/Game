extends Control
## Inventory screen: item list, detail pane, use / equip / drop actions.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")

var item_list: ItemList = null
var detail_box: Control = null
var footer: Label = null
var selected_id: String = ""

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	add_child(Theme2.dimmer())
	var frame: Panel = Panel.new()
	frame.position = Vector2(190, 80)
	frame.size = Vector2(900, 560)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(frame)
	var title: Label = Theme2.label("Inventory", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(220, 96)
	add_child(title)
	item_list = ItemList.new()
	item_list.position = Vector2(220, 150)
	item_list.size = Vector2(380, 420)
	item_list.add_theme_font_size_override("font_size", Theme2.FONT_SMALL)
	item_list.add_theme_color_override("font_color", Theme2.TEXT)
	item_list.add_theme_stylebox_override("panel", Theme2.panel_box(1, Color(0.06, 0.05, 0.09, 1.0), Theme2.GOLD_DIM))
	item_list.item_selected.connect(_on_select)
	item_list.item_activated.connect(_on_activate)
	add_child(item_list)
	detail_box = Control.new()
	detail_box.position = Vector2(630, 150)
	detail_box.size = Vector2(430, 420)
	add_child(detail_box)
	footer = Theme2.label("", Theme2.FONT_SMALL, Theme2.GOLD)
	footer.position = Vector2(220, 596)
	footer.size = Vector2(840, 26)
	add_child(footer)
	var hint: Label = Theme2.label("I / Esc: close · double-click: use or equip", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(880, 610)
	add_child(hint)

func open_screen() -> void:
	visible = true
	refresh()

func close_screen() -> void:
	visible = false

func refresh() -> void:
	if Game.inventory == null:
		return
	var previously: String = selected_id
	item_list.clear()
	var ids: Array = Game.inventory.items.keys()
	ids.sort_custom(func(a, b) -> bool:
		var da: Dictionary = Data.ITEMS.get(a, {})
		var db: Dictionary = Data.ITEMS.get(b, {})
		var ka: String = str(da.get("kind", "")) + str(da.get("name", ""))
		var kb: String = str(db.get("kind", "")) + str(db.get("name", ""))
		return ka < kb)
	var idx: int = 0
	var reselect: int = -1
	for item_id in ids:
		var def: Dictionary = Data.ITEMS.get(item_id, {})
		var count: int = Game.inventory.count_of(item_id)
		var text: String = "%s%s" % [def.get("name", item_id), (" x%d" % count) if count > 1 else ""]
		var rarity: int = int(def.get("rarity", 0))
		item_list.add_item(text)
		item_list.set_item_custom_fg_color(idx, Data.rarity_color(rarity))
		item_list.set_item_metadata(idx, item_id)
		if item_id == previously:
			reselect = idx
		idx += 1
	if reselect >= 0:
		item_list.select(reselect)
		_show_detail(previously)
	elif ids.size() > 0:
		item_list.select(0)
		_show_detail(str(item_list.get_item_metadata(0)))
	else:
		selected_id = ""
		_clear_detail()
	_update_footer()

func _update_footer() -> void:
	if Game.player == null or Game.inventory == null:
		return
	var carry: float = Rpg.carry_weight(Game.player.display_attrs())
	var weight: float = Game.inventory.total_weight()
	footer.text = "Gold: %d    Carry weight: %.1f / %.1f%s" % [Game.inventory.gold, weight, carry, "   OVERWEIGHT — you cannot sprint" if weight > carry else ""]

func _clear_detail() -> void:
	for child in detail_box.get_children():
		child.queue_free()

func _show_detail(item_id: String) -> void:
	selected_id = item_id
	_clear_detail()
	var def: Dictionary = Data.ITEMS.get(item_id, {})
	if def.is_empty():
		return
	var y: float = 0.0
	var name_l: Label = Theme2.label(str(def.get("name", item_id)), Theme2.FONT_LARGE, Data.rarity_color(int(def.get("rarity", 0))))
	name_l.position = Vector2(0, y)
	detail_box.add_child(name_l)
	y += 34.0
	var rarity_names: Array = ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
	var kind_text: String = "%s %s" % [rarity_names[clampi(int(def.get("rarity", 0)), 0, 4)], str(def.get("kind", "")).capitalize()]
	var kind_l: Label = Theme2.label(kind_text, Theme2.FONT_SMALL, Theme2.TEXT_DIM)
	kind_l.position = Vector2(0, y)
	detail_box.add_child(kind_l)
	y += 28.0
	var desc: Label = Theme2.label(str(def.get("desc", "")), Theme2.FONT_SMALL, Theme2.TEXT)
	desc.position = Vector2(0, y)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(420, 0)
	detail_box.add_child(desc)
	y += 52.0
	var stats: Dictionary = def.get("stats", {})
	var derived: Dictionary = def.get("derived", {})
	for key in stats:
		var l: Label = Theme2.label("+%d %s" % [int(stats[key]), Data.attr_name(str(key))], Theme2.FONT_SMALL, Theme2.ACCENT_GREEN)
		l.position = Vector2(0, y)
		detail_box.add_child(l)
		y += 22.0
	for key in derived:
		var l2: Label = Theme2.label("+%.1f %s" % [float(derived[key]), str(key).replace("_", " ")], Theme2.FONT_SMALL, Theme2.ACCENT_BLUE)
		l2.position = Vector2(0, y)
		detail_box.add_child(l2)
		y += 22.0
	var heal: Dictionary = def.get("heal", {})
	for key in heal:
		var l3: Label = Theme2.label("Restores %d %s" % [int(heal[key]), str(key).to_upper()], Theme2.FONT_SMALL, Theme2.ACCENT_GREEN)
		l3.position = Vector2(0, y)
		detail_box.add_child(l3)
		y += 22.0
	var weight_l: Label = Theme2.label("Weight %.1f   Value %d gold" % [float(def.get("weight", 0.0)), int(def.get("value", 0))], Theme2.FONT_TINY, Theme2.TEXT_DIM)
	weight_l.position = Vector2(0, y + 6)
	detail_box.add_child(weight_l)
	y += 40.0
	# action buttons
	var kind: String = str(def.get("kind", ""))
	if kind == "consumable":
		var use_b: Button = Theme2.button("Use", Theme2.FONT_SMALL, Vector2(150, 38))
		use_b.position = Vector2(0, y)
		use_b.pressed.connect(_use_selected)
		detail_box.add_child(use_b)
	elif str(def.get("slot", "")) != "":
		var equipped: bool = Game.inventory.equipped_item(str(def["slot"])) == item_id
		var equip_b: Button = Theme2.button("Unequip" if equipped else "Equip", Theme2.FONT_SMALL, Vector2(150, 38))
		equip_b.position = Vector2(0, y)
		equip_b.pressed.connect(_equip_selected)
		detail_box.add_child(equip_b)
	var drop_b: Button = Theme2.button("Drop", Theme2.FONT_SMALL, Vector2(150, 38))
	drop_b.position = Vector2(170, y)
	drop_b.pressed.connect(_drop_selected)
	detail_box.add_child(drop_b)

func _on_select(index: int) -> void:
	AudioSys.play_sfx("ui_click", 0.6)
	_show_detail(str(item_list.get_item_metadata(index)))

func _on_activate(index: int) -> void:
	selected_id = str(item_list.get_item_metadata(index))
	var def: Dictionary = Data.ITEMS.get(selected_id, {})
	if str(def.get("kind", "")) == "consumable":
		_use_selected()
	elif str(def.get("slot", "")) != "":
		_equip_selected()

func _use_selected() -> void:
	if selected_id == "" or Game.inventory == null:
		return
	var result: Dictionary = Game.inventory.use_consumable(selected_id)
	if result["ok"]:
		if Game.player != null:
			Game.player._apply_heal(result["heal"])
		AudioSys.play_sfx("potion")
		Game.notify("Used %s" % Data.item_name(selected_id), Color(0.7, 0.95, 0.7))
		Game.stats_changed.emit()
		refresh()
	else:
		Game.notify(str(result.get("reason", "Cannot use that.")), Color(1.0, 0.6, 0.5))

func _equip_selected() -> void:
	if selected_id == "" or Game.inventory == null:
		return
	var def: Dictionary = Data.ITEMS.get(selected_id, {})
	var slot: String = str(def.get("slot", ""))
	if Game.inventory.equipped_item(slot) == selected_id:
		Game.inventory.unequip(slot)
		AudioSys.play_sfx("ui_click")
	else:
		var result: Dictionary = Game.inventory.equip(selected_id)
		if not result["ok"]:
			Game.notify(str(result.get("reason", "Cannot equip that.")), Color(1.0, 0.6, 0.5))
			AudioSys.play_sfx("error")
			return
		AudioSys.play_sfx("ui_open")
	if Game.player != null:
		Game.player.recompute_stats()
		Game.player.rebuild_visual()
	Game.stats_changed.emit()
	refresh()

func _drop_selected() -> void:
	if selected_id == "" or Game.inventory == null:
		return
	var def: Dictionary = Data.ITEMS.get(selected_id, {})
	if str(def.get("kind", "")) == "quest":
		Game.notify("Quest items cannot be dropped.", Color(1.0, 0.6, 0.5))
		return
	if Game.inventory.remove_item(selected_id, 1):
		Game.notify("Dropped %s" % def.get("name", selected_id), Color(0.85, 0.8, 0.75))
		AudioSys.play_sfx("ui_close")
		refresh()
