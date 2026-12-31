shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Light tube: nearly white core, colour towards the edge, with a slow sweep of colour along the part.
uniform float power = 0.0;
varying vec3 hue;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	hue = mix(vec3(1.0, 0.073, 0.010), vec3(0.0, 0.342, 0.604), 0.5 + 0.5 * sin((wp.x + wp.y) * 0.15 + TIME * 0.7));
}
vec3 show(vec3 c) { return 1.055 * pow(max(c, vec3(0.0)), vec3(0.416667)) - 0.055; } // the renderer takes colours as the screen shows them
void fragment() {
	vec3 off = vec3(0.50, 0.52, 0.52) * (0.35 + 0.65 * max(dot(wn, vec3(-0.36841, 0.56679, 0.73683)), 0.0));
	float f = max(dot(wn, normalize(CAMERA_POSITION_WORLD - wp)), 0.0);
	ALBEDO = show(mix(off, mix(hue, vec3(1.0), 0.22 + 0.45 * f * f), power));
}
