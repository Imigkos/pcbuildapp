shader_type canvas_item;
// The picture the benchmark draws. Cheap on purpose: it runs on the phone, not on the PC in the game.
// scene 0: a lake between glowing hills. scene 1: flying down a kiln.
uniform float t = 0.0;
uniform int scene = 0;
uniform sampler2D grain : filter_linear, repeat_enable;

float ridge(float x, float k) { return texture(grain, vec2(x * 0.05, k * 0.37)).r * 0.6 + texture(grain, vec2(x * 0.17, k * 0.71)).g * 0.28 + texture(grain, vec2(x * 0.6, k * 0.13)).r * 0.12; }

vec3 hills(vec2 p) {
	float y = abs(p.y), wet = step(p.y, 0.0); // the lake mirrors what is above it
	if (wet > 0.5) p.x += sin(p.y * 90.0 / (0.25 + y) + t * 3.0) * 0.012 * (0.3 + y);
	vec2 sun = vec2(0.35 + sin(t * 0.05) * 0.2, 0.17); float d = length(vec2(p.x - sun.x, y - sun.y));
	vec3 c = mix(vec3(1.0, 0.46, 0.20), vec3(0.10, 0.13, 0.26), smoothstep(0.0, 0.62, y));
	c += vec3(1.0, 0.62, 0.3) * (0.05 / (d * d * 9.0 + 0.06)) * 0.6; c = mix(c, vec3(1.0, 0.93, 0.78), smoothstep(0.075, 0.068, d));
	for (int i = 0; i < 5; i++) {
		float f = float(i), far = 1.0 - f / 5.0; float h = 0.05 + (ridge(p.x * (0.7 + f * 0.25) + t * (0.10 + f * f * 0.035) + f * 7.0, f + 1.0) - 0.32) * (0.62 - f * 0.05) * (0.6 + 0.4 * far) - f * 0.018;
		float in_it = smoothstep(0.004, -0.004, y - h); vec3 rock = mix(vec3(0.045, 0.040, 0.065), vec3(0.72, 0.33, 0.22), far * 0.72);
		rock += vec3(1.0, 0.36, 0.08) * smoothstep(0.028, 0.0, h - y) * 0.5 * far; c = mix(c, rock, in_it);
	}
	if (wet > 0.5) c = c * vec3(0.55, 0.58, 0.72) + vec3(1.0, 0.6, 0.3) * smoothstep(0.45, 0.8, texture(grain, vec2(p.x * 0.5, p.y * 5.0 + t * 0.12)).r) * 0.5 * smoothstep(0.05 + y * 0.45, 0.0, abs(p.x - sun.x));
	return c;
}

vec3 kiln(vec2 p) {
	p += vec2(sin(t * 0.7), cos(t * 0.55)) * 0.10; float r = length(p), a = atan(p.y, p.x) / 6.28318; float z = 0.35 / max(r, 0.02) + t * 1.6;
	vec2 brick = vec2(a * 14.0 + floor(z * 1.5) * 0.5, z * 1.5), b = abs(fract(brick) - 0.5); float joint = smoothstep(0.42, 0.48, max(b.x, b.y));
	float g = texture(grain, vec2(a * 4.0, z * 0.4)).r; float glow = 0.5 + 0.5 * sin(floor(z * 1.5) * 1.3 - t * 4.0);
	vec3 c = mix(vec3(0.30, 0.10, 0.07) * (0.6 + g), vec3(1.0, 0.42, 0.10) * (0.5 + 1.4 * glow), joint);
	c *= clamp(r * 2.6, 0.0, 1.0); return c + vec3(1.0, 0.74, 0.42) * 0.022 / (r * r + 0.02);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.7778, 0.42 - UV.y); vec3 c = scene == 0 ? hills(p) : kiln(p + vec2(0.0, 0.08));
	for (int i = 0; i < 2; i++) { // sparks
		float f = float(i); vec2 q = p * (7.0 + f * 6.0) + vec2(sin(t * 0.6 + f) * 0.7, -t * (0.9 + f * 0.5)), id = floor(q); float h = fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.5);
		c += vec3(1.0, 0.55, 0.2) * step(0.86, h) * smoothstep(0.11, 0.0, length(fract(q) - 0.5 - vec2(sin(t * 2.0 + h * 40.0) * 0.3, 0.0))) * (0.6 + 0.4 * sin(t * 9.0 + h * 90.0));
	}
	COLOR = vec4(c / (1.0 + c * 0.28), 1.0);
}
