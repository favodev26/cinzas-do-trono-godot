shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	float distance_from_center = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.027, 0.020, 0.046);
	ALPHA = 0.42 * (1.0 - smoothstep(0.12, 1.0, distance_from_center));
}
