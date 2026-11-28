shader_type spatial;
// Vòng phép dưới đất, viền mềm (không có cạnh cứng). Vẽ trên PlaneMesh phẳng.
// mode 0 = pháp trận (vòng ngoài + vòng trong + rune + quầng sáng)
// mode 1 = sóng xung kích (một vòng mảnh mờ dần ra ngoài)
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled;

uniform vec4 color : source_color = vec4(0.45, 0.9, 1.0, 1.0);
uniform float alpha : hint_range(0.0, 1.0) = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float spin = 0.0;
uniform int mode = 0;
uniform float rune_count = 8.0;
uniform int warning_shape = 0;
uniform float line_cap = 1.0;

float band(float r, float center, float width, float soft) {
	return smoothstep(center - width - soft, center - width, r) * (1.0 - smoothstep(center + width, center + width + soft, r));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + spin;
	float glow = 0.0;
	float core = 0.0;
	if (mode == 0) {
		float outer = band(r, 0.86 * progress, 0.025, 0.05);
		float inner = band(r, 0.58 * progress, 0.012, 0.035);
		// Rune: đoạn cong mềm giữa hai vòng.
		float ang = fract(a / 6.28318 * rune_count);
		float rune = smoothstep(0.18, 0.3, ang) * (1.0 - smoothstep(0.7, 0.82, ang));
		rune *= band(r, 0.72 * progress, 0.035, 0.03);
		// Đường chéo sao bên trong vòng trong.
		float star = 0.0;
		for (int k = 0; k < 3; k++) {
			float t = a * 1.0 + float(k) * 2.0944;
			vec2 dir = vec2(cos(t), sin(t));
			float d = abs(dot(p, vec2(-dir.y, dir.x)));
			star += (1.0 - smoothstep(0.006, 0.03, d)) * step(r, 0.58 * progress);
		}
		core = outer + inner * 0.85 + rune * 0.8 + star * 0.35;
		glow = (1.0 - smoothstep(0.0, 0.9 * progress, r)) * 0.22 + band(r, 0.86 * progress, 0.06, 0.16) * 0.35;
	} else if (mode == 2) {
		float d = r;
		float sector = 1.0;
		if (warning_shape == 1) {
			sector = smoothstep(0.48, 0.5, -p.y / max(r, 0.001));
		}
		if (warning_shape == 2) {
			d = length(vec2(p.x, max(abs(p.y) - (1.0 - line_cap), 0.0) / line_cap));
		}
		float edge = band(d, 0.96, 0.016, 0.035);
		float floor_fill = (1.0 - smoothstep(0.96, 1.0, d)) * 0.18;
		float warning = (1.0 - smoothstep(progress - 0.05, progress, d)) * 0.53;
		ALBEDO = color.rgb;
		ALPHA = (edge + floor_fill + warning) * alpha * sector;
	} else {
		float rr = 0.95 * progress;
		core = band(r, rr, 0.02 + 0.03 * (1.0 - progress), 0.06);
		glow = band(r, rr, 0.08, 0.18) * 0.45 + (1.0 - smoothstep(0.0, rr, r)) * 0.08 * (1.0 - progress);
	}
	if (mode != 2) {
	vec3 bright = mix(color.rgb, vec3(1.0), 0.55);
	ALBEDO = mix(color.rgb, bright, clamp(core, 0.0, 1.0));
	ALPHA = clamp(core + glow, 0.0, 1.0) * alpha * (1.0 - smoothstep(0.97, 1.0, r));
	}
}
