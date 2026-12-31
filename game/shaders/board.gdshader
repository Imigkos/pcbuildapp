shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "light.gdshaderinc"
uniform sampler2D art : filter_linear_mipmap, hint_default_black;
uniform float part = 1.0; // smaller boards show only the top of the picture
uniform float pale = 0.0; // 1 for a white board
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 c = pow(texture(art, vec2(UV.x, UV.y * part)).rgb, vec3(2.2)); c = mix(c, vec3(0.52, 0.53, 0.52) + c * 0.9, pale);
	ALBEDO = lit(wp, wn, normalize(CAMERA_POSITION_WORLD - wp), c, mix(0.52, 0.34, smoothstep(0.02, 0.10, c.g)), 0.05, occlusion(wp, wn), inside(wp, wn));
}
