shader_type spatial;
varying vec4 splat;
void vertex() {
	splat = COLOR;
}
void fragment() {
	ALBEDO = vec3(1.0, 0.0, 1.0);
}
