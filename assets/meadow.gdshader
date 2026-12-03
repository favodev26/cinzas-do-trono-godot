shader_type spatial;
render_mode cull_disabled;
varying float height;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	height=UV.y;
	float wind=sin(p.x*1.4+p.z*.71+TIME*1.55)*.045+sin(p.z*2.8-TIME*.93)*.016;
	VERTEX.x+=wind*height*height;
	VERTEX.z+=.46*wind*height;
}
void fragment(){
	ALBEDO=COLOR.rgb*mix(.62,1.03,height);
	ROUGHNESS=.91;
	BACKLIGHT=ALBEDO*.12;
}
