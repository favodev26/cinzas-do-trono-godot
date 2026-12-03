shader_type spatial;
uniform vec4 glass_color : source_color;
varying vec2 pane;
void vertex(){pane=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;}
void fragment(){
	vec2 uv=pane*vec2(1.7,2.3);
	float glass=sin(uv.y*3.1+sin(uv.x*4.7))*.07 + sin(uv.x*17.1+uv.y*4.)*.025;
	float seam=abs(fract(uv.y+uv.x*.69)-.5);
	float seam2=abs(fract(uv.y-uv.x*.69)-.5);
	float edge=min(seam,seam2);
	float face=smoothstep(.013,.013+clamp(fwidth(edge),.009,.08),edge);
	vec3 dye=glass_color.rgb*(.77+glass+.10*floor(fract(uv.x*.24+floor(uv.y)*.37)*3.));
	ALBEDO=mix(vec3(.13,.13,.16),dye,face);
	EMISSION=dye*(.21*face);
	ROUGHNESS=.35;
}
