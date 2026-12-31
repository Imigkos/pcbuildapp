// All the light in the game, worked out here instead of by the engine: two lamps, soft light from around,
// one look into a picture of the studio for reflections, and a shadow picture that is only redrawn when a part moves.
uniform samplerCube lamps : filter_linear_mipmap;
uniform sampler2D shade_map : filter_nearest, repeat_disable;
uniform mat4 to_shade; // place in the world -> place in the shadow picture (0..1) and depth
uniform float shade_on = 0.0;
uniform float fine = 1.0; // smoother shadow edges
uniform float power = 0.0; // the PC's own lights
// Soft shade where surfaces meet, from the case walls and two big blocks (card and cooler)
uniform float in_case = 1.0; // 0 while the board lies on the bench
uniform vec3 card_at = vec3(0.0, 0.0, 400.0);

uniform vec3 room = vec3(24.6, -5.0, 4.0); // front wall, floor and top of the lower cover of this case
uniform vec3 cooler_at = vec3(-8.0, 26.6, 0.8);
uniform vec3 cooler_half = vec3(4.6, 6.1, 6.4);

const vec3 LAMP_A = vec3(-0.36841, 0.56679, 0.73683);
const vec3 LAMP_B = vec3(0.94160, 0.30131, -0.15066);

float by_wall(float d, float facing) { d = max(d, 0.0) * 0.385; return 1.0 - 0.62 * (1.0 - abs(facing)) / (1.0 + d + d * d); }

float block(vec3 p, vec3 n, vec3 c, vec3 h) {
	vec3 q = p - c, out_by = q - clamp(q, -h, h);
	float d2 = dot(out_by, out_by);
	if (d2 < 0.003 || d2 > 200.0) return 1.0; // the block itself, or far from it
	float d = sqrt(d2), k = d * 0.31;
	return 1.0 - 0.6 * clamp(0.25 - dot(n, out_by) / d, 0.0, 1.0) / (1.0 + k + k * k);
}

float occlusion(vec3 p, vec3 n) {
	if (in_case < 0.5) return clamp(0.62 + (p.y - room.y + 1.0) * 0.12, 0.62, 1.0);
	if (p.x < -20.9 || p.x > room.x || p.y < room.y || p.y > 42.4 || p.z < -10.2 || p.z > 13.0) return 1.0;
	float o = by_wall(p.z + 10.0, n.z) * by_wall(p.x + 20.8, n.x) * by_wall(42.3 - p.y, n.y);
	if (p.y > room.z - 0.2) o *= by_wall(p.y - room.z, n.y);
	o *= block(p, n, card_at, vec3(16.5, 2.9, 6.6)) * block(p, n, cooler_at, cooler_half);
	return o * mix(0.62, 1.0, smoothstep(-10.0, 12.0, p.z)); // deeper in is darker
}

// The fans and strips light up the parts around them
vec3 inside(vec3 p, vec3 n) {
	if (power < 0.01) return vec3(0.0);
	vec3 a = vec3(2.0, 24.0, 3.0) - p, b = vec3(16.0, 14.0, 2.0) - p;
	float da = dot(a, a) + 1.0, db = dot(b, b) + 1.0;
	float fa = max(1.0 - da / 1156.0, 0.0), fb = max(1.0 - db / 676.0, 0.0);
	return power * 5.0 * (vec3(1.0, 0.5, 0.32) * fa * fa * max(dot(n, a), 0.0) / da + vec3(0.35, 0.85, 0.9) * fb * fb * max(dot(n, b), 0.0) / db);
}

float seen(ivec2 at, float d) { vec2 t = texelFetch(shade_map, clamp(at, ivec2(0), ivec2(1023)), 0).rg * 255.0 - 70.0; return step(d, (floor(t.x + 0.5) + t.y / 180.0) / 180.0); }

float shade(vec3 p, vec3 n) {
	vec3 q = (to_shade * vec4(p + n * 0.16, 1.0)).xyz;
	if (shade_on < 0.5 || abs(q.x - 0.5) > 0.498 || abs(q.y - 0.5) > 0.498) return 1.0;
	float d = q.z - 0.0012;
	vec2 s = q.xy * 1024.0 - 0.5; ivec2 i = ivec2(floor(s)); vec2 f = s - floor(s), g = 1.0 - f;
	if (fine < 0.5) return dot(vec4(seen(i, d), seen(i + ivec2(1, 0), d), seen(i + ivec2(0, 1), d), seen(i + ivec2(1, 1), d)), vec4(g.x * g.y, f.x * g.y, g.x * f.y, f.x * f.y));
	// Look at the corners first. Only the soft edge of a shadow, a few pixels in a hundred, needs the other twelve looks.
	float c0 = seen(i + ivec2(-1, -1), d), c1 = seen(i + ivec2(2, -1), d), c2 = seen(i + ivec2(-1, 2), d), c3 = seen(i + ivec2(2, 2), d), all_four = c0 + c1 + c2 + c3;
	if (all_four < 0.5 || all_four > 3.5) return all_four * 0.25;
	float r = c0 * g.x * g.y + c1 * f.x * g.y + c2 * g.x * f.y + c3 * f.x * f.y;
	r += (seen(i + ivec2(0, -1), d) + seen(i + ivec2(1, -1), d)) * g.y + (seen(i + ivec2(0, 2), d) + seen(i + ivec2(1, 2), d)) * f.y;
	r += (seen(i + ivec2(-1, 0), d) + seen(i + ivec2(-1, 1), d)) * g.x + (seen(i + ivec2(2, 0), d) + seen(i + ivec2(2, 1), d)) * f.x;
	r += seen(i, d) + seen(i + ivec2(1, 0), d) + seen(i + ivec2(0, 1), d) + seen(i + ivec2(1, 1), d);
	return r / 9.0;
}

// The renderer takes colours as the screen shows them
vec3 on_screen(vec3 c) { return mix(1.055 * pow(max(c, vec3(0.0)), vec3(0.416667)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))); }

// How bright film would show it: rolls off gently instead of clipping (the ACES curve)
vec3 roll_off(vec3 c) {
	c = mat3(vec3(0.59719, 0.07600, 0.02840), vec3(0.35458, 0.90834, 0.13383), vec3(0.04823, 0.01566, 0.83777)) * (c * 1.66);
	c = (c * (c + 0.0245786) - 0.000090537) / (c * (0.983729 * c + 0.4329510) + 0.238081);
	return clamp(mat3(vec3(1.60475, -0.10208, -0.00327), vec3(-0.53108, 1.10813, -0.07276), vec3(-0.07367, -0.00605, 1.07602)) * c * 1.09, 0.0, 1.0);
}

vec3 lit(vec3 p, vec3 n, vec3 v, vec3 base, float rough, float metal, float occ, vec3 own) {
	float dim = 1.0 - 0.5 * power, nk = dot(n, LAMP_A), s = 0.0; // the room dims so the PC's own lights show
	if (nk > 0.0) s = shade(p, n);
	s = max(s, 0.1); // light bounced around the room keeps shadows open
	float soft = mix(1.0, occ, 0.55);
	vec3 round_about = max(vec3(0.267, 0.270, 0.267) + vec3(-0.094, -0.081, -0.069) * n.x + 0.244 * n.y + vec3(0.172, 0.164, 0.155) * n.z, 0.03);
	vec3 from_behind = vec3(0.85, 0.89, 0.93) * max(-n.z, 0.0); // a soft lamp behind the PC, so work on the cable side is easy to see. The front never catches it
	vec3 light = vec3(1.25, 1.206, 1.137) * (max(nk, 0.0) * s * soft * dim) + vec3(0.396, 0.484, 0.55) * (max(dot(n, LAMP_B), 0.0) * soft * (1.0 - 0.3 * power)) + (round_about + from_behind) * (occ * (1.0 - 0.32 * power)) + own;
	float nv = clamp(dot(n, v), 0.0, 1.0);
	vec4 r = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04); // how much a finish reflects at this angle
	float a = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y; vec2 ab = vec2(-1.04, 1.04) * a + r.zw;
	vec3 mirror = (textureLod(lamps, reflect(-v, n), rough * 4.0).rgb + 0.05 + from_behind * 0.16) * (mix(0.5, 1.0, s) * occ * (1.0 - 0.4 * power)) + own * 0.35;
	return on_screen(roll_off(base * (1.0 - metal) * light + mirror * (mix(vec3(0.04), base, metal) * ab.x + ab.y)));
}

// While the shadow picture is drawn only depth matters, split over two colours. Values stay clear of the dark end, where the renderer rounds.
vec3 depth_as_colour(vec3 p) {
	float d = clamp((to_shade * vec4(p, 1.0)).z, 0.0, 0.9999) * 180.0; return vec3((floor(d) + 70.0) / 255.0, (fract(d) * 180.0 + 70.0) / 255.0, 0.0);
}
