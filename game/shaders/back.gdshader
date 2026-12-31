shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// The calm wall behind everything. It is drawn last, so only the pixels nothing else covers cost anything.
uniform float aspect = 0.46;
vec3 show(vec3 c) { return 1.055 * pow(max(c, vec3(0.0)), vec3(0.416667)) - 0.055; } // the renderer takes colours as the screen shows them
void fragment() {
	vec2 q = (SCREEN_UV - vec2(0.5, 0.60)) * vec2(1.0, 1.0 / aspect), w = q - vec2(0.22, 0.10);
	vec3 c = mix(vec3(0.034, 0.066, 0.072), vec3(0.0045, 0.0082, 0.0102), smoothstep(0.05, 1.15, length(q)));
	c += vec3(0.342, 0.073, 0.024) * 0.05 / (1.0 + 9.0 * dot(w, w));
	ALBEDO = show(c) + (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
}
