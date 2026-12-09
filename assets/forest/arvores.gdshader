shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://assets/vale_vento.gdshaderinc"
uniform sampler2D sprays : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hero = vec3(0.,-99.,0.);
varying vec3 world;
varying float leaf;

void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	leaf=UV2.y;
	vec3 rest=VERTEX-root;
	float h=max(rest.y,0.);
	float lever=smoothstep(.65,4.9,h);
	float outer=smoothstep(.42,2.15,length(rest.xz))*smoothstep(.75,2.05,h);
	// Wood and leaf bases follow one bend. Only the free end of a spray flutters.
	vec2 gust=valley_wind(root.xz+rest.xz*.42,TIME-.08*h);
	float bend=(.052*h+.10*outer)*lever;
	float tip=smoothstep(.16,.86,UV2.x)*leaf;
	float ripple=sin(dot(VERTEX.xz,vec2(1.6,.88))-TIME*3.6+.9*h);
	VERTEX.xz+=gust*(bend+.076*tip)+WIND_HEADING*(.043*ripple*tip);
	VERTEX.y+=.048*ripple*tip-.028*dot(gust,gust)*lever;
	NORMAL=normalize(NORMAL+vec3(gust.x*.09,-.015, gust.y*.09)*(lever+tip));
	world=VERTEX;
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
