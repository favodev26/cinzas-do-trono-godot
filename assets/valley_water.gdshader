shader_type spatial;
varying vec3 world_pos;
void vertex(){ world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float t=TIME*.74;
	float bend=sin(world_pos.x*.38+world_pos.z*.52)*.65;
	float a=sin(world_pos.z*8.4+world_pos.x*1.5+bend-t*1.7);
	float b=sin(world_pos.x*3.5-world_pos.z*6.1+t*1.25+bend);
	float ripples=a*.63+b*.37;
	float bank=smoothstep(1.75,3.7,abs(UV.y));
	float shallows=max(bank,1.-smoothstep(.03,.78,UV.x));
	vec3 deep=vec3(.043,.19,.23);
	vec3 shoal=vec3(.18,.36,.32);
	float reflection=smoothstep(.60,.93,ripples);
	float lace=smoothstep(.74,.96,sin(abs(UV.y)*19.+a*.95-t)) * smoothstep(.22,.70,a*.55+b*.45);
	ALBEDO=mix(deep,shoal,shallows)+vec3(.13,.19,.18)*reflection+vec3(.27,.31,.26)*lace*shallows;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.035*b,0.,.052*a));
	ROUGHNESS=mix(.29,.48,shallows); METALLIC=.08;
}
