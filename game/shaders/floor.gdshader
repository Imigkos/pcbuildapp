shader_type spatial;
render_mode blend_mix, depth_draw_never;
varying vec2 q;
void vertex() { q = VERTEX.xz; }
void fragment() {
	float r = length(q / vec2(62.0, 46.0));
	ALBEDO = vec3(0.030, 0.043, 0.046); ROUGHNESS = 0.9; SPECULAR = 0.1;
	ALPHA = 1.0 - smoothstep(0.15, 1.0, r);
}
