class_name RoomFragment
extends Resource
## Authored text/config only; runtime Director state is separate.

@export var id: String = ""
@export_multiline var text: String = ""
@export var weight: int = 1
@export var requires_no_damage: bool = false
@export var requires_dodge: bool = false
@export var room_tint: Color = Color(0.12, 0.22, 0.25)


func allows(hits: int, dodges: int) -> bool:
	return (not requires_no_damage or hits == 0) and (not requires_dodge or dodges > 0)
