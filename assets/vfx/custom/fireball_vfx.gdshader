// Stylized 3D Fireball VFX shader — vivid hand-painted molten gold -> blazing orange -> crimson tips
// Note: glTF flips Blender UV.y, so v_along = 1.0 - UV.y runs 0.0 (blazing head/base) -> 1.0 (crimson tip).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.45, 0.10, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float intensity = 1.18;
uniform float scroll_speed = 3.0;
uniform float noise_scale = 2.2;
uniform float flutter_amp = 0.055;
uniform float rim_power = 2.2;
uniform float rim_boost = 0.42;
uniform float base_alpha = 0.96;
uniform bool is_flame = true;
uniform float tint_mix = 0.16;

varying float v_along;

void vertex() {
	v_along = 1.0 - UV.y;
	if (is_flame && flutter_amp > 0.0001) {
		float w1 = sin(TIME * 15.0 - v_along * 9.0 + VERTEX.x * 4.5 + VERTEX.z * 4.5);
		float w2 = cos(TIME * 11.0 - v_along * 6.5 - VERTEX.y * 3.5);
		VERTEX += NORMAL * (w1 * 0.65 + w2 * 0.35) * flutter_amp * (0.12 + v_along * 1.15);
	}
}

void fragment() {
	vec2 uv = vec2(UV.x, v_along);
	float flow = TIME * scroll_speed;
	float n1 = texture(noise_tex, uv * vec2(noise_scale, noise_scale * 1.15) - vec2(0.0, flow * 0.55)).r;
	float n2 = texture(noise_tex, uv * vec2(noise_scale * 1.7, noise_scale * 1.9) + vec2(flow * 0.22, -flow * 0.85) + vec2(0.37, 0.61)).r;
	float n_comb = n1 * 0.6 + n2 * 0.4;

	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);
	float heat_pulse = 0.90 + 0.10 * sin(TIME * 12.0 + n_comb * 6.2831);

	// Rich stylized anime/fantasy fire palette (stays vibrant red-orange-gold under ACES!)
	vec3 c_deep_red = vec3(0.55, 0.03, 0.005);
	vec3 c_crimson = vec3(0.92, 0.12, 0.01);
	vec3 c_orange = vec3(1.0, 0.36, 0.02);
	vec3 c_gold = vec3(1.0, 0.82, 0.16);
	vec3 c_hot = vec3(1.0, 0.96, 0.68);

	vec3 vcol = pow(max(COLOR.rgb, vec3(0.001)), vec3(1.25));
	vec3 final_col;
	float alpha;

	if (is_flame) {
		// Heat is hottest at head/base (v_along = 0.0) and cools to crimson-red at tips (v_along = 1.0)
		float heat = clamp((1.0 - v_along) * 0.88 + n_comb * 0.36 - 0.16, 0.0, 1.0);
		vec3 fire_grad = mix(c_deep_red, c_crimson, smoothstep(0.02, 0.30, heat));
		fire_grad = mix(fire_grad, c_orange, smoothstep(0.24, 0.58, heat));
		fire_grad = mix(fire_grad, c_gold, smoothstep(0.54, 0.86, heat));
		fire_grad = mix(fire_grad, c_hot, smoothstep(0.84, 1.0, heat) * 0.68);

		vec3 base_fire = mix(fire_grad, vcol, 0.28);
		base_fire = mix(base_fire, base_fire * (0.55 + tint.rgb * 0.72), tint_mix);
		final_col = (base_fire + c_orange * fresnel * rim_boost * (1.0 - v_along * 0.45)) * intensity * heat_pulse;

		// Taper flame ribbon tips organically without erasing the blazing head/base
		float tip_fade = 1.0 - smoothstep(0.74, 1.0, v_along);
		float lick = smoothstep(0.14 + v_along * 0.28, 0.58 + v_along * 0.24, n_comb * 0.78 + (1.0 - v_along) * 0.58);
		float dissolve = 1.0;
		if (progress > 0.005) {
			float erode = n_comb * 0.68 + (1.0 - v_along) * 0.32;
			dissolve = smoothstep(progress - 0.12, progress + 0.20, erode) * (1.0 - smoothstep(0.85, 1.0, progress));
		}
		alpha = base_alpha * tip_fade * mix(0.62, 1.0, lick) * dissolve * tint.a;
	} else {
		// Sculpted volcanic magma orb: blazing gold plasma veins over deep fiery orange-red ridges
		float plasma = smoothstep(0.26, 0.80, n_comb);
		vec3 magma = mix(c_crimson, c_orange, smoothstep(0.0, 0.5, plasma));
		magma = mix(magma, c_gold, smoothstep(0.38, 0.82, plasma));
		magma = mix(magma, c_hot, smoothstep(0.76, 1.0, plasma) * 0.65);
		vec3 base_core = mix(magma, vcol * 1.1, 0.38);
		final_col = (base_core + c_gold * fresnel * rim_boost) * intensity * heat_pulse;
		float fade = 1.0 - smoothstep(0.1, 1.0, progress);
		alpha = base_alpha * fade * tint.a;
	}

	ALBEDO = final_col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
