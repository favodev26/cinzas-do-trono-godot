shader_type spatial;
#include "res://assets/relevo.gdshaderinc"
uniform sampler2D roads : filter_linear, repeat_disable;
uniform float span;
varying vec2 ground;

void vertex() { ground = VERTEX.xz; }

// Hash the corner itself so neighbouring cells agree at every shared edge.
float hash_corner(ivec2 cell) {
	uint h = uint(cell.x)*1597334677u ^ uint(cell.y)*3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) * (1.0/4294967296.0);
}

float grain(vec2 p) {
	ivec2 cell = ivec2(floor(p));
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash_corner(cell), hash_corner(cell+ivec2(1,0)), f.x),
	           mix(hash_corner(cell+ivec2(0,1)), hash_corner(cell+ivec2(1,1)), f.x), f.y);
}

void fragment() {
	vec2 mask = texture(roads, ground/span+.5).rg;
	float patch = grain(ground*.36);
	float fleck = grain(ground*2.1);
	float pixel = max(fwidth(ground.x), fwidth(ground.y));
	float grit = mix(grain(ground*14.), .5, smoothstep(.02,.10,pixel));
	float trail = smoothstep(.12,.85,mask.r + .26*(fleck-.5));
	float meters = (1.-mask.g)*2.25;
	float furrow = (1.-smoothstep(.06,.23+min(pixel,.3),abs(meters-.78+(fleck-.5)*.14)))
	               * smoothstep(.13,.62,patch+.18*fleck);
	vec3 soil = COLOR.rgb*(.71+.15*patch+.14*fleck);
	vec3 clay = mix(vec3(.235,.158,.098),vec3(.395,.305,.202),.62*patch+.38*fleck);
	clay *= (.91+.18*grit)*(1.-.28*furrow);
	// Small broken stones catch light in the crown and at the road shoulders.
	vec2 cells = mat2(vec2(.94,.34),vec2(-.34,.94))*ground*4.7;
	ivec2 cell = ivec2(floor(cells));
	float scatter = hash_corner(cell);
	vec2 center = .25+.50*vec2(scatter,hash_corner(cell+ivec2(24,-51)));
	vec2 local = fract(cells)-center;
	local.x += local.y*(1.4*scatter-.7);
	float size = .045+.095*hash_corner(cell+ivec2(-3,7));
	float edge = max(abs(local.x)*.9, abs(local.y)*1.55)+.20*length(local);
	float stone = (1.-smoothstep(size,size+.03+min(pixel*2.,.18),edge))
	              * smoothstep(.50,.78,scatter+.35*(patch-.5))*(1.-smoothstep(.025,.10,pixel))*(1.-furrow);
	clay = mix(clay, mix(vec3(.26,.22,.17),vec3(.46,.40,.32),center.y),stone*.84);
	ALBEDO = mix(soil,clay,trail);
	NORMAL = relief_normal(NORMAL,VERTEX,trail*(.008*grit+.011*stone-.027*furrow));
	ROUGHNESS = .98-.12*trail*furrow;
}
