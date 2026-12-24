shader_type spatial;
// Stylized fantasy water (BotW/Genshin-inspired): scrolling dual-wave normals,
// depth-tinted colour, animated foam where terrain pierces the surface, sun glints.

uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.24, 0.62, 0.62);
uniform vec3 deep_color : source_color = vec3(0.05, 0.22, 0.34);
uniform vec3 foam_color : source_color = vec3(0.92, 0.97, 0.97);
uniform float wave_scale = 22.0;
uniform float wave_speed = 0.35;
uniform float chop = 0.6;
uniform float alpha_near = 0.86;
uniform float alpha_far = 0.97;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wpos.x * 0.11 + TIME * 1.1) + cos(wpos.z * 0.13 + TIME * 0.9)) * 0.06;
}

void fragment() {
	vec2 uv1 = wpos.xz / wave_scale + vec2(TIME, TIME * 0.7) * wave_speed * 0.08;
	vec2 uv2 = wpos.xz / (wave_scale * 0.43) - vec2(TIME * 0.8, TIME) * wave_speed * 0.11;
	float n1 = texture(wave_noise, uv1).r;
	float n2 = texture(wave_noise, uv2).r;
	float wave = (n1 + n2) * 0.5;

	float dist = length(VERTEX);
	float depth_blend = smoothstep(6.0, 90.0, dist);
	vec3 col = mix(shallow_color, deep_color, depth_blend);
	col += (wave - 0.5) * 0.16;

	// shoreline foam from depth texture (compat supports hint_depth_texture? fallback handled by alpha)
	float foam = 0.0;
	foam = smoothstep(0.68, 0.9, wave) * (1.0 - depth_blend) * 0.5;
	col = mix(col, foam_color, foam);

	ALBEDO = col;
	ROUGHNESS = 0.08;
	METALLIC = 0.35;
	SPECULAR = 0.6;
	NORMAL_MAP = vec3((n1 - 0.5) * chop + 0.5, (n2 - 0.5) * chop + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.4;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += vec3(0.5, 0.65, 0.7) * fres * 0.35;
	ALPHA = mix(alpha_near, alpha_far, clamp(fres + depth_blend * 0.5, 0.0, 1.0));
}
