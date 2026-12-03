class_name PixelEffect
extends Node2D
## Baked pixelfx sprites: presentation only, no collision or gameplay callbacks.
## Native pixel size; mirroring uses a pivot parent rather than negative offsets.

const SLASH: SpriteFrames = preload("res://assets/vfx/pixelfx/slash_frames.tres")
const PICKUP: SpriteFrames = preload("res://assets/vfx/pixelfx/pickup_frames.tres")
const IMPACT: SpriteFrames = preload("res://assets/vfx/pixelfx/impact_frames.tres")

var sprite: AnimatedSprite2D


static func spawn(parent: Node, kind: StringName, at: Vector2, facing: int = 1) -> PixelEffect:
	var effect := PixelEffect.new()
	effect.position = at.round()
	effect.scale.x = -1.0 if facing < 0 else 1.0
	effect.z_index = 5
	effect.sprite = AnimatedSprite2D.new()
	effect.sprite.centered = false
	match kind:
		&"slash":
			effect.sprite.sprite_frames = SLASH
			effect.sprite.position = Vector2(-22, -46)
		&"pickup":
			effect.sprite.sprite_frames = PICKUP
			effect.sprite.position = Vector2(-28, -47)
		&"impact":
			effect.sprite.sprite_frames = IMPACT
			effect.sprite.position = Vector2(-32, -36)
		_:
			effect.sprite.free()
			effect.free()
			return null
	effect.add_child(effect.sprite)
	parent.add_child(effect)
	effect.sprite.animation_finished.connect(effect.queue_free)
	effect.sprite.play(&"play")
	return effect


func set_frozen(value: bool) -> void:
	# AnimatedSprite playback is internal processing, not _physics_process.
	process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
