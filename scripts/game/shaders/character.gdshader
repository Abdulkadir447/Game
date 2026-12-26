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
uniform float rim_strength = 0.14;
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
	// Keep the texture's DETAIL but let the tint own the HUE and brightness:
	// normalise the base texture around its own mean so a bright linen albedo
	// can never wash a dark tint out to white (the v3 washed-out characters).
	vec3 base_tex = texture(base_a, uv).rgb;
	float base_l = max(dot(base_tex, vec3(0.299, 0.587, 0.114)), 0.001);
	vec3 detail = mix(vec3(1.0), base_tex / base_l, 0.55);
	ALBEDO = clamp(tint.rgb * detail, vec3(0.0), vec3(1.0));
	vec3 nrm = texture(base_n, uv).rgb;
	nrm = clamp(nrm, vec3(0.05, 0.05, 0.5), vec3(0.95, 0.95, 1.0));
	if (!(nrm.x >= 0.0) || !(nrm.y >= 0.0) || !(nrm.z >= 0.0)) {
		nrm = vec3(0.5, 0.5, 1.0);
	}
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = clamp(texture(base_r, uv).r * roughness_mult, 0.05, 1.0);
	METALLIC = metallic;
	// rim light only on the silhouette edge, and subtle — never a white haze
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = rim_color.rgb * rim * rim_strength + vec3(flash) + flash_color.rgb * flash_glow;
}
