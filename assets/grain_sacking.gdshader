shader_type spatial;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float a=sin((local.x+local.z*.43)*165.);
	float b=sin(local.y*154.);
	float weave=.5+.5*a*b;
	float visible_thread=1.-smoothstep(.002,.014,length(fwidth(local)));
	float band=1.-smoothstep(.015,.04,abs(local.y+.13));
	ALBEDO=mix(vec3(.46,.31,.16),vec3(.59,.43,.23),weave*visible_thread+.25*(1.-visible_thread));
	ALBEDO=mix(ALBEDO,vec3(.23,.30,.23),band*.85);
	ROUGHNESS=.98;
}
