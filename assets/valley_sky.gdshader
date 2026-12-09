shader_type sky;

uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 mist : source_color;
uniform vec3 solar_direction;
uniform float darkness;
uniform float evening_glow;
uniform vec2 drift;

float hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float field(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void sky() {
	vec3 d=normalize(EYEDIR);
	float h=max(d.y,0.);
	vec3 color=mix(horizon.rgb,zenith.rgb,smoothstep(-.04,.8,h));
	float facing=max(dot(d,solar_direction),0.);
	color+=vec3(.38,.14,.04)*pow(facing,9.)*evening_glow;
	color+=vec3(.48,.28,.10)*pow(facing,90.)*(1.-darkness);
	color+=vec3(1.,.77,.43)*smoothstep(.99970,.99985,facing)*1.6;
	float moon=max(dot(d,-solar_direction),0.);
	color+=vec3(.07,.11,.22)*pow(moon,160.)*darkness;
	color+=vec3(.7,.81,.95)*smoothstep(.99965,.99982,moon)*darkness;
	vec2 star_uv=SKY_COORDS*vec2(590.,235.);
	vec2 cell=floor(star_uv);
	float spark=hash(cell);
	vec2 offset=fract(star_uv)-(.22+.56*vec2(hash(cell+3.),hash(cell+9.)));
	float star=(1.-smoothstep(.04,.23,length(offset)))*step(.978,spark);
	color+=vec3(.70,.81,1.)*star*darkness*smoothstep(.025,.25,h);
	// A stretched layer over the valley gives distant clouds a narrow profile.
	vec2 uv=d.xz/max(.12,h+.10)*vec2(1.35,2.5)+drift;
	float cloud=field(uv)*.57+field(uv*2.11+13.)*.28+field(uv*4.3-7.)*.15;
	float cover=smoothstep(.49,.67,cloud)*smoothstep(.015,.12,h);
	vec2 sunward=solar_direction.xz*.11;
	float near_sun=field(uv+sunward)*.57+field((uv+sunward)*2.11+13.)*.28;
	float rim=clamp((cloud-(near_sun+.075))*5.,0.,1.);
	vec3 underside=mist.rgb*vec3(.69,.74,.83);
	vec3 cloud_tone=mix(mist.rgb*1.04,underside,smoothstep(.57,.80,cloud));
	cloud_tone+=vec3(.19,.15,.10)*rim*(1.-darkness);
	color=mix(color,cloud_tone,cover*.86);
	COLOR=mix(horizon.rgb*.85,color,smoothstep(-.16,.02,d.y));
}
