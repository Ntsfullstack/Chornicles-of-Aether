shader_type canvas_item;
// Nền trời fantasy procedural: gradient + cực quang + sao lấp lánh + sương mù.
// Dùng tạm thay ảnh nền; khi có art thật, đặt TextureRect lên trên.

uniform vec4 color_top : source_color = vec4(0.04, 0.05, 0.14, 1.0);
uniform vec4 color_mid : source_color = vec4(0.16, 0.12, 0.36, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.55, 0.30, 0.45, 1.0);
uniform vec4 aurora_color : source_color = vec4(0.40, 0.90, 1.0, 1.0);
uniform vec4 fog_color : source_color = vec4(0.10, 0.10, 0.25, 1.0);
uniform float aurora_strength : hint_range(0.0, 2.0) = 0.6;
uniform float star_density : hint_range(0.0, 1.0) = 0.6;
uniform float fog_strength : hint_range(0.0, 1.0) = 0.5;
uniform float aspect = 1.7778;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x),
			   mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * aspect, uv.y);

	// Gradient 3 điểm
	vec3 col = mix(color_top.rgb, color_mid.rgb, smoothstep(0.0, 0.6, uv.y));
	col = mix(col, color_bottom.rgb, smoothstep(0.55, 1.0, uv.y));

	// Cực quang (dải sáng lượn sóng)
	float wave = sin(p.x * 2.2 + TIME * 0.15 + fbm(p * 1.5 + TIME * 0.03) * 3.0) * 0.08;
	float band = exp(-pow((uv.y - 0.32 - wave) * 7.0, 2.0));
	float streak = fbm(vec2(p.x * 6.0, TIME * 0.05)) * 0.8 + 0.2;
	col += aurora_color.rgb * band * streak * aurora_strength * (1.0 - uv.y);

	// Sao
	vec2 grid = p * 90.0;
	vec2 cell = floor(grid);
	float h = hash(cell);
	if (h > 1.0 - star_density * 0.04) {
		vec2 c = fract(grid) - 0.5;
		float tw = 0.6 + 0.4 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
		float s = smoothstep(0.12, 0.0, length(c)) * tw;
		col += vec3(s) * (1.0 - smoothstep(0.3, 0.8, uv.y));
	}

	// Sương mù dưới đáy
	float fog = fbm(vec2(p.x * 1.6 + TIME * 0.02, uv.y * 3.0 - TIME * 0.01));
	col = mix(col, fog_color.rgb, smoothstep(0.55, 1.0, uv.y) * fog * fog_strength * 1.6);

	// Vignette
	float vig = smoothstep(1.25, 0.35, length((uv - vec2(0.5, 0.45)) * vec2(1.2, 1.0)));
	col *= mix(0.55, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
