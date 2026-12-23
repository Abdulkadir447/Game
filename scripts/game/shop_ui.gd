extends Control
## Buy / sell panel used by the merchant and the smith.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")

var stock: Array = []
var mode: String = "merchant"
var stock_list: ItemList = null
var sell_list: ItemList = null
var gold_label: Label = null
var info_label: Label = null
var title_label: Label = null

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	add_child(Theme2.dimmer())
	var frame: Panel = Panel.new()
	frame.position = Vector2(170, 100)
	frame.size = Vector2(940, 520)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(frame)
	title_label = Theme2.label("Trade", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title_label.position = Vector2(200, 112)
	add_child(title_label)
	gold_label = Theme2.label("", Theme2.FONT_MED, Theme2.GOLD)
	gold_label.position = Vector2(880, 120)
	add_child(gold_label)
	var buy_header: Label = Theme2.label("For sale", Theme2.FONT_MED, Theme2.GOLD)
	buy_header.position = Vector2(210, 170)
	add_child(buy_header)
	stock_list = ItemList.new()
	stock_list.position = Vector2(210, 200)
	stock_list.size = Vector2(340, 330)
	stock_list.add_theme_font_size_override("font_size", Theme2.FONT_SMALL)
	stock_list.add_theme_color_override("font_color", Theme2.TEXT)
	stock_list.add_theme_stylebox_override("panel", Theme2.panel_box(1, Color(0.06, 0.05, 0.09, 1.0), Theme2.GOLD_DIM))
	stock_list.item_selected.connect(func(_i: int) -> void:
		AudioSys.play_sfx("ui_click", 0.5))
	add_child(stock_list)
	var sell_header: Label = Theme2.label("Your belongings", Theme2.FONT_MED, Theme2.GOLD)
	sell_header.position = Vector2(610, 170)
	add_child(sell_header)
	sell_list = ItemList.new()
	sell_list.position = Vector2(610, 200)
	sell_list.size = Vector2(340, 330)
	sell_list.add_theme_font_size_override("font_size", Theme2.FONT_SMALL)
	sell_list.add_theme_color_override("font_color", Theme2.TEXT)
	sell_list.add_theme_stylebox_override("panel", Theme2.panel_box(1, Color(0.06, 0.05, 0.09, 1.0), Theme2.GOLD_DIM))
	sell_list.item_selected.connect(func(_i: int) -> void:
		AudioSys.play_sfx("ui_click", 0.5))
	add_child(sell_list)
	var buy_b: Button = Theme2.button("Buy", Theme2.FONT_SMALL, Vector2(150, 38))
	buy_b.position = Vector2(300, 545)
	buy_b.pressed.connect(_buy_selected)
	add_child(buy_b)
	var sell_b: Button = Theme2.button("Sell", Theme2.FONT_SMALL, Vector2(150, 38))
	sell_b.position = Vector2(700, 545)
	sell_b.pressed.connect(_sell_selected)
	add_child(sell_b)
	var close_b: Button = Theme2.button("Close", Theme2.FONT_SMALL, Vector2(150, 38))
	close_b.position = Vector2(540, 570)
	close_b.pressed.connect(func() -> void:
		visible = false
		AudioSys.play_sfx("ui_close"))
	add_child(close_b)
	info_label = Theme2.label("", Theme2.FONT_SMALL, Theme2.TEXT_DIM)
	info_label.position = Vector2(210, 578)
	info_label.size = Vector2(320, 40)
	add_child(info_label)

func open_for(npc: Node, p_mode: String) -> void:
	mode = p_mode
	visible = true
	stock = []
	if npc != null:
		stock = npc.def.get("stock", []).duplicate()
		if mode == "smith" and Game.player != null:
			for extra in Data.items_for_class_shop(Game.player.class_id):
				if not stock.has(extra):
					stock.append(extra)
		title_label.text = ("%s's Goods" % npc.display_name) if mode == "merchant" else "%s's Forge" % npc.display_name
	refresh()

func refresh() -> void:
	if Game.inventory == null:
		return
	gold_label.text = "%d gold" % Game.inventory.gold
	stock_list.clear()
	var i: int = 0
	for item_id in stock:
		var def: Dictionary = Data.ITEMS.get(item_id, {})
		var price: int = _buy_price(item_id)
		stock_list.add_item("%s — %dg" % [def.get("name", item_id), price])
		stock_list.set_item_custom_fg_color(i, Data.rarity_color(int(def.get("rarity", 0))))
		stock_list.set_item_metadata(i, item_id)
		i += 1
	sell_list.clear()
	var ids: Array = Game.inventory.items.keys()
	ids.sort()
	var j: int = 0
	for item_id in ids:
		var def2: Dictionary = Data.ITEMS.get(item_id, {})
		if str(def2.get("kind", "")) == "quest" or int(def2.get("value", 0)) <= 0:
			continue
		var count: int = Game.inventory.count_of(item_id)
		var sell_price: int = _sell_price(item_id)
		sell_list.add_item("%s%s — %dg" % [def2.get("name", item_id), (" x%d" % count) if count > 1 else "", sell_price])
		sell_list.set_item_custom_fg_color(j, Data.rarity_color(int(def2.get("rarity", 0))))
		sell_list.set_item_metadata(j, item_id)
		j += 1

func _buy_price(item_id: String) -> int:
	var def: Dictionary = Data.ITEMS.get(item_id, {})
	var base: int = int(def.get("value", 10))
	if mode == "smith":
		base = int(float(base) * 1.1)
	return maxi(base, 1)

func _sell_price(item_id: String) -> int:
	var def: Dictionary = Data.ITEMS.get(item_id, {})
	return maxi(int(def.get("value", 0)) / 2, 1)

func _buy_selected() -> void:
	var selected: PackedInt32Array = stock_list.get_selected_items()
	if selected.size() == 0 or Game.inventory == null:
		return
	var item_id: String = str(stock_list.get_item_metadata(selected[0]))
	var price: int = _buy_price(item_id)
	if Game.inventory.gold < price:
		info_label.text = "Not enough gold."
		AudioSys.play_sfx("error")
		return
	Game.inventory.spend_gold(price)
	Game.inventory.add_item(item_id, 1)
	AudioSys.play_sfx("coin")
	info_label.text = "Bought %s for %d gold." % [Data.item_name(item_id), price]
	if Game.player != null:
		Game.quests.sync_collect_objectives(Game.inventory.items)
	refresh()

func _sell_selected() -> void:
	var selected: PackedInt32Array = sell_list.get_selected_items()
	if selected.size() == 0 or Game.inventory == null:
		return
	var item_id: String = str(sell_list.get_item_metadata(selected[0]))
	var price: int = _sell_price(item_id)
	if Game.inventory.remove_item(item_id, 1):
		Game.inventory.add_gold(price)
		AudioSys.play_sfx("coin")
		info_label.text = "Sold %s for %d gold." % [Data.item_name(item_id), price]
		if Game.player != null:
			Game.player.recompute_stats()
			Game.player.rebuild_visual()
		Game.stats_changed.emit()
	refresh()
