extends Node
## GameState autoload (godot-autoload-architecture skill):
## cross-scene state + event bus. Survives scene reloads, so the
## "Play Again" flag and best score live here instead of in Main.
## Access from anywhere as: GameState.score, GameState.add_score(10)

signal score_changed(new_score: int)
signal lives_changed(new_lives: int)
signal time_changed(seconds: float)
signal state_changed(new_state: int)

enum State { TITLE, PLAYING, PAUSED, WIN, GAME_OVER }

const COIN_SCORE: int = 10
const STOMP_SCORE: int = 25
const START_LIVES: int = 3
const SAVE_PATH: String = "user://kano_dash_save.cfg"
const SAVE_SECTION: String = "best"

var state: int = State.TITLE
var score: int = 0
var lives: int = START_LIVES
var elapsed: float = 0.0
var best_score: int = 0
var best_time: float = 0.0
## Set by Main before a scene reload so the new instance skips the title.
var auto_start: bool = false


func _ready() -> void:
	_load_best()


func reset_run() -> void:
	score = 0
	lives = START_LIVES
	elapsed = 0.0
	score_changed.emit(score)
	lives_changed.emit(lives)
	time_changed.emit(elapsed)


func set_state(new_state: int) -> void:
	state = new_state
	state_changed.emit(state)


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func add_time(delta: float) -> void:
	elapsed += delta
	time_changed.emit(elapsed)


func lose_life() -> bool:
	## Returns true if the run is over (no lives left).
	lives -= 1
	lives_changed.emit(lives)
	return lives <= 0


func save_best_if_needed() -> void:
	if score > best_score:
		best_score = score
		best_time = elapsed
		var config := ConfigFile.new()
		config.set_value(SAVE_SECTION, "score", best_score)
		config.set_value(SAVE_SECTION, "time", best_time)
		config.save(SAVE_PATH)


func _load_best() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value(SAVE_SECTION, "score", 0))
		best_time = float(config.get_value(SAVE_SECTION, "time", 0.0))
