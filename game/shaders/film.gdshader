shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Clear blue film that rolls back from its right edge. p runs from 0 (stuck) to 1 (off).
uniform float p = 0.0;
uniform vec2 size = vec2(4.4, 4.4);
varying float tab;
void vertex() {
	float R = 0.42;
	float d = size.x * 0.5 - VERTEX.x; // distance from the edge you pull
	float front = p * (size.x + 1.6);
	float over = front - d;
	float x = d, h = 0.03;
	if (over > 0.0) {
		if (over < PI * R) { x = front - R * sin(over / R); h = R * (1.0 - cos(over / R)); }
		else { x = front + over - PI * R; h = 2.0 * R; }
	}
	VERTEX.x = size.x * 0.5 - x; VERTEX.z = h;
	tab = 1.0 - step(0.55, d);
}
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n = dot(n, VIEW) < 0.0 ? -n : n;
	float shine = pow(max(dot(n, normalize(VIEW + (VIEW_MATRIX * vec4(-0.36841, 0.56679, 0.73683, 0.0)).xyz)), 0.0), 40.0);
	ALBEDO = mix(vec3(0.03, 0.26, 0.62), vec3(0.85, 0.12, 0.04), tab) * (0.55 + 0.45 * n.z) + shine * 0.6;
	ALPHA = mix(0.55, 1.0, tab);
}
