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
uniform vec2 warning_size = vec2(1.0);
uniform float warning_radius = 0.5;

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
		float pattern = 0.0;
		if (warning_shape == 1) {
			sector = smoothstep(0.48, 0.5, -p.y / max(r, 0.001));
		}
		if (warning_shape == 7) {
			sector = 1.0 - smoothstep(-0.015, 0.015, p.y);
		}
		if (warning_shape == 2 || warning_shape == 5) {
			d = length(vec2(p.x, max(abs(p.y) - (1.0 - line_cap), 0.0) / line_cap));
		}
		if (warning_shape == 3) {
			float spiral = atan(p.y, p.x) - 11.0 * r + progress * 6.28318;
			pattern = pow(0.5 + 0.5 * cos(spiral * 3.0), 6.0) * 0.6 * smoothstep(0.03, 0.22, r);
		}
		if (warning_shape == 4) {
			pattern = band(r, 0.31, 0.01, 0.035) + band(r, 0.62, 0.01, 0.035);
		}
		if (warning_shape == 5) {
			float crack = 0.2 * sin(p.y * 35.0) + 0.1 * sin(p.y * 66.0);
			pattern = band(abs(p.x - crack), 0.0, 0.025, 0.05);
		}
		if (warning_shape == 6) {
			vec2 q = p * warning_size * 0.5;
			float length_m = max(0.15, warning_size.y - 2.0 * warning_radius);
			vec2 origin = vec2(0.0, length_m * 0.5);
			d = 100.0;
			for (int i = -1; i <= 1; i++) {
				float angle = float(i) * 0.30;
				vec2 ray = vec2(sin(angle), -cos(angle)) * length_m;
				float t = clamp(dot(q - origin, ray) / dot(ray, ray), 0.0, 1.0);
				d = min(d, length(q - origin - ray * t) / warning_radius);
			}
		}
		float edge = band(d, 0.96, 0.016, 0.035);
		float floor_fill = (1.0 - smoothstep(0.96, 1.0, d)) * 0.24;
		float warning = (1.0 - smoothstep(progress - 0.05, progress, d)) * 0.53;
		float interior = 1.0 - smoothstep(0.90, 1.0, d);
		ALBEDO = mix(color.rgb, vec3(0.97), clamp(edge * 0.65 + pattern * 0.4, 0.0, 0.8));
		ALPHA = (edge + floor_fill + warning + pattern * interior * 0.45) * alpha * sector;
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
