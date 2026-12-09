// Năng lượng phát sáng có texture cuộn, méo UV, tan vỡ theo noise, mềm mép khối trụ (cyl_soft) và viền fresnel.
// Dùng cho cột sáng, lốc xoáy, sóng, vòng hào quang, tường chắn, đạn cầu, tia sáng.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.3, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform sampler2D main_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float intensity = 1.6;
uniform float core_boost = 0.85;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 scroll_dir = vec2(1.0, 0.0);
uniform float scroll_speed = 1.6;
uniform float noise_scale = 2.2;
uniform float distort_strength = 0.07;
uniform float edge_soft = 0.35;
uniform float head_fade = 0.18;
uniform float sweep = 0.0;
uniform float cyl_soft = 0.0; // >0: làm mờ mép bên hình trụ/nón (inverted fresnel) để bỏ cạnh sắc
uniform bool use_fresnel = false;
uniform float rim_power = 2.2;
uniform bool billboard_quad = false;
uniform float alpha_power = 1.1;

void vertex() {
	if (billboard_quad) {
		vec3 scale_v = vec3(
			length(MODEL_MATRIX[0].xyz),
			length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz)
		);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(INV_VIEW_MATRIX[0].xyz * scale_v.x, 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * scale_v.y, 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz * scale_v.z, 0.0),
			MODEL_MATRIX[3]
		);
	}
}

void fragment() {
	vec2 uv = UV;
	float across = 1.0 - abs(uv.y * 2.0 - 1.0);
	float band = smoothstep(0.0, max(edge_soft, 0.001), across);
	float ends = smoothstep(0.0, max(head_fade, 0.001), uv.x) * smoothstep(0.0, max(head_fade, 0.001), 1.0 - uv.x);

	vec2 flow = scroll_dir * (TIME * scroll_speed * 0.35);
	vec2 nuv1 = uv * noise_scale - flow;
	vec2 nuv2 = uv * (noise_scale * 1.65) + vec2(flow.y * 0.6, -flow.x * 0.8) + vec2(0.37, 0.61);
	float n1 = texture(noise_tex, nuv1).r;
	float n2 = texture(noise_tex, nuv2).r;
	float n_comb = n1 * 0.62 + n2 * 0.38;

	vec2 warped_uv = uv * uv_scale - flow * 0.7 + vec2(n1 - 0.5, n2 - 0.5) * distort_strength;
	vec4 tex_s = texture(main_tex, warped_uv);
	float tex_mask = tex_s.a * max(tex_s.r, max(tex_s.g, tex_s.b));

	// Tan biến (dissolve/erosion) vỡ vụn theo noise + viền cháy sáng ở mép tan
	float erode_val = n_comb * 0.78 + across * 0.22;
	float dissolve = smoothstep(progress - 0.08, progress + 0.14, erode_val);
	float dissolve_rim = smoothstep(progress - 0.02, progress + 0.06, erode_val) * (1.0 - smoothstep(progress + 0.06, progress + 0.18, erode_val)) * smoothstep(0.04, 0.22, progress);

	float reveal = 1.0;
	if (sweep > 0.0) {
		float sw = progress * (1.0 + sweep);
		reveal = smoothstep(sw - 0.18, sw + 0.02, uv.x + (n1 - 0.5) * 0.12);
	}

	float density = band * ends * tex_mask * (0.42 + 0.78 * n_comb) * dissolve * reveal;
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	if (cyl_soft > 0.0) {
		density *= pow(ndv, cyl_soft);
	}
	if (use_fresnel) {
		float fr = pow(1.0 - ndv, rim_power);
		density *= (0.14 + fr * 1.35);
	}

	density = pow(clamp(density, 0.0, 1.5), alpha_power);
	// Gradient màu: viền đậm nguyên tố -> thân màu tint -> lõi trắng nóng
	vec3 deep_col = tint.rgb * tint.rgb * 0.72;
	vec3 mid_col = mix(deep_col, tint.rgb, smoothstep(0.05, 0.52, density));
	float hot = smoothstep(0.46, 0.96, density) * core_boost + dissolve_rim * 0.55;
	vec3 col = mix(mid_col, mix(tint.rgb, core_color.rgb, 0.85), clamp(hot, 0.0, 1.0));
	ALBEDO = col * intensity * (density + dissolve_rim * 0.35 * band * ends) * tint.a;
}
