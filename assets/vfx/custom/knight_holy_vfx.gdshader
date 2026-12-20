// Stylized 3D Knight Paladin & Storm VFX shader
// Crisp toon-metallic gold/steel/aether sheen with Voronoi energy shimmer, Fresnel rim & clean progress fade.
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled, depth_prepass_alpha, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.84, 0.36, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float glow = 0.52;
uniform float vein_glow = 0.42;
uniform float rim_power = 2.1;
uniform float rim_glow = 0.65;
uniform float shimmer_speed = 4.0;
uniform float tex_scale = 1.35;
uniform float base_alpha = 0.96;
uniform float tint_mix = 0.22;

varying vec3 local_pos;
varying vec3 local_norm;

void vertex() {
	local_pos = VERTEX;
	local_norm = abs(NORMAL);
}

void fragment() {
	vec2 p_xy = local_pos.xy * tex_scale;
	vec2 p_zy = local_pos.zy * tex_scale;
	vec2 p_xz = local_pos.xz * tex_scale;
	vec3 w = local_norm / max(local_norm.x + local_norm.y + local_norm.z, 0.001);
	vec3 det = texture(detail_tex, p_xy).rgb * w.z
		+ texture(detail_tex, p_zy).rgb * w.x
		+ texture(detail_tex, p_xz).rgb * w.y;
	float n_val = texture(noise_tex, p_xz * 0.7 + p_xy * 0.5).r;

	vec3 vcol = pow(max(COLOR.rgb, vec3(0.001)), vec3(1.12));
	vec3 albedo = mix(vcol, vcol * (0.52 + tint.rgb * 0.78), tint_mix);
	albedo *= mix(0.84, 1.14, det.g * 0.65 + n_val * 0.35);

	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);
	float glint = pow(max(0.0, sin(TIME * shimmer_speed + local_pos.y * 6.0 + local_pos.x * 5.0) * 0.5 + 0.5), 6.0);

	float dissolve = 1.0;
	if (progress > 0.005) {
		float erode = n_val * 0.65 + (1.0 - clamp(local_pos.y * 0.75, 0.0, 1.0)) * 0.35;
		dissolve = smoothstep(progress - 0.10, progress + 0.18, erode) * (1.0 - smoothstep(0.86, 1.0, progress));
	}

	vec3 rim_col = mix(tint.rgb, vec3(1.0, 0.96, 0.82), 0.55);
	ALBEDO = albedo;
	ROUGHNESS = mix(0.20, 0.44, 1.0 - det.g * 0.5);
	METALLIC = 0.28;
	EMISSION = vcol * glow * 0.42 + rim_col * (fresnel * rim_glow + det.r * vein_glow + glint * 0.35);
	ALPHA = clamp(base_alpha * dissolve * tint.a, 0.0, 1.0);
}
