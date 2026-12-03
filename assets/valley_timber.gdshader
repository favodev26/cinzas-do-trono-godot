shader_type spatial;
uniform vec4 timber : source_color;
varying vec3 board;
varying vec3 face_normal;
varying float board_id;

void vertex() {
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX * span;
	// Keep the grain along each plank, even on a rotated roof beam.
	if (span.y > max(span.x,span.z)) { board = local.yxz; face_normal = NORMAL.yxz; }
	else if (span.z > span.x) { board = local.zxy; face_normal = NORMAL.zxy; }
	else { board = local; face_normal = NORMAL; }
	board_id = fract(sin(dot(MODEL_MATRIX[3].xz,vec2(31.1,17.7))) * 4158.7);
}
void fragment() {
	float end_grain = smoothstep(.55,.9,abs(face_normal.x));
	float rings = length(board.yz + vec2(.13,.23 + .2*board_id));
	float drift = .010*sin(board.x*2.9 + 4.0*board_id) + .005*sin(board.x*6.1+board.z);
	float phase = 185.0*(rings+drift*(1.0-end_grain));
	float fade = 1.0-smoothstep(.5,3.0,fwidth(phase));
	float stripe = smoothstep(.48,.98,sin(phase))*fade;
	float band = sin(rings*31.0+board_id*5.0);
	ALBEDO = timber.rgb * (.96 + .09*band + .11*board_id - .16*stripe);
	ROUGHNESS = .81+.10*stripe;
}
