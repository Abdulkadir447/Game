class_name RoomEnemy
extends CharacterBody2D
## One authored enemy: approach -> telegraph -> strike -> recover.
## No contact/stomp damage, behavior-tree plugin, random decisions or model calls.

signal struck
signal defeated

enum State { APPROACH, TELEGRAPH, RECOVER, DEAD }

var state: int = State.APPROACH
var health: int = 3
var target: CharacterBody2D
var _timer: float = 0.0

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	sprite.play("crawl")


func _physics_process(delta: float) -> void:
	if state == State.DEAD or not is_instance_valid(target):
		return
	_timer = maxf(0.0, _timer - delta)
	var distance: float = target.position.x - position.x
	velocity.y += get_gravity().y * delta
	velocity.x = 0.0
	match state:
		State.APPROACH:
			velocity.x = signf(distance) * 28.0
			if absf(distance) < 24.0:
				state = State.TELEGRAPH
				_timer = 0.65
		State.TELEGRAPH:
			if _timer <= 0.0:
				struck.emit()
				state = State.RECOVER
				_timer = 0.85
		State.RECOVER:
			if _timer <= 0.0:
				state = State.APPROACH
	move_and_slide()
	sprite.flip_h = distance < 0.0
	sprite.modulate = Color(1.0, 0.35, 0.25) if state == State.TELEGRAPH else Color.WHITE


func take_hit(damage: int = 1) -> void:
	if state == State.DEAD or damage <= 0:
		return
	health = maxi(0, health - damage)
	if health <= 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		sprite.stop()
		hide()
		set_physics_process(false)
		defeated.emit()
