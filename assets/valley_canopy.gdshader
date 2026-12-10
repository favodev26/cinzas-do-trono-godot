shader_type spatial;
uniform vec3 hero = vec3(0.,-99.,0.);
varying vec3 world;
varying float stone;
varying float geology;
varying float slope;
float stone_hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float mineral_noise(vec2 p) {
	vec2 cell=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(stone_hash(cell),stone_hash(cell+vec2(1.,0.)),f.x),
		mix(stone_hash(cell+vec2(0.,1.)),stone_hash(cell+1.),f.x),f.y);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	stone=UV2.x;
	geology=UV2.y;
	slope=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
	// Keep foreground boulders clear of the player's sightline.
	vec3 to_eye=CAMERA_POSITION_WORLD-hero;
	float segment_length=max(length(to_eye),.001);
	vec3 camera_axis=to_eye/segment_length;
	vec3 delta=world-hero;
	float front=dot(delta,camera_axis);
	float radial=length(delta-camera_axis*clamp(front,0.,segment_length));
	float coverage=smoothstep(.48,.98,radial);
	coverage=mix(1.,coverage,smoothstep(.15,.68,front));
	float pattern=fract(dot(floor(FRAGCOORD.xy*.5),vec2(.75487767,.56984029)));
	if(pattern>coverage){discard;}
	float fleck=.97+.03*sin(world.x*12.+world.z*8.+world.y*3.);
	ALBEDO=COLOR.rgb*fleck;
	if (stone>.5) {
		vec2 plane=world.xz+world.y*vec2(.57,-.81);
		float cloud=mineral_noise(plane*2.1);
		float chips=mineral_noise(plane*22.);
		float strata=world.y*11.5+dot(world.xz,vec2(1.34,-.78))+2.8*cloud;
		float aa=1.-smoothstep(.4,2.5,fwidth(strata));
		float layers=geology>.5 && geology<1.5 ? .32 : .085;
		float split=smoothstep(.71,.99,cos(strata))*aa;
		float patch=.48+.24*sin(world.x*1.7+world.z*1.3)+.18*sin(world.z*3.2-world.y*2.7);
		float lichen=smoothstep(.54,.71,patch)*smoothstep(.36,.85,slope);
		float grain=sin(dot(world,vec3(42.1,31.7,19.3)))*sin(dot(world,vec3(-17.3,27.1,36.7)));
		float close=1.-smoothstep(.012,.064,length(fwidth(world)));
		vec3 mineral=COLOR.rgb*(.86+.22*cloud+.09*UV.x-layers*split+.047*sin(strata*.42));
		mineral*=1.+(chips-.5)*.24*close;
		if (geology<.5) mineral+=vec3(.14,.12,.10)*smoothstep(.58,.82,chips+.12*grain)*close;
		if (geology>2.5 && geology<3.5) {
			float vein=abs(sin(strata*.56+cloud*2.4));
			mineral=mix(mineral,vec3(.70,.58,.50),(1.-smoothstep(.03,.12,vein))*.85*aa);
		}
		if (geology>4.5) {
			mineral=mix(mineral*vec3(.72,.68,.82),mineral*vec3(1.08,1.10,1.13),smoothstep(.20,.92,UV.x));
			mineral+=vec3(.085,.077,.12)*pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
			mineral+=vec3(.08,.069,.085)*smoothstep(.81,.98,cos(strata*1.8+2.*cloud))*aa;
			lichen=0.;
		}
		ALBEDO=mix(mineral,vec3(.285,.318,.18),lichen*.43);
	}
	ROUGHNESS=geology>4.5 ? .29 : (geology>3.5 ? .65 : .90);
}
