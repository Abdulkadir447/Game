shader_type spatial;
// Glowing waystone / shrine rune swirl.
uniform vec4 rune_color : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform float energy = 1.0;
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c);
	float ang = atan(c.y, c.x);
	float swirl = sin(ang * 3.0 - TIME * 2.0 + r * 14.0) * 0.5 + 0.5;
	float glyph = smoothstep(0.5, 0.15, r) * (0.4 + swirl * 0.6);
	ALBEDO = rune_color.rgb * 0.4;
	EMISSION = rune_color.rgb * glyph * 2.4 * energy;
	ROUGHNESS = 1.0;
}
