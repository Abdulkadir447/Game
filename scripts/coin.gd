class_name Coin
extends Area2D
## Reusable pickup (godot-signals-groups skill, Pattern 1):
## the coin emits a VALUE upward and knows nothing about the
## player, HUD or score. The parent (Main) connects and scores it.

signal collected(value: int)

@export var value: int = 10

var _time: float = 0.0
var _taken: bool = false

@onready var visual: AnimatedSprite2D = $Visual


func _ready() -> void:
	add_to_group("coin")
	visual.play("spin")
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	# The SpriteFrames sheet handles spin; bob independently.
	visual.position.y = sin(_time * 2.0) * 3.0


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	collected.emit(value)
	queue_free()
