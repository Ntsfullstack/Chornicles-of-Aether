shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
// Khe nứt dọc: lòng đen đầy sao, mép rách sáng tím.

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p + vec2(4096.0)));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 1597334677u;
	h ^= h >> 15u;
	return float(h & 65535u) / 65535.0;
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float jag = (noise(vec2(p.y * 5.0, 3.0)) - 0.5) * 0.35 + (noise(vec2(p.y * 14.0, 9.0 + TIME * 0.6)) - 0.5) * 0.12;
	float width = 0.60 * pow(max(0.0, 1.0 - abs(p.y)), 0.55);
	float d = abs(p.x + jag * 0.6) - width;
	float inside = 1.0 - smoothstep(-0.03, 0.0, d);
	float edge = exp(-abs(d) * 20.0) * smoothstep(1.0, 0.86, abs(p.y));
	float swirl = noise(vec2(atan(p.y, p.x) * 2.0 + TIME * 0.3, length(p) * 5.0 - TIME * 0.7));
	vec2 cell = p * vec2(9.0, 13.0) + vec2(0.0, TIME * 0.15);
	float star = step(0.82, hash(floor(cell))) * (1.0 - smoothstep(0.05, 0.22, distance(fract(cell), vec2(0.5))));
	vec3 deep = mix(vec3(0.02, 0.01, 0.07), vec3(0.26, 0.10, 0.52), swirl * 0.8) + vec3(0.9, 0.85, 1.0) * star;
	ALBEDO = deep * inside + vec3(0.78, 0.55, 1.0) * edge * 1.7;
	ALPHA = clamp(inside * 0.96 + edge, 0.0, 1.0);
}
