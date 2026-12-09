// Vệt chém dạng hoạ nét (painterly slash): mũi sắc nhọn 2 đầu, viền chém trắng nóng, đuôi tơi theo noise cuộn.
// UV.x dọc theo cung chém (0 -> 1), UV.y từ mép trong (0) ra mép lưỡi chém ngoài (1).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.65, 0.3, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform vec4 core_color : source_color = vec4(1.0, 0.99, 0.95, 1.0);
uniform sampler2D slash_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float intensity = 2.0;
uniform float scroll_speed = 2.8;
uniform float distort_strength = 0.08;
uniform float sweep = 0.55;
uniform float tip_sharp = 0.14;
uniform float core_boost = 0.95;

void fragment() {
	vec2 uv = UV;
	float t = TIME * scroll_speed;
	float n1 = texture(noise_tex, vec2(uv.x * 2.2 - t * 0.65, uv.y * 1.4)).r;
	float n2 = texture(noise_tex, vec2(uv.x * 4.0 - t * 1.15, uv.y * 2.2 + 0.35)).r;
	float noise_w = n1 * 0.6 + n2 * 0.4;

	// Làm méo nhẹ đuôi trong của vệt chém, giữ sắc mép lưỡi ngoài
	float trail_warp = (1.0 - smoothstep(0.55, 0.92, uv.y)) * distort_strength;
	vec2 suv = vec2(clamp(uv.x + (n1 - 0.5) * trail_warp * 0.6, 0.0, 1.0), clamp(uv.y + (noise_w - 0.5) * trail_warp, 0.0, 1.0));
	vec4 stex = texture(slash_tex, suv);
	float mask = stex.a * max(stex.r, max(stex.g, stex.b));

	// Nhọn mềm hai đầu
	float ends = smoothstep(0.0, tip_sharp, uv.x) * smoothstep(0.0, tip_sharp, 1.0 - uv.x);
	// Quét theo đường chém và tan vỡ theo noise
	float sweep_cut = progress * (1.0 + sweep);
	float reveal = 1.0;
	if (sweep > 0.0) {
		reveal = smoothstep(sweep_cut - 0.24, sweep_cut + 0.04, uv.x + (noise_w - 0.5) * 0.16);
	}
	float dissolve = smoothstep(progress - 0.10, progress + 0.16, noise_w * 0.72 + uv.y * 0.28);

	float streak = mix(0.55 + 0.85 * noise_w, 1.15, smoothstep(0.68, 0.92, uv.y));
	float alpha = mask * ends * streak * reveal * dissolve;

	// Lưỡi chém trắng rực ở mép ngoài + dải màu nguyên tố mượt vào trong
	float edge_ridge = smoothstep(0.58, 0.92, mask * smoothstep(0.45, 0.88, uv.y));
	vec3 outer_col = tint.rgb * tint.rgb * 0.75;
	vec3 body_col = mix(outer_col, tint.rgb, smoothstep(0.08, 0.55, alpha));
	vec3 col = mix(body_col, core_color.rgb, clamp(edge_ridge * core_boost, 0.0, 0.92));

	ALBEDO = col * intensity * alpha * tint.a;
}
