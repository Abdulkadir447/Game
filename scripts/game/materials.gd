extends RefCounted
## Aether Isle v3 material foundry. Loads the baked PBR texture sets from
## res://textures/ and hands out cached materials: triplanar terrain, water,
## wind-blown foliage, tinted character cloth/leather/metal, glowing runes.
## Every entry point is safe under the headless dummy renderer (CI smoke).

const TEX_DIR: String = "res://textures/"
const SHADER_DIR: String = "res://scripts/game/shaders/"

static var _cache: Dictionary = {}
static var _textures: Dictionary = {}

static func headless() -> bool:
	return DisplayServer.get_name() == "headless"

static var _missing_reported: Dictionary = {}

static func tex(set_name: String, channel: String) -> Texture2D:
	## channel: a (albedo) / n (normal) / r (roughness)
	var key: String = "%s_%s" % [set_name, channel]
	if _textures.has(key):
		return _textures[key]
	var path: String = TEX_DIR + key + ".png"
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	# A missing texture used to fail SILENTLY and render the whole world flat
	# (or, in the terrain shader, entirely invisible). Shout about it instead,
	# once per texture, so the CI log always names the culprit.
	if t == null and not _missing_reported.has(key):
		_missing_reported[key] = true
		printerr("MISSING TEXTURE: %s (exists=%s)" % [path, str(ResourceLoader.exists(path))])
	_textures[key] = t
	return t

# --------------------------------------------------------------------- terrain
static func terrain() -> Material:
	if _cache.has("terrain"):
		return _cache["terrain"]
	if headless():
		var flat: StandardMaterial3D = StandardMaterial3D.new()
		flat.vertex_color_use_as_albedo = true
		flat.roughness = 1.0
		flat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache["terrain"] = flat
		return flat
	var mat: ShaderMaterial = ShaderMaterial.new()
	var sh: Shader = load(SHADER_DIR + "terrain.gdshader")
	mat.shader = sh
	mat.set_shader_parameter("grass_a", tex("grass", "a"))
	mat.set_shader_parameter("grass_n", tex("grass", "n"))
	mat.set_shader_parameter("forest_a", tex("forest", "a"))
	mat.set_shader_parameter("forest_n", tex("forest", "n"))
	mat.set_shader_parameter("dirt_a", tex("dirt", "a"))
	mat.set_shader_parameter("dirt_n", tex("dirt", "n"))
	mat.set_shader_parameter("sand_a", tex("sand", "a"))
	mat.set_shader_parameter("sand_n", tex("sand", "n"))
	mat.set_shader_parameter("rock_a", tex("rock", "a"))
	mat.set_shader_parameter("rock_n", tex("rock", "n"))
	mat.set_shader_parameter("snow_a", tex("snow", "a"))
	_cache["terrain"] = mat
	return mat

static func water() -> Material:
	if _cache.has("water"):
		return _cache["water"]
	if headless():
		var flat_w: StandardMaterial3D = StandardMaterial3D.new()
		flat_w.albedo_color = Color(0.16, 0.32, 0.45, 0.82)
		flat_w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cache["water"] = flat_w
		return flat_w
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(SHADER_DIR + "water.gdshader")
	mat.set_shader_parameter("wave_noise", tex("rock", "a"))
	_cache["water"] = mat
	return mat

static func foliage(sway: float = 0.22) -> Material:
	var key: String = "foliage_%.2f" % sway
	if _cache.has(key):
		return _cache[key]
	if headless():
		var flat_f: StandardMaterial3D = StandardMaterial3D.new()
		flat_f.vertex_color_use_as_albedo = true
		flat_f.roughness = 0.9
		flat_f.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[key] = flat_f
		return flat_f
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(SHADER_DIR + "foliage.gdshader")
	mat.set_shader_parameter("leaf_a", tex("leaves", "a"))
	mat.set_shader_parameter("leaf_n", tex("leaves", "n"))
	mat.set_shader_parameter("sway", sway)
	_cache[key] = mat
	return mat

# ------------------------------------------------------------------ PBR props
static func pbr(set_name: String, tint: Color = Color.WHITE, uv_scale: float = 1.0,
		roughness_mult: float = 1.0, metallic: float = 0.0, emission: Color = Color.BLACK,
		emission_energy: float = 0.0) -> Material:
	## StandardMaterial3D wired to a baked texture set, tinted. Cached.
	var key: String = "pbr|%s|%s|%.2f|%.2f|%.2f|%s|%.2f" % [set_name, tint.to_html(), uv_scale,
		roughness_mult, metallic, emission.to_html(), emission_energy]
	if _cache.has(key):
		return _cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if not headless():
		var a: Texture2D = tex(set_name, "a")
		if a != null:
			mat.albedo_texture = a
			mat.normal_enabled = true
			mat.normal_texture = tex(set_name, "n")
			mat.normal_scale = 1.0
			mat.roughness_texture = tex(set_name, "r")
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.albedo_color = tint
	mat.roughness = roughness_mult
	mat.metallic = metallic
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	_cache[key] = mat
	return mat

# ----------------------------------------------------------------- characters
static func character(base_set: String, tint: Color, metallic: float = 0.0,
		roughness_mult: float = 1.0, uv_scale: float = 2.0) -> Material:
	var key: String = "char|%s|%s|%.2f|%.2f|%.2f" % [base_set, tint.to_html(), metallic,
		roughness_mult, uv_scale]
	if _cache.has(key):
		return _cache[key]
	if headless():
		var flat_c: StandardMaterial3D = StandardMaterial3D.new()
		flat_c.albedo_color = tint
		_cache[key] = flat_c
		return flat_c
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(SHADER_DIR + "character.gdshader")
	mat.set_shader_parameter("base_a", tex(base_set, "a"))
	mat.set_shader_parameter("base_n", tex(base_set, "n"))
	mat.set_shader_parameter("base_r", tex(base_set, "r"))
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b) if false else tint)
	mat.set_shader_parameter("metallic", metallic)
	mat.set_shader_parameter("roughness_mult", roughness_mult)
	mat.set_shader_parameter("uv_scale", uv_scale)
	_cache[key] = mat
	return mat

static func skin(tint: Color) -> Material:
	## Skin must NOT be tinted through the bright linen albedo (it washed out to
	## pure white in the FP viewmodel). Flat, softly rough, slight sheen.
	var key: String = "skin|%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.62
	mat.metallic_specular = 0.32
	if not headless():
		mat.rim_enabled = true
		mat.rim = 0.25
		mat.rim_tint = 0.4
	_cache[key] = mat
	return mat

static func portal(rune_color: Color, energy: float = 1.0) -> Material:
	var key: String = "portal|%s|%.2f" % [rune_color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	if headless():
		var flat_p: StandardMaterial3D = StandardMaterial3D.new()
		flat_p.albedo_color = rune_color
		_cache[key] = flat_p
		return flat_p
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(SHADER_DIR + "portal.gdshader")
	mat.set_shader_parameter("rune_color", rune_color)
	mat.set_shader_parameter("energy", energy)
	_cache[key] = mat
	return mat

static func banner(cloth_color: Color) -> Material:
	var key: String = "banner|%s" % cloth_color.to_html()
	if _cache.has(key):
		return _cache[key]
	if headless():
		var flat_b: StandardMaterial3D = StandardMaterial3D.new()
		flat_b.albedo_color = cloth_color
		_cache[key] = flat_b
		return flat_b
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(SHADER_DIR + "banner.gdshader")
	mat.set_shader_parameter("cloth_color", cloth_color)
	mat.set_shader_parameter("cloth_a", tex("canvas", "a"))
	_cache[key] = mat
	return mat

static func glow(color: Color, energy: float = 2.0) -> Material:
	## Unshaded emissive — lanterns, eyes, magic.
	var key: String = "glow|%s|%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	_cache[key] = mat
	return mat
