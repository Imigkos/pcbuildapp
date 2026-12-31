// One material for every solid part, so a whole part is a single draw call.
// COLOR.rgb = colour, COLOR.a = roughness, UV.x = metal, UV.y = kind of surface grain
// 0 smooth, 1 moulded plastic, 2 brushed metal, 3 powder coat
#include "light.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable, hint_default_black;
varying vec3 wp;
varying vec3 op;
varying vec3 on;
varying flat vec3 base;
varying flat vec3 props;
#ifndef BIG
varying vec4 soft; // light from the PC itself, and shade. Small parts can work these out per corner
#endif

void vertex() {
	op = VERTEX; on = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	base = pow(COLOR.rgb, vec3(2.2)); props = vec3(COLOR.a, UV);
#ifndef BIG
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); soft = vec4(inside(wp, n), occlusion(wp, n));
#endif
}

void fragment() {
	if (CAMERA_VISIBLE_LAYERS == uint(2)) { ALBEDO = depth_as_colour(wp); }
	else {
		vec3 n = on; float rough = props.x;
		if (props.z > 0.5) {
			vec3 a = abs(n); bool x = a.x > a.y && a.x > a.z, y = !x && a.y > a.z, brushed = props.z > 1.5 && props.z < 2.5;
			vec2 uv = x ? op.zy : (y ? op.xz : op.xy);
			vec3 g = texture(grain, uv * (brushed ? vec2(0.03, 0.30) : (props.z > 2.5 ? vec2(0.32) : vec2(0.55)))).rgb - 0.5;
			vec2 push = brushed ? vec2(0.0, g.b * 0.10) : g.rg * (props.z > 2.5 ? 0.20 : 0.13);
			rough += brushed ? g.b * 0.22 : g.r * 0.12;
			n += x ? vec3(0.0, push.y, push.x) : (y ? vec3(push.x, 0.0, push.y) : vec3(push, 0.0));
		}
		n = normalize(mat3(MODEL_MATRIX) * n);
#ifdef BIG
		vec4 soft = vec4(inside(wp, n), occlusion(wp, n));
#endif
		ALBEDO = lit(wp, n, normalize(CAMERA_POSITION_WORLD - wp), base, clamp(rough, 0.05, 1.0), props.y, soft.w, soft.rgb);
	}
}
