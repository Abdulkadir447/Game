shader_type spatial;
// The chunk mesh is built by hand and its triangle winding does not present a
// front face to an above-ground camera, so back-face culling would discard the
// entire island. The old StandardMaterial3D worked around this with
// cull_mode = CULL_DISABLED; a ShaderMaterial defaults to cull_back, which is
// why switching to ANY shader — even a six-line flat magenta one — made the
// whole terrain disappear and the ocean show through.
render_mode cull_disabled;
// Aether Isle v3 terrain: four PBR sets (grass, forest floor, dirt, sand, rock)
// blended by a per-vertex splat colour written by island_world:
//   R = forest floor, G = dirt path/pad, B = sand, A = rock (slope/height)
// plus a snow line up high and animated underwater darkening near sea level.

uniform sampler2D grass_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_a : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 5.0;          // metres per texture tile
uniform float detail_tile_m = 1.6;   // close-up detail scale
uniform float snow_height = 46.0;
uniform float color_variation = 0.22;
uniform float normal_strength = 1.0;
uniform float wet_darken = 0.35;

varying vec3 wpos;
varying vec3 wnorm;
varying vec4 splat;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	splat = COLOR;
}

void fragment() {
	vec2 uv = wpos.xz / tile_m;
	vec2 uv_d = wpos.xz / detail_tile_m;
	// big-scale variation hides tiling (Elden-ring-style macro breakup)
	float macro = texture(grass_a, wpos.xz / (tile_m * 7.3)).g;

	vec3 g_col = texture(grass_a, uv).rgb;
	vec3 f_col = texture(forest_a, uv * 1.13).rgb;
	vec3 d_col = texture(dirt_a, uv * 0.9).rgb;
	vec3 s_col = texture(sand_a, uv * 0.7).rgb;

	float w_forest = clamp(splat.r, 0.0, 1.0);
	float w_dirt = clamp(splat.g, 0.0, 1.0);
	float w_sand = clamp(splat.b, 0.0, 1.0);
	// rock: from splat alpha, steep slopes, and snow line above
	float steep = clamp((1.0 - wnorm.y) * 3.2, 0.0, 1.0);
	float w_rock = clamp(splat.a + steep * 0.85, 0.0, 1.0);
	// normalise so overlapping weights never exceed 1 (no dark seams)
	float w_sum = w_forest + w_dirt + w_sand + w_rock;
	if (w_sum > 1.0) {
		w_forest /= w_sum;
		w_dirt /= w_sum;
		w_sand /= w_sum;
		w_rock /= w_sum;
	}
	float w_grass = clamp(1.0 - w_forest - w_dirt - w_sand - w_rock, 0.0, 1.0);

	// triplanar-ish rock on slopes
	vec3 rock_x = texture(rock_a, wpos.zy / tile_m).rgb;
	vec3 rock_y = texture(rock_a, wpos.xz / tile_m).rgb;
	vec3 rock_z = texture(rock_a, wpos.xy / tile_m).rgb;
	vec3 bw = abs(wnorm);
	bw = bw / (bw.x + bw.y + bw.z);
	vec3 r_col = rock_x * bw.x + rock_y * bw.y + rock_z * bw.z;

	float snow = smoothstep(snow_height, snow_height + 6.0, wpos.y) * smoothstep(0.45, 0.8, wnorm.y);
	vec3 snow_col = texture(snow_a, uv * 0.8).rgb;

	vec3 col = g_col * w_grass + f_col * w_forest + d_col * w_dirt
		+ s_col * w_sand + r_col * w_rock;
	col = mix(col, snow_col, snow);

	// macro tint + per-chunk slight hue variation + close detail
	col *= 1.0 + (macro - 0.35) * color_variation;
	float cell = hash21(floor(wpos.xz / 37.0));
	col *= 0.94 + cell * 0.12;
	vec3 detail = texture(grass_a, uv_d).rgb;
	col = mix(col, col * (0.82 + detail.g * 0.62), 0.5 * w_grass);
	// a second, finer detail band — keeps the ground from going smooth and
	// plastic right in front of the player, which is what "flat with just
	// bumps" looked like
	vec3 micro = texture(grass_a, wpos.xz / (detail_tile_m * 0.37)).rgb;
	col *= 0.9 + micro.g * 0.22;

	// wet darkening at the waterline, deep tint below
	float wet = smoothstep(1.1, 0.15, wpos.y);
	col = mix(col, col * vec3(0.62, 0.7, 0.72), wet * wet_darken * 2.0);
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));

	// NOTE: no NORMAL_MAP here, deliberately. The chunk mesh is built with
	// SurfaceTool and carries no tangent array, and in Godot 4.3 GL Compatibility
	// a normal map without tangents NaNs the lighting — the entire terrain
	// rendered invisible the last time that was tried. Surface relief comes from
	// the geometry (48x48 quads) and the albedo detail tiling instead.
	ROUGHNESS = clamp(0.95 - w_sand * 0.1 - wet * 0.35, 0.25, 1.0);
	SPECULAR = 0.25 + wet * 0.3;
}
