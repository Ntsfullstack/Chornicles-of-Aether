// Trận pháp / sóng chấn / nền vùng trên mặt đất: texture hoa văn + méo UV theo noise cuộn + tan vỡ hữu cơ.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform sampler2D pattern_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float intensity = 1.6;
uniform float spin = 0.4;
uniform int sides = 6;
uniform float ticks = 24.0;
uniform float glyphs = 8.0;
uniform float fill = 0.12;
uniform float distort_strength = 0.035;
uniform float noise_scroll = 0.45;
uniform float procedural_mix = 0.35; // 0 = thuần texture (sóng chấn/scorch), 1 = kết hợp vòng phù văn

float ring_line(float r, float at, float w) {
	return smoothstep(w, 0.0, abs(r - at));
}

float polygon_edge(vec2 p, int n, float radius, float w) {
	float a = atan(p.y, p.x);
	float seg = 6.2831853 / float(max(n, 3));
	float d = cos(floor(0.5 + a / seg) * seg - a) * length(p);
	return smoothstep(w, 0.0, abs(d - radius));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ca = cos(TIME * spin);
	float sa = sin(TIME * spin);
	vec2 rot_p = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca);
	vec2 rot_uv = rot_p * 0.5 + 0.5;

	// Noise cuộn hướng tâm để tạo độ gợn/chảy cho vòng sóng và trận pháp
	float ang = atan(rot_p.y, rot_p.x);
	vec2 polar_uv = vec2(ang / 6.2831853 + 0.5, r * 1.4 - TIME * noise_scroll);
	float n1 = texture(noise_tex, polar_uv).r;
	float n2 = texture(noise_tex, rot_uv * 2.2 + vec2(TIME * 0.12, -TIME * 0.16)).r;
	float n_comb = n1 * 0.55 + n2 * 0.45;

	vec2 dist_uv = clamp(rot_uv + vec2(n1 - 0.5, n2 - 0.5) * distort_strength, vec2(0.0), vec2(1.0));
	vec4 ptex = texture(pattern_tex, dist_uv);
	float tex_val = ptex.a * max(ptex.r, max(ptex.g, ptex.b));

	float proc_val = 0.0;
	if (procedural_mix > 0.01) {
		float lines = ring_line(r, 0.90, 0.022) + ring_line(r, 0.78, 0.014) * 0.7 + ring_line(r, 0.42, 0.016) * 0.65;
		float g = fract(ang / 6.2831853 * max(glyphs, 1.0));
		float glyph_band = smoothstep(0.03, 0.0, abs(r - 0.62) - 0.05);
		lines += glyph_band * smoothstep(0.18, 0.02, abs(g - 0.5)) * 0.65;
		lines += polygon_edge(rot_p, sides, 0.74, 0.018) * 0.75;
		proc_val = lines * (0.72 + 0.38 * n_comb);
	}

	float aura = fill * smoothstep(0.98, 0.08, r) * (0.45 + 0.85 * n_comb);
	float base_val = mix(tex_val * (0.72 + 0.45 * n1), max(tex_val * 0.85, proc_val), procedural_mix) + aura;

	// Mép ngoài quad luôn mờ hoàn toàn -> không bao giờ lộ viền vuông
	float radial_soft = 1.0 - smoothstep(0.84, 0.99, r);
	// Tan vỡ theo noise + co nhẹ từ rìa khi progress -> 1
	float erode_v = n_comb * 0.75 + (1.0 - r) * 0.25;
	float dissolve = smoothstep(progress - 0.08, progress + 0.16, erode_v);
	float burn = smoothstep(progress - 0.02, progress + 0.06, erode_v) * (1.0 - smoothstep(progress + 0.06, progress + 0.16, erode_v)) * smoothstep(0.05, 0.2, progress);

	float alpha = clamp(base_val, 0.0, 1.4) * radial_soft * dissolve;
	vec3 deep_col = tint.rgb * tint.rgb * 0.7;
	vec3 mid_col = mix(deep_col, tint.rgb, smoothstep(0.05, 0.48, alpha));
	float hot = smoothstep(0.55, 1.05, alpha) * 0.78 + burn * 0.55;
	vec3 col = mix(mid_col, core_color.rgb, clamp(hot, 0.0, 0.9));

	ALBEDO = col * intensity * (alpha + burn * 0.25 * radial_soft) * tint.a;
}
