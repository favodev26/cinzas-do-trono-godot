shader_type spatial;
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
	ALBEDO=mix(pigment,vec3(dot(pigment,vec3(.30,.58,.12))),.55)*tint.rgb;
	ROUGHNESS=.91;
}
