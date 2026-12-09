shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
uniform float intensity;
varying float glow;
void vertex(){
	float phase=INSTANCE_CUSTOM.r*6.28318;
	float t=TIME*(.48+.36*INSTANCE_CUSTOM.g)+phase;
	vec3 p=MODEL_MATRIX[3].xyz+vec3(.73*sin(t),.22*sin(t*1.3+phase),.54*cos(t*.82));
	glow=smoothstep(.12,.92,sin(t*2.9+phase)*.5+.5)*intensity;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(p,1.));
}
void fragment(){
	float r=length(UV-.5)*2.;
	float core=1.-smoothstep(.03,.27,r);
	ALBEDO=mix(vec3(.48,.72,.18),vec3(1.,.97,.58),core);
	ALPHA=(.46*pow(max(0.,1.-r),2.)+.54*core)*glow;
}
