extends Node3D
## Villagers and service NPCs: wander by day, return home at night, face the
## player when close, show quest markers (! available, ? turn-in) and open
## the dialogue UI when interacted with.

const Data = preload("res://scripts/game/data.gd")
const Decor = preload("res://scripts/game/decor.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")
const Rig = preload("res://scripts/game/rig.gd")
const Appearances = preload("res://scripts/game/appearances.gd")
const AnimatorScript = preload("res://scripts/game/animator.gd")

var npc_id: String = ""
var def: Dictionary = {}
var home: Vector2 = Vector2.ZERO
var wander_radius: float = 5.0
var display_name: String = ""
var role: String = ""
var service: String = ""
var quest_ids: Array = []

var _target: Vector2
var _wait: float = 0.0
var _speed: float = 1.6
var _visual: Node3D = null
var _marker: Label3D = null
var _name_label: Label3D = null
var _facing_yaw: float = 0.0
var _marker_timer: float = 0.0
var animator: Node = null       # v3: walk/idle animation
var _walk_blend: float = 0.0
var _held_prop: String = ""

static func create(p_npc_id: String) -> Node3D:
	var script = load("res://scripts/game/npc.gd")
	var node: Node3D = Node3D.new()
	node.set_script(script)
	node.call("configure", p_npc_id)
	return node

func configure(p_npc_id: String) -> void:
	npc_id = p_npc_id
	def = Data.NPCS.get(p_npc_id, {})
	display_name = str(def.get("name", p_npc_id))
	role = str(def.get("role", ""))
	service = str(def.get("service", ""))
	quest_ids = def.get("quests", [])
	home = def.get("home", Vector2.ZERO)
	wander_radius = float(def.get("wander", 5.0))
	_target = home

func _ready() -> void:
	add_to_group("npc")
	var h: float = WorldGen.height_at(home.x, home.y)
	position = Vector3(home.x, h, home.y)
	_build_visual()
	_update_marker()

func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	# ---- v3: every villager is a fully modelled, animated person
	var cfg: Dictionary = Appearances.npc_cfg(npc_id)
	var tunic: Color = def.get("tunic", Color(0.6, 0.6, 0.6))
	if not cfg.has("torso_color"):
		cfg["torso_color"] = tunic
	var rig_model: Node3D = Rig.humanoid(cfg)
	_visual.add_child(rig_model)
	animator = AnimatorScript.new()
	add_child(animator)
	animator.call("setup", rig_model, "humanoid")
	# role props: guards carry spears, the smith a hammer, hunters bows
	var prop: String = ""
	match npc_id:
		"aldric":
			prop = "spear"
		"ketta":
			prop = "hammer"
		"vill_sigrid":
			prop = "bow"
	_held_prop = prop
	if prop != "" and not Rig.MeshKit.headless():
		var hand: Node3D = rig_model.find_child("hand_r", true, false) as Node3D
		if hand != null:
			var wkind: String = "staff"     # spear: long shaft + glinting head
			if prop == "hammer":
				wkind = "mace"
			elif prop == "bow":
				wkind = "bow"
			var w: Node3D = Rig.weapon(wkind, 1, Color(0.6, 0.55, 0.5))
			hand.add_child(w)
			w.position = Vector3(0, -0.03, 0.02)
			w.rotation_degrees = Vector3(-90, 0, 0)
	_name_label = Label3D.new()
	_name_label.text = "%s\n[%s]" % [display_name, role]
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.font_size = 22
	_name_label.pixel_size = 0.005
	_name_label.position = Vector3(0, 2.25 * float(cfg.get("scale", 1.0)), 0)
	_name_label.modulate = Color(0.9, 0.92, 1.0)
	_name_label.visible = false
	add_child(_name_label)
	_marker = Label3D.new()
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.font_size = 40
	_marker.pixel_size = 0.006
	_marker.position = Vector3(0, 2.75 * float(cfg.get("scale", 1.0)), 0)
	_marker.text = ""
	add_child(_marker)

func _process(delta: float) -> void:
	_marker_timer -= delta
	if _marker_timer <= 0.0:
		_marker_timer = 0.7
		_update_marker()
		var show_name: bool = false
		if Game.player != null and is_instance_valid(Game.player):
			show_name = global_position.distance_to(Game.player.global_position) < 14.0
		_name_label.visible = show_name
	_wander(delta)

func _wander(delta: float) -> void:
	var night: bool = Game.is_night()
	if night:
		_target = home
	elif _wait > 0.0:
		_wait -= delta
	else:
		var pos2: Vector2 = Vector2(position.x, position.z)
		if pos2.distance_to(_target) < 0.4:
			_wait = randf_range(2.0, 6.0)
			var ang: float = randf() * TAU
			var r: float = randf_range(0.0, wander_radius)
			_target = home + Vector2(cos(ang), sin(ang)) * r
	# walk toward target
	var pos2b: Vector2 = Vector2(position.x, position.z)
	var to: Vector2 = _target - pos2b
	var dist: float = to.length()
	var walking: bool = dist > 0.15
	if walking:
		var step: Vector2 = to.normalized() * minf(_speed * delta, dist)
		var np: Vector2 = pos2b + step
		var h: float = WorldGen.height_at(np.x, np.y)
		position = Vector3(np.x, h, np.y)
		_facing_yaw = atan2(-to.x, -to.y)
	_walk_blend = lerpf(_walk_blend, 1.0 if walking else 0.0, minf(delta * 6.0, 1.0))
	if animator != null:
		animator.call("set_move", _walk_blend * 0.55)
	# face the player when close
	if Game.player != null and is_instance_valid(Game.player):
		var to_player: Vector3 = Game.player.global_position - global_position
		if to_player.length() < 4.0:
			_facing_yaw = atan2(-to_player.x, -to_player.z)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, _facing_yaw, delta * 6.0)

func _update_marker() -> void:
	if _marker == null or Game.quests == null:
		return
	var level: int = 1
	if Game.player != null and is_instance_valid(Game.player):
		level = Game.player.level
	var turnins: Array = Game.quests.turnins_for(npc_id)
	var available: Array = Game.quests.available_from(npc_id, level)
	var in_progress: bool = false
	for qid in quest_ids:
		if Game.quests.is_active(qid):
			in_progress = true
	if turnins.size() > 0:
		_marker.text = "?"
		_marker.modulate = Color(1.0, 0.85, 0.3)
	elif available.size() > 0:
		_marker.text = "!"
		_marker.modulate = Color(1.0, 0.85, 0.3)
	elif in_progress:
		_marker.text = "…"
		_marker.modulate = Color(0.7, 0.75, 0.85)
	else:
		_marker.text = ""

# ---------------------------------------------------------------------------
# Interaction API (used by player + dialogue UI)
# ---------------------------------------------------------------------------
func get_prompt() -> String:
	return "Talk to %s" % display_name

func interact(_player: Node) -> void:
	if Game.ui != null and is_instance_valid(Game.ui):
		Game.ui.open_dialogue(self)

func current_greeting() -> String:
	return str(def.get("greeting", "Good day."))

func get_service() -> String:
	return service

func get_quest_ids() -> Array:
	return quest_ids
