extends Node2D
## Root scene script. Owns the state machine and wires level signals
## to GameState (autoload). Follows godot-signals-groups (parent
## connects, children emit) and godot-autoload-architecture
## (cross-scene state lives in GameState, not here).

const FALL_Y: float = 850.0

@onready var player: Player = $Player
@onready var level_builder: LevelBuilder = $LevelBuilder
@onready var hud: HUD = $HUD


func _ready() -> void:
	# Main + HUD must keep receiving input while the tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	level_builder.build()
	_connect_level_signals()
	player.position = level_builder.spawn_point
	player.hurt.connect(_on_player_hurt)
	player.jumped.connect(_on_player_jumped)
	GameState.state_changed.connect(_on_state_changed)
	hud.start_requested.connect(_on_start_requested)
	if GameState.auto_start:
		GameState.auto_start = false
		_begin_playing()
	else:
		_show_title()


func _process(delta: float) -> void:
	if GameState.state == GameState.State.PLAYING:
		GameState.add_time(delta)
		if player.global_position.y > FALL_Y:
			_lose_life("You fell in a pit!")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		if GameState.state == GameState.State.PLAYING or GameState.state == GameState.State.PAUSED:
			_toggle_pause()
	if event.is_action_pressed("restart_game") and GameState.state != GameState.State.TITLE:
		_restart()


# --- Level wiring (parent connects; children only emit) ---------------------

func _connect_level_signals() -> void:
	for coin in get_tree().get_nodes_in_group("coin"):
		(coin as Coin).collected.connect(_on_coin_collected)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		(enemy as Enemy).stomped.connect(_on_enemy_stomped)
		(enemy as Enemy).hurt_player.connect(_on_enemy_hurt_player)
	for goal in get_tree().get_nodes_in_group("goal"):
		(goal as Goal).reached.connect(_on_goal_reached)


func _on_coin_collected(value: int) -> void:
	if GameState.state != GameState.State.PLAYING:
		return
	GameState.add_score(value)
	AudioManager.play("coin")


func _on_enemy_stomped(_enemy: Enemy) -> void:
	if GameState.state != GameState.State.PLAYING:
		return
	GameState.add_score(GameState.STOMP_SCORE)
	AudioManager.play("stomp")


func _on_enemy_hurt_player(enemy: Enemy) -> void:
	player.take_damage(enemy.global_position)


func _on_player_hurt() -> void:
	if GameState.state != GameState.State.PLAYING:
		return
	AudioManager.play("hurt")
	_lose_life("Ouch! An enemy got you.")


func _on_goal_reached(_goal: Goal) -> void:
	if GameState.state != GameState.State.PLAYING:
		return
	GameState.set_state(GameState.State.WIN)
	AudioManager.play("win")
	GameState.save_best_if_needed()
	hud.show_message(
		"You Win! 🎉",
		"Score: %d\nTime: %s\nBest: %d pts in %s" % [
			GameState.score, hud.format_time(GameState.elapsed),
			GameState.best_score, hud.format_time(GameState.best_time)],
		"Play Again"
	)


# --- State changes ----------------------------------------------------------

func _show_title() -> void:
	GameState.set_state(GameState.State.TITLE)
	get_tree().paused = false
	hud.show_message(
		"Kano Dash",
		"A tiny Godot 4 starter platformer.\nRun with A/D or arrows, jump with Space.\nStomp slimes, grab coins, reach the flag!\n\nR = restart, Esc = pause",
		"Start Game"
	)


func _on_start_requested() -> void:
	AudioManager.play("click")
	if GameState.state == GameState.State.TITLE or GameState.state == GameState.State.WIN or GameState.state == GameState.State.GAME_OVER:
		_restart()


func _restart() -> void:
	# Autoloads survive reloads, so the flag + best score persist.
	# LevelBuilder rebuilds coins/enemies on the fresh scene.
	get_tree().paused = false
	GameState.auto_start = true
	get_tree().reload_current_scene()


func _begin_playing() -> void:
	GameState.reset_run()
	GameState.set_state(GameState.State.PLAYING)
	hud.hide_message()
	hud.show_pause(false)


func _toggle_pause() -> void:
	if GameState.state == GameState.State.PLAYING:
		GameState.set_state(GameState.State.PAUSED)
		get_tree().paused = true
		hud.show_pause(true)
	elif GameState.state == GameState.State.PAUSED:
		GameState.set_state(GameState.State.PLAYING)
		get_tree().paused = false
		hud.show_pause(false)


func _lose_life(reason: String) -> void:
	if GameState.lose_life():
		GameState.set_state(GameState.State.GAME_OVER)
		AudioManager.play("hurt")
		GameState.save_best_if_needed()
		hud.show_message(
			"Game Over",
			"%s\n\nScore: %d\nTime: %s" % [reason, GameState.score, hud.format_time(GameState.elapsed)],
			"Try Again"
		)
	else:
		# Respawn at the start of the level with a moment of safety.
		player.respawn(level_builder.spawn_point)


func _on_player_jumped() -> void:
	AudioManager.play("jump")


func _on_state_changed(state: int) -> void:
	# Main receives pause input, but gameplay children must not inherit ALWAYS.
	player.set_physics_process(state == GameState.State.PLAYING)
	level_builder.process_mode = Node.PROCESS_MODE_PAUSABLE if state == GameState.State.PLAYING or state == GameState.State.PAUSED else Node.PROCESS_MODE_DISABLED
	if state == GameState.State.PLAYING:
		AudioManager.play_music()
	elif state != GameState.State.PAUSED:
		AudioManager.stop_music()
