shader_type spatial;
uniform vec3 hero = vec3(0.,-99.,0.);
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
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
	ROUGHNESS=.90;
}
