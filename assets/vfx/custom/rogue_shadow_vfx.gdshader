shader_type spatial;
render_mode blend_mix, depth_draw_opaque, depth_prepass_alpha, cull_disabled, diffuse_toon, specular_toon, shadows_disabled;

// Stylized shadow-steel & venom-crystal shader for Rogue 3D VFX GLBs (Forward Mobile safe).
// Preserves dark obsidian contrast with crisp neon violet/cyan/venom rim highlights.
instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;
instance uniform float seed = 0.0;

uniform sampler2D detail_tex : repeat_enable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;

uniform float glow : hint_range(0.0, 2.5) = 0.28;
uniform float vein_glow : hint_range(0.0, 2.0) = 0.36;
uniform float rim_power : hint_range(0.5, 6.0) = 2.2;
uniform float rim_glow : hint_range(0.0, 2.5) = 0.52;
uniform float shimmer_speed : hint_range(0.0, 10.0) = 4.2;
uniform float tex_scale : hint_range(0.2, 6.0) = 1.65;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.96;
uniform float tint_mix : hint_range(0.0, 1.0) = 0.30;

varying vec3 v_col;
varying vec3 v_local;

void vertex() {
	v_col = COLOR.rgb;
	v_local = VERTEX;
}

void fragment() {
	vec2 uv = UV * tex_scale;
	float t = TIME * 0.24 * shimmer_speed + seed * 3.17;
	float vor = texture(detail_tex, uv + vec2(0.0, -t * 0.45)).r;
	float fbm = texture(noise_tex, uv * 0.85 + vec2(t * 0.22, -t * 0.32)).r;

	// Crisp flowing energy veins (sharp neon streaks over dark sculpted facets)
	float vein = smoothstep(0.58, 0.88, vor * 0.72 + fbm * 0.42);
	float sheen = pow(clamp(0.5 + 0.5 * sin(v_local.z * 5.0 - v_local.y * 3.5 + t * 2.2), 0.0, 1.0), 3.0);

	// Blend vertex color with instance tint while keeping deep shadow tones rich
	vec3 base = mix(v_col, v_col * tint.rgb * 1.12, tint_mix);
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - ndv, rim_power);

	float dissolve_in = smoothstep(0.0, 0.08, progress + 0.08);
	float dissolve_out = 1.0 - smoothstep(0.76, 1.0, progress);
	float alpha_fade = clamp(dissolve_in * dissolve_out, 0.0, 1.0);
	float alpha = base_alpha * tint.a * alpha_fade;
	if (alpha < 0.02) {
		discard;
	}

	ALBEDO = base;
	METALLIC = 0.28;
	ROUGHNESS = 0.34;
	vec3 rim_col = mix(base, tint.rgb, 0.65);
	EMISSION = base * (glow + sheen * 0.22)
		+ rim_col * (vein * vein_glow + rim * rim_glow);
	ALPHA = alpha;
}
