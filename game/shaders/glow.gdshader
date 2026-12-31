shader_type spatial;
// Light tube: nearly white core, colour in the halo. phase runs a slow sweep of colour along the part.
uniform float power = 0.0;
uniform vec3 hue_a : source_color = vec3(1.0, 0.30, 0.10);
uniform vec3 hue_b : source_color = vec3(0.0, 0.62, 0.80);
uniform float scale = 0.05;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = 0.5 + 0.5 * sin((wp.x + wp.y) * scale * 3.0 + TIME * 0.7);
	vec3 h = mix(hue_a, hue_b, s);
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.55, 0.57, 0.57) * (1.0 - 0.8 * power); ROUGHNESS = 0.35;
	EMISSION = mix(h, vec3(1.0), 0.10 * f) * power * 1.7;
}
