shader_type spatial;
#include "res://assets/relevo.gdshaderinc"
uniform sampler2D surface_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float metres_per_tile = 2.8;
varying vec3 position_metres;
varying vec3 world_normal;
void vertex(){
	position_metres=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 n=abs(world_normal);
	vec2 uv=n.y>.7 ? position_metres.xz : (n.x>n.z ? position_metres.zy : position_metres.xy);
	vec3 pigment=texture(surface_map,uv/vec2(metres_per_tile)).rgb;
	float value=dot(pigment,vec3(.30,.58,.12));
	ALBEDO=mix(pigment,vec3(value),.43)*tint.rgb;
	NORMAL=relief_normal(NORMAL,VERTEX,.035*value);
	ROUGHNESS=mix(.97,.79,smoothstep(.16,.59,value));
}
