shader_type spatial;
uniform vec3 hero = vec3(0.,-99.,0.);
varying vec3 world;
varying float stone;
varying float slope;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	stone=UV2.x;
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
		float strata=world.y*11.5+dot(world.xz,vec2(1.34,-.78))+.56*sin(world.x*2.2+world.z*.61);
		float aa=1.-smoothstep(.4,2.5,fwidth(strata));
		float split=smoothstep(.77,1.,cos(strata))*aa;
		float patch=.48+.24*sin(world.x*1.7+world.z*1.3)+.18*sin(world.z*3.2-world.y*2.7);
		float lichen=smoothstep(.54,.71,patch)*smoothstep(.36,.85,slope);
		ALBEDO=mix(COLOR.rgb*(1.02-.21*split+.045*sin(strata*.42)),vec3(.285,.318,.18),lichen*.65);
	}
	ROUGHNESS=.90;
}
