shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A monitor's glass: the picture, a dark panel when it is off, and a faint reflection of the lamps.
uniform sampler2D view : filter_linear, repeat_disable;
uniform float lit = 0.0;
uniform samplerCube lamps : filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float k = 1.0 - clamp(dot(wn, v), 0.0, 1.0);
	vec3 r = textureLod(lamps, reflect(-v, wn), 3.0).rgb * (0.02 + 0.5 * k * k * k);
	vec2 e = abs(UV - 0.5) * 2.0; float corner = 1.0 - 0.10 * dot(e * e, e * e);
	ALBEDO = texture(view, UV).rgb * lit * corner + vec3(0.016, 0.019, 0.021) + min(r, vec3(0.05)) * (1.0 - 0.6 * lit);
}
