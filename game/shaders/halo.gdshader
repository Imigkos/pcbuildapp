shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The soft bloom around a light, drawn as a thin sheet instead of blurring the whole screen. UV runs from the light outwards.
uniform float power = 0.0;
varying vec3 hue;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hue = mix(vec3(1.0, 0.10, 0.02), vec3(0.0, 0.40, 0.65), 0.5 + 0.5 * sin((wp.x + wp.y) * 0.15 + TIME * 0.7));
}
void fragment() { vec2 q = max(1.0 - abs(UV), 0.0); float f = q.x * q.y; ALBEDO = hue * (f * f * 0.62 * power); }
