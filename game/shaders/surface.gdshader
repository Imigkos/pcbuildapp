shader_type spatial;
// One material for every solid part, so a whole part is a single draw call.
// COLOR.rgb = colour, COLOR.a = roughness, UV.x = metal, UV.y = kind of surface grain
// 0 smooth, 1 moulded plastic, 2 brushed metal, 3 powder coat
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float lift = 0.0; // glow used to point at a part
// Soft shade where surfaces meet, worked out from the case walls and two big blocks (card and cooler)
uniform float in_case = 1.0; // 0 while the board lies on the table
uniform vec3 card_at = vec3(0.0, 0.0, 400.0);
uniform vec3 card_half = vec3(16.5, 2.9, 6.6);
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
varying vec3 on;
varying flat vec3 base;
varying flat vec3 props;

void vertex() {
	op = VERTEX; on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	base = pow(COLOR.rgb, vec3(2.2));
	props = vec3(COLOR.a, UV.x, UV.y);
}

float near(float d, float facing) { return 1.0 - 0.62 * exp(-max(d, 0.0) / 2.6) * (1.0 - abs(facing)); }

float block(vec3 p, vec3 n, vec3 c, vec3 h) {
	vec3 q = p - c, a = abs(q) - h;
	float d = length(max(a, 0.0));
	if (d < 0.05) return 1.0; // the block itself
	vec3 to = normalize(clamp(q, -h, h) - q);
	return 1.0 - 0.6 * exp(-d / 3.2) * clamp(dot(n, to) + 0.25, 0.0, 1.0);
}

float occlusion(vec3 p, vec3 n) {
	if (in_case < 0.5) return 1.0;
	if (p.x < -20.9 || p.x > 24.6 || p.y < -5.0 || p.y > 42.4 || p.z < -10.2 || p.z > 13.0) return 1.0;
	float o = near(p.z + 10.0, n.z) * near(p.x + 20.8, n.x) * near(42.3 - p.y, n.y);
	if (p.y > 3.8) o *= near(p.y - 4.0, n.y);
	o *= block(p, n, card_at, card_half) * block(p, n, vec3(-8.0, 26.6, 0.8), vec3(4.6, 6.1, 6.4));
	return o * mix(0.62, 1.0, smoothstep(-10.0, 12.0, p.z)); // deeper in is darker
}

void fragment() {
	vec3 n = normalize(on), a = abs(n);
	vec2 uv = a.x > a.y && a.x > a.z ? op.zy : (a.y > a.z ? op.xz : op.xy);
	vec3 t = a.x > a.y && a.x > a.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = a.x > a.y && a.x > a.z ? vec3(0.0, 1.0, 0.0) : (a.y > a.z ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0));
	float rough = props.x;
	if (props.z > 0.5) {
		bool brushed = props.z > 1.5 && props.z < 2.5;
		vec4 g = texture(grain, uv * (brushed ? vec2(0.03, 0.30) : (props.z > 2.5 ? vec2(0.32) : vec2(0.55))));
		if (brushed) { n = normalize(n + b * (g.b - 0.5) * 0.10); rough += (g.b - 0.5) * 0.22; }
		else { n = normalize(n + (t * (g.r - 0.5) + b * (g.g - 0.5)) * (props.z > 2.5 ? 0.20 : 0.13)); rough += (g.r - 0.5) * 0.12; }
	}
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	float occ = occlusion(wp, normalize(wn));
	AO = occ; AO_LIGHT_AFFECT = 0.45;
	ALBEDO = base;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = props.y;
	SPECULAR = 0.5;
	EMISSION = base * lift + vec3(0.9, 0.42, 0.22) * lift * 0.35 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
}
