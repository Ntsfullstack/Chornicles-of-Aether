// Linh thể / kiếm ảo / tàn ảnh: viền fresnel sáng, dòng khí noise cuộn dọc thân, tan vỡ hữu cơ theo progress.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.5, 0.9, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform vec4 core_color : source_color = vec4(1.0, 0.99, 0.96, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float intensity = 1.6;
uniform float body_alpha = 0.18;
uniform float rim_power = 2.1;
uniform float band_speed = 1.2;

varying vec3 world_pos;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fr = pow(1.0 - ndv, rim_power);

	vec2 nuv1 = vec2(local_pos.x + local_pos.z, local_pos.y * 0.65) * 0.85 - vec2(0.0, TIME * band_speed * 0.55);
	vec2 nuv2 = vec2(local_pos.x - local_pos.z, local_pos.y * 1.1) * 1.3 + vec2(TIME * 0.18, -TIME * band_speed * 0.85);
	float n = texture(noise_tex, nuv1).r * 0.6 + texture(noise_tex, nuv2).r * 0.4;

	float alpha = body_alpha * (0.55 + 0.75 * n) + fr * (0.95 + 0.55 * n);
	// Tan dần vỡ thành sương từ dưới lên trên theo noise
	float base_y = MODEL_MATRIX[3].y;
	float h_rel = (world_pos.y - base_y) * 0.42;
	float erode_v = n * 0.65 + clamp(h_rel, 0.0, 1.0) * 0.35;
	float dissolve = smoothstep(progress - 0.10, progress + 0.16, erode_v) * (1.0 - smoothstep(0.82, 1.0, progress));
	float burn = smoothstep(progress - 0.02, progress + 0.06, erode_v) * (1.0 - smoothstep(progress + 0.06, progress + 0.16, erode_v)) * smoothstep(0.04, 0.2, progress);

	vec3 col = mix(tint.rgb, core_color.rgb, clamp(pow(fr, 2.0) * 0.75 + burn * 0.85, 0.0, 0.92));
	ALBEDO = col * intensity * (alpha * dissolve + burn * 0.45) * tint.a;
}
