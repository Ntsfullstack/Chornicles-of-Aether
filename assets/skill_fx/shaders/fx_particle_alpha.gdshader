// Hạt khói / bụi / sương mù mềm (blend_mix) với tan vỡ theo noise, dùng chung cho CPUParticles3D.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.7, 0.7, 0.75, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D particle_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float opacity = 0.65;
uniform float tint_mix = 0.55;

void vertex() {
	float len_x = length(MODEL_MATRIX[0].xyz);
	float len_y = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * len_x, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * len_y, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec4 tex = texture(particle_tex, UV);
	float n = texture(noise_tex, UV * 1.6 + vec2(TIME * 0.15, -TIME * 0.2)).r;
	float mask = tex.a * max(tex.r, max(tex.g, tex.b));
	float life_a = COLOR.a * (1.0 - smoothstep(0.75, 1.0, progress));
	float dissolve = smoothstep(1.0 - life_a - 0.15, 1.0 - life_a + 0.15, mask * 0.65 + n * 0.35);
	vec3 col = mix(COLOR.rgb, tint.rgb * COLOR.rgb, tint_mix);
	ALBEDO = col;
	ALPHA = clamp(mask * dissolve * life_a * opacity * tint.a, 0.0, 1.0);
}
