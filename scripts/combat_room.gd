class_name CombatRoom
extends Node2D
## One room, existing movement/art, one enemy, and a post-fight authored reaction.

const CHECKPOINT: String = "user://kano_room_checkpoint.cfg"

@export var persist_progress: bool = true

var health: int = 3
var paused: bool = false
var _slash_time: float = 0.0
var _slash_direction: int = 1
var _tint: Color = Color(0.10, 0.16, 0.22)

@onready var player: Player = $Player
@onready var enemy: RoomEnemy = $Enemy
@onready var director: RoomDirector = $Director
@onready var hud: RoomHUD = $HUD
@onready var gate: CollisionShape2D = $Gate/Shape


func _ready() -> void:
	var terrain := TileMapLayer.new()
	terrain.name = "Terrain"
	terrain.tile_set = preload("res://assets/tiles/world_tileset.tres")
	terrain.position = Vector2(0, 144)
	terrain.navigation_enabled = false
	add_child(terrain)
	for x in range(10):
		terrain.set_cell(Vector2i(x, 0), 0, Vector2i.ZERO)
	enemy.target = player
	player.attacked.connect(_on_attack)
	player.dodged.connect(_on_dodge)
	player.hurt.connect(_on_hurt)
	player.jumped.connect(_on_jump)
	enemy.struck.connect(_on_strike)
	enemy.defeated.connect(_on_defeat)
	hud.pause_requested.connect(toggle_pause)
	hud.retry_requested.connect(retry)
	if persist_progress and director.load_checkpoint(CHECKPOINT):
		health = maxi(1, 3 - director.hits)
		_apply_aftermath(director.selected_fragment())
	hud.show_status(health, enemy.health, player.dodge_cooldown)


func _process(delta: float) -> void:
	_slash_time = maxf(0.0, _slash_time - delta)
	hud.show_status(health, enemy.health, player.dodge_cooldown)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		toggle_pause()
	elif event.is_action_pressed("restart_game"):
		retry()


func toggle_pause() -> void:
	paused = not paused
	# Freeze only gameplay, keeping menu processing and rendering available.
	player.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	enemy.process_mode = player.process_mode
	hud.set_playable(not paused and director.state == RoomDirector.State.FIGHT)
	hud.show_paused(paused)
	AudioManager.get_node("MusicPlayer").set("stream_paused", paused)


func retry() -> void:
	hud.release_actions()
	if persist_progress and FileAccess.file_exists(CHECKPOINT):
		var error: Error = DirAccess.remove_absolute(CHECKPOINT)
		if error != OK:
			hud.show_story("Could not reset checkpoint. Please retry.")
			return
	get_tree().reload_current_scene()


func _on_jump() -> void:
	AudioManager.play("jump")


func _on_dodge() -> void:
	director.dodges += 1
	AudioManager.play("click")


func _on_attack(direction: int) -> void:
	if director.state != RoomDirector.State.FIGHT:
		return
	_slash_time = 0.12
	_slash_direction = direction
	AudioManager.play("stomp")
	# A single-enemy room needs no permanent overlap area or per-frame query.
	var offset: Vector2 = enemy.position - player.position
	if offset.x * float(direction) >= -6.0 and absf(offset.x) <= 38.0 and absf(offset.y) <= 22.0:
		enemy.take_hit()


func _on_strike() -> void:
	if director.state != RoomDirector.State.FIGHT:
		return
	if absf(player.position.x - enemy.position.x) < 30.0 and absf(player.position.y - enemy.position.y) < 22.0:
		player.take_damage(enemy.position)


func _on_hurt() -> void:
	director.hits += 1
	health -= 1
	AudioManager.play("hurt")
	if health <= 0:
		director.state = RoomDirector.State.FAILED
		player.set_physics_process(false)
		enemy.set_physics_process(false)
		hud.set_playable(false)
		hud.show_story("The room keeps its silence.\nTap Retry to face the guardian again.")


func _on_defeat() -> void:
	var fragment: RoomFragment = director.resolve_fight()
	if fragment == null:
		return
	_apply_aftermath(fragment)
	AudioManager.play("win")
	if persist_progress and director.save_checkpoint(CHECKPOINT) != OK:
		hud.show_story(fragment.text + "\nCheckpoint could not be saved.")


func _apply_aftermath(fragment: RoomFragment) -> void:
	enemy.state = RoomEnemy.State.DEAD
	enemy.health = 0
	enemy.hide()
	enemy.set_physics_process(false)
	player.set_physics_process(false)
	player.sprite.play("idle")
	player.visual.modulate.a = 1.0
	gate.set_deferred("disabled", true)
	_tint = fragment.room_tint
	hud.set_playable(false)
	hud.show_story(fragment.text)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 180), _tint)
	# Static authored framing: no scrolling camera or fractional camera movement.
	for x in range(24, 300, 32):
		draw_line(Vector2(x, 36), Vector2(x, 144), Color(0.20, 0.27, 0.29))
	draw_rect(Rect2(0, 0, 8, 144), Color(0.30, 0.33, 0.36))
	draw_rect(Rect2(312, 0, 8, 144), Color(0.30, 0.33, 0.36))
	if not is_instance_valid(director):
		return
	var gate_color: Color = Color(0.94, 0.65, 0.25) if director.state == RoomDirector.State.AFTERMATH else Color(0.42, 0.30, 0.24)
	draw_rect(Rect2(284, 80, 8, 64), gate_color, director.state != RoomDirector.State.AFTERMATH, 2.0)
	if _slash_time > 0.0:
		var origin: Vector2 = player.position.round() + Vector2(8 if _slash_direction > 0 else -38, -12)
		draw_rect(Rect2(origin, Vector2(30, 24)), Color(1.0, 0.86, 0.40, 0.7))
