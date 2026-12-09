shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://assets/vale_vento.gdshaderinc"
varying float height;
void vertex(){
	height=UV.y;
	vec2 gust=valley_wind(VERTEX.xz,TIME);
	float flick=sin(dot(VERTEX.xz,vec2(2.15,1.1))-TIME*3.6);
	VERTEX.xz+=(.096*gust+.024*flick*WIND_HEADING)*height*height;
	NORMAL=normalize(NORMAL+vec3(gust.x,0.,gust.y)*height*.12);
}
void fragment(){
	ALBEDO=COLOR.rgb*mix(.62,1.03,height);
	ROUGHNESS=.91;
	BACKLIGHT=ALBEDO*.12;
}
