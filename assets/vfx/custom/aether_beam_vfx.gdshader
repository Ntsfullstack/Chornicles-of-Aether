// Stylized 3D Aether Beam / Arcane Energy VFX shader
// High-speed scrolling plasma surge over Blender vertex colors with Fresnel glow and smooth dissolve.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.45, 0.88, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float intensity = 1.32;
uniform float scroll_speed = 4.2;
uniform float noise_scale = 2.4;
uniform float rim_power = 2.0;
uniform float rim_boost = 0.55;
uniform float base_alpha = 0.94;
uniform float tint_mix = 0.24;
uniform bool scroll_beam = true;

varying float v_along;

void vertex() {
	v_along = 1.0 - UV.y;
}

void fragment() {
	vec2 uv = vec2(UV.x, v_along);
	float flow = scroll_beam ? (TIME * scroll_speed) : (TIME * scroll_speed * 0.25);
	float n1 = texture(noise_tex, uv * vec2(noise_scale, noise_scale * 1.8) - vec2(0.0, flow * 0.7)).r;
	float n2 = texture(noise_tex, uv * vec2(noise_scale * 1.6, noise_scale * 2.5) + vec2(flow * 0.18, -flow * 1.1) + vec2(0.41, 0.73)).r;
	float n_comb = n1 * 0.6 + n2 * 0.4;

	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);
	float pulse = 0.88 + 0.12 * sin(TIME * 16.0 - v_along * 14.0);

	vec3 vcol = pow(max(COLOR.rgb, vec3(0.001)), vec3(1.15));
	vec3 base_col = mix(vcol, vcol * (0.50 + tint.rgb * 0.85), tint_mix);
	vec3 surge = mix(tint.rgb, vec3(1.0, 0.98, 0.86), 0.65);

	float streak = smoothstep(0.32, 0.82, n_comb);
	vec3 final_col = (base_col * (0.85 + 0.35 * streak) + surge * (fresnel * rim_boost + streak * 0.28)) * intensity * pulse;

	float dissolve = 1.0;
	if (progress > 0.005) {
		float erode = n_comb * 0.65 + (1.0 - v_along) * 0.35;
		dissolve = smoothstep(progress - 0.10, progress + 0.18, erode) * (1.0 - smoothstep(0.86, 1.0, progress));
	}

	ALBEDO = final_col;
	ALPHA = clamp(base_alpha * dissolve * tint.a, 0.0, 1.0);
}
