extends RefCounted
## Aether Isle v3 mesh foundry. Procedural geometry with real silhouettes:
## lathe-turned limbs and torsos, faceted rocks, layered pines, canopy oaks,
## proper weapons. Everything is cached; headless mode returns bare instances
## so the dummy CI renderer never touches a rasteriser.

const Materials = preload("res://scripts/game/materials.gd")

static var _mesh_cache: Dictionary = {}

static func headless() -> bool:
	return DisplayServer.get_name() == "headless"

static func clear_cache() -> void:
	_mesh_cache.clear()

# ------------------------------------------------------------------ lathe
static func lathe(profile: Array, segments: int = 10) -> ArrayMesh:
	## profile: Array of Vector2(radius, y) bottom→top. Revolved around Y.
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = profile.size()
	var seg: int = 0
	while seg < segments:
		var a0: float = TAU * float(seg) / float(segments)
		var a1: float = TAU * float(seg + 1) / float(segments)
		var i: int = 0
		while i < rows - 1:
			var p0: Vector2 = profile[i]
			var p1: Vector2 = profile[i + 1]
			var v00: Vector3 = Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10: Vector3 = Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v01: Vector3 = Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11: Vector3 = Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var u0: float = float(seg) / float(segments)
			var u1: float = float(seg + 1) / float(segments)
			var vv0: float = float(i) / float(rows - 1)
			var vv1: float = float(i + 1) / float(rows - 1)
			_tri(st, v00, v01, v10, Vector2(u0, vv0), Vector2(u0, vv1), Vector2(u1, vv0))
			_tri(st, v10, v01, v11, Vector2(u1, vv0), Vector2(u0, vv1), Vector2(u1, vv1))
			i += 1
		seg += 1
	st.generate_normals()
	return st.commit()

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_uv(uc)
	st.add_vertex(c)

# ------------------------------------------------------------------ shapes
static func box_mesh(size: Vector3, _uv_tile: float = 0.0) -> BoxMesh:
	## NOTE: PrimitiveMesh in Godot 4.3 has no uv1_scale; world-scale tiling
	## is applied on the material (see textured_box / Materials.pbr uv_scale).
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	return m

static func cyl_mesh(top_r: float, bottom_r: float, height: float, segments: int = 12) -> CylinderMesh:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m

static func sphere_mesh(radius: float, segments: int = 12, rings: int = 8) -> SphereMesh:
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = rings
	return m

static func cone_mesh(radius: float, height: float, segments: int = 10) -> CylinderMesh:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	return m

static func rock_mesh(seed_v: int, radius: float = 1.0) -> ArrayMesh:
	## Faceted boulder: displaced icosphere, flat-ish shading via low segments.
	var key: String = "rock_%d_%.1f" % [seed_v, radius]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: SphereMesh = SphereMesh.new()
	base.radius = radius
	base.height = radius * 2.0
	base.radial_segments = 7
	base.rings = 4
	var arrays: Array = base.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var seedf: float = float(seed_v) * 0.731
	var displaced: PackedVector3Array = PackedVector3Array()
	displaced.resize(verts.size())
	var i: int = 0
	while i < verts.size():
		var v: Vector3 = verts[i]
		var n: float = sin(v.x * 2.1 + seedf) * 0.22 + sin(v.z * 2.7 + seedf * 1.7) * 0.2 + sin(v.y * 3.1 + seedf * 0.3) * 0.16
		displaced[i] = v * (1.0 + n) * Vector3(1.0, 0.72, 1.0)
		i += 1
	var c: int = indices.size()
	i = 0
	while i < c:
		var a: Vector3 = displaced[indices[i]]
		var b: Vector3 = displaced[indices[i + 1]]
		var cc: Vector3 = displaced[indices[i + 2]]
		var nrm: Vector3 = (b - a).cross(cc - a).normalized()
		for vtx in [a, b, cc]:
			st.set_normal(nrm)
			st.set_color(Color(0.62, 0.6, 0.58))
			st.set_uv(Vector2(vtx.x + vtx.y, vtx.z + vtx.y) * 0.6)
			st.add_vertex(vtx)
		i += 3
	var mesh: ArrayMesh = st.commit()
	_mesh_cache[key] = mesh
	return mesh

# ------------------------------------------------------------------ foliage
static func pine_mesh(seed_v: int) -> ArrayMesh:
	## Layered evergreen: trunk + 4 stacked ragged cones, vertex colours.
	var key: String = "pine_%d" % (seed_v % 3)
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = 4.6 + float(seed_v % 3) * 0.7
	_append_prim(st, cyl_mesh(0.16, 0.24, h * 0.45, 7), Vector3(0, h * 0.22, 0),
		Color(0.36, 0.25, 0.16), 0.0)
	var layers: int = 4
	var i: int = 0
	while i < layers:
		var t: float = float(i) / float(layers - 1)
		var r: float = lerpf(1.75, 0.55, t)
		var lh: float = lerpf(2.3, 1.4, t)
		var y: float = lerpf(h * 0.34, h * 0.86, t)
		var g: float = 0.26 + t * 0.1 + float((seed_v + i) % 3) * 0.02
		_append_prim(st, cone_mesh(r, lh, 9), Vector3(0, y, 0),
			Color(0.1 + t * 0.05, g, 0.14 + t * 0.04), lerpf(0.35, 1.0, t))
		i += 1
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Materials.foliage(0.16))
	_mesh_cache[key] = mesh
	return mesh

static func oak_mesh(seed_v: int) -> ArrayMesh:
	## Broadleaf: tapered trunk, three boughs, five-blob canopy.
	var key: String = "oak_%d" % (seed_v % 3)
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_prim(st, cyl_mesh(0.22, 0.34, 2.4, 8), Vector3(0, 1.2, 0), Color(0.4, 0.28, 0.18), 0.0)
	_append_prim(st, cyl_mesh(0.1, 0.16, 1.4, 6), Vector3(0.5, 2.1, 0.2), Color(0.38, 0.27, 0.17), 0.0)
	var blobs: Array = [
		[Vector3(0, 3.3, 0), 1.5, Color(0.2, 0.4, 0.16)],
		[Vector3(1.1, 2.8, 0.4), 1.1, Color(0.24, 0.46, 0.18)],
		[Vector3(-1.0, 2.9, -0.3), 1.15, Color(0.17, 0.36, 0.14)],
		[Vector3(0.2, 3.0, -1.0), 1.0, Color(0.22, 0.43, 0.17)],
		[Vector3(-0.3, 3.9, 0.4), 0.95, Color(0.27, 0.5, 0.2)],
	]
	var i: int = 0
	while i < blobs.size():
		var b: Array = blobs[i]
		var off: Vector3 = b[0] + Vector3(float((seed_v + i) % 3) * 0.12, 0, float((seed_v * 2 + i) % 3) * 0.1)
		_append_prim(st, sphere_mesh(float(b[1]), 8, 6), off, b[2], 0.7)
		i += 1
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Materials.foliage(0.26))
	_mesh_cache[key] = mesh
	return mesh

static func bush_mesh(seed_v: int) -> ArrayMesh:
	var key: String = "bush_%d" % (seed_v % 2)
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_prim(st, sphere_mesh(0.62, 8, 5), Vector3(0, 0.42, 0), Color(0.22, 0.4, 0.16), 0.5)
	_append_prim(st, sphere_mesh(0.45, 7, 4), Vector3(0.5, 0.3, 0.2), Color(0.26, 0.45, 0.19), 0.6)
	_append_prim(st, sphere_mesh(0.4, 7, 4), Vector3(-0.45, 0.28, -0.15), Color(0.19, 0.36, 0.14), 0.6)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Materials.foliage(0.3))
	_mesh_cache[key] = mesh
	return mesh

static func grass_tuft_mesh() -> ArrayMesh:
	var key: String = "tuft"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i: int = 0
	while i < 5:
		var ang: float = float(i) * TAU / 5.0 + float(i) * 0.4
		var lean: float = 0.16 + float(i % 3) * 0.1
		var base: Vector3 = Vector3(cos(ang) * 0.06, 0, sin(ang) * 0.06)
		var tip: Vector3 = base + Vector3(cos(ang) * lean, 0.42 + float(i % 3) * 0.12, sin(ang) * lean)
		var side: Vector3 = Vector3(-sin(ang), 0, cos(ang)) * 0.045
		_tri_col(st, base - side, tip, base + side, Color(0.36, 0.55, 0.22), 0.0, 1.0)
		_tri_col(st, base + side, tip, base - side, Color(0.36, 0.55, 0.22), 0.0, 1.0)
		i += 1
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Materials.foliage(0.5))
	_mesh_cache[key] = mesh
	return mesh

static func fern_mesh() -> ArrayMesh:
	var key: String = "fern"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i: int = 0
	while i < 6:
		var ang: float = float(i) * TAU / 6.0
		var dir: Vector3 = Vector3(cos(ang), 0, sin(ang))
		var side: Vector3 = Vector3(-sin(ang), 0, cos(ang))
		var prev_a: Vector3 = Vector3.ZERO
		var prev_b: Vector3 = Vector3.ZERO
		var j: int = 1
		while j <= 3:
			var t: float = float(j) / 3.0
			var w: float = (1.0 - t * 0.75) * 0.16
			var p: Vector3 = dir * (t * 0.62) + Vector3(0, 0.3 * sin(t * 2.2), 0)
			var a: Vector3 = p - side * w
			var b: Vector3 = p + side * w
			if j > 1:
				var col: Color = Color(0.16 + t * 0.1, 0.38 + t * 0.14, 0.14)
				_tri_col(st, prev_a, p, a, col, t * 0.6, t * 0.8)
				_tri_col(st, prev_b, b, p, col, t * 0.6, t * 0.8)
			prev_a = a
			prev_b = b
			j += 1
		i += 1
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Materials.foliage(0.4))
	_mesh_cache[key] = mesh
	return mesh

static func flower_mesh(petal: Color) -> ArrayMesh:
	var key: String = "flower_%s" % petal.to_html()
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_prim(st, cyl_mesh(0.02, 0.02, 0.3, 4), Vector3(0, 0.15, 0), Color(0.3, 0.5, 0.2), 0.2)
	_append_prim(st, sphere_mesh(0.07, 6, 4), Vector3(0, 0.33, 0), petal, 0.6)
	_append_prim(st, sphere_mesh(0.03, 5, 3), Vector3(0, 0.37, 0), Color(0.95, 0.85, 0.3), 0.6)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Materials.foliage(0.45))
	_mesh_cache[key] = mesh
	return mesh

# --------------------------------------------------------------- composite helpers
static func _append_prim(st: SurfaceTool, mesh: PrimitiveMesh, offset: Vector3,
		color: Color, sway_w: float) -> void:
	var arrays: Array = mesh.get_mesh_arrays()
	if arrays.is_empty():
		return
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count: int = indices.size() if indices.size() > 0 else verts.size()
	var i: int = 0
	while i < count:
		var idx: int = indices[i] if indices.size() > 0 else i
		st.set_color(Color(color.r, color.g, color.b, sway_w))
		st.set_uv(Vector2(verts[idx].x + offset.x, verts[idx].z + offset.z))
		st.add_vertex(verts[idx] + offset)
		i += 1

static func _tri_col(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color,
		wa: float, wb: float) -> void:
	st.set_color(Color(color.r, color.g, color.b, wa))
	st.set_uv(Vector2(a.x, a.z))
	st.add_vertex(a)
	st.set_color(Color(color.r, color.g, color.b, wb))
	st.set_uv(Vector2(b.x, b.z))
	st.add_vertex(b)
	st.set_color(Color(color.r, color.g, color.b, wa))
	st.set_uv(Vector2(c.x, c.z))
	st.add_vertex(c)

# ------------------------------------------------------------- mesh instances
static func instance(mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if headless():
		mi.position = pos
		mi.rotation_degrees = rot_deg
		mi.scale = scl
		return mi
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	return mi

static func textured_box(size: Vector3, set_name: String, tint: Color = Color.WHITE,
		uv_tile: float = 2.0, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO,
		metallic: float = 0.0, rough: float = 1.0) -> MeshInstance3D:
	## Box whose texture repeats in world scale (uv_tile metres per repeat).
	## Tiling lives on a per-size material so faces never stretch.
	var tile_u: float = maxf(maxf(size.x, size.z), 0.2) / maxf(uv_tile, 0.05)
	var tile_v: float = maxf(size.y, 0.2) / maxf(uv_tile, 0.05)
	var key: String = "tbox|%s" % str(size)
	if not _mesh_cache.has(key):
		_mesh_cache[key] = box_mesh(size)
	var mat: Material = Materials.pbr(set_name, tint, 1.0, rough, metallic)
	if not headless():
		# unique material per (set, tint, tiling) so uv1_scale can differ
		var mkey: String = "tboxmat|%s|%s|%.2f|%.2f|%.2f|%.2f|%.2f" % [set_name,
			tint.to_html(), tile_u, tile_v, rough, metallic, 0.0]
		if not _mesh_cache.has(mkey):
			var m: StandardMaterial3D = StandardMaterial3D.new()
			var a: Texture2D = Materials.tex(set_name, "a")
			if a != null:
				m.albedo_texture = a
				m.normal_enabled = true
				m.normal_texture = Materials.tex(set_name, "n")
				m.roughness_texture = Materials.tex(set_name, "r")
				m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.albedo_color = tint
			m.roughness = rough
			m.metallic = metallic
			m.uv1_scale = Vector3(tile_u, tile_v, 1.0)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mesh_cache[mkey] = m
		mat = _mesh_cache[mkey]
	return instance(_mesh_cache[key], mat, pos, rot_deg)

static func textured_cyl(top_r: float, bottom_r: float, height: float, set_name: String,
		tint: Color = Color.WHITE, pos: Vector3 = Vector3.ZERO, segments: int = 12,
		rot_deg: Vector3 = Vector3.ZERO, metallic: float = 0.0) -> MeshInstance3D:
	var key: String = "tcyl|%.2f|%.2f|%.2f|%d" % [top_r, bottom_r, height, segments]
	if not _mesh_cache.has(key):
		_mesh_cache[key] = cyl_mesh(top_r, bottom_r, height, segments)
	var mat: Material = Materials.pbr(set_name, tint, 1.0, 1.0, metallic)
	return instance(_mesh_cache[key], mat, pos, rot_deg)

static func simple(size: Vector3, color: Color, pos: Vector3 = Vector3.ZERO,
		unshaded: bool = false) -> MeshInstance3D:
	## Tinted box (no texture) — accents, small props.
	var key: String = "sbox|%s" % str(size)
	if not _mesh_cache.has(key):
		_mesh_cache[key] = box_mesh(size)
	var mat: Material = Materials.glow(color, 1.0) if unshaded else _flat(color)
	return instance(_mesh_cache[key], mat, pos)

static func _flat(color: Color) -> StandardMaterial3D:
	var key: String = "flat|%s" % color.to_html()
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh_cache[key] = mat
	return mat

static func orb(radius: float, color: Color, pos: Vector3 = Vector3.ZERO,
		unshaded: bool = true) -> MeshInstance3D:
	var key: String = "orb|%.2f" % radius
	if not _mesh_cache.has(key):
		_mesh_cache[key] = sphere_mesh(radius, 10, 6)
	var mat: Material = Materials.glow(color, 1.6) if unshaded else _flat(color)
	return instance(_mesh_cache[key], mat, pos)

# ---- convenience instances used across buildings ---------------------------
static func sphere_inst(radius: float, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key: String = "sph_inst|%.2f" % radius
	if not _mesh_cache.has(key):
		_mesh_cache[key] = sphere_mesh(radius, 10, 6)
	return instance(_mesh_cache[key], _flat(color), pos)

static func cyl_inst(radius: float, height: float, color: Color, pos: Vector3 = Vector3.ZERO,
	segments: int = 12) -> MeshInstance3D:
	var key: String = "cyl_inst|%.2f|%.2f|%d" % [radius, height, segments]
	if not _mesh_cache.has(key):
		_mesh_cache[key] = cyl_mesh(radius, radius, height, segments)
	return instance(_mesh_cache[key], _flat(color), pos)

static func cone_mesh_inst(radius: float, height: float, segments: int = 8) -> MeshInstance3D:
	var key: String = "cone_inst|%.2f|%.2f|%d" % [radius, height, segments]
	if not _mesh_cache.has(key):
		_mesh_cache[key] = cone_mesh(radius, height, segments)
	return instance(_mesh_cache[key], null)

static func rock_inst(seed_v: int, radius: float, tint: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: ArrayMesh = rock_mesh(seed_v, radius)
	var key: String = "rock_mat|%s" % tint.to_html()
	if not _mesh_cache.has(key):
		var mat_r: StandardMaterial3D = StandardMaterial3D.new()
		mat_r.albedo_color = tint
		mat_r.albedo_texture = Materials.tex("rock", "a")
		mat_r.normal_enabled = true
		mat_r.normal_texture = Materials.tex("rock", "n")
		mat_r.roughness = 0.95
		mat_r.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh_cache[key] = mat_r
	return instance(mesh, _mesh_cache[key], pos)
