extends Control
## In-game HUD: resource bars, XP, hotbar with cooldowns, buff timers,
## quest tracker, live minimap, interaction prompt, toasts, area titles
## and the boss bar. Absolute layout on the fixed 1280x720 canvas.

const Theme2 = preload("res://scripts/game/ui_theme.gd")
const Data = preload("res://scripts/game/data.gd")

var hp_bar: Dictionary
var mp_bar: Dictionary
var stam_bar: Dictionary
var xp_bar: Dictionary
var level_label: Label
var gold_label: Label
var clock_label: Label
var hotbar_slots: Array = []      # {root, name_label, cd_label, key_label}
var potion_labels: Array = []     # Label for counts 1/2/3
var buff_label: Label
var tracker_box: VBoxContainer
var prompt_label: Label
var area_label: Label
var toast_box: VBoxContainer
var boss_bar: Dictionary
var boss_name: Label
var minimap_view: Control = null
var damage_flash: ColorRect
var crosshair: Label
var unarmed_label: Label
var bag_label: Label
var _last_hp: float = -1.0
var _area_tween: Tween = null
var _tracker_signature: String = ""

class MinimapView extends Control:
	var map_texture: Texture2D = null
	var player_pos_ratio: Vector2 = Vector2(0.5, 0.5)
	var landmark_ratios: Array = []   # {pos: Vector2 ratio, name, discovered}
	var enemy_ratios: Array = []

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.05, 0.05, 0.08, 0.9), true)
		if map_texture != null:
			draw_texture_rect(map_texture, rect, false, Color(1, 1, 1, 0.95))
		for lm in landmark_ratios:
			var p: Vector2 = lm["pos"] * size
			var c: Color = Color(1.0, 0.85, 0.4) if lm["discovered"] else Color(0.6, 0.6, 0.65)
			draw_circle(p, 3.0, c)
		for er in enemy_ratios:
			draw_circle(er * size, 2.0, Color(0.95, 0.35, 0.3))
		var pp: Vector2 = player_pos_ratio * size
		draw_circle(pp, 3.5, Color(1, 1, 1))
		draw_circle(pp, 1.8, Color(0.3, 0.9, 1.0))
		draw_rect(rect, Color(0.847, 0.71, 0.42), false, 2.0)

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()

func _build() -> void:
	# --- resource bars (bottom left) ---
	var bars_root: Control = Control.new()
	bars_root.position = Vector2(18, 618)
	bars_root.size = Vector2(280, 90)
	add_child(bars_root)
	hp_bar = Theme2.bar(Theme2.HP_COLOR)
	hp_bar["root"].position = Vector2(0, 0)
	hp_bar["root"].size = Vector2(280, 24)
	bars_root.add_child(hp_bar["root"])
	mp_bar = Theme2.bar(Theme2.MP_COLOR)
	mp_bar["root"].position = Vector2(0, 28)
	mp_bar["root"].size = Vector2(230, 19)
	bars_root.add_child(mp_bar["root"])
	stam_bar = Theme2.bar(Theme2.STAM_COLOR)
	stam_bar["root"].position = Vector2(0, 51)
	stam_bar["root"].size = Vector2(230, 19)
	bars_root.add_child(stam_bar["root"])
	buff_label = Theme2.label("", Theme2.FONT_TINY, Color(0.85, 0.85, 0.95))
	buff_label.position = Vector2(2, 74)
	bars_root.add_child(buff_label)
	# --- XP bar (top centre) ---
	xp_bar = Theme2.bar(Theme2.XP_COLOR)
	xp_bar["root"].position = Vector2(390, 12)
	xp_bar["root"].size = Vector2(500, 14)
	add_child(xp_bar["root"])
	level_label = Theme2.label("Lv 1", Theme2.FONT_SMALL, Theme2.GOLD_BRIGHT)
	level_label.position = Vector2(330, 8)
	add_child(level_label)
	# --- gold + clock (top right, left of minimap) ---
	gold_label = Theme2.label("0 gold", Theme2.FONT_SMALL, Color(1.0, 0.85, 0.4))
	gold_label.position = Vector2(980, 12)
	add_child(gold_label)
	clock_label = Theme2.label("08:00", Theme2.FONT_SMALL, Color(0.85, 0.88, 0.95))
	clock_label.position = Vector2(1090, 12)
	add_child(clock_label)
	# --- minimap (elevated frame with glow) ---
	var mm_frame: Panel = Panel.new()
	mm_frame.position = Vector2(1116, 32)
	mm_frame.size = Vector2(148, 148)
	mm_frame.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD_DIM))
	add_child(mm_frame)
	minimap_view = MinimapView.new()
	minimap_view.position = Vector2(1120, 36)
	minimap_view.size = Vector2(140, 140)
	mm_frame.add_child(minimap_view)
	# --- quest tracker (right) ---
	tracker_box = VBoxContainer.new()
	tracker_box.position = Vector2(1000, 190)
	tracker_box.size = Vector2(262, 200)
	add_child(tracker_box)
	# --- first-person crosshair ---
	crosshair = Theme2.label("+", 26, Color(1.0, 1.0, 1.0, 0.85))
	crosshair.position = Vector2(628, 346)
	crosshair.size = Vector2(24, 28)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	crosshair.add_theme_constant_override("outline_size", 5)
	add_child(crosshair)
	# --- unarmed / weapon indicator + bag slots (bottom right) ---
	unarmed_label = Theme2.label("", Theme2.FONT_SMALL, Color(0.95, 0.9, 0.75))
	unarmed_label.position = Vector2(1050, 640)
	unarmed_label.size = Vector2(212, 22)
	unarmed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	unarmed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	unarmed_label.add_theme_constant_override("outline_size", 4)
	add_child(unarmed_label)
	bag_label = Theme2.label("", Theme2.FONT_TINY, Color(0.7, 0.85, 0.95))
	bag_label.position = Vector2(1050, 662)
	bag_label.size = Vector2(212, 20)
	bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bag_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	bag_label.add_theme_constant_override("outline_size", 4)
	add_child(bag_label)
	# --- interaction prompt ---
	prompt_label = Theme2.label("", Theme2.FONT_MED, Color(1.0, 0.92, 0.7))
	prompt_label.position = Vector2(440, 560)
	prompt_label.size = Vector2(400, 30)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	prompt_label.add_theme_constant_override("outline_size", 6)
	add_child(prompt_label)
	# --- area title ---
	area_label = Theme2.label("", 40, Theme2.GOLD_BRIGHT)
	area_label.position = Vector2(340, 150)
	area_label.size = Vector2(600, 60)
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	area_label.add_theme_constant_override("outline_size", 10)
	area_label.modulate.a = 0.0
	add_child(area_label)
	# --- toasts (top left) ---
	toast_box = VBoxContainer.new()
	toast_box.position = Vector2(20, 60)
	toast_box.size = Vector2(360, 300)
	add_child(toast_box)
	# --- boss bar ---
	boss_name = Theme2.label("", Theme2.FONT_SMALL, Color(1.0, 0.6, 0.45))
	boss_name.position = Vector2(490, 36)
	boss_name.size = Vector2(300, 22)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.visible = false
	add_child(boss_name)
	boss_bar = Theme2.bar(Color(0.75, 0.2, 0.2))
	boss_bar["root"].position = Vector2(440, 58)
	boss_bar["root"].size = Vector2(400, 16)
	boss_bar["root"].visible = false
	add_child(boss_bar["root"])
	# --- hotbar ---
	_build_hotbar()
	# --- damage flash overlay ---
	damage_flash = ColorRect.new()
	damage_flash.color = Color(0.8, 0.1, 0.1, 0.0)
	damage_flash.position = Vector2.ZERO
	damage_flash.size = Vector2(1280, 720)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(damage_flash)

func _build_hotbar() -> void:
	var defs: Array = [
		{"key": "LMB", "name": "Attack"}, {"key": "V", "name": "Heavy"}, {"key": "RMB", "name": "Block"},
		{"key": "Q", "name": "-"}, {"key": "E", "name": "-"}, {"key": "R", "name": "-"},
	]
	var i: int = 0
	while i < defs.size():
		var slot: Panel = Panel.new()
		slot.position = Vector2(428 + float(i) * 72.0, 648)
		slot.size = Vector2(66, 58)
		slot.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD_DIM))
		var key_label: Label = Theme2.label(defs[i]["key"], Theme2.FONT_TINY, Theme2.GOLD_BRIGHT)
		key_label.position = Vector2(4, 2)
		slot.add_child(key_label)
		var name_label: Label = Theme2.label(defs[i]["name"], Theme2.FONT_TINY, Theme2.TEXT)
		name_label.position = Vector2(2, 20)
		name_label.size = Vector2(62, 16)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(name_label)
		var cd_label: Label = Theme2.label("", Theme2.FONT_SMALL, Color(1.0, 0.6, 0.5))
		cd_label.position = Vector2(2, 36)
		cd_label.size = Vector2(62, 18)
		cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(cd_label)
		add_child(slot)
		hotbar_slots.append({"root": slot, "name_label": name_label, "cd_label": cd_label, "key_label": key_label})
		i += 1
	# potion slots
	var keys: Array = ["1", "2", "3"]
	var names: Array = ["HP", "MP", "Food"]
	var j: int = 0
	while j < 3:
		var p: Panel = Panel.new()
		p.position = Vector2(872 + float(j) * 52.0, 648)
		p.size = Vector2(48, 58)
		p.add_theme_stylebox_override("panel", Theme2.panel_box(2, Theme2.PANEL_TIER2, Theme2.GOLD_DIM))
		var kl: Label = Theme2.label(keys[j], Theme2.FONT_TINY, Theme2.GOLD_BRIGHT)
		kl.position = Vector2(4, 2)
		p.add_child(kl)
		var nl: Label = Theme2.label(names[j], Theme2.FONT_TINY, Theme2.TEXT_DIM)
		nl.position = Vector2(2, 18)
		nl.size = Vector2(44, 16)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(nl)
		var cl: Label = Theme2.label("0", Theme2.FONT_SMALL, Theme2.TEXT)
		cl.position = Vector2(2, 36)
		cl.size = Vector2(44, 18)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(cl)
		add_child(p)
		potion_labels.append(cl)
		j += 1

# ---------------------------------------------------------------------------
func _process(_delta: float) -> void:
	if not visible:
		return
	var player = Game.player
	if player == null or not is_instance_valid(player) or player.stats.is_empty():
		return
	Theme2.set_bar(hp_bar, player.hp / maxf(player.stats["max_hp"], 0.01), "%d / %d" % [int(player.hp), int(player.stats["max_hp"])])
	Theme2.set_bar(mp_bar, player.mp / maxf(player.stats["max_mp"], 0.01), "%d / %d" % [int(player.mp), int(player.stats["max_mp"])])
	Theme2.set_bar(stam_bar, player.stam / maxf(player.stats["max_stam"], 0.01), "%d / %d" % [int(player.stam), int(player.stats["max_stam"])])
	var need: int = 1
	if player.level < Data.LEVEL_CAP:
		need = maxi(_xp_need(player.level), 1)
	Theme2.set_bar(xp_bar, float(player.xp) / float(maxi(need, 1)), "XP %d / %d" % [player.xp, need])
	level_label.text = "Lv %d" % player.level
	if Game.inventory != null:
		gold_label.text = "%d gold" % Game.inventory.gold
	clock_label.text = "%s  Day %d" % [Game.minutes_to_clock(), Game.day_count]
	# hotbar ability names + cooldowns (v2: mage slot 3 is the rolled affinity)
	var abilities: Array = player.active_abilities()
	var i: int = 0
	while i < 3:
		var slot: Dictionary = hotbar_slots[3 + i]
		if i < abilities.size():
			var ab_id: String = str(abilities[i])
			var ab: Dictionary = Data.ABILITIES.get(ab_id, {})
			var unlocked: bool = player.ability_unlocked(ab_id)
			slot["name_label"].text = ab.get("name", ab_id) if unlocked else ("Lv%d" % int(ab.get("unlock_level", 1)))
			slot["name_label"].modulate = Color(1, 1, 1) if unlocked else Color(0.5, 0.5, 0.55)
			var cd: float = float(player.cooldowns.get(ab_id, 0.0))
			if ab_id == player.parry_stance_id and player.parry_stance > 0.0:
				slot["cd_label"].text = "READY"
				slot["cd_label"].modulate = Color(0.5, 1.0, 0.6)
			else:
				slot["cd_label"].text = ("%.0f" % ceil(cd)) if cd > 0.05 else ""
				slot["cd_label"].modulate = Color(1, 1, 1)
		i += 1
	# unarmed indicator + 10-slot bag counter
	if player.is_unarmed():
		unarmed_label.text = "FISTS  (X to draw)"
		unarmed_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.55))
	else:
		var weapon_name: String = Data.item_name(Game.inventory.equipped_item("weapon")) if (Game.inventory != null and Game.inventory.equipped_item("weapon") != "") else "weapon"
		unarmed_label.text = "%s  (X to stow)" % weapon_name
		unarmed_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
	if Game.inventory != null:
		bag_label.text = "bag %d/%d" % [Game.inventory.used_slots(), Data.BAG_SLOTS]
	# stance/parry readout rides the buff line
	if player.parry_stance > 0.0:
		buff_label.text = "PARRY STANCE %.1fs  " % player.parry_stance + buff_label.text
	if Game.inventory != null:
		potion_labels[0].text = str(Game.inventory.count_of("potion_health_s") + Game.inventory.count_of("potion_health_m"))
		potion_labels[1].text = str(Game.inventory.count_of("potion_mana_s") + Game.inventory.count_of("potion_mana_m"))
		potion_labels[2].text = str(Game.inventory.count_of("food_bread") + Game.inventory.count_of("food_fish"))
	# attack slot label flips with fists vs weapon
	hotbar_slots[0]["name_label"].text = "Fists" if player.is_unarmed() else "Attack"
	# buffs
	var buff_texts: Array = []
	for buff_name in player.buffs:
		var b: Dictionary = player.buffs[buff_name]
		buff_texts.append("%s %.0fs" % [buff_name.replace("_", " "), float(b["time"])])
	buff_label.text = "  ".join(buff_texts)
	# tracker
	_refresh_tracker()
	# prompt
	prompt_label.text = ("[F] " + player.current_prompt()) if player.current_prompt() != "" else ""
	# damage flash
	if _last_hp >= 0.0 and player.hp < _last_hp - 0.5:
		damage_flash.color.a = 0.35
	_last_hp = player.hp
	damage_flash.color.a = maxf(damage_flash.color.a - 0.02, 0.0)
	# boss bar
	_update_boss_bar()
	# minimap
	_update_minimap()

func _xp_need(level: int) -> int:
	var rpg = load("res://scripts/game/rpg.gd")
	return int(rpg.xp_to_next(level))

func _refresh_tracker() -> void:
	if Game.quests == null:
		return
	var lines: Array = Game.quests.tracker_lines()
	var signature: String = ""
	for line in lines:
		signature += str(line["text"]) + ("1" if line["done"] else "0")
	if signature == _tracker_signature:
		return  # nothing changed; skip rebuilding labels (floor-spec budget)
	_tracker_signature = signature
	for child in tracker_box.get_children():
		child.queue_free()
	for line in lines:
		var color: Color = Theme2.GOLD_BRIGHT if line.get("header", false) else (Color(0.55, 0.85, 0.6) if line["done"] else Theme2.TEXT)
		var prefix: String = "" if line.get("header", false) else ("• " if not line["done"] else "√ ")
		var l: Label = Theme2.label(prefix + str(line["text"]), Theme2.FONT_SMALL if not line.get("header", false) else Theme2.FONT_MED, color)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(258, 0)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("outline_size", 4)
		tracker_box.add_child(l)

func _update_boss_bar() -> void:
	var boss: Node = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		if enemy.ai == "boss" and enemy.has_target:
			boss = enemy
			break
	if boss == null:
		boss_bar["root"].visible = false
		boss_name.visible = false
		return
	boss_bar["root"].visible = true
	boss_name.visible = true
	boss_name.text = str(boss.def.get("name", "Boss"))
	Theme2.set_bar(boss_bar, boss.hp / maxf(boss.max_hp, 0.01), "%d / %d" % [int(boss.hp), int(boss.max_hp)])

func _update_minimap() -> void:
	if minimap_view == null or Game.world == null or Game.player == null:
		return
	if minimap_view.map_texture == null:
		minimap_view.map_texture = Game.world.get_map_texture()
	var half: float = Data.WORLD_HALF
	var pp: Vector3 = Game.player.global_position
	minimap_view.player_pos_ratio = Vector2((pp.x + half) / (half * 2.0), (pp.z + half) / (half * 2.0))
	var discovered: Array = Game.world_flags.get("discovered", [])
	var lms: Array = []
	for lm_id in Data.LANDMARK_IDS:
		var lm: Dictionary = Data.LANDMARKS[lm_id]
		var pos: Vector2 = lm["pos"]
		lms.append({"pos": Vector2((pos.x + half) / (half * 2.0), (pos.y + half) / (half * 2.0)), "name": lm["name"], "discovered": discovered.has(lm_id)})
	minimap_view.landmark_ratios = lms
	var enemies: Array = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		if enemy.global_position.distance_to(pp) < 90.0:
			var ep: Vector3 = enemy.global_position
			enemies.append(Vector2((ep.x + half) / (half * 2.0), (ep.z + half) / (half * 2.0)))
	minimap_view.enemy_ratios = enemies
	minimap_view.queue_redraw()

# ---------------------------------------------------------------------------
func show_toast(message: String, color: Color) -> void:
	var l: Label = Theme2.label(message, Theme2.FONT_SMALL, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(350, 0)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	toast_box.add_child(l)
	if toast_box.get_child_count() > 6:
		toast_box.get_child(0).queue_free()
	var tween: Tween = l.create_tween()
	tween.tween_interval(3.4)
	tween.tween_property(l, "modulate:a", 0.0, 0.8)
	tween.tween_callback(func() -> void:
		if is_instance_valid(l):
			l.queue_free())

func show_area_title(area_name: String) -> void:
	area_label.text = area_name
	if _area_tween != null:
		_area_tween.kill()
	area_label.modulate.a = 0.0
	_area_tween = create_tween()
	_area_tween.tween_property(area_label, "modulate:a", 1.0, 0.6)
	_area_tween.tween_interval(2.2)
	_area_tween.tween_property(area_label, "modulate:a", 0.0, 1.0)
