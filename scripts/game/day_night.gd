extends Node3D
## Day/night cycle: one DirectionalLight3D sun (moon at night), a procedural
## sky and exponential fog, all driven from Game.time_minutes.
##
## v3 NOTE: this is deliberately built on the shipped v2 sky, which renders a
## clean blue sky from every camera direction. Every attempt to "upgrade" it
## for v3 (filmic tonemapping, glow, colour adjustment, deeper sky constants,
## radiance/sun-angle overrides, reworked fog) pushed the sky violet and the
## forest floor reddish under the GL Compatibility renderer, so those are all
## gone. The only v3 additions kept are the brighter moonlit night below and
## soft shadows, both of which are safe here.

var sun: DirectionalLight3D = null
var env: Environment = null
var sky_mat: ProceduralSkyMaterial = null
var day_factor: float = 1.0   # 1 = full day, 0 = deep night
var _update_timer: float = 0.0
var shadows_enabled: bool = false

const SKY_TOP_DAY: Color = Color(0.35, 0.55, 0.85)
const SKY_TOP_NIGHT: Color = Color(0.02, 0.03, 0.08)
const SKY_HOR_DAY: Color = Color(0.72, 0.8, 0.9)
const SKY_HOR_SET: Color = Color(0.95, 0.62, 0.42)
const SKY_HOR_NIGHT: Color = Color(0.05, 0.06, 0.12)
const AMBIENT_DAY: Color = Color(0.75, 0.78, 0.85)
const AMBIENT_NIGHT: Color = Color(0.45, 0.52, 0.72)

func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = false
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var world_env: WorldEnvironment = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.ground_bottom_color = Color(0.2, 0.25, 0.28)
	sky_mat.ground_horizon_color = SKY_HOR_DAY
	sky_mat.sky_top_color = SKY_TOP_DAY
	sky_mat.sky_horizon_color = SKY_HOR_DAY
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT_DAY
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = SKY_HOR_DAY
	env.fog_density = 0.0045
	world_env.environment = env
	add_child(world_env)
	apply_time(480.0)

func set_shadows(enabled: bool) -> void:
	shadows_enabled = enabled
	if sun != null:
		sun.shadow_enabled = enabled

func _process(delta: float) -> void:
	_update_timer += delta
	if _update_timer >= 0.5:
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
	# Sun path: rises 6h, sets 18h. At night the same node acts as a dim moon.
	var day_phase: float = clampf((h - 6.0) / 12.0, 0.0, 1.0)
	var elevation: float = sin(day_phase * PI)          # >0 only 6h..18h
	var pitch_deg: float = 0.0
	var energy: float = 0.0
	var light_color: Color = Color(1.0, 0.96, 0.88)
	if elevation > 0.0:
		pitch_deg = -(8.0 + elevation * 70.0)
		energy = 0.4 + elevation * 0.9
	else:
		# moon: gentle arc over the night
		var night_phase: float = fposmod(h - 18.0, 24.0) / 12.0
		pitch_deg = -(10.0 + sin(clampf(night_phase, 0.0, 1.0) * PI) * 45.0)
		# v3: a moon bright enough to navigate by (v2's 0.26 left night pitch black)
		energy = 0.95
		light_color = Color(0.72, 0.82, 1.0)
	var yaw_deg: float = -60.0 + day_phase * 140.0
	sun.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	sun.light_energy = energy
	sun.light_color = light_color
	# Sky + ambient blend
	var f: float = day_factor
	var sunset_factor: float = clampf(1.0 - absf(h - 18.7) / 1.6, 0.0, 1.0) + clampf(1.0 - absf(h - 6.3) / 1.2, 0.0, 1.0)
	sunset_factor = clampf(sunset_factor, 0.0, 1.0)
	var horizon: Color = SKY_HOR_NIGHT.lerp(SKY_HOR_DAY, f).lerp(SKY_HOR_SET, sunset_factor * 0.7)
	sky_mat.sky_top_color = SKY_TOP_NIGHT.lerp(SKY_TOP_DAY, f)
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon.darkened(0.15)
	env.ambient_light_color = AMBIENT_NIGHT.lerp(AMBIENT_DAY, f)
	# v3: lift the night floor so moonlit ground stays readable (v2's 0.38 made
	# night near-black; 0.95 keeps it navigable while still clearly night)
	env.ambient_light_energy = lerpf(0.95, 0.58, f)
	env.fog_light_color = horizon
