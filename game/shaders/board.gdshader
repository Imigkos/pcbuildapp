shader_type spatial;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, hint_default_black;
void fragment() {
	vec4 c = texture(art, UV);
	ALBEDO = c.rgb; ROUGHNESS = mix(0.52, 0.34, smoothstep(0.02, 0.10, c.g)); METALLIC = 0.05; SPECULAR = 0.55;
}
