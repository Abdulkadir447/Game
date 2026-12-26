extends RefCounted
## Aether Isle v3 architecture. Every structure is built from PBR-textured
## primitives (timber, plaster, roof tiles, cobble, dressed stone) with real
## silhouettes: exposed beams, chimneys with smoke hints, window frames,
## hanging signs, pennants, glowing lanterns, rune-lit waystones. Collisions
## are unchanged (open-door walk-ins), so gameplay is identical.

const Decor = preload("res://scripts/game/decor.gd")
const MeshKit = preload("res://scripts/game/meshkit.gd")
const Materials = preload("res://scripts/game/materials.gd")

const WOOD: Color = Color(0.72, 0.6, 0.48)        # tint over the wood texture
const WOOD_DARK: Color = Color(0.5, 0.4, 0.32)
const PLASTER: Color = Color(0.96, 0.93, 0.86)
const ROOF: Color = Color(0.95, 0.62, 0.5)        # tint over the roof-tile texture
const ROOF_SHINGLE: Color = Color(0.62, 0.56, 0.5)
const STONE: Color = Color(0.86, 0.84, 0.8)
const STONE_DARK: Color = Color(0.62, 0.6, 0.58)
const GOLD_TRIM: Color = Color(0.9, 0.75, 0.45)

static func _pbox(size: Vector3, pos: Vector3, set_name: String, tint: Color, parent: Node3D,
		uv_tile: float = 2.0, solid: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	## Textured box; optionally with box collision.
	var mi: MeshInstance3D = MeshKit.textured_box(size, set_name, tint, uv_tile, pos, rot_deg)
	parent.add_child(mi)
	if solid:
		_collision_only(size, pos, parent, rot_deg)
	return mi

static func _collision_only(size: Vector3, pos: Vector3, parent: Node3D, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	body.rotation_degrees = rot_deg
	parent.add_child(body)

static func _beam(from: Vector3, to: Vector3, thick: float, tint: Color, parent: Node3D) -> void:
	## Timber beam between two points.
	var mid: Vector3 = (from + to) * 0.5
	var dir: Vector3 = to - from
	var length: float = dir.length()
	var mi: MeshInstance3D = MeshKit.textured_box(Vector3(thick, thick, length), "wood", tint, 1.0, mid)
	if not MeshKit.headless():
		# orient the beam along `dir` (works before the node is in the tree)
		var up: Vector3 = dir.normalized()
		var arbitrary: Vector3 = Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var x_axis: Vector3 = up.cross(arbitrary).normalized()
		var z_axis: Vector3 = x_axis.cross(up).normalized()
		mi.transform = Transform3D(Basis(x_axis, up, z_axis), mid)
	parent.add_child(mi)

static func _window(pos: Vector3, face_rot_y: float, parent: Node3D, w: float = 0.8, h: float = 1.0) -> void:
	## Framed window with warm interior glow.
	var frame: Node3D = Node3D.new()
	frame.position = pos
	frame.rotation_degrees.y = face_rot_y
	parent.add_child(frame)
	_pbox(Vector3(w + 0.16, h + 0.16, 0.1), Vector3.ZERO, "wood", WOOD_DARK, frame, 1.0)
	var glass: MeshInstance3D = MeshKit.simple(Vector3(w, h, 0.06), Color(1.0, 0.85, 0.55), Vector3(0, 0, 0.04), true)
	glass.material_override = Materials.glow(Color(1.0, 0.78, 0.42), 0.7)
	frame.add_child(glass)
	_pbox(Vector3(w + 0.3, 0.12, 0.22), Vector3(0, -h * 0.5 - 0.1, 0.06), "wood", WOOD, frame, 1.0)
	_pbox(Vector3(0.1, h, 0.12), Vector3(0, 0, 0.05), "wood", WOOD_DARK, frame, 1.0)
	_pbox(Vector3(w, 0.1, 0.12), Vector3(0, 0, 0.05), "wood", WOOD_DARK, frame, 1.0)

static func _door(pos: Vector3, parent: Node3D, w: float = 1.3, h: float = 2.1) -> void:
	## Open door with frame + hinge panel (visual only; walk-in gap stays).
	_pbox(Vector3(0.16, h + 0.2, 0.34), pos + Vector3(-w * 0.5 - 0.08, h * 0.5, 0), "wood", WOOD_DARK, parent, 1.0)
	_pbox(Vector3(0.16, h + 0.2, 0.34), pos + Vector3(w * 0.5 + 0.08, h * 0.5, 0), "wood", WOOD_DARK, parent, 1.0)
	_pbox(Vector3(w + 0.32, 0.16, 0.36), pos + Vector3(0, h + 0.1, 0), "wood", WOOD_DARK, parent, 1.0)
	var panel: MeshInstance3D = MeshKit.textured_box(Vector3(w, h, 0.08), "wood", WOOD, 1.0,
		pos + Vector3(-w * 0.62, h * 0.5, 0.3), Vector3(0, 62, 0))
	parent.add_child(panel)
	var knob: MeshInstance3D = MeshKit.simple(Vector3(0.09, 0.09, 0.09), GOLD_TRIM, Vector3.ZERO)
	knob.position = pos + Vector3(-w * 0.32, h * 0.5, 0.68)
	knob.material_override = Materials.pbr("metal", GOLD_TRIM, 2.0, 0.6, 0.8)
	parent.add_child(knob)

static func _roof_gable(width: float, depth: float, wall_top: float, roof_tint: Color, parent: Node3D) -> void:
	## Pitched tile roof with overhang + ridge beam + gable ends.
	var slab_w: float = width * 0.62
	var tilt: float = 0.52
	_pbox(Vector3(slab_w, 0.22, depth + 1.0), Vector3(-width * 0.27, wall_top + width * 0.145, 0),
		"roof", roof_tint, parent, 2.0, false, Vector3(0, 0, 30))
	_pbox(Vector3(slab_w, 0.22, depth + 1.0), Vector3(width * 0.27, wall_top + width * 0.145, 0),
		"roof", roof_tint, parent, 2.0, false, Vector3(0, 0, -30))
	# gable triangles (stepped boxes read as filled gables)
	var steps: int = 4
	var i: int = 0
	while i < steps:
		var t: float = float(i) / float(steps)
		var gw: float = width * (1.0 - t * 0.82)
		_pbox(Vector3(gw, width * 0.09, 0.24), Vector3(0, wall_top + 0.1 + t * width * 0.3, depth * 0.5 - 0.05),
			"wood", WOOD_DARK, parent, 1.0)
		_pbox(Vector3(gw, width * 0.09, 0.24), Vector3(0, wall_top + 0.1 + t * width * 0.3, -depth * 0.5 + 0.05),
			"wood", WOOD_DARK, parent, 1.0)
		i += 1
	_pbox(Vector3(0.3, 0.24, depth + 1.0), Vector3(0, wall_top + width * 0.32, 0), "wood", WOOD_DARK, parent, 1.0)

# ---------------------------------------------------------------------------
# House with an open door and a furnished walk-in interior.
# ---------------------------------------------------------------------------
static func house(width: float, depth: float, wall_color: Color, roof_color: Color, two_storey: bool = false) -> Node3D:
	var root: Node3D = Node3D.new()
	var wall_h: float = 2.6 if not two_storey else 4.6
	var t: float = 0.3
	# stone footing + timber floor + rug
	_pbox(Vector3(width + 0.2, 0.5, depth + 0.2), Vector3(0, 0.1, 0), "stone_block", STONE, root, 1.6, true)
	_pbox(Vector3(width, 0.14, depth), Vector3(0, 0.4, 0), "wood", WOOD, root, 1.8)
	var rug: MeshInstance3D = MeshKit.textured_box(Vector3(width * 0.4, 0.05, depth * 0.4), "linen", Color(0.65, 0.3, 0.3), 1.0, Vector3(0, 0.5, 0))
	root.add_child(rug)
	# plaster walls with collision; timber corner posts + beams
	_pbox(Vector3(width, wall_h, t), Vector3(0, wall_h / 2.0 + 0.3, -depth / 2.0), "plaster", wall_color, root, 2.2, true)
	_pbox(Vector3(t, wall_h, depth), Vector3(-width / 2.0, wall_h / 2.0 + 0.3, 0), "plaster", wall_color, root, 2.2, true)
	_pbox(Vector3(t, wall_h, depth), Vector3(width / 2.0, wall_h / 2.0 + 0.3, 0), "plaster", wall_color, root, 2.2, true)
	var door_w: float = 1.4
	var front_w: float = (width - door_w) / 2.0
	_pbox(Vector3(front_w, wall_h, t), Vector3(-(door_w + front_w) / 2.0, wall_h / 2.0 + 0.3, depth / 2.0), "plaster", wall_color, root, 2.2, true)
	_pbox(Vector3(front_w, wall_h, t), Vector3((door_w + front_w) / 2.0, wall_h / 2.0 + 0.3, depth / 2.0), "plaster", wall_color, root, 2.2, true)
	_pbox(Vector3(door_w, 0.5, t), Vector3(0, wall_h + 0.05, depth / 2.0), "plaster", wall_color, root, 2.2)
	# timber frame: corner posts + top plates
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_pbox(Vector3(0.24, wall_h + 0.3, 0.24), Vector3(sx * width / 2.0, wall_h / 2.0 + 0.3, sz * depth / 2.0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(width + 0.3, 0.2, 0.24), Vector3(0, wall_h + 0.3, depth / 2.0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(width + 0.3, 0.2, 0.24), Vector3(0, wall_h + 0.3, -depth / 2.0), "wood", WOOD_DARK, root, 1.0)
	# door + windows
	_door(Vector3(0, 0.42, depth / 2.0 + 0.02), root)
	_window(Vector3(-width / 2.0 - 0.02, 1.7, depth * 0.1), -90.0, root)
	_window(Vector3(width / 2.0 + 0.02, 1.7, -depth * 0.1), 90.0, root)
	if wall_h > 3.0:
		_window(Vector3(-width * 0.25, wall_h - 1.1, depth / 2.0 + 0.02), 0.0, root)
		_window(Vector3(width * 0.25, wall_h - 1.1, depth / 2.0 + 0.02), 0.0, root)
	# roof + chimney
	_roof_gable(width, depth, wall_h + 0.3, roof_color, root)
	_pbox(Vector3(0.9, 1.1, 0.9), Vector3(width * 0.25, wall_h + 1.2, -depth * 0.2), "stone_block", STONE_DARK, root, 1.4)
	_pbox(Vector3(1.1, 0.18, 1.1), Vector3(width * 0.25, wall_h + 1.8, -depth * 0.2), "stone_block", STONE, root, 1.4)
	# interior furniture
	_pbox(Vector3(1.2, 0.12, 0.8), Vector3(-width * 0.22, 1.02, -depth * 0.2), "wood", WOOD, root, 1.0)
	for lx in [-0.45, 0.45]:
		for lz in [-0.25, 0.25]:
			_pbox(Vector3(0.12, 0.65, 0.12), Vector3(-width * 0.22 + lx, 0.72, -depth * 0.2 + lz), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(0.9, 0.4, 1.6), Vector3(width * 0.28, 0.75, -depth * 0.15), "wood", WOOD, root, 1.0)  # bed frame
	_pbox(Vector3(0.84, 0.16, 1.5), Vector3(width * 0.28, 1.0, -depth * 0.15), "linen", Color(0.62, 0.44, 0.5), root, 1.0)  # mattress
	_pbox(Vector3(0.6, 0.12, 0.4), Vector3(width * 0.28, 1.12, -depth * 0.15 - 0.55), "linen", Color(0.92, 0.9, 0.85), root, 1.0)  # pillow
	_pbox(Vector3(1.4, 0.08, 0.4), Vector3(0, 1.8, -depth / 2.0 + 0.25), "wood", WOOD_DARK, root, 1.0)  # shelf
	var potion_a: MeshInstance3D = MeshKit.orb(0.09, Color(0.8, 0.25, 0.3), Vector3(-0.4, 1.94, -depth / 2.0 + 0.25))
	root.add_child(potion_a)
	var potion_b: MeshInstance3D = MeshKit.orb(0.08, Color(0.3, 0.5, 0.85), Vector3(0.3, 1.93, -depth / 2.0 + 0.25))
	root.add_child(potion_b)
	# interior candle glow
	var candle: MeshInstance3D = MeshKit.simple(Vector3(0.06, 0.14, 0.06), Color(1.0, 0.9, 0.6), Vector3(-width * 0.22 + 0.3, 1.15, -depth * 0.2 + 0.2), true)
	candle.material_override = Materials.glow(Color(1.0, 0.82, 0.5), 1.6)
	root.add_child(candle)
	return root

# ---------------------------------------------------------------------------
static func inn() -> Node3D:
	var root: Node3D = house(10.0, 8.0, Color(0.93, 0.87, 0.76), ROOF, true)
	# hanging sign with a painted tankard
	_pbox(Vector3(0.14, 1.1, 0.14), Vector3(-2.4, 2.6, 4.5), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(1.8, 0.9, 0.12), Vector3(-2.4, 3.3, 4.5), "wood", Color(0.3, 0.24, 0.18), root, 1.0)
	var emblem: MeshInstance3D = MeshKit.textured_box(Vector3(0.9, 0.55, 0.06), "metal", GOLD_TRIM, 1.0, Vector3(-2.4, 3.3, 4.58), Vector3.ZERO, 0.6)
	root.add_child(emblem)
	# counter + barrels + upstairs gallery
	_pbox(Vector3(3.2, 1.1, 0.7), Vector3(2.6, 0.95, -2.2), "wood", WOOD, root, 1.4, true)
	var b1: MeshInstance3D = MeshKit.textured_cyl(0.42, 0.5, 1.1, "wood", WOOD_DARK, Vector3(-3.4, 0.9, -2.8), 10)
	root.add_child(b1)
	var b2: MeshInstance3D = MeshKit.textured_cyl(0.4, 0.46, 1.0, "wood", WOOD_DARK, Vector3(-3.3, 0.85, -1.5), 10)
	root.add_child(b2)
	_pbox(Vector3(9.4, 0.25, 7.4), Vector3(0, 3.0, 0), "wood", WOOD_DARK, root, 1.8)
	# lantern by the door
	_wall_lantern(Vector3(2.2, 2.3, 4.15), root)
	return root

static func _wall_lantern(pos: Vector3, parent: Node3D) -> void:
	_pbox(Vector3(0.08, 0.3, 0.2), pos + Vector3(0, 0.25, 0), "metal", Color(0.3, 0.28, 0.26), parent, 1.0)
	var lamp: MeshInstance3D = MeshKit.simple(Vector3(0.22, 0.3, 0.22), Color(1.0, 0.82, 0.5), pos, true)
	lamp.material_override = Materials.glow(Color(1.0, 0.78, 0.45), 1.8)
	parent.add_child(lamp)

static func shop() -> Node3D:
	var root: Node3D = house(7.0, 6.0, Color(0.82, 0.86, 0.76), Color(0.5, 0.62, 0.75))
	_pbox(Vector3(4.0, 1.0, 0.8), Vector3(0, 0.9, -1.8), "wood", WOOD, root, 1.4, true)
	_pbox(Vector3(2.0, 0.7, 0.3), Vector3(0, 2.5, -2.7), "wood", WOOD_DARK, root, 1.0)
	var sign_coin: MeshInstance3D = MeshKit.textured_cyl(0.3, 0.3, 0.1, "metal", GOLD_TRIM, Vector3(0, 2.5, -2.5), 12, Vector3(90, 0, 0), 0.8)
	root.add_child(sign_coin)
	# goods shelves
	_pbox(Vector3(0.4, 1.8, 2.6), Vector3(-2.9, 1.3, -0.6), "wood", WOOD_DARK, root, 1.0)
	var colors: Array = [Color(0.7, 0.25, 0.28), Color(0.28, 0.45, 0.65), Color(0.65, 0.55, 0.25), Color(0.4, 0.6, 0.4)]
	var i: int = 0
	while i < 4:
		var item: MeshInstance3D = MeshKit.orb(0.14, colors[i], Vector3(-2.72, 1.0 + float(i) * 0.32, -1.4 + float(i) * 0.6))
		item.material_override = MeshKit._flat(colors[i])
		root.add_child(item)
		i += 1
	return root

static func smithy() -> Node3D:
	var root: Node3D = house(6.0, 5.0, Color(0.68, 0.58, 0.52), Color(0.42, 0.38, 0.4))
	# stone forge with glowing coals + chimney
	_pbox(Vector3(1.8, 1.2, 1.4), Vector3(-1.8, 0.95, -1.6), "stone_block", STONE_DARK, root, 1.2, true)
	var coals: MeshInstance3D = MeshKit.simple(Vector3(1.3, 0.3, 1.0), Color(1.0, 0.45, 0.12), Vector3(-1.8, 1.6, -1.6), true)
	coals.material_override = Materials.glow(Color(1.0, 0.42, 0.1), 2.6)
	root.add_child(coals)
	var forge_light: OmniLight3D = OmniLight3D.new()
	forge_light.light_color = Color(1.0, 0.55, 0.25)
	forge_light.light_energy = 1.6
	forge_light.omni_range = 5.0
	forge_light.position = Vector3(-1.8, 2.0, -1.6)
	root.add_child(forge_light)
	# anvil on a stump + quench barrel + weapon rack
	_pbox(Vector3(0.7, 0.5, 0.7), Vector3(1.2, 0.7, -0.8), "wood", WOOD_DARK, root, 1.0, true)
	_pbox(Vector3(1.0, 0.35, 0.5), Vector3(1.2, 1.1, -0.8), "metal", Color(0.35, 0.35, 0.4), root, 1.0)
	_pbox(Vector3(0.5, 0.4, 0.4), Vector3(1.2, 1.4, -0.8), "metal", Color(0.32, 0.32, 0.37), root, 1.0)
	var barrel: MeshInstance3D = MeshKit.textured_cyl(0.4, 0.44, 0.9, "wood", WOOD, Vector3(2.2, 0.85, 0.6), 10)
	root.add_child(barrel)
	_pbox(Vector3(1.6, 0.1, 0.1), Vector3(1.6, 1.9, 0.9), "wood", WOOD, root, 1.0)
	_pbox(Vector3(1.6, 0.1, 0.1), Vector3(1.6, 1.2, 0.9), "wood", WOOD, root, 1.0)
	var blade1: Node3D = load("res://scripts/game/rig.gd").weapon("sword", 2, Color(0.75, 0.73, 0.68))
	blade1.position = Vector3(1.25, 1.5, 0.9)
	blade1.rotation_degrees = Vector3(0, 0, 4)
	root.add_child(blade1)
	var blade2: Node3D = load("res://scripts/game/rig.gd").weapon("axe", 1, Color(0.7, 0.7, 0.74))
	blade2.position = Vector3(1.95, 1.45, 0.9)
	blade2.rotation_degrees = Vector3(0, 0, -3)
	root.add_child(blade2)
	return root

static func temple() -> Node3D:
	var root: Node3D = Node3D.new()
	# stepped stone platform
	_pbox(Vector3(10.0, 0.4, 9.0), Vector3(0, 0.2, 0), "stone_block", STONE, root, 2.0, true)
	_pbox(Vector3(8.2, 0.24, 7.2), Vector3(0, 0.52, 0), "stone_block", Color(0.92, 0.9, 0.85), root, 2.0)
	# fluted columns with gold caps
	var col_positions: Array = [Vector3(-3.4, 0, -3.0), Vector3(3.4, 0, -3.0), Vector3(-3.4, 0, 3.0), Vector3(3.4, 0, 3.0)]
	for cp in col_positions:
		var c: MeshInstance3D = MeshKit.textured_cyl(0.34, 0.42, 3.4, "stone_block", Color(0.94, 0.92, 0.86), cp + Vector3(0, 2.4, 0), 12)
		root.add_child(c)
		_collision_only(Vector3(0.8, 3.4, 0.8), cp + Vector3(0, 2.4, 0), root)
		var cap: MeshInstance3D = MeshKit.textured_cyl(0.5, 0.42, 0.24, "metal", GOLD_TRIM, cp + Vector3(0, 4.15, 0), 12, Vector3.ZERO, 0.7)
		root.add_child(cap)
	# altar with eternal flame
	_pbox(Vector3(3.0, 1.1, 1.2), Vector3(0, 1.15, -2.2), "stone_block", Color(0.95, 0.93, 0.88), root, 1.4, true)
	var flame: MeshInstance3D = MeshKit.orb(0.3, Color(1.0, 0.85, 0.45), Vector3(0, 2.0, -2.2))
	flame.material_override = Materials.glow(Color(1.0, 0.82, 0.4), 2.4)
	root.add_child(flame)
	var flame_light: OmniLight3D = OmniLight3D.new()
	flame_light.light_color = Color(1.0, 0.85, 0.5)
	flame_light.light_energy = 1.4
	flame_light.omni_range = 7.0
	flame_light.position = Vector3(0, 2.2, -2.2)
	root.add_child(flame_light)
	# ring entablature + sun emblem
	var roof_ring: MeshInstance3D = MeshKit.textured_cyl(4.5, 4.7, 0.4, "stone_block", Color(0.9, 0.88, 0.82), Vector3(0, 4.5, 0), 16)
	root.add_child(roof_ring)
	var dome: MeshInstance3D = MeshKit.textured_cyl(2.6, 4.4, 0.7, "roof", Color(0.85, 0.66, 0.4), Vector3(0, 5.05, 0), 16)
	root.add_child(dome)
	var emblem: MeshInstance3D = MeshKit.textured_cyl(0.7, 0.7, 0.16, "metal", GOLD_TRIM, Vector3(0, 4.0, 3.4), 12, Vector3(90, 0, 0), 0.8)
	root.add_child(emblem)
	return root

static func farm_field() -> Node3D:
	var root: Node3D = Node3D.new()
	# tilled crop rows (soil mounds + golden wheat tufts)
	var i: int = 0
	while i < 5:
		_pbox(Vector3(10.0, 0.3, 0.9), Vector3(0, 0.5, -3.0 + float(i) * 1.5), "dirt", Color(0.8, 0.7, 0.6), root, 1.4)
		var j: int = 0
		while j < 8:
			var wheat: MeshInstance3D = MeshKit.cone_mesh_inst(0.09, 0.55, 5)
			wheat.position = Vector3(-4.4 + float(j) * 1.25, 0.9, -3.0 + float(i) * 1.5)
			wheat.material_override = MeshKit._flat(Color(0.85, 0.72, 0.32))
			root.add_child(wheat)
			j += 1
		i += 1
	_fence_segment(Vector3(-6, 0, -4.6), 12.0, false, root)
	_fence_segment(Vector3(-6, 0, 4.6), 12.0, false, root)
	_fence_segment(Vector3(-6, 0, -4.6), 9.2, true, root)
	_fence_segment(Vector3(6, 0, -4.6), 9.2, true, root)
	# scarecrow: pole, coat, sack head, straw hat
	_pbox(Vector3(0.14, 1.9, 0.14), Vector3(4.2, 1.2, -3.4), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(1.3, 0.14, 0.14), Vector3(4.2, 1.75, -3.4), "linen", Color(0.5, 0.35, 0.3), root, 1.0)
	_pbox(Vector3(0.5, 0.6, 0.3), Vector3(4.2, 1.5, -3.4), "linen", Color(0.45, 0.3, 0.4), root, 1.0)
	var head: MeshInstance3D = MeshKit.sphere_inst(0.24, Color(0.82, 0.72, 0.5), Vector3(4.2, 2.25, -3.4))
	root.add_child(head)
	var hat: MeshInstance3D = MeshKit.textured_cyl(0.34, 0.4, 0.12, "canvas", Color(0.9, 0.8, 0.5), Vector3(4.2, 2.48, -3.4), 10)
	root.add_child(hat)
	return root

static func _fence_segment(from: Vector3, length: float, along_z: bool, parent: Node3D) -> void:
	var posts: int = int(length / 2.0) + 1
	var i: int = 0
	while i < posts:
		var pos: Vector3 = from + (Vector3(0, 0, float(i) * 2.0) if along_z else Vector3(float(i) * 2.0, 0, 0))
		_pbox(Vector3(0.16, 1.1, 0.16), pos + Vector3(0, 0.55, 0), "wood", WOOD, parent, 1.0)
		i += 1
	var mid: Vector3 = from + (Vector3(0, 0, length / 2.0) if along_z else Vector3(length / 2.0, 0, 0))
	var size: Vector3 = Vector3(0.1, 0.12, length) if along_z else Vector3(length, 0.12, 0.1)
	_pbox(size, mid + Vector3(0, 0.85, 0), "wood", WOOD, parent, 1.0)
	_pbox(size, mid + Vector3(0, 0.45, 0), "wood", WOOD, parent, 1.0)

static func dock_pier() -> Node3D:
	var root: Node3D = Node3D.new()
	_pbox(Vector3(3.0, 0.3, 16.0), Vector3(0, 0.6, 0), "wood", WOOD, root, 1.6, true)
	var i: int = 0
	while i < 4:
		var z: float = -7.0 + float(i) * 4.6
		_pbox(Vector3(0.35, 2.6, 0.35), Vector3(-1.3, 0.0, z), "wood", WOOD_DARK, root, 1.0)
		_pbox(Vector3(0.35, 2.6, 0.35), Vector3(1.3, 0.0, z), "wood", WOOD_DARK, root, 1.0)
		i += 1
	_pbox(Vector3(1.1, 0.9, 1.1), Vector3(0.6, 1.1, -5.5), "wood", Color(0.55, 0.5, 0.6), root, 1.0)  # tackle crate
	var coil: MeshInstance3D = MeshKit.textured_cyl(0.4, 0.4, 0.2, "canvas", Color(0.8, 0.75, 0.6), Vector3(-0.7, 0.85, -4.2), 10)
	root.add_child(coil)
	return root

static func well() -> Node3D:
	var root: Node3D = Node3D.new()
	var ring: MeshInstance3D = MeshKit.textured_cyl(1.0, 1.1, 0.9, "stone_block", STONE, Vector3(0, 0.45, 0), 12)
	root.add_child(ring)
	_collision_only(Vector3(1.8, 0.9, 1.8), Vector3(0, 0.45, 0), root)
	# dark water surface inside
	var water_disc: MeshInstance3D = MeshKit.cyl_inst(0.82, 0.05, Color(0.12, 0.2, 0.28), Vector3(0, 0.72, 0), 12)
	root.add_child(water_disc)
	_pbox(Vector3(0.18, 2.3, 0.18), Vector3(-0.95, 1.15, 0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(0.18, 2.3, 0.18), Vector3(0.95, 1.15, 0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(2.3, 0.2, 0.2), Vector3(0, 2.3, 0), "wood", WOOD_DARK, root, 1.0)
	# little shingle roof over the well
	_pbox(Vector3(2.4, 0.12, 1.4), Vector3(0, 2.62, 0), "roof", ROOF, root, 1.6, false, Vector3(0, 0, 8))
	_pbox(Vector3(0.42, 0.55, 0.42), Vector3(0, 1.5, 0), "wood", WOOD, root, 1.0)  # bucket
	return root

static func lantern_post() -> Node3D:
	var root: Node3D = Node3D.new()
	_pbox(Vector3(0.16, 2.7, 0.16), Vector3(0, 1.35, 0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(0.5, 0.1, 0.5), Vector3(0, 0.06, 0), "stone_block", STONE, root, 1.0)
	_pbox(Vector3(0.7, 0.08, 0.12), Vector3(0.28, 2.66, 0), "wood", WOOD_DARK, root, 1.0)
	var lamp: MeshInstance3D = MeshKit.simple(Vector3(0.26, 0.34, 0.26), Color(1.0, 0.85, 0.5), Vector3(0.55, 2.42, 0), true)
	lamp.material_override = Materials.glow(Color(1.0, 0.78, 0.42), 2.0)
	root.add_child(lamp)
	_pbox(Vector3(0.34, 0.06, 0.34), Vector3(0.55, 2.62, 0), "metal", Color(0.3, 0.28, 0.26), root, 1.0)
	return root

static func tent(color: Color) -> Node3D:
	var root: Node3D = Node3D.new()
	var l: MeshInstance3D = MeshKit.textured_box(Vector3(0.14, 2.3, 3.2), "canvas", color, 1.6, Vector3(-1.0, 1.15, 0), Vector3(0, 0, 34))
	root.add_child(l)
	var r: MeshInstance3D = MeshKit.textured_box(Vector3(0.14, 2.3, 3.2), "canvas", color, 1.6, Vector3(1.0, 1.15, 0), Vector3(0, 0, -34))
	root.add_child(r)
	_pbox(Vector3(0.14, 1.8, 0.14), Vector3(0, 1.6, -1.6), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(2.6, 0.06, 3.2), Vector3(0, 0.06, 0), "canvas", color.darkened(0.2), root, 1.6)
	return root

static func ruin_pillar(height: float, broken: bool) -> Node3D:
	var root: Node3D = Node3D.new()
	var h: float = height if not broken else height * 0.55
	_pbox(Vector3(1.1, h, 1.1), Vector3(0, h / 2.0, 0), "stone_block", Color(0.82, 0.82, 0.8), root, 1.6, true)
	_pbox(Vector3(1.5, 0.4, 1.5), Vector3(0, h + 0.2, 0), "stone_block", Color(0.76, 0.76, 0.74), root, 1.6)
	_pbox(Vector3(1.4, 0.3, 1.4), Vector3(0, 0.15, 0), "stone_block", Color(0.7, 0.7, 0.68), root, 1.6)
	if broken:
		_pbox(Vector3(1.1, h * 0.5, 1.1), Vector3(1.7, 0.6, 0.8), "stone_block", Color(0.78, 0.78, 0.76), root, 1.6, false, Vector3(25, 30, 70))
		# mossy rubble
		var rubble: MeshInstance3D = MeshKit.rock_inst(41, 0.35, Color(0.6, 0.62, 0.58), Vector3(-0.9, 0.2, 0.7))
		root.add_child(rubble)
	return root

static func ruin_arch() -> Node3D:
	var root: Node3D = Node3D.new()
	var left: Node3D = ruin_pillar(4.2, false)
	left.position = Vector3(-2.4, 0, 0)
	root.add_child(left)
	var right: Node3D = ruin_pillar(4.2, false)
	right.position = Vector3(2.4, 0, 0)
	root.add_child(right)
	_pbox(Vector3(6.4, 1.0, 1.4), Vector3(0, 4.7, 0), "stone_block", Color(0.8, 0.8, 0.78), root, 1.6, true)
	_pbox(Vector3(1.2, 0.8, 1.5), Vector3(0, 5.6, 0), "stone_block", Color(0.72, 0.74, 0.76), root, 1.6)
	# carved rune keystone with a faint glow
	var rune: MeshInstance3D = MeshKit.simple(Vector3(0.5, 0.5, 0.12), Color(0.4, 0.8, 1.0), Vector3(0, 5.6, 0.78), true)
	rune.material_override = Materials.glow(Color(0.4, 0.8, 1.0), 0.9)
	root.add_child(rune)
	return root

static func ruin_wall(length: float) -> Node3D:
	var root: Node3D = Node3D.new()
	_pbox(Vector3(length, 2.2, 1.0), Vector3(0, 1.1, 0), "stone_block", Color(0.78, 0.78, 0.75), root, 1.6, true)
	_pbox(Vector3(length * 0.7, 0.5, 1.05), Vector3(0, 2.45, 0), "stone_block", Color(0.72, 0.72, 0.7), root, 1.6)
	return root

static func altar() -> Node3D:
	var root: Node3D = Node3D.new()
	_pbox(Vector3(2.4, 1.2, 1.4), Vector3(0, 0.6, 0), "stone_block", Color(0.74, 0.76, 0.8), root, 1.6, true)
	_pbox(Vector3(1.0, 0.25, 0.6), Vector3(0, 1.35, 0), "stone_block", Color(0.85, 0.82, 0.72), root, 1.0)
	var rune: MeshInstance3D = MeshKit.simple(Vector3(0.8, 0.7, 0.1), Color(0.5, 0.85, 1.0), Vector3(0, 0.7, 0.75), true)
	rune.material_override = Materials.portal(Color(0.45, 0.8, 1.0), 0.8)
	root.add_child(rune)
	return root

static func lighthouse() -> Node3D:
	var root: Node3D = Node3D.new()
	var tower: MeshInstance3D = MeshKit.textured_cyl(2.0, 2.6, 12.0, "stone_block", Color(0.92, 0.9, 0.86), Vector3(0, 6.0, 0), 12)
	root.add_child(tower)
	_collision_only(Vector3(3.4, 12.0, 3.4), Vector3(0, 6.0, 0), root)
	var band: MeshInstance3D = MeshKit.textured_cyl(2.32, 2.4, 1.6, "roof", ROOF, Vector3(0, 8.0, 0), 12)
	root.add_child(band)
	var gallery: MeshInstance3D = MeshKit.textured_cyl(2.1, 2.1, 0.3, "stone_block", STONE_DARK, Vector3(0, 12.1, 0), 12)
	root.add_child(gallery)
	var top: MeshInstance3D = MeshKit.textured_cyl(1.5, 1.6, 1.8, "metal", Color(0.4, 0.42, 0.5), Vector3(0, 13.1, 0), 10, Vector3.ZERO, 0.4)
	root.add_child(top)
	var lamp: MeshInstance3D = MeshKit.orb(0.8, Color(1.0, 0.9, 0.6), Vector3(0, 13.2, 0))
	lamp.material_override = Materials.glow(Color(1.0, 0.88, 0.55), 2.2)
	root.add_child(lamp)
	var beacon: OmniLight3D = OmniLight3D.new()
	beacon.light_color = Color(1.0, 0.9, 0.6)
	beacon.light_energy = 2.0
	beacon.omni_range = 14.0
	beacon.position = Vector3(0, 13.2, 0)
	root.add_child(beacon)
	_pbox(Vector3(1.4, 2.2, 0.3), Vector3(0, 1.1, 2.4), "wood", WOOD_DARK, root, 1.0, true)
	return root

static func waystone() -> Node3D:
	## Tall rune monolith on a stepped base, swirling portal glow.
	var root: Node3D = Node3D.new()
	_pbox(Vector3(2.0, 0.3, 1.6), Vector3(0, 0.15, 0), "stone_block", STONE_DARK, root, 1.4)
	_pbox(Vector3(1.4, 0.3, 1.1), Vector3(0, 0.45, 0), "stone_block", STONE, root, 1.4)
	_pbox(Vector3(1.2, 2.6, 0.8), Vector3(0, 2.0, 0), "stone_block", Color(0.55, 0.58, 0.66), root, 1.4, true)
	var cap: MeshInstance3D = MeshKit.textured_cyl(0.35, 0.6, 0.5, "stone_block", Color(0.5, 0.53, 0.62), Vector3(0, 3.5, 0), 6)
	root.add_child(cap)
	var rune: MeshInstance3D = MeshKit.simple(Vector3(0.7, 1.4, 0.1), Color(0.4, 0.8, 1.0), Vector3(0, 2.1, 0.44), true)
	rune.material_override = Materials.portal(Color(0.35, 0.8, 1.0), 1.0)
	root.add_child(rune)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.4, 0.8, 1.0)
	light.light_energy = 1.0
	light.omni_range = 6.0
	light.position = Vector3(0, 2.2, 0.8)
	root.add_child(light)
	return root

static func signpost() -> Node3D:
	var root: Node3D = Node3D.new()
	_pbox(Vector3(0.16, 2.0, 0.16), Vector3(0, 1.0, 0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(1.3, 0.5, 0.1), Vector3(0, 1.75, 0.02), "wood", WOOD, root, 1.0, false, Vector3(0, 0, 4))
	_pbox(Vector3(0.9, 0.4, 0.1), Vector3(0.1, 1.25, 0.02), "wood", WOOD, root, 1.0, false, Vector3(0, 0, -6))
	var nail: MeshInstance3D = MeshKit.simple(Vector3(0.06, 0.06, 0.04), Color(0.3, 0.28, 0.26), Vector3(-0.4, 1.78, 0.08))
	root.add_child(nail)
	return root

static func campfire() -> Node3D:
	var root: Node3D = Node3D.new()
	var i: int = 0
	while i < 7:
		var ang: float = float(i) * TAU / 7.0
		var stone: MeshInstance3D = MeshKit.rock_inst(60 + i, 0.26, Color(0.6, 0.58, 0.55),
			Vector3(cos(ang) * 0.85, 0.12, sin(ang) * 0.85))
		root.add_child(stone)
		i += 1
	var log1: MeshInstance3D = MeshKit.textured_cyl(0.12, 0.12, 1.2, "wood", WOOD_DARK, Vector3(0, 0.24, 0), 7, Vector3(0, 0, 84))
	root.add_child(log1)
	var log2: MeshInstance3D = MeshKit.textured_cyl(0.11, 0.11, 1.1, "wood", WOOD_DARK, Vector3(0, 0.3, 0), 7, Vector3(0, 50, 84))
	root.add_child(log2)
	# flame: two nested glowing cones + warm light
	var flame_outer: MeshInstance3D = MeshKit.cone_mesh_inst(0.38, 0.95, 7)
	flame_outer.position = Vector3(0, 0.85, 0)
	flame_outer.material_override = Materials.glow(Color(1.0, 0.5, 0.15), 2.2)
	root.add_child(flame_outer)
	var flame_inner: MeshInstance3D = MeshKit.cone_mesh_inst(0.2, 0.6, 6)
	flame_inner.position = Vector3(0, 0.78, 0)
	flame_inner.material_override = Materials.glow(Color(1.0, 0.85, 0.4), 3.0)
	root.add_child(flame_inner)
	var fire_light: OmniLight3D = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.6, 0.3)
	fire_light.light_energy = 1.8
	fire_light.omni_range = 8.0
	fire_light.position = Vector3(0, 1.0, 0)
	root.add_child(fire_light)
	root.set_meta("flame_node", flame_outer)
	root.set_meta("flame_light", fire_light)
	return root

static func dock_hut() -> Node3D:
	return house(4.5, 4.0, Color(0.82, 0.76, 0.68), Color(0.5, 0.55, 0.62))

static func palisade_ring(radius: float) -> Node3D:
	## v2/v3 village wall: sharpened logs with cross-braces and a south gate.
	var root: Node3D = Node3D.new()
	root.name = "Palisade"
	var logs: int = 52
	var i: int = 0
	while i < logs:
		var ang: float = float(i) * TAU / float(logs)
		var gap: bool = absf(wrapf(ang - PI * 0.5, -PI, PI)) < 0.22  # south gate
		if not gap:
			var x: float = cos(ang) * radius
			var z: float = sin(ang) * radius
			var log_m: MeshInstance3D = MeshKit.textured_cyl(0.28, 0.32, 3.6, "bark", Color(0.9, 0.85, 0.8), Vector3(x, 1.8, z), 7)
			root.add_child(log_m)
			_collision_only(Vector3(0.55, 3.4, 0.55), Vector3(x, 1.7, z), root)
			var tip: MeshInstance3D = MeshKit.textured_cyl(0.02, 0.28, 0.7, "bark", Color(0.8, 0.75, 0.7), Vector3(x, 3.95, z), 7)
			root.add_child(tip)
			# horizontal brace connecting to the next log
			if i % 2 == 0 and absf(wrapf(ang + TAU / float(logs) - PI * 0.5, -PI, PI)) > 0.22:
				var ang2: float = ang + TAU / float(logs) * 2.0
				var from: Vector3 = Vector3(x, 2.6, z)
				var to: Vector3 = Vector3(cos(ang2) * radius, 2.6, sin(ang2) * radius)
				_beam(from, to, 0.12, WOOD_DARK, root)
		i += 1
	# gate: two stout posts, crossbeam, hanging pennants
	_pbox(Vector3(0.9, 4.4, 0.9), Vector3(-sin(0.22) * radius, 2.2, cos(0.22) * radius), "wood", WOOD_DARK, root, 1.0, true)
	_pbox(Vector3(0.9, 4.4, 0.9), Vector3(sin(0.22) * radius, 2.2, cos(0.22) * radius), "wood", WOOD_DARK, root, 1.0, true)
	_pbox(Vector3(2.0 * sin(0.22) * radius + 1.4, 0.6, 0.8), Vector3(0.0, 4.5, cos(0.22) * radius), "wood", WOOD_DARK, root, 1.0)
	var banner_l: MeshInstance3D = MeshKit.simple(Vector3(0.7, 1.4, 0.06), Color(0.6, 0.18, 0.18), Vector3(-sin(0.22) * radius * 0.75, 3.4, cos(0.22) * radius + 0.5))
	banner_l.material_override = Materials.banner(Color(0.62, 0.2, 0.2))
	root.add_child(banner_l)
	var banner_r: MeshInstance3D = MeshKit.simple(Vector3(0.7, 1.4, 0.06), Color(0.6, 0.18, 0.18), Vector3(sin(0.22) * radius * 0.75, 3.4, cos(0.22) * radius + 0.5))
	banner_r.material_override = Materials.banner(Color(0.62, 0.2, 0.2))
	root.add_child(banner_r)
	return root

static func banner_pole(color: Color) -> Node3D:
	## Free-standing village pennant.
	var root: Node3D = Node3D.new()
	_pbox(Vector3(0.14, 3.4, 0.14), Vector3(0, 1.7, 0), "wood", WOOD_DARK, root, 1.0)
	_pbox(Vector3(1.0, 0.1, 0.1), Vector3(0.45, 3.3, 0), "wood", WOOD_DARK, root, 1.0)
	var flag: MeshInstance3D = MeshKit.simple(Vector3(0.9, 1.1, 0.05), color, Vector3(0.5, 2.7, 0))
	flag.material_override = Materials.banner(color)
	root.add_child(flag)
	return root
