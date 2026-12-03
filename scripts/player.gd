class_name Player
extends CharacterBody2D
## Platformer controller following the godot-2d-movement skill:
## - MOTION_MODE_GROUNDED (default), velocity set then ONE
##   move_and_slide() per _physics_process, results read AFTER the call
## - gravity via get_gravity() * delta (project gravity + overrides)
## - coyote time, jump buffer, variable jump height (platformer feel)
## - accel/friction via move_toward; teleport ONLY for respawn
## AnimatedSprite2D uses shared, editor-inspectable SpriteFrames resources.

signal hurt
signal landed
signal jumped
signal attacked(direction: int)
signal dodged

@export var speed: float = 260.0
@export var acceleration: float = 1800.0
@export var friction: float = 2200.0
@export var air_acceleration: float = 600.0
@export var jump_velocity: float = -520.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export var combat_enabled: bool = false
@export var requires_weapon: bool = false

var equipped_weapon: RoomWeapon
var _attack_pose: float = 0.0

var attack_cooldown: float = 0.0
var dodge_cooldown: float = 0.0
var dodge_remaining: float = 0.0
var _dodge_direction: int = 1

var _coyote_timer: float = 0.0
var _buffer_timer: float = 0.0
var _invincible_timer: float = 0.0
var _was_on_floor: bool = true
var _facing: int = 1

@onready var visual: Node2D = $Visual
@onready var squash: Node2D = $Visual/Squash
@onready var sprite: AnimatedSprite2D = %Sprite
@onready var weapon_sprite: Sprite2D = $Visual/Squash/Weapon
@onready var particles: CPUParticles2D = $JumpParticles

var _squash_tween: Tween


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 8.0
	floor_stop_on_slope = true
	sprite.play("idle")


func _physics_process(delta: float) -> void:
	# Timers use last tick's is_on_floor() (it describes the previous
	# move_and_slide() call — see godot-2d-movement skill, step 4).
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_buffer_timer = maxf(0.0, _buffer_timer - delta)
	_invincible_timer = maxf(0.0, _invincible_timer - delta)
	_attack_pose = maxf(0.0, _attack_pose - delta)
	_update_flash()
	if combat_enabled:
		attack_cooldown = maxf(0.0, attack_cooldown - delta)
		dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
		dodge_remaining = maxf(0.0, dodge_remaining - delta)
		if Input.is_action_just_pressed("dodge"):
			try_dodge()
		if Input.is_action_just_pressed("attack"):
			try_attack()

	# Gravity (skill pattern: get_gravity(), never a hardcoded value).
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Jump buffering: remember a press slightly before landing.
	if Input.is_action_just_pressed("jump"):
		_buffer_timer = jump_buffer_time

	# Jump (coyote + buffer makes it feel good).
	if _buffer_timer > 0.0 and _coyote_timer > 0.0:
		jumped.emit()
		velocity.y = jump_velocity
		_buffer_timer = 0.0
		_coyote_timer = 0.0
		_squash(Vector2(0.8, 1.25))
		particles.restart()

	# Variable jump height: release early = short hop.
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.45

	# Horizontal movement with accel on ground / drift in air.
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		_facing = 1 if direction > 0.0 else -1
		var accel: float = acceleration if is_on_floor() else air_acceleration
		velocity.x = move_toward(velocity.x, direction * speed, accel * delta)
	else:
		var decel: float = friction if is_on_floor() else air_acceleration * 0.5
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)


	if combat_enabled and dodge_remaining > 0.0:
		velocity.x = float(_dodge_direction) * 240.0

	# The ONE move_and_slide() call; all results below read after it.
	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		_squash(Vector2(1.25, 0.75))
		particles.restart()
		landed.emit()
	_was_on_floor = is_on_floor()
	_update_animation()


func take_damage(from_position: Vector2) -> void:
	## Called by enemies. Knockback away from the source + 1s grace.
	if _invincible_timer > 0.0:
		return
	_invincible_timer = 1.0
	var push_dir: float = 1.0 if global_position.x >= from_position.x else -1.0
	velocity.x = push_dir * 220.0
	velocity.y = -260.0
	hurt.emit()


func is_invincible() -> bool:
	return _invincible_timer > 0.0


func respawn(at: Vector2) -> void:
	## Teleport is allowed ONLY for respawns (skill gotcha).
	global_position = at
	velocity = Vector2.ZERO
	_invincible_timer = 1.0


func _squash(target: Vector2) -> void:
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(squash, "scale", target, 0.06)
	_squash_tween.tween_property(squash, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)


func _update_flash() -> void:
	# Blink while invincible so the player sees the grace period.
	var alpha: float = 0.35 if (_invincible_timer > 0.0 and int(_invincible_timer * 12.0) % 2 == 0) else 1.0
	visual.modulate.a = alpha


# --- Sprite animation (godot-animation skill: AnimatedSprite2D + SpriteFrames) ---

func _update_animation() -> void:
	# Drive from gameplay state (velocity + floor), not input (skill step 3).
	var target: String = "idle"
	if not is_on_floor():
		target = "jump"
	elif absf(velocity.x) > 20.0:
		target = "run"
	if sprite.animation != target:
		sprite.play(target)
	sprite.flip_h = _facing < 0
	weapon_sprite.position = Vector2(10 * _facing, 0)
	weapon_sprite.flip_h = _facing < 0
	weapon_sprite.rotation = float(_facing) * 0.9 if _attack_pose > 0.0 else 0.0


func try_attack() -> bool:
	if not combat_enabled or attack_cooldown > 0.0 or dodge_remaining > 0.0:
		return false
	if requires_weapon and equipped_weapon == null:
		return false
	attack_cooldown = equipped_weapon.cooldown if equipped_weapon != null else 0.35
	_attack_pose = 0.12
	attacked.emit(_facing)
	return true


func try_dodge() -> bool:
	if not combat_enabled or dodge_cooldown > 0.0:
		return false
	_dodge_direction = _facing
	dodge_remaining = 0.18
	dodge_cooldown = 0.75
	_invincible_timer = maxf(_invincible_timer, dodge_remaining)
	dodged.emit()
	return true


func equip_weapon(data: RoomWeapon) -> void:
	equipped_weapon = data
	weapon_sprite.texture = data.texture if data != null else null
	weapon_sprite.visible = data != null
