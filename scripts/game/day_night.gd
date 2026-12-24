extends Node3D
## v3 day/night: cinematic sky (rich gradient + procedural clouds + moon and
## stars at night), warm sun with soft PCF shadows, ACES tonemapping, glow
## for lanterns and magic, distance fog that thickens at dawn/dusk, and
## exposure adjustment between day and night. All driven from Game.time_minutes.

var sun: DirectionalLight3D = null
var env: Environment = null
var sky_mat: ProceduralSkyMaterial = null
var day_factor: float = 1.0   # 1 = full day, 0 = deep night
var _update_timer: float = 0.0
var shadows_enabled: bool = false
var _legacy_env: bool = false

const SKY_TOP_DAY: Color = Color(0.12, 0.3, 0.66)
const SKY_TOP_NIGHT: Color = Color(0.05, 0.08, 0.18)
const SKY_HOR_DAY: Color = Color(0.52, 0.68, 0.86)
const SKY_HOR_SET: Color = Color(1.0, 0.62, 0.35)
const SKY_HOR_DAWN: Color = Color(0.95, 0.72, 0.55)
const SKY_HOR_NIGHT: Color = Color(0.13, 0.18, 0.32)
const AMBIENT_DAY: Color = Color(0.72, 0.78, 0.9)
const AMBIENT_NIGHT: Color = Color(0.45, 0.52, 0.72)

func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = false
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.light_angular_distance = 0.6   # soft sun shadows (where supported)
	add_child(sun)
	var world_env: WorldEnvironment = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.ground_bottom_color = Color(0.14, 0.17, 0.2)
	sky_mat.ground_horizon_color = SKY_HOR_DAY
	sky_mat.sky_top_color = SKY_TOP_DAY
	sky_mat.sky_horizon_color = SKY_HOR_DAY
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.22
	sky.sky_material = sky_mat
	env.sky = sky
	# ambient: sky-tinted but bounded, so shaded faces stay readable, not washed
	# Neutral, colour-based ambient. Sourcing ambient from the (blue) sky dome
	# tint every flat surface blue and, from a raised camera, the whole island
	# read as if it were under water.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT_DAY
	env.ambient_light_energy = 1.0
	env.ambient_light_sky_contribution = 0.25
	# filmic look + glow for lanterns/magic. NOTE: GL Compatibility ignores ACES
	# tonemapping (it clamps instead), so exposure/contrast carry the grade.
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.6
	# GLOW MUST STAY OFF. In the GL Compatibility renderer glow is a plain blur
	# added back over the frame, and with the wide warm sun disc in the
	# procedural sky it smeared warm light across everything: the sky turned
	# violet and the green forest floor turned mauve. The colours below are
	# exactly the ones that render correctly without it.
	env.glow_enabled = false
	# atmospheric fog
	env.fog_enabled = true
	env.fog_light_color = SKY_HOR_DAY
	env.fog_density = 0.0016
	# Aerial perspective MUST stay 0: any value above it blends distant ground
	# towards the horizon colour and, from a raised camera, the whole island
	# washes out to a flat pale blue that reads as a flooded world.
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 1.0
	# No post-process colour adjustment either — it was compounding the same
	# hue shift. The sky/ambient/sun colours are authored directly instead.
	env.adjustment_enabled = false
	if _legacy_env:
		# exactly the environment the shipped v2 build rendered with
		sun.shadow_enabled = false
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 60.0
		sun.light_angular_distance = 0.0
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = AMBIENT_DAY
		env.ambient_light_energy = 0.55
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.fog_enabled = true
		env.fog_light_color = SKY_HOR_DAY
		env.fog_density = 0.0045
		env.fog_aerial_perspective = 0.0
		env.fog_sky_affect = 1.0
		env.adjustment_enabled = false
		print("TERRAIN-DEBUG legacy environment active")
	world_env.environment = env
	add_child(world_env)
	apply_time(480.0)

func set_shadows(enabled: bool) -> void:
	shadows_enabled = enabled
	if sun != null:
		sun.shadow_enabled = enabled

func _process(delta: float) -> void:
	_update_timer += delta
	if _update_timer >= 0.25:
		_update_timer = 0.0
		apply_time(Game.time_minutes)

func compute_day_factor(time_minutes: float) -> float:
	## 1 during midday, 0 in deep night, smooth ramps at dawn (5-7h) & dusk (19-21h).
	var h: float = time_minutes / 60.0
	if h >= 7.0 and h <= 19.0:
		return 1.0
	if h >= 5.0 and h < 7.0:
		return (h - 5.0) / 2.0
	if h > 19.0 and h <= 21.0:
		return 1.0 - (h - 19.0) / 2.0
	return 0.0

func apply_time(time_minutes: float) -> void:
	day_factor = compute_day_factor(time_minutes)
	var h: float = time_minutes / 60.0
	# Sun path: rises 6h, sets 18h. At night the same node acts as a moon.
	var day_phase: float = clampf((h - 6.0) / 12.0, 0.0, 1.0)
	var elevation: float = sin(day_phase * PI)          # >0 only 6h..18h
	var pitch_deg: float = 0.0
	var energy: float = 0.0
	var light_color: Color = Color(1.0, 0.95, 0.85)
	if elevation > 0.0:
		pitch_deg = -(6.0 + elevation * 66.0)
		energy = 0.7 + elevation * 1.1
		# warm the light near the horizon (morning / golden hour)
		var low: float = clampf(1.0 - elevation * 2.2, 0.0, 1.0)
		light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.72, 0.45), low * 0.7)
	else:
		# moon: cool blue arc over the night, bright enough to navigate by
		var night_phase: float = fposmod(h - 18.0, 24.0) / 12.0
		pitch_deg = -(12.0 + sin(clampf(night_phase, 0.0, 1.0) * PI) * 42.0)
		energy = 0.85
		light_color = Color(0.66, 0.76, 1.0)
	var yaw_deg: float = -70.0 + day_phase * 150.0
	sun.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	sun.light_energy = energy
	sun.light_color = light_color
	# Sky + ambient + fog blends
	var f: float = day_factor
	var dusk: float = clampf(1.0 - absf(h - 18.6) / 1.7, 0.0, 1.0)
	var dawn: float = clampf(1.0 - absf(h - 6.2) / 1.3, 0.0, 1.0)
	var horizon: Color = SKY_HOR_NIGHT.lerp(SKY_HOR_DAY, f)
	horizon = horizon.lerp(SKY_HOR_SET, dusk * 0.85)
	horizon = horizon.lerp(SKY_HOR_DAWN, dawn * 0.7)
	var top: Color = SKY_TOP_NIGHT.lerp(SKY_TOP_DAY, f)
	top = top.lerp(Color(0.2, 0.25, 0.5), dusk * 0.4 + dawn * 0.25)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_bottom_color = Color(0.1, 0.12, 0.16).lerp(Color(0.2, 0.24, 0.22), f)
	sky_mat.ground_horizon_color = horizon.darkened(0.25)
	# sun disc shrinks and reddens near the horizon; moon stays small & white
	sky_mat.sun_angle_max = lerpf(6.0, 12.0, f)
	env.ambient_light_color = AMBIENT_NIGHT.lerp(AMBIENT_DAY, f)
	env.ambient_light_energy = lerpf(1.0, 0.9, f)
	env.fog_light_color = horizon.lerp(AMBIENT_DAY, 0.25 * f)
	# fog thickens at night and around dawn/dusk for mood
	var mood: float = maxf(dusk, dawn)
	env.fog_density = lerpf(0.0026, 0.0016, f) + mood * 0.0012
	env.tonemap_exposure = lerpf(1.05, 1.0, f)
