shader_type spatial;
varying vec2 ground;
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float grain(vec2 p){
	vec2 base=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(base),hash(base+vec2(1,0)),f.x),mix(hash(base+vec2(0,1)),hash(base+vec2(1,1)),f.x),f.y);
}
void fragment(){
	float mottle=grain(ground*1.6)*.30+grain(ground*.42)*.24;
	float grit=mix(grain(ground*19.),.5,smoothstep(.25,1.3,length(fwidth(ground))*19.));
	float ruts=sin(ground.y*9.+grain(ground*.76)*4.);
	ALBEDO=COLOR.rgb*(.48+mottle+grit*.14+.026*ruts);
	vec2 courses=mat2(vec2(.91,.42),vec2(-.42,.91))*ground*vec2(1.7,2.65);
	courses.x+=.5*mod(floor(courses.y),2.)+.09*grain(ground*.9);
	vec2 cell=fract(courses)-.5;
	vec2 edge=abs(cell)-vec2(.36,.31);
	float joint=length(max(edge,vec2(0.)))+min(max(edge.x,edge.y),0.)-.12;
	float aa=clamp(fwidth(joint),.012,.16);
	float face=1.-smoothstep(-aa,aa,joint);
	float stone=hash(floor(courses));
	vec3 sett=mix(vec3(.29,.265,.295),vec3(.51,.455,.405),stone);
	float wear=grain(ground*4.4);
	sett*=.81+.14*grit+.13*wear+.08*cell.y;
	float paved=smoothstep(.08,.91,UV.x+.15*(grain(ground*2.)-.5));
	vec3 mortar=mix(vec3(.22,.20,.20),vec3(.18,.22,.15),smoothstep(.56,.76,grain(ground*.72)));
	float lip=face*(1.-smoothstep(-.19,-.02,-abs(joint)));
	sett+=vec3(.055,.044,.037)*lip*max(cell.y*1.9,0.);
	ALBEDO=mix(ALBEDO,mix(mortar,sett,face),paved);
	float rim=(1.-smoothstep(.015,.11,abs(joint)))*face*paved;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(cell.x*.26,0.,cell.y*.28)*rim);
	ROUGHNESS=mix(.93,.71+.11*wear,paved*face);
}
