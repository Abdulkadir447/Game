class_name RoomWeapon
extends Resource
## Immutable authored equipment data. The player holds a reference, not a copy.

@export var id: String = "rust_blade"
@export var display_name: String = "Rust Blade"
@export var damage: int = 1
@export var reach: float = 38.0
@export var cooldown: float = 0.35
@export var texture: Texture2D
