shader_type spatial;
#include "res://assets/relevo.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform float relief : hint_range(0.0, 1.0) = 0.55;
varying vec3 world_pos;

float random_cell(vec3 cell) {
	cell = fract(cell * vec3(0.1031, 0.0987, 0.1099));
	cell += dot(cell, cell.yzx + 31.73);
	return fract((cell.x + cell.z) * cell.y);
}

float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(random_cell(i), random_cell(i+vec3(1,0,0)), random_cell(i+vec3(0,1,0)), random_cell(i+vec3(1,1,0)));
	vec4 b = vec4(random_cell(i+vec3(0,0,1)), random_cell(i+vec3(1,0,1)), random_cell(i+vec3(0,1,1)), random_cell(i+vec3(1,1,1)));
	vec4 layer = mix(a, b, f.z);
	return mix(mix(layer.x, layer.y, f.x), mix(layer.z, layer.w, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float cloud = grain(world_pos * 1.4 + vec3(3.8));
	float fleck = grain(world_pos * 14.0);
	float seam = abs(grain(world_pos * 2.65 + cloud) - 0.5);
	float vein = 1.0 - smoothstep(0.008, 0.042, seam);
	float patina = 0.65 + 0.39 * cloud + 0.21 * fleck - 0.07 * vein;
	ALBEDO = COLOR.rgb * tint.rgb * mix(1.0, patina, relief);
	NORMAL=relief_normal(NORMAL,VERTEX,relief*(.021*cloud+.006*fleck-.009*vein));
	ROUGHNESS = 0.68 + 0.27 * cloud;
}
