shader_type spatial;
uniform vec4 wool : source_color = vec4(0.22,0.10,0.19,1.0);
uniform vec4 stitch : source_color = vec4(0.58,0.40,0.23,1.0);
varying vec3 local_pos;
void vertex(){ local_pos = VERTEX; }
void fragment(){
	float x = abs(local_pos.x);
	float z = abs(mod(local_pos.z+1.5,3.0)-1.5);
	float diamond = abs(x+z*0.84-0.78);
	float inner = abs(x+z*0.84-0.54);
	float motif = 1.0-smoothstep(0.014,0.038,min(diamond,inner));
	float hem = 1.0-smoothstep(0.014,0.035,min(abs(x-1.74),abs(x-1.58)));
	float dye = 0.92+0.08*cos(local_pos.z*3.0+x);
	ALBEDO=mix(wool.rgb*dye,stitch.rgb,max(hem,motif*0.54));
	ROUGHNESS=0.96;
}
