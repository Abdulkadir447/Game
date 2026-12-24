shader_type spatial;
// Character material: base PBR texture (linen / leather / metal) tinted by
// vertex-free uniform `tint`, plus hit-flash and rim light so characters
// read like stylized fantasy heroes in any lighting.

uniform sampler2D base_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D base_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D base_r : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 2.0;
uniform float roughness_mult = 1.0;
uniform float metallic = 0.0;
uniform float rim_strength = 0.35;
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float flash = 0.0;      // 0..1 white hit flash, driven from code
uniform float flash_glow = 0.0; // coloured magic glow (affinity, buffs)
uniform vec4 flash_color : source_color = vec4(0.4, 0.9, 1.0, 1.0);
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 base = texture(base_a, uv).rgb;
	ALBEDO = base * tint.rgb;
	NORMAL_MAP = texture(base_n, uv).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = clamp(texture(base_r, uv).r * roughness_mult, 0.05, 1.0);
	METALLIC = metallic;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = rim_color.rgb * rim * rim_strength + vec3(flash) + flash_color.rgb * flash_glow;
}
