shader_type spatial;
uniform vec4 stone : source_color;
varying vec3 p;
void vertex() { p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	float seam = p.y + .24*p.x-.12*p.z + .12*sin(p.x*1.7 + .6*p.z) + .055*sin(4.6*p.z);
	float layer = sin(seam*13.4)+.55*sin(seam*22.0+.7);
	float split = smoothstep(.98,1.35,layer);
	float grit = sin(p.x*22. + p.z*9.)*sin(p.y*21. - p.x*5.);
	ALBEDO = stone.rgb*(1.02 + layer*.048 - split*.19 + grit*.027) + vec3(.025,.022,.017)*smoothstep(.91,1.,sin(seam*5.1));
	ROUGHNESS=.92-.11*split;
}
