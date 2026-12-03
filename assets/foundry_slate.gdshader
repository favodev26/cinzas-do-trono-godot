shader_type spatial;
varying vec2 roof_position;

void vertex() {
	roof_position = VERTEX.zx;
}

void fragment() {
	vec2 tiles = roof_position * vec2(14.0, 9.0);
	float row = floor(tiles.y);
	tiles.x += mod(row, 2.0) * 0.5;
	float variation = fract(sin(dot(floor(tiles), vec2(31.7, 87.1))) * 4758.54);
	vec2 uv = fract(tiles);
	float seam = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float aa = clamp(max(fwidth(tiles.x), fwidth(tiles.y)), 0.012, 0.24);
	float face = smoothstep(0.018, 0.018 + aa, seam);
	vec3 slate = mix(vec3(0.20,0.21,0.28), vec3(0.37,0.34,0.43), variation);
	ALBEDO = slate * (0.70 + 0.30 * face) + vec3(0.052) * (1.0-smoothstep(0.06,0.20,uv.y)) * face;
	ROUGHNESS = 0.78;
}
