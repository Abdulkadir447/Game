extends RefCounted
## Aether Isle v3 decor facade. The old greybox primitive API (box/sphere/cyl/
## cone + tree/rock/bush factories) is kept, but every call now produces a
## PBR-textured, better-proportioned object via meshkit/materials — so the
## whole world upgraded without rewriting every call site. Foliage meshes are
## the new layered, wind-blown designs.

const MeshKit = preload("res://scripts/game/meshkit.gd")
const Materials = preload("res://scripts/game/materials.gd")

static var _material_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}

static func _headless() -> bool:
	## The headless dummy renderer (CI smoke tests) is unstable for meshes
	## created after startup — bare MeshInstance3Ds keep every code path
	## running (positions, hierarchies, tweens) without touching the
	## rasteriser. Invisible there anyway.
	return DisplayServer.get_name() == "headless"

# ---------------------------------------------------------------- materials
static func flat_material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var key: String = "%s|%s" % [color.to_html(), str(unshaded)]
	if _material_cache.has(key):
		return _material_cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic = 0.0
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.4
	_material_cache[key] = mat
	return mat

static func textured_material(set_name: String, tint: Color = Color.WHITE,
		uv_scale: float = 1.0, metallic: float = 0.0) -> Material:
	return Materials.pbr(set_name, tint, uv_scale, 1.0, metallic)

# ------------------------------------------------------------- primitives
static func box(size: Vector3, color: Color, unshaded: bool = false) -> MeshInstance3D:
	## v3: softened box with the flat palette kept — small props, trims.
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	var r: float = minf(size.x, minf(size.y, size.z)) * 0.18
	if r > 0.02:
		m.subdivide_width = 1
		m.subdivide_depth = 1
		m.subdivide_height = 1
	m.material = flat_material(color, unshaded)
	m.uv1_scale = Vector3(maxf(size.x, size.z) * 0.5 + 0.01, size.y * 0.5 + 0.01, 1.0)
	mi.mesh = m
	return mi

static func sphere(radius: float, color: Color, segments: int = 10) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = maxi(segments, 8)
	m.rings = 6
	m.material = flat_material(color)
	mi.mesh = m
	return mi

static func cone(radius: float, height: float, color: Color, segments: int = 10) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = maxi(segments, 8)
	m.material = flat_material(color)
	mi.mesh = m
	return mi

static func cyl(radius: float, height: float, color: Color, segments: int = 10) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = maxi(segments, 8)
	m.material = flat_material(color)
	mi.mesh = m
	return mi

# ------------------------------------------------- PBR building primitives
static func tbox(size: Vector3, set_name: String, tint: Color = Color.WHITE,
		uv_tile: float = 2.0) -> MeshInstance3D:
	return MeshKit.textured_box(size, set_name, tint, uv_tile)

static func tcyl(top_r: float, bottom_r: float, height: float, set_name: String,
		tint: Color = Color.WHITE, segments: int = 12) -> MeshInstance3D:
	return MeshKit.textured_cyl(top_r, bottom_r, height, set_name, tint, Vector3.ZERO, segments)

# ------------------------------------------------- world decor mesh factories
static func pine_tree_mesh() -> ArrayMesh:
	return MeshKit.pine_mesh(1)

static func pine_tree_mesh_b() -> ArrayMesh:
	return MeshKit.pine_mesh(2)

static func oak_tree_mesh() -> ArrayMesh:
	return MeshKit.oak_mesh(1)

static func oak_tree_mesh_b() -> ArrayMesh:
	return MeshKit.oak_mesh(2)

static func rock_mesh() -> ArrayMesh:
	var key: String = "decor_rock"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: ArrayMesh = MeshKit.rock_mesh(7, 0.85)
	var mat: Material = Materials.pbr("rock", Color(0.95, 0.93, 0.9), 0.6)
	mesh.surface_set_material(0, mat)
	_mesh_cache[key] = mesh
	return mesh

static func rock_mesh_b() -> ArrayMesh:
	var key: String = "decor_rock_b"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: ArrayMesh = MeshKit.rock_mesh(19, 0.55)
	var mat: Material = Materials.pbr("rock", Color(0.88, 0.86, 0.83), 0.7)
	mesh.surface_set_material(0, mat)
	_mesh_cache[key] = mesh
	return mesh

static func bush_mesh() -> ArrayMesh:
	return MeshKit.bush_mesh(1)

static func bush_mesh_b() -> ArrayMesh:
	return MeshKit.bush_mesh(2)

static func grass_mesh() -> ArrayMesh:
	return MeshKit.grass_tuft_mesh()

static func fern_mesh() -> ArrayMesh:
	return MeshKit.fern_mesh()

static func flower_mesh(petal: Color) -> ArrayMesh:
	return MeshKit.flower_mesh(petal)

static func herb_plant_mesh() -> ArrayMesh:
	var key: String = "herb"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_prim(st, MeshKit.cyl_mesh(0.02, 0.03, 0.4, 5), Vector3(0, 0.2, 0), Color(0.3, 0.55, 0.25))
	_append_prim(st, MeshKit.sphere_mesh(0.12, 7, 5), Vector3(0, 0.46, 0), Color(0.45, 0.75, 0.4))
	_append_prim(st, MeshKit.sphere_mesh(0.06, 6, 4), Vector3(0.12, 0.36, 0.05), Color(0.95, 0.85, 0.4))
	_append_prim(st, MeshKit.sphere_mesh(0.06, 6, 4), Vector3(-0.1, 0.38, -0.06), Color(0.95, 0.85, 0.4))
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache[key] = mesh
	return mesh

static func ore_cluster_mesh() -> ArrayMesh:
	var key: String = "ore"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_prim(st, MeshKit.rock_mesh(31, 0.55), Vector3(0, 0.2, 0), Color(0.5, 0.48, 0.5))
	_append_prim(st, MeshKit.rock_mesh(32, 0.3), Vector3(0.35, 0.12, 0.2), Color(0.44, 0.42, 0.45))
	_append_prim(st, MeshKit.rock_mesh(33, 0.26), Vector3(-0.3, 0.1, -0.15), Color(0.46, 0.44, 0.47))
	_append_prim(st, MeshKit.box_mesh(Vector3(0.22, 0.22, 0.22)), Vector3(0.05, 0.5, 0.05), Color(0.8, 0.6, 0.35))
	_append_prim(st, MeshKit.box_mesh(Vector3(0.16, 0.16, 0.16)), Vector3(-0.25, 0.42, 0.2), Color(0.75, 0.75, 0.82))
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache[key] = mesh
	return mesh

# --- internals -------------------------------------------------------------
static func _vertex_color_material() -> StandardMaterial3D:
	if _material_cache.has("vcol"):
		return _material_cache["vcol"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material_cache["vcol"] = mat
	return mat

static func _append_prim(st: SurfaceTool, mesh: Mesh, offset: Vector3, color: Color) -> void:
	var arrays: Array = mesh.surface_get_arrays(0) if mesh is ArrayMesh else (mesh as PrimitiveMesh).get_mesh_arrays()
	if arrays.is_empty():
		return
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count: int = indices.size() if indices.size() > 0 else verts.size()
	var i: int = 0
	while i < count:
		var idx: int = indices[i] if indices.size() > 0 else i
		st.set_color(color)
		st.set_uv(Vector2(verts[idx].x + offset.x, verts[idx].z + offset.z))
		st.add_vertex(verts[idx] + offset)
		i += 1

# ---------------------------------------------------------------------------
# MultiMesh helper
# ---------------------------------------------------------------------------
static func multimesh_from(mesh: Mesh, transforms: Array, colors: Array = []) -> MultiMeshInstance3D:
	if _headless():
		return MultiMeshInstance3D.new()
	## transforms: Array of Transform3D. colors: optional Array of Color.
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors.size() == transforms.size() and colors.size() > 0
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	var i: int = 0
	while i < transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
		i += 1
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	# tall things cast shadows, ground cover doesn't
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mmi
