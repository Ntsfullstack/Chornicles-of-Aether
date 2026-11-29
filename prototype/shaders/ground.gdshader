shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Mặt đất procedural: cỏ loang màu, đường đất viền mềm, quảng trường lát đá.
// Vùng đường/quảng trường khớp với _is_path_or_square() trong prototype_main.gd.

uniform vec4 grass_a : source_color = vec4(0.369, 0.549, 0.290, 1.0); // #5E8C4A
uniform vec4 grass_b : source_color = vec4(0.290, 0.471, 0.247, 1.0);
uniform vec4 grass_c : source_color = vec4(0.494, 0.627, 0.333, 1.0);
uniform vec4 dirt_a : source_color = vec4(0.560, 0.360, 0.260, 1.0);  // nâu đất
uniform vec4 dirt_b : source_color = vec4(0.440, 0.290, 0.220, 1.0);
uniform vec4 stone_a : source_color = vec4(0.760, 0.700, 0.600, 1.0);
uniform vec4 stone_b : source_color = vec4(0.590, 0.540, 0.480, 1.0);
uniform vec4 grout : source_color = vec4(0.36, 0.32, 0.33, 1.0);
uniform vec3 east_road = vec3(1000.0, 0.0, 0.0);
uniform float path_half_width = 6.0;
uniform vec4 square_rect = vec4(-13.0, -2.5, 5.0, 12.5); // xmin, zmin, xmax, zmax

varying vec3 world_pos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float n = fbm(p * 0.18);
	float n2 = fbm(p * 0.9 + 17.0);

	// Cỏ: 3 tông xanh loang theo noise.
	vec3 grass = mix(grass_b.rgb, grass_a.rgb, smoothstep(0.3, 0.6, n));
	grass = mix(grass, grass_c.rgb, smoothstep(0.62, 0.8, n2) * 0.5);

	// Đường đất: viền răng cưa mềm theo noise thay vì cắt thẳng.
	float edge = (n2 - 0.5) * 1.4;
	float path_mask = 1.0 - smoothstep(path_half_width - 0.4 + edge, path_half_width + 0.5 + edge, abs(p.x));
	float side_path = (1.0 - smoothstep(east_road.z - 0.4 + edge, east_road.z + 0.5 + edge, abs(p.y - east_road.y)))
		* smoothstep(east_road.x - 1.5, east_road.x + 1.5, p.x);
	path_mask = max(path_mask, side_path);
	vec3 dirt = mix(dirt_b.rgb, dirt_a.rgb, smoothstep(0.35, 0.7, n2));
	dirt *= 0.92 + 0.16 * noise(p * 4.0);  // sỏi lấm tấm
	vec3 col = mix(grass, dirt, path_mask);

	// Quảng trường: lát đá so le, mạch vữa tối.
	vec2 d = max(square_rect.xy - p, p - square_rect.zw);
	float sq_dist = max(d.x, d.y);
	float square_mask = 1.0 - smoothstep(-0.25 + edge * 0.3, 0.35 + edge * 0.3, sq_dist);
	vec2 tile_uv = p / vec2(1.25, 0.95);
	tile_uv.x += step(1.0, mod(floor(tile_uv.y), 2.0)) * 0.5;
	vec2 cell = floor(tile_uv);
	vec2 f = fract(tile_uv);
	float mortar = smoothstep(0.03, 0.07, f.x) * smoothstep(0.03, 0.07, f.y);
	vec3 stone = mix(stone_b.rgb, stone_a.rgb, hash(cell) * 0.75 + n2 * 0.25);
	stone *= 0.9 + 0.2 * noise(p * 3.0);  // vân đá
	stone = mix(stone, dirt_b.rgb, smoothstep(0.62, 0.85, n) * 0.35);  // đất bám mép
	stone = mix(grout.rgb, stone, mortar);
	col = mix(col, stone, square_mask);

	ALBEDO = col;
	ROUGHNESS = 0.95;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
	DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
