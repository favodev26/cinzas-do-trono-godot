shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float shade = mix(0.92, 0.04, smoothstep(0.10, 0.75, UV.x));
	float vignette = smoothstep(0.38, 0.78, distance(UV, vec2(0.57, 0.47)));
	COLOR = vec4(0.024, 0.049, 0.060, min(0.96, shade + vignette * 0.22));
}
