shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform samplerCube lamps : filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
vec3 show(vec3 c) { return 1.055 * pow(max(c, vec3(0.0)), vec3(0.416667)) - 0.055; } // the renderer takes colours as the screen shows them
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float k = 1.0 - clamp(dot(wn, v), 0.0, 1.0), k2 = k * k, f = 0.05 + 0.9 * k2 * k2 * k;
	vec3 r = textureLod(lamps, reflect(-v, wn), 0.0).rgb * f;
	ALPHA = clamp(0.15 + 0.7 * f, 0.0, 1.0); ALBEDO = show(min(vec3(0.006, 0.014, 0.016) + r / ALPHA * 0.8, vec3(1.0)));
}
