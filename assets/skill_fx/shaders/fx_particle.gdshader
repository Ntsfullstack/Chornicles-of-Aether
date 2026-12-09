// Hạt phát sáng cộng dồn (tia lửa, tàn lửa, tinh thể, ánh sáng) cho CPUParticles3D / billboard sprite.
// Hỗ trợ instance uniform tint & progress từ SkillFxNode, không nhân bản material.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.7, 0.35, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D particle_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float intensity = 1.8;
uniform float core_boost = 0.8;
uniform bool use_tint = true;

void vertex() {
	// Billboard giữ nguyên tỷ lệ và xoay cục bộ quanh trục Z (cho tia lửa/mảnh vỡ xoay)
	vec3 sx = MODEL_MATRIX[0].xyz;
	vec3 sy = MODEL_MATRIX[1].xyz;
	float len_x = length(sx);
	float len_y = length(sy);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * len_x, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * len_y, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec4 tex = texture(particle_tex, UV);
	float mask = tex.a * max(tex.r, max(tex.g, tex.b));
	float a = mask * COLOR.a * (1.0 - smoothstep(0.82, 1.0, progress));
	vec3 base_c = use_tint ? (tint.rgb * COLOR.rgb) : COLOR.rgb;
	vec3 col = mix(base_c, vec3(1.0, 0.98, 0.94), smoothstep(0.45, 0.95, mask) * core_boost);
	ALBEDO = col * intensity * a * tint.a;
}
