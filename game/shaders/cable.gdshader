shader_type spatial;
// Every wire of a cable is one long tube. The bend is done here, from a short list of points.
// VERTEX.x = place along the cable 0..1, VERTEX.y/z = sideways offsets of the wire, NORMAL = around the tube
const int N = 22;
uniform vec3 pts[22];
uniform vec3 side[22];
uniform float radius = 0.2;
uniform vec3 tint : source_color = vec3(0.1);
uniform vec3 tint2 : source_color = vec3(0.1);
uniform float len = 20.0;
varying vec2 weave;
varying float which;

void vertex() {
	float f = clamp(VERTEX.x, 0.0, 0.9999) * float(N - 1);
	int i = int(f); float t = f - float(i);
	vec3 p0 = pts[max(i - 1, 0)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[min(i + 2, N - 1)];
	if (i == 0) p0 = p1 * 2.0 - p2;
	if (i + 2 > N - 1) p3 = p2 * 2.0 - p1;
	vec3 p = 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t);
	vec3 d = normalize((p2 - p0) + 2.0 * (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t + 3.0 * (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t);
	vec3 s = mix(side[i], side[i + 1], t); s = normalize(s - d * dot(s, d));
	vec3 u = cross(d, s);
	vec3 n = s * NORMAL.x + u * NORMAL.y;
	VERTEX = p + s * VERTEX.y + u * VERTEX.z + n * radius;
	NORMAL = n;
	weave = vec2(UV.x * 7.0, COLOR.r * 0.0 + f / float(N - 1) * len);
	which = UV.y;
}

void fragment() {
	// braided sleeve
	vec2 w = vec2(weave.x + weave.y * 3.2, weave.x - weave.y * 3.2);
	vec2 c = abs(fract(w) - 0.5) * 2.0;
	float fade = clamp(1.0 - fwidth(weave.y) * 2.2, 0.0, 1.0);
	float strand = mix(0.75, 0.45 + 0.55 * smoothstep(0.0, 0.7, min(c.x, c.y)), fade);
	ALBEDO = mix(tint, tint2, which) * strand;
	ROUGHNESS = 0.62; SPECULAR = 0.4;
	RIM = 0.25; RIM_TINT = 0.6;
}
