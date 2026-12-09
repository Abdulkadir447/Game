extends Area2D
class_name Goal
## The finish flag. Main connects to `reached`.

signal reached(goal: Goal)

var _time: float = 0.0
var _done: bool = false

@onready var flag: Sprite2D = %Sprite


func _ready() -> void:
	add_to_group("goal")
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	# Gentle flag wave.
	flag.scale.x = 1.0 + sin(_time * 5.0) * 0.15



func _on_body_entered(body: Node2D) -> void:
	if _done or not body.is_in_group("player"):
		return
	_done = true
	reached.emit(self)
