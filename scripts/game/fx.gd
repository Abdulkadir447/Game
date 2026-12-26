extends RefCounted
## Short-lived visual effects: floating damage numbers, hit bursts, slash
## arcs, telegraph rings, level-up pillars. Everything frees itself, so
## callers never manage lifetimes. Capped to keep draw calls low.

static var _active_numbers: int = 0
const MAX_NUMBERS: int = 24

static func _headless() -> bool:
	## Under the headless/dummy renderer (CI smoke tests) particle and
	## transient-mesh VFX are skipped: the dummy rasteriser is crash-prone
	## for CPUParticles3D and the effects are invisible there anyway.
	return DisplayServer.get_name() == "headless"

static func _world_root() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	if tree.current_scene != null:
		return tree.current_scene
	return tree.root

static func damage_number(pos: Vector3, text: String, color: Color, big: bool = false) -> void:
	if _headless():
		return
	if _active_numbers >= MAX_NUMBERS:
		return
	var root: Node = _world_root()
	if root == null:
		return
	_active_numbers += 1
	var l: Label3D = Label3D.new()
	l.text = text
	l.font_size = 48 if big else 32
	l.modulate = color
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.006
	l.position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.3), randf_range(-0.3, 0.3))
	root.add_child(l)
	var tree: SceneTree = l.get_tree()
	if tree == null:
		l.queue_free()
		_active_numbers -= 1
		return
	var tween: Tween = l.create_tween()
	tween.set_parallel(true)
	tween.tween_property(l, "position", l.position + Vector3(0, 1.4, 0), 0.7)
	tween.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.15)
	tween.finished.connect(func() -> void:
		_active_numbers -= 1
		if is_instance_valid(l):
			l.queue_free())

static func burst(pos: Vector3, color: Color, amount: int = 12, speed: float = 3.0) -> void:
	if _headless():
		return
	var root: Node = _world_root()
	if root == null:
		return
	var p: CPUParticles3D = CPUParticles3D.new()
	p.one_shot = true
	p.amount = clampi(amount, 4, 24)
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.mesh = _spark_mesh(color)
	p.position = pos
	root.add_child(p)
	p.emitting = true
	var tree: SceneTree = p.get_tree()
	if tree != null:
		tree.create_timer(1.2).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free())

static func _spark_mesh(color: Color) -> Mesh:
	## v3: soft glowing motes instead of cubes.
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.8
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	return quad

static func slash_arc(pos: Vector3, yaw: float, color: Color, radius: float = 1.2) -> void:
	if _headless():
		return
	var root: Node = _world_root()
	if root == null:
		return
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(radius * 1.6, radius * 1.1)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_inst.mesh = quad
	mesh_inst.material_override = mat
	mesh_inst.position = pos + Vector3(0, 1.0, 0)
	mesh_inst.rotation = Vector3(-0.5, yaw, 0.35)
	root.add_child(mesh_inst)
	var tween: Tween = mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mesh_inst):
			mesh_inst.queue_free())

static func ring_telegraph(pos: Vector3, radius: float, duration: float, color: Color) -> void:
	if _headless():
		return
	## Flat growing ring warning of an incoming area attack.
	var root: Node = _world_root()
	if root == null:
		return
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var torus: CylinderMesh = CylinderMesh.new()
	torus.top_radius = radius
	torus.bottom_radius = radius
	torus.height = 0.06
	torus.radial_segments = 20
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_inst.mesh = torus
	mesh_inst.material_override = mat
	mesh_inst.position = pos + Vector3(0, 0.08, 0)
	mesh_inst.scale = Vector3(0.3, 1.0, 0.3)
	root.add_child(mesh_inst)
	var tween: Tween = mesh_inst.create_tween()
	tween.tween_property(mesh_inst, "scale", Vector3(1, 1, 1), duration)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mesh_inst):
			mesh_inst.queue_free())

static func level_up_pillar(pos: Vector3) -> void:
	if _headless():
		return
	var root: Node = _world_root()
	if root == null:
		return
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 1.3
	cyl.height = 5.0
	cyl.radial_segments = 12
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.45, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat
	mesh_inst.position = pos + Vector3(0, 2.5, 0)
	root.add_child(mesh_inst)
	var tween: Tween = mesh_inst.create_tween()
	tween.tween_property(mesh_inst, "scale", Vector3(1.4, 1.15, 1.4), 0.4)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.9)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mesh_inst):
			mesh_inst.queue_free())
	burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.45), 18, 4.0)

static func hit_flash(mesh: MeshInstance3D, flash_color: Color = Color(1, 1, 1)) -> void:
	if mesh == null or not is_instance_valid(mesh):
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = flash_color
	var original: Material = mesh.material_override
	var sm: ShaderMaterial = original as ShaderMaterial
	if sm != null:
		# v3 character shader: use its own flash uniform, no material swap
		var prev_flash = sm.get_shader_parameter("flash")
		sm.set_shader_parameter("flash", 1.0)
		var tree_s: SceneTree = mesh.get_tree()
		if tree_s == null:
			return
		tree_s.create_timer(0.1).timeout.connect(func() -> void:
			if is_instance_valid(mesh):
				var cur: ShaderMaterial = mesh.material_override as ShaderMaterial
				if cur != null:
					cur.set_shader_parameter("flash", prev_flash if prev_flash != null else 0.0))
		return
	mesh.material_override = mat
	var tree: SceneTree = mesh.get_tree()
	if tree == null:
		return
	tree.create_timer(0.1).timeout.connect(func() -> void:
		if is_instance_valid(mesh):
			mesh.material_override = original)
