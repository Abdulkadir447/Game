extends CharacterBody2D
class_name Enemy
## Patrolling slime. Stomp it from above to defeat it;
## touch it from the side and the player takes damage.
## Main connects to `stomped` / `hurt_player`.

signal stomped(enemy: Enemy)
signal hurt_player(enemy: Enemy)

@export var speed: float = 60.0
@export var patrol_min_x: float = 0.0
@export var patrol_max_x: float = 0.0

var _direction: int = 1
var _dead: bool = false
var _time: float = 0.0

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = %Sprite
@onready var hit_area: Area2D = $HitArea


func _ready() -> void:
	add_to_group("enemy")
	sprite.play("crawl")
	if patrol_max_x <= patrol_min_x:
		patrol_min_x = global_position.x - 120.0
		patrol_max_x = global_position.x + 120.0
	hit_area.body_entered.connect(_on_hit_area_body_entered)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	if not is_on_floor():
		velocity.y += get_gravity().y * delta

	velocity.x = float(_direction) * speed
	move_and_slide()

	# Turn around at patrol bounds or when hitting a wall.
	if global_position.x <= patrol_min_x:
		_direction = 1
	elif global_position.x >= patrol_max_x:
		_direction = -1
	for i in range(get_slide_collision_count()):
		var collision: KinematicCollision2D = get_slide_collision(i)
		if collision.get_normal().x != 0.0:
			_direction = -_direction

	visual.scale.x = float(_direction)
	# Idle wobble.
	visual.scale.y = 1.0 + sin(_time * 6.0) * 0.08


func _on_hit_area_body_entered(body: Node2D) -> void:
	if _dead or not body.is_in_group("player"):
		return
	var player: CharacterBody2D = body as CharacterBody2D
	# Stomp = player falling and above the enemy's centre.
	var stomping: bool = player.velocity.y > 60.0 and player.global_position.y < global_position.y - 4.0
	if stomping:
		_dead = true
		stomped.emit(self)
		# Bounce the player back up.
		player.velocity.y = -380.0
		queue_free()
	else:
		hurt_player.emit(self)
