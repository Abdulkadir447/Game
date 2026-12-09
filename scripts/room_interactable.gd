class_name RoomInteractable
extends Node2D
## Reusable explicit-use point. Parent connects; this node never changes game state.

signal used(kind: StringName)

@export_enum("weapon", "inscription", "exit") var kind: String = "weapon"
@export var prompt: String = "Take Rust Blade"
@export var radius: float = 32.0
@export var one_shot: bool = true
@export var weapon: RoomWeapon

var available: bool = true
var highlighted: bool = false


func can_use(actor: Node2D) -> bool:
	return available and global_position.distance_squared_to(actor.global_position) <= radius * radius


func try_use(actor: Node2D) -> bool:
	if not can_use(actor):
		return false
	if one_shot:
		available = false
	queue_redraw()
	used.emit(StringName(kind))
	return true


func set_highlight(value: bool) -> void:
	if highlighted != value:
		highlighted = value
		queue_redraw()


func _draw() -> void:
	if not available:
		return
	var ink: Color = Color(1.0, 0.86, 0.40) if highlighted else Color(0.48, 0.65, 0.68)
	match kind:
		"weapon":
			draw_rect(Rect2(-12, 7, 24, 5), Color(0.40, 0.26, 0.16))
			if weapon != null and weapon.texture != null:
				draw_texture(weapon.texture, Vector2(-8, -16))
		"inscription":
			draw_rect(Rect2(-8, -8, 16, 20), Color(0.25, 0.36, 0.40))
			draw_line(Vector2(-4, -3), Vector2(4, -3), ink, 2.0)
			draw_line(Vector2(-4, 2), Vector2(2, 2), ink, 2.0)
		"exit":
			draw_line(Vector2(-4, -8), Vector2(4, 0), ink, 2.0)
			draw_line(Vector2(4, 0), Vector2(-4, 8), ink, 2.0)
	if highlighted:
		draw_line(Vector2(-9, -20), Vector2(0, -17), ink)
		draw_line(Vector2(0, -17), Vector2(9, -20), ink)
