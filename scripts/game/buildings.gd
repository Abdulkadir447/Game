extends RefCounted
## Procedural buildings and structures for Aether Isle. Everything is built
## from primitive meshes with flat materials; walls carry box collision so the
## player walks in through real door openings. Interiors are open-front boxes
## (floor, rug, furniture) — no scene switching, no portals.

const Decor = preload("res://scripts/game/decor.gd")

const WOOD: Color = Color(0.45, 0.32, 0.2)
const WOOD_DARK: Color = Color(0.32, 0.22, 0.14)
const PLASTER: Color = Color(0.85, 0.8, 0.7)
const ROOF: Color = Color(0.55, 0.28, 0.22)
const ROOF_SHINGLE: Color = Color(0.4, 0.24, 0.2)
const STONE: Color = Color(0.55, 0.53, 0.5)
const STONE_DARK: Color = Color(0.4, 0.38, 0.37)
const GOLD_TRIM: Color = Color(0.85, 0.71, 0.42)

static func _solid(size: Vector3, pos: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var mi: MeshInstance3D = Decor.box(size, color)
	mi.position = pos
	parent.add_child(mi)
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	parent.add_child(body)
	return mi

static func _visual(size: Vector3, pos: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var mi: MeshInstance3D = Decor.box(size, color)
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _collision_only(size: Vector3, pos: Vector3, parent: Node3D) -> void:
	## Invisible box collider (no mesh) for round/oddly shaped props.
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	parent.add_child(body)

# ---------------------------------------------------------------------------
# House with an open door and a simple walk-in interior.
# ---------------------------------------------------------------------------
static func house(width: float, depth: float, wall_color: Color, roof_color: Color, two_storey: bool = false) -> Node3D:
	var root: Node3D = Node3D.new()
	var wall_h: float = 2.6 if not two_storey else 4.6
	var t: float = 0.3
	# floor + rug
	_solid(Vector3(width, 0.3, depth), Vector3(0, 0.15, 0), WOOD_DARK, root)
	_visual(Vector3(width * 0.4, 0.06, depth * 0.4), Vector3(0, 0.33, 0), Color(0.6, 0.25, 0.25), root)
	# walls: back, left, right; front has a door gap in the middle
	_solid(Vector3(width, wall_h, t), Vector3(0, wall_h / 2.0 + 0.3, -depth / 2.0), wall_color, root)
	_solid(Vector3(t, wall_h, depth), Vector3(-width / 2.0, wall_h / 2.0 + 0.3, 0), wall_color, root)
	_solid(Vector3(t, wall_h, depth), Vector3(width / 2.0, wall_h / 2.0 + 0.3, 0), wall_color, root)
	var door_w: float = 1.4
	var front_w: float = (width - door_w) / 2.0
	_solid(Vector3(front_w, wall_h, t), Vector3(-(door_w + front_w) / 2.0, wall_h / 2.0 + 0.3, depth / 2.0), wall_color, root)
	_solid(Vector3(front_w, wall_h, t), Vector3((door_w + front_w) / 2.0, wall_h / 2.0 + 0.3, depth / 2.0), wall_color, root)
	_visual(Vector3(door_w, 0.5, t), Vector3(0, wall_h + 0.05, depth / 2.0), wall_color, root)
	# roof: two sloped slabs
	var roof_y: float = wall_h + 0.3
	var slab_l: MeshInstance3D = Decor.box(Vector3(width * 0.62, 0.24, depth + 0.8), roof_color)
	slab_l.position = Vector3(-width * 0.26, roof_y + width * 0.14, 0)
	slab_l.rotation.z = 0.5
	root.add_child(slab_l)
	var slab_r: MeshInstance3D = Decor.box(Vector3(width * 0.62, 0.24, depth + 0.8), roof_color)
	slab_r.position = Vector3(width * 0.26, roof_y + width * 0.14, 0)
	slab_r.rotation.z = -0.5
	root.add_child(slab_r)
	_visual(Vector3(1.0, 0.8, 1.0), Vector3(width * 0.25, roof_y + 1.0, -depth * 0.2), STONE_DARK, root)  # chimney
	# interior: table, stool, bed, shelf
	_visual(Vector3(1.2, 0.12, 0.8), Vector3(-width * 0.22, 0.95, -depth * 0.2), WOOD, root)
	_visual(Vector3(0.12, 0.65, 0.12), Vector3(-width * 0.22 - 0.45, 0.6, -depth * 0.2 - 0.25), WOOD_DARK, root)
	_visual(Vector3(0.12, 0.65, 0.12), Vector3(-width * 0.22 + 0.45, 0.6, -depth * 0.2 + 0.25), WOOD_DARK, root)
	_visual(Vector3(0.8, 0.45, 1.6), Vector3(width * 0.28, 0.55, -depth * 0.15), Color(0.5, 0.35, 0.4), root)  # bed
	_visual(Vector3(0.82, 0.12, 0.5), Vector3(width * 0.28, 0.82, -depth * 0.55 + 0.2), Color(0.85, 0.82, 0.75), root)  # pillow
	_visual(Vector3(1.4, 0.1, 0.4), Vector3(0, 1.7, -depth / 2.0 + 0.25), WOOD_DARK, root)  # shelf
	_visual(Vector3(0.25, 0.3, 0.2), Vector3(-0.4, 1.9, -depth / 2.0 + 0.25), Color(0.7, 0.3, 0.3), root)
	_visual(Vector3(0.2, 0.35, 0.2), Vector3(0.3, 1.92, -depth / 2.0 + 0.25), Color(0.3, 0.5, 0.7), root)
	return root

# ---------------------------------------------------------------------------
static func inn() -> Node3D:
	var root: Node3D = house(10.0, 8.0, Color(0.82, 0.74, 0.62), ROOF, true)
	# sign
	_visual(Vector3(0.15, 1.0, 0.15), Vector3(-2.2, 2.4, 4.4), WOOD_DARK, root)
	_visual(Vector3(1.6, 0.8, 0.12), Vector3(-2.2, 3.0, 4.4), Color(0.25, 0.2, 0.15), root)
	_visual(Vector3(1.2, 0.45, 0.14), Vector3(-2.2, 3.0, 4.42), GOLD_TRIM, root)
	# counter + barrels
	_solid(Vector3(3.0, 1.1, 0.7), Vector3(2.6, 0.85, -2.2), WOOD, root)
	var b1: MeshInstance3D = Decor.cyl(0.5, 1.1, WOOD_DARK)
	b1.position = Vector3(-3.4, 0.85, -2.8)
	root.add_child(b1)
	var b2: MeshInstance3D = Decor.cyl(0.45, 1.0, WOOD_DARK)
	b2.position = Vector3(-3.3, 0.8, -1.6)
	root.add_child(b2)
	# rooms upstairs suggestion: second floor lip
	_visual(Vector3(9.4, 0.25, 7.4), Vector3(0, 2.9, 0), WOOD_DARK, root)
	return root

static func shop() -> Node3D:
	var root: Node3D = house(7.0, 6.0, Color(0.72, 0.76, 0.66), Color(0.3, 0.4, 0.5))
	_solid(Vector3(4.0, 1.0, 0.8), Vector3(0, 0.8, -1.8), WOOD, root)  # counter
	_visual(Vector3(1.8, 0.6, 0.3), Vector3(0, 2.3, -2.6), GOLD_TRIM, root)  # sign
	# goods
	_visual(Vector3(0.5, 0.6, 0.5), Vector3(-2.4, 0.6, -2.3), Color(0.6, 0.3, 0.3), root)
	_visual(Vector3(0.5, 0.5, 0.5), Vector3(2.4, 0.55, -2.3), Color(0.3, 0.5, 0.6), root)
	_visual(Vector3(0.4, 0.4, 0.4), Vector3(2.5, 0.5, -1.4), Color(0.6, 0.55, 0.3), root)
	return root

static func smithy() -> Node3D:
	var root: Node3D = house(6.0, 5.0, Color(0.5, 0.42, 0.38), Color(0.3, 0.26, 0.26))
	# forge glow
	var glow: MeshInstance3D = Decor.box(Vector3(1.6, 1.2, 1.2), Color(1.0, 0.5, 0.15), true)
	glow.position = Vector3(-1.8, 0.9, -1.6)
	root.add_child(glow)
	_visual(Vector3(1.8, 0.3, 1.4), Vector3(-1.8, 1.65, -1.6), STONE_DARK, root)
	# anvil
	_solid(Vector3(1.0, 0.4, 0.5), Vector3(1.2, 0.75, -0.8), Color(0.25, 0.25, 0.28), root)
	_visual(Vector3(0.5, 0.5, 0.4), Vector3(1.2, 0.5, -0.8), WOOD_DARK, root)
	# weapon rack
	_visual(Vector3(1.6, 0.12, 0.12), Vector3(1.6, 1.8, 0.9), WOOD, root)
	_visual(Vector3(1.6, 0.12, 0.12), Vector3(1.6, 1.2, 0.9), WOOD, root)
	_visual(Vector3(0.1, 1.0, 0.08), Vector3(1.2, 1.6, 0.9), Color(0.7, 0.7, 0.75), root)
	_visual(Vector3(0.1, 0.9, 0.08), Vector3(1.9, 1.55, 0.9), Color(0.7, 0.7, 0.75), root)
	return root

static func temple() -> Node3D:
	var root: Node3D = Node3D.new()
	# open temple: platform, columns, altar
	_solid(Vector3(9.0, 0.4, 8.0), Vector3(0, 0.2, 0), STONE, root)
	var col_positions: Array = [Vector3(-3.4, 0, -3.0), Vector3(3.4, 0, -3.0), Vector3(-3.4, 0, 3.0), Vector3(3.4, 0, 3.0)]
	for cp in col_positions:
		var c: MeshInstance3D = Decor.cyl(0.45, 3.4, Color(0.88, 0.86, 0.8))
		c.position = cp + Vector3(0, 2.1, 0)
		root.add_child(c)
		_solid(Vector3(0.8, 3.4, 0.8), cp + Vector3(0, 2.1, 0), Color(0.88, 0.86, 0.8), root)
	_solid(Vector3(3.0, 1.1, 1.2), Vector3(0, 0.95, -2.2), Color(0.9, 0.88, 0.82), root)  # altar
	var flame: MeshInstance3D = Decor.sphere(0.35, Color(1.0, 0.85, 0.4), 6)
	flame.position = Vector3(0, 1.8, -2.2)
	flame.material_override = Decor.flat_material(Color(1.0, 0.85, 0.4), true)
	root.add_child(flame)
	# roof disk
	var roof: MeshInstance3D = Decor.cyl(4.6, 0.4, Color(0.75, 0.72, 0.65), 10)
	roof.position = Vector3(0, 4.0, 0)
	root.add_child(roof)
	_visual(Vector3(1.4, 1.4, 0.3), Vector3(0, 3.6, 3.2), GOLD_TRIM, root)  # sun emblem
	return root

static func farm_field() -> Node3D:
	var root: Node3D = Node3D.new()
	# crop rows
	var i: int = 0
	while i < 5:
		_visual(Vector3(10.0, 0.25, 0.9), Vector3(0, 0.42, -3.0 + float(i) * 1.5), Color(0.7, 0.6, 0.28), root)
		i += 1
	# fence perimeter
	_fence_segment(Vector3(-6, 0, -4.6), 12.0, false, root)
	_fence_segment(Vector3(-6, 0, 4.6), 12.0, false, root)
	_fence_segment(Vector3(-6, 0, -4.6), 9.2, true, root)
	_fence_segment(Vector3(6, 0, -4.6), 9.2, true, root)
	# scarecrow
	_visual(Vector3(0.14, 1.8, 0.14), Vector3(4.2, 1.1, -3.4), WOOD_DARK, root)
	_visual(Vector3(1.2, 0.12, 0.12), Vector3(4.2, 1.6, -3.4), WOOD_DARK, root)
	_visual(Vector3(0.5, 0.5, 0.5), Vector3(4.2, 2.1, -3.4), Color(0.8, 0.7, 0.4), root)
	return root

static func _fence_segment(from: Vector3, length: float, along_z: bool, parent: Node3D) -> void:
	var posts: int = int(length / 2.0) + 1
	var i: int = 0
	while i < posts:
		var pos: Vector3 = from + (Vector3(0, 0, float(i) * 2.0) if along_z else Vector3(float(i) * 2.0, 0, 0))
		_visual(Vector3(0.16, 1.0, 0.16), pos + Vector3(0, 0.5, 0), WOOD, parent)
		i += 1
	var mid: Vector3 = from + (Vector3(0, 0, length / 2.0) if along_z else Vector3(length / 2.0, 0, 0))
	var size: Vector3 = Vector3(0.1, 0.12, length) if along_z else Vector3(length, 0.12, 0.1)
	_visual(size, mid + Vector3(0, 0.75, 0), WOOD, parent)

static func dock_pier() -> Node3D:
	var root: Node3D = Node3D.new()
	_solid(Vector3(3.0, 0.3, 16.0), Vector3(0, 0.6, 0), WOOD, root)
	var i: int = 0
	while i < 4:
		var z: float = -7.0 + float(i) * 4.6
		_visual(Vector3(0.35, 2.4, 0.35), Vector3(-1.3, 0.0, z), WOOD_DARK, root)
		_visual(Vector3(0.35, 2.4, 0.35), Vector3(1.3, 0.0, z), WOOD_DARK, root)
		i += 1
	_visual(Vector3(1.2, 0.5, 1.2), Vector3(0.6, 1.0, -5.5), Color(0.35, 0.45, 0.6), root)  # tackle crate
	return root

static func well() -> Node3D:
	var root: Node3D = Node3D.new()
	var ring: MeshInstance3D = Decor.cyl(1.1, 0.9, STONE, 10)
	ring.position = Vector3(0, 0.45, 0)
	root.add_child(ring)
	_collision_only(Vector3(1.8, 0.9, 1.8), Vector3(0, 0.45, 0), root)  # collision only
	_visual(Vector3(0.2, 2.2, 0.2), Vector3(-0.9, 1.1, 0), WOOD_DARK, root)
	_visual(Vector3(0.2, 2.2, 0.2), Vector3(0.9, 1.1, 0), WOOD_DARK, root)
	_visual(Vector3(2.2, 0.2, 0.2), Vector3(0, 2.2, 0), WOOD_DARK, root)
	_visual(Vector3(0.5, 0.6, 0.5), Vector3(0, 1.4, 0), WOOD, root)  # bucket
	return root

static func lantern_post() -> Node3D:
	var root: Node3D = Node3D.new()
	_visual(Vector3(0.18, 2.6, 0.18), Vector3(0, 1.3, 0), WOOD_DARK, root)
	var lamp: MeshInstance3D = Decor.box(Vector3(0.4, 0.5, 0.4), Color(1.0, 0.85, 0.5), true)
	lamp.position = Vector3(0, 2.75, 0)
	root.add_child(lamp)
	return root

static func tent(color: Color) -> Node3D:
	var root: Node3D = Node3D.new()
	var l: MeshInstance3D = Decor.box(Vector3(0.16, 2.2, 3.2), color)
	l.position = Vector3(-1.0, 1.1, 0)
	l.rotation.z = 0.6
	root.add_child(l)
	var r: MeshInstance3D = Decor.box(Vector3(0.16, 2.2, 3.2), color)
	r.position = Vector3(1.0, 1.1, 0)
	r.rotation.z = -0.6
	root.add_child(r)
	_visual(Vector3(0.14, 1.6, 0.14), Vector3(0, 1.5, -1.5), WOOD_DARK, root)
	return root

static func ruin_pillar(height: float, broken: bool) -> Node3D:
	var root: Node3D = Node3D.new()
	var h: float = height if not broken else height * 0.55
	_solid(Vector3(1.1, h, 1.1), Vector3(0, h / 2.0, 0), Color(0.6, 0.6, 0.58), root)
	_visual(Vector3(1.5, 0.4, 1.5), Vector3(0, h + 0.2, 0), Color(0.55, 0.55, 0.53), root)
	if broken:
		var fallen: MeshInstance3D = Decor.box(Vector3(1.1, h * 0.5, 1.1), Color(0.58, 0.58, 0.56))
		fallen.position = Vector3(1.6, 0.6, 0.8)
		fallen.rotation = Vector3(0.3, 0.4, 1.2)
		root.add_child(fallen)
	return root

static func ruin_arch() -> Node3D:
	var root: Node3D = Node3D.new()
	var left: Node3D = ruin_pillar(4.2, false)
	left.position = Vector3(-2.4, 0, 0)
	root.add_child(left)
	var right: Node3D = ruin_pillar(4.2, false)
	right.position = Vector3(2.4, 0, 0)
	root.add_child(right)
	_solid(Vector3(6.4, 1.0, 1.4), Vector3(0, 4.7, 0), Color(0.58, 0.58, 0.55), root)
	_visual(Vector3(1.2, 0.8, 1.5), Vector3(0, 5.5, 0), Color(0.5, 0.52, 0.55), root)  # keystone
	return root

static func ruin_wall(length: float) -> Node3D:
	var root: Node3D = Node3D.new()
	_solid(Vector3(length, 2.2, 1.0), Vector3(0, 1.1, 0), Color(0.55, 0.55, 0.52), root)
	_visual(Vector3(length * 0.7, 0.5, 1.05), Vector3(0, 2.4, 0), Color(0.5, 0.5, 0.48), root)
	return root

static func altar() -> Node3D:
	var root: Node3D = Node3D.new()
	_solid(Vector3(2.4, 1.2, 1.4), Vector3(0, 0.6, 0), Color(0.5, 0.52, 0.55), root)
	_visual(Vector3(1.0, 0.25, 0.6), Vector3(0, 1.32, 0), Color(0.75, 0.72, 0.6), root)
	return root

static func lighthouse() -> Node3D:
	var root: Node3D = Node3D.new()
	var tower: MeshInstance3D = Decor.cyl(2.2, 12.0, Color(0.82, 0.8, 0.75), 10)
	tower.position = Vector3(0, 6.0, 0)
	root.add_child(tower)
	_collision_only(Vector3(3.2, 12.0, 3.2), Vector3(0, 6.0, 0), root)  # collision core
	var band: MeshInstance3D = Decor.cyl(2.3, 1.4, Color(0.6, 0.3, 0.25), 10)
	band.position = Vector3(0, 8.0, 0)
	root.add_child(band)
	var top: MeshInstance3D = Decor.cyl(1.6, 2.2, Color(0.3, 0.32, 0.38), 8)
	top.position = Vector3(0, 13.1, 0)
	root.add_child(top)
	var lamp: MeshInstance3D = Decor.sphere(0.9, Color(0.5, 0.5, 0.55), 8)
	lamp.position = Vector3(0, 13.2, 0)
	root.add_child(lamp)
	_solid(Vector3(1.4, 2.2, 0.3), Vector3(0, 1.1, 2.1), WOOD_DARK, root)  # door
	return root

static func waystone() -> Node3D:
	var root: Node3D = Node3D.new()
	_solid(Vector3(1.2, 2.6, 0.8), Vector3(0, 1.3, 0), Color(0.45, 0.48, 0.55), root)
	var rune: MeshInstance3D = Decor.box(Vector3(0.7, 1.4, 0.1), Color(0.4, 0.8, 1.0), true)
	rune.position = Vector3(0, 1.5, 0.42)
	root.add_child(rune)
	return root

static func signpost() -> Node3D:
	var root: Node3D = Node3D.new()
	_visual(Vector3(0.16, 1.9, 0.16), Vector3(0, 0.95, 0), WOOD_DARK, root)
	_visual(Vector3(1.3, 0.5, 0.1), Vector3(0, 1.6, 0), WOOD, root)
	return root

static func campfire() -> Node3D:
	var root: Node3D = Node3D.new()
	var i: int = 0
	while i < 5:
		var ang: float = float(i) * TAU / 5.0
		var stone: MeshInstance3D = Decor.box(Vector3(0.4, 0.3, 0.4), STONE)
		stone.position = Vector3(cos(ang) * 0.8, 0.15, sin(ang) * 0.8)
		root.add_child(stone)
		i += 1
	var log1: MeshInstance3D = Decor.box(Vector3(1.2, 0.25, 0.25), WOOD_DARK)
	log1.position = Vector3(0, 0.28, 0)
	log1.rotation.y = 0.5
	root.add_child(log1)
	var flame: MeshInstance3D = Decor.cone(0.4, 0.9, Color(1.0, 0.6, 0.2), 6)
	flame.position = Vector3(0, 0.75, 0)
	flame.material_override = Decor.flat_material(Color(1.0, 0.6, 0.2), true)
	root.add_child(flame)
	root.set_meta("flame_node", flame)
	return root

static func dock_hut() -> Node3D:
	return house(4.5, 4.0, Color(0.6, 0.55, 0.5), Color(0.35, 0.4, 0.45))


static func palisade_ring(radius: float) -> Node3D:
	## v2 village wall: pointed logs in a ring with a south gate gap.
	var root: Node3D = Node3D.new()
	root.name = "Palisade"
	var logs: int = 44
	var i: int = 0
	while i < logs:
		var ang: float = float(i) * TAU / float(logs)
		var gap: bool = absf(wrapf(ang - PI * 0.5, -PI, PI)) < 0.22  # south gate
		if not gap:
			var log: MeshInstance3D = _solid(Vector3(0.55, 3.4, 0.55), Vector3(cos(ang) * radius, 1.7, sin(ang) * radius), Color(0.45, 0.33, 0.2), root)
			log.rotation.y = -ang
			var tip: MeshInstance3D = _visual(Vector3(0.4, 0.5, 0.4), Vector3(cos(ang) * radius, 3.65, sin(ang) * radius), Color(0.38, 0.28, 0.17), root)
			tip.rotation.y = -ang
		i += 1
	# gate posts
	var left_post: MeshInstance3D = _solid(Vector3(0.8, 4.2, 0.8), Vector3(-sin(0.22) * radius, 2.1, cos(0.22) * radius), Color(0.4, 0.29, 0.18), root)
	var right_post: MeshInstance3D = _solid(Vector3(0.8, 4.2, 0.8), Vector3(sin(0.22) * radius, 2.1, cos(0.22) * radius), Color(0.4, 0.29, 0.18), root)
	# crossbeam above the gate
	var beam: MeshInstance3D = _visual(Vector3(2.0 * sin(0.22) * radius + 1.2, 0.6, 0.7), Vector3(0.0, 4.3, cos(0.22) * radius), Color(0.36, 0.26, 0.16), root)
	return root
