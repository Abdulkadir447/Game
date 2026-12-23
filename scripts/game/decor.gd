extends RefCounted
## Low-poly procedural mesh factories and a flat-material cache. Trees, rocks,
## bushes, herbs, ore and grass for chunk MultiMeshes; shared by buildings.gd.

static var _material_cache: Dictionary = {}

static func _headless() -> bool:
	## The headless dummy renderer (CI smoke tests) is unstable for meshes
	## created after startup — bare MeshInstance3Ds keep every code path
	## running (positions, hierarchies, tweens) without touching the
	## rasteriser. Invisible there anyway.
	return DisplayServer.get_name() == "headless"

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
	_material_cache[key] = mat
	return mat

static func box(size: Vector3, color: Color, unshaded: bool = false) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	m.material = flat_material(color, unshaded)
	mi.mesh = m
	return mi

static func sphere(radius: float, color: Color, segments: int = 8) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = 4
	m.material = flat_material(color)
	mi.mesh = m
	return mi

static func cone(radius: float, height: float, color: Color, segments: int = 7) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	m.material = flat_material(color)
	mi.mesh = m
	return mi

static func cyl(radius: float, height: float, color: Color, segments: int = 8) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if _headless():
		return mi
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	m.material = flat_material(color)
	mi.mesh = m
	return mi

# ---------------------------------------------------------------------------
# Composite meshes — built once, reused by MultiMeshInstance3D everywhere.
# ---------------------------------------------------------------------------
static var _mesh_cache: Dictionary = {}

static func pine_tree_mesh() -> ArrayMesh:
	if _mesh_cache.has("pine"):
		return _mesh_cache["pine"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_box_mesh(Vector3(0.35, 1.6, 0.35)), Vector3(0, 0.8, 0)), Color(0.4, 0.28, 0.18))
	_append_mesh(st, _translated(_cone_mesh(1.5, 2.6), Vector3(0, 2.6, 0)), Color(0.16, 0.34, 0.18))
	_append_mesh(st, _translated(_cone_mesh(1.1, 2.0), Vector3(0, 4.1, 0)), Color(0.19, 0.4, 0.21))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["pine"] = mesh
	return mesh

static func oak_tree_mesh() -> ArrayMesh:
	if _mesh_cache.has("oak"):
		return _mesh_cache["oak"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_box_mesh(Vector3(0.45, 1.8, 0.45)), Vector3(0, 0.9, 0)), Color(0.42, 0.3, 0.2))
	_append_mesh(st, _translated(_sphere_mesh(1.6), Vector3(0, 2.9, 0)), Color(0.25, 0.45, 0.22))
	_append_mesh(st, _translated(_sphere_mesh(1.1), Vector3(0.8, 2.3, 0.4)), Color(0.29, 0.5, 0.25))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["oak"] = mesh
	return mesh

static func rock_mesh() -> ArrayMesh:
	if _mesh_cache.has("rock"):
		return _mesh_cache["rock"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_sphere_mesh(0.8), Vector3(0, 0.35, 0)), Color(0.52, 0.5, 0.48))
	_append_mesh(st, _translated(_box_mesh(Vector3(0.9, 0.5, 0.7)), Vector3(0.3, 0.2, 0.2)), Color(0.46, 0.44, 0.42))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["rock"] = mesh
	return mesh

static func bush_mesh() -> ArrayMesh:
	if _mesh_cache.has("bush"):
		return _mesh_cache["bush"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_sphere_mesh(0.7), Vector3(0, 0.4, 0)), Color(0.28, 0.48, 0.24))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["bush"] = mesh
	return mesh

static func grass_mesh() -> ArrayMesh:
	if _mesh_cache.has("grass"):
		return _mesh_cache["grass"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_box_mesh(Vector3(0.7, 0.5, 0.08)), Vector3(0, 0.25, 0)), Color(0.45, 0.66, 0.32))
	_append_mesh(st, _translated(_box_mesh(Vector3(0.08, 0.45, 0.7)), Vector3(0, 0.22, 0)), Color(0.4, 0.6, 0.3))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["grass"] = mesh
	return mesh

static func herb_plant_mesh() -> ArrayMesh:
	if _mesh_cache.has("herb"):
		return _mesh_cache["herb"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_box_mesh(Vector3(0.3, 0.4, 0.3)), Vector3(0, 0.2, 0)), Color(0.3, 0.6, 0.3))
	_append_mesh(st, _translated(_sphere_mesh(0.16), Vector3(0, 0.5, 0)), Color(0.95, 0.85, 0.35))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["herb"] = mesh
	return mesh

static func ore_cluster_mesh() -> ArrayMesh:
	if _mesh_cache.has("ore"):
		return _mesh_cache["ore"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_mesh(st, _translated(_box_mesh(Vector3(0.9, 0.7, 0.8)), Vector3(0, 0.35, 0)), Color(0.42, 0.4, 0.42))
	_append_mesh(st, _translated(_box_mesh(Vector3(0.3, 0.3, 0.3)), Vector3(0.2, 0.6, 0.1)), Color(0.75, 0.55, 0.35))
	_append_mesh(st, _translated(_box_mesh(Vector3(0.25, 0.25, 0.25)), Vector3(-0.25, 0.55, -0.1)), Color(0.72, 0.72, 0.78))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _vertex_color_material())
	_mesh_cache["ore"] = mesh
	return mesh

# --- internals -------------------------------------------------------------
static func _vertex_color_material() -> StandardMaterial3D:
	if _material_cache.has("vcol"):
		return _material_cache["vcol"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	_material_cache["vcol"] = mat
	return mat

static func _box_mesh(size: Vector3) -> PrimitiveMesh:
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	return m

static func _cone_mesh(radius: float, height: float) -> PrimitiveMesh:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 7
	return m

static func _sphere_mesh(radius: float) -> PrimitiveMesh:
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 7
	m.rings = 4
	return m

static func _translated(mesh: PrimitiveMesh, offset: Vector3) -> Dictionary:
	return {"mesh": mesh, "offset": offset}

static func _append_mesh(st: SurfaceTool, entry: Dictionary, color: Color) -> void:
	## Appends a primitive's triangles into the SurfaceTool with a fixed colour.
	var mesh: PrimitiveMesh = entry["mesh"]
	var offset: Vector3 = entry["offset"]
	var arrays: Array = mesh.get_mesh_arrays()
	if arrays.is_empty():
		return
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count: int = indices.size() if indices.size() > 0 else verts.size()
	var i: int = 0
	while i < count:
		var idx: int = indices[i] if indices.size() > 0 else i
		st.set_color(color)
		if idx < normals.size():
			st.set_normal(normals[idx])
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
	return mmi
