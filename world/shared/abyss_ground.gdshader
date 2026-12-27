shader_type spatial;
render_mode cull_back, specular_disabled;
// Mặt đất R11 Vực Thẳm. COLOR: r = đường mòn, g = dốc, b = vân tím phát sáng, a = cỏ ma.

varying vec3 world_position;
varying vec4 tint;

// Băm số nguyên (sin ở toạ độ lớn cho kết quả lệch giữa hai ô kề nhau).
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

// Khoảng cách tới đường nứt gần nhất (các mảng đá vỡ ghép khít).
float cracks(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float h = hash(cell + g);
			vec2 r = g + vec2(h, fract(h * 57.3)) - f;
			float d = dot(r, r);
			if (d < first) { second = first; first = d; }
			else if (d < second) { second = d; }
		}
	}
	return sqrt(second) - sqrt(first);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR;
}

void fragment() {
	vec2 at = world_position.xz;
	float patch = noise(at * 0.16) * 0.7 + noise(at * 0.9) * 0.3;
	float grain = noise(at * 4.0);
	vec3 stone = mix(vec3(0.085, 0.085, 0.18), vec3(0.15, 0.145, 0.27), patch);
	vec3 cliff = mix(vec3(0.045, 0.04, 0.10), vec3(0.09, 0.08, 0.18), step(0.5, fract(world_position.y * 0.5 + patch * 0.5)));
	vec3 grass = mix(vec3(0.06, 0.19, 0.22), vec3(0.13, 0.31, 0.32), grain);
	vec3 road = mix(vec3(0.33, 0.33, 0.44), vec3(0.47, 0.47, 0.58), noise(at * 1.6) * 0.6 + grain * 0.4);
	vec3 color = mix(stone, grass, smoothstep(0.25, 0.75, tint.a + (grain - 0.5) * 0.4));
	color = mix(color, cliff, tint.g * 0.95);
	color = mix(color, road, smoothstep(0.35, 0.7, tint.r + (grain - 0.5) * 0.25));
	// Vết nứt nối liền có ánh tím thở chậm, chỉ quanh Hải Đăng Ngược.
	float crack = (1.0 - smoothstep(0.0, 0.045, cracks(at * 0.24))) * smoothstep(0.2, 0.75, tint.b) * (1.0 - tint.r * 0.7);
	// Bọt sáng nơi đất chạm biển đêm.
	float shore = 1.0 - smoothstep(0.0, 0.32, abs(world_position.y - 19.45 - 0.05 * sin(TIME * 1.1 + at.x * 0.4)));
	ALBEDO = mix(color, vec3(0.62, 0.45, 0.95), crack * 0.8);
	ROUGHNESS = 0.95;
	EMISSION = vec3(0.30, 0.13, 0.62) * crack * (0.7 + 0.3 * sin(TIME * 0.8 + at.x * 0.2)) + vec3(0.22, 0.45, 0.80) * shore * 0.6 * (1.0 - tint.g);
}
