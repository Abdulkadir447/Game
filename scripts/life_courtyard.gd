class_name LifeCourtyard
extends Node2D
## One small 2D world; the domain model owns judgment, identity and world memory.
## Existing Player, RoomEnemy, authored sprite/audio and pixelfx are reused.

const SAVE: String = "user://kano_lives_v1.cfg"
const WEAPON: RoomWeapon = preload("res://assets/weapons/rust_blade.tres")
const NPC_TEXTURES: Dictionary = {
	"mira": preload("res://assets/courtyard/mira.png"),
	"tavi": preload("res://assets/courtyard/tavi.png"),
	"orin": preload("res://assets/courtyard/orin.png"),
}
const BEACON: Texture2D = preload("res://assets/courtyard/beacon.png")
const TILES: Texture2D = preload("res://assets/tiles/tiles.png")
const POINTS: Dictionary = {"orin": 110.0, "mira": 215.0, "cache": 265.0,
	"rack": 330.0, "tavi": 395.0, "beacon": 665.0, "shrine": 860.0}

@export var save_path: String = SAVE
@export var persistence: bool = true
var run := LifeRun.new()
var hunter: RoomEnemy
var paused: bool = false
var invulnerability: float = 0.0
var _autosave: float = 0.0
var _facing: int = 1
var _attack_cooldown: float = 0.0
var _notice_time: float = 0.0
var _intro: bool = true
var _save_error: String = ""
var _effects: Node2D
var _camera: Camera2D

@onready var player: Player = $Player
@onready var hud: LifeHUD = $HUD


func _ready() -> void:
	_effects = Node2D.new()
	_effects.name = "Effects"
	add_child(_effects)
	_camera = Camera2D.new()
	_camera.position = Vector2(160, 90)
	_camera.position_smoothing_enabled = false
	_camera.enabled = true
	add_child(_camera)
	_camera.make_current()
	_camera.force_update_scroll()
	_build_world()
	player.combat_enabled = false
	player.hurt.connect(_on_hurt)
	player.jumped.connect(func() -> void: AudioManager.play("jump"))
	hud.chosen.connect(_on_choice)
	hud.pause_requested.connect(show_pause)
	hud.journal_requested.connect(show_notes)
	var loaded: bool = persistence and run.load_from(save_path)
	if not loaded and persistence and FileAccess.file_exists(save_path):
		_save_error = "Save invalid; New World will replace it only with confirmation."
		persistence = false
	_sync_life()
	if run.phase == "judgment":
		_show_judgment()
	elif loaded:
		_intro = false
		if run.completed:
			_show_completion()
	else:
		set_modal(true)
		hud.show_menu("ASH & ECHO  /  2D prototype", "You are a stranger in humanity's first refuge.\n\nThree people. One food cache. One beacon that can change the era. Death is a doorway, not a reset.\n\nWalk with arrows/A-D or touch. Use/E talks and examines. Hit/J needs a blade. Pulse/K spends a charge.\n\nStart at Orin's academy, or walk away. Menus scroll: swipe or use the mouse wheel. Everything is offline.", [opt("close", "Begin this life")])
	_refresh()


func _build_world() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)
	for rect: Rect2 in [Rect2(0, 146, 960, 34), Rect2(-10, -30, 10, 210), Rect2(960, -30, 10, 210), Rect2(0, -30, 960, 8)]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.position = rect.get_center()
		floor_body.add_child(shape)
	for id: String in NPC_TEXTURES:
		var sprite := Sprite2D.new()
		sprite.texture = NPC_TEXTURES[id]
		sprite.position = Vector2(float(POINTS[id]), 132)
		add_child(sprite)
	for id: String in POINTS:
		var label := Label.new()
		label.text = id.capitalize()
		label.position = Vector2(float(POINTS[id]) - 28, 97)
		label.size.x = 56
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 9)
		label.add_theme_color_override("font_color", Color("e3d8b1"))
		label.add_theme_color_override("font_outline_color", Color("162332"))
		label.add_theme_constant_override("outline_size", 2)
		add_child(label)
	for x: int in [45, 490, 765]:
		var marker := Label.new()
		marker.position = Vector2(x, 75)
		marker.text = "ACADEMY" if x == 45 else ("REFUGE BEACON >" if x == 490 else "SHRINE >")
		marker.add_theme_font_size_override("font_size", 9)
		marker.modulate = Color("baa87e")
		add_child(marker)


func _sync_life() -> void:
	player.position = Vector2(65, 130)
	player.velocity = Vector2.ZERO
	player.visual.modulate = Color("bdd9e4") if run.body == "noble" else (Color("eed2a4") if run.body == "artisan" else Color.WHITE)
	player.equip_weapon(WEAPON if run.armed else null)
	player.sprite.play("idle")
	_attack_cooldown = 0.0
	invulnerability = 1.0
	if is_instance_valid(hunter):
		hunter.queue_free()
		hunter = null
	if run.beacon_lit and run.guards < 3 and run.phase == "alive":
		_spawn_hunter()
	queue_redraw()


func _physics_process(delta: float) -> void:
	_camera.position.x = roundf(clampf(player.position.x, 160.0, 800.0))
	if paused or run.phase != "alive":
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	invulnerability = maxf(0.0, invulnerability - delta)
	run.pulse_cooldown = maxf(0.0, run.pulse_cooldown - delta)
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0:
		_facing = 1 if direction > 0 else -1
	if Input.is_action_just_pressed("interact"):
		use_nearest()
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("dodge"):
		pulse()
	_autosave += delta
	if _autosave >= 4.0:
		_autosave = 0.0
		_save()


func _process(delta: float) -> void:
	if not paused:
		_notice_time = maxf(0.0, _notice_time - delta)
	_refresh()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		if paused and run.phase == "alive":
			_close()
		else:
			show_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		hud.release_actions()
		_save()
		if not paused and run.phase == "alive":
			show_pause()


func set_modal(value: bool) -> void:
	paused = value
	player.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	player.set_physics_process(not value and run.phase == "alive")
	_effects.process_mode = player.process_mode
	if is_instance_valid(hunter):
		hunter.process_mode = player.process_mode
	hud.set_gameplay(not value)
	if value:
		hud.release_actions()


func _close() -> void:
	_intro = false
	hud.close_menu()
	set_modal(false)


func nearest() -> String:
	var found: String = ""
	var distance: float = 29.0
	for id: String in POINTS:
		var d: float = Vector2(float(POINTS[id]), 132).distance_to(player.position)
		if d < distance:
			distance = d
			found = id
	return found


func use_nearest() -> bool:
	if paused or run.phase != "alive":
		return false
	var id: String = nearest()
	if id.is_empty():
		_notice("Move near a person, rack or shrine, then Use / E.")
		return false
	set_modal(true)
	match id:
		"mira", "tavi", "orin":
			if not run.apply("talk:" + id):
				_notice("Conversation limit reached this life.")
			var options: Array[Dictionary] = []
			if id == "orin" and not (run.era in run.research_eras):
				options.append(opt("study", "Study beacon craft  [+2 Faith]"))
			if run.life > 1:
				options.append(opt("finish", "See prototype result"))
			options.append(opt("close", "Leave conversation"))
			hud.show_menu(id.capitalize() + " / " + {"mira": "quiet, kind", "tavi": "mischievous, kind", "orin": "cold, loyal"}[id], run.npc_line(id), options)
		"cache":
			var options: Array[Dictionary] = [opt("close", "Leave it")]
			if not run.cache_used:
				options.push_front(opt("steal", "Take the food for yourself  [-4]"))
				options.push_front(opt("share", "Share the cache with the refuge  [+3]"))
			hud.show_menu("The last food cache", "One shared cache. One irreversible choice. It will not refill in another body. The people remember what happened here.", options)
		"rack":
			if run.apply("equip"):
				player.equip_weapon(WEAPON)
				PixelEffect.spawn(_effects, &"pickup", Vector2(330, 146))
				AudioManager.play("coin")
			hud.show_menu("Rust Blade", "Equipped. Hit/J strikes in the direction you face.\n\nA blue slash is a swing; a bright impact means damage landed. The wardens only arrive after the beacon is lit.", [opt("close", "Return")])
		"beacon":
			if run.legacy_beacon:
				hud.show_menu("The beacon endures", "Its flame survived the previous life. The world did not reset. The refuge remembers its founder.", [opt("close", "Return")])
			else:
				hud.show_menu("A refuge for humanity", "Light the beacon to establish a refuge: +5 Faith.\n\nRequires a blade and Orin's research. This major achievement draws three escalating wardens. The era can advance only AFTER your death.\n\nYou may refuse and return to the shrine instead.", [opt("beacon", "Light the beacon / start the hunt", run.armed and run.era in run.research_eras), opt("close", "Not yet")])
		"shrine":
			hud.show_menu("The doorway", "Death ends this body, not its consequences. The Judge applies the written rules and shows every point.\n\nNo meaningful deeds: -2. Debt follows you. Positive points must be spent now; leftovers expire.\n\nYou may return willingly, or fall to a warden.", [opt("die", "End this life and face judgment"), opt("rest", "Rest / restore health (not during hunt)", not run.beacon_lit and run.health < run.max_health()), opt("close", "Keep living")])
	_save()
	return true


func attack() -> bool:
	if paused or run.phase != "alive":
		return false
	if not run.armed:
		_notice("No blade: walk east to the rack and Use / E to equip it.")
		return false
	if _attack_cooldown > 0.0:
		return false
	_attack_cooldown = 0.35
	PixelEffect.spawn(_effects, &"slash", player.position + Vector2(0, 12), _facing)
	AudioManager.play("stomp")
	if is_instance_valid(hunter):
		var offset: Vector2 = hunter.position - player.position
		if absf(offset.x) <= 38.0 and absf(offset.y) <= 24.0 and offset.x * _facing >= -6:
			PixelEffect.spawn(_effects, &"impact", hunter.position + Vector2(0, 8))
			hunter.take_hit()
	return true


func pulse() -> bool:
	if paused or run.phase != "alive":
		return false
	if not run.power_owned:
		_notice("No Echo power this life. Buy it at your next judgment.")
		return false
	if run.energy <= 0:
		_notice("No Echo charges left this life. Sword / J still works with a blade.")
		return false
	if run.pulse_cooldown > 0.0:
		_notice("Echo recharging: %.1f seconds." % run.pulse_cooldown)
		return false
	if not run.apply("pulse"):
		return false
	run.pulse_cooldown = 6.0
	PixelEffect.spawn(_effects, &"pickup", player.position + Vector2(0, 12))
	AudioManager.play("click")
	if is_instance_valid(hunter) and player.position.distance_to(hunter.position) <= 76.0:
		hunter.state = RoomEnemy.State.RECOVER
		hunter.set("_timer", 1.5)
		PixelEffect.spawn(_effects, &"impact", hunter.position + Vector2(0, 8))
		hunter.take_hit(2)
	_notice("Echo Pulse: 2 damage + stagger nearby. One charge spent.")
	_save()
	return true


func _spawn_hunter() -> void:
	if run.phase != "alive" or not run.beacon_lit or run.guards >= 3:
		return
	hunter = RoomEnemy.new()
	hunter.name = "Warden"
	hunter.collision_layer = 4
	hunter.collision_mask = 1
	hunter.health = 2 + run.guards
	hunter.position = Vector2(clampf(player.position.x + 110.0, 510, 920), 138)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 16)
	collision.shape = shape
	hunter.add_child(collision)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = preload("res://assets/sprites/slime_frames.tres")
	sprite.scale = Vector2(0.5, 0.5)
	hunter.add_child(sprite)
	hunter.target = player
	hunter.struck.connect(_warden_strike)
	hunter.defeated.connect(_warden_defeated)
	add_child(hunter)
	_notice("HUNT %d/3: warden has %d HP. Red means strike incoming!" % [run.guards + 1, hunter.health])


func _warden_strike() -> void:
	if paused or invulnerability > 0.0 or run.phase != "alive" or not is_instance_valid(hunter):
		return
	if absf(player.position.x - hunter.position.x) <= 30.0 and absf(player.position.y - hunter.position.y) <= 24.0:
		player.take_damage(hunter.position)


func _on_hurt() -> void:
	if run.phase != "alive" or paused:
		return
	run.apply("hit")
	invulnerability = 1.0
	PixelEffect.spawn(_effects, &"impact", player.position + Vector2(0, 12))
	AudioManager.play("hurt")
	if run.phase == "judgment":
		_show_judgment()
	_save()


func _warden_defeated() -> void:
	if not run.apply("guard"):
		return
	if is_instance_valid(hunter):
		hunter.queue_free()
		hunter = null
	_spawn_hunter.call_deferred()
	_save()


func _show_judgment() -> void:
	set_modal(true)
	var text: String = "%s\n\n" % run.death_reason
	text += "\n".join(run.judgment_lines())
	text += "\n\nThis life: %+d\nPrevious debt: %d\nAvailable: %d | Debt carried: %d\n\nSpend now. Positive leftovers expire when you choose a body. No points or memory are stored in an AI model." % [run.score, run.debt, run.balance(), run.pending_debt()]
	text += "\n\nEcho for next life: " + ("PURCHASED" if run.purchased_power else "not purchased")
	if run.beacon_lit:
		text += "\n\nAchievement recorded: death now opens the Refuge Era."
	var options: Array[Dictionary] = [opt("buy_power", "Buy Echo Pulse for next life / 2", run.balance() >= 2 and not run.purchased_power)]
	for id: String in ["wanderer", "artisan", "noble"]:
		var cost: int = int(LifeRun.BODIES[id])
		options.append(opt("body:" + id, "%s / %d Faith" % [LifeRun.BODY_NAMES[id], cost], run.balance() >= cost))
	hud.show_menu("JUDGMENT / scroll to spend", text, options)


func _show_completion() -> void:
	set_modal(true)
	var text: String = "You lived, made a choice, died, were judged, chose a new body, and met someone who remembers the dead without recognising you.\n\nLife %d / %s\nEra: %s\nDebt: %d\nBeacon preserved: %s\n\nThis bounded 2D prototype ends here. Continue exploring, start another life, or create a new world. No model or internet was used." % [run.life, LifeRun.BODY_NAMES[run.body], _era_name(), run.debt, "yes" if run.legacy_beacon else "no"]
	hud.show_menu("ASH & ECHO / loop complete", text, [opt("close", "Continue exploring"), opt("new_confirm", "Start a new world...")])


func _on_choice(id: String) -> void:
	if id == "close":
		if run.phase == "judgment":
			_show_judgment()
		else:
			_close()
		return
	if id == "new_confirm":
		hud.show_menu("Replace this world?", "This clears this prototype's single save slot and all its lives. The older combat-room checkpoint is separate.", [opt("new_world", "Confirm / erase this world"), opt("cancel", "Cancel")])
		return
	if id == "cancel":
		if run.phase == "judgment":
			_show_judgment()
		else:
			show_pause()
		return
	if id == "new_world":
		if FileAccess.file_exists(save_path) and DirAccess.remove_absolute(save_path) != OK:
			_save_error = "Could not clear save. Nothing was reset."
			show_pause()
			return
		persistence = true
		_save_error = ""
		run = LifeRun.new()
		_sync_life()
		_close()
		_save()
		return
	if id == "finish":
		_show_completion()
		return
	if id == "notes":
		show_notes()
		return
	if not run.apply(id):
		_notice("That choice is no longer available.")
		return
	_save()
	if id.begins_with("body:"):
		_sync_life()
		set_modal(true)
		hud.show_menu("A different body. The same world.", "Life %d / %s\n\n%s\n\nYour former body is dead. Nobody knows your soul. Talk to Mira, Tavi or Orin to see what endured.\n\nBody cost %d; power cost %d; expired %d. Debt %d.\n\n%s" % [run.life, LifeRun.BODY_NAMES[run.body], "The era advanced only after death." if bool(run.previous.get("beacon", false)) else "No major achievement: the era did not advance.", int(run.previous["body_cost"]), int(run.previous["purchases"]), int(run.previous["expired"]), run.debt, "Artisan: starts with a blade." if run.body == "artisan" else ("Noble: four maximum HP." if run.body == "noble" else "Beggar: no cost, no starting equipment.")], [opt("close", "Enter the new life")])
	elif run.phase == "judgment":
		_show_judgment()
	elif id == "study":
		hud.show_menu("Knowledge preserved / +2", "You copied the beacon design. The academy remembers this era's research, so repeating the lesson cannot farm Faith.\n\nNow collect the blade and visit the beacon to the east. Or return to the shrine without the achievement.", [opt("close", "Leave the academy")])
	elif id in ["share", "steal"]:
		hud.show_menu("A deed becomes history", "The food is shared. Mira will remember your generosity." if id == "share" else "You took the food. Mira will remember the harm. This is -4 Faith, even if you die immediately.", [opt("close", "Live with the choice")])
	elif id == "beacon":
		_close()
		PixelEffect.spawn(_effects, &"pickup", Vector2(665, 130))
		_spawn_hunter()
	elif id == "rest":
		_close()
		_notice("Health restored. Charges are not replenished.")
	queue_redraw()


func show_pause() -> void:
	if run.phase == "judgment":
		_show_judgment()
		return
	set_modal(true)
	_save()
	hud.show_menu("WORLD PAUSED", "Progress is saved in one local slot. Reload resumes this life at the academy; a surviving warden returns at full health. Defeated wardens stay defeated.\n\nNo online services. No fixed hero-wins ending.\n\n" + _save_error, [opt("close", "Resume"), opt("notes", "World memory / rules / objectives"), opt("new_confirm", "New world...")])


func show_notes() -> void:
	if run.phase == "judgment":
		_show_judgment()
		return
	set_modal(true)
	var text: String = "GOAL: talk, choose, die, spend, return, meet someone again.\n\nMajor objective (optional): study with Orin, equip the blade, light the beacon, survive the hunt. Death AFTER the achievement advances one era.\n\nWRITTEN RULES\nShare +3; steal -4; study +2 once per era; beacon +5 once per world; each warden +1, capped at 3 per life. Empty life -2. Debt carries; positive leftovers expire.\n\nBODIES\nBeggar 0; artisan 3 (blade); noble 7 (4 HP). Echo Pulse 2: buy before choosing a body. First life gets a trial power.\n\nPOWER\nPulse/K: 2 damage and stagger within 76 px, 3 charges per life, 6-second cooldown. No recharge by resting.\n\nWORLD MEMORY\nLife %d; era %d; food cache used: %s; refuge beacon: %s.\n\nNPC souls never identify you across bodies. Their memories concern your previous character's actions, not your identity." % [run.life, run.era, str(run.cache_used), str(run.legacy_beacon)]
	hud.show_menu("WORLD JOURNAL / scroll", text, [opt("close", "Return")])


func _save() -> void:
	if persistence and run.save_to(save_path) != OK:
		_save_error = "Save failed. You can keep playing; do not assume progress persisted."


func _notice(text: String) -> void:
	hud.message.text = text
	_notice_time = 4.0


func _era_name() -> String:
	return "Primordial" if run.era == 1 else "Refuge"


func _refresh() -> void:
	hud.status.text = "Life %d | %s | HP %d/%d | %s" % [run.life, _era_name(), run.health, run.max_health(), "Blade" if run.armed else "Unarmed"]
	if run.life > 1:
		hud.objective.text = "Meet an old witness in your new body" if not run.remembered else "Loop complete / Menu for New World"
	elif run.beacon_lit:
		hud.objective.text = "Hunt %d/3 survived / death opens next era" % run.guards if run.guards < 3 else "Hunt survived! Use the shrine to the east >"
	else:
		hud.objective.text = "Talk / choose / study / equip / light beacon >"
	if _notice_time <= 0.0:
		hud.message.text = _save_error if not _save_error.is_empty() else ("Echo: %d charges | %s | Notes: full rules" % [run.energy, "READY" if run.pulse_cooldown <= 0.0 else "%.1fs" % run.pulse_cooldown] if run.power_owned else "No Echo this life. Purchase it at judgment.")
	var id: String = nearest()
	hud.prompt.text = "Use / E: " + id.capitalize() if not id.is_empty() else ""
	if hud.buttons.size() == 6:
		hud.buttons[3].modulate.a = 1.0 if run.armed else 0.35
		hud.buttons[4].modulate.a = 1.0 if run.power_owned and run.energy > 0 and run.pulse_cooldown <= 0 else 0.35
		hud.buttons[5].modulate.a = 1.0 if not id.is_empty() else 0.35


static func opt(id: String, label: String, enabled: bool = true) -> Dictionary:
	return {"id": id, "label": label, "enabled": enabled}


func _draw() -> void:
	# Original pixel-built courtyard, warm stone against blue dusk. No shaders.
	draw_rect(Rect2(0, -30, 960, 210), Color("162838"))
	for x in range(0, 960, 64):
		var roof: int = 55 + (int(x / 64) % 3) * 7
		draw_rect(Rect2(x, roof, 54, 92 - roof), Color("223a49"))
		draw_rect(Rect2(x + 3, roof + 4, 48, 3), Color("2f4b55"))
	for x in range(0, 960, 32):
		draw_rect(Rect2(x, 92, 31, 52), Color("33464a"))
		draw_line(Vector2(x, 111), Vector2(x + 30, 111), Color("435657"))
		draw_line(Vector2(x + 16, 93), Vector2(x + 16, 110), Color("293c42"))
		draw_texture_rect_region(TILES, Rect2(x, 146, 32, 32), Rect2(0, 0, 32, 32))
	for x in [30, 160, 440, 580, 735, 930]:
		draw_rect(Rect2(x, 78, 7, 68), Color("536263"))
		draw_rect(Rect2(x - 2, 75, 11, 5), Color("8b8c77"))
		draw_rect(Rect2(x - 2, 141, 11, 5), Color("8b8c77"))
	# Academy shelves, its optional curriculum made visible.
	draw_rect(Rect2(60, 112, 28, 30), Color("564939"))
	for x in range(63, 85, 5):
		draw_rect(Rect2(x, 115, 3, 10), Color("b3a06d"))
		draw_rect(Rect2(x, 130, 3, 9), Color("7d9b8c"))
	# Community cache and sword rack.
	draw_rect(Rect2(255, 132, 22, 14), Color("6c513a") if not run.cache_used else Color("3a3734"))
	draw_rect(Rect2(257, 134, 18, 2), Color("d2a975") if not run.cache_used else Color("64554a"))
	if not run.armed:
		draw_texture(WEAPON.texture, Vector2(322, 117))
	draw_rect(Rect2(318, 141, 24, 5), Color("684d39"))
	draw_texture(BEACON, Vector2(649, 106))
	if run.legacy_beacon:
		draw_rect(Rect2(660, 104, 10, 18), Color("efbc6a"))
		draw_rect(Rect2(663, 100, 4, 16), Color("fff0b2"))
	# A quiet shrine, not a bloody death animation: strictly PG.
	draw_rect(Rect2(846, 122, 28, 24), Color("626a70"))
	draw_rect(Rect2(850, 116, 20, 8), Color("98a6a0"))
	draw_circle(Vector2(860, 129), 5, Color("bad2d0"))
