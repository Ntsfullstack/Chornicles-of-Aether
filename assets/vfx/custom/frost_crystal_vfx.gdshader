// Stylized 3D Glacial Frost VFX shader — faceted sapphire -> cyan -> frost-white crystal shading
// tuned for bright fantasy daylight without blowing out bloom.
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled, depth_prepass_alpha, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.32, 0.82, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float glow = 0.45;
uniform float vein_glow = 0.55;
uniform float rim_power = 2.2;
uniform float rim_glow = 0.65;
uniform float shimmer_speed = 4.2;
uniform float tex_scale = 1.45;
uniform float base_alpha = 0.94;
uniform float tint_mix = 0.28;

varying vec3 local_pos;
varying vec3 local_norm;

void vertex() {
	local_pos = VERTEX;
	local_norm = abs(NORMAL);
}

void fragment() {
	// Lightweight triplanar crystal vein lookup (mobile-friendly, zero UV stretching)
	vec2 p_xy = local_pos.xy * tex_scale;
	vec2 p_zy = local_pos.zy * tex_scale;
	vec2 p_xz = local_pos.xz * tex_scale;
	vec3 w = local_norm / max(local_norm.x + local_norm.y + local_norm.z, 0.001);
	vec3 det = texture(detail_tex, p_xy).rgb * w.z
		+ texture(detail_tex, p_zy).rgb * w.x
		+ texture(detail_tex, p_xz).rgb * w.y;
	float n_erode = texture(noise_tex, p_xz * 0.75 + p_xy * 0.45).r;

	float crack = det.r;
	float facet = det.g;

	// Deepen saturation slightly so daylight + ACES preserves crisp glacier sapphire vs frost cyan
	vec3 vcol = pow(max(COLOR.rgb, vec3(0.001)), vec3(1.18));
	vec3 albedo = mix(vcol, vcol * (0.48 + tint.rgb * 0.78), tint_mix);
	albedo *= mix(0.76, 1.12, facet * 0.72 + n_erode * 0.28);

	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);

	// Crisp organic ice-crystal facet sparkle (broken up by Voronoi & FBM noise — never regular stripes)
	float sparkle_wave = sin(TIME * shimmer_speed + n_erode * 14.0 + crack * 9.5 + local_pos.y * 3.5);
	float sparkle = pow(max(0.0, sparkle_wave * 0.5 + 0.5), 7.0) * (0.20 + 0.80 * facet) * smoothstep(0.32, 0.78, n_erode);

	// Smooth crystalline dissolve as SkillFxNode progress goes 0 -> 1
	float dissolve = 1.0;
	float melt_edge = 0.0;
	if (progress > 0.005) {
		float erode_val = n_erode * 0.65 + (1.0 - clamp(local_pos.y * 0.85, 0.0, 1.0)) * 0.35;
		dissolve = smoothstep(progress - 0.10, progress + 0.18, erode_val) * (1.0 - smoothstep(0.86, 1.0, progress));
		melt_edge = smoothstep(progress - 0.06, progress + 0.04, erode_val) * (1.0 - smoothstep(progress + 0.04, progress + 0.16, erode_val));
	}

	vec3 ice_white = vec3(0.82, 0.96, 1.0);
	vec3 ice_cyan = mix(tint.rgb, vec3(0.24, 0.78, 1.0), 0.55);

	ALBEDO = albedo;
	ROUGHNESS = mix(0.18, 0.42, 1.0 - facet * 0.6);
	METALLIC = 0.12;
	EMISSION = vcol * glow * 0.35
		+ ice_cyan * (crack * vein_glow + fresnel * rim_glow)
		+ ice_white * (sparkle * 0.45 + pow(fresnel, 3.0) * 0.42 + melt_edge * 1.4);
	ALPHA = clamp(base_alpha * dissolve * tint.a, 0.0, 1.0);
}
