shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "light.gdshaderinc"
// Every wire of a cable is one long tube. The bend is done here, from a short list of points.
// VERTEX.x = place along the cable 0..1, VERTEX.y/z = sideways offsets of the wire, NORMAL = around the tube
const int N = 22;
uniform vec3 pts[22];
uniform vec3 side[22];
uniform float radius = 0.2;
uniform vec3 tint = vec3(0.1);
uniform vec3 tint2 = vec3(0.1);
uniform float len = 20.0;
varying vec2 weave;
varying float which;
varying vec3 wp;
varying vec3 wn;
varying vec4 soft;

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
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * n; soft = vec4(inside(wp, wn), occlusion(wp, wn));
	weave = vec2(UV.x * 7.0, COLOR.r * 0.0 + f / float(N - 1) * len);
	which = UV.y;
}

void fragment() {
	if (CAMERA_VISIBLE_LAYERS == uint(2)) { ALBEDO = depth_as_colour(wp); }
	else { // braided sleeve
		vec2 w = vec2(weave.x + weave.y * 3.2, weave.x - weave.y * 3.2), c = abs(fract(w) - 0.5) * 2.0;
		float fade = clamp(1.0 - fwidth(weave.y) * 2.2, 0.0, 1.0);
		vec3 v = normalize(CAMERA_POSITION_WORLD - wp), n = normalize(wn); float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
		vec3 base = pow(mix(tint, tint2, which), vec3(2.2)) * mix(0.75, 0.45 + 0.55 * smoothstep(0.0, 0.7, min(c.x, c.y)), fade);
		ALBEDO = lit(wp, n, v, base * (1.0 + 0.6 * edge * edge), 0.62, 0.0, soft.w, soft.rgb);
	}
}
