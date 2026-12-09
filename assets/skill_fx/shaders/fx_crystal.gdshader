// Vật thể rắn có vân nứt/khoáng chất, phát sáng mạch năng lượng theo tint, trồi lên & tan vỡ hữu cơ theo noise.
// Dùng cho gai đá, gai băng, phiến đất, pha lê, thiên thạch, totem, golem, bẫy, xích.
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

uniform vec4 base_color : source_color = vec4(0.55, 0.75, 0.95, 1.0);
instance uniform vec4 tint : source_color = vec4(0.4, 0.9, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float glow = 1.4;
uniform float vein_glow = 0.85;
uniform float rim_power = 2.0;
uniform float height = 2.0;
uniform float tex_scale = 0.85;
uniform bool use_vertex_color = false;

varying vec3 local_pos;
varying vec3 local_norm;

void vertex() {
	local_pos = VERTEX;
	local_norm = abs(NORMAL);
}

void fragment() {
	// Chiếu vân 2 trục nhẹ (triplanar rút gọn cho mobile) tránh kéo giãn UV trên nón/đá thủ tục
	vec2 p_xy = local_pos.xy * tex_scale;
	vec2 p_zy = local_pos.zy * tex_scale;
	vec2 p_xz = local_pos.xz * tex_scale;
	vec3 w = local_norm / max(local_norm.x + local_norm.y + local_norm.z, 0.001);
	vec3 det = texture(detail_tex, p_xy).rgb * w.z
		+ texture(detail_tex, p_zy).rgb * w.x
		+ texture(detail_tex, p_xz).rgb * w.y;
	float n_erode = texture(noise_tex, p_xy * 0.7 + p_zy * 0.7).r;

	// Cắt mọc lên / vỡ tan theo đường gãy noise thay vì mặt cắt phẳng ngang
	float jitter = (n_erode - 0.5) * clamp(height * 0.28, 0.18, 0.65);
	float cut = height * (1.0 - progress) + jitter;
	if (progress > 0.005 && local_pos.y > cut) {
		discard;
	}

	float crack = det.r;
	float facet = det.g;
	vec3 albedo = base_color.rgb * mix(0.68, 1.15, facet * 0.7 + n_erode * 0.3);
	if (use_vertex_color) {
		albedo *= COLOR.rgb;
	}
	// Ám nhẹ màu nguyên tố vào bề mặt
	albedo = mix(albedo, albedo * (0.65 + tint.rgb * 0.65), 0.38);

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fr = pow(1.0 - ndv, rim_power);
	float edge = progress > 0.005 ? smoothstep(cut - 0.22, cut, local_pos.y) : 0.0;
	float pulse = 0.82 + 0.18 * sin(TIME * 3.5 + local_pos.y * 3.0);

	vec3 hot_rim = mix(tint.rgb, vec3(1.0, 0.98, 0.94), 0.75);
	ALBEDO = albedo;
	ROUGHNESS = mix(0.32, 0.78, 1.0 - facet * 0.6);
	METALLIC = 0.12;
	EMISSION = tint.rgb * (fr * glow + crack * vein_glow * pulse) + hot_rim * (edge * 3.2 + pow(fr, 2.5) * glow * 0.45);
}
