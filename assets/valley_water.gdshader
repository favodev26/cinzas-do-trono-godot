shader_type spatial;
#include "res://assets/vale_vento.gdshaderinc"
varying vec3 world_pos;
varying float gust;
float water_hash(vec2 cell) {
	vec3 n=fract(cell.xyx*vec3(.1031,.11369,.13787));
	n+=dot(n,n.yzx+19.19);
	return fract((n.x+n.y)*n.z);
}
float eddy(vec2 p) {
	vec2 cell=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(water_hash(cell),water_hash(cell+vec2(1.,0.)),f.x),
		mix(water_hash(cell+vec2(0.,1.)),water_hash(cell+1.),f.x),f.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	gust=dot(valley_wind(world_pos.xz,TIME),WIND_HEADING);
	VERTEX.y+=.019*gust*smoothstep(.04,.55,UV.x);
}
void fragment(){
	float t=TIME*.74;
	vec2 stream=vec2(world_pos.x,UV.y);
	float bend=eddy(stream*vec2(.68,1.13)-vec2(t*.28,0.));
	float shallows=max(smoothstep(1.95,3.65,abs(UV.y)),1.-smoothstep(.03,.78,UV.x));
	float first=stream.y*11.+stream.x*2.2+5.*bend-t*1.7+.54*gust;
	float second=stream.x*4.2-stream.y*7.8+t*1.25+4.1*bend;
	float a=sin(first)*(1.-smoothstep(.9,3.,fwidth(first)));
	float b=sin(second)*(1.-smoothstep(.9,3.,fwidth(second)));
	float ripples=a*.63+b*.37;
	vec3 deep=vec3(.055,.174,.190);
	vec3 shoal=vec3(.19,.30,.245)*(.91+.16*bend);
	float reflection=smoothstep(.58,.92,ripples)*smoothstep(.40,.76,bend);
	float lace=smoothstep(.73,.93,ripples)*smoothstep(.54,.75,bend)*shallows;
	ALBEDO=mix(deep,shoal,shallows)+vec3(.13,.17,.16)*reflection+vec3(.14,.15,.12)*lace;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.026*b,0.,.046*a));
	float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=mix(ALBEDO,vec3(.25,.37,.40),.24*fresnel);
	ROUGHNESS=mix(.36,.53,shallows); METALLIC=.025;
}
