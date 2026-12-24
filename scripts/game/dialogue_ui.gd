extends Control
## Dialogue panel with typewriter text and context-sensitive choices:
## greetings, quest offers and turn-ins, shop/smith/temple/inn services,
## rumours and farewell.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")

var current_npc: Node = null
var panel: Panel = null
var name_label: Label = null
var text_label: Label = null
var choices_box: VBoxContainer = null
var shown_chars: float = 0.0
var full_text: String = ""
var shop_ui: Control = null

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	panel = Panel.new()
	panel.position = Vector2(140, 470)
	panel.size = Vector2(1000, 230)
	panel.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_BG_SOLID, Theme2.GOLD))
	add_child(panel)
	name_label = Theme2.label("", Theme2.FONT_LARGE, Theme2.GOLD_BRIGHT)
	name_label.position = Vector2(170, 484)
	add_child(name_label)
	text_label = Theme2.label("", Theme2.FONT_MED, Theme2.TEXT)
	text_label.position = Vector2(170, 522)
	text_label.size = Vector2(660, 150)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(text_label)
	choices_box = VBoxContainer.new()
	choices_box.position = Vector2(850, 500)
	choices_box.size = Vector2(270, 190)
	add_child(choices_box)

func open_for(npc: Node) -> void:
	current_npc = npc
	visible = true
	var role_text: String = "  [%s]" % npc.role if npc.role != "" else ""
	name_label.text = npc.display_name + role_text
	_show_text(npc.current_greeting())
	# talk hook FIRST: completing a talk objective must make the turn-in
	# choice appear in this very conversation
	if Game.quests != null:
		Game.quests.on_talk(npc.npc_id)
	_build_main_choices()

func close_screen() -> void:
	visible = false
	current_npc = null

func _show_text(text: String) -> void:
	full_text = text
	shown_chars = 0.0
	text_label.text = ""

func _process(delta: float) -> void:
	if not visible:
		return
	if shown_chars < float(full_text.length()):
		shown_chars = minf(shown_chars + delta * 60.0, float(full_text.length()))
		text_label.text = full_text.substr(0, int(shown_chars))

func _clear_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()

func _add_choice(text: String, callback: Callable) -> void:
	var b: Button = Theme2.button(text, Theme2.FONT_SMALL, Vector2(266, 32))
	b.pressed.connect(func() -> void:
		AudioSys.play_sfx("ui_click", 0.7)
		callback.call())
	choices_box.add_child(b)

func _player_level() -> int:
	if Game.player != null and is_instance_valid(Game.player):
		return Game.player.level
	return 1

func _build_main_choices() -> void:
	_clear_choices()
	if current_npc == null:
		return
	var npc = current_npc
	# turn-ins first
	var turnins: Array = Game.quests.turnins_for(npc.npc_id) if Game.quests != null else []
	for qid in turnins:
		var qdef: Dictionary = Data.QUESTS.get(qid, {})
		_add_choice("Complete: %s" % qdef.get("name", qid), _show_turnin.bind(qid))
	# available quests
	var available: Array = Game.quests.available_from(npc.npc_id, _player_level()) if Game.quests != null else []
	for qid in available:
		var qdef2: Dictionary = Data.QUESTS.get(qid, {})
		_add_choice("Quest: %s" % qdef2.get("name", qid), _show_offer.bind(qid))
	# services
	match npc.get_service():
		"shop":
			_add_choice("Trade", _open_shop.bind("merchant"))
		"smith":
			_add_choice("Buy & sell", _open_shop.bind("smith"))
			_add_choice("Upgrade my weapon", _smith_upgrade)
		"temple":
			_add_choice("Heal my wounds (5 gold)", _temple_heal)
			_add_choice("Blessing of vigor (15 gold)", _temple_blessing)
		"inn":
			_add_choice("Rest until morning (3 gold)", _inn_rest)
		"trainer":
			_add_choice("Ask for advice", _trainer_advice)
	_add_choice("Any rumours?", _rumour)
	_add_choice("Farewell", _farewell)

# ---------------------------------------------------------------------------
# Quest flows
# ---------------------------------------------------------------------------
func _show_offer(quest_id: String) -> void:
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	_show_text(str(def.get("desc", "")))
	_clear_choices()
	_add_choice("Accept quest", func() -> void:
		Game.quests.start_quest(quest_id)
		Game.quests.sync_collect_objectives(Game.inventory.items if Game.inventory != null else {})
		_show_text("Thank you, traveller. The isle will note it.")
		_build_main_choices())
	_add_choice("Not now", _build_main_choices)

func _show_turnin(quest_id: String) -> void:
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	_show_text("You have done it! %s is in your debt." % str(def.get("name", "This deed")))
	_clear_choices()
	_add_choice("Claim reward", func() -> void:
		_complete_quest(quest_id))
	_add_choice("Back", _build_main_choices)

func _complete_quest(quest_id: String) -> void:
	var def: Dictionary = Data.QUESTS.get(quest_id, {})
	var rewards: Dictionary = Game.quests.turn_in(quest_id)
	if rewards.is_empty():
		_build_main_choices()
		return
	# remove quest collectables that were handed over
	if Game.inventory != null:
		for obj in def.get("objectives", []):
			if obj.get("type", "") == "collect":
				Game.inventory.remove_item(str(obj.get("target", "")), int(obj.get("count", 1)))
	if Game.player != null and int(rewards.get("xp", 0)) > 0:
		Game.player.add_xp(int(rewards["xp"]))
	if int(rewards.get("gold", 0)) > 0:
		Game.add_gold(int(rewards["gold"]))
	for entry in rewards.get("items", []):
		Game.grant_item(str(entry.get("id", "")), int(entry.get("count", 1)))
	if str(rewards.get("title", "")) != "":
		Game.grant_title(str(rewards["title"]))
	Game.rep += 5
	Game.stats_changed.emit()
	_show_text("Your reward, freely given. may it serve you well.")
	# victory check on the final main quest
	if quest_id == "q_warden":
		_show_text("The Warden is no more? Then the isle can breathe again. Oakheart names you its champion — Warden's Bane.")
		Game.on_victory()
	_build_main_choices()

# ---------------------------------------------------------------------------
# Services
# ---------------------------------------------------------------------------
func _open_shop(mode: String) -> void:
	if Game.ui != null and shop_ui != null:
		shop_ui.open_for(current_npc, mode)

func _smith_upgrade() -> void:
	if Game.inventory == null:
		return
	var weapon_id: String = Game.inventory.equipped_item("weapon")
	if weapon_id == "":
		_show_text("Equip a weapon first, then we'll talk upgrades.")
		return
	var tier: int = Game.inventory.weapon_tier()
	var rpg = load("res://scripts/game/rpg.gd")
	var cost: Dictionary = rpg.upgrade_cost(tier)
	if cost.is_empty():
		_show_text("That blade is already the finest steel I can work.")
		return
	var have_ore: int = Game.inventory.count_of("mat_iron_ore")
	_show_text("I can reforge your %s into something greater. It'll cost %d gold and %d iron ore (you have %d ore)." % [Data.item_name(weapon_id), int(cost["gold"]), int(cost["ore"]), have_ore])
	_clear_choices()
	_add_choice("Forge it (%dg, %d ore)" % [int(cost["gold"]), int(cost["ore"])], func() -> void:
		if Game.inventory.gold < int(cost["gold"]):
			_show_text("Not enough gold, I'm afraid.")
			return
		if Game.inventory.count_of("mat_iron_ore") < int(cost["ore"]):
			_show_text("You'll need more iron ore. Look in the rocky outcrops uphill.")
			return
		Game.inventory.spend_gold(int(cost["gold"]))
		Game.inventory.remove_item("mat_iron_ore", int(cost["ore"]))
		var result: Dictionary = Game.inventory.upgrade_weapon()
		if result["ok"]:
			AudioSys.play_sfx("smith")
			Game.notify("Ketta forged you a %s!" % Data.item_name(str(result["new_weapon"])), Theme2.GOLD_BRIGHT)
			if Game.player != null:
				Game.player.recompute_stats()
				Game.player.rebuild_visual()
			if Game.quests != null:
				Game.quests.on_weapon_upgraded()
			Game.stats_changed.emit()
			_show_text("There. Feel that balance? That's pride, folded into steel.")
		else:
			_show_text(str(result.get("reason", "The forge refuses.")))
		_build_main_choices())
	_add_choice("Maybe later", _build_main_choices)

func _temple_heal() -> void:
	if Game.inventory == null:
		return
	if Game.inventory.gold < 5:
		_show_text("The temple asks five gold, traveller. The light is patient; so am I.")
		return
	Game.inventory.spend_gold(5)
	if Game.player != null:
		Game.player.rest_full(1.0)
	AudioSys.play_sfx("heal")
	_show_text("There. Whole again. Try to keep it that way, favourably.")

func _temple_blessing() -> void:
	if Game.inventory == null:
		return
	if Game.inventory.gold < 15:
		_show_text("A blessing of vigor is fifteen gold. The light provides; the temple balances its books.")
		return
	Game.inventory.spend_gold(15)
	if Game.player != null:
		Game.player.buffs["blessing_vigor"] = {"time": 600.0, "power": 0.0}
		Game.player.recompute_stats()  # applies the +25 max HP while the buff lives
		Game.player.hp = minf(Game.player.hp + 25.0, Game.player.stats["max_hp"])
		Game.stats_changed.emit()
	AudioSys.play_sfx("heal")
	Game.notify("Blessing of Vigor: +25 max health for 10 minutes.", Color(1.0, 0.9, 0.6))
	_show_text("Go with vigour, traveller. Ten minutes of it, to be precise.")

func _inn_rest() -> void:
	if Game.inventory == null:
		return
	if Game.inventory.gold < 3:
		_show_text("Three gold for a bed. The blankets are worth four, but I'm honest.")
		return
	Game.inventory.spend_gold(3)
	Game.day_count += 1
	Game.time_minutes = 6.0 * 60.0
	if Game.player != null:
		Game.player.rest_full(1.0)
	Game.save_game(true)
	Game.notify("You wake rested at dawn. (Game saved)", Color(0.85, 0.9, 1.0))
	AudioSys.play_sfx("heal")
	_show_text("Morning! You look better. The isle looks the same, but give it time.")

func _trainer_advice() -> void:
	var tips: Array = [
		"Block with the right mouse button. Time it just before a hit lands and you'll parry — staggers them every time.",
		"Heavy attacks (V) stagger foes. Use one to interrupt a wind-up, then follow with the combo.",
		"Sprinting drains stamina. So does blocking. So does living, in my experience. Manage it.",
		"Wolves hunt in packs. Thin them from range or make them come to you one at a time.",
		"The waystones are attuned — open your map (M) and you can fast travel between them.",
	]
	_show_text(tips[randi() % tips.size()])

func _rumour() -> void:
	_show_text(Data.RUMOURS[randi() % Data.RUMOURS.size()])

func _farewell() -> void:
	_show_text("Safe roads, traveller.")
	_clear_choices()
	_add_choice("Leave", func() -> void:
		if Game.ui != null:
			Game.ui.close_dialogue())
