class_name CombatRoom
extends Node2D
## One playable loop: equip -> fight -> authored aftermath -> interact at exit.

const CHECKPOINT: String = "user://kano_room_checkpoint.cfg"

@export var persist_progress: bool = true
@export var checkpoint_path: String = CHECKPOINT

var health: int = 3
var paused: bool = false
var _notice: String = ""
var _notice_time: float = 0.0
var _story: String = "The guardian waits. Take the blade from the rack."
var _tint: Color = Color(0.10, 0.16, 0.22)
var _points: Array[RoomInteractable] = []
var _effects: Node2D

@onready var player: Player = $Player
@onready var enemy: RoomEnemy = $Enemy
@onready var director: RoomDirector = $Director
@onready var hud: RoomHUD = $HUD
@onready var gate: CollisionShape2D = $Gate/Shape
@onready var pickup: RoomInteractable = $BladePickup
@onready var inscription: RoomInteractable = $Inscription
@onready var exit_point: RoomInteractable = $Exit


func _ready() -> void:
	_effects = Node2D.new()
	_effects.name = "Effects"
	add_child(_effects)
	var terrain := TileMapLayer.new()
	terrain.name = "Terrain"
	terrain.tile_set = preload("res://assets/tiles/world_tileset.tres")
	terrain.position = Vector2(0, 144)
	terrain.navigation_enabled = false
	add_child(terrain)
	for x in range(10):
		terrain.set_cell(Vector2i(x, 0), 0, Vector2i.ZERO)
	_points = [pickup, inscription, exit_point]
	for point: RoomInteractable in _points:
		point.used.connect(_on_point_used)
	exit_point.available = false
	exit_point.queue_redraw()
	enemy.target = player
	player.attacked.connect(_on_attack)
	player.dodged.connect(_on_dodge)
	player.hurt.connect(_on_hurt)
	player.jumped.connect(_on_jump)
	enemy.struck.connect(_on_strike)
	enemy.defeated.connect(_on_defeat)
	hud.pause_requested.connect(toggle_pause)
	hud.retry_requested.connect(retry)
	if persist_progress and director.load_checkpoint(checkpoint_path):
		health = 3 - director.hits
		_apply_aftermath(director.selected_fragment())
		if director.state == RoomDirector.State.COMPLETE:
			_show_complete()
	_sync_controls()
	_refresh_hud()


func _physics_process(_delta: float) -> void:
	if not paused and Input.is_action_just_pressed("interact"):
		interact()


func _process(delta: float) -> void:
	if not paused:
		_notice_time = maxf(0.0, _notice_time - delta)
	_refresh_hud()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		toggle_pause()
	elif event.is_action_pressed("restart_game"):
		retry()


func _is_terminal() -> bool:
	return director.state in [RoomDirector.State.FAILED, RoomDirector.State.COMPLETE]


func _sync_controls() -> void:
	var active: bool = not paused and not _is_terminal()
	player.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	enemy.process_mode = player.process_mode
	_effects.process_mode = player.process_mode
	player.set_physics_process(active)
	player.combat_enabled = director.state == RoomDirector.State.FIGHT
	enemy.set_physics_process(not paused and director.state == RoomDirector.State.FIGHT)
	hud.set_playable(active)
	hud.set_combat_enabled(director.state == RoomDirector.State.FIGHT)
	hud.set_terminal(_is_terminal())


func toggle_pause() -> void:
	if _is_terminal():
		return
	paused = not paused
	_sync_controls()
	hud.show_paused(paused)
	AudioManager.get_node("MusicPlayer").set("stream_paused", paused)


func reset_checkpoint() -> Error:
	if persist_progress and FileAccess.file_exists(checkpoint_path):
		return DirAccess.remove_absolute(checkpoint_path)
	return OK


func retry() -> void:
	hud.release_actions()
	if reset_checkpoint() != OK:
		hud.show_save_error("Could not reset checkpoint. Tap Retry again.")
		return
	AudioManager.get_node("MusicPlayer").set("stream_paused", false)
	get_tree().reload_current_scene()


func nearest_interactable() -> RoomInteractable:
	if paused or _is_terminal():
		return null
	var nearest: RoomInteractable
	var distance: float = INF
	for point: RoomInteractable in _points:
		if point.can_use(player):
			var candidate: float = point.global_position.distance_squared_to(player.global_position)
			if candidate < distance:
				distance = candidate
				nearest = point
	return nearest


func interact() -> bool:
	var point: RoomInteractable = nearest_interactable()
	if point == null:
		return false
	return point.try_use(player)


func _on_point_used(kind: StringName) -> void:
	match kind:
		&"weapon":
			if not director.begin_fight():
				return
			player.equip_weapon(pickup.weapon)
			PixelEffect.spawn(_effects, &"pickup", pickup.position + Vector2(0, 12))
			_story = "Blade equipped. Defeat the guardian!\nRed flash: dodge or jump away."
			AudioManager.play("coin")
			_sync_controls()
		&"inscription":
			_notice = "The stone reads: 'Face your foe.\nWhen anger burns red, slip aside.'"
			_notice_time = 4.0
			AudioManager.play("click")
		&"exit":
			if director.complete_room():
				_show_complete()
				_save_progress()


func _on_jump() -> void:
	AudioManager.play("jump")


func _on_dodge() -> void:
	if director.state == RoomDirector.State.FIGHT:
		director.dodges += 1
	AudioManager.play("click")


func _on_attack(direction: int) -> void:
	if director.state != RoomDirector.State.FIGHT or player.equipped_weapon == null:
		return
	PixelEffect.spawn(_effects, &"slash", player.position + Vector2(0, 12), direction)
	AudioManager.play("stomp")
	var offset: Vector2 = enemy.position - player.position
	var weapon: RoomWeapon = player.equipped_weapon
	if offset.x * float(direction) >= -6.0 and absf(offset.x) <= weapon.reach and absf(offset.y) <= 22.0:
		PixelEffect.spawn(_effects, &"impact", enemy.position + Vector2(0, 8))
		enemy.take_hit(weapon.damage)


func _on_strike() -> void:
	if director.state != RoomDirector.State.FIGHT:
		return
	if absf(player.position.x - enemy.position.x) < 30.0 and absf(player.position.y - enemy.position.y) < 22.0:
		player.take_damage(enemy.position)


func _on_hurt() -> void:
	if director.state != RoomDirector.State.FIGHT:
		return
	director.hits += 1
	health -= 1
	PixelEffect.spawn(_effects, &"impact", player.position + Vector2(0, 12))
	AudioManager.play("hurt")
	if health <= 0:
		director.state = RoomDirector.State.FAILED
		_sync_controls()
		hud.show_result("You fell", "The guardian holds the room.\nTap Play Again for a fresh attempt.")


func _on_defeat() -> void:
	var fragment: RoomFragment = director.resolve_fight()
	if fragment == null:
		return
	_apply_aftermath(fragment)
	AudioManager.play("win")
	_save_progress()


func _apply_aftermath(fragment: RoomFragment) -> void:
	enemy.state = RoomEnemy.State.DEAD
	enemy.health = 0
	enemy.hide()
	enemy.set_physics_process(false)
	player.equip_weapon(pickup.weapon)
	pickup.available = false
	pickup.queue_redraw()
	gate.set_deferred("disabled", true)
	exit_point.available = director.state == RoomDirector.State.AFTERMATH
	exit_point.queue_redraw()
	_tint = fragment.room_tint
	_story = fragment.text
	_notice_time = 0.0
	_sync_controls()


func _show_complete() -> void:
	_sync_controls()
	player.velocity = Vector2.ZERO
	player.sprite.play("idle")
	player.visual.modulate.a = 1.0
	exit_point.available = false
	exit_point.queue_redraw()
	hud.show_result("Room complete", "Rust Blade recovered. Guardian defeated.\nDamage taken: %d   Dodges: %d\nTap Play Again to restart." % [director.hits, director.dodges])


func _save_progress() -> void:
	if persist_progress and director.save_checkpoint(checkpoint_path) != OK:
		hud.show_save_error("Checkpoint failed to save. This run is still playable.")


func _refresh_hud() -> void:
	hud.show_status(health, enemy.health, player.dodge_cooldown)
	hud.show_equipment(player.equipped_weapon.display_name if player.equipped_weapon != null else "None")
	hud.show_story(_notice if _notice_time > 0.0 else _story)
	match director.state:
		RoomDirector.State.PREPARE:
			hud.show_objective("1/3  Take the blade: approach + Use")
		RoomDirector.State.FIGHT:
			hud.show_objective("2/3  Defeat the guardian")
		RoomDirector.State.AFTERMATH:
			hud.show_objective("3/3  Walk to the arch + Use to leave")
		_:
			hud.show_objective("")
	var nearest: RoomInteractable = nearest_interactable()
	for point: RoomInteractable in _points:
		point.set_highlight(point == nearest)
	hud.show_interaction(nearest.prompt if nearest != null else "", nearest != null)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 180), _tint)
	for x in range(24, 300, 32):
		draw_line(Vector2(x, 88), Vector2(x, 144), Color(0.20, 0.27, 0.29))
	draw_rect(Rect2(0, 0, 8, 144), Color(0.30, 0.33, 0.36))
	draw_rect(Rect2(312, 0, 8, 144), Color(0.30, 0.33, 0.36))
	if not is_instance_valid(director):
		return
	var opened: bool = director.state in [RoomDirector.State.AFTERMATH, RoomDirector.State.COMPLETE]
	var gate_color: Color = Color(0.94, 0.65, 0.25) if opened else Color(0.42, 0.30, 0.24)
	if opened:
		draw_rect(Rect2(284, 80, 8, 64), gate_color, false, 2.0)
	else:
		draw_rect(Rect2(284, 80, 8, 64), gate_color)
