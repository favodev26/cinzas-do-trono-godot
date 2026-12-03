shader_type spatial;
render_mode unshaded;
varying vec3 furnace;
void vertex(){furnace=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float draft=TIME*.82;
	float eddy=sin(furnace.x*7.1+sin(furnace.y*4.0-draft))+sin(furnace.y*7.5-draft*1.6+furnace.x*2.6);
	float coals=smoothstep(-.65,1.24,eddy);
	ALBEDO=COLOR.rgb*mix(vec3(.64,.35,.23),vec3(1.,.97,.76),coals)+vec3(.08,.04,.01)*coals;
}
