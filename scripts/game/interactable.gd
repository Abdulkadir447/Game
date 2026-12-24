extends Node3D
## Every "press F to ..." thing in the world: treasure chests, herb and ore
## nodes, fishing spots, campfires, the village shrine, waystones (fast
## travel) and signposts. The player discovers them through the
## "interactable" group and calls get_prompt() / interact(player).

const Data = preload("res://scripts/game/data.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")
const Buildings = preload("res://scripts/game/buildings.gd")
const Decor = preload("res://scripts/game/decor.gd")
const MeshKit = preload("res://scripts/game/meshkit.gd")
const Materials = preload("res://scripts/game/materials.gd")

var kind: String = "signpost"   # chest / herb / ore / fish / campfire / shrine / waystone / signpost / crystal
var crystal_id: String = ""     # v2: dropped magic crystal (pickup)
var node_id: String = ""
var display_name: String = ""
var items: Array = []
var gold: int = 0
var sign_text: String = ""
var available: bool = true
var respawn_at_total_minutes: float = -1.0

var _visual_root: Node3D = null
var _label: Label3D = null

static func create(config: Dictionary) -> Node3D:
	var script = load("res://scripts/game/interactable.gd")
	var node: Node3D = Node3D.new()
	node.set_script(script)
	node.call("configure", config)
	return node

func configure(config: Dictionary) -> void:
	kind = str(config.get("type", "signpost"))
	node_id = str(config.get("id", ""))
	items = config.get("items", [])
	gold = int(config.get("gold", 0))
	sign_text = str(config.get("text", ""))
	display_name = str(config.get("name", ""))
	crystal_id = str(config.get("item", ""))

func _ready() -> void:
	add_to_group("interactable")
	_visual_root = Node3D.new()
	add_child(_visual_root)
	_build_visual()
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 24
	_label.pixel_size = 0.005
	_label.position = Vector3(0, 1.9, 0)
	_label.visible = false
	add_child(_label)
	_refresh_from_flags()

func _build_visual() -> void:
	match kind:
		"chest":
			# banded oak chest with iron straps and a glowing lock
			var base: MeshInstance3D = MeshKit.textured_box(Vector3(1.1, 0.7, 0.8), "wood", Color(0.75, 0.55, 0.35), 1.0, Vector3(0, 0.35, 0))
			_visual_root.add_child(base)
			var lid: MeshInstance3D = MeshKit.textured_box(Vector3(1.15, 0.28, 0.85), "wood", Color(0.82, 0.6, 0.38), 1.0, Vector3(0, 0.84, 0))
			_visual_root.add_child(lid)
			for lx in [-0.36, 0.36]:
				var strap: MeshInstance3D = MeshKit.textured_box(Vector3(0.14, 0.74, 0.86), "metal", Color(0.45, 0.43, 0.4), 1.0, Vector3(lx, 0.38, 0), Vector3.ZERO, 0.8)
				_visual_root.add_child(strap)
			var lock_plate: MeshInstance3D = MeshKit.textured_box(Vector3(0.3, 0.32, 0.06), "metal", Color(0.85, 0.68, 0.3), 1.0, Vector3(0, 0.62, 0.44), Vector3.ZERO, 0.9)
			_visual_root.add_child(lock_plate)
			var lock_glow: MeshInstance3D = MeshKit.simple(Vector3(0.1, 0.12, 0.05), Color(0.4, 0.8, 1.0), Vector3(0, 0.62, 0.49), true)
			lock_glow.material_override = Materials.glow(Color(0.4, 0.8, 1.0), 1.6)
			_visual_root.add_child(lock_glow)
		"herb":
			var plant: MeshInstance3D = MeshInstance3D.new()
			plant.mesh = Decor.herb_plant_mesh()
			_visual_root.add_child(plant)
			var sparkle: MeshInstance3D = MeshKit.orb(0.05, Color(0.95, 0.9, 0.5), Vector3(0.15, 0.55, 0.1))
			sparkle.material_override = Materials.glow(Color(0.95, 0.9, 0.5), 1.4)
			_visual_root.add_child(sparkle)
		"ore":
			var rocks: MeshInstance3D = MeshInstance3D.new()
			rocks.mesh = Decor.ore_cluster_mesh()
			_visual_root.add_child(rocks)
			var vein: MeshInstance3D = MeshKit.orb(0.1, Color(1.0, 0.7, 0.35), Vector3(0.1, 0.55, 0.15))
			vein.material_override = Materials.glow(Color(1.0, 0.7, 0.35), 1.0)
			_visual_root.add_child(vein)
		"fish":
			var float_bob: MeshInstance3D = MeshKit.sphere_inst(0.13, Color(0.9, 0.4, 0.3), Vector3(0, 0.25, 0))
			_visual_root.add_child(float_bob)
			var float_tip: MeshInstance3D = MeshKit.sphere_inst(0.05, Color(0.95, 0.95, 0.9), Vector3(0, 0.38, 0))
			_visual_root.add_child(float_tip)
			var bobber_base: MeshInstance3D = MeshKit.textured_cyl(0.3, 0.34, 0.16, "wood", Color(0.7, 0.6, 0.5), Vector3(0, 0.1, 0), 8)
			_visual_root.add_child(bobber_base)
		"campfire":
			_visual_root.add_child(Buildings.campfire())
		"shrine":
			# wayside shrine: carved slab, glowing rune, offerings bowl
			var plinth: MeshInstance3D = MeshKit.textured_box(Vector3(1.3, 0.3, 1.0), "stone_block", Color(0.88, 0.86, 0.8), 1.2, Vector3(0, 0.15, 0))
			_visual_root.add_child(plinth)
			var stone: MeshInstance3D = MeshKit.textured_box(Vector3(0.9, 1.7, 0.5), "stone_block", Color(0.92, 0.9, 0.85), 1.2, Vector3(0, 1.15, 0))
			_visual_root.add_child(stone)
			var cap: MeshInstance3D = MeshKit.textured_cyl(0.2, 0.5, 0.4, "stone_block", Color(0.85, 0.83, 0.78), Vector3(0, 2.15, 0), 4)
			_visual_root.add_child(cap)
			var glow: MeshInstance3D = MeshKit.simple(Vector3(0.5, 0.7, 0.1), Color(1.0, 0.9, 0.6), Vector3(0, 1.5, 0.3), true)
			glow.material_override = Materials.portal(Color(1.0, 0.9, 0.6), 1.2)
			_visual_root.add_child(glow)
			var bowl: MeshInstance3D = MeshKit.textured_cyl(0.3, 0.2, 0.18, "metal", Color(0.75, 0.62, 0.4), Vector3(0, 0.4, 0.75), 10, Vector3.ZERO, 0.6)
			_visual_root.add_child(bowl)
		"waystone":
			_visual_root.add_child(Buildings.waystone())
		"signpost":
			_visual_root.add_child(Buildings.signpost())
		"crystal":
			# dropped magic crystal: faceted shard spinning in a glow halo
			var shard: MeshInstance3D = MeshKit.instance(MeshKit.cone_mesh(0.16, 0.5, 6), Materials.glow(Color(0.45, 0.8, 1.0), 1.8), Vector3(0, 0.55, 0), Vector3(180, 0, 0))
			_visual_root.add_child(shard)
			var shard2: MeshInstance3D = MeshKit.instance(MeshKit.cone_mesh(0.12, 0.36, 6), Materials.glow(Color(0.6, 0.9, 1.0), 2.2), Vector3(0.16, 0.45, 0.06), Vector3(200, 40, 20))
			_visual_root.add_child(shard2)
			var halo: MeshInstance3D = MeshKit.instance(MeshKit.cyl_mesh(0.3, 0.3, 0.03, 16), Materials.portal(Color(0.45, 0.8, 1.0), 1.6), Vector3(0, 0.06, 0))
			_visual_root.add_child(halo)
			var crystal_light: OmniLight3D = OmniLight3D.new()
			crystal_light.light_color = Color(0.5, 0.85, 1.0)
			crystal_light.light_energy = 0.9
			crystal_light.omni_range = 3.0
			crystal_light.position = Vector3(0, 0.6, 0)
			_visual_root.add_child(crystal_light)
			_start_bob()
			_start_despawn()

var _bob_t: float = 0.0
var _despawn_left: float = 90.0

func _start_bob() -> void:
	_bob_t = randf() * TAU

func _start_despawn() -> void:
	_despawn_left = 90.0  # crystals wait 90 in-game seconds, then fade

func _refresh_from_flags() -> void:
	if kind == "chest":
		available = not Game.world_flag_has("opened", node_id)
		_visual_root.visible = true
		_set_open_visual(not available)
	elif kind == "herb" or kind == "ore":
		var gathered: Dictionary = Game.world_flags.get("gathered", {})
		if gathered.has(node_id):
			respawn_at_total_minutes = float(gathered[node_id]) + 3.0
			_check_regrow()
		else:
			available = true
		_visual_root.visible = available
	elif kind == "waystone":
		_visual_root.visible = true
		available = true

func _set_open_visual(opened: bool) -> void:
	for child in _visual_root.get_children():
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child
			mi.rotation.x = -0.9 if opened else 0.0

func _total_minutes() -> float:
	return float(Game.day_count - 1) * 1440.0 + Game.time_minutes

func _check_regrow() -> void:
	if not available and respawn_at_total_minutes >= 0.0 and _total_minutes() >= respawn_at_total_minutes:
		available = true
		_visual_root.visible = true
		var gathered: Dictionary = Game.world_flags.get("gathered", {})
		gathered.erase(node_id)
		Game.world_flags["gathered"] = gathered

func _process(delta: float) -> void:
	if (kind == "herb" or kind == "ore") and not available:
		_check_regrow()
	if kind == "crystal":
		_bob_t += delta * 2.4
		_visual_root.position.y = sin(_bob_t) * 0.08
		_visual_root.rotation.y += delta * 1.6
		_despawn_left -= delta
		if _despawn_left < 12.0:
			_visual_root.visible = fmod(_despawn_left, 0.5) < 0.3  # blink before fading
		if _despawn_left <= 0.0:
			queue_free()

# ---------------------------------------------------------------------------
# Interaction
# ---------------------------------------------------------------------------
func get_prompt() -> String:
	match kind:
		"chest":
			if not available:
				return ""
			return "Open chest"
		"herb":
			return "Gather Sunleaf Herb" if available else ""
		"ore":
			return "Mine Iron Ore" if available else ""
		"fish":
			return "Cast a line"
		"campfire":
			return "Rest at the campfire"
		"shrine":
			return "Pray at the wayshrine"
		"waystone":
			if Game.world_flag_has("activated_waystones", node_id):
				return "Waystone — travel"
			return "Attune waystone"
		"signpost":
			return "Read signpost"
		"crystal":
			if not available:
				return ""
			return "Take %s" % Data.item_name(crystal_id)
	return ""

func set_highlight(on: bool) -> void:
	if _label == null:
		return
	var prompt: String = get_prompt()
	_label.visible = on and prompt != ""
	_label.text = "[F] " + prompt
	_label.modulate = Color(1.0, 0.9, 0.6)

func interact(player: Node) -> void:
	match kind:
		"chest":
			_open_chest()
		"herb":
			_gather("mat_herb")
		"ore":
			_gather("mat_iron_ore")
		"fish":
			_fish()
		"campfire":
			_rest_campfire(player)
		"shrine":
			_use_shrine(player)
		"waystone":
			_use_waystone(player)
		"signpost":
			Game.notify(sign_text, Color(0.95, 0.9, 0.75))
		"crystal":
			if not available:
				return
			var report: Dictionary = Game.add_item_report(crystal_id, 1)
			if report["ok"]:
				available = false
				AudioSys.play_sfx("pickup", 1.0, 1.3)
				Fx_pickup_sparkle()
				Game.notify("+%s" % Data.item_name(crystal_id), Color(0.6, 0.9, 1.0))
				queue_free()
			else:
				Game.notify(report["reason"], Color(0.95, 0.7, 0.55))
				AudioSys.play_sfx("error", 0.6)

func Fx_pickup_sparkle() -> void:
	var fx = load("res://scripts/game/fx.gd")
	fx.burst(global_position + Vector3(0, 0.6, 0), Color(0.6, 0.9, 1.0), 10, 1.8)

func _open_chest() -> void:
	if not available:
		return
	available = false
	Game.world_flag_add("opened", node_id)
	_set_open_visual(true)
	AudioSys.play_sfx("chest")
	for entry in items:
		Game.grant_item(str(entry.get("id", "")), int(entry.get("count", 1)))
	if gold > 0:
		Game.add_gold(gold)

func _gather(item_id: String) -> void:
	if not available:
		return
	available = false
	_visual_root.visible = false
	respawn_at_total_minutes = _total_minutes()
	var gathered: Dictionary = Game.world_flags.get("gathered", {})
	gathered[node_id] = _total_minutes()
	Game.world_flags["gathered"] = gathered
	AudioSys.play_sfx("mine" if item_id == "mat_iron_ore" else "pickup")
	Game.grant_item(item_id, 1)

func _fish() -> void:
	AudioSys.play_sfx("fish")
	Game.grant_item("mat_fish", 1)

func _rest_campfire(player: Node) -> void:
	AudioSys.play_sfx("heal", 0.7)
	Game.time_minutes = fposmod(Game.time_minutes + 120.0, 1440.0)
	if player != null and player.has_method("rest_full"):
		player.rest_full(0.5)  # campfire restores half, not full
	Game.notify("You rest by the fire. Two hours pass.", Color(0.9, 0.8, 0.6))

func _use_shrine(player: Node) -> void:
	AudioSys.play_sfx("heal")
	if player != null and player.has_method("rest_full"):
		player.rest_full(1.0)
	Game.notify("Warm light closes your wounds.", Color(0.95, 0.9, 0.7))

func _use_waystone(_player: Node) -> void:
	if not Game.world_flag_has("activated_waystones", node_id):
		Game.world_flag_add("activated_waystones", node_id)
		AudioSys.play_sfx("waystone")
		Game.notify("Waystone attuned: %s. Fast travel unlocked (Map, M)." % display_name, Color(0.5, 0.85, 1.0))
		if Game.player != null and is_instance_valid(Game.player):
			Game.player.add_xp(15)
	else:
		if Game.ui != null and is_instance_valid(Game.ui):
			Game.ui.open_map()
