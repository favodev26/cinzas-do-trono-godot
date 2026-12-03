shader_type spatial;
uniform vec3 hero = vec3(0.,-99.,0.);
varying vec3 world;
varying float crown;
varying float height_in_cluster;
void vertex(){crown=INSTANCE_CUSTOM.r; height_in_cluster=clamp(VERTEX.y+.5,0.,1.); world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	// Open a small sightline through foreground crowns and boulders.
	vec3 to_eye=CAMERA_POSITION_WORLD-hero;
	float segment_length=max(length(to_eye),.001);
	vec3 camera_axis=to_eye/segment_length;
	vec3 delta=world-hero;
	float front=dot(delta,camera_axis);
	float radial=length(delta-camera_axis*clamp(front,0.,segment_length));
	float coverage=smoothstep(.38,.83,radial);
	coverage=mix(1.,coverage,smoothstep(.15,.68,front));
	float pattern=fract(dot(floor(FRAGCOORD.xy*.5),vec2(.75487767,.56984029)));
	if(pattern>coverage){discard;}
	float fleck=.97+.03*sin(world.x*12.+world.z*8.+world.y*3.);
	vec3 leaf_tone=mix(vec3(.70,.80,.83),vec3(1.10,1.10,.89),height_in_cluster);
	ALBEDO=COLOR.rgb*fleck*mix(vec3(1.),leaf_tone,crown);
	ROUGHNESS=.90;
}
