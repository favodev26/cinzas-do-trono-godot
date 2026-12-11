shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float shade = mix(0.60, 0.0, smoothstep(0.35, 0.63, UV.x));
	float vignette = smoothstep(0.38, 0.78, distance(UV, vec2(0.57, 0.47)));
	COLOR = vec4(0.024, 0.049, 0.060, min(0.96, shade + vignette * 0.22));
}
