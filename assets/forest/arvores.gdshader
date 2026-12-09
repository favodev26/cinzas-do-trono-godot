shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sprays : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hero = vec3(0.,-99.,0.);
varying vec3 world;
varying float leaf;

void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	leaf=UV2.y;
	float gust=sin(TIME*1.15+root.x*.15+root.z*.11)+.31*sin(TIME*2.03+VERTEX.y*1.6+root.z*.19);
	VERTEX.xz+=vec2(.073,.026)*gust*UV2.x;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 tint=COLOR.rgb;
	if (leaf>.5) {
		vec4 foliage=texture(sprays,UV);
		float distance_blend=smoothstep(12.,85.,length(CAMERA_POSITION_WORLD-world));
		if (foliage.a<mix(.38,.24,distance_blend)) { discard; }
		tint*=foliage.rgb;
		if (!FRONT_FACING) { NORMAL=-NORMAL; }
	}
	vec3 sight=CAMERA_POSITION_WORLD-hero;
	float t=clamp(dot(world-hero,sight)/max(dot(sight,sight),.001),0.,1.);
	float radial=length(world-hero-sight*t);
	float cover=mix(1.,smoothstep(.45,.95,radial),smoothstep(.02,.18,t));
	if(fract(dot(floor(FRAGCOORD.xy*.5),vec2(.75487767,.56984029)))>cover) { discard; }
	ALBEDO=tint;
	ROUGHNESS=.94;
	SPECULAR=.19;
	BACKLIGHT=tint*.18*leaf;
}
