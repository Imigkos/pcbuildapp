shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A wooden bench with a dark mat on it
#include "light.gdshaderinc"
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform vec4 stand = vec4(2.0, 0.5, 23.0, 13.0); // what stands on it: middle and half size, for the shade underneath
uniform float lifted = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 q = wp.xz; vec3 n = normalize(wn); float rough = 0.5; vec3 base = texture(wood, vec2(q.x, q.y + wp.y) / vec2(76.0, 38.0)).rgb; base = base * base * 0.92;
	if (n.y > 0.9) {
		vec2 m = abs(q - vec2(2.0, 6.0)) - vec2(40.0, 27.0); float d = length(max(m, 0.0)) + min(max(m.x, m.y), 0.0) - 2.0;
		float aa = fwidth(d) + 0.02, on_mat = 1.0 - smoothstep(-aa, aa, d);
		vec2 g = abs(fract(q / 5.0) - 0.5) * 5.0; float w = fwidth(q.x) + fwidth(q.y);
		float lines = max(smoothstep(2.46 - w, 2.5, g.x), smoothstep(2.46 - w, 2.5, g.y)) * clamp(0.16 / (w + 0.05), 0.0, 1.0);
		float stitch = (1.0 - smoothstep(0.08, 0.08 + aa, abs(d + 1.0)));
		vec3 mat_col = mix(vec3(0.020, 0.034, 0.038), vec3(0.036, 0.060, 0.066), lines * step(d, -1.2)); mat_col = mix(mat_col, vec3(0.62, 0.11, 0.04), stitch * 0.8);
		base = mix(base * (1.0 - 0.35 * (1.0 - smoothstep(0.0, 1.6, d))), mat_col, on_mat); rough = mix(0.5, 0.8, on_mat);
	}
	vec2 s = max(abs(q - stand.xy) - stand.zw, 0.0); float under = length(s) * 0.33;
	float occ = n.y > 0.5 ? 1.0 - (0.85 - 0.7 * lifted) / (1.0 + under + under * under) : 0.8;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 c = lit(wp, n, v, base, rough, 0.0, occ, inside(wp, n) * 0.5);
	// the far side falls into the dark of the room
	vec2 far = (q - vec2(2.0, 4.0)) / vec2(100.0, 80.0); ALBEDO = mix(c, vec3(0.115, 0.158, 0.172), smoothstep(0.35, 1.05, length(far)));
}
