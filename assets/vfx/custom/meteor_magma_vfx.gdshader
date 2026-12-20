// Stylized 3D Volcanic Meteor & Crater VFX shader
// Charred obsidian basalt rock facets with pulsating molten magma fissures (mobile-friendly).
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled, depth_prepass_alpha, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.48, 0.12, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float magma_glow = 1.45;
uniform float vein_glow = 0.85;
uniform float tex_scale = 1.25;
uniform float base_alpha = 0.98;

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

	// Vertex color encodes dark charred rock vs blazing molten magma fissures
	vec3 vcol = COLOR.rgb;
	float heat_mask = smoothstep(0.16, 0.62, max(vcol.r, vcol.g));
	float pulse = 0.82 + 0.18 * sin(TIME * 6.5 + n_val * 6.2831);

	vec3 magma_col = mix(vec3(1.0, 0.28, 0.02), vec3(1.0, 0.86, 0.22), smoothstep(0.35, 0.92, heat_mask));
	magma_col = mix(magma_col, magma_col * (0.55 + tint.rgb * 0.75), 0.28);

	float crack = det.r * (0.45 + 0.55 * heat_mask);

	float dissolve = 1.0;
	if (progress > 0.005) {
		float erode = n_val * 0.65 + (1.0 - clamp(local_pos.y * 0.65, 0.0, 1.0)) * 0.35;
		dissolve = smoothstep(progress - 0.10, progress + 0.18, erode) * (1.0 - smoothstep(0.86, 1.0, progress));
	}

	ALBEDO = mix(vcol * (0.72 + 0.35 * det.g), magma_col, heat_mask * 0.55);
	ROUGHNESS = mix(0.86, 0.28, heat_mask);
	METALLIC = 0.08;
	EMISSION = magma_col * (heat_mask * magma_glow + crack * vein_glow) * pulse;
	ALPHA = clamp(base_alpha * dissolve * tint.a, 0.0, 1.0);
}
