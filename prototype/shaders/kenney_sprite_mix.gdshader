shader_type spatial;
// Sprite Kenney: dùng kênh alpha (và độ sáng) của texture làm mặt nạ, tô màu `tint`.
// Trộn MIX -> đọc rõ trên nền sáng. Có depth test (không đè lên nhân vật).
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool billboard = false;
void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}
void fragment() {
	vec4 t = texture(tex, UV);
	float lum = max(max(t.r, t.g), t.b);
	float mask = t.a * mix(0.55, 1.0, lum);
	ALBEDO = mix(tint.rgb, vec3(1.0), smoothstep(0.75, 1.0, lum * t.a) * 0.45);
	ALPHA = clamp(mask * tint.a, 0.0, 1.0);
}
