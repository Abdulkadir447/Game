shader_type spatial;
// Wind-blown foliage for MultiMesh trees, bushes and grass. Vertex colour
// carries the tint; COLOR.a marks sway weight (0 trunk, 1 canopy tip).
render_mode cull_disabled;

uniform sampler2D leaf_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D leaf_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float sway = 0.22;
uniform float sway_speed = 1.6;
uniform float uv_scale = 1.5;
uniform float darken_base = 0.35;
varying float sway_w;
varying vec4 vcol;
varying vec3 lpos;

void vertex() {
	sway_w = COLOR.a;
	vcol = COLOR;
	lpos = VERTEX;
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = wpos.x * 0.35 + wpos.z * 0.27;
	float t = TIME * sway_speed;
	float amp = sway * sway_w * sway_w;
	VERTEX.x += (sin(t + phase) + sin(t * 2.3 + phase * 1.7) * 0.4) * amp;
	VERTEX.z += cos(t * 0.9 + phase * 1.3) * amp * 0.7;
}

void fragment() {
	vec3 tex = texture(leaf_a, lpos.xz * uv_scale + lpos.y * 0.3).rgb;
	vec3 tex2 = texture(leaf_a, lpos.xy * uv_scale * 1.3 + lpos.z * 0.3).rgb;
	vec3 leafmix = mix(tex, tex2, 0.5);
	// tint owns the hue, texture supplies leaf detail (never washes out)
	float leaf_l = max(dot(leafmix, vec3(0.299, 0.587, 0.114)), 0.001);
	vec3 leaf_detail = mix(vec3(1.0), leafmix / leaf_l, 0.6);
	vec3 col = vcol.rgb * leaf_detail;
	// ambient-occlusion-style darkening toward the trunk/bottom
	float base_ao = mix(1.0, 1.0 - darken_base, clamp(1.0 - lpos.y * 0.45, 0.0, 1.0));
	ALBEDO = clamp(col * base_ao, vec3(0.0), vec3(1.0));
	vec3 nrm = clamp(texture(leaf_n, lpos.xz * uv_scale).rgb, vec3(0.05, 0.05, 0.5), vec3(0.95, 0.95, 1.0));
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
	// fake subsurface/leaf glow (BACKLIGHT is Godot 3 only): faint self-illum
	EMISSION = col * 0.05 * base_ao;
}
