shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;

void fragment(){
	vec3 source=texture(frame,SCREEN_UV).rgb;
	float luma=dot(source,vec3(.28,.57,.15));
	float value=smoothstep(.045,.78,luma);
	vec3 ink=mix(vec3(.035,.095,.11),vec3(.22,.39,.39),smoothstep(.06,.61,value));
	ink=mix(ink,vec3(.93,.86,.67),smoothstep(.48,1.,value));
	float rust=smoothstep(.035,.22,source.r-source.b)*smoothstep(.08,.32,luma);
	ink=mix(ink,vec3(.63,.25,.12)+.37*value,rust*.68);
	vec2 paper=SCREEN_UV*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.)*720.;
	float cut=smoothstep(.81,.98,sin((paper.x*.60+paper.y*.98)*1.04));
	ink+=vec3(.050,.048,.040)*cut*smoothstep(.065,.27,value)*(1.-smoothstep(.35,.62,value));
	COLOR=vec4(mix(source,ink,.69),1.);
}
