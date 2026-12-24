extends Control
## Inventory screen — v2: the bag IS 10 slots. A 5x2 grid of slot tiles;
## stacks hold max 5. Quest items ride in a separate pouch line so quests
## can never be softlocked by a full bag. Detail pane with use/equip/drop.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")

var slot_buttons: Array = []      # 10 tiles: {button, name_label, count_label}
var detail_box: Control = null
var footer: Label = null
var pouch_label: Label = null
var selected_id: String = ""
var selected_slot: int = -1

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	add_child(Theme2.dimmer())
	var frame: Panel = Panel.new()
	frame.position = Vector2(150, 70)
	frame.size = Vector2(980, 580)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(frame)
	var title: Label = Theme2.label("Inventory", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(180, 84)
	add_child(title)
	var rule: Label = Theme2.label("10 slots · stacks of 5 — same monster, same rank, same stack", Theme2.FONT_TINY, Theme2.CYAN)
	rule.position = Vector2(400, 98)
	add_child(rule)
	# --- the 5x2 slot grid ---
	var i: int = 0
	while i < Data.BAG_SLOTS:
		@warning_ignore("integer_division")
		var col: int = i % 5
		@warning_ignore("integer_division")
		var row: int = i / 5
		var tile: Button = Button.new()
		tile.position = Vector2(180 + float(col) * 96.0, 150 + float(row) * 116.0)
		tile.size = Vector2(88, 108)
		tile.add_theme_stylebox_override("normal", Theme2.panel_box(1, Color(0.06, 0.05, 0.09, 1.0), Theme2.GOLD_DIM))
		tile.add_theme_stylebox_override("hover", Theme2.panel_box(1, Color(0.1, 0.09, 0.14, 1.0), Theme2.GOLD))
		tile.add_theme_stylebox_override("pressed", Theme2.panel_box(2, Color(0.13, 0.11, 0.16, 1.0), Theme2.GOLD_BRIGHT))
		var slot_index: int = i
		tile.pressed.connect(func() -> void:
			_on_slot_pressed(slot_index))
		add_child(tile)
		var name_label: Label = Theme2.label("", Theme2.FONT_TINY, Theme2.TEXT)
		name_label.position = Vector2(4, 10)
		name_label.size = Vector2(80, 56)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(name_label)
		var count_label: Label = Theme2.label("", Theme2.FONT_MED, Theme2.GOLD_BRIGHT)
		count_label.position = Vector2(4, 72)
		count_label.size = Vector2(80, 26)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(count_label)
		var idx_label: Label = Theme2.label(str(i + 1), Theme2.FONT_TINY, Color(0.4, 0.38, 0.42))
		idx_label.position = Vector2(2, 92)
		tile.add_child(idx_label)
		slot_buttons.append({"button": tile, "name_label": name_label, "count_label": count_label})
		i += 1
	pouch_label = Theme2.label("", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	pouch_label.position = Vector2(180, 396)
	pouch_label.size = Vector2(470, 40)
	pouch_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(pouch_label)
	detail_box = Control.new()
	detail_box.position = Vector2(680, 150)
	detail_box.size = Vector2(420, 440)
	add_child(detail_box)
	footer = Theme2.label("", Theme2.FONT_SMALL, Theme2.GOLD)
	footer.position = Vector2(180, 590)
	footer.size = Vector2(900, 26)
	add_child(footer)
	var hint: Label = Theme2.label("I / Esc: close · click a slot for details", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(830, 618)
	add_child(hint)

func open_screen() -> void:
	visible = true
	refresh()

func close_screen() -> void:
	visible = false

func refresh() -> void:
	if Game.inventory == null:
		return
	var first_filled: int = -1
	var i: int = 0
	while i < Data.BAG_SLOTS:
		var tile: Dictionary = slot_buttons[i]
		var entry: Dictionary = Game.inventory.slot_at(i)
		if entry.is_empty():
			tile["name_label"].text = "—"
			tile["name_label"].modulate = Color(0.4, 0.38, 0.42)
			tile["count_label"].text = ""
		else:
			if first_filled < 0:
				first_filled = i
			var def: Dictionary = Data.ITEMS.get(entry["id"], {})
			tile["name_label"].text = str(def.get("name", entry["id"]))
			tile["name_label"].modulate = Data.rarity_color(int(def.get("rarity", 0)))
			tile["count_label"].text = ("x%d" % int(entry["count"])) if int(entry["count"]) > 1 else ""
		i += 1
	# quest pouch line
	var pouch_parts: Array = []
	for qid in Game.inventory.quest_items:
		pouch_parts.append("%s x%d" % [Data.item_name(qid), int(Game.inventory.quest_items[qid])])
	pouch_label.text = ("Quest pouch: " + ", ".join(pouch_parts)) if pouch_parts.size() > 0 else "Quest pouch: empty"
	# keep selection alive
	var sel_entry: Dictionary = Game.inventory.slot_at(selected_slot) if selected_slot >= 0 else {}
	if not sel_entry.is_empty():
		selected_id = sel_entry["id"]
		_show_detail(selected_id)
	elif first_filled >= 0:
		selected_slot = first_filled
		selected_id = Game.inventory.slot_at(first_filled)["id"]
		_show_detail(selected_id)
	else:
		selected_slot = -1
		selected_id = ""
		_clear_detail()
	_update_footer()

func _update_footer() -> void:
	if Game.player == null or Game.inventory == null:
		return
	var carry: float = Rpg.carry_weight(Game.player.display_attrs())
	var weight: float = Game.inventory.total_weight()
	footer.text = "Gold: %d    Slots: %d/%d    Carry weight: %.1f / %.1f%s" % [
		Game.inventory.gold, Game.inventory.used_slots(), Data.BAG_SLOTS, weight, carry,
		"   OVERWEIGHT — you cannot sprint" if weight > carry else ""]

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
	desc.custom_minimum_size = Vector2(410, 0)
	detail_box.add_child(desc)
	y += 52.0
	if str(def.get("kind", "")) == "crystal":
		var enemy_def: Dictionary = Data.ENEMIES.get(str(def.get("enemy", "")), {})
		var crystal_l: Label = Theme2.label("Magic crystal of the %s — rank %d.\nSame monster, same rank: same stack (max 5)." % [enemy_def.get("name", "??"), int(enemy_def.get("rank", 1))], Theme2.FONT_TINY, Theme2.CYAN)
		crystal_l.position = Vector2(0, y)
		crystal_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		crystal_l.custom_minimum_size = Vector2(410, 0)
		detail_box.add_child(crystal_l)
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
	if kind != "quest":
		var drop_b: Button = Theme2.button("Drop one", Theme2.FONT_SMALL, Vector2(150, 38))
		drop_b.position = Vector2(170, y)
		drop_b.pressed.connect(_drop_selected)
		detail_box.add_child(drop_b)

func _on_slot_pressed(index: int) -> void:
	AudioSys.play_sfx("ui_click", 0.6)
	selected_slot = index
	var entry: Dictionary = Game.inventory.slot_at(index)
	if entry.is_empty():
		selected_id = ""
		_clear_detail()
	else:
		_show_detail(entry["id"])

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
