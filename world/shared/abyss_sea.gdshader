shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;
// Biển đêm của R11: mặt nước đen soi một bầu trời đầy sao không có ở bên trên.

varying vec3 world_position;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p));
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
// Một lớp sao: mỗi ô có thể có một ngôi, nhấp nháy lệch pha.
float stars(vec2 p, float density) {
	vec2 cell = floor(p);
	float h = hash(cell);
	vec2 at = vec2(fract(h * 71.3), fract(h * 133.7)) * 0.7 + 0.15;
	float d = distance(fract(p), at);
	float blink = 0.65 + 0.35 * sin(TIME * (0.6 + h * 1.8) + h * 40.0);
	return step(1.0 - density, fract(h * 17.9)) * (1.0 - smoothstep(0.02, 0.09, d)) * blink;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	// Sao nằm "sâu" dưới mặt nước: lệch theo hướng nhìn.
	vec3 view = normalize(world_position - CAMERA_POSITION_WORLD);
	vec2 slant = view.xz / max(0.25, -view.y);
	vec2 wobble = vec2(noise(at * 0.5 + TIME * 0.12), noise(at * 0.5 - TIME * 0.1)) - 0.5;
	float cloud = noise((at + slant * 14.0) * 0.045) * 0.65 + noise((at + slant * 14.0) * 0.12) * 0.35;
	vec3 color = mix(vec3(0.012, 0.010, 0.045), vec3(0.11, 0.055, 0.26), smoothstep(0.35, 0.8, cloud));
	color = mix(color, vec3(0.05, 0.16, 0.32), smoothstep(0.55, 0.95, noise((at + slant * 14.0) * 0.06 + vec2(90.0))) * 0.6);
	color += vec3(0.85, 0.88, 1.0) * stars((at + slant * 9.0) * 0.8 + wobble * 0.25, 0.30);
	color += vec3(0.75, 0.60, 1.0) * stars((at + slant * 16.0) * 0.45 + wobble * 0.2, 0.36);
	float ripple = smoothstep(0.72, 0.80, noise(at * 1.1 + vec2(TIME * 0.25, TIME * 0.18)));
	ALBEDO = color + vec3(0.10, 0.09, 0.24) * ripple * 0.5;
	ALPHA = 0.93;
}
