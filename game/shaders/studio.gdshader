shader_type sky;
// Two pictures in one: soft studio lamps that only the parts reflect, and a calm backdrop that only the player sees.
uniform vec3 deep : source_color = vec3(0.070, 0.105, 0.118);
uniform vec3 mid : source_color = vec3(0.24, 0.345, 0.36);
uniform vec3 warm : source_color = vec3(0.62, 0.30, 0.17);
uniform vec2 centre = vec2(0.5, 0.40);
uniform float aspect = 0.46;

float softbox(vec3 d, vec3 n, vec3 up, vec2 size, float edge) {
	float k = dot(d, n); if (k <= 0.0) return 0.0;
	vec3 r = normalize(cross(up, n)), u = cross(n, r);
	vec2 q = abs(vec2(dot(d, r), dot(d, u)) / k) - size;
	return 1.0 - smoothstep(-edge, edge, max(q.x, q.y));
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		vec3 d = EYEDIR, up = vec3(0.0, 1.0, 0.0);
		vec3 c = mix(vec3(0.050, 0.060, 0.066), vec3(0.20, 0.225, 0.235), smoothstep(-0.7, 0.9, d.y));
		c += vec3(1.0, 0.965, 0.91) * 4.2 * softbox(d, normalize(vec3(-0.75, 0.55, 0.62)), up, vec2(0.34, 0.62), 0.09);
		c += vec3(0.80, 0.92, 1.0) * 2.4 * softbox(d, normalize(vec3(0.95, 0.18, 0.42)), up, vec2(0.13, 0.85), 0.06);
		c += vec3(1.0, 0.98, 0.95) * 2.6 * softbox(d, normalize(vec3(0.10, 1.0, 0.16)), vec3(0.0, 0.0, 1.0), vec2(0.75, 0.24), 0.10);
		c += vec3(1.0, 0.62, 0.42) * 1.1 * softbox(d, normalize(vec3(-0.2, -0.35, 1.0)), up, vec2(0.7, 0.10), 0.12);
		COLOR = c;
	} else {
		vec2 q = (SCREEN_UV - centre) * vec2(1.0, 1.0 / aspect);
		float r = length(q);
		vec3 c = mix(mid, deep, smoothstep(0.15, 1.25, r));
		c += warm * 0.16 * exp(-dot(q - vec2(0.22, -0.10), q - vec2(0.22, -0.10)) * 4.0);
		c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
		COLOR = c;
	}
}
