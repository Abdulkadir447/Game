extends Control
## Quest log: active and completed quests with objectives, rewards and tracking.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")

var quest_list: ItemList = null
var detail_box: Control = null
var tab_active: Button = null
var tab_completed: Button = null
var showing_completed: bool = false
var selected_quest: String = ""

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	add_child(Theme2.dimmer())
	var frame: Panel = Panel.new()
	frame.position = Vector2(190, 90)
	frame.size = Vector2(900, 540)
	frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(frame)
	var title: Label = Theme2.label("Quest Journal", Theme2.FONT_TITLE, Theme2.GOLD_BRIGHT)
	title.position = Vector2(220, 104)
	add_child(title)
	tab_active = Theme2.button("Active", Theme2.FONT_SMALL, Vector2(130, 34))
	tab_active.position = Vector2(560, 110)
	tab_active.pressed.connect(func() -> void:
		showing_completed = false
		refresh())
	add_child(tab_active)
	tab_completed = Theme2.button("Completed", Theme2.FONT_SMALL, Vector2(130, 34))
	tab_completed.position = Vector2(700, 110)
	tab_completed.pressed.connect(func() -> void:
		showing_completed = true
		refresh())
	add_child(tab_completed)
	quest_list = ItemList.new()
	quest_list.position = Vector2(220, 160)
	quest_list.size = Vector2(340, 420)
	quest_list.add_theme_font_size_override("font_size", Theme2.FONT_SMALL)
	quest_list.add_theme_color_override("font_color", Theme2.TEXT)
	quest_list.add_theme_stylebox_override("panel", Theme2.panel_box(1, Color(0.06, 0.05, 0.09, 1.0), Theme2.GOLD_DIM))
	quest_list.item_selected.connect(_on_select)
	add_child(quest_list)
	detail_box = Control.new()
	detail_box.position = Vector2(590, 160)
	detail_box.size = Vector2(470, 420)
	add_child(detail_box)
	var hint: Label = Theme2.label("J / Esc: close", Theme2.FONT_TINY, Theme2.TEXT_DIM)
	hint.position = Vector2(900, 608)
	add_child(hint)

func open_screen() -> void:
	visible = true
	refresh()

func close_screen() -> void:
	visible = false

func refresh() -> void:
	if Game.quests == null:
		return
	quest_list.clear()
	var ids: Array = Game.quests.completed if showing_completed else Game.quests.active.keys()
	var idx: int = 0
	for qid in ids:
		var def: Dictionary = Data.QUESTS.get(qid, {})
		var status: String = Game.quests.status_of(qid)
		var marker: String = ""
		if not showing_completed:
			marker = " ★" if Game.quests.tracked == qid else ""
			if status == "ready":
				marker += " ✓"
		quest_list.add_item(str(def.get("name", qid)) + marker)
		quest_list.set_item_metadata(idx, qid)
		if bool(def.get("main", false)):
			quest_list.set_item_custom_fg_color(idx, Theme2.GOLD_BRIGHT)
		else:
			quest_list.set_item_custom_fg_color(idx, Theme2.TEXT)
		idx += 1
	if idx > 0:
		quest_list.select(0)
		_show_quest(str(quest_list.get_item_metadata(0)))
	else:
		_clear_detail()
		var empty: Label = Theme2.label("Nothing here yet." if showing_completed else "No active quests. Speak with the people of Oakheart.", Theme2.FONT_SMALL, Theme2.TEXT_DIM)
		empty.position = Vector2(600, 200)
		detail_box.add_child(empty)

func _clear_detail() -> void:
	for child in detail_box.get_children():
		child.queue_free()

func _on_select(index: int) -> void:
	AudioSys.play_sfx("ui_click", 0.6)
	_show_quest(str(quest_list.get_item_metadata(index)))

func _show_quest(quest_id: String) -> void:
	selected_quest = quest_id
	_clear_detail()
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	if def.is_empty():
		return
	var y: float = 0.0
	var name_l: Label = Theme2.label(str(def.get("name", quest_id)), Theme2.FONT_LARGE, Theme2.GOLD_BRIGHT if bool(def.get("main", false)) else Theme2.TEXT)
	name_l.position = Vector2(0, y)
	detail_box.add_child(name_l)
	y += 34.0
	var giver_def: Dictionary = Data.NPCS.get(str(def.get("giver", "")), {})
	var meta: Label = Theme2.label("%s quest — from %s" % ["Main" if bool(def.get("main", false)) else "Side", giver_def.get("name", "?")], Theme2.FONT_TINY, Theme2.TEXT_DIM)
	meta.position = Vector2(0, y)
	detail_box.add_child(meta)
	y += 26.0
	var desc: Label = Theme2.label(str(def.get("desc", "")), Theme2.FONT_SMALL, Theme2.TEXT)
	desc.position = Vector2(0, y)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(460, 0)
	detail_box.add_child(desc)
	y += 74.0
	var obj_header: Label = Theme2.label("Objectives", Theme2.FONT_MED, Theme2.GOLD)
	obj_header.position = Vector2(0, y)
	detail_box.add_child(obj_header)
	y += 28.0
	var objectives: Array = def.get("objectives", [])
	var i: int = 0
	while i < objectives.size():
		var obj: Dictionary = objectives[i]
		var goal: int = int(obj.get("count", 1))
		var have: int = 0
		if Game.quests.is_active(quest_id):
			have = Game.quests.objective_count(quest_id, i)
		elif Game.quests.is_completed(quest_id):
			have = goal
		var done: bool = have >= goal
		var text: String = "%s %s%s" % ["✓" if done else "•", obj.get("text", ""), (" (%d/%d)" % [have, goal]) if goal > 1 else ""]
		var l: Label = Theme2.label(text, Theme2.FONT_SMALL, Color(0.55, 0.85, 0.6) if done else Theme2.TEXT)
		l.position = Vector2(8, y)
		detail_box.add_child(l)
		y += 24.0
		i += 1
	y += 12.0
	var rewards: Dictionary = def.get("rewards", {})
	var reward_texts: Array = []
	if int(rewards.get("xp", 0)) > 0:
		reward_texts.append("%d XP" % int(rewards["xp"]))
	if int(rewards.get("gold", 0)) > 0:
		reward_texts.append("%d gold" % int(rewards["gold"]))
	for item_entry in rewards.get("items", []):
		reward_texts.append(Data.item_name(str(item_entry.get("id", ""))))
	if str(rewards.get("title", "")) != "":
		reward_texts.append("Title: %s" % str(rewards["title"]))
	var reward_l: Label = Theme2.label("Rewards: " + ", ".join(reward_texts), Theme2.FONT_SMALL, Theme2.GOLD)
	reward_l.position = Vector2(0, y)
	reward_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_l.custom_minimum_size = Vector2(460, 0)
	detail_box.add_child(reward_l)
	y += 50.0
	if Game.quests.is_active(quest_id):
		var tracked: bool = Game.quests.tracked == quest_id
		var track_b: Button = Theme2.button("Untrack" if tracked else "Track this quest", Theme2.FONT_SMALL, Vector2(200, 38))
		track_b.position = Vector2(0, y)
		track_b.pressed.connect(func() -> void:
			Game.quests.set_tracked("" if Game.quests.tracked == quest_id else quest_id)
			AudioSys.play_sfx("ui_click")
			refresh())
		detail_box.add_child(track_b)
		if Game.quests.is_ready(quest_id):
			var turnin_def: Dictionary = Data.NPCS.get(str(def.get("turnin", "")), {})
			var ready_l: Label = Theme2.label("Ready — return to %s" % turnin_def.get("name", "?"), Theme2.FONT_SMALL, Theme2.ACCENT_GREEN)
			ready_l.position = Vector2(220, y + 8)
			detail_box.add_child(ready_l)
