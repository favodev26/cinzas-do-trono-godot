// Derivatives of height in metres, projected onto the visible surface.
vec3 relief_normal(vec3 n, vec3 view_position, float height) {
	vec3 dx=dFdx(view_position), dy=dFdy(view_position);
	vec3 tangent=cross(dy,n), bitangent=cross(n,dx);
	float area=dot(dx,tangent);
	vec3 gradient=(tangent*dFdx(height)+bitangent*dFdy(height))*sign(area)/max(abs(area),.000001);
	return normalize(n-gradient/(1.+length(gradient)));
}
