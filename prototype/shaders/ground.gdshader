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
uniform vec2 north_gate = vec2(0.0, -34.0);
uniform vec4 square_rect = vec4(-13.0, -2.5, 5.0, 12.5); // xmin, zmin, xmax, zmax
// Mask bake lúc dựng làng (r0_village_builder._bake_ground_detail): R = đất nện quanh móng + lối mòn,
// G = bóng tiếp xúc chân tường. Mặc định đen = không ảnh hưởng.
uniform sampler2D village_detail : hint_default_black, filter_linear, repeat_disable;
uniform vec4 village_detail_rect = vec4(-35.0, -35.0, 70.0, 70.0);
// true: đường đất = kênh B, quảng trường lát đá = kênh A của village_detail (đường uốn, quảng trường bo tròn).
uniform bool use_road_mask = false;

varying vec3 world_pos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

#include "res://world/shared/value_noise.gdshaderinc"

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

	// Cỏ: 3 tông xanh + vùng sáng tối macro + hạt cọ vẽ tay (khớp Rừng Lam Vụ, bớt bệt).
	float macro = fbm(p * 0.055 + 7.3);
	float blade = noise(p * 2.8) * 0.65 + noise(p * 6.8) * 0.35;
	vec3 grass = mix(grass_b.rgb, grass_a.rgb, smoothstep(0.26, 0.64, n * 0.68 + macro * 0.32));
	grass = mix(grass, grass_c.rgb, smoothstep(0.56, 0.82, n2 * 0.65 + macro * 0.35) * 0.52);
	grass *= mix(0.92, 1.07, blade);
	// Mảng cỏ khô ấm + vùng cỏ râm mát để thảm cỏ bớt một màu xanh chanh.
	grass = mix(grass, vec3(0.60, 0.64, 0.32), smoothstep(0.60, 0.80, macro) * 0.30);
	grass = mix(grass, grass_b.rgb * vec3(0.86, 0.94, 1.0), smoothstep(0.42, 0.22, macro) * 0.32);

	// Đường đất: viền răng cưa mềm + dải chuyển tiếp rêu ấm quanh mép đường.
	float edge = (n2 - 0.5) * 1.4;
	vec4 detail = texture(village_detail, (p - village_detail_rect.xy) / village_detail_rect.zw);
	float path_mask;
	if (use_road_mask) {
		// B = khoảng cách tới mép đường đã chuẩn hoá (1 = giữa đường, 0.5 = mép): viền răng cưa theo noise.
		path_mask = smoothstep(0.42, 0.58, detail.b + edge * 0.2);
	} else {
		path_mask = 1.0 - smoothstep(path_half_width - 0.4 + edge, path_half_width + 0.5 + edge, abs(p.x));
		float side_path = (1.0 - smoothstep(east_road.z - 0.4 + edge, east_road.z + 0.5 + edge, abs(p.y - east_road.y)))
			* smoothstep(east_road.x - 1.5, east_road.x + 1.5, p.x);
		path_mask = max(path_mask, side_path);
	}
	float path_rim = path_mask * (1.0 - path_mask) * 4.0;
	vec3 dirt = mix(dirt_b.rgb, dirt_a.rgb, smoothstep(0.35, 0.7, n2));
	dirt *= 0.91 + 0.18 * noise(p * 4.0);  // sỏi lấm tấm
	vec3 col = mix(grass, dirt, path_mask);
	col = mix(col, grass_b.rgb * 0.86, path_rim * 0.28);

	// Đất nện quanh móng nhà và lối mòn ra cửa: viền vỡ theo noise, mép có dải cỏ thẫm.
	float trodden = smoothstep(0.22, 0.78, detail.r + (n2 - 0.5) * 0.7);
	trodden *= 1.0 - smoothstep(0.58, 0.78, blade) * 0.4;  // cỏ lấm tấm chen vào đất nện
	vec3 packed_earth = mix(dirt_b.rgb * 0.9, dirt_a.rgb * 0.97, 0.25 + 0.5 * blade);
	col = mix(col, packed_earth, trodden * 0.74);
	col = mix(col, grass_b.rgb * 0.76, trodden * (1.0 - trodden) * 0.8);

	// North approach: worn wheel tracks, a grassy shoulder and shade under the posts.
	// Fade road wear/shoulder back to 0 before the R0/R1 seam (p.y = -35, gate.y = -1) so no horizontal cut appears.
	vec2 gate = vec2(abs(p.x - north_gate.x), p.y - north_gate.y);
	if (gate.y < 16.0 && gate.x < 12.0) {
		float seam_fade = smoothstep(-0.9, 2.8, gate.y);
		float influence = seam_fade * (1.0 - smoothstep(5.0, 16.0, gate.y)) * (1.0 - smoothstep(8.0, 12.0, gate.x));
		float wear = 1.0 - smoothstep(0.08, 0.36, abs(gate.x - 1.25 - edge * 0.36));
		float shoulder = smoothstep(path_half_width - 1.8, path_half_width + 0.1, gate.x + edge);
		vec3 earth = mix(dirt_b.rgb * 0.73, dirt_a.rgb, smoothstep(0.24, 0.76, n2 * 0.65 + blade * 0.35));
		col = mix(col, earth, influence * path_mask * (0.34 + wear * 0.34));
		col = mix(col, grass_b.rgb, influence * shoulder * path_mask * 0.68);
		vec2 foot = gate - vec2(6.8, 1.0);
		float shade = 1.0 - smoothstep(0.1, 2.9, dot(foot, foot));
		col *= mix(vec3(1.0), vec3(0.45, 0.61, 0.72), shade);
	}

	// Quảng trường: lát đá so le, mạch vữa tối.
	vec2 d = max(square_rect.xy - p, p - square_rect.zw);
	float sq_dist = max(d.x, d.y);
	vec2 tile_uv = p / vec2(1.25, 0.95);
	float row_shift = step(1.0, mod(floor(tile_uv.y), 2.0)) * 0.5;
	tile_uv.x += row_shift;
	vec2 cell = floor(tile_uv);
	vec2 f = fract(tile_uv);
	float h1 = hash(cell);
	float h2 = hash(cell + 11.3);
	// Mép quảng trường vỡ theo từng viên: viên sát mép ngẫu nhiên bị bong, vài viên lấn ra cỏ.
	vec2 cell_world = vec2((cell.x + 0.5 - row_shift) * 1.25, (cell.y + 0.5) * 0.95);
	float square_mask;
	if (use_road_mask) {
		// A = độ sâu vào trong quảng trường (0,5 = mép). Lấy mẫu tại tâm viên để viên đá luôn trọn vẹn.
		float inside = texture(village_detail, (cell_world - village_detail_rect.xy) / village_detail_rect.zw).a;
		square_mask = step(0.5 + 0.16 * hash(cell + 3.7), inside + 0.08);
		sq_dist = (0.5 - texture(village_detail, (p - village_detail_rect.xy) / village_detail_rect.zw).a) * 8.0;
	} else {
		vec2 cd = max(square_rect.xy - cell_world, cell_world - square_rect.zw);
		float cell_dist = max(cd.x, cd.y);
		square_mask = step(cell_dist, 0.12 - 1.15 * hash(cell + 3.7));
	}
	float mortar = smoothstep(0.03, 0.07, f.x) * smoothstep(0.03, 0.07, f.y);
	// Viên đá: tông ấm/lạnh theo viên, cạnh mòn tối nhẹ, vài viên sẫm cũ.
	vec3 stone = mix(stone_b.rgb, stone_a.rgb, h1 * 0.75 + n2 * 0.25);
	stone *= h2 > 0.62 ? vec3(1.05, 0.99, 0.90) : (h2 < 0.22 ? vec3(0.94, 0.97, 1.02) : vec3(1.0));
	stone *= 1.0 - step(0.92, h1) * 0.13;
	stone *= 0.9 + 0.2 * noise(p * 3.0);  // vân đá
	float bevel = smoothstep(0.0, 0.10, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	stone *= mix(0.86, 1.0, bevel);
	stone = mix(stone, dirt_b.rgb, smoothstep(0.62, 0.85, n) * 0.35);  // đất bám
	// Rêu/cỏ mọc ở mạch vữa, dày dần về phía mép và ở vùng ít người qua lại.
	float moss = clamp(smoothstep(-3.5, 0.2, sq_dist) * 0.85 + (n - 0.55) * 1.4, 0.0, 1.0);
	vec3 grout_col = mix(grout.rgb, grass_b.rgb * 0.82, moss);
	stone = mix(stone, grass_b.rgb * 0.9, moss * (1.0 - bevel) * 0.45);
	stone = mix(grout_col, stone, mortar);
	col = mix(col, stone, square_mask);
	// Bóng tiếp xúc chân tường (cả trên cỏ lẫn đá lát).
	col *= 1.0 - detail.g * 0.42;

	ALBEDO = col;
	ROUGHNESS = 0.95;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
	DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
