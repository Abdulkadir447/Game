class_name FloatingOrigin
extends Node3D

## Recenters the world when the player moves too far from origin.
## Prevents floating-point jitter at large coordinates.

const REBASE_THRESHOLD: float = 2000.0  # 2 km

var origin: Vector3 = Vector3.ZERO
var rebase_count: int = 0

func _ready() -> void:
	origin = Vector3.ZERO

## Call every frame with player position. Returns true if rebase occurred.
func maybe_rebase(player_position: Vector3) -> bool:
	if player_position.distance_to(origin) < REBASE_THRESHOLD:
		return false
	_rebase(player_position)
	return true

func _rebase(new_origin: Vector3) -> void:
	var offset: Vector3 = new_origin - origin
	origin = new_origin
	rebase_count += 1
	# Move all children opposite to offset so world appears stationary.
	for child in get_children():
		if child is Node3D:
			child.global_position -= offset
	# Emit signal so chunk registry and streaming can update.
	rebased.emit(offset)

signal rebased(offset: Vector3)
