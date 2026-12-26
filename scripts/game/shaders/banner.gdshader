shader_type spatial;
// Cloth banner with gentle wave (village pennants).
uniform vec4 cloth_color : source_color = vec4(0.6, 0.2, 0.2, 1.0);
uniform sampler2D cloth_a : source_color, filter_linear_mipmap, repeat_enable;
void vertex() {
	float w = UV.y;
	VERTEX.z += sin(UV.x * 6.0 + TIME * 3.0) * 0.06 * w;
	VERTEX.x += sin(TIME * 1.8 + UV.y * 3.0) * 0.03 * w;
}
void fragment() {
	ALBEDO = texture(cloth_a, UV * 2.0).rgb * cloth_color.rgb;
	ROUGHNESS = 0.9;
}
