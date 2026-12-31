shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.04, 0.07, 0.075);
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	ALBEDO = tint; METALLIC = 0.0; ROUGHNESS = 0.03; SPECULAR = 0.6;
	ALPHA = clamp(0.17 + 0.75 * f, 0.0, 1.0);
}
